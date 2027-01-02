extends RefCounted

# Where the residents are, and what brings them there (0.43).
#
# Runs where the world is decided: on the server online, here in solo play.
# Each resident follows the hours in data/routines.json between a few named
# spots. The place, heading and walking marks live in Residents.PEOPLE so
# everything that asks where someone stands gets the present answer; a
# client fills in the same marks from its snapshots (shared.gd).
#
# Everyone stays findable and keeps every service at every hour: a routine
# moves a teacher, it never sends one away. Someone being spoken to stays
# put. A resident is solid only while standing, so nobody is ever shoved or
# penned in by one who is walking.
#
# Someone who strays (routines.json) goes about without an errand: they end up
# somewhere near a spot rather than on it, stop on the way for as long as they
# like, change their mind, and step round whoever stands in front of them. They
# stop only where there is room to pass, and never beside somebody a traveller
# may want to talk to, or at a gate.

const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Voices = preload("res://voices.gd")
const Needs = preload("res://needs.gd")
const PACE := 1.45
# As the old baked circle: their body .24 and the traveller's .28.
const SOLID := .52
const WATCHED := 110.0     # with nobody this near they simply arrive
const STEP := .75          # path grid
const EFFORT := 24         # grid posts examined each tick, for everyone together
const GIVE_UP := 12000
const LOOK := 9             # posts ahead to try walking straight to
const PATIENCE := 4.0      # seconds they wait for someone in the way
const EARSHOT := 14.0
const ASIDE := 4.0          # metres a stray stop keeps from other residents
const GATEWAY := 9.0        # and from a gate
const BERTH := 1.0          # metres between two people passing
const UNSEEN := 45.0        # nobody strays into sight out of nowhere
const AGAIN := 420.0        # seconds before the same talk is overheard again
const EMPTY := 30.0         # seconds with nobody near before a place counts as empty
const GLANCE := .5          # seconds between two looks at who is near,
const GLANCES := 4.0      # or this far
const TURNS := 40           # at most so many begin another part of their day in one step, unseen
const BAFFLED := 6.0        # seconds without getting nearer before another way is sought
const HAIR := .002           # metres that are nothing: a coordinate is only so exact
const AWAY := Vector2(-100000,-100000)

static var ROUTINES: Dictionary = Content.data("routines")

class Life:
	var id := ""
	var person: Dictionary
	var hours: Array = []        # [from hour, spots, linger, potter]
	var spot := "home"
	var hour_entry := -1
	var rest := 0.0              # seconds left standing here
	var path := PackedVector2Array()
	var leg := 0
	var waiting := 0.0
	var pause := 0.0
	var seated := 0.0            # seconds left sitting down
	var quiet := 20.0            # until they may next speak aloud unasked
	var left := 0.0              # when the last person near enough to matter went (since)
	var recent := []             # what they last muttered (voices.gd aside)
	var goal := Vector2.INF      # where in the end, for one who strays
	var stroll := 0.0            # seconds of walking until they next stop for no reason
	var side := 1.0              # which way they last stepped round somebody
	var nearest := INF           # how near the next post they have come, and
	var baffled := 0.0           # how long ago that was
	var from := ""               # the spot they set off from, "" when between two
	var began := Vector2.ZERO    # the very place this walk began
	var off := false             # beside the way, round somebody

var motion
var active := false
var lives := {}
var spots: Dictionary = {}
var rng := RandomNumberGenerator.new()
# The world's own (world.gd, coast.gd), for what is true just now. Without them
# only the hour is known.
var clock
var weather
# Lines spoken aloud for the host or the solo game to show: [id, line].
var said := []
var search = null
var seekers: Array[String] = []
# Only those with somebody near are gone through at each step. All the others cost
# nothing at all, however many they are, but for the few moments of the day at
# which they are to be somewhere else: those stand in the agenda.
var awake := {}              # id -> Life
var since := 0.0             # seconds this has been going
var agenda := []             # [hour, id], in the order of the day
var page := 0                # the next of them
var read_to := 0.0           # the hour it has been read up to
var late: Array[String] = [] # read, and still to be done
var users := {}              # spot -> the ids of all who ever go there
var _look := 0.0
var _seen_from := []
# Ways found once between two spots, for those who stray: they go to the same
# places for ever, and looking for a long way costs far more than walking it.
var ways := {}
var told := {}               # how a talk began -> seconds until it may come again
# Whatever else stands about (coach.gd), as circles.
var extra: Array[Vector3] = []
var _script := []             # lines of an exchange still to come: [delay, id, line]

