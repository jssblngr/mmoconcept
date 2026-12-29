extends RefCounted

# How the animals of the Upper Lakes live: the habits trek (caribou), diver (loon),
# builder (beaver), romp (otter) and guest (camp jay) from data/creatures.json.
# wild.gd passes them on to here. Everything here runs on the server (or in solo
# play), as there: e is the encounter of the traveller a creature attends to, and
# clients see only where it is and its pose. Nothing draws from the combat dice.

const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Ground = preload("res://world/ground.gd")
const HABITS := ["trek","diver","builder","romp","guest"]

static func handles(habit: String) -> bool:
	return habit in HABITS

static func advance(e,s,dt: float):
	s.since += dt
	if s.definition.habit!="trek":
		# Struck by a hand, it does as when an arrow finds it.
		var struck: bool = s.health<s.felt
		s.felt = s.health
		if struck:
			provoke(e,s)
	match s.definition.habit:
		"trek": trek(e,s,dt)
		"diver": diver(e,s,dt)
		"builder": builder(e,s,dt)
		"romp": romp(e,s,dt)
		"guest": guest(e,s,dt)

# Whether one of these would mind a traveller there at all (wild.gd heeds).
static func heeds(s,p: Vector2,pace: float) -> bool:
	var k: Dictionary = s.definition
	var d: float = p.distance_to(s.point)
	match k.habit:
		"romp": return d<k.watch_radius
		"guest": return d<k.watch_radius and (d<6 or p.distance_to(s.marker)<REST+3)
	return d<k.watch_radius*(Wild.loud(pace) if s.mood==Wild.CALM else 1.0)

# An arrow or a blow has found it, or gone close by.
static func provoke(e,s):
	match s.definition.habit:
		"trek": stampede(e,s,e.motion.point)
		"diver": dive(e,s,e.motion.point)
		"builder": slap(e,s,e.motion.point)
		"romp": scatter(e,s,e.motion.point)
		"guest": away(e,s,e.motion.point,14.0)

# ------------------------------------------------------------ caribou

# A great herd is always going somewhere, and where it is follows from the hour alone:
# round the hills, down to the water once a day, and back (data/herds.json). Nobody has
# to be there for it. Each animal has its own place in the herd, from its number, and
# walks after that place. While nobody is near they are simply put there (tend).
const FILE := "res://data/herds.json"
const HOUR := 250.0          # seconds (clock.gd DAY)
const FILE_LONG := 60.0      # metres from the first to the last of them on the way
const FILE_WIDE := 4.6       # to either side of it
const WIDE := 21.0           # how far they spread out where they graze
const BRINK := 30.0          # and along the water
const JOIN := 900.0          # a den belongs to a herd that comes this near
const BEDTIME := 21.5
const MORNING := 4.5
enum {GRAZE,DOWN,DRINK,BACK}

class Herd:
	var id := ""
	var ring := PackedVector2Array()
	var way := PackedVector2Array()
	var leaves := 15.0
	var stays := 1.0
	var pace := 1.5
	var around := 0.0
	var long := 0.0

	func measure():
		around = length(ring)
		long = length(way)

	static func length(line: PackedVector2Array) -> float:
		var sum := 0.0
		for i in range(1,line.size()):
			sum += line[i-1].distance_to(line[i])
		return sum

	# [place, heading] so many metres along a line.
	static func along(line: PackedVector2Array,far: float) -> Array:
		for i in range(1,line.size()):
			var d := line[i-1].distance_to(line[i])
			if far<=d or i==line.size()-1:
				return [line[i-1].lerp(line[i],clampf(far/maxf(d,.01),0,1)),line[i-1].direction_to(line[i])]
			far -= d
		return [line[0],Vector2.DOWN]

	# How many hours they have been awake from this hour to that one, going forward.
	static func awake(from: float,to: float) -> float:
		return risen(to+(24.0 if to<from else 0.0))-risen(from)

	static func risen(hour: float) -> float:
		return floorf(hour/24.0)*(BEDTIME-MORNING)+clampf(fposmod(hour,24.0),MORNING,BEDTIME)-MORNING

	# [what they are about, how many metres of it the first of them has gone]
	func doing(hour: float) -> Array:
		var walk := (long+FILE_LONG)/pace/HOUR
		var t := fposmod(hour-leaves,24.0)
		if t<walk:
			return [DOWN,t*HOUR*pace]
		if t<walk+stays:
			return [DRINK,long+FILE_LONG]
		if t<walk*2+stays:
			return [BACK,(t-walk-stays)*HOUR*pace]
		var back := fposmod(leaves+walk*2+stays,24.0)
		return [GRAZE,around*awake(back,hour)/maxf(.1,awake(back,leaves))]

static var _herds = null

static func herds() -> Array:
	if _herds==null:
		_herds = []
		var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for id in data.herds:
			_herds.append(herd_of(id,data.herds[id]))
	return _herds

static func herd_of(id: String,d: Dictionary) -> Herd:
	var h := Herd.new()
	h.id = id
	for p in d["round"]:
		h.ring.append(Vector2(p[0],p[1]))
	h.ring.append(h.ring[0])
	for p in d["way"]:
		h.way.append(Vector2(p[0],p[1]))
	h.leaves = d.leaves
	h.stays = d.stays
	h.pace = d.pace
	h.measure()
	return h

