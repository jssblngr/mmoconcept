extends MultiMeshInstance3D

# Dust and spores in the air of the hive (0.49): one draw that goes along with
# the traveller (art/motes.gdshader). Client only and only for show.

const Tone = preload("res://tone.gd")

const COUNT := 260
# By deck (hollow.gd): what colour it takes from what glows there.
const LIGHTS := {"runs":"d8cc90","gardens":"70dccc","warrens":"ff6a44","brood":"ffb860","cut":"3c4048"}
var look := ShaderMaterial.new()
var tone := Color.BLACK

func _init():
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	look.shader = preload("res://art/motes.gdshader")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 49
	for i in COUNT:
		multimesh.set_instance_transform(i,Transform3D.IDENTITY)
		multimesh.set_instance_color(i,Color.WHITE)
		multimesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20,-2,-20),Vector3(40,8,40))

func advance(at: Vector3,deck: String,dt: float):
	position = at
	tone = tone.lerp(Color(LIGHTS[deck]),minf(1,dt*1.5))
	look.set_shader_parameter("middle",at)
	look.set_shader_parameter("light",Tone.ink(tone))
