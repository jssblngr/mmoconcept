extends RefCounted

# What lives among the stones of the Blackspruce, and how it hunts. Habit "shunner"
# in data/creatures.json; wild.gd passes it on to here. Everything here runs on the
# server, or in solo play. A client draws what it is told and is told of nothing it
# couldn't see (shown).
#
# By day, stones. Some lots of them are only that, and which is which is drawn
# afresh every morning with dice no client has. By night those that aren't are up
# in the pines, where nobody sees them, and come down head first.
#
# They want what is warm and can't bear light. So they stand where a flame gives
# out, behind whatever throws a shadow, and:
#   whoever is looked at keeps still, and the others come half a step closer
#   one that nobody has looked at for a while runs in, strikes once and is gone
#   whoever steps out of the light, or whose torch goes out, has all of them
#   and when one has fallen by a light, the rest won't die for the same one: they
#   go up and wait until it moves or goes out. So nobody stands in it for ever
#   and takes them one after another.
#
# A torch that burns down (torch.gd) does all of this by as much as it still gives: it calls
# them from less far, and they stand nearer.
#
# A flame calls them from further off than somebody in the dark, and keeps them off when
# they have come. The Moon's blue light (moonlight.gd) is cold, and so is whoever stands
# in it: they are noticed only from near. While nobody else is about, the pack stands
# waiting among the stones, and turns after them. It keeps nobody off once they have
# noticed, and a flame anywhere in it undoes it.
#
# e is the encounter of the traveller it minds, as in wild.gd.

const Pose = preload("res://pose.gd")
const Clock = preload("res://clock.gd")
const HABIT := "shunner"
# Creature.mood. STONE is what lie_down leaves everybody in.
enum {STONE,WAKING=41,CLIMBING,ALOFT,DOWN,GATHER,DART,RUSH,BACK,STUNG,HOME,REEL,HAUL,WAITS}

const TORCH := 7.6           # metres a fresh torch in the hand keeps them off, with nothing between
const EMBER := 4.2           # and an ember
const COLD_NEAR := 6.0       # how near somebody in the blue light is noticed
const COLD_TURNS := 12.0     # and from where they lift their heads and turn
const COLD_ABOUT := 44.0     # one of them so near, and nobody warm: they come down and wait
const BEYOND := 3.0          # metres past the blue light in which they still show
const SLOW := 1.5            # seconds more it takes one of them that stood waiting
const ROUSED := 20.0         # seconds after they last minded somebody until cold helps again
const LOOKS := .74           # how squarely somebody faces it to be looking at it
const LOOKED := 15.0         # and from how near
const NERVE := 8.5           # seconds unwatched until it dares
const CREEP := 1.5           # metres it comes closer in that time
const INSIDE := 2.4          # seconds it bears the light
const REELS := 1.5          # seconds it reels when two people strike it in the light
const TOGETHER := 2.5       # within so many seconds, and once each time it comes in
const SOFT := [1.2,2.0]     # how much a blow counts on one in a torch's light, and near an ember
const RAISED := .5           # its arm is up for so long before it falls: the moment to move
const DROP := 4.6            # seconds down a trunk (grafted.gd DESCENT)
const CLIMB := 2.4           # and up
const FROM := .55            # how far from the bark it stands when it is down (grafted.gd OUT)
const WARY := 14.0           # how far a light must move before they try it again
const WARY_FOR := 240.0      # or how long they wait
const STING := 7.0           # seconds a stone that was struck is on its feet
const PRESSED := .9          # seconds somebody leans on a stone before it is a blow
const DARK_SIGHT := 9.0      # how far one is seen with no light at all
const PALE := 14.0           # how far off a flame its head can still be seen
const MOONSIGHT := 26.0
const PATTER := "Something patters on bark, above you."
const RUSTLE := "Out in the dark, something is dragging itself through the needles."

static func is_one(s) -> bool:
	return s.definition.habit==HABIT

# ------------------------------------------------------------ light and eyes