# What is wrong with herds.json, in plain words (content.gd check).
static func check() -> Array[String]:
	var out: Array[String] = []
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not data is Dictionary or not data.get("herds") is Dictionary:
		out.append("data/herds.json: this is not valid JSON, or has no herds.")
		return out
	for id in data.herds:
		var d = data.herds[id]
		var where := 'data/herds.json, herd "%s"' % id
		if not d is Dictionary:
			out.append("%s should be a group in { }." % where)
			continue
		for key in d:
			if key not in ["round","way","leaves","stays","pace"]:
				out.append('%s: "%s" is not one the game knows.' % [where,key])
		var good := true
		for key in ["round","way"]:
			var line = d.get(key)
			if not line is Array or line.size()<2 or not line.all(func(p): return p is Array and p.size()==2 and p[0] is float and p[1] is float):
				out.append("%s: %s should be a list of two or more [east, north] points." % [where,key])
				good = false
		for key in [["leaves",0.0,24.0],["stays",.1,6.0],["pace",.5,4.0]]:
			if not d.get(key[0]) is float or d[key[0]]<key[1] or d[key[0]]>key[2]:
				out.append("%s: %s should be a number from %s to %s." % [where,key[0],key[1],key[2]])
				good = false
		if good:
			if d["round"][0]!=d["way"][0]:
				out.append("%s: way should begin where round does." % where)
			var h := herd_of(id,d)
			if ((h.long+FILE_LONG)/h.pace/HOUR)*2+h.stays>18:
				out.append("%s: the way is too long to walk there and back in a day." % where)
	return out

static func part(s,salt: float) -> float:
	return fposmod(s.id*.6180339+salt*.7548777*(1+s.id%89),1.0)

# Its own place in the herd at this hour: [where, which way they are going, what they are about].
static func station(h: Herd,s,hour: float) -> Array:
	var now := h.doing(hour)
	var a := part(s,0.0)
	var b := part(s,1.0)
	var spread := Vector2.from_angle(b*TAU)*WIDE*sqrt(a)
	if now[0]==GRAZE:
		var at := Herd.along(h.ring,now[1])
		return [at[0]+spread,at[1],GRAZE]
	# The same ones are always first down, and first back.
	var gone: float = clampf(now[1]-a*FILE_LONG,0.0,h.long)
	var d: float = h.long-gone if now[0]==BACK else gone
	var here := Herd.along(h.way,d)
	var side: Vector2 = here[1].orthogonal()
	var off := spread.lerp(side*(b-.5)*2*FILE_WIDE,smoothstep(0.0,40.0,d))
	off = off.lerp(side*(b-.5)*2*BRINK-here[1]*(.5+a*8.0),smoothstep(h.long-34.0,h.long,d))
	var doing: int = now[0]
	if now[0]==DOWN and gone>=h.long:
		doing = DRINK
	elif now[0]==BACK and gone<=0:
		doing = DRINK
	elif now[0]==DOWN and gone<=0 or now[0]==BACK and gone>=h.long:
		doing = GRAZE
	return [here[0]+off,-here[1] if now[0]==BACK and doing==BACK else here[1],doing]

# Every herd there is, by the places of its animals in the roster. Looked up once.
static func gather(e) -> Dictionary:
	var out := {}
	for s in e.actors:
		if s.definition.habit!="trek":
			continue
		var best := JOIN
		var mine := -1
		for i in herds().size():
			for p in herds()[i].ring+herds()[i].way:
				var d: float = s.marker.distance_to(p)
				if d<best:
					best = d
					mine = i
		if mine>=0:
			if not out.has(mine):
				out[mine] = PackedInt32Array()
			out[mine].append(s.place)
	return out

static func herd_with(e,s) -> int:
	for i in e.roster.treks:
		if s.place in e.roster.treks[i]:
			return i
	return -1

# Every two seconds those whom nobody sees are put where the herd is by now, still asleep.
# Called by encounter.gd waken, before anybody is woken.
const TENDED := 2.0
static func tend(e):
	var r = e.roster
	if r.treks==null:
		r.treks = gather(e)
	if r.treks.is_empty() or r.clock-r.tended<TENDED and r.clock>=r.tended:
		return
	r.tended = r.clock
	for i in r.treks:
		var h: Herd = herds()[i]
		for place in r.treks[i]:
			var s = e.actors[place]
			var there: Vector2 = station(h,s,r.hour)[0]
			s.habitat = there         # and whoever has fallen comes back among them
			if s.health<=0 or s.touched:
				continue
			if s.bedded:
				rebed(e,s,there)
			elif s.asleep:
				s.point = there       # not in its bed, but too far off for anybody to see
				s.post = Vector2.INF
				s.mood = Wild.CALM

