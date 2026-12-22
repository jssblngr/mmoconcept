@tool
extends "res://world/pieces/walk_in.gd"

# The viewer selects one section through the building. A room includes
# the flights that touch it, drawn at the same height from either end.
var rooms := {}
var shown_level := 0
var cut := false

var spacing: float

func prepare_levels(half: Vector2,roof: float,rise: float):
	spacing = rise
	prepare(half,roof)
	if room:
		var sight := ShaderMaterial.new()
		sight.shader = preload("res://world/pieces/interior.gdshader")
		room.material_override = sight

func _process(dt: float):
	super(dt)
	if not room or not room.material_override:
		return
	var level := 0
	if room.visible:
		var p: Vector2 = stream.focus()
		var local := to_local(Vector3(p.x,global_position.y,-p.y))
		if absf(local.x)<extent.x and absf(local.z)<extent.y:
			level = stream.focus_storey()
		room.material_override.set_shader_parameter("feet",Vector3(p.x,stream.map.height(p,level),-p.y))
	if cut!=room.visible or level!=shown_level:
		cut = room.visible
		shown_level = level
		if cut:
			room.mesh = floor_mesh(level)
		var tile := get_parent()
		while tile and tile!=stream and not tile.has_method("cut_ground"):
			tile = tile.get_parent()
		if tile and tile.has_method("cut_ground"):
			var area := Vector4(global_position.x,global_position.z,extent.x,extent.y)
			tile.cut_ground(area if cut and level<=0 else Vector4.ZERO,global_position.y+minf(level,0)*spacing)

func interior() -> ArrayMesh:
	return floor_mesh(0)

func floor_mesh(level: int) -> ArrayMesh:
	if not rooms.has(level):
		rooms[level] = build_level(level)
	return rooms[level]

func build_level(_level: int) -> ArrayMesh:
	return null
