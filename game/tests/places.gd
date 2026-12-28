# Fixed places in the west region that the mechanics suites borrow.
# The generator keeps the Highsward green (Rect2(736,656,50,76)) empty and
# tests/west.gd checks that it stays open and level, so a tile edit that
# fills it is reported in plain words instead of as a puzzling care or
# training failure.
extends RefCounted

# Open, level grass in tile 8_20 (east of Pebblewick) where two travellers can stand and work.
const OPEN := Vector2(1650,3936)
# The spot the old suites placed a bristleback at, (53.6,36), moved by the
# same offset so every distance in the suites is unchanged.
const BEAST := OPEN+Vector2(23.6,16)
# The open area tests may use around OPEN.
const AREA := Rect2(OPEN+Vector2(-6,-6),Vector2(42,30))

# A record as it was before 0.46, when nobody had hands to hold things in.
static func before_hands(record: Dictionary) -> Dictionary:
	record.worn.erase("Left")
	record.worn.erase("Right")
	record.bag.erase("torch")
	return before_neck(record)

# Before 0.92 one torch that never burned down, lit or at the belt.
static func before_burning(record: Dictionary) -> Dictionary:
	record.erase("burned")
	if "torch" in record.worn.values():
		record.bag.erase("torch")
	elif record.bag.has("torch"):
		record.bag.torch = 1.0
	return record

# And before 0.75 nothing at the neck.
static func before_neck(record: Dictionary) -> Dictionary:
	before_burning(record)
	record.worn.erase("Neck")
	record.worn.erase("Gloves")      # nor any gloves before 30
	return record

# A walking route between two open points as a few straight legs, found on a
# half-metre grid with the same rule a traveller's feet use
# (Motion.clear_spot). The mechanics suites once walked a few metres across
# the old town in straight lines; in the west region they walk real streets.
# Empty when no route exists within the search margin.
static func route(motion,from: Vector2,to: Vector2,margin := 60.0) -> Array[Vector2]:
	if open_line(motion,from,to):
		return [to]
	const CELL := .5
	var box := Rect2(from,Vector2.ZERO).expand(to).grow(margin)
	var w := int(ceil(box.size.x/CELL))
	var h := int(ceil(box.size.y/CELL))
	var centre := func(k: int) -> Vector2:
		return box.position+(Vector2(k%w,k/w)+Vector2(.5,.5))*CELL
	# Ensure chunks covering the search box are loaded and indexed.
	var solid: Array = motion.obstacles.duplicate()
	var segs: Array = []
	if motion.map.lazy:
		var t0 := Vector2i(floori(box.position.x/motion.map.TILE),floori(box.position.y/motion.map.TILE))
		var t1 := Vector2i(floori(box.end.x/motion.map.TILE),floori(box.end.y/motion.map.TILE))
		for ty in range(t0.y,t1.y+1):
			for tx in range(t0.x,t1.x+1):
				var key := Vector2i(tx,ty)
				if not motion.map.has_chunk(key):
					continue
				motion.index_chunk(key)
				var tile = motion.map.tiles.get(key)
				if tile:
					solid.append_array(tile.prop_circles)
					solid.append_array(tile.shore_circles)
					segs.append_array(tile.segments)
	else:
		solid.append_array(motion.map.circles)
		segs = motion.map.segments
	# Open cells: ground a foot may stand on, then every solid circle cut out
	# (Motion.clear_spot, done for the whole box at once).
	var open := PackedByteArray()
	open.resize(w*h)
	for k in w*h:
		var c: Vector2 = centre.call(k)
		if motion.map.covers(c) and not motion.map.blocked(c):
			open[k] = 1
	for o: Vector3 in solid:
		if o.x+o.z<box.position.x or o.x-o.z>box.end.x or o.y+o.z<box.position.y or o.y-o.z>box.end.y:
			continue
		var x0 := maxi(int((o.x-o.z-box.position.x)/CELL),0)
		var x1 := mini(int((o.x+o.z-box.position.x)/CELL),w-1)
		var y0 := maxi(int((o.y-o.z-box.position.y)/CELL),0)
		var y1 := mini(int((o.y+o.z-box.position.y)/CELL),h-1)
		for y in range(y0,y1+1):
			for x in range(x0,x1+1):
				var k := y*w+x
				if open[k] and centre.call(k).distance_to(Vector2(o.x,o.y))<o.z-.001:
					open[k] = 0
	# Straight runs (0.39): the capsules joining rows of circles.
	for run: AABB in segs:
		var a := Vector2(run.position.x,run.position.y)
		var b := Vector2(run.size.x,run.size.y)
		var r := run.position.z
		var lo := a.min(b)-Vector2.ONE*r
		var hi := a.max(b)+Vector2.ONE*r
		if hi.x<box.position.x or lo.x>box.end.x or hi.y<box.position.y or lo.y>box.end.y:
			continue
		var x0 := maxi(int((lo.x-box.position.x)/CELL),0)
		var x1 := mini(int((hi.x-box.position.x)/CELL),w-1)
		var y0 := maxi(int((lo.y-box.position.y)/CELL),0)
		var y1 := mini(int((hi.y-box.position.y)/CELL),h-1)
		for y in range(y0,y1+1):
			for x in range(x0,x1+1):
				var k := y*w+x
				if open[k]:
					var c: Vector2 = centre.call(k)
					if c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b))<r-.001:
						open[k] = 0
	var first: int = int((from.y-box.position.y)/CELL)*w+int((from.x-box.position.x)/CELL)
	var last: int = int((to.y-box.position.y)/CELL)*w+int((to.x-box.position.x)/CELL)
	open[first] = 1
	open[last] = 1
	var parent := PackedInt32Array()
	parent.resize(w*h)
	parent.fill(-2)
	parent[first] = -1
	var queue := PackedInt32Array([first])
	var head := 0
	while head<queue.size() and parent[last]==-2:
		var k := queue[head]
		head += 1
		var x := k%w
		for n in [k-1 if x>0 else -1,k+1 if x<w-1 else -1,k-w,k+w]:
			if n>=0 and n<w*h and open[n] and parent[n]==-2:
				parent[n] = k
				queue.append(n)
	if parent[last]==-2:
		return []
	var cells: Array[Vector2] = []
	var k := last
	while k!=-1:
		cells.push_front(centre.call(k))
		k = parent[k]
	cells[0] = from
	cells[-1] = to
	var legs: Array[Vector2] = []
	var i := 0
	var end := cells.size()-1
	while i<end:
		# The farthest cell in sight, by doubling then halving the stride.
		var good := i+1
		var stride := 1
		while good+stride<=end and open_line(motion,cells[i],cells[good+stride]):
			good += stride
			stride *= 2
		while stride>1:
			stride /= 2
			if good+stride<=end and open_line(motion,cells[i],cells[good+stride]):
				good += stride
		legs.append(cells[good])
		i = good
	return legs

static func open_line(motion,a: Vector2,b: Vector2) -> bool:
	var steps := int(ceil(a.distance_to(b)/.2))
	for s in range(1,steps):
		if not motion.clear_spot(a.lerp(b,float(s)/steps)):
			return false
	return true

# The bristleback at the farm edge (tile 9_7), the first one a traveller
# meets walking east out of town, as the old town's first spider was. Since
# 0.39 its den is pinned to the plain variant and found by name.
static func first_beast(fight):
	return fight.at_den("FarmEdge")