func _init(map):
	motion = map
	rng.randomize()
	spots = ROUTINES.get("spots",{})
	for id in Residents.PEOPLE:
		if Residents.PEOPLE[id].drives:
			continue             # he has a way of his own (coach.gd)
		var life := Life.new()
		life.id = id
		life.person = Residents.PEOPLE[id]
		life.hours = ROUTINES.get("residents",{}).get(id,[])
		lives[id] = life
		for part in life.hours:
			for name in part.spots:
				if not users.has(name):
					users[name] = []
				if id not in users[name]:
					users[name].append(id)
	hush()
	home()

func hush():
	for life in lives.values():
		life.quiet = rng.randf_range(8.0,40.0)

# The same days again, for tests. The dice alone won't do: everybody has thrown them
# once by now, for how long they keep quiet, and whose turn it is first in a step goes
# by who came to a place first.
func load_dice(number: int):
	rng.seed = number
	hush()
	Residents.line_up()

# Somebody has just come down the gangway. Tarn, if he is anywhere about the
# pier, goes to meet them and sends them to the mayor, with no details.
const GREETER := "quay"
const GREETS_AT := "pier end"
const GREETS := 7.0          # metres from the newcomer
var greeting := 0.0          # seconds left in which he still might
func welcome():
	var life: Life = lives.get(GREETER)
	if not active or not life or not spots.has(GREETS_AT) or life.person.place.distance_to(spots[GREETS_AT].at)>WATCHED*.5:
		return
	greeting = 60.0
	life.pause = 0.0
	if not life.path and life.id not in seekers and life.person.place.distance_to(spots[GREETS_AT].at)>GREETS*.6:
		life.from = ""
		life.spot = GREETS_AT
		seekers.push_front(life.id)

func greet(dt: float,people: Array,held: Dictionary):
	greeting -= dt
	var life: Life = lives[GREETER]
	if held.has(GREETER) or not people.any(func(p): return p.distance_to(life.person.place)<GREETS):
		return
	greeting = 0.0
	said.append([GREETER,Content.hint("mayor_first")])
	life.quiet = maxf(life.quiet,40.0)

# Everyone at their marker, standing still. Fixtures and previews stay so.
func home():
	active = false
	for life in lives.values():
		life.path.clear()
		life.spot = "home"
		settle(life,life.person.home,Vector2.DOWN)
		life.person.solid = true
	search = null
	seekers.clear()
	awake.clear()
	solidify()

# Begin the day at this hour, everyone already where they should be.
func start(hour: float):
	active = true
	awake.clear()
	agenda.clear()
	late.clear()
	for life in lives.values():
		life.hour_entry = entry(life,hour)
		life.left = since
		if not life.person.fallen:
			turn_up(life)
		if life.hours.size()>1:
			for part in life.hours:
				agenda.append([part.from,life.id])
	agenda.sort_custom(func(a,b): return a[0]<b[0])
	page = 0
	while page<agenda.size()-1 and agenda[page][0]<=hour:
		page += 1
	read_to = hour
	_look = 0.0
	solidify()

static func entry(life: Life,hour: float) -> int:
	var found := life.hours.size()-1
	for i in life.hours.size():
		if life.hours[i].from<=hour:
			found = i
	return found

func at(name: String,life: Life) -> Vector2:
	return life.person.home if name=="home" or not spots.has(name) else spots[name].at

func settle(life: Life,p: Vector2,look: Vector2):
	Residents.put(life.id,p)
	life.person.heading = look
	life.person.walking = false
	life.path = PackedVector2Array()
	life.leg = 0
	life.waiting = 0.0

func face_at(life: Life) -> Vector2:
	if spots.has(life.spot) and spots[life.spot].has("face"):
		return life.person.place.direction_to(spots[life.spot].face)
	return Vector2.DOWN if life.spot=="home" else life.person.heading

# Arrive at once, unseen.
func turn_up(life: Life,people := []):
	if strays(life):
		var out := spots_now(life).filter(func(name): return name!=life.spot and not people.any(func(p): return p.distance_to(at(name,life))<UNSEEN))
		life.rest = stay(life)
		if out.is_empty():
			settle(life,life.person.place,life.person.heading)
			life.rest = 0.0
			return
		life.spot = out[rng.randi()%out.size()]
	else:
		life.spot = choose(life)
		life.rest = stay(life)
	settle(life,at(life.spot,life),Vector2.DOWN)
	life.person.heading = face_at(life)
	life.person.solid = false

# Tovin, with a hot cup in his hands (needs.json quiet).
func sit(id: String,seconds: float):
	var life: Life = lives[id]
	settle(life,life.person.place,life.person.heading)
	life.person["seated"] = true
	life.person.solid = true
	life.seated = seconds
	life.rest = maxf(life.rest,seconds+4.0)
	seekers.erase(id)
	if search and search.id==id:
		search = null
	solidify()