# What everybody's lights and eyes come to, once a tick (world.gd, coast.gd). One for a world.
class Sight:
	var fires := []           # [where, how far it reaches, whether it is an ember, how much of a fresh torch it gives]
	var people := []          # [where, facing]
	var blues := []           # [where, how far it reaches], the Moon's light on somebody
	var homes := []           # the middle of every lot of stones in the world
	var night := false
	var dark := 0.0           # as Clock.deep: 1 when the last of the daylight has gone
	var moon := 0.0
	var mornings := 0
	var clock := 0.0
	var stones := []          # the places of all of them, and among how many (dragged.gd)
	var all_of := -1
	var on := {}              # encounter -> [when, how deep in the light its traveller stands]

	# rows: [where, facing, what their torch gives (torch.gd) or 0, an ember, how hard it rains, how far their blue
	# light reaches or 0] for whoever stands.
	func look(hour: float,moonlight: float,now: float,rows: Array):
		# Only when it is as dark as it gets. While there is light to see by, somebody
		# would notice which stone goes.
		dark = Clock.deep(hour)
		var late: bool = dark>.97
		if night and not late:
			mornings += 1
		night = late
		moon = moonlight
		clock = now
		fires.clear()
		people.clear()
		blues.clear()
		for r in rows:
			if r.size()>5 and r[5]>0:
				blues.append([r[0],r[5]])
			people.append([r[0],r[1]])
			if r[3]:
				fires.append([r[0],EMBER,true,1.0])
			if r[2]:
				fires.append([r[0],TORCH*float(r[2])*(1.0-.3*clampf(r[4],0,1)),false,float(r[2])])

	# Whether whoever stands here is as cold as the light on them. Not with a flame in it.
	func cold(p: Vector2) -> bool:
		for b in blues:
			if p.distance_to(b[0])<=b[1] and fires.all(func(f): return f[0].distance_to(b[0])>b[1]):
				return true
		return false

# How far this one's blue light reaches (moonlight.gd shown), if it stands on them fully.
static func blue(shown_: Array) -> float:
	return shown_[1] if shown_ and shown_[0]>.5 else 0.0

# How deep in the light somewhere lies, in metres, or 0. A trunk or a rock between
# throws a shadow, and they know how to use one.
static func lit(motion,sight: Sight,p: Vector2) -> float:
	var best := 0.0
	for f in sight.fires:
		var deep: float = f[1]-p.distance_to(f[0])
		if deep>best and not shaded(motion,f[0],p):
			best = deep
	return best

static func shaded(motion,from: Vector2,to: Vector2) -> bool:
	var far := from.distance_to(to)
	if far<1.6:
		return false
	for part in [.2,.45,.7,.92]:
		for o: Vector3 in motion.near(from.lerp(to,part)):
			var at := Vector2(o.x,o.y)
			# Whatever either of them stands right beside hides neither.
			if at.distance_to(from)<o.z+.3 or at.distance_to(to)<.6:
				continue
			if Geometry2D.get_closest_point_to_segment(at,from,to).distance_to(at)<o.z*.75:
				return true
	return false

# How deep in the light the traveller it minds is standing.
static func covered(e) -> float:
	var sight: Sight = e.roster.sight
	var who: int = e.get_instance_id()
	var known = sight.on.get(who)
	if known==null or sight.clock-known[0]>.12 or sight.clock<known[0]:
		if sight.on.size()>400:
			sight.on.clear()
		known = [sight.clock,lit(e.motion,sight,e.motion.point)]
		sight.on[who] = known
	return known[1]

static func watched(sight: Sight,s) -> bool:
	for p in sight.people:
		var d: float = p[0].distance_to(s.point)
		if d<LOOKED and p[1].dot(p[0].direction_to(s.point))>LOOKS:
			return true
	return false

# How much further off somebody seems than they are, when it chooses among several:
# out of the light, looking away, holding an ember (world.gd advance).
static func seems(e,s,p: Vector2,facing: Vector2) -> float:
	var out := 0.0
	if covered(e)>0:
		out += 7.0
	if facing.dot(p.direction_to(s.point))>LOOKS:
		out += 3.0
	for f in e.roster.sight.fires:
		if f[2] and f[0]==p:
			out -= 12.0
	return out

# Whether whoever looks from here would see it, so that nobody's own computer knows
# more than they do. By day a stone is a stone, whichever kind.
static func shown(s,from: Vector2,sight: Sight) -> bool:
	return not s.unseen and seen_at(s.point,from,sight)

static func seen_at(p: Vector2,from: Vector2,sight: Sight) -> bool:
	if not sight.night:
		return true
	var d: float = from.distance_to(p)
	if d<=DARK_SIGHT or d<MOONSIGHT*sight.moon:
		return true
	for f in sight.fires:
		if f[0].distance_to(p)<PALE*f[3]:
			return true
	for b in sight.blues:
		if b[0].distance_to(p)<b[1]+BEYOND:
			return true
	return false

