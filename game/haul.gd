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
const SHAFTS := 2.3    # metres from him back to the middle of the cart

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
	return {"n":lot.randi_range(PLAN.passengers[0],PLAN.passengers[1]),"odd":PLAN.odd[lot.randi()%PLAN.odd.size()]}
