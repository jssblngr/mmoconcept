extends RefCounted

# Map coordinates are east and north. Obstacles are circles expanded by body radius.
const PITCH := 34.0
# Where a fresh or departing traveller appears: the arrival marker beside the
# font (world/map.gd).
static var START: Vector2 = preload("res://world/map.gd").shared().start_point()
var point := START
var storey := 0  # signed, street level is zero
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
# Straight runs (map.gd segments: capsules) by cell, pushed against before
# circles, so a wall or the side of a house slides instead of catching.
var lines := {}
# Prop circles alone (not the shore circles that line painted water and
# cliff), by cell: what still holds inside a way (constrain).
var props := {}
# Chunks (192 m tiles) currently indexed into circles/props/lines (0.42).
var indexed_chunks := {}
# The authored tile world (world/map.gd). Its edges and painted water hold
# for every motion; its circles join the cell index in index_map or index_chunk.
var map = preload("res://world/map.gd").shared()
var fallback: Array = []
# Residents standing about, as circles (folk.gd keeps this list; it changes
# as they come and go, so it is never baked or indexed). One list is shared
# by everyone in the world, and a client holds the same one for prediction.
var bodies: Array = []
# What works put in the way (making/solids.gd), by cell: a standing tree, a
# log. Shared by everyone in the world, like bodies.
var made := {}

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func index_map():
	circles.clear()
	lines.clear()
	props.clear()
	indexed_chunks.clear()
	for o in obstacles:
		index_circle(o)
		index_circle(o,props)
	map = preload("res://world/map.gd").shared()
	fallback = []
	if map.lazy:
		# Boot fast: index only the 3x3 chunk neighbourhood around start_point.
		var home: Vector2i = map.key_at(map.start_point())
		for dy in [-1,0,1]:
			for dx in [-1,0,1]:
				var k := home+Vector2i(dx,dy)
				if map.has_chunk(k):
					index_chunk(k)
	elif map.circles:
		fallback = obstacles+map.loose
		for o in map.loose:
			index_circle(o)
		for o in map.loose_props:
			index_circle(o,props)
		for s in map.segments:
			index_line(s)

func index_chunk(key: Vector2i):
	if indexed_chunks.has(key) or not map.has_chunk(key):
		return
	var tile = map.ensure_chunk(key)
	if tile==null:
		return
	indexed_chunks[key] = tile
	for o in tile.loose:
		index_circle(o)
	for o in tile.loose_props:
		index_circle(o,props)
	for s in tile.segments:
		index_line(s)

func evict_chunk(key: Vector2i):
	var tile = indexed_chunks.get(key)
	if tile==null:
		return
	indexed_chunks.erase(key)
	for o in tile.loose:
		_unindex_circle(o,circles)
	for o in tile.loose_props:
		_unindex_circle(o,props)
	for s in tile.segments:
		_unindex_line(s)

func ensure_at(p: Vector2):
	if not map.lazy:
		return
	var k: Vector2i = map.key_at(p)
	if map.has_chunk(k) and not indexed_chunks.has(k):
		index_chunk(k)

func _unindex_circle(o: Vector3,from: Dictionary):
	var center := Vector2(o.x,o.y)
	var reach := Vector2.ONE*(o.z+3)
	var lo := cell_at(center-reach)
	var hi := cell_at(center+reach)
	for x in range(lo.x,hi.x+1):
		for n in range(lo.y,hi.y+1):
			var key := Vector2i(x,n)
			var arr = from.get(key)
			if arr:
				arr.erase(o)
				if arr.is_empty():
					from.erase(key)

func _unindex_line(s: AABB):
	var r := s.position.z+3
	var lo := cell_at(Vector2(minf(s.position.x,s.size.x)-r,minf(s.position.y,s.size.y)-r))
	var hi := cell_at(Vector2(maxf(s.position.x,s.size.x)+r,maxf(s.position.y,s.size.y)+r))
	for x in range(lo.x,hi.x+1):
		for n in range(lo.y,hi.y+1):
			var key := Vector2i(x,n)
			var arr = lines.get(key)
			if arr:
				arr.erase(s)
				if arr.is_empty():
					lines.erase(key)

func index_circle(o: Vector3,into:=circles):
	index_into(o,into)