# Whether any that this one can see is up and near them (vista.gd). For a client as well,
# which goes by what it has been told.
static func about(fight,p: Vector2) -> bool:
	if fight==null:
		return false
	for s in fight.roster.list:
		if s.definition.habit==HABIT and s.health>0 and not s.hidden and not s.unseen and s.pose!=Pose.HIDE and s.point.distance_to(p)<22.0:
			return true
	return false

# ------------------------------------------------------------ minding somebody

static func heeds(s,p: Vector2,sight: Sight) -> bool:
	if not sight.night or s.decoy:
		return s.mood==STUNG and p.distance_to(s.point)<8.0
	var k: Dictionary = s.definition
	var far: float = k.watch_radius
	if sight.blues and s.roused<sight.clock and sight.cold(p):
		far = COLD_NEAR
	for f in sight.fires:
		if f[0].distance_to(p)<.1:
			far = maxf(far,k.ember_radius if f[2] else k.torch_radius*f[3])
			# One flame between two lots of stones calls the nearer one only.
			if not nearest_home(s,p,sight):
				return false
	return p.distance_to(s.point)<far and p.distance_to(s.home)<k.leash

static func nearest_home(s,p: Vector2,sight: Sight) -> bool:
	var mine := INF
	for h: Vector2 in sight.homes:
		mine = minf(mine,h.distance_to(s.home))
	for h: Vector2 in sight.homes:
		if h.distance_to(s.home)>mine+1.0 and h.distance_to(p)<s.home.distance_to(p)-14.0:
			return false
	return true

# The whole pack minds somebody now: whoever is cold is as good as warm for a while.
static func rouse(e,s):
	var until: float = e.roster.sight.clock+ROUSED
	if s.roused<until-1.0:
		for m in pack(e,s):
			m.roused = until

static func keeps(s,p: Vector2) -> bool:
	var k: Dictionary = s.definition
	return p.distance_to(s.point)<=k.give_up_distance and p.distance_to(s.home)<=k.leash

static func distance(e,s) -> float:
	return s.point.distance_to(e.motion.point) if e.motion.storey==0 and e.player.health>0 else INF

# ------------------------------------------------------------ which are stones

static func lead(e,s):
	return e.actors[s.mates[0]] if s.mates else s

# Drawn for the whole den, and only while all of it lies there in daylight.
static func draw_lots(e,s):
	var first = lead(e,s)
	var sight: Sight = e.roster.sight
	if first.cast==sight.mornings or sight.night and first.cast>=0:
		return
	for i in s.mates:
		var m = e.actors[i]
		if m.health>0 and (m.unseen or m.mood!=STONE):
			return
	first.cast = sight.mornings
	var dice := RandomNumberGenerator.new()
	dice.seed = ("%d:%d:%d:stones" % [e.roster.secret,first.id,sight.mornings]).hash()
	var n: int = s.mates.size()
	# A larger lot has a larger pack in it: deep in the forest (tools/penobay/deep.py).
	var real := dice.randi_range(5,7) if n>=LARGE else mini(dice.randi_range(3,5),n if n<4 else n/2)
	var left := Array(s.mates)
	for i in n:
		var at := dice.randi()%left.size()
		e.actors[left[at]].decoy = i>=real
		left.remove_at(at)

# Those of its den that aren't stones and still stand.
static func pack(e,s) -> Array:
	var out := []
	for i in s.mates:
		var m = e.actors[i]
		if m.health>0 and not m.decoy:
			out.append(m)
	return out

static func folded(s) -> bool:
	return is_one(s) and (s.mood==STONE and not s.unseen)

# Room for a stone near its marker, not on top of a tree, another stone or whoever
# lives there (encounter.gd settle).
static func room(e,s) -> Vector2:
	for i in 32:
		var p: Vector2 = s.habitat+Vector2.from_angle(i*2.4+s.id%7)*(.8+.35*i)
		if not e.motion.clear_spot(p,0):
			continue
		if Array(s.mates).any(func(k): return e.actors[k]!=s and e.actors[k].habitat.distance_to(p)<s.definition.radius*2+.1):
			continue
		if Array(s.near).any(func(k): return e.actors[k]!=s and e.actors[k].health>0 and not e.actors[k].unplaced and e.actors[k].point.distance_to(p)<s.definition.radius+e.actors[k].definition.radius+.1):
			continue
		return p
	return s.marker

