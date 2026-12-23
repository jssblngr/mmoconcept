extends RefCounted

# Whether laying something down would shut anybody in. A log may come down
# across the only way off a pier, or against a wall with somebody behind it.
# This looks over the ground around a new shape before it is laid (hands.gd),
# a few cells a tick, by the same rule a traveller's feet use. On open ground
# that is a matter of one walk round it: who can go all the way round a thing is
# not cut off by it.
#
# A nook too small to matter is closed off, and lets out whoever is in it
# (motion.gd resolve_made). When a larger piece of ground would be cut off, the
# shape is not laid at all: it lies there, and people step over it.

const CELL := .5
const AROUND := 6.0          # metres looked at on every side
const NOOK := 8              # cells, two square metres
const PACE := 10             # places looked at each tick
const STRIDE := .35          # and how far apart they are on the way round

var motion
var circles := []
var others := []
var box: Rect2
var wide := 0
var high := 0
var before := PackedByteArray()
var after := PackedByteArray()
var round := PackedVector2Array()
var free := true             # nothing met yet on the way round
var walked := 0
var was_: Pieces
var now_: Pieces
var answer := []             # what may be laid: the shape, with any nooks filled

func _init(motion_,circles_: Array,others_: Array):
	motion = motion_
	circles = circles_
	box = Rect2(circles[0].x,circles[0].y,0,0)
	for o: Vector3 in circles:
		box = box.merge(Rect2(o.x-o.z,o.y-o.z,2*o.z,2*o.z))
	box = box.grow(AROUND)
	others = others_.filter(func(o): return box.grow(o.z).has_point(Vector2(o.x,o.y)))
	wide = ceili(box.size.x/CELL)
	high = ceili(box.size.y/CELL)
	before.resize(wide*high)
	after.resize(wide*high)
	for o: Vector3 in circles:
		var r := o.z+STRIDE
		var n := ceili(TAU*r/STRIDE)
		for i in n:
			var p := Vector2(o.x,o.y)+Vector2.from_angle(TAU*i/n)*r
			if not circles.any(func(q): return p.distance_to(Vector2(q.x,q.y))<q.z+STRIDE-.01):
				round.append(p)

# A tick's worth. True once answer is known.
func work() -> bool:
	if free:
		for i in range(walked,mini(walked+PACE,round.size())):
			free = free and clear(round[i])
		walked += PACE
		if free and walked>=round.size():
			answer = circles
			return true
		if not free:
			walked = 0
		return false
	if walked<wide*high:
		for k in range(walked,mini(walked+PACE,wide*high)):
			look(k)
		walked += PACE
		return false
	if not was_:
		was_ = Pieces.new(before,wide)
		now_ = Pieces.new(after,wide)
	if not was_.work() or not now_.work():
		return false
	answer = judge()
	return true

func spot(k: int) -> Vector2:
	return box.position+(Vector2(k%wide,k/wide)+Vector2(.5,.5))*CELL

func clear(p: Vector2) -> bool:
	return motion.clear_spot(p,0) and not others.any(func(o): return p.distance_to(Vector2(o.x,o.y))<o.z)

func look(k: int):
	var p := spot(k)
	if not clear(p):
		return
	before[k] = 1
	for o: Vector3 in circles:
		if p.distance_to(Vector2(o.x,o.y))<o.z:
			return
	after[k] = 1

# Pieces of open ground: which one each cell belongs to, from 1.
class Pieces:
	const PACE := 60         # cells named each tick
	var open: PackedByteArray
	var wide := 0
	var of := PackedInt32Array()
	var count := 0
	var first := 0
	var edge := PackedInt32Array()

	func _init(open_: PackedByteArray,wide_: int):
		open = open_
		wide = wide_
		of.resize(open.size())

	func work() -> bool:
		for turn in PACE:
			if edge.is_empty():
				while first<open.size() and (not open[first] or of[first]):
					first += 1
				if first>=open.size():
					return true
				count += 1
				of[first] = count
				edge.append(first)
			var k := edge[edge.size()-1]
			edge.remove_at(edge.size()-1)
			var x := k%wide
			for n in [k-1 if x>0 else -1,k+1 if x<wide-1 else -1,k-wide,k+wide]:
				if n>=0 and n<open.size() and open[n] and not of[n]:
					of[n] = count
					edge.append(n)
		return false

func judge() -> Array:
	var was := was_.of
	var now := now_.of
	var cells := {}          # piece now -> its cells
	for k in now.size():
		if now[k]:
			if not cells.has(now[k]):
				cells[now[k]] = []
			cells[now[k]].append(k)
	var largest := {}        # piece before -> the largest piece left of it
	for piece in cells:
		var whole := was[cells[piece][0]]
		if not largest.has(whole) or cells[piece].size()>cells[largest[whole]].size():
			largest[whole] = piece
	var out := circles.duplicate()
	for piece in cells:
		if piece==largest[was[cells[piece][0]]]:
			continue
		if cells[piece].size()>NOOK:
			return []
		for k in cells[piece]:
			var p := spot(k)
			out.append(Vector3(p.x,p.y,CELL))
	return out
