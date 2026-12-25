extends RefCounted

# Who is about, by squares, for whatever only minds those close by (0.73).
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

func at(p: Vector2) -> Array:
	return squares.get(Vector2i((p/width).floor()),NOBODY)
