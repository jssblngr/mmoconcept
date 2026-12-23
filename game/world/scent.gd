extends RefCounted

# How far apart two places are for something that has to walk there (0.49).
# Under the ground a creature smells along the tunnels rather than through the
# earth: a traveller two steps away behind a wall is a long way off, and a
# hungry one comes round by the way that is open. Only used on underground
# tiles; creatures of the open country still go by plain distance.
#
# The ground is taken in squares of two metres that are open all over, with no
# pillar or other solid thing in the middle of them. A field
# holds the walking distance to one square from every square within REACH. It
# is worked out once for each square a traveller (or a den) stands in and kept
# a while, so any number of creatures share it. It reads the map and nothing
# else, so the server and solo play always agree.

const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const STEP := 2.0
const SIDE := 96                # squares along a tile
const REACH := 56.0             # metres; more than any creature notices or follows
const KEPT := 160               # fields remembered
const NEXT := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]

static var _open := {}          # tile -> its squares, 1 where open
static var _things := {}        # square -> what stands in or over it: east, north, radius
static var _fields := {}        # square -> {square: metres}
static var _order: Array[Vector2i] = []

static func forget():
	_open.clear()
	_things.clear()
	_fields.clear()
	_order.clear()

static func square(p: Vector2) -> Vector2i:
	return Vector2i((p/STEP).floor())

static func middle(s: Vector2i) -> Vector2:
	return (Vector2(s)+Vector2(.5,.5))*STEP

static func open(s: Vector2i) -> bool:
	var key := Vector2i(floori(float(s.x)/SIDE),floori(float(s.y)/SIDE))
	var squares = _open.get(key)
	if squares==null:
		squares = read(key)
		_open[key] = squares
	return not squares.is_empty() and squares[(s.y-key.y*SIDE)*SIDE+s.x-key.x*SIDE]==1

static func read(key: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	var tile = Map.shared().ensure_chunk(key)
	if tile==null:
		return out
	out.resize(SIDE*SIDE)
	var kinds: PackedByteArray = tile.kinds
	var n := Ground.PIXELS
	for y in SIDE:
		var row := n-2-y*2
		for x in SIDE:
			var k := row*n+x*2
			if not (Ground.blocking(kinds[k]) or Ground.blocking(kinds[k+1]) or Ground.blocking(kinds[k+n]) or Ground.blocking(kinds[k+n+1])):
				out[y*SIDE+x] = 1
	var corner := key*SIDE
	for c in tile.prop_circles:
		var at := Vector2(c.x,c.y)
		var lo := square(at-Vector2.ONE*c.z)
		var hi := square(at+Vector2.ONE*c.z)
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var s := Vector2i(x,y)
				_things.get_or_add(s,[]).append(c)
				var own := s-corner
				if own.x>=0 and own.y>=0 and own.x<SIDE and own.y<SIDE and middle(s).distance_to(at)<c.z:
					out[own.y*SIDE+own.x] = 0
	return out

# Whether some solid thing stands over a point.
static func filled(p: Vector2) -> bool:
	var s := square(p)
	open(s)
	for c in _things.get(s,[]):
		if p.distance_squared_to(Vector2(c.x,c.y))<c.z*c.z*.92:
			return true
	return false

# The nearest open square to a point that may be hard against a wall.
static func footing(p: Vector2) -> Vector2i:
	var here := square(p)
	if open(here):
		return here
	var best := here
	var nearest := INF
	for d in NEXT:
		if open(here+d):
			var away := middle(here+d).distance_squared_to(p)
			if away<nearest:
				nearest = away
				best = here+d
	return best

static func field(p: Vector2) -> Dictionary:
	var start := footing(p)
	if _fields.has(start):
		return _fields[start]
	var found := {}
	if open(start):
		# Steps cost 5 straight and 7 aslant; a ring for every total.
		var rings: Array[PackedVector2Array] = []
		var last := int(REACH/STEP*5)
		rings.resize(last+8)
		rings[0] = PackedVector2Array([Vector2(start)])
		for cost in last+1:
			for q in rings[cost]:
				var at := Vector2i(q)
				if found.has(at):
					continue
				found[at] = cost*STEP/5.0
				for i in 8:
					var next: Vector2i = at+NEXT[i]
					if found.has(next) or not open(next):
						continue
					# No cutting a corner aslant.
					if i>3 and not (open(Vector2i(next.x,at.y)) and open(Vector2i(at.x,next.y))):
						continue
					rings[cost+(5 if i<4 else 7)].append(Vector2(next))
	_fields[start] = found
	_order.append(start)
	if _order.size()>KEPT:
		_fields.erase(_order.pop_front())
	return found

# Walking distance from one place to another, INF past REACH.
static func distance(from: Vector2,to: Vector2) -> float:
	var straight := from.distance_to(to)
	if straight<STEP*1.5 and clear(from,to):
		return straight
	if straight>REACH:
		return INF
	var d: float = field(to).get(footing(from),INF)
	return maxf(d,straight)

# Nothing solid on the straight line between two places.
static func clear(from: Vector2,to: Vector2) -> bool:
	var map = Map.shared()
	var steps := maxi(1,ceili(from.distance_to(to)/.6))
	for i in range(1,steps+1):
		var p := from.lerp(to,float(i)/steps)
		if map.blocked(p) or i<steps and filled(p):
			return false
	return true

# Where to head next to get from one place to another: straight there if
# nothing is between, else to the last square along the way still in sight.
static func toward(from: Vector2,to: Vector2) -> Vector2:
	if from.distance_squared_to(to)<1.0 or clear(from,to):
		return to
	var away := field(to)
	var at := footing(from)
	if not away.has(at):
		return to
	var goal := middle(at)
	for i in 5:
		var best: float = away[at]
		var next := at
		for d in NEXT:
			var there: float = away.get(at+d,INF)
			if there<best:
				best = there
				next = at+d
		if next==at:
			break
		at = next
		if i>0 and not clear(from,middle(at)):
			break
		goal = middle(at)
	return goal

# A place along the tunnels between near and far metres' walk from p. pick is
# 0 to 1. The same on every machine.
static func along(p: Vector2,near: float,far: float,pick: float) -> Vector2:
	var spots: Array[Vector2i] = []
	var away := field(p)
	for s in away:
		if away[s]>=near and away[s]<=far:
			spots.append(s)
	if spots.is_empty():
		return p
	spots.sort()
	return middle(spots[mini(int(pick*spots.size()),spots.size()-1)])
