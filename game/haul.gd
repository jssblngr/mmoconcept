extends RefCounted

# The carrier's day on the supply road, pier to Fort Rostock and back.
#
# Where he is comes from the world's clock alone, as the moon does (clock.gd):
# ask for any moment and get the answer. Nothing runs, is saved or is sent
# for him while nobody is near, however many roads and carriers there will be,
# and a server that restarts has lost nothing. decisions.md, "An empty place
# costs nothing".
#
# The road is written by tools/penobay/build_world.py, so it moves with the
# world. The hours, stops and passengers are in data/haul.json.

const Clock = preload("res://clock.gd")
const SHAFTS := 2.45   # metres from him back to the middle of the coach (carriage.gd)
const ROLLS := 1.3     # and so much further once he has let go of it, falling
const TURNS := 6.0     # and he turns his head to whoever is this near

static var PLAN: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/haul.json"))
static var LINE: PackedVector2Array = laid()
static var ALONG: PackedFloat32Array = measured()
static var LENGTH: float = ALONG[-1]
# Seconds from setting out: [begins, ends, metres then, metres after, stop].
static var OUT: Array = timetable(false)
static var BACK: Array = timetable(true)

static func laid() -> PackedVector2Array:
	var line := PackedVector2Array()
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://data/supply_road.json")):
		line.append(Vector2(p[0],p[1]))
	return line

static func measured() -> PackedFloat32Array:
	var along := PackedFloat32Array([0.0])
	for i in range(1,LINE.size()):
		along.append(along[-1]+LINE[i-1].distance_to(LINE[i]))
	return along

# How far along the road the point nearest to p is.
static func nearest(p: Vector2) -> float:
	var best := INF
	var found := 0.0
	for i in range(1,LINE.size()):
		var on := Geometry2D.get_closest_point_to_segment(p,LINE[i-1],LINE[i])
		if on.distance_squared_to(p)<best:
			best = on.distance_squared_to(p)
			found = ALONG[i-1]+LINE[i-1].distance_to(on)
	return found

static func timetable(back: bool) -> Array:
	var stops := []
	for id in PLAN.stops:
		var near: Array = PLAN.stops[id].near
		var s := nearest(Vector2(near[0],near[1]))
		stops.append([LENGTH-s if back else s,float(PLAN.stops[id].seconds),id])
	stops.sort_custom(func(a,b): return a[0]<b[0])
	stops.append([LENGTH,0.0,""])
	var legs := []
	var t := 0.0
	var gone := 0.0
	for stop in stops:
		var arrives: float = t+(stop[0]-gone)/PLAN.pace
		legs.append([t,arrives,gone,stop[0],""])
		gone = stop[0]
		t = arrives+stop[1]
		if stop[1]>0:
			legs.append([arrives,t,gone,gone,stop[2]])
	return legs

# Out to the fort today, or back to the pier?
static func outward(day: float) -> bool:
	return posmod(floori(day),2)==0

# The day at which he gets to the end of his way on that day.
static func arrives(day: float) -> float:
	return floorf(day)+PLAN.leaves/24.0+(OUT if outward(day) else BACK)[-1][1]/Clock.DAY

# Hours until he sets out, today.
static func until(day: float) -> float:
	return PLAN.leaves-(day-floorf(day))*24.0

# Everything about him at a moment. day is the clock's own (clock.gd day), days
# since the first spring with the hour in the fraction.
#   s        metres from the pier
#   out      loaded and bound for the fort, or empty and bound for the pier
#   walking  or standing, and at which stop ("" on the road or at either end)
static func when(day: float) -> Dictionary:
	var out := outward(day)
	var t: float = (day-floorf(day)-PLAN.leaves/24.0)*Clock.DAY
	var gone := 0.0
	var stop := ""
	var walking := false
	if t>0:
		gone = LENGTH
		for leg in OUT if out else BACK:
			if t<leg[1]:
				gone = lerpf(leg[2],leg[3],(t-leg[0])/(leg[1]-leg[0]))
				stop = leg[4]
				walking = stop==""
				break
	return {"s":gone if out else LENGTH-gone,"out":out,"walking":walking,"stop":stop}

# The point so many metres from the pier. Past either end is the end.
static func point(s: float) -> Vector2:
	var i := clampi(ALONG.bsearch(s),1,LINE.size()-1)
	return LINE[i-1].lerp(LINE[i],clampf((s-ALONG[i-1])/(ALONG[i]-ALONG[i-1]),0.0,1.0))

static func ahead(s: float,out: bool) -> Vector2:
	var way := 1.0 if out else -1.0
	var from := clampf(s,.5,LENGTH-.5)
	return point(from-.5*way).direction_to(point(from+.5*way))