static func rebed(e,s,there: Vector2):
	s.touched = true              # so that nobody is woken by it
	s.point = there
	s.touched = false
	s.post = Vector2.INF
	s.home = there
	s.den = there
	var square := Vector2i((there/e.SLEEP).floor())
	if square==s.bed:
		return
	var bed: PackedInt32Array = e.roster.beds.get(s.bed,PackedInt32Array())
	var at := bed.find(s.place)
	if at>=0:
		bed.remove_at(at)
	if bed.is_empty():
		e.roster.beds.erase(s.bed)
	else:
		e.roster.beds[s.bed] = bed
	s.bed = square
	var next: PackedInt32Array = e.roster.beds.get(square,PackedInt32Array())
	next.append(s.place)
	e.roster.beds[square] = next

# The nearest place to that one where it can stand, back along the way they came.
static func footing(e,p: Vector2,heading: Vector2) -> Vector2:
	for i in 12:
		for side in [0.0,1.4,-1.4]:
			var q: Vector2 = p-heading*i*1.3+heading.orthogonal()*side*i
			if e.motion.clear_spot(q,0):
				return q
	return p

const UNSEEN := 52.0         # nobody sees as far as this
static func trek(e,s,dt: float):
	var k: Dictionary = s.definition
	var d: float = Wild.distance(e,s)
	# Once a second or so it looks where the others are going.
	var woken: bool = s.post==Vector2.INF
	if woken or e.roster.clock>=s.looks_at or e.roster.clock<s.looks_at-3:
		s.looks_at = e.roster.clock+.8+.4*part(s,2.0)
		var mine := herd_with(e,s)
		var to: Array = station(herds()[mine],s,e.roster.hour) if mine>=0 else [s.den,s.facing,GRAZE]
		s.post = footing(e,to[0],to[1])
		if to[2]==DRINK and part(s,0.0)<.65:
			# Down to the edge itself, however the shore runs.
			for i in 12:
				if not e.motion.clear_spot(s.post+to[1]*1.1,0):
					break
				s.post += to[1]*1.1
		s.shore = to[1]
		s.quarry_place = -1
		s.stop = to[2]
		s.den = s.post
		s.home = s.post
		if woken and not e.motion.clear_spot(s.point,0):
			s.point = footing(e,s.point,to[1])
		if s.point.distance_to(s.post)>30 and e.roster.eyes.all(func(p): return p.distance_to(s.point)>UNSEEN and p.distance_to(s.post)>UNSEEN):
			s.point = s.post         # it slept while they went on
	var doing: int = s.stop
	match s.mood:
		Wild.WIND,Wild.CHARGE:
			Wild.charging(e,s,dt)
			return
		Wild.DAZED:
			s.pose = Pose.DAZED
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if s.since>.9:
				s.alert = false
				s.bold = 0
				stampede(e,s,e.motion.point)
			return
		Wild.BOLT:
			s.pose = Pose.EASY if s.since>=0 else Pose.WATCH
			if s.since>=0 and (Wild.go(e,s,s.aim,k.flee_speed,dt) or s.since>7):
				Wild.turn_to(s,Wild.LOOK)
				s.aim = s.fled
			return
	# Harmless, all of them, until a bull can't get away from somebody who keeps after him.
	# Whoever only stands there while he goes by has nothing to fear.
	var struck: bool = s.health<s.felt
	s.felt = s.health
	if k.bites and s.nerve==0:
		s.bold = s.bold+dt if d<2.6 and e.motion.velocity.length()>.4 else maxf(0,s.bold-dt*.5)
		if s.bold>2.4 or s.hurt() and d<3.6:
			s.nerve = 1
			Wild.turn_to(s,Wild.WIND)
			s.alert = true
			e.log_event("The %s lowers its head." % k.name)
			return
	if struck:
		stampede(e,s,e.motion.point)
		return
	var pace: float = e.motion.velocity.length()
	if d<k.flee_radius*Wild.loud(pace):
		if pace>4.2:
			shy(e,s,e.motion.point,9.0,k.flee_distance*.4)
			return
		# They part round somebody who stands still, as water does round a stone.
		s.pose = Pose.EASY
		var aside: Vector2 = e.motion.point.direction_to(s.point)
		Wild.go(e,s,s.point+(aside+s.shore*(.8 if doing in [DOWN,BACK] else 0.0))*3,k.patrol_speed*1.9,dt)
		return
	if s.mood==Wild.LOOK:
		s.pose = Pose.WATCH
		if s.since>2.5:
			Wild.turn_to(s,Wild.CALM)
		return
	if s.since>30 and s.hurt():
		Wild.mend(s)
	var gap: float = s.point.distance_to(s.post)
	if doing in [DOWN,BACK]:
		s.pose = Pose.EASY
		if gap>.6:
			Wild.go(e,s,s.post+s.shore*1.5,minf(k.flee_speed*.7,1.05+gap*.22),dt)
		else:
			s.pose = Pose.WATCH
		return
	if s.pause<=0 and gap>(1.2 if doing==DRINK else 3.0+3.0*part(s,3.0)):
		s.pause = 1.0
	if s.pause>0:
		s.pose = Pose.EASY
		if Wild.go(e,s,s.post,k.patrol_speed*(1.0 if gap<9 else 2.4),dt):
			s.pause = 0
		return
	if doing==DRINK:
		s.facing = s.facing.lerp(s.shore,minf(1.0,dt*3)).normalized()
	var turn := fposmod(e.roster.clock*.06+part(s,4.0),1.0)
	if doing==GRAZE and (e.roster.hour>=BEDTIME or e.roster.hour<MORNING):
		s.pose = Pose.REST if turn<.93 else Pose.WATCH
	else:
		s.pose = Pose.WATCH if turn<.18 else Pose.FEED

