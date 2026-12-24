@tool
extends Node3D

## One 192 m square of the world. The file name is its place on the grid:
## tile 8_9 starts 1536 m east and 1728 m north. The tile spans 192 m to the
## right (east) and 192 m up (north) in the Top view, from this node's origin.
## Its ground comes from two pictures beside it, 8_9_ground.png and
## 8_9_height.png. Drop props and markers anywhere inside the square.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Harvest = preload("res://world/harvest.gd")

var key := Vector2i.ZERO
# Set by tile_maker.gd (0.63), which lays the ground itself and sets down what
# stands on it a piece at a time. Those still to come are kept here.
var made := false
var waiting: Array[Node] = []
var _stamps := {}
var _clock := 0.0

func _ready():
	var parsed = Map.parse_name(scene_file_path.get_file()) if scene_file_path else null
	if parsed!=null:
		key = parsed
	if Engine.is_editor_hint():
		preview()
		return
	set_process(false)
	if made:
		return
	var tile = Map.shared().ensure_chunk(key)
	if tile and Ground.deep(key):
		dig()
	elif tile:
		Ground.prime()
		lay(tile,Ground.survey(tile.posts,tile.kinds,key),Harvest.sow(key,tile.posts,tile.kinds) if Harvest.fields(key) else [])

# The ground, and the corn on it, from what was reckoned out beforehand.
func lay(tile,land: Dictionary,beds: Array):
	add_child(Ground.raise(land))
	if tile.data.has("roofs"):
		preload("res://world/roofs.gd").tell(get_node("Ground").get_child(0).material_override,tile.data.roofs)
	Harvest.plant(self,beds)

# Down in the hive the walls are dug out in the background, once the lights
# that shine on them are known.
func dig():
	add_child(preload("res://world/hollow.gd").new())

# Everything that stands on it, set down yet or not.
func props() -> Array:
	return (get_node("Props").get_children() if has_node("Props") else [])+waiting

# All nine patches of this tile share one material. Let the local cutaway
# expose the stairwell and the room below the terrain without changing
# the height field used by movement or neighbouring tiles.
func cut_ground(area: Vector4,base: float):
	var ground := get_node_or_null("Ground")
	if ground:
		var mat: ShaderMaterial = ground.get_child(0).material_override
		mat.set_shader_parameter("room_bounds",area)
		mat.set_shader_parameter("room_floor",base)
	var viewer = get_parent().get("coast") if get_parent() else null
	if viewer and viewer.get("meadow"):
		viewer.meadow.look.set_shader_parameter("room_bounds",area+Vector4(0,0,.4,.4) if area.z>0 else area)
		viewer.meadow.look.set_shader_parameter("room_floor",base)

# Editor: redraw when a picture changes on disk, for example after painting
# it in another app and coming back.
func _process(dt: float):
	if not Engine.is_editor_hint():
		return
	_clock += dt
	if _clock<1.0:
		return
	_clock = 0
	if stamps()!=_stamps:
		preview()

func picture(k: Vector2i,which: String) -> String:
	return Map.SOURCES+Map.tile_name(k)+"_"+which+".png"

func stamps() -> Dictionary:
	var out := {}
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			for which in ["ground","height"]:
				var path := picture(key+Vector2i(dx,dy),which)
				out[path] = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0
	out[Ground.RELIEF] = FileAccess.get_modified_time(Ground.RELIEF) if FileAccess.file_exists(Ground.RELIEF) else 0
	return out

static func read(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(path))!=OK:
		return null
	return image

# Kinds and pixel heights for one tile, or null when it has no tile scene.
# Missing pictures mean flat grass. Wrong sizes are reported by the bake.
static func source(k: Vector2i) -> Variant:
	if not FileAccess.file_exists(Map.scene_path(k)):
		return null
	var kinds := PackedByteArray()
	kinds.resize(Ground.PIXELS*Ground.PIXELS)
	var heights := PackedFloat32Array()
	heights.resize(Ground.PIXELS*Ground.PIXELS)
	var base := Map.SOURCES+Map.tile_name(k)
	var painted := read(base+"_ground.png")
	if painted and painted.get_width()==Ground.PIXELS and painted.get_height()==Ground.PIXELS:
		kinds = Ground.classify(painted)
	var raised := read(base+"_height.png")
	if raised and raised.get_width()==Ground.PIXELS and raised.get_height()==Ground.PIXELS:
		heights = Ground.elevations(raised,Ground.deep(k))
	return [kinds,heights]

func preview():
	_stamps = stamps()
	for child in get_children():
		if String(child.name).begins_with("_Preview"):
			child.free()
	var sources := {}
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var s = source(key+Vector2i(dx,dy))
			if s!=null:
				sources[key+Vector2i(dx,dy)] = s
	if not sources.has(key):
		sources[key] = source_blank()
	var holder := Node3D.new()
	holder.name = "_Preview"
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var k := key+Vector2i(dx,dy)
			if not sources.has(k):
				continue
			var posts := Ground.posts(k,sources)
			# Neighbours are shown darker, for lining up paths and slopes.
			var land := Ground.node(posts,sources[k][0],1.0 if k==key else .5,k)
			land.position = Vector3(dx*Ground.TILE,0,-dy*Ground.TILE)
			holder.add_child(land)
			if k==key:
				# So dropped props land on the ground and Page Down snaps to it.
				var body := StaticBody3D.new()
				var shape := CollisionShape3D.new()
				shape.shape = Ground.mesh(posts).create_trimesh_shape()
				body.add_child(shape)
				land.add_child(body)
	holder.add_child(frame())
	add_child(holder)

static func source_blank() -> Array:
	var kinds := PackedByteArray()
	kinds.resize(Ground.PIXELS*Ground.PIXELS)
	var heights := PackedFloat32Array()
	heights.resize(Ground.PIXELS*Ground.PIXELS)
	return [kinds,heights]

# A thin yellow border around the square and the tile's name.
func frame() -> Node3D:
	var border := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffd35a")
	mat.no_depth_test = true
	var mesh := ImmediateMesh.new()
	var s := Ground.TILE
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in [Vector3(0,.1,0),Vector3(s,.1,0),Vector3(s,.1,-s),Vector3(0,.1,-s),Vector3(0,.1,0)]:
		mesh.surface_add_vertex(p)
	mesh.surface_end()
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.material_override = mat
	border.add_child(line)
	var text := Label3D.new()
	text.text = "Tile %s · %d m east, %d m north" % [Map.tile_name(key),key.x*int(s),key.y*int(s)]
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.fixed_size = true
	text.pixel_size = .0015
	text.font_size = 26
	text.outline_size = 8
	text.no_depth_test = true
	text.position = Vector3(s*.5,12,-s-4)
	border.add_child(text)
	return border