static func index_into(o: Vector3,into: Dictionary):
	var center := Vector2(o.x,o.y)
	var reach := Vector2.ONE*(o.z+3)
	var lo := ((center-reach)/CELL).floor()
	var hi := ((center+reach)/CELL).floor()
	for x in range(int(lo.x),int(hi.x)+1):
		for n in range(int(lo.y),int(hi.y)+1):
			var key := Vector2i(x,n)
			if not into.has(key):
				into[key] = []
			into[key].append(o)

func index_line(s: AABB):
	var r := s.position.z+3
	var lo := cell_at(Vector2(minf(s.position.x,s.size.x)-r,minf(s.position.y,s.size.y)-r))
	var hi := cell_at(Vector2(maxf(s.position.x,s.size.x)+r,maxf(s.position.y,s.size.y)+r))
	for x in range(lo.x,hi.x+1):
		for n in range(lo.y,hi.y+1):
			var key := Vector2i(x,n)
			if not lines.has(key):
				lines[key] = []
			lines[key].append(s)

func share_map(other):
	obstacles = other.obstacles
	walls = other.walls
	circles = other.circles
	lines = other.lines
	props = other.props
	indexed_chunks = other.indexed_chunks
	map = other.map
	fallback = other.fallback
	bodies = other.bodies
	made = other.made

func near(p: Vector2) -> Array:
	ensure_at(p)
	return obstacles if (circles.is_empty() and not map.lazy) else circles.get(cell_at(p),[])

func steer(offset: Vector2, height: float) -> Vector2:
	var distance := offset.length()/height
	var heading := Vector2(offset.x, -offset.y/sin(deg_to_rad(PITCH))).normalized()
	return heading * clampf((distance-0.027)/0.21,0,1)

# Slopes (0.41). Walking uphill is slower and downhill a little faster, by
# how steep the ground is along the way you are heading: the rise over the
# next PROBE metres. Gentle ground (under LEVEL) counts as flat, so a kerb
# or the lip of a bridge does not catch. The same for travellers and
# creatures, on the server and in each client's prediction. Prototype
# tuning (docs/decisions.md): a 10% climb is walked at about 0.86 of full
# speed, 20% at 0.66, 30% at 0.51, 40% at 0.39 and nothing slower than
# CLIMB; downhill gains up to DESCENT. A built stair (world/pieces/stair.gd)
# is made for climbing: never slower than STAIR, however steep.
const PROBE := 1.5
const LEVEL := .03
const CLIMB := .3
const STAIR := .6
const DESCENT := 1.12

static func pace(grade: float) -> float:
	var g := maxf(absf(grade)-LEVEL,0.0)
	if grade>0:
		return maxf(CLIMB,1.0/(1.0+2.0*g+6.0*g*g))
	return minf(1.0+.6*g,DESCENT)

# Rise per metre from p toward direction (positive uphill).
func grade(p: Vector2,direction: Vector2,level:=0) -> float:
	if direction.is_zero_approx():
		return 0.0
	var probe := p+direction.normalized()*PROBE
	var plan = map.building_at(p)
	if plan:
		# Do not sample through a rail or over a drop at the end of a ramp.
		var flight = plan.flight_at(p,level)
		if flight:
			return direction.normalized().dot(flight.run.normalized())*plan.rise/flight.run.length()
		if not plan.bounds.has_point(probe) or plan.flight_at(probe,level):
			return 0.0
	return (map.height(probe,level)-map.height(p,level))/PROBE

func step(heading: Vector2, active: bool, dt: float):
	var rate := acceleration if active else friction
	if active and heading.is_zero_approx():
		rate = brake
	var goal := Vector2.ZERO
	if active:
		var ease := pace(grade(point,heading,storey))
		if ease<STAIR and (map.on_stair(point) or map.building_at(point)!=null):
			ease = STAIR
		goal = heading*max_speed*ease
	velocity = velocity.move_toward(goal, rate*dt)
	move_to(constrain(point, point + velocity*dt))

# Re-evaluate the landing on every accepted step, including a rollback
# when another traveller is standing across the middle of the flight. A step
# over a seam (0.49) comes out on its other side, with the same heading.
func move_to(p: Vector2):
	if map.seams:
		p = map.through(point,p)
	point = p
	var plan = map.building_at(p)
	if plan:
		storey = plan.level_at(p,storey)

func shares_space(other) -> bool:
	return map.connected(point,storey,other.point,other.storey)

func height_at(p: Vector2) -> float:
	return map.height(p,storey)

