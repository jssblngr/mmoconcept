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

var motion
var active := false
var lives := {}
var spots: Dictionary = {}
var rng := RandomNumberGenerator.new()
# Lines spoken aloud for the host or the solo game to show: [id, line].
var said := []
var search = null
var seekers: Array[String] = []
var _script := []             # lines of an exchange still to come: [delay, id, line]

func _init(map):
	motion = map
	rng.randomize()
	spots = ROUTINES.get("spots",{})
	for id in Residents.PEOPLE:
		var life := Life.new()
		life.id = id
		life.person = Residents.PEOPLE[id]
		life.hours = ROUTINES.get("residents",{}).get(id,[])
		life.quiet = rng.randf_range(8.0,40.0)
		lives[id] = life
	home()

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
	solidify()

# Begin the day at this hour, everyone already where they should be.
func start(hour: float):
	active = true
	for life in lives.values():
		life.hour_entry = entry(life,hour)
		turn_up(life)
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
	life.person.place = p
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
func turn_up(life: Life):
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
	return rng.randf_range(linger[0],linger[1])

# Somewhere else this hour allows that nobody else has taken.
func choose(life: Life) -> String:
	if life.hour_entry<0:
		return "home"
	var options := []
	for name in life.hours[life.hour_entry].spots:
		if name==life.spot:
			continue
		if name!="home" and lives.values().any(func(other): return other!=life and other.spot==name):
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
	var changed := false
	for life in lives.values():
		var person: Dictionary = life.person
		if life.seated>0:
			life.seated -= dt
			if life.seated<=0:
				person["seated"] = false
		var nearest := INF
		for p in people:
			nearest = minf(nearest,p.distance_squared_to(person.place))
		var due := entry(life,hour)
		if nearest>WATCHED*WATCHED:
			if due!=life.hour_entry or life.path or life.id in seekers:
				seekers.erase(life.id)
				if search and search.id==life.id:
					search = null
				life.hour_entry = due
				turn_up(life)
				changed = true
			continue
		if held.has(life.id):
			person.walking = false
			person.heading = person.place.direction_to(held[life.id])
			life.pause = 1.5
			life.quiet = maxf(life.quiet,20.0)
			continue
		if life.pause>0:
			life.pause -= dt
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
		if not person.solid and room(person.place,people):
			person.solid = true
			changed = true
		if life.rest>0 or life.id in seekers:
			continue
		set_off(life)
	if seekers:
		changed = seek() or changed
	if changed:
		solidify()
	converse(dt,hour,people,held)

func room(p: Vector2,people: Array) -> bool:
	return not people.any(func(q): return q.distance_squared_to(p)<pow(SOLID+.12,2))

func solidify():
	motion.bodies.clear()
	for life in lives.values():
		if not life.person.has("solid"):
			life.person.solid = true
		if life.person.solid:
			motion.bodies.append(Vector3(life.person.place.x,life.person.place.y,SOLID))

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
	var next := choose(life)
	if next==life.spot:
		life.rest = stay(life)
		return
	life.spot = next
	seekers.append(life.id)

func depart(life: Life,path: PackedVector2Array):
	life.path = path
	life.leg = 0
	life.waiting = 0.0
	life.person.solid = false
	life.person.walking = true
	solidify()

# Along the path, waiting a little for anyone standing in the way.
func walk(life: Life,people: Array,dt: float) -> bool:
	var person: Dictionary = life.person
	var target: Vector2 = life.path[life.leg]
	var next: Vector2 = person.place.move_toward(target,PACE*dt)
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
	person.place = next
	if next.is_equal_approx(target):
		life.leg += 1
		if life.leg>=life.path.size():
			settle(life,next,person.heading)
			person.heading = face_at(life)
			life.rest = stay(life)
	return false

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

func seek() -> bool:
	if not search:
		var life: Life = lives[seekers[0]]
		search = begin(life.id,life.person.place,at(life.spot,life))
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
		depart(life,search.path)
	else:
		# No way there just now: stay, and think of somewhere else later.
		life.spot = "about"
		life.rest = rng.randf_range(20.0,40.0)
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
				if not open_at(p) or not open_at((p+here)*.5):
					continue
				var total: float = s.cost[post]+here.distance_to(p)*footing(p)
				if total<s.cost.get(next,INF):
					s.cost[next] = total
					s.from[next] = post
					push(s.heap,[total+p.distance_to(s.goal)*1.1,next])
	return 0

# The way found, straightened where it is already open unless that would
# leave the lane. One leg each call, so a long walk never costs a frame.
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
		if effort_of(s.here,s.posts[j])<=effort_along(s.here,s.posts,i,j)*1.03 and clear_line(s.here,s.posts[j]):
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
	var n := maxi(1,ceili(a.distance_to(b)/.12))
	for i in range(1,n+1):
		if not motion.clear_spot(a.lerp(b,float(i)/n),0):
			return false
	return true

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
	if _script:
		_script[0][0] -= dt
		if _script[0][0]<=0:
			var line: Array = _script.pop_front()
			if not held.has(line[1]):
				said.append([line[1],line[2]])
			else:
				_script.clear()
		return
	for life in lives.values():
		life.quiet -= dt
		if life.quiet>0 or held.has(life.id) or life.person.walking:
			continue
		life.quiet = rng.randf_range(30.0,80.0)
		if not people.any(func(p): return p.distance_to(life.person.place)<EARSHOT):
			life.quiet = rng.randf_range(4.0,12.0)
			continue
		var beside := []
		for other in lives.values():
			if other!=life and not other.person.walking and not held.has(other.id) and other.person.place.distance_to(life.person.place)<4.2:
				beside.append(other.id)
		var missing: Array = Needs.mutters(life.id,floori(motion.weather.day)) if motion.weather else []
		var lines: Array = Voices.exchange(life.id,beside,hour,rng,missing)
		var delay := 0.0
		for line in lines:
			_script.append([delay,line[0],line[1]])
			delay = 2.2+line[1].length()*.045
			lives[line[0]].quiet = maxf(lives[line[0]].quiet,40.0)
		if _script:
			return
