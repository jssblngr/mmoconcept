extends RefCounted

# SPOILERS. The lost lights that a healer brings home (data/strays.json), one after
# another and in any order. The server steps this, or solo play, and it is the only one
# that knows whose light is whose: everybody near is told that there is a light, and
# where, as with somebody who has fallen (wisp.gd about).
#
# It can't be lost and it can't be hurt: it is in no list that a creature or a blade looks
# at. A torch or an ember hides it until that is out again. Whoever falls, leaves or is
# overtaken by the morning finds it back where it waited, and what is done stays done.

const Content = preload("res://content.gd")
const Clock = preload("res://clock.gd")
const Loan = preload("res://loan.gd")
const Moonlight = preload("res://moonlight.gd")
const Residents = preload("res://residents.gd")
static var DATA: Dictionary = Content.data("strays")
static var LIGHTS: Array = DATA.lights
static var WORDS: Dictionary = DATA.words
const LOST: int = preload("res://wisp.gd").LOST
const KEY := "stray "         # a question about one of them, before its id
const QUICK := 10.0           # metres a second, faster than anybody runs
const RIGHT := .3             # how nearly they have to go its way for it to stay ahead,
const SURE := .55             # and for it to come there
const JUMPED := 25.0          # whoever is suddenly this far off has gone some other way
const SINKS := 3.0            # seconds it takes over the water
const OUT := 7.0              # and metres
const FAR := 60.0             # it stops waiting for somebody who has gone this far
const STIR := .5              # metres somebody who stands still may be jostled
const ASIDE := 2.2            # metres somebody makes room

enum {WAITS,GOES,HOME}

# One of them, for one healer.
class Stray:
	var id := ""
	var number := 0
	var mode := WAITS
	var shown := true          # false while they have a light of their own
	var at := Vector2.ZERO
	var last := Vector2.ZERO   # where its healer was
	var spot := Vector2(INF,INF)   # and where they have stood
	var right := false         # whether they are on the way it wants
	var near := true           # and near enough to it for the animals to make way
	var still := 0.0           # for so long
	var time := 0.0
	var hidden := false        # whether they have been told why

var out := {}                 # who -> Stray
var _aside := {}              # resident -> how far they have made room

# ---------------------------------------------------------------- what is kept

# asked: whether the keeper has told them. done: which are home. heard: who has said
# something about it already.
static func blank() -> Dictionary:
	return {"asked":false,"done":[],"heard":[]}

static func bare(book) -> bool:
	return not book.strays.asked

static func read(saved) -> Dictionary:
	var it := blank()
	if saved is Dictionary and saved.get("asked") is bool and saved.asked:
		it.asked = true
		for key in ["done","heard"]:
			var list = saved.get(key)
			for one in list if list is Array else []:
				if one is String and one not in it[key] and it[key].size()<16 and (key=="heard" or find(one)):
					it[key].append(one)
	return it

static func find(id: String) -> Dictionary:
	for one in LIGHTS:
		if one.id==id:
			return one
	return {}

# Whether they are on it: told, and not done with it.
static func on(book) -> bool:
	return book.strays.asked and book.strays.done.size()<LIGHTS.size() and Loan.part(book,Loan.FLOURISH)>0 and book.has_ember() and Loan.may_learn(book,Loan.FLOURISH)==Loan.NOT_YET

# ---------------------------------------------------------------- the keeper

# What the keeper adds to "not yet". From then on the lights are there for them.
static func tell(book) -> String:
	var new: bool = not book.strays.asked
	book.strays.asked = true
	return WORDS.tells if new else WORDS.again

static func offers(book,id: String) -> Array:
	return LIGHTS.filter(func(one): return one.id not in book.strays.done).map(func(one): return [KEY+one.id,one.ask]) if id==DATA.keeper and on(book) else []

static func answer(book,id: String,key: String) -> String:
	return find(key.trim_prefix(KEY)).says if offers(book,id).any(func(o): return o[0]==key) else ""

# ---------------------------------------------------------------- on the way

static func at_start(one: Dictionary) -> Vector2:
	return one.way[0]

