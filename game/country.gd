extends RefCounted

# Where a den is living just now (0.77). A den marker says what lives in a piece of
# country, not on which square metre of it: while nobody is about, a den moves, as far
# from its marker as the kind's range allows (data/creatures.json). So nobody passes the
# same way twice, and nobody learns a safe line across the land by heart.
#
# Some ground stays quiet. Dens keep out of earshot of the supply road, where Barrow
# goes by, of the places people live in, and of certain stones, and never move nearer to a village than
# their marker is. What chases somebody follows them there all the same.
#
# Only whoever decides for the creatures asks: the server, or solo play.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const CELL := 24.0
const HEARD := 120.0        # as far from quiet ground as anybody asks
const TOWN := 40.0          # how much wider than one person's doorstep a village is
const VILLAGE := 700.0      # this near a font, no den moves nearer to it
const UNSEEN := 58.0        # and none turns up nearer than this to somebody's eyes
const HARMLESS := 12.0      # how near quiet ground what hurts nobody may live
const TRIES := 14
const DRAWN := .6           # the share of hunters' moves that go toward whoever is about

# 24 m square -> how far it is from the supply road, or from people. Not there: further than HEARD.
static var _quiet := {}
static var _read := false

static func quiet(p: Vector2) -> float:
	if not _read:
		_read = true
		var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/supply_road.json"))
		for i in range(1,line.size()):
			var a := Vector2(line[i-1][0],line[i-1][1])
			var b := Vector2(line[i][0],line[i][1])
			var steps := maxi(1,ceili(a.distance_to(b)/12.0))
			for k in steps:
				hush(a.lerp(b,float(k)/steps),0.0)
		var map = Map.shared()
		for id in map.residents:
			hush(map.residents[id].at,0.0)
		for f in map.fonts:
			hush(f.at,TOWN)
		# Nor does anything else care to live by certain stones (shun.gd).
		var kinds: Dictionary = preload("res://content.gd").data("creatures").get("kinds",{})
		for d in map.dens:
			if kinds.has(d.creature) and kinds[d.creature].habit=="shunner":
				hush(d.at,0.0)
	return _quiet.get(Vector2i((p/CELL).floor()),HEARD)

static func hush(at: Vector2,wide: float):
	var reach := ceili((HEARD+wide)/CELL)
	var middle := Vector2i((at/CELL).floor())
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var cell := middle+Vector2i(x,y)
			var d: float = maxf(0.0,((Vector2(cell)+Vector2(.5,.5))*CELL).distance_to(at)-wide)
			if d<_quiet.get(cell,HEARD):
				_quiet[cell] = d

# How far from quiet ground this one's home has to be, so that nobody who keeps to it is
# noticed. What bites nobody may live anywhere outside a village.
static func room(k: Dictionary) -> float:
	if not k.bites or k.habit in ["skittish","herd","wary","prowler","flock"]:
		return HARMLESS
	return minf(HEARD,maxf(k.get("aggro_radius",0.0),k.get("watch_radius",0.0))+k.get("patrol_reach",0.0)+10.0)

# A new place for a den, within far of its marker and need of quiet ground (room). dice:
# its own, so that a seed gives the same world again.
# eyes: where the travellers are.
static func move(motion,marker: Vector2,far: float,need: float,dice: RandomNumberGenerator,eyes: Array) -> Vector2:
	if far<=0:
		return marker
	var map = motion.map
	var home: Vector2 = map.near_font(marker) if map.fonts else Vector2.INF
	var allowed: float = marker.distance_to(home) if home.is_finite() and marker.distance_to(home)<VILLAGE else 0.0
	# What hunts has often got wind of somebody already, and is on its way.
	var drawn := need>HARMLESS and not eyes.is_empty() and dice.randf()<DRAWN
	var near := INF
	var best := marker
	var most := minf(quiet(marker)-need,0.0)
	for attempt in TRIES:
		var p: Vector2 = marker+Vector2.from_angle(dice.randf()*TAU)*far*sqrt(dice.randf())
		var score := minf(quiet(p)-need,0.0)
		if score<most or (score==most and best!=marker and not drawn):
			continue
		if allowed>0 and p.distance_to(home)<allowed:
			continue
		var to := INF
		for e: Vector2 in eyes:
			to = minf(to,e.distance_to(p))
		if to<UNSEEN or drawn and score==most and to>=near:
			continue
		if not open(motion,marker,p):
			continue
		best = p
		most = score
		near = to
		if most==0.0 and not drawn:
			break
	return best

# Room for a den, on dry land of the same piece as its marker, where the land has been read.
static func open(motion,marker: Vector2,p: Vector2) -> bool:
	var map = motion.map
	if map.lazy and not map.tiles.has(Map.key_at(p)):
		return false
	if map.kind_at(p) not in [Ground.GRASS,Ground.EARTH,Ground.SAND] or not motion.clear_spot(p,0):
		return false
	for i in 6:
		if not motion.clear_spot(p+Vector2.from_angle(i*TAU/6)*2.4,0):
			return false
	var steps := ceili(marker.distance_to(p)/5.0)
	for i in range(1,steps):
		var on: int = map.kind_at(marker.lerp(p,float(i)/steps))
		if on==Ground.WATER or on==Ground.CLIFF:
			return false
	return true
