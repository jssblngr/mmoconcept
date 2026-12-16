extends RefCounted
# Late-afternoon light for the whole world: one warm sun and a cooler sky fill.
# A stronger sun against a weaker, bluer fill gives shade real depth, so
# sunlit routes and sheltered edges read as different places. The tonemap stays
# linear so lamps, windows and the approved healing glow keep their exact
# brightness. Values are prototype tuning; compare with tests/light_views.gd.

const SUN_COLOR := Color("ffdcae")
const SUN_ENERGY := 1.06
const FILL_COLOR := Color("8fa9d4")
const FILL_ENERGY := .5
const SATURATION := .86
const CONTRAST := 1.08

static func build(parent: Node, camera: Camera3D) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	parent.add_child(sun)
	sun.rotation_degrees = Vector3(-41,-67,0)
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 65
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = FILL_COLOR
	env.ambient_light_energy = FILL_ENERGY
	env.adjustment_enabled = true
	env.adjustment_saturation = SATURATION
	env.adjustment_contrast = CONTRAST
	camera.environment = env
	return sun

# Contact shade: the sun's shadow falls to one side, so without this a figure
# standing in shade or under the sun's own shadow seems to hover.
static var footing_material: ShaderMaterial

static func footing(parent: Node3D, width: float, depth := .5) -> MeshInstance3D:
	if not footing_material:
		footing_material = ShaderMaterial.new()
		footing_material.shader = preload("res://art/footing.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(width,width)
	var shade := MeshInstance3D.new()
	shade.mesh = plane
	shade.position.y = .025
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.material_override = footing_material
	if depth != .5:
		shade.set_instance_shader_parameter("depth",depth)
	parent.add_child(shade)
	return shade