# Those about it start aside, and go on.
static func shy(e,s,from: Vector2,wide: float,far: float):
	for m in e.roster.list:
		if m.health<=0 or m.definition.habit!="trek" or m.mood in [Wild.BOLT,Wild.WIND,Wild.CHARGE] or m.point.distance_to(s.point)>wide:
			continue
		m.aim = Wild.way_out(e,m,from.direction_to(m.point),far*(.8+.4*part(m,5.0)),1e9)
		m.fled = from
		m.stuck = 0
		m.alert = false
		Wild.turn_to(m,Wild.BOLT)
		m.since = 0.0 if m==s else -.1-.5*part(m,6.0)

static func stampede(e,s,from: Vector2):
	shy(e,s,from,34.0,s.definition.flee_distance)
	Wild.alarm(e,s,from)

# ------------------------------------------------------------ on the water

static func wet(e,p: Vector2) -> bool:
	return e.motion.map.kind_at(p)==Ground.WATER and not e.motion.frozen(p)

# Open water, with some all round.
static func afloat(e,p: Vector2,room:=2.5) -> bool:
	if not wet(e,p):
		return false
	for i in 8:
		if not wet(e,p+Vector2.from_angle(i*TAU/8)*room):
			return false
	return true

# Where something can go that is at home on land and in the water. Between the two lies a
# strip where people get no foothold.
static func fits(e,p: Vector2) -> bool:
	if wet(e,p) or e.motion.clear_spot(p,0):
		return true
	if e.motion.map.kind_at(p) in [Ground.WATER,Ground.CLIFF] or e.motion.map.building_at(p)!=null:
		return false
	for i in 8:
		if wet(e,p+Vector2.from_angle(i*TAU/8)*1.6):
			return true
	return false

# The nearest open water to its marker, on the shore. Its marker if there is none, or it is frozen.
static func berth(e,s,room: float) -> Vector2:
	for r in range(2,60,3):
		for i in 20:
			var p: Vector2 = s.marker+Vector2.from_angle(i*TAU/20+r)*r
			if afloat(e,p,room):
				return p
	return s.marker

# Over water and dry land alike. True once there, or once it can get no further.
static func paddle(e,s,goal: Vector2,speed: float,dt: float) -> bool:
	var gap: float = s.point.distance_to(goal)
	if gap<.3:
		return true
	var next: Vector2 = s.point.move_toward(goal,speed*dt)
	if not fits(e,next):
		# Along whatever is in the way, or not at all.
		var side: Vector2 = s.point.direction_to(goal).orthogonal()*speed*dt*(1 if s.leg%2 else -1)
		next = s.point+side
		s.stuck += dt
		if s.stuck>.8 or not fits(e,next):
			s.stuck = 0
			s.leg += 1
			return true
	s.facing = turned(s.facing,s.point.direction_to(goal),dt*(3.0 if speed<1.5 else 7.0))
	s.point = next
	return false

static func turned(from: Vector2,to: Vector2,most: float) -> Vector2:
	return from.rotated(clampf(angle_difference(from.angle(),to.angle()),-most,most))

# Somewhere on open water about there, as far from somebody as may be.
static func open_water(e,s,middle: Vector2,near: float,far: float,from=null) -> Vector2:
	var best: Vector2 = s.point
	var most := -INF
	for i in 9:
		var p: Vector2 = s.point+Vector2.from_angle(Wild.roll(s)*TAU)*lerpf(near,far,Wild.roll(s))
		if p.distance_to(middle)>s.definition.patrol_reach or not afloat(e,p):
			continue
		var score: float = p.distance_to(from) if from!=null else Wild.roll(s)
		if score>most:
			most = score
			best = p
	return best

# ------------------------------------------------------------ loon