func stay(life: Life) -> float:
	var linger: Array = life.hours[life.hour_entry].linger if life.hour_entry>=0 else [60.0,120.0]
	if strays(life):
		# Mostly a moment, now and then a good while.
		return lerpf(linger[0],linger[1],pow(rng.randf(),2.2))
	return rng.randf_range(linger[0],linger[1])

func strays(life: Life) -> float:
	return life.hours[life.hour_entry].stray if life.hour_entry>=0 else 0.0

func spots_now(life: Life) -> Array:
	return life.hours[life.hour_entry].spots if life.hour_entry>=0 else ["home"]

# Somewhere else this hour allows that nobody else has taken.
func choose(life: Life) -> String:
	if life.hour_entry<0:
		return "home"
	var options := []
	for name in life.hours[life.hour_entry].spots:
		if name==life.spot:
			continue
		if name!="home" and users.get(name,[]).any(func(id): return id!=life.id and lives.has(id) and lives[id].spot==name):
			continue
		options.append(name)
	if options.is_empty():
		return life.spot if life.spot in life.hours[life.hour_entry].spots else "home"
	return options[rng.randi()%options.size()]

# people: where every living traveller is. held: id -> the place of whoever
# is speaking to that resident.
func step(dt: float,hour: float,people: Array,held: Dictionary):
	if not active:
		return
	since += dt
	var changed := turn_pages(hour,people)
	changed = look_round(dt,hour,people) or changed
	for life in awake.values():
		var person: Dictionary = life.person
		if person.fallen:
			continue             # ailing.gd
		if life.seated>0:
			life.seated -= dt
			if life.seated<=0:
				person["seated"] = false
		var due := entry(life,hour)
		if person.naps:
			person["seated"] = asleep(person,hour) and not person.walking and life.path.is_empty() and life.spot in life.hours[due].spots
		if held.has(life.id):
			person.walking = false
			if not person.sits and not person.seated:
				person.heading = person.place.direction_to(held[life.id])
			life.pause = 1.5
			life.quiet = maxf(life.quiet,20.0)
			continue
		if life.pause>0:
			life.pause -= dt
			if life.path and strays(life):
				changed = pausing(life,people) or changed
			continue
		if due!=life.hour_entry:
			life.hour_entry = due
			if life.spot not in life.hours[due].spots:
				# Not everyone looks up at the same moment.
				life.rest = minf(life.rest,rng.randf_range(1.0,45.0))
		if life.path:
			changed = walk(life,people,dt) or changed
			continue
		life.rest -= dt
		if not person.solid and life.id not in seekers and room(person.place,people):
			person.solid = true
			changed = true
		if life.rest>0 or life.id in seekers:
			continue
		set_off(life)
	if seekers:
		changed = seek() or changed
	if changed:
		solidify()
	if greeting>0:
		greet(dt,people,held)
	converse(dt,hour,people,held)

# naps (residents.json): from one hour to another, over midnight as well.
static func asleep(person: Dictionary,hour: float) -> bool:
	var n: Array = person.naps
	return n.size()==2 and (n[1]-n[0]>=24 or fposmod(hour-n[0],24.0)<fposmod(n[1]-n[0],24.0))

# Those whom nobody sees begin the next part of their day.
func turn_pages(hour: float,people: Array) -> bool:
	var ahead := fposmod(hour-read_to,24.0)
	for i in agenda.size():
		if fposmod(agenda[page][0]-read_to,24.0)>ahead:
			break
		late.append(agenda[page][1])
		page = (page+1)%agenda.size()
	read_to = hour
	var changed := false
	for i in mini(TURNS,late.size()):
		var life: Life = lives.get(late.pop_back())
		if life and not awake.has(life.id) and catch_up(life,hour,people):
			changed = true
			_look = 0.0
	return changed

# Where the hour has them, if they are not there yet. For somebody nobody sees.
func catch_up(life: Life,hour: float,people: Array) -> bool:
	if life.person.fallen:
		return false
	var due := entry(life,hour)
	if due==life.hour_entry and life.path.is_empty() and life.id not in seekers:
		return false
	life.hour_entry = due
	seekers.erase(life.id)
	if search and search.id==life.id:
		search = null
	turn_up(life,people)
	return true

