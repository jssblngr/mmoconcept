@tool
extends MeshInstance3D

# A living fire (0.44): flames, embers, smoke and glow in one draw. Drop one
# into a prop's scene, named with a leading underscore so it is no part of
# the footprint. The light it throws belongs to lamps.gd, which finds the
# prop by its scene; nothing here is gameplay.

## Metres across the fire bed. The flames stand about three times as tall.
@export var bed := .5:
	set(value):
		bed = value
		lay()
## None at all leaves only the smoke, for a chimney.
@export_range(0,8) var tongues := 5:
	set(value):
		tongues = value
		lay()
@export_range(0,16) var embers := 9:
	set(value):
		embers = value
		lay()
@export_range(0,6) var smoke := 4:
	set(value):
		smoke = value
		lay()
## Crossed logs under the flames.
@export var logs := false
## Burns only after dark: lit at dusk, out at dawn.
@export var by_night := false
## Smokes for an hour or two round noon and at no other time (lamps.gd).
@export var by_noon := false

static var look: ShaderMaterial
static var _beds := {}

func _ready():
	lay()

func lay():
	if not is_inside_tree():
		return
	if not look:
		look = ShaderMaterial.new()
		look.shader = preload("res://art/flame.gdshader")
		look.set_shader_parameter("grain",preload("res://world/grain.tres"))
	var key := [bed,tongues,embers,smoke]
	if not _beds.has(key):
		_beds[key] = build()
	mesh = _beds[key]
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 90.0
	visibility_range_end_margin = 6.0
	if logs and not has_node("_Logs"):
		var wood := MeshInstance3D.new()
		wood.name = "_Logs"
		wood.mesh = stack(bed)
		wood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wood.visibility_range_end = 90.0
		add_child(wood)

func burn(how: float):
	visible = how>.01
	set_instance_shader_parameter("burn",how)

# How far a torch in the hand has burned down, 0 not at all to 1 (carried.gd): lower and
# redder, with more smoke. Of nothing but smoke, a thread.
func sink(how: float):
	set_instance_shader_parameter("low",how)

# How far it is the Sun's own (sunfire.gd), 0 not at all to 1.
func gild(how: float):
	set_instance_shader_parameter("gold",how)

# Logs leaning together over a bed of coals, charred where they meet.
static var _stacks := {}
static func stack(wide: float) -> ArrayMesh:
	if not _stacks.has(wide):
		var forge = preload("res://world/pieces/forge.gd").new(11)
		for i in 9:
			var way := i*TAU/9
			var at := Vector3(cos(way),0,sin(way))*wide*(.18+.22*(i%3))
			forge.box(at+Vector3(0,.01,0),Vector3(.13,.09,.11)*wide*2.0,[Color("3a1a12"),Color("d2521b"),Color("1f1512")][i%3],Basis(Vector3.UP,way*1.7))
		for i in 6:
			var way := i*TAU/6+.2
			var out := Vector3(cos(way),0,sin(way))
			var foot := out*wide*(.95 if i%2 else .82)
			var top := -out*wide*.10+Vector3(0,wide*(.62+.12*(i%3)),0)
			var mid := foot.lerp(top,.5)
			forge.stick(foot,mid,wide*.13,wide*.12,Color("6a4630"),6)
			forge.stick(mid,top,wide*.12,wide*.085,Color("241a16"),6)
		_stacks[wide] = forge.finish()
	return _stacks[wide]

func build() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([tongues,embers,smoke])
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var custom := PackedFloat32Array()
	var index := PackedInt32Array()
	var quad := func(at: Vector3,kind: int,wide: float,tall: float):
		var first := points.size()
		var seed_ := rng.randf()
		for corner in [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]:
			points.append(at)
			uvs.append(corner)
			custom.append_array([kind,seed_,wide,tall])
		index.append_array([first,first+1,first+2,first,first+2,first+3])
	# Back to front, so the smoke hangs behind and the glow lies over all.
	for i in smoke:
		quad.call(Vector3(0,bed*2.0 if tongues else 0.0,0),2 if tongues else 4,bed*1.7,bed*7.0)
	# One tall tongue in the middle, lower ones about it.
	for i in tongues:
		var way := i*TAU/maxf(tongues-1,1)+rng.randf()*.7
		var out := 0.0 if i==0 else bed*rng.randf_range(.26,.40)
		var tall := bed*(3.1 if i==0 else rng.randf_range(1.5,2.3))
		quad.call(Vector3(cos(way)*out,0,sin(way)*out),0,tall*(.62 if i==0 else .66),tall)
	for i in embers:
		quad.call(Vector3(0,bed*.6,0),1,bed*.075,bed*rng.randf_range(3.6,6.0))
	if tongues:
		quad.call(Vector3(0,bed*.9,0),3,bed*7.5,0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# The quads open in the shader, so the mesh must be told how far.
	out.custom_aabb = AABB(Vector3(-bed*5,-bed,-bed*5),Vector3(bed*10,bed*11,bed*10))
	return out
