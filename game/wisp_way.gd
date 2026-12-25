extends RefCounted

# The way to help, for somebody who is a small light (wisp.gd): from wherever
# they are, over squares they know, to each settlement they have been to. Every
# known square is given how far it is from there, spreading out from it a few
# squares a tick, so that nobody waits for a long memory. Then a light only has
# to look which of its neighbours is nearer. Made when somebody gets up as one
# and gone with it: while nobody is, there is nothing here.

const Walks = preload("res://walks.gd")
const AT_ONCE := 80           # squares a tick, about half a millisecond
const AHEAD := 3              # squares along the way that the glow is seen
const AGAIN := 12             # steps between two looks from the same square
const NEAR := 40.0            # metres from the middle of it: there are real lights
const SIDES := [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]

var light: WeakRef            # wisp.gd
var fields := []              # [which, its middle, square -> squares from it]
var _edge := []               # what is still to be spread from, of the first unfinished one
var _field := 0
var _doors := {}              # a square with a doorway -> [square beyond, where the doorway is]
var _last := Vector2i(1<<30,0)
var _whole := 0
var _since := 0
var glows := []               # [which, unit vector, 0 to 1]

func _init(of,map,havens: Array):
	light = weakref(of)
	for seam in map.seams:
		if seam.shift!=Vector2.ZERO:
			_doors[Walks.square(seam.at)] = [Walks.square(seam.at+seam.shift),seam.at]
	for i in havens.size():
		var middle := Walks.square(havens[i])
		if been(of,middle):
			fields.append([i,havens[i],{}])
	fields.sort_custom(func(a,b): return a[1].distance_squared_to(of.point)<b[1].distance_squared_to(of.point))
	begin()

static func been(of,middle: Vector2i) -> bool:
	return of.open(middle) and of.walks.knows_square(middle)

func begin():
	_edge = []
	if _field<fields.size():
		var s := Walks.square(fields[_field][1])
		fields[_field][2][s] = 0
		_edge = [s]

func done() -> bool:
	return _field>=fields.size()

func beside(s: Vector2i) -> Array:
	var out := SIDES.map(func(d): return s+d)
	if _doors.has(s):
		out.append(_doors[s][0])
	return out

func spread(most:=AT_ONCE):
	var of = light.get_ref()
	while most>0 and _field<fields.size():
		var far: Dictionary = fields[_field][2]
		var next := []
		for i in _edge.size():
			if most<=0:
				next = _edge.slice(i)+next
				break
			most -= 1
			var s: Vector2i = _edge[i]
			for d in 5 if _doors.has(s) else 4:
				var q: Vector2i = s+SIDES[d] if d<4 else _doors[s][0]
				if not far.has(q) and of.open(q):
					far[q] = far[s]+1
					next.append(q)
		_edge = next
		if _edge.is_empty():
			_field += 1
			begin()

# Each step of the light. What it is shown changes only with the square it is in,
# or when another settlement's way has been worked out.
func advance():
	if not done():
		spread()
	var of = light.get_ref()
	var here := Walks.square(of.point)
	_since += 1
	if here==_last and _whole==_field and _since<AGAIN:
		return
	_last = here
	_since = 0
	_whole = _field
	glows.clear()
	var found := []
	for i in mini(_field+1,fields.size()):
		var far: Dictionary = fields[i][2]
		# One still being worked out may already have come this far.
		if far.has(here):
			found.append([far[here],i])
	found.sort()
	var rank := 0
	for f in found:
		var middle: Vector2 = fields[f[1]][1]
		if of.point.distance_to(middle)>NEAR:
			var goal := along(of,fields[f[1]][2],here,middle)
			glows.append([fields[f[1]][0],of.point.direction_to(goal),maxf(.22,1.0-.32*rank)])
		rank += 1

# A few squares along the way, so that it doesn't twitch from side to side, but
# never across ground they don't know: whoever goes straight for it gets there.
func along(of,far: Dictionary,here: Vector2i,middle: Vector2) -> Vector2:
	var s := here
	var goal := middle
	for i in AHEAD:
		if far[s]==0:
			return middle if i==0 or clear(of,middle) else goal
		var best := s
		for q in beside(s):
			if far.get(q,1<<30)<far[best]:
				best = q
		if _doors.has(s) and best==_doors[s][0]:
			return _doors[s][1]
		s = best
		var there := (Vector2(s)+Vector2(.5,.5))*Walks.SIDE
		if i>0 and not clear(of,there):
			break
		goal = there
	return goal

func clear(of,to: Vector2) -> bool:
	var steps := ceili(of.point.distance_to(to)/6.0)
	for i in range(1,steps):
		if not of.open(Walks.square(of.point.lerp(to,float(i)/steps))):
			return false
	return true
