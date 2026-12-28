extends RefCounted

# Barrow, who drives the coach (0.70), where the world is decided: on the server
# online, here in solo play.
#
# While nobody is near he is only a place on a timetable (haul.gd): nothing runs, is
# made or is sent. When somebody comes within sight of him he gets a body like a
# traveller's, so that whatever can happen to one of those can happen to him: a
# creature may take him for one and a Healer may put him back on his feet. He is
# never among the travellers (world.gd people), and nothing of theirs is his.
#
# If he falls he lies where he fell, without a wisp, until a Healer raises him. The
# creator: "let him lie there until someone heals him." Where and since when is all
# that is ever saved (short).

const Haul = preload("res://haul.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Folk = preload("res://folk.gd")
const Care = preload("res://care.gd")
const ID := "carrier"
const NAME := "Barrow"
const WHO := "@carrier"      # as creatures and wounds know him. No traveller can be called that
const FILE := "coach.json"
const WATCHED := 110.0       # with nobody this near he isn't there at all
const ALONE := 20.0          # seconds after the last of them has gone
const GLANCE := .5           # seconds between two looks at who is near
const PATIENCE := 7.0        # how long he waits for whoever stands in the road
const CLEAR := 1.5           # metres he wants free ahead of him
const TOUGH := 160.0         # Health. He is a Knott, and doesn't hit back
const MENDS := 1.5           # Health a second, once nothing has bitten him for a while
const EARSHOT := 16.0
const KNOWN := 5.0           # so many times as far off as he is, to whatever lives by the road
const PARTING := .12         # hours before he leaves, when Chum has something to say
const EASY := 14.0           # as deep a fall as any Healer can raise somebody from, and his is no deeper

# What world.gd asks of anybody a Healer has mended.
var who := WHO
var peer := 1
var dirty := false
var fight = null             # his body, or null while nobody is near
var fall := {}
var sores := []

var short := {}              # haul.gd dearer
var changed := false         # short is to be saved
var _taught := {}            # who has learned from raising him, and on which day
var day := 0.0               # the clock's (haul.gd when)
var s := 0.0                 # metres from the pier
var out := true
var walking := false
var solid := false
var _lay := false            # as he was when that was worked out

# The creatures, and the land. Never the encounter they come from: it holds him.
var actors: Array
var spiders: Array
var roster
var land
var folk                     # who the others are, and what is said aloud
var weather
var rng := RandomNumberGenerator.new()
var _look := 0.0
var _alone := 0.0
var _waited := 0.0
var _calm := 0.0             # seconds since the last bite
var _quiet := 20.0
var _recent := []
var _script := []            # [delay, id, line] still to be said
var _met := ""               # the last stop at which he spoke to somebody
var _shouted := false
var _off := false            # whether he has called them all aboard

func _init(home,company,sky):
	folk = company
	weather = sky
	rng.randomize()
	among(home)

# Among these creatures from now on: at the start, and when solo play begins afresh.
func among(home):
	if fight:
		vanish()
	actors = home.actors
	spiders = home.spiders
	roster = home.roster
	land = home.motion

# ------------------------------------------------------------ where he is

# On the road, for anybody who asks, whether he has a body or not.
func whereabouts() -> Dictionary:
	if short.get("down",false):
		return {"s":short.s,"out":short.out}
	if fight:
		return {"s":s,"out":out}
	return Haul.when(day)

# What anybody on the road can say of him (services.gd).
func report() -> Dictionary:
	var at := whereabouts()
	return {"s":at.s,"out":at.out,"day":day,"dearer":mini(Haul.dearer(short,day),Haul.PLAN.fort.most)}

func lies() -> bool:
	return short.get("down",false)

func person() -> Dictionary:
	return Residents.PEOPLE[ID]

# people: where every living traveller is, out of doors. held: who is being spoken
# to, and from where (folk.gd step).
func step(dt: float,now: float,people: Array,held: Dictionary):
	day = now
	if not fight:
		_look -= dt
		if _look>0:
			return
		_look = GLANCE
		var at := whereabouts()
		var here := Haul.point(at.s)
		if people.any(func(p): return p.distance_squared_to(here)<WATCHED*WATCHED):
			appear(at)
		return
	var place: Vector2 = person().place
	if people.any(func(p): return p.distance_squared_to(place)<WATCHED*WATCHED):
		_alone = 0.0
	else:
		_alone += dt
		if _alone>ALONE:
			vanish()
			return
	speak(dt,held)
	var p = fight.player
	p.flash = maxf(0,p.flash-dt)
	fight.care.advance(p,dt)
	if lies():
		if p.health>0:
			rise()
		else:
			p.lain += dt
	else:
		_calm += dt
		if _calm>10.0 and p.health<p.vitality:
			p.health = minf(p.vitality,p.health+MENDS*dt)
		drive(dt,people,held)
		mutter(dt,people,held)
	settle(people)

func appear(at: Dictionary):
	fight = Encounter.new(Motion.new(),false)
	fight.actors = actors
	fight.spiders = spiders
	fight.roster = roster
	fight.motion.share_map(land)
	fight.player.vitality = TOUGH
	fight.player.health = 0.0 if lies() else TOUGH
	fight.player.sinks = false
	fight.player.blow = EASY if lies() else 0.0
	s = at.s
	out = at.out
	walking = false
	solid = false
	person().solid = false
	_alone = 0.0
	_waited = 0.0
	_calm = 100.0
	_quiet = rng.randf_range(4.0,20.0)
	_script.clear()
	_met = at.get("stop","")
	_shouted = false
	_off = false
	stand()

func vanish():
	fight = null
	fall = {}
	sores.clear()
	_script.clear()
	walking = false
	Residents.put(ID,Folk.AWAY)
	person().walking = false
	person()["fallen"] = false
	folk.extra.clear()
	folk.solidify()

func stand():
	var here := Haul.point(s)
	var way := Haul.ahead(s,out)
	Residents.put(ID,here)
	var me := person()
	me.heading = way
	me.walking = walking
	me["fallen"] = lies()
	me["hurt"] = fight.player.health<fight.player.vitality*.95
	me["mending"] = fight.player.mending>0 or not fight.player.grows.is_empty()
	fight.motion.point = here
	fight.motion.storey = 0
	fight.motion.velocity = way*Haul.PLAN.pace if walking else Vector2.ZERO
	fight.player.facing = way

# In nobody's way while he walks. Standing, he and the coach are as solid as anybody,
# as soon as nobody is inside them.
func settle(people: Array):
	stand()
	# Lying there the coach is further off, so what is in the way is worked out again.
	var still := not walking
	if still==solid and lies()==_lay:
		return
	var bulk := Haul.bulk(person().place,person().heading,lies())
	if still and people.any(func(p): return bulk.any(func(o): return p.distance_to(Vector2(o.x,o.y))<o.z+.12)):
		return
	solid = still
	_lay = lies()
	person().solid = solid
	folk.extra = bulk if solid else ([] as Array[Vector3])
	folk.solidify()

# ------------------------------------------------------------ on the road

func drive(dt: float,people: Array,held: Dictionary):
	var was := walking
	walking = false
	if held.has(ID) or beset() or helped(people):
		return
	var plan := Haul.when(day)
	var end: float = Haul.LENGTH if out else 0.0
	if s==end and plan.out!=out:
		_off = false
		# Another day. He turns the coach round when it is time to go, and not before.
		if not plan.walking:
			if plan.out and Haul.until(day)<PARTING:
				meet("chum",held)
			return
		out = plan.out
		end = Haul.LENGTH if out else 0.0
	# To where he ought to be by now. If that is behind him, or he is on yesterday's
	# way, then on to the end of it.
	var goal: float = plan.s if plan.out==out and (plan.s>=s if out else plan.s<=s) else end
	if absf(goal-s)<.02 and not plan.walking:
		s = goal
		if plan.stop:
			meet(plan.stop,held)
		elif out and s==Haul.LENGTH:
			meet("quartermaster",held)
		elif out and s==0.0 and Haul.until(day)<PARTING:
			meet("chum",held)
		return
	var next := move_toward(s,goal,Haul.PLAN.pace*dt)
	var here := Haul.point(s)
	var way := Haul.ahead(s,out)
	if _waited<PATIENCE and people.any(func(p): return in_the_way(p,here,way)):
		if _waited==0.0 or was:
			say("block")
		_waited += dt
		return
	if _waited>=PATIENCE:
		# Hemmed in, or somebody's idea of a joke. He walks on through, as everybody does.
		_waited += dt
		if _waited>PATIENCE+4.0:
			_waited = 0.0
	elif was:
		_waited = maxf(0.0,_waited-dt)
	if absf(Haul.LENGTH-end-s)<1.0 and not _off:
		_off = true
		say("off" if out else "back")
	s = next
	walking = true

static func in_the_way(p: Vector2,here: Vector2,way: Vector2) -> bool:
	var off := p-here
	var on := off.dot(way)
	return on>0 and on<CLEAR and absf(off.dot(way.orthogonal()))<.7

# Hurt, he stands still for whoever comes that near: it may be a Healer.
func helped(people: Array) -> bool:
	return fight.player.health<fight.player.vitality*.95 and people.any(func(p): return p.distance_to(person().place)<2.2)

# Whether anything is after him.
func beset() -> bool:
	for i in fight.about(fight.motion.point,12.0):
		var c = fight.actors[i]
		if c.alert and c.health>0 and c.quarry==WHO:
			if not _shouted:
				_shouted = true
				shout("bitten")
			return true
	return false

# ------------------------------------------------------------ what can happen to him

# As for every traveller in turn (world.gd step). awake: the creatures that are up.
func suffer(tick: int,awake=null):
	if not fight or fight.player.health<=0:
		return
	var before: float = fight.player.health
	fight.retaliate(WHO,tick,awake)
	hurt(before)

func brushed(c,tick: int):
	if not fight or fight.player.health<=0:
		return
	var before: float = fight.player.health
	fight.brushed(c,WHO,tick)
	hurt(before)

func hurt(before: float):
	var p = fight.player
	if p.health>=before:
		return
	_calm = 0.0
	if p.health>0:
		if rng.randf()<.35:
			shout("bitten")
		return
	p.blow = minf(p.blow,EASY)
	var since: float = short.since if not Haul.mended(short,day) else day
	short = {"since":since,"down":true,"s":s,"out":out}
	changed = true
	walking = false
	solid = false
	_script.clear()

# Whoever raised him learns a little by it, the same whoever they are: once a day
# of the world each, so that nobody gains by letting him fall again. What felled
# him teaches besides, as with any traveller (world.gd credit_raise).
func teach(healer: String,book) -> int:
	var today := floori(day)
	if _taught.get(healer,-1)==today:
		return 0
	for one in _taught.keys():
		if _taught[one]!=today:
			_taught.erase(one)
	_taught[healer] = today
	var gain: int = book.absorb(int(Haul.PLAN.teaches))
	if gain>0:
		book.fight.log_event(Care.RAISING.learned)
	return gain

func rise():
	var long: bool = floorf(day)>floorf(short.since)
	short = {"since":short.since,"down":false,"s":s,"out":out,"raised":day}
	changed = true
	_shouted = false
	_calm = 0.0
	fall = {}
	for c in fight.spiders:
		c.felled.erase(WHO)
	_script.clear()
	_script.append([.8,ID,Haul.words(one("late" if long and out else "raised"),day)])
	_script.append([4.5,ID,Haul.PLAN.says.thanks])
	_quiet = 40.0

# Whether a creature goes for him, and not for the one it would go for otherwise, who
# is this far from it (INF for nobody).
func draws(c,nearest: float) -> bool:
	if not fight or fight.player.health<=0:
		return false
	var p: Vector2 = fight.motion.point
	var d: float = p.distance_to(c.point)
	if d>Encounter.SLEEP:
		return false
	if c.quarry==WHO and c.alert and Encounter.keeps(c,p):
		return true
	# They have seen him go by every day of their lives, and let him, unless he is nearly upon
	# them or somebody has stirred them up.
	var seems: Vector2 = p if c.alert else c.point+(p-c.point)*KNOWN
	return d<nearest and Encounter.heeds(c,seems,fight.motion.velocity.length())

# ------------------------------------------------------------ what he says

func one(kind: String) -> String:
	var lines: Array = Haul.PLAN.says[kind]
	var left := lines.filter(func(line): return line not in _recent)
	if left.is_empty():
		left = lines
	var line: String = left[rng.randi()%left.size()]
	_recent.erase(line)
	_recent.append(line)
	if _recent.size()>9:
		_recent.pop_front()
	return line

func say(kind: String):
	folk.said.append([ID,Haul.words(one(kind),day)])
	_quiet = maxf(_quiet,14.0)

func shout(kind: String):
	folk.said.append([ID,one(kind)])

func meet(id: String,held: Dictionary):
	if _met==id:
		return
	_met = id
	if not Haul.PLAN.meets.has(id) or not Haul.when(day).out or held.has(id) or not Residents.PEOPLE.has(id) or Residents.PEOPLE[id].place.distance_to(person().place)>22.0:
		return
	var talks: Array = Haul.PLAN.meets[id]
	# In turn, by the day, so that everybody hears the same.
	var delay := 1.5
	for line in talks[posmod(floori(day)/2,talks.size())]:
		var text := Haul.words(line[1],day)
		_script.append([delay,line[0],text])
		delay = 2.4+text.length()*.05
	_quiet = 40.0

func speak(dt: float,held: Dictionary):
	if not _script:
		return
	_script[0][0] -= dt
	if _script[0][0]>0:
		return
	var line: Array = _script.pop_front()
	if held.has(line[1]):
		_script.clear()
		return
	folk.said.append([line[1],line[2]])

func mutter(dt: float,people: Array,held: Dictionary):
	_quiet -= dt
	if _quiet>0 or _script or held.has(ID):
		return
	_quiet = rng.randf_range(24.0,60.0)
	var here: Vector2 = person().place
	if not walking or not people.any(func(p): return p.distance_to(here)<EARSHOT):
		return
	var kinds := ["full" if out else "empty"]
	if out and weather and weather.fall>.05:
		kinds.append("wet")
	var hour := (day-floorf(day))*24.0
	if hour>20.0 or hour<5.0:
		kinds.append("dark")
	say(kinds[rng.randi()%kinds.size()])