static func diver(e,s,dt: float):
	var k: Dictionary = s.definition
	if not s.settled_shore or not wet(e,s.point):
		s.settled_shore = true
		s.shore = berth(e,s,4.0)
		if not wet(e,s.shore):
			s.pose = Pose.HIDE       # the lake is ice, and it has gone to the sea
			s.settled_shore = false
			return
		s.point = s.shore+Vector2.from_angle(part(s,1.0)*TAU)*2.2
		if not wet(e,s.point):
			s.point = s.shore
		s.home = s.shore
		s.patrol_goal = s.point
	var d: float = Wild.distance(e,s)
	var loud: float = Wild.loud(e.motion.velocity.length())
	match s.mood:
		Wild.HIDDEN:
			s.pose = Pose.HIDE
			s.point = s.point.move_toward(s.aim,2.4*dt)
			if s.point.distance_to(s.aim)>.1:
				s.facing = s.point.direction_to(s.aim)
			if s.since>s.pause and s.point.distance_to(s.aim)<.1:
				# Up again, where nobody was looking.
				Wild.turn_to(s,Wild.LOOK)
				s.patrol_goal = s.point
				s.pause = 2.0
			return
		Wild.LOOK:
			s.pose = Pose.WATCH
			if s.since>2.5:
				Wild.turn_to(s,Wild.CALM)
	if s.since>.8 and d<k.flee_radius*loud:
		dive(e,s,e.motion.point)
		return
	if s.since>30 and s.hurt():
		Wild.mend(s)
	if s.mood==Wild.LOOK:
		return
	if calling(e,s):
		s.pose = Pose.CALL
		return
	if d<k.watch_radius*loud:
		# It doesn't care to be looked at: slowly further out.
		s.pose = Pose.WATCH
		if s.patrol_goal.distance_to(s.point)<.4:
			s.patrol_goal = open_water(e,s,s.shore,3.0,9.0,e.motion.point)
		swim(e,s,k.patrol_speed*1.4,dt)
		return
	if s.pause>0:
		s.pause -= dt
		s.pose = Pose.REST if Wild.by_night(e.roster.hour) and s.leg%3==0 else Pose.FEED if fposmod(s.clock+s.id%7,7.0)<1.6 else Pose.EASY
		return
	s.pose = Pose.EASY
	if swim(e,s,k.patrol_speed,dt):
		s.pause = 2.0+Wild.roll(s)*6.0
		if Wild.roll(s)<.3:
			dive(e,s)              # after a fish
		else:
			s.patrol_goal = open_water(e,s,s.shore,3.0,11.0)

static func swim(e,s,speed: float,dt: float) -> bool:
	if s.point.distance_to(s.patrol_goal)<.3:
		return true
	var way: Vector2 = s.point.direction_to(s.patrol_goal)
	s.facing = turned(s.facing,way,dt*1.6)
	var next: Vector2 = s.point+way*speed*dt
	if not wet(e,next+way*1.2):
		s.patrol_goal = s.point
		return true
	s.point = next
	return false

static func dive(e,s,from=null):
	if s.mood==Wild.HIDDEN:
		return
	s.aim = open_water(e,s,s.shore,8.0,24.0,from)
	Wild.turn_to(s,Wild.HIDDEN)
	s.pose = Pose.HIDE
	s.pause = s.definition.hide_for*(.6+.8*Wild.roll(s))

# Who calls and who answers, all night, follows from the hour and nothing else, so that
# the server and everybody who listens (audio/soundscape.gd) agree without a word being
# sent. In each stretch of the night one loon of those in earshot of each other may
# begin, and another answers a little later. lakes: [[id, where], ...], one for each den.
const STRETCH := 60.0        # seconds
const BEGINS := .5           # how many stretches of the night have a call in them
const EARSHOT := 750.0
const NEXT := 90.0           # whoever answers is at least so far from whoever called
const HELD := 2.6            # how long it holds its head up for it

static func stretch(hour: float) -> int:
	return floori(hour*HOUR/STRETCH)

static func chance(n: int,id: int,salt: int) -> float:
	return rand_from_seed(("%d:%d:%d" % [n,id,salt]).hash())[0]/4294967296.0

# [[who, seconds into the day, whether it is the mad one], ...] for one stretch.
static func calls(lakes: Array,n: int) -> Array:
	var out := []
	var begins := n*STRETCH
	if not Wild.by_night(begins/HOUR) or not Wild.by_night((begins+STRETCH)/HOUR):
		return out
	for i in lakes.size():
		var mine := chance(n,lakes[i][0],0)
		if chance(n,lakes[i][0],1)>=BEGINS:
			continue
		var first := true
		var answers := -1
		var least := 2.0
		for j in lakes.size():
			var far: float = lakes[i][1].distance_to(lakes[j][1])
			if j==i or far>EARSHOT:
				continue
			var theirs := chance(n,lakes[j][0],0)
			if theirs<mine or theirs==mine and j<i:
				first = false
				break
			if far>=NEXT and theirs<least:
				least = theirs
				answers = j
		if not first:
			continue
		var at := begins+3.0+chance(n,lakes[i][0],2)*24.0
		out.append([i,at,chance(n,lakes[i][0],3)<.16])
		if answers>=0:
			at += 5.5+4.5*chance(n,lakes[i][0],4)
			out.append([answers,at,chance(n,lakes[i][0],5)<.22])
			if chance(n,lakes[i][0],6)<.3:
				out.append([i,at+6.0+3.0*chance(n,lakes[i][0],7),false])
	return out

# One for each den of them, where its marker stands.
static func lakes(actors: Array) -> Array:
	var out := []
	for s in actors:
		if s.definition.habit=="diver" and (s.mates.is_empty() or s.mates[0]==s.place):
			out.append([s.id,s.marker,s.place])
	return out

static func calling(e,s) -> bool:
	var r = e.roster
	if not Wild.by_night(r.hour) or not s.mates.is_empty() and s.mates[0]!=s.place:
		return false
	var n := stretch(r.hour)
	if r.loons.is_empty() or r.loons[0]!=n:
		var all: Array = r.loons[2] if not r.loons.is_empty() else lakes(e.actors)
		r.loons = [n,calls(all,n),all]
	var now: float = r.hour*HOUR
	return r.loons[1].any(func(c): return r.loons[2][c[0]][2]==s.place and now>=c[1]-.4 and now<c[1]+HELD)