# Where the i-th of a den lies: anyhow, never in a ring.
const APART := 1.3
const LARGE := 12            # stones in a lot, from which more of them wake
static func scattered(name_: String,i: int) -> Vector2:
	var a := fposmod(sin((name_+str(i)).hash()%9973*.37)*43758.5453,1.0)
	var p := Vector2.from_angle(i*2.39996+a*1.5)*(2.2+2.1*sqrt(i*1.6)+a*1.8)
	# Further out where one lies already.
	var j := 0
	while j<i:
		if p.distance_to(scattered(name_,j))<APART:
			p += p.normalized()*.4
			j = 0
		else:
			j += 1
	return p

# ------------------------------------------------------------ the pines

static var _pines := {}         # 16 m square -> [Vector3(east, north, half the trunk)]
const SQUARE := 16.0

static func pines(p: Vector2,far: float) -> Array:
	if not _pines:
		_pines[Vector2i.MAX] = []
		for row in JSON.parse_string(FileAccess.get_file_as_string("res://world/pines.json")):
			_pines.get_or_add(Vector2i((Vector2(row[0],row[1])/SQUARE).floor()),[]).append(Vector3(row[0],row[1],row[2]))
	var out := []
	var around := ceili(far/SQUARE)
	var middle := Vector2i((p/SQUARE).floor())
	for x in range(-around,around+1):
		for y in range(-around,around+1):
			for t: Vector3 in _pines.get(middle+Vector2i(x,y),[]):
				if Vector2(t.x,t.y).distance_to(p)<=far:
					out.append(t)
	return out

# The foot of a trunk, on the side that looks at them.
static func foot(tree: Vector3,toward: Vector2) -> Vector2:
	var at := Vector2(tree.x,tree.y)
	return at+at.direction_to(toward)*(tree.z+FROM)

# A pine to come down, out of the light and not too near, that no other has.
static func perch(e,s,mates: Array) -> Vector2:
	var there: Vector2 = e.motion.point
	var sight: Sight = e.roster.sight
	var best := INF
	var found := Vector2.INF
	for tree in pines(there,17.0):
		var p := foot(tree,there)
		var d := p.distance_to(there)
		if d<4.5 or lit(e.motion,sight,p)>0 or not e.motion.clear_spot(p,0):
			continue
		if mates.any(func(m): return m!=s and (m.post.distance_to(p)<1.2 and m.mood in [ALOFT,DOWN] or m.point.distance_to(p)<1.2 and not m.unseen)):
			continue
		# Nearest first, and rather behind them than before.
		var score: float = absf(d-8.0)+4.0*maxf(0,e.player.facing.dot(there.direction_to(p)))
		if score<best:
			best = score
			found = p
	return found

# ------------------------------------------------------------ the night and the day

static func turn_to(s,mood: int):
	s.mood = mood
	s.since = 0.0

static func roll(s) -> float:
	s.leg += 1
	return fposmod(sin(float(s.id%9973)*12.9898+s.leg*78.233)*43758.5453,1.0)

static func mend(s):
	s.health = s.definition.health
	s.forget_fight()

static func face(s,p: Vector2,dt: float,rate:=6.0):
	var a: float = lerp_angle(s.facing.angle(),s.point.direction_to(p).angle(),minf(1,dt*rate))
	s.facing = Vector2.from_angle(a)

static func advance(e,s,dt: float):
	draw_lots(e,s)
	var sight: Sight = e.roster.sight
	if sight.homes.is_empty():
		for den in e.motion.map.dens:
			if den.creature==s.definition.get("kind","grafted"):
				sight.homes.append(den.at)
	if s.decoy:
		s.alert = false
		s.unseen = false
		s.mood = STONE
		s.pose = Pose.HIDE
		s.point = s.den
		return
	s.since += dt
	s.cooldown = maxf(0,s.cooldown-dt)
	if s.mood==HAUL:
		if sight.clock-s.hauled<.3:
			return               # dragged.gd moves it
		turn_to(s,BACK)
	if s.mood==STUNG:
		stung(e,s,dt)
	elif sight.night:
		night(e,s,dt,sight)
	else:
		day(e,s,dt,sight)

static func nobody_by(sight: Sight,p: Vector2,far: float) -> bool:
	return sight.people.all(func(q): return q[0].distance_to(p)>far)

static func lie(s):
	s.unseen = false
	s.alert = false
	s.point = s.den
	turn_to(s,STONE)
	s.pose = Pose.HIDE
	mend(s)