# Who has somebody near enough to matter. Everybody walks slowly enough for a look
# now and then.
func look_round(dt: float,hour: float,people: Array) -> bool:
	_look -= dt
	if _look>0 and people.size()==_seen_from.size():
		var on := false
		for i in people.size():
			if people[i].distance_squared_to(_seen_from[i])>GLANCES*GLANCES:
				on = true
				break
		if not on:
			return false
	_look = GLANCE
	_seen_from = people.duplicate()
	var near := {}
	for p in people:
		for id in Residents.near(p,WATCHED):
			if lives.has(id):
				near[id] = lives[id]
	var changed := false
	for id in awake:
		if not near.has(id):
			changed = true
			lives[id].left = since
			catch_up(lives[id],hour,people)
	for id in near:
		if awake.has(id):
			continue
		changed = true
		var life: Life = near[id]
		if life.person.fallen:
			continue
		var gone := since-life.left
		if life.seated>0:
			life.seated = maxf(life.seated-gone,.001)
		if entry(life,hour)!=life.hour_entry:
			catch_up(life,hour,people)
		elif gone>EMPTY and strays(life) and life.id not in seekers and not people.any(func(p): return p.distance_to(life.person.place)<UNSEEN):
			# Somewhere else by now, as long as nobody sees it happen.
			turn_up(life,people)
	awake = near
	return changed

# Standing about in the middle of a walk. Solid like anyone who stands.
func pausing(life: Life,people: Array) -> bool:
	var person: Dictionary = life.person
	if life.pause>0:
		if person.solid or not room(person.place,people):
			return false
		person.solid = true
		return true
	var was: bool = person.solid
	person.solid = false
	if rng.randf()<.2:
		turn_back(life)
	return was

# On second thoughts, back the way they came. Once: whoever turned again would
# end up halfway and take it for the spot.
func turn_back(life: Life):
	if life.from=="":
		return
	var back := life.path.slice(0,life.leg)
	back.reverse()
	back.append(life.began)
	life.began = life.person.place
	life.spot = life.from
	life.from = ""
	life.path = back
	life.leg = 0
	life.nearest = INF
	life.off = false

# Room to stand here without being in anyone's way: open ground all round, and
# nobody beside them whom a traveller might be walking up to.
func roomy(life: Life,p: Vector2,wide := 1.6) -> bool:
	for gate in motion.map.gates:
		if gate.at.distance_to(p)<GATEWAY:
			return false
	for id in Residents.near(p,ASIDE):
		if id!=life.id:
			return false
	for i in 8:
		if not motion.clear_spot(p+Vector2.from_angle(i*TAU/8)*wide,0):
			return false
	return motion.clear_spot(p,0)

# Somewhere about a spot, in plain sight of it. On the very spot when there is
# something there to look at.
func about(life: Life,name: String) -> Vector2:
	var mark := at(name,life)
	if name!="home" and spots[name].has("face"):
		return mark
	for i in 5:
		var p := mark+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.5,strays(life))
		if roomy(life,p) and clear_line(mark,p):
			return p
	return mark

func room(p: Vector2,people: Array) -> bool:
	return not people.any(func(q): return q.distance_squared_to(p)<pow(SOLID+.12,2))

# They lie there from now on, and have no errands (ailing.gd).
func fell(id: String,p: Vector2,facing: Vector2):
	var life: Life = lives[id]
	seekers.erase(id)
	if search and search.id==id:
		search = null
	settle(life,p,facing)
	life.seated = 0.0
	life.spot = ""
	life.from = ""
	life.person["seated"] = false
	life.person.fallen = true
	life.person.solid = false
	_look = 0.0
	solidify()

# And on their feet again: at once where the hour has them, if nobody sees it, or they stand
# there for a little and then go about their day.
func got_up(id: String,unseen: bool):
	var life: Life = lives[id]
	life.person.fallen = false
	life.pause = 0.0
	life.quiet = 30.0
	if unseen and life.hour_entry>=0:
		turn_up(life)
	else:
		life.hour_entry = -1
		life.rest = rng.randf_range(12.0,25.0)
	_look = 0.0
	solidify()

func solidify():
	motion.bodies.clear()
	for life in (awake if active else lives).values():
		if not life.person.has("solid"):
			life.person.solid = true
		if life.person.solid:
			motion.bodies.append(Vector3(life.person.place.x,life.person.place.y,SOLID))
	motion.bodies.append_array(extra)

func set_off(life: Life):
	var routine: Dictionary = life.hours[life.hour_entry] if life.hour_entry>=0 else {}
	if routine.get("potter",0.0)>0:
		# A few steps about their own ground, in sight of where they belong.
		for i in 6:
			var spot: Vector2 = life.person.home+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.8,routine.potter)
			if clear_line(life.person.place,spot):
				depart(life,PackedVector2Array([spot]))
				life.spot = "about"
				return
		life.rest = stay(life)
		return
	var stray := strays(life)
	if stray and rng.randf()<.35 and (life.spot=="home" or spots.has(life.spot)):
		# A step or two to one side first, without leaving where they are.
		for i in 3:
			var p: Vector2 = life.person.place+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.8,2.6)
			if p.distance_to(at(life.spot,life))<=stray+1.0 and roomy(life,p) and clear_line(life.person.place,p) and clear_line(at(life.spot,life),p):
				depart(life,PackedVector2Array([p]))
				return
	var next := choose(life)
	if next==life.spot:
		life.rest = stay(life)
		return
	life.from = life.spot if life.spot=="home" or spots.has(life.spot) else ""
	life.spot = next
	life.goal = Vector2.INF
	if stray:
		life.goal = about(life,next)
		if known_way(life):
			return
	seekers.append(life.id)

