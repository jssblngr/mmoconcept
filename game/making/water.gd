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
static var _chart: Image

static func chart() -> Image:
	if not _chart:
		_chart = Ground.water_map().get_image()
		if _chart.is_compressed():
			_chart.decompress()
	return _chart

# x, y the current (east, north, metres a second), z metres out from the shore
# (land is below 0), w how open to the ocean, or below 0 how broken the river.
# Whoever changes sea.gd chart_at changes this. tests/hands.gd compares them.
static func at(p: Vector2) -> Vector4:
	if not Sea.MAP.has_point(p):
		return Vector4(0,0,47,1.0 if p.x<Sea.MAP.position.x else 0.0)
	var picture := chart()
	var c := picture.get_pixel(int((p.x-Sea.MAP.position.x)/Sea.MAP.size.x*picture.get_width()),int((Sea.MAP.end.y-p.y)/Sea.MAP.size.y*picture.get_height()))
	return Vector4((c.r8-128)*.0315,(c.g8-128)*.0315,c.b8*.25-16.0,(c.a8-128)/127.0)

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