static func day(e,s,dt: float,sight: Sight):
	s.alert = false
	if s.mood==STONE and not s.unseen and s.point.distance_squared_to(s.den)<.01:
		s.pose = Pose.HIDE
		return
	# Back in its place at once when nobody is by to see which stone comes back.
	# One that lay down to sleep on its way (encounter.gd lie_down) does the same.
	if nobody_by(sight,s.den,14.0 if sight.dark>.9 else 50.0) and (s.unseen or nobody_by(sight,s.point,50.0)):
		lie(s)
		return
	if s.unseen:
		return
	s.pose = Pose.EASY
	if s.mood!=HOME:
		turn_to(s,HOME)
	if go(e,s,s.den,3.4,dt) or s.since>40:
		lie(s)

# Somebody has struck a stone, and it wasn't one.
static func stung(e,s,dt: float):
	var d := distance(e,s)
	if s.since>STING or d>9.0:
		s.alert = false
		if e.roster.sight.night:
			turn_to(s,BACK)
		else:
			turn_to(s,HOME)
		return
	if s.since<0:
		return
	s.alert = true
	strike_at(e,s,dt,d,4.4)

# Go for them, arm up first. True once the blow has fallen.
static func strike_at(e,s,dt: float,d: float,speed: float) -> bool:
	var k: Dictionary = s.definition
	face(s,e.motion.point,dt,9.0)
	if s.lunge>.2:
		s.nerve = 0
		return true
	if d>k.hold_off+.1:
		s.pose = Pose.CHARGE
		s.nerve = 0
		s.cooldown = maxf(s.cooldown,.05)
		e.move_creature(s,e.motion.point,minf(speed*dt,d-k.hold_off))
	elif s.nerve==0:
		s.nerve = 1
		s.cooldown = maxf(s.cooldown,RAISED)
		s.pose = Pose.WARN
	return false

static func night(e,s,dt: float,sight: Sight):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var mates := pack(e,s)
	var first = lead(e,s)
	var there: Vector2 = e.motion.point
	var minds: bool = d<INF and heeds(s,there,sight)
	var deep := covered(e) if minds else 0.0
	if minds:
		rouse(e,s)
	# One of them fell by a light, or was shot at from one: not that light again.
	var wary: bool = first.wary_until>sight.clock
	if wary and minds and first.wary_at!=Vector2.INF and (first.wary_at.distance_to(there)>WARY or deep<=0):
		first.wary_until = 0.0
		wary = false
	match s.mood:
		STONE,HOME:
			if s.unseen or not sight.people.any(func(q): return shown(s,q[0],sight)):
				s.unseen = true
				s.alert = false
				turn_to(s,ALOFT)
				s.post = Vector2.INF
				return
			s.pose = Pose.HIDE
			if s.since>2.0+5.0*fposmod(s.id*.6180339,1.0):
				turn_to(s,WAKING)
		WAKING:
			s.pose = Pose.WATCH
			face(s,there,dt,2.0)
			if s.since>1.5:
				turn_to(s,BACK if lit(e.motion,sight,s.point)>0 else GATHER if minds or not cold_about(sight,s.den) else WAITS)
		WAITS: waits(s,dt,minds,sight,mates.find(s))
		ALOFT: aloft(e,s,dt,mates,first,minds and not wary,deep)
		DOWN:
			s.pose = Pose.CLIMB
			if s.since>=DROP:
				turn_to(s,GATHER)
				s.reeled = false
				s.bold = -.15*roll(s)
		CLIMBING:
			s.alert = false
			if s.post==Vector2.INF:
				s.post = way_up(e,s,there)
				s.nerve = 0
			if s.nerve==0:
				s.pose = Pose.CHARGE
				if s.post==Vector2.INF:
					# No pine: away into the dark until nobody sees it.
					var off: Vector2 = s.point+there.direction_to(s.point)*4.0
					go(e,s,off,k.flee_speed,dt)
					if s.since>1.0 and not sight.people.any(func(q): return shown(s,q[0],sight)) or s.since>9.0:
						vanish(s)
				elif go(e,s,s.post,k.flee_speed,dt) or s.since>7.0:
					s.nerve = 1
					s.since = 0.0
					s.point = s.post
					s.facing = nearest_trunk(s.post).direction_to(s.post)
			else:
				s.pose = Pose.MOUNT
				if s.since>CLIMB:
					vanish(s)
		GATHER: gather(e,s,dt,d,mates,first,minds,wary,deep,sight)
		DART:
			var in_light := lit(e.motion,sight,s.point)
			if s.lunge>.2 or not minds or s.since>INSIDE+1.2 or in_light>TORCH-1.0 and s.since>INSIDE:
				turn_to(s,BACK)
				s.alert = false
				return
			s.alert = true
			strike_at(e,s,dt,d,k.chase_speed*1.12)
		RUSH:
			if wary:
				s.alert = false
				s.post = Vector2.INF
				turn_to(s,CLIMBING)
			else:
				rush(e,s,dt,d,mates,first,minds,deep,sight)
		REEL:
			s.alert = false
			s.pose = Pose.DAZED
			if s.since>REELS:
				turn_to(s,BACK)
		BACK:
			s.alert = false
			s.pose = Pose.CHARGE if s.since>.12 else Pose.EASY
			var from := nearest_fire(sight,s.point,there)
			var away: Vector2 = s.point+from.direction_to(s.point)*3.0
			if s.lunge<=0:
				go(e,s,away,k.flee_speed,dt)
			if lit(e.motion,sight,s.point)<=0 and s.since>.7 or s.since>5.0:
				s.bold = -.5*roll(s)
				if wary:
					s.post = Vector2.INF
					turn_to(s,CLIMBING)
				else:
					turn_to(s,GATHER)
					s.reeled = false
		_:
			turn_to(s,BACK)

