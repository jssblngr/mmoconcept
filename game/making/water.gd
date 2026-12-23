extends RefCounted

# The rivers and the sea as the rules know them: the current, how deep it is
# and how far out. Read from the picture the water is drawn from
# (world/water.png, tools/penobay/water.py), the same one sea.gd reads, so a
# float drifts the way the river looks. Always through load(): an exported game
# carries the picture as Godot imported it and not the PNG itself.
#
# Nothing here decides where anyone can walk.

const Ground = preload("res://world/ground.gd")
const Sea = preload("res://sea.gd")

# x, y the current (east, north, metres a second), z metres out from the shore
# (land is below 0), w how open to the ocean, or below 0 how broken the river.
static func at(p: Vector2) -> Vector4:
	return Ground.water_here(p)

static func current(p: Vector2) -> Vector2:
	var w := at(p)
	return Vector2(w.x,w.y) if w.z>0 else Vector2.ZERO

# Metres out from where the water's edge is now, tide and all. Below 0 on land.
static func out(p: Vector2,tide: float) -> float:
	var w := at(p)
	return w.z+Sea.FLOOD*tide*Sea.tidal(w.w)

# How deep, 0 on dry land. The bed is not modelled anywhere: this is the one
# the river's current was worked out over, shelving to 2.75 m.
static func depth(p: Vector2,tide: float) -> float:
	var shore := out(p,tide)
	return .15+minf(shore*.13,2.6) if shore>0 else 0.0
