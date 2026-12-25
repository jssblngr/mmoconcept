extends RefCounted

# Who is about, by squares, for whatever only minds those close by.
# Everybody is listed in their own square and in the eight round it. So one
# look finds all who are within a square's width, in the order they were added,
# and some who are a little further off: whoever asks still measures.
const NOBODY := []
var width: float
var squares := {}

func _init(across: float):
	width = across

func add(p: Vector2,what):
	var middle := Vector2i((p/width).floor())
	for x in range(middle.x-1,middle.x+2):
		for y in range(middle.y-1,middle.y+2):
			var square := Vector2i(x,y)
			var there = squares.get(square)
			if there==null:
				squares[square] = [what]
			else:
				there.append(what)

# Or kept from one tick to the next, and only looked at again for those who have
# come to another square. Everybody has a number, and the lists are in its order.
# The same lists as if all had been added afresh, in that order.
var stands := {}             # who -> their square

func follow(who,p: Vector2):
	var middle := Vector2i((p/width).floor())
	var before = stands.get(who)
	if before==middle:
		return
	if before!=null:
		forget(who)
	stands[who] = middle
	for x in range(middle.x-1,middle.x+2):
		for y in range(middle.y-1,middle.y+2):
			var square := Vector2i(x,y)
			var there = squares.get(square)
			if there==null:
				squares[square] = [who]
				continue
			var i: int = there.size()
			while i>0 and there[i-1].number>who.number:
				i -= 1
			there.insert(i,who)

func forget(who):
	var middle = stands.get(who)
	if middle==null:
		return
	stands.erase(who)
	for x in range(middle.x-1,middle.x+2):
		for y in range(middle.y-1,middle.y+2):
			var square := Vector2i(x,y)
			var there: Array = squares[square]
			there.erase(who)
			if there.is_empty():
				squares.erase(square)

# Whoever is not among these any more, however they went.
func keep(those: Array):
	if stands.size()==those.size():
		return
	var here := {}
	for who in those:
		here[who] = true
	for who in stands.keys():
		if not here.has(who):
			forget(who)

func at(p: Vector2) -> Array:
	return squares.get(Vector2i((p/width).floor()),NOBODY)
