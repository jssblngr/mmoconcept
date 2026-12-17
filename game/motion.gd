extends RefCounted

# Map coordinates are east and north. Obstacles are circles expanded by body radius.
const PITCH := 34.0
const Legacy = preload("res://legacy.gd")
# World north of the original Gullcross district's local origin.
const SOUTH := Legacy.SOUTH
# Where a fresh or departing traveller appears: the arrival marker beside the
# font (world/map.gd), or the old map's start while no tile holds a font.
static var START: Vector2 = preload("res://world/map.gd").shared().start_point()
var point := START
var velocity := Vector2.ZERO
var walls: Array[Rect2] = []
var obstacles: Array[Vector3] = []
var max_speed := 6.5
var acceleration := 24.0
var friction := 13.0
var brake := 46.0

# Immutable after landscape and resident placement. Cells retain original
# collision order, including neighbors a contact correction could push into.
const CELL := 12.0
var circles := {}
# The authored tile world (world/map.gd). Its edges and painted water hold
# for every motion; its circles join the cell index in index_map, in cells
# that never overlap the old map's.
var map = preload("res://world/map.gd").shared()
# The old map's fixed rules apply while the tiles are not the whole world.
var legacy: bool = not map.tiled()
var fallback: Array = []

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func index_map():
	circles.clear()
	for o in obstacles:
		index_circle(o)
	map = preload("res://world/map.gd").shared()
	legacy = not map.tiled()
	fallback = []
	if map.circles:
		fallback = obstacles+map.circles
		for o in map.circles:
			index_circle(o)

func index_circle(o: Vector3):
	var center := Vector2(o.x,o.y)
	var reach := Vector2.ONE*(o.z+3)
	var lo := cell_at(center-reach)
	var hi := cell_at(center+reach)
	for x in range(lo.x,hi.x+1):
		for n in range(lo.y,hi.y+1):
			var key := Vector2i(x,n)
			if not circles.has(key):
				circles[key] = []
			circles[key].append(o)

func share_map(other):
	obstacles = other.obstacles
	walls = other.walls
	circles = other.circles
	map = other.map
	legacy = other.legacy
	fallback = other.fallback

func near(p: Vector2) -> Array:
	return obstacles if circles.is_empty() else circles.get(cell_at(p),[])

func steer(offset: Vector2, height: float) -> Vector2:
	var distance := offset.length()/height
	var heading := Vector2(offset.x, -offset.y/sin(deg_to_rad(PITCH))).normalized()
	return heading * clampf((distance-0.027)/0.21,0,1)

func step(heading: Vector2, active: bool, dt: float):
	var rate := acceleration if active else friction
	if active and heading.is_zero_approx():
		rate = brake
	velocity = velocity.move_toward(heading*max_speed if active else Vector2.ZERO, rate*dt)
	point = constrain(point, point + velocity*dt)

func resolve_circles(next: Vector2, candidates: Array) -> Vector2:
	var start := next
	for o: Vector3 in candidates:
		var diff := next - Vector2(o.x,o.y)
		if diff.length_squared() < o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
			# Overlapping border rocks can propagate a correction beyond
			# the cell padding when starting inside inaccessible terrain.
			var everything: Array = obstacles if fallback.is_empty() else fallback
			if next.distance_squared_to(start)>9 and not is_same(candidates,everything):
				return resolve_circles(start,everything)
	return next

func constrain(origin: Vector2, next: Vector2) -> Vector2:
	next = resolve_circles(next,near(next))
	for wall in walls:
		if wall.has_point(next):
			if origin.x<=wall.position.x:
				next.x = wall.position.x-.001
			elif origin.x>=wall.end.x:
				next.x = wall.end.x
			elif origin.y<=wall.position.y:
				next.y = wall.position.y-.001
			else:
				next.y = wall.end.y
	# Keep the old channel solid except on the deck. Slide along the bank or rail.
	if legacy and Legacy.channel(next):
		if abs(origin.y-55)>=4.3:
			next.y = origin.y
		else:
			next.x = origin.x
	if map:
		next = map.keep(origin,next)
	return bounds(next)

# Tiles keep their own edges (map.keep). Off the tiles, the old map's bounds
# apply while it exists; once the tiles are the whole world nothing lies
# beyond them.
func bounds(p: Vector2) -> Vector2:
	if (map and map.covers(p)) or not legacy:
		return p
	return Legacy.bounds(p)

func clear_spot(p: Vector2) -> bool:
	if p!=bounds(p) or (legacy and Legacy.channel(p)):
		return false
	if not legacy and not map.covers(p):
		return false
	if map and map.blocked(p):
		return false
	for wall in walls:
		if wall.has_point(p):
			return false
	for o: Vector3 in near(p):
		if p.distance_to(Vector2(o.x,o.y))<o.z-.001:
			return false
	return true

func resume(p: Vector2) -> Vector2:
	if clear_spot(p):
		return p
	for ring in range(1,33):
		for i in 24:
			var candidate := p+Vector2.from_angle(i*TAU/24)*ring*.25
			if clear_spot(candidate):
				return candidate
	return START

# Keep contact solid even at a wall. A blocked step retains forward effort.
const BODY := .78
func block(origin: Vector2,neighbors: Array):
	if point==origin:
		return
	for other in neighbors:
		if point.distance_squared_to(other)<BODY*BODY and point.distance_squared_to(other)<origin.distance_squared_to(other):
			point = origin
			return
