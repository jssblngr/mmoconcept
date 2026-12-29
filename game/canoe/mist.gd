extends MeshInstance3D

# Mist on Longreach, where the built land ends (glide.gd UNBUILT). It hides that nothing is
# behind, and the canoe comes round before anybody is in the thick of it. Belongs to the
# canoe (trip.gd): there only while somebody is near it on the water.
# Three level sheets, one over the other, and mist.gdshader says how thick each is where.

const Glide = preload("res://canoe/glide.gd")
const SEEN := 230.0          # metres from it, where it is made
const HEIGHTS := [.45,1.15,2.0]
const OVER := Rect2(4700,10060,2980,692)

static func wanted(p: Vector2) -> bool:
	return Glide.to_the_mist(p)<SEEN

func _init():
	name = "Mist"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in HEIGHTS.size():
		var y: float = HEIGHTS[k]
		var a := Vector3(OVER.position.x,y,-OVER.position.y)
		var b := Vector3(OVER.end.x,y,-OVER.position.y)
		var c := Vector3(OVER.end.x,y,-OVER.end.y)
		var d := Vector3(OVER.position.x,y,-OVER.end.y)
		for p: Vector3 in [a,b,c,a,c,d]:
			st.set_uv(Vector2(k,0))
			st.add_vertex(p)
	mesh = st.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look := ShaderMaterial.new()
	look.shader = load("res://canoe/mist.gdshader")
	look.render_priority = 20            # over the water and what is in it
	look.set_shader_parameter("grain",load("res://world/grain.tres"))
	var edges := PackedVector4Array()
	for r: Rect2 in Glide.UNBUILT:
		edges.append(Vector4(r.position.x,r.position.y,r.end.x,r.end.y))
	look.set_shader_parameter("unbuilt",edges)
	material_override = look

# It parts a little round whoever is on the water, so that nobody loses sight of themselves.
func about(p: Vector2,lit: bool):
	material_override.set_shader_parameter("boat",p)
	material_override.set_shader_parameter("lit",1.0 if lit else 0.0)