static func vanish(s):
	s.unseen = true
	s.alert = false
	s.post = Vector2.INF
	turn_to(s,ALOFT)

static func nearest_fire(sight: Sight,p: Vector2,other: Vector2) -> Vector2:
	var best := INF
	var at := other
	for f in sight.fires:
		if f[0].distance_to(p)<best:
			best = f[0].distance_to(p)
			at = f[0]
	return at

static func nearest_trunk(p: Vector2) -> Vector2:
	var best := INF
	var at := p+Vector2.DOWN
	for t in pines(p,3.0):
		if Vector2(t.x,t.y).distance_to(p)<best:
			best = Vector2(t.x,t.y).distance_to(p)
			at = Vector2(t.x,t.y)
	return at

static func way_up(e,s,there: Vector2) -> Vector2:
	var best := INF
	var found := Vector2.INF
	for t in pines(s.point,14.0):
		var p := foot(t,s.point)
		var score: float = p.distance_to(s.point)-.7*p.distance_to(there)
		if p.distance_to(there)>4.0 and e.motion.clear_spot(p,0) and score<best:
			best = score
			found = p
	return found

static func sight_clock(e) -> float:
	return e.roster.sight.clock

# In the trees, where nobody sees it and it can't be reached.
static func aloft(e,s,dt: float,mates: Array,first,minds: bool,deep: float):
	var there: Vector2 = e.motion.point
	s.unseen = true
	s.alert = false
	s.pose = Pose.HIDE
	if s.since>7.0 and s.hurt():
		mend(s)
	if not minds:
		s.post = Vector2.INF
		s.point = s.point.move_toward(s.den,4.0*dt)
		var sight: Sight = e.roster.sight
		if s.since>1.0 and sight.blues and s.roused<sight.clock and cold_about(sight,s.den) and unseen_by_all(sight,s.den):
			s.point = s.den
			s.unseen = false
			turn_to(s,WAITS)
			s.pose = Pose.EASY
		return
	var order := mates.find(s)
	if s.post==Vector2.INF or lit(e.motion,e.roster.sight,s.post)>0 or s.post.distance_to(there)>18.0:
		s.post = perch(e,s,mates)
		if s.post==Vector2.INF:
			# Nowhere to come down: on its own hands then, from where it is dark.
			var way := Vector2.from_angle(TAU*order/maxi(1,mates.size())+first.id%7)
			for far in [15.0,18.0,12.0]:
				var p: Vector2 = there+way*far
				if e.motion.clear_spot(p,0) and lit(e.motion,e.roster.sight,p)<=0:
					s.point = s.point.move_toward(p,6.0*dt)
					if s.point.distance_to(p)<.3 and sight_clock(e)-first.heard>25.0:
						first.heard = sight_clock(e)
						e.cries.append([s.point,20.0,RUSTLE])
						s.since = 2.5-order
					if s.point.distance_to(p)<.3 and s.since>5.0+order:
						s.unseen = false
						turn_to(s,GATHER)
						s.bold = 0.0
					return
			return
	s.point = s.point.move_toward(s.post,6.0*dt)
	if s.point.distance_to(s.post)>.05:
		s.nerve = 0
		return
	# There. It is heard before it is seen.
	if s.nerve==0:
		s.nerve = 1
		s.since = 0.0
		if e.roster.sight.clock-first.heard>25.0:
			first.heard = e.roster.sight.clock
			e.cries.append([s.point,21.0,PATTER])
	elif s.since>2.4+1.3*order*(1.0 if deep>0 else .6):
		s.unseen = false
		s.facing = nearest_trunk(s.post).direction_to(s.post)
		s.point = s.post
		turn_to(s,DOWN)
		s.pose = Pose.CLIMB