# The middle of the cart, which follows in his steps. At the start of a day it
# stands straight behind him, off the end of the road.
static func cart(s: float,out: bool) -> Vector2:
	var behind := s-SHAFTS if out else s+SHAFTS
	if behind<0 or behind>LENGTH:
		return point(s)-ahead(s,out)*SHAFTS
	return point(behind)

# Who gets on that day: how many, and the odd one. The same all day and for
# everybody, and worked out like the rest.
static func passengers(day: float) -> Dictionary:
	var lot := RandomNumberGenerator.new()
	lot.seed = hash("carrier %d" % floori(day))
	var n := lot.randi_range(PLAN.passengers[0],PLAN.passengers[1])
	var odd: Array = PLAN.odd[lot.randi()%PLAN.odd.size()]
	return {"n":n,"odd":odd[0],"thing":odd[1]}

# On his way back he has nobody with him, and speaks of yesterday's.
static func words(line: String,day: float) -> String:
	if "{" not in line:
		return line
	var on := passengers(day if outward(day) else day-1.0)
	return line.format({"aboard":number(on.n),"Aboard":number(on.n).capitalize().replace(" ","-"),"fewer":number(on.n-3),"odd":on.odd,"thing":on.thing})

# How many of the n who can be seen on the coach are on it. They get on in the last hour
# before he sets out, the odd one last, and off again one at a time once he has stood at
# the fort's gate for a moment. stood: for how many seconds he has.
const LETS_OFF := 9.0
static func aboard(s: float,out: bool,day: float,n: int,stood: float) -> int:
	if s>LENGTH-1.0:
		return clampi(n-floori(stood/LETS_OFF),0,n) if out else 0
	if s<1.0 and outward(day):
		return clampi(floori((1.15-until(day))*n),0,n)
	return n if out else 0

const TENS := {2:"twenty",3:"thirty",4:"forty",5:"fifty"}
const ONES := ["","one","two","three","four","five","six","seven","eight","nine"]
static func number(n: int) -> String:
	return TENS[n/10]+("-"+ONES[n%10] if n%10 else "")

# How much of him there is, as circles nobody walks through (motion.gd bodies),
# while he isn't walking: himself, on his feet or not, so that a Healer has somebody
# to press against, and the cart.
const HIM := .52
const BED := .98
static func bulk(place: Vector2,way: Vector2,lies: bool) -> Array[Vector3]:
	var bed := place-way*(SHAFTS+(ROLLS if lies else 0.0))
	return [Vector3(bed.x,bed.y,BED),Vector3(place.x,place.y,HIM)]

# ------------------------------------------------------------ when he doesn't come

# What the server keeps of him, and all that it keeps: {} while nothing is wrong.
#   since   the day on which the fort began to go without
#   down    whether he is lying there, and s and out where, and bound which way
#   raised  the day on which somebody put him back on his feet
# How many days dearer things have become at the fort: none on the first, and one
# more with each day of the world for as long as he lies there. Once he is up they
# stay as they are until a full cart gets there.
static func dearer(short: Dictionary,day: float) -> int:
	if short.is_empty() or mended(short,day):
		return 0
	return maxi(0,floori((day if short.down else short.raised)-short.since))

# Whether the first full cart since then has come in.
static func mended(short: Dictionary,day: float) -> bool:
	if short.is_empty():
		return true
	if short.down:
		return false
	var trip: float = floorf(short.raised)
	while not outward(trip) or arrives(trip)<=short.raised:
		trip += 1.0
	return day>=arrives(trip)

# Has he been by? Each of them knows only that, and it is enough to work out which
# stretch of the road he is lying on. at is where he is ({"s","out"}).
static func asked(id: String,at: Dictionary) -> String:
	var said: Array = PLAN.asked[id]
	var been := false
	if id=="chum":
		been = at.s>END
	elif id=="sergeant":
		been = at.s>LENGTH-END
	else:
		var here := nearest(Vector2(PLAN.stops[id].near[0],PLAN.stops[id].near[1]))
		been = at.s>here+1.0 if at.out else at.s<here-1.0
	return said[0 if been else 1].replace("{on}","east" if at.out else "west")
const END := 30.0

# What somebody sends to be kept, or finds, may be anything at all.
static func read(saved) -> Dictionary:
	if not saved is Dictionary or not saved.get("down") is bool or not saved.get("out") is bool:
		return {}
	for key in ["since","s"]+([] if saved.down else ["raised"]):
		if not (saved.get(key) is float or saved.get(key) is int) or not is_finite(saved[key]):
			return {}
	var out := {"since":float(saved.since),"down":saved.down,"s":clampf(saved.s,0.0,LENGTH),"out":saved.out}
	if not saved.down:
		out.raised = float(saved.raised)
	return out