# Out of a capsule along its normal: the part of a step along the wall is kept.
# Without edges, the straight runs of shore (map.gd EDGE) are passed over.
static func resolve_lines(next: Vector2,candidates: Array,origin: Vector2,edges:=true) -> Vector2:
	for s: AABB in candidates:
		if not edges and s.size.z!=0.0:
			continue
		var a := Vector2(s.position.x,s.position.y)
		var b := Vector2(s.size.x,s.size.y)
		var r := s.position.z
		var q := Geometry2D.get_closest_point_to_segment(next,a,b)
		var diff := next-q
		var d2 := diff.length_squared()
		if d2<r*r:
			if d2<1e-12:
				# Exactly on the line: back out on the side the step came from.
				diff = (b-a).orthogonal()
				if diff.dot(origin-q)<0:
					diff = -diff
			next = q+diff.normalized()*r
	return next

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

func resolve_bodies(next: Vector2) -> Vector2:
	# Residents keep to the street: nobody upstairs or below meets them.
	if storey!=0 and map.building_at(next):
		return next
	for o: Vector3 in bodies:
		var diff := next-Vector2(o.x,o.y)
		if diff.length_squared()<o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
	return next

# Round what a work put in the way. Whoever is already inside one, because a
# tree came down on them or grew back, is not held or thrown out: it lets them
# walk any way they like until they are clear. SUNK keeps rounding from
# counting as inside.
const SUNK := .02
func resolve_made(next: Vector2,origin: Vector2) -> Vector2:
	if made.is_empty() or (storey!=0 and map.building_at(next)):
		return next
	var candidates: Array = made.get(cell_at(next),[])
	var met := false
	for o: Vector3 in candidates:
		if next.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z:
			met = true
			break
	if not met:
		return next
	for o: Vector3 in candidates:
		if origin.distance_to(Vector2(o.x,o.y))<o.z-SUNK:
			return next
	for turn in 2:
		for o: Vector3 in candidates:
			var diff := next-Vector2(o.x,o.y)
			if diff.length_squared()<o.z*o.z:
				next += diff.normalized()*(o.z-diff.length())
	# Between two circles there may be no way round: then stay put.
	for o: Vector3 in candidates:
		if next.distance_to(Vector2(o.x,o.y))<o.z-SUNK*.5:
			return origin
	return next

# Dragged along (making/hand.gd tow), as far as the ground allows.
func carry(by: Vector2):
	if by!=Vector2.ZERO:
		move_to(constrain(point,point+by))

# Concealed ways (map.gd ways) this walker knows, by name: set from the
# traveller's Pathfinding by the server (wardrobe.gd apply_training) and
# told to their own client for prediction. Creatures never pass.
var passes := {}

# Whether a step from origin to p may use a way: one this walker knows, one
# a shared discovery holds open, or, on a closed shared way, a step back
# toward its shore end (so it can never trap anyone).
func opening(p: Vector2,origin:=Vector2.INF) -> bool:
	if passes.is_empty() and map.ways.is_empty():
		return false
	for way in map.ways:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,way.a,way.b))>way.r:
			continue
		if way.site:
			if map.open_sites.has(way.site) or (origin.is_finite() and p.distance_to(way.a)<origin.distance_to(way.a)-1e-6):
				return true
		elif passes.has(way.name):
			return true
	return false

# How close to a barred gate's line anyone comes.
const BAR := .45

# walker is false for creatures: they never take a concealed way, and nobody
# asks them for a toll.
func constrain(origin: Vector2, next: Vector2, walker:=true) -> Vector2:
	var kept := find_way(origin,next,walker)
	return hold_gates(origin,kept) if walker and map.gates else kept

# Guarded gates (toll.gd) stop only a step toward what they guard, by someone
# who may not pass. Stepping back, and coming out from behind one, is always
# free, so a gate can never trap anyone.
func hold_gates(origin: Vector2,next: Vector2) -> Vector2:
	for gate in map.gates:
		var to: float = (next-gate.at).dot(gate.along)
		var from: float = (origin-gate.at).dot(gate.along)
		if from>=0 or to<=-BAR or to<=from or passes.has("gate "+gate.gate):
			continue
		if absf((next-gate.at).dot(gate.along.orthogonal()))<=gate.half:
			next -= gate.along*(to-maxf(from,-BAR))
	return next