# ------------------------------------------------------------ beaver

const UP := 18.2             # it gets up, and turns in
const IN := 7.2
const ALONG := 60.0          # how far along the shore the slap is heard

static func abed(hour: float) -> bool:
	return hour>=IN and hour<UP

static func builder(e,s,dt: float):
	var k: Dictionary = s.definition
	if not s.settled_shore:
		s.settled_shore = true
		s.shore = berth(e,s,1.6)
		s.patrol_goal = s.point
	var d: float = Wild.distance(e,s)
	var pace: float = e.motion.velocity.length()
	match s.mood:
		Wild.WARN:
			# The tail is up, and comes down.
			s.pose = Pose.CALL if s.since<.42 else Pose.HIDE
			if s.since>.42:
				Wild.turn_to(s,Wild.HIDDEN)
			return
		Wild.HIDDEN:
			s.pose = Pose.HIDE
			s.point = s.point.move_toward(s.shore,1.5*dt)
			if s.since>k.hide_for*(.7+.6*part(s,1.0)) and not abed(e.roster.hour):
				if d<k.flee_radius*1.2:
					s.since = k.hide_for*.4
				elif wet(e,s.point):
					Wild.turn_to(s,Wild.CALM)
					s.patrol_goal = s.point
					s.pause = 0
			return
		Wild.BOLT:
			s.pose = Pose.EASY
			if paddle(e,s,s.shore,k.flee_speed,dt) or wet(e,s.point) or s.since>8:
				slap(e,s,s.fled)
			return
	if d<k.flee_radius*Wild.loud(pace):
		slap(e,s,e.motion.point)
		return
	if s.since>30 and s.hurt():
		Wild.mend(s)
	if abed(e.roster.hour):
		# Home, and in by the door nobody sees.
		s.pose = Pose.EASY
		if paddle(e,s,s.shore,k.patrol_speed*1.3,dt):
			s.pose = Pose.HIDE
			Wild.turn_to(s,Wild.HIDDEN)
			s.point = s.shore
		return
	if s.mood==Wild.LOOK or d<k.watch_radius*Wild.loud(pace):
		if s.mood!=Wild.LOOK:
			Wild.turn_to(s,Wild.LOOK)
		s.pose = Pose.WATCH
		if s.since>3 and d>=k.watch_radius*Wild.loud(pace):
			Wild.turn_to(s,Wild.CALM)
		elif s.since>7:
			s.since = 0
			Wild.turn_to(s,Wild.CALM)      # nothing in it. Back to work
			s.pause = 0
		return
	if s.pause>0:
		s.pause -= dt
		s.pose = Pose.EASY if wet(e,s.point) else Pose.FEED
		return
	s.pose = Pose.EASY
	if paddle(e,s,s.patrol_goal,k.patrol_speed*(1.25 if wet(e,s.point) else 1.0),dt):
		# Out on the water, then ashore to gnaw, then out again.
		if wet(e,s.point):
			s.pause = Wild.roll(s)*2.0
			var bank: Vector2 = s.den+Vector2.from_angle(Wild.roll(s)*TAU)*Wild.roll(s)*3.0
			s.patrol_goal = bank if Wild.roll(s)<.5 and e.motion.clear_spot(bank,0) else open_water(e,s,s.shore,5.0,14.0)
		else:
			s.pause = 7.0+Wild.roll(s)*8.0
			s.patrol_goal = s.shore+(s.den-s.shore).orthogonal().normalized()*(Wild.roll(s)-.5)*8.0
			if not wet(e,s.patrol_goal):
				s.patrol_goal = s.shore

# Once, flat on the water, and the whole shore knows.
static func slap(e,s,from: Vector2):
	if s.mood in [Wild.WARN,Wild.HIDDEN]:
		return
	if not wet(e,s.point) and s.mood!=Wild.BOLT:
		s.fled = from
		Wild.turn_to(s,Wild.BOLT)
		return
	Wild.turn_to(s,Wild.WARN)
	s.pose = Pose.CALL
	for m in e.roster.list:
		if m==s or m.health<=0 or not m.wild or m.point.distance_to(s.point)>ALONG or m.mood!=Wild.CALM:
			continue
		if m.definition.habit=="builder":
			Wild.turn_to(m,Wild.HIDDEN if wet(e,m.point) else Wild.BOLT)
			m.fled = from
		elif m.definition.habit in ["herd","flock","wary","prowler","guardian"]+HABITS and m.pose!=Pose.HIDE:
			Wild.turn_to(m,Wild.LOOK)
			m.aim = from
			m.facing = m.point.direction_to(s.point)

# ------------------------------------------------------------ otters

const STILL := .6            # slower than this somebody is standing still
const CURIOUS := 3.0         # seconds of that before the otters want to know
const SATED := 28.0          # and before they want to know again

