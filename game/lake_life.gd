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
	match s.definition.habit:
		"trek": trek(e,s,dt)

# An arrow or a blow has found it, or gone close by.
static func provoke(e,s):
	match s.definition.habit:
		"trek": stampede(e,s,e.motion.point)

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
	# Harmless, all of them, until a bull can't get away from somebody.
	var struck: bool = s.health<s.felt
	s.felt = s.health
	if k.bites and s.nerve==0:
		s.bold = s.bold+dt if d<2.6 else maxf(0,s.bold-dt*.5)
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