# How far along its way the nearest point to p is, in metres.
static func along(way: Array,p: Vector2) -> float:
	var best := INF
	var there := 0.0
	var gone := 0.0
	for i in range(1,way.size()):
		var near := Geometry2D.get_closest_point_to_segment(p,way[i-1],way[i])
		var d := near.distance_squared_to(p)
		if d<best:
			best = d
			there = gone+way[i-1].distance_to(near)
		gone += way[i-1].distance_to(way[i])
	return there

static func place(way: Array,far: float) -> Vector2:
	for i in range(1,way.size()):
		var leg: float = way[i-1].distance_to(way[i])
		if far<=leg:
			return way[i-1].lerp(way[i],maxf(0,far)/maxf(leg,.01))
		far -= leg
	return way[-1]

# Where it goes to show the way: a few steps along it. For somebody who is off it, back
# towards it, and round whatever is between.
static func ahead(way: Array,p: Vector2,motion) -> Vector2:
	var far := along(way,p)
	var off := place(way,far).distance_to(p)
	if off<DATA.ahead*.6:
		return place(way,far+DATA.ahead)
	var towards := p.direction_to(place(way,far+maxf(DATA.ahead,off*.7)))
	for turn: float in [0.0,.35,-.35,.7,-.7,1.05,-1.05,1.5,-1.5,2.0,-2.0]:
		var to := towards.rotated(turn)
		if [1.0,2.0,3.0,4.0,5.0].all(func(d): return motion.clear_spot(p+to*d)):
			return p+to*DATA.ahead
	return p+towards*DATA.ahead

# The water beyond the end of its way.
static func water(way: Array) -> Vector2:
	return way[-1]+way[-2].direction_to(way[-1])*OUT

# Every step while any is about. people: [who, book] for everybody who is here. Returns
# whose record has changed. What anybody says aloud goes to said.
func busy() -> bool:
	return not out.is_empty() or not _aside.is_empty()

func step(dt: float,hour: float,people: Array,said: Array) -> Array:
	make_room(dt)
	var changed := []
	var here := {}
	for one in people:
		if out.has(one[0]):
			here[one[0]] = one[1]
	for who in out.keys():
		if not here.has(who):
			out.erase(who)
		elif go(who,here[who],hour,dt,said):
			changed.append(who)
	for one in people:
		var s = out.get(one[0])
		one[1].fight.led = s!=null and s.mode==GOES and s.shown and s.near
	return changed

# Twice a second: who has come near one that waits for them. taken: numbers that other
# lights have (wisp.gd).
func look_round(hour: float,people: Array,taken: Array):
	if Clock.dark(hour)<DATA.dark:
		return
	for one in people:
		var book = one[1]
		if out.has(one[0]) or not on(book):
			continue
		var motion = book.fight.motion
		if motion.storey!=0 or book.fight.player.health<=0:
			continue
		for light in LIGHTS:
			if light.id in book.strays.done or motion.point.distance_to(at_start(light))>DATA.seen:
				continue
			var s := Stray.new()
			s.id = light.id
			s.number = unused(taken)
			# Another healer's may be waiting there as well.
			s.at = at_start(light)+Vector2.from_angle(one[0].hash()%628*.01)*1.2
			s.last = motion.point
			s.shown = not Moonlight.warm(book)
			out[one[0]] = s
			break

func unused(taken: Array) -> int:
	var used := taken+out.values().map(func(s): return s.number)
	for n in range(255,LOST-1,-1):
		if n not in used:
			return n
	return 255