static func romp(e,s,dt: float):
	var k: Dictionary = s.definition
	if not s.settled_shore:
		s.settled_shore = true
		s.shore = berth(e,s,1.6)
		s.patrol_goal = s.point
	var d: float = Wild.distance(e,s)
	var pace: float = e.motion.velocity.length()
	var lead = s
	for i in s.mates:
		if e.actors[i].health>0:
			lead = e.actors[i]
			break
	match s.mood:
		Wild.HIDDEN:
			s.pose = Pose.HIDE
			if s.since>k.hide_for*(.6+.7*part(s,1.0)):
				if d<k.flee_radius:
					s.since = k.hide_for*.3
				else:
					Wild.turn_to(s,Wild.LOOK)
			elif s.point.distance_to(s.shore)>.3:
				paddle(e,s,s.shore+Vector2.from_angle(part(s,2.0)*TAU)*1.2,2.6,dt)
			return
		Wild.BOLT:
			s.pose = Pose.EASY
			if s.since<0:
				s.pose = Pose.WATCH
			elif paddle(e,s,s.shore,k.flee_speed,dt) or afloat(e,s.point,.8) or s.since>8:
				Wild.turn_to(s,Wild.HIDDEN)
			return
	if d<k.flee_radius*Wild.loud(pace) and pace>2.6:
		scatter(e,s,e.motion.point)
		return
	if s.since>30 and s.hurt():
		Wild.mend(s)
	if s.mood==Wild.LOOK:
		s.pose = Pose.WATCH if wet(e,s.point)==false else Pose.EASY
		if s.since>1.2+part(s,3.0):
			Wild.turn_to(s,Wild.CALM)
		return
	if s.mood==Wild.CREEP:
		# Up to somebody who stands still: a run, a stop, upright, and a little nearer.
		if pace>STILL*2 or s.since>13+3*part(s,4.0) or d>k.watch_radius*1.4:
			Wild.turn_to(s,Wild.CALM)
			s.wary_until = e.roster.clock+SATED*(.8+.6*part(s,5.0))
			s.patrol_goal = s.shore
			return
		# Side by side, in a half ring on the side toward the water.
		var place: float = s.mates.find(s.place)-(s.mates.size()-1)*.5
		var seat: float = 2.2+.8*part(s,6.0)
		var turn: float = e.motion.point.angle_to_point(s.shore)+place*.52
		var post: Vector2 = e.motion.point+Vector2.from_angle(turn)*seat
		if s.pause>0:
			s.pause -= dt
			s.pose = Pose.WATCH
			s.facing = turned(s.facing,s.point.direction_to(e.motion.point),dt*8)
		else:
			s.pose = Pose.EASY
			if s.point.distance_to(post)<.5 or paddle(e,s,post,k.patrol_speed*1.25,dt) or fposmod(s.clock+part(s,7.0)*2,2.0)<dt:
				s.pause = .7+1.1*Wild.roll(s)
		return
	# Whoever stands still long enough is worth looking at.
	s.bold = s.bold+dt if d<k.watch_radius and pace<STILL else 0.0
	if s.bold>CURIOUS+part(s,8.0) and e.roster.clock>=s.wary_until:
		s.bold = 0
		Wild.turn_to(s,Wild.CREEP)
		return
	if s.pause>0:
		s.pause -= dt
		s.pose = [Pose.WATCH,Pose.FEED,Pose.REST][s.leg%3] if not wet(e,s.point) else Pose.EASY
		return
	s.pose = Pose.EASY
	# After the first of them, or after each other.
	if lead!=s and s.point.distance_to(lead.point)>7:
		s.patrol_goal = lead.point+Vector2.from_angle(part(s,9.0)*TAU)*1.4
	if paddle(e,s,s.patrol_goal,k.patrol_speed*(.85+.4*part(s,10.0)),dt):
		s.pause = .3+Wild.roll(s)*(1.4 if Wild.roll(s)<.7 else 3.5)
		var about: Vector2 = lead.point if lead!=s else s.shore if Wild.roll(s)<.55 else s.den
		s.patrol_goal = about+Vector2.from_angle(Wild.roll(s)*TAU)*(1.5+Wild.roll(s)*(4.0 if lead!=s else 9.0))
		if s.patrol_goal.distance_to(s.shore)>k.patrol_reach or not fits(e,s.patrol_goal):
			s.patrol_goal = s.shore

static func scatter(e,s,from: Vector2):
	for m in Wild.mates(e,s):
		if m.mood not in [Wild.BOLT,Wild.HIDDEN]:
			Wild.turn_to(m,Wild.BOLT)
			m.fled = from
			m.since = 0.0 if m==s else -.25*part(m,11.0)
	Wild.alarm(e,s,from)

# ------------------------------------------------------------ camp jay

const REST := 9.0             # so near its marker, which stands by a fire,
const SETTLED := 4.0         # and so many seconds, somebody has to rest before it comes