# Along a way found before, if there is one from the spot they are at.
func known_way(life: Life) -> bool:
	if life.from=="":
		return false
	var a := key(life,life.from)
	var b := key(life,life.spot)
	var way := way_between(a,b)
	if way.is_empty() and midway(life):
		var mid := key(life,midway(life))
		var first := way_between(a,mid)
		var second := way_between(mid,b)
		if first.is_empty() or second.is_empty():
			return false
		way = first+second.slice(1)
		ways[[a,b]] = way.duplicate()
	elif way.is_empty():
		# By a third place, when that is hardly further.
		var least := at(life.from,life).distance_to(at(life.spot,life))*1.3+4.0
		for name in spots_now(life):
			var by := key(life,name)
			var first := way_between(a,by)
			var second := way_between(by,b) if first else first
			if second and long(first)+long(second)<least:
				least = long(first)+long(second)
				way = first+second.slice(1)
		if way.is_empty():
			return false
		ways[[a,b]] = way.duplicate()
	# Not by way of the very spot, when the next bend is in plain sight.
	for i in 2:
		if way.size()>1 and way[1].distance_to(life.person.place)<8 and clear_line(life.person.place,way[1]):
			way.remove_at(0)
	if not way[-1].is_equal_approx(life.goal):
		way.append(life.goal)
	depart(life,way)
	return true

# The spot in the middle of a long way, such as a bridge, that everything on one
# side goes by to reach the other ("over" in routines.json). "" when it isn't on
# this way. A search straight at the far bank would look at all of the near one.
func midway(life: Life) -> String:
	var over: String = life.hours[life.hour_entry].over
	if over=="" or over in [life.from,life.spot]:
		return ""
	var a := at(life.from,life)
	var b := at(life.spot,life)
	var mid := at(over,life)
	return over if a.distance_to(mid)+mid.distance_to(b)<a.distance_to(b)*1.35 else ""

# What has to be looked for before this walk is known: all of it, or one half.
func unknown_part(life: Life) -> Array:
	var over := midway(life)
	if over=="":
		return [life.from,life.spot]
	return [over,life.spot] if way_between(key(life,life.from),key(life,over)) else [life.from,over]

func way_between(a: String,b: String) -> PackedVector2Array:
	if ways.has([a,b]):
		return ways[[a,b]].duplicate()
	var way: PackedVector2Array = ways.get([b,a],PackedVector2Array()).duplicate()
	way.reverse()
	return way

static func long(way: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1,way.size()):
		total += way[i-1].distance_to(way[i])
	return total

func key(life: Life,name: String) -> String:
	return "home of "+life.id if name=="home" else name

func depart(life: Life,path: PackedVector2Array):
	life.path = path
	life.began = life.person.place
	life.leg = 0
	life.waiting = 0.0
	life.nearest = INF
	life.baffled = 0.0
	life.off = false
	life.stroll = rng.randf_range(3.0,50.0)
	life.person.solid = false
	life.person.walking = true
	solidify()

# Along the path, waiting a little for anyone standing in the way.
func walk(life: Life,people: Array,dt: float) -> bool:
	var person: Dictionary = life.person
	if strays(life):
		return stray_on(life,people,dt)
	var target: Vector2 = life.path[life.leg]
	var next := onward(life,target,dt)
	if next!=person.place:
		person.heading = person.place.direction_to(target)
	if life.waiting<PATIENCE:
		for p in people:
			if p.distance_squared_to(next)<.8 and p.distance_squared_to(next)<p.distance_squared_to(person.place):
				life.waiting += dt
				person.walking = false
				return false
	else:
		life.waiting += dt
		if life.waiting>PATIENCE+2.0:
			life.waiting = 0.0
	person.walking = true
	Residents.put(life.id,next)
	if there(next,target):
		life.leg += 1
		if life.leg>=life.path.size():
			settle(life,next,person.heading)
			person.heading = face_at(life)
			life.rest = stay(life)
	return false

# The next step toward the bend ahead, on the very line from the last one. Going on from
# where the last step ended isn't the same: that is rounded, by a millimetre at Sinners
# Refuge, and the same error at every step of two centimetres bends a line by several.
func onward(life: Life,target: Vector2,dt: float) -> Vector2:
	var here: Vector2 = life.person.place
	var left := here.distance_to(target)-PACE*dt
	if left<=0:
		return target
	var bend: Vector2 = life.path[life.leg-1] if life.leg>0 else life.began
	var next := target+target.direction_to(bend)*left
	# Unless they are beside it, round somebody.
	return next if next.distance_to(here)<PACE*dt+HAIR else here.move_toward(target,PACE*dt)