# One step of one of them. True when it is home.
func go(who,book,hour: float,dt: float,said: Array) -> bool:
	var s: Stray = out[who]
	var f = book.fight
	var p: Vector2 = f.motion.point
	var way: Array = find(s.id).way
	s.time += dt
	if s.mode==HOME:
		s.at = s.at.move_toward(water(way),dt*OUT/SINKS)
		if s.time>=SINKS:
			out.erase(who)
		return false
	var word := ""
	if Clock.dark(hour)<DATA.dark:
		word = WORDS.dawn
	elif f.player.health<=0 or f.motion.storey!=0 or p.distance_to(s.last)>JUMPED or not on(book):
		word = WORDS.gone
	if word:
		if s.mode==GOES:
			f.log_event(word)
		out.erase(who)
		return false
	s.last = p
	s.near = place(way,along(way,p)).distance_to(p)<=DATA.peace
	# Friends who bump into them don't count as walking.
	if p.distance_to(s.spot)>STIR:
		s.spot = p
		s.still = 0.0
	else:
		s.still += dt
	var lit := Moonlight.warm(book)
	if lit and not s.hidden and p.distance_to(s.at)<DATA.joins:
		s.hidden = true
		f.log_event(WORDS.hides)
	if s.shown==lit:
		s.shown = not lit
		if s.shown:
			s.hidden = false
			if s.mode==GOES:
				s.at = p-f.player.facing*DATA.behind
	if s.mode==WAITS:
		if p.distance_to(s.at)>FAR:
			out.erase(who)
		elif s.shown and s.still>=DATA.still and p.distance_to(s.at)<=DATA.joins:
			s.mode = GOES
			f.log_event(find(s.id).joined)
		return false
	if not s.shown:
		return false
	# Ahead of whoever stands still, and of whoever is on the right way. Behind anybody else,
	# so that one can always tell.
	var to: Vector2 = ahead(way,p,f.motion)
	s.right = s.still>=DATA.rests or f.motion.velocity.length()>.5 and f.motion.velocity.normalized().dot(p.direction_to(to))>(RIGHT if s.right else SURE)
	if not s.right:
		to = p-f.player.facing*DATA.behind
	s.at = s.at.move_toward(to,dt*clampf(s.at.distance_to(to)*2.2,.6,QUICK))
	if s.at.distance_to(p)>JUMPED:
		s.at = p-f.player.facing*DATA.behind
	notice(book,s,said)
	if p.distance_to(way[-1])>DATA.home:
		return false
	s.mode = HOME
	s.time = 0.0
	book.strays.done.append(s.id)
	f.log_event(WORDS.home)
	if way[-1].distance_to(Residents.PEOPLE[DATA.keeper].place)<70.0:
		f.log_event("From over the water: “%s”" % WORDS.counts[mini(book.strays.done.size(),WORDS.counts.size())-1])
	if book.strays.done.size()>=LIGHTS.size() and Loan.EARNED+Loan.FLOURISH not in book.visits:
		book.visits.append(Loan.EARNED+Loan.FLOURISH)
	return true

# Whoever stands by the way, once for each traveller, if they are there at all.
func notice(book,s: Stray,said: Array):
	for one in find(s.id).notices:
		if not one.has("line") or one.who in book.strays.heard:
			continue
		var person: Dictionary = Residents.PEOPLE[one.who]
		if not person.apart and not person.fallen and person.place.distance_to(s.at)<=one.near:
			book.strays.heard.append(one.who)
			said.append([one.who,one.line])

# Somebody makes room for a light that comes by, and goes back when it has gone.
func make_room(dt: float):
	if out.is_empty() and _aside.is_empty():
		return
	for light in LIGHTS:
		for one in light.notices:
			if not one.get("aside",false):
				continue
			var person: Dictionary = Residents.PEOPLE[one.who]
			var by: bool = out.values().any(func(s): return s.id==light.id and s.mode==GOES and s.shown and s.at.distance_to(person.home)<=one.near)
			var had: float = _aside.get(one.who,0.0)
			var far := move_toward(had,ASIDE if by else 0.0,dt*1.2)
			if far==had:
				continue
			var away: Vector2 = place(light.way,along(light.way,person.home)).direction_to(person.home)
			Residents.put(one.who,person.home+away*far)
			person.walking = far!=0.0 and far!=ASIDE
			if far==0.0:
				_aside.erase(one.who)
			else:
				_aside[one.who] = far

# What anybody within reach sees: [number, how far off], as wisp.gd about.
func about(centre: Vector2,reach: float) -> Array:
	var seen := []
	for s in out.values():
		if s.shown and s.at.distance_squared_to(centre)<=reach*reach:
			seen.append([s.number,s.at-centre])
	seen.sort()
	return seen