static func cold_about(sight: Sight,p: Vector2) -> bool:
	return sight.people.any(func(q): return q[0].distance_to(p)<COLD_ABOUT and sight.cold(q[0]))

static func unseen_by_all(sight: Sight,p: Vector2) -> bool:
	return not sight.people.any(func(q): return seen_at(p,q[0],sight))

# On its hands among the stones, with nobody warm about. It knows that something is
# there, and not what.
static func waits(s,dt: float,minds: bool,sight: Sight,order: int):
	s.alert = false
	if minds:
		# It was at rest. In the dark they would still have to come down: whoever blunders
		# into them by blue light is not to be worse off for it.
		turn_to(s,WAKING)
		s.since = -SLOW-.5*order
		s.bold = 0.0
		return
	var best := INF
	var there := Vector2.ZERO
	for q in sight.people:
		if q[0].distance_to(s.point)<best:
			best = q[0].distance_to(s.point)
			there = q[0]
	s.pose = Pose.WATCH if best<COLD_TURNS else Pose.EASY
	if best<COLD_TURNS:
		face(s,there,dt,2.2)
	if cold_about(sight,s.den):
		s.since = 0.0
	elif s.since>3.0 and unseen_by_all(sight,s.point):
		vanish(s)

# Its place on the edge of what the flame lights: from outside inward along its own
# bearing, and through every shadow, until the light begins.
static func edge(e,s,order: int,many: int,first,sight: Sight) -> Vector2:
	var there: Vector2 = e.motion.point
	var turn: float = sight.clock*.05*(1 if first.id%2 else -1)+first.id%7
	var way := Vector2.from_angle(turn+TAU*order/maxi(1,many))
	var far := TORCH+1.0
	while far>3.2 and lit(e.motion,sight,there+way*(far-.6))<=0:
		far -= .6
	return there+way*(far-CREEP*clampf(s.bold,0,1))

static func gather(e,s,dt: float,d: float,mates: Array,first,minds: bool,wary: bool,deep: float,sight: Sight):
	var k: Dictionary = s.definition
	s.alert = false
	if not minds:
		s.pose = Pose.EASY
		if s.since>4.0:
			s.post = Vector2.INF
			turn_to(s,CLIMBING)
		return
	if wary:
		s.post = Vector2.INF
		turn_to(s,CLIMBING)
		return
	if deep<=0:
		# Out of the light. A breath, and then all of them.
		s.stuck = 0.0
		s.pose = Pose.WATCH
		if s.since>.5+.25*mates.find(s) or d<4.0:
			turn_to(s,RUSH)
			s.nerve = 0
			s.cooldown = maxf(s.cooldown,k.wake_delay)
			if first.quiet<sight.clock:
				first.quiet = sight.clock+30.0
				e.log_event("They come.")
		return
	var seen := watched(sight,s)
	if seen:
		s.bold = maxf(-.2,s.bold-dt*.25)
	else:
		s.bold += dt/NERVE*(.75+.5*fposmod(s.id*.6180339,1.0))
	if s.looks_at<sight.clock:
		s.looks_at = sight.clock+.3
		s.post = edge(e,s,mates.find(s),mates.size(),first,sight)
	var off: float = s.point.distance_to(s.post)
	# Caught in it: out first.
	if lit(e.motion,sight,s.point)>CREEP+.8:
		turn_to(s,BACK)
		return
	if off>.5 and not (seen and off<3.0):
		s.pose = Pose.STALK if off<3.0 else Pose.CHARGE
		go(e,s,s.post,1.1 if off<3.0 else k.chase_speed*.8,dt)
	else:
		s.pose = Pose.WATCH
	face(s,e.motion.point,dt)
	# Unwatched long enough. One at a time, or two when there are many of them.
	if s.bold>=1.0:
		var out := mates.filter(func(m): return m.mood in [DART,RUSH]).size()
		if out<(2 if mates.size()>=5 else 1) and first.quiet<sight.clock:
			first.quiet = sight.clock+1.6
			s.bold = 0.0
			s.nerve = 0
			s.cooldown = 0.0
			turn_to(s,DART)