# As walk, but round anyone in the way instead of waiting for them, and with
# stops for no reason.
func stray_on(life: Life,people: Array,dt: float) -> bool:
	var person: Dictionary = life.person
	life.stroll -= dt
	if life.stroll<=0:
		life.stroll = rng.randf_range(6.0,55.0)
		if roomy(life,person.place):
			life.pause = rng.randf_range(1.5,14.0)
			person.walking = false
			return false
	var target: Vector2 = life.path[life.leg]
	var last := life.leg==life.path.size()-1
	var next := onward(life,target,dt)
	var beside := people.filter(func(p): return p.distance_squared_to(person.place)<9.0)
	if beside and life.waiting<PATIENCE:
		# Somebody is standing on the very place: near enough will do.
		if beside.any(func(p): return p.distance_to(target)<BERTH) and person.place.distance_to(target)<BERTH*1.6:
			next = person.place
			target = next
		else:
			next = round_them(life,beside,target,dt)
			if next==person.place:
				life.waiting += dt
				person.walking = false
				return false
	elif life.waiting>=PATIENCE:
		# Hemmed in. Slip through, as everybody does.
		life.waiting += dt
		if life.waiting>PATIENCE+2.0:
			life.waiting = 0.0
	# A corner between here and the way: back from a step aside, or after a bend where
	# somebody stood and near it was near enough. Through people if need be, but not
	# through that.
	var corner: bool = next!=person.place and not motion.clear_spot(next,0) and (life.off or within(next)) and not within(person.place)
	if corner:
		life.baffled = BAFFLED
		next = person.place
	var off := next.distance_to(target)
	if off<life.nearest-.05:
		life.nearest = off
		life.baffled = 0.0
	else:
		life.baffled += dt
	if life.baffled>=BAFFLED and next!=target and beside and not corner:
		# To and fro before a crowd: through it, then.
		life.waiting = PATIENCE
		life.baffled = 0.0
	elif life.baffled>=BAFFLED and next!=target:
		# This isn't getting anywhere. Look for the way again from here.
		life.goal = life.path[-1]
		life.from = ""
		settle(life,person.place,person.heading)
		seekers.append(life.id)
		return false
	if next!=person.place:
		person.heading = person.place.direction_to(next)
	person.walking = true
	Residents.put(life.id,next)
	if there(next,target):
		life.leg += 1
		life.nearest = INF
		life.off = false
		if last:
			settle(life,next,person.heading)
			person.heading = face_at(life)
			life.rest = stay(life)
			if Residents.near(next,ASIDE).any(func(id): return id!=life.id):
				# Somebody has come to stand here meanwhile. Not for long, then.
				life.rest = minf(life.rest,3.0)
	return false

# Whether they have come to a bend. Not is_equal_approx: that forgives more the further
# east and north one is, some centimetres by now, and whoever turns that early cuts
# the corner the bend is there for.
static func there(p: Vector2,target: Vector2) -> bool:
	return p.distance_squared_to(target)<HAIR*HAIR

# Whether that is inside something, and not just at its edge by rounding.
func within(p: Vector2) -> bool:
	return not motion.clear_spot(p,0) and not range(8).any(func(k): return motion.clear_spot(p+Vector2.from_angle(k*TAU/8)*HAIR,0))

# The next step toward target that comes no nearer to anybody than it must.
# Keeps to the side it began with. The same place again if there is none.
func round_them(life: Life,beside: Array,target: Vector2,dt: float) -> Vector2:
	var here: Vector2 = life.person.place
	var ahead := here.direction_to(target)*minf(PACE*dt,here.distance_to(target))
	if not life.off:
		# To begin with, the side with room to pass, as on a narrow pier.
		var who: Vector2 = beside[0]
		for p in beside:
			if p.distance_squared_to(here)<who.distance_squared_to(here):
				who = p
		for side in [life.side,-life.side]:
			if open_at(who+ahead.normalized().rotated(side*PI*.5)*(BERTH+.1)):
				life.side = side
				break
	for turn in [0.0,.35,.7,1.05,1.4,1.75,2.1]:
		for side in [life.side,-life.side]:
			var next := here+ahead.rotated(turn*side)
			if beside.any(func(p): return p.distance_to(next)<BERTH and p.distance_squared_to(next)<p.distance_squared_to(here)):
				continue
			if open_at(next):
				life.side = side
				life.off = life.off or turn>0
				return next
	return here

# ------------------------------------------------------------ finding a way