func find_way(origin: Vector2, next: Vector2, walker:=true) -> Vector2:
	if walker and opening(next,origin):
		return along_way(origin,next)
	var kept := ground(origin,next)
	var plan = map.building_at(origin)
	var level := storey if walker else 0
	if plan:
		kept = resolve_lines(kept,plan.walls[level],origin)
		if not walker:
			kept = resolve_lines(kept,plan.entrances,origin)
		if level!=0 and not plan.bounds.has_point(kept):
			return origin
	# Stopped dead at the side of a way this walker is on (open water beyond
	# it, with no shore to slide along): slide along the way's side instead,
	# as along a wall, keeping the part of the step along the way.
	if walker and kept==origin and next!=origin:
		for way in ways_at(origin):
			var q := Geometry2D.get_closest_point_to_segment(next,way.a,way.b)
			var side: Vector2 = q+(next-q).limit_length(way.r-.001)
			if side!=origin and opening(side,origin):
				return along_way(origin,side)
	return kept

# Inside a way this walker may use: water, rock and shore (the ground edge's
# circles and runs) do not stop them there. Props (walls, houses, rocks set
# down as props) and residents still do, and nothing lies beyond the tiles.
func along_way(origin: Vector2,next: Vector2) -> Vector2:
	ensure_at(next)
	if not lines.is_empty():
		next = resolve_lines(next,lines.get(cell_at(next),[]),origin,false)
	for o: Vector3 in (obstacles if (circles.is_empty() and not map.lazy) else props.get(cell_at(next),[])):
		var diff := next-Vector2(o.x,o.y)
		if diff.length_squared()<o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
	next = resolve_made(resolve_bodies(next),origin)
	for wall in walls:
		if wall.has_point(next):
			return origin
	if not map.covers(next) or (map.blocked(next) and not opening(next,origin)):
		return origin
	return next

# The ways whose strip holds p and that this walker could ever use.
func ways_at(p: Vector2) -> Array:
	var out := []
	for way in map.ways:
		if (way.site or passes.has(way.name)) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,way.a,way.b))<=way.r:
			out.append(way)
	return out

# Everything but a way: runs, circles, old walls, the tiles' edges and ground.
func ground(origin: Vector2, next: Vector2) -> Vector2:
	ensure_at(next)
	if not lines.is_empty():
		next = resolve_lines(next,lines.get(cell_at(next),[]),origin)
	next = resolve_circles(next,near(next))
	next = resolve_made(resolve_bodies(next),origin)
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
	# Tiles keep their own edges and painted water; nothing lies beyond them.
	return map.keep(origin,next)

func clear_spot(p: Vector2,level:=storey) -> bool:
	var plan = map.building_at(p)
	if plan:
		if not plan.clear(p,level):
			return false
	elif level!=0:
		return false
	if not map.covers(p) or map.blocked(p):
		return false
	ensure_at(p)
	for wall in walls:
		if wall.has_point(p):
			return false
	for o: Vector3 in near(p):
		if p.distance_to(Vector2(o.x,o.y))<o.z-.001:
			return false
	for s: AABB in lines.get(cell_at(p),[]):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y)))<s.position.z-.001:
			return false
	return true

func resume(p: Vector2,level:=0) -> Vector2:
	storey = level
	if storey!=0:
		var plan = map.building_at(p)
		if not plan or not plan.walls.has(storey):
			storey = 0
	var found := free_spot(p,storey)
	if found==START:
		storey = 0
	return found

# Beside the font nearest a place: the arrival marker at home, or a step
# south of any other font.
func return_point(p: Vector2) -> Vector2:
	var font: Vector2 = map.near_font(p)
	return START if font==map.font_point() else free_spot(font+Vector2(0,-1.9))

# Creature placement always probes the street and never relocates the
# local traveller, even when the two share a Motion instance in solo play.
func free_spot(p: Vector2,level:=0) -> Vector2:
	if clear_spot(p,level):
		return p
	for ring in range(1,33):
		for i in 24:
			var candidate := p+Vector2.from_angle(i*TAU/24)*ring*.25
			if clear_spot(candidate,level):
				return candidate
	return START

# Keep contact solid even at a wall. A blocked step retains forward effort.
const BODY := .78
func block(origin: Vector2,neighbors: Array):
	if point==origin:
		return
	for other in neighbors:
		if point.distance_squared_to(other)<BODY*BODY and point.distance_squared_to(other)<origin.distance_squared_to(other):
			move_to(origin)
			return