static func rush(e,s,dt: float,d: float,mates: Array,first,minds: bool,deep: float,sight: Sight):
	var k: Dictionary = s.definition
	if not minds or not keeps(s,e.motion.point):
		s.alert = false
		turn_to(s,GATHER)
		return
	# Back in the light, or a light has come to them.
	if deep>.6:
		s.stuck += dt
		if s.stuck>.35:
			turn_to(s,BACK)
			s.alert = false
			return
	else:
		s.stuck = 0.0
	s.alert = true
	var order := mates.find(s)
	var turn := int(sight.clock/1.7)
	var in_now: bool = (order+turn)%maxi(1,mates.size())<2
	if in_now or d<k.hold_off+.35 or s.nerve==1:
		if strike_at(e,s,dt,d,k.chase_speed):
			s.pose = Pose.CHARGE
	else:
		# Round them, close, until it is its turn.
		var way := Vector2.from_angle(sight.clock*.5+TAU*order/maxi(1,mates.size()))
		var post: Vector2 = e.motion.point+way*3.1
		s.pose = Pose.STALK if d<6 else Pose.CHARGE
		s.cooldown = maxf(s.cooldown,.05)
		e.move_creature(s,post,minf(k.chase_speed*(1.0 if d>5 else .6)*dt,s.point.distance_to(post)))
		face(s,e.motion.point,dt)

# Walk toward somewhere, round what is in the way. True once there.
static func go(e,s,goal: Vector2,speed: float,dt: float) -> bool:
	if s.point.distance_to(goal)<.35:
		return true
	var before: Vector2 = s.point
	e.move_creature(s,goal,speed*dt)
	if before.distance_to(s.point)<speed*dt*.25:
		var side: Vector2 = s.point.direction_to(goal).orthogonal()*(1 if s.id%2 else -1)
		e.move_creature(s,s.point+side*2.0,speed*dt)
		if before.distance_to(s.point)<speed*dt*.25:
			e.move_creature(s,s.point-side*2.0,speed*dt)
	return false

# ------------------------------------------------------------ being struck

# A blow on a stone. True if that is all it was.
static func rung(e,s,who: String) -> bool:
	if not folded(s):
		return false
	e.log_event("Your blow rings off the stone.")
	if s.decoy or who!="" and s.quarry!="" and s.quarry!=who:
		return true
	# It wasn't one. Those lying by it get up too, one after another.
	var n := 0
	for m in pack(e,s):
		if folded(m) and m.point.distance_to(s.point)<9.0:
			turn_to(m,STUNG)
			m.since = -.45-.35*n
			m.quarry = who
			m.nerve = 0
			m.cooldown = 0.0
			n += 1
	return true

# What light does to one of them: a blow counts for more, and when a second person strikes
# it, it reels. That is a company's chance: let one in, and fall on it together.
static func softened(e,s) -> float:
	if not is_one(s):
		return 1.0
	var sight: Sight = e.roster.sight
	for f in sight.fires:
		if f[2] and f[0].distance_to(s.point)<EMBER:
			return SOFT[1]
	return SOFT[0] if lit(e.motion,sight,s.point)>.5 else 1.0

static func struck(e,s,who: String):
	rouse(e,s)
	var now: float = e.roster.sight.clock
	var other: bool = s.last_by!=who and now-s.last_at<TOGETHER
	s.last_by = who
	s.last_at = now
	if other and s.health>0 and not s.reeled and s.mood in [DART,RUSH,BACK,GATHER] and lit(e.motion,e.roster.sight,s.point)>.5:
		s.reeled = true
		s.alert = false
		turn_to(s,REEL)

# One of them has fallen (encounter.gd fell).
static func fallen(e,s):
	var sight: Sight = e.roster.sight
	var first = lead(e,s)
	var left := pack(e,s).filter(func(m): return m!=s)
	var by_light := covered(e)>0 or lit(e.motion,sight,s.point)>0
	if by_light or left.size()<2:
		first.wary_until = sight.clock+(WARY_FOR if by_light else 60.0)
		first.wary_at = e.motion.point if by_light else Vector2.INF
		e.log_event("Everything goes up into the trees." if left else "It is very quiet.")

# Shot at. They don't stand there to be shot.
static func shot(e,s):
	if folded(s):
		return
	rouse(e,s)
	var first = lead(e,s)
	first.wary_until = maxf(first.wary_until,e.roster.sight.clock+35.0)
	first.wary_at = e.motion.point
	for m in pack(e,s):
		if m.mood in [GATHER,DOWN,DART,BACK,HAUL]:
			m.alert = false
			m.post = Vector2.INF
			turn_to(m,CLIMBING)