# One search at a time, a few posts each tick, over a grid centred on the
# goal. Trodden ground is cheaper, so people keep to the lanes.
class Search:
	var id := ""
	var goal: Vector2
	var start: Vector2
	var heap := []
	var cost := {}
	var from := {}
	var done := {}
	var taken := 0
	var found := false
	var posts := []
	var here: Vector2
	var next := 0
	var path := PackedVector2Array()
	var known := {}       # places looked at, in half steps from the goal
	var part := []        # the two spots it is a way between, to be kept
	var straight := false # with no care for lanes, which takes far less looking

func seek() -> bool:
	if not search:
		var life: Life = lives[seekers[0]]
		var stray := strays(life)>0
		# One who strays looks for the way between the two spots themselves, to
		# know it from then on. Between spots, only for the way from here.
		if stray and life.from!="":
			var part := unknown_part(life)
			search = begin(life.id,at(part[0],life),at(part[1],life))
			search.part = [key(life,part[0]),key(life,part[1])]
		else:
			search = begin(life.id,life.person.place,life.goal if stray and life.goal.is_finite() else at(life.spot,life))
		search.straight = stray
	var state := 1
	if search.found:
		if not straighten(search):
			return false
	else:
		state = advance(search,EFFORT)
		if state>0:
			search.found = true
		if state>=0:
			return false
	var life: Life = lives[search.id]
	seekers.erase(search.id)
	if state>0:
		if search.part:
			ways[search.part] = PackedVector2Array([search.start])+search.path
			if not known_way(life):
				seekers.append(life.id)    # for the other half
		else:
			depart(life,search.path)
	else:
		# No way there just now: stay, and think of somewhere else later.
		life.spot = "about"
		life.rest = 0.0 if strays(life) else rng.randf_range(20.0,40.0)
	search = null
	return true

func begin(id: String,start: Vector2,goal: Vector2) -> Search:
	var s := Search.new()
	s.id = id
	s.start = start
	s.goal = goal
	var base := Vector2i(((start-goal)/STEP).floor())
	for x in range(-1,3):
		for y in range(-1,3):
			var post := base+Vector2i(x,y)
			var p := goal+Vector2(post)*STEP
			if clear_line(start,p):
				s.cost[post] = start.distance_to(p)
				push(s.heap,[s.cost[post]+p.distance_to(goal),post])
	return s

# 1 found, -1 no way, 0 still looking.
func advance(s: Search,effort: int) -> int:
	for i in effort:
		if s.heap.is_empty() or s.taken>GIVE_UP:
			return -1
		var post: Vector2i = pop(s.heap)[1]
		if s.done.has(post):
			continue
		s.done[post] = true
		s.taken += 1
		if post==Vector2i.ZERO:
			return 1
		var here := s.goal+Vector2(post)*STEP
		for dx in [-1,0,1]:
			for dy in [-1,0,1]:
				var next := post+Vector2i(dx,dy)
				if s.done.has(next) or next==post:
					continue
				var p := s.goal+Vector2(next)*STEP
				if not seen_open(s,next*2) or not seen_open(s,post+next):
					continue
				var total: float = s.cost[post]+here.distance_to(p)*(1.0 if s.straight else footing(p))
				# Halfway being open says nothing about the corner just past it. Asked last,
				# because it takes longest.
				if total<s.cost.get(next,INF) and motion.clear_way(here,p):
					s.cost[next] = total
					s.from[next] = post
					push(s.heap,[total+p.distance_to(s.goal)*1.1,next])
	return 0

# Every place is come upon from many sides, but looked at once.
func seen_open(s: Search,halves: Vector2i) -> bool:
	if not s.known.has(halves):
		s.known[halves] = open_at(s.goal+Vector2(halves)*STEP*.5)
	return s.known[halves]

# The way found, straightened where it is already open unless that would
# leave the lane. From one post to the next it is always open: advance asked.
# One leg each call, so a long walk never costs a frame.
func straighten(s: Search) -> bool:
	if s.posts.is_empty():
		s.posts = [s.goal]
		var post := Vector2i.ZERO
		while s.from.has(post):
			post = s.from[post]
			s.posts.append(s.goal+Vector2(post)*STEP)
		s.posts.reverse()
		s.here = s.start
		return false
	var i := s.next
	var reach := i
	for j in range(mini(i+LOOK,s.posts.size()-1),i,-1):
		if (s.straight or effort_of(s.here,s.posts[j])<=effort_along(s.here,s.posts,i,j)*1.03) and clear_line(s.here,s.posts[j]):
			reach = j
			break
	s.here = s.posts[reach]
	s.path.append(s.here)
	s.next = reach+1
	return s.next>=s.posts.size()

func trace(s: Search) -> PackedVector2Array:
	while not straighten(s):
		pass
	return s.path