static func guest(e,s,dt: float):
	var k: Dictionary = s.definition
	var d: float = Wild.distance(e,s)
	var pace: float = e.motion.velocity.length()
	var by_fire: bool = d<INF and e.motion.point.distance_to(s.marker)<REST
	if not s.settled_shore:
		s.settled_shore = true
		s.shore = roost(e,s)
		s.point = s.shore
		s.patrol_goal = s.point
	if s.mood==Wild.AIR:
		s.pose = Pose.FLY
		var span: float = maxf(.7,s.fled.distance_to(s.aim)/k.flee_speed)
		var t: float = clampf(s.since/span,0,1)
		var bow: Vector2 = s.fled.direction_to(s.aim).orthogonal()*sin(t*PI)*(2.5 if s.leg%2 else -2.5)
		var next: Vector2 = s.fled.lerp(s.aim,smoothstep(-.06,1.06,t))+bow
		if next.distance_to(s.point)>.01:
			s.facing = s.point.direction_to(next)
		s.point = next
		if t>=1:
			s.point = s.aim
			s.patrol_goal = s.point
			s.pause = .6+Wild.roll(s)
			Wild.turn_to(s,Wild.CALM)
		return
	if pace>1.8 and d<k.flee_radius:
		away(e,s,e.motion.point,7.0)
		return
	if s.since>30 and s.hurt():
		Wild.mend(s)
	var visiting: bool = s.point.distance_to(s.marker)<REST+4
	if by_fire and pace<STILL:
		s.bold += dt
	elif not by_fire or pace>2.5:
		s.bold = maxf(0,s.bold-dt*.5)
	if by_fire and not visiting and s.bold>SETTLED:
		var spot := beside(e,s,2.6)
		if spot.is_finite():
			fly(s,spot)
			return
	if visiting and not by_fire and s.since>9:
		fly(s,s.shore)
		return
	if s.pause>0:
		s.pause -= dt
		if visiting and by_fire:
			s.facing = turned(s.facing,s.point.direction_to(e.motion.point).rotated(.5*sin(s.clock*1.3)),dt*6)
			s.pose = [Pose.WATCH,Pose.FEED,Pose.WATCH,Pose.CALL][s.leg%4]
		else:
			s.pose = Pose.FEED if s.leg%3 else Pose.WATCH
		return
	s.pose = Pose.EASY
	if Wild.go(e,s,s.patrol_goal,k.patrol_speed,dt):
		s.pause = .5+Wild.roll(s)*(1.8 if visiting else 4.0)
		var near: float = s.point.distance_to(e.motion.point)
		if visiting and by_fire:
			# A hop nearer, or a hop round.
			var spot := beside(e,s,maxf(1.5,minf(near,3.4)-.5))
			s.patrol_goal = spot if spot.is_finite() else s.point
		else:
			var spot: Vector2 = s.shore+Vector2.from_angle(Wild.roll(s)*TAU)*Wild.roll(s)*3.0
			s.patrol_goal = spot if not visiting and e.motion.clear_spot(spot,0) else s.point

# Among the trees, that far from the fire.
static func roost(e,s) -> Vector2:
	for i in 24:
		var p: Vector2 = s.marker+Vector2.from_angle(part(s,1.0)*TAU+i*2.4)*s.definition.patrol_reach*(1.0-.03*i)
		if e.motion.clear_spot(p,0):
			return p
	return s.marker

static func beside(e,s,far: float) -> Vector2:
	var turn: float = e.motion.point.angle_to_point(s.point)
	for i in 8:
		var p: Vector2 = e.motion.point+Vector2.from_angle(turn+(i+1)/2*.45*(1 if i%2 else -1)+(Wild.roll(s)-.5)*.6)*far
		if e.motion.clear_spot(p,0):
			return p
	return Vector2.INF

static func fly(s,to: Vector2):
	s.aim = to
	s.fled = s.point
	s.leg += 1
	Wild.turn_to(s,Wild.AIR)

static func away(e,s,from: Vector2,far: float):
	if s.mood==Wild.AIR:
		return
	for i in 10:
		var p: Vector2 = s.point+from.direction_to(s.point).rotated((i+1)/2*.4*(1 if i%2 else -1))*far
		if e.motion.clear_spot(p,0):
			fly(s,p)
			return
	fly(s,s.shore)

# What anybody does to one happens to them as well: as great a part of their own Health as
# it was of the bird's (encounter.gd blow and pierce).
static func returned(e,target,dealt: int):
	if dealt<=0 or target.definition.habit!="guest" or e.invincible:
		return
	var p = e.player
	var harm: float = p.vitality*minf(1.0,float(dealt)/target.definition.health)
	p.health = maxf(0,p.health-harm)
	p.flash = .2
	if p.health<=0:
		p.blow = harm
		p.lain = 0
		p.hands.clear()
		p.raised = null
		p.mending = 0
		e.care.release()
		e.motion.velocity = Vector2.ZERO
	e.log_event("You fall." if p.health<=0 else "You feel that yourself.")

# Nobody strikes one by walking on it. Press after one for a moment and you do.
const PRESSED := .7
static func spared(e,target) -> bool:
	if target.definition.habit!="guest":
		return false
	if e.leaned!=target.place or e.roster.clock-e.leaned_at>.2:
		e.leaned = target.place
		e.leaned_from = e.roster.clock
	e.leaned_at = e.roster.clock
	return e.leaned_at-e.leaned_from<PRESSED