func effort_of(a: Vector2,b: Vector2) -> float:
	var n := maxi(1,ceili(a.distance_to(b)/STEP))
	var total := 0.0
	for i in n:
		total += footing(a.lerp(b,(i+.5)/n))
	return total/n*a.distance_to(b)

func effort_along(a: Vector2,posts: Array,i: int,j: int) -> float:
	var total := 0.0
	for k in range(i,j+1):
		total += effort_of(a,posts[k])
		a = posts[k]
	return total

func footing(p: Vector2) -> float:
	return 1.5 if motion.map.kind_at(p)==0 else 1.0

func open_at(p: Vector2) -> bool:
	if not motion.clear_spot(p,0):
		return false
	for o: Vector3 in motion.bodies:
		if Vector2(o.x,o.y).distance_squared_to(p)<o.z*o.z:
			return false
	return true

func clear_line(a: Vector2,b: Vector2) -> bool:
	if not motion.clear_spot(b,0):
		return false
	# Whoever is inside something already may step out of it.
	if not motion.clear_spot(a,0):
		a = a.move_toward(b,.12)
	return motion.clear_way(a,b)

static func push(heap: Array,item: Array):
	heap.append(item)
	var i := heap.size()-1
	while i>0:
		var up := (i-1)/2
		if heap[up][0]<=heap[i][0]:
			break
		var hold = heap[up]
		heap[up] = heap[i]
		heap[i] = hold
		i = up

static func pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap:
		heap[0] = last
		var i := 0
		while true:
			var low := i
			for child in [i*2+1,i*2+2]:
				if child<heap.size() and heap[child][0]<heap[low][0]:
					low = child
			if low==i:
				break
			var hold = heap[low]
			heap[low] = heap[i]
			heap[i] = hold
			i = low
	return top

# ------------------------------------------------------------ talk among themselves

# Residents who happen to stand together pass the time of day, and one alone
# may mutter as you go by. Only near a traveller, and never over a
# conversation someone is having with them.
func converse(dt: float,hour: float,people: Array,held: Dictionary):
	for life in awake.values():
		if life.person.apart:
			mumble(life,dt,hour,people)
	for talk in told.keys():
		told[talk] -= dt
		if told[talk]<=0:
			told.erase(talk)
	if _script:
		_script[0][0] -= dt
		if _script[0][0]<=0:
			var line: Array = _script.pop_front()
			if not held.has(line[1]):
				said.append([line[1],line[2]])
			else:
				_script.clear()
		return
	for life in awake.values():
		if life.person.apart or life.person.fallen:
			continue
		life.quiet -= dt
		if life.quiet>0 or held.has(life.id) or life.person.walking:
			continue
		life.quiet = rng.randf_range(30.0,80.0)
		if not people.any(func(p): return p.distance_to(life.person.place)<EARSHOT):
			life.quiet = rng.randf_range(4.0,12.0)
			continue
		var beside := []
		for id in Residents.near(life.person.place,4.2):
			if id!=life.id and lives.has(id) and not lives[id].person.walking and not lives[id].person.fallen and not held.has(id):
				beside.append(id)
		var missing: Array = Needs.mutters(life.id,floori(motion.weather.day)) if motion.weather else []
		var lines: Array = Voices.exchange(life.id,beside,hour,rng,missing,present(hour),life.recent,told.keys())
		if lines.size()>1:
			told[lines[0][1]] = AGAIN
		var delay := 0.0
		for line in lines:
			_script.append([delay,line[0],line[1]])
			delay = 2.2+line[1].length()*.045
			lives[line[0]].quiet = maxf(lives[line[0]].quiet,40.0)
		if _script:
			return

# To himself, on the move or not, whether or not anybody is close enough to hear.
func mumble(life: Life,dt: float,hour: float,people: Array):
	life.quiet -= dt
	if life.quiet>0:
		return
	life.quiet = rng.randf_range(28.0,100.0)
	var line := Voices.aside(life.id,present(hour),life.recent,rng)
	if line and people.any(func(p): return p.distance_to(life.person.place)<EARSHOT):
		said.append([life.id,line])

# What is so at this moment, for lines that are only true sometimes.
func present(hour: float) -> Dictionary:
	var now := {"hour":hour}
	if clock:
		now.day = clock.day
		now.moon = clock.moon
	if weather:
		now.clear = weather.cloud<.5 and weather.fall<=0.0
	return now

# The spot here that has a manner of its own (routines.json): "up" for looking at
# the sky, "line" for fishing. {} anywhere else.
static var MANNERS: Array = ROUTINES.get("spots",{}).values().filter(func(spot): return spot.get("manner",""))
static func manner(p: Vector2) -> Dictionary:
	for spot in MANNERS:
		if spot.at.distance_squared_to(p)<.04:
			return spot
	return {}
