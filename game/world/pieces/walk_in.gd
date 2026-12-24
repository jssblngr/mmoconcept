@tool
extends "res://world/prop.gd"

func row(out: Array,a: Vector2,b: Vector2,r:=.1):
	var steps := ceili(a.distance_to(b)/.34)
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		out.append(Vector3(p.x,p.y,r))

var stream: Node
var shell: MeshInstance3D
var room: MeshInstance3D
var reveal := 0.0
var opened := false

var extent: Vector2
var roof_height: float

func prepare(half: Vector2, height: float):
	extent = half
	roof_height = height
	super._ready()
	set_process(false)
	if Engine.is_editor_hint():
		return
	# Only streamed client tiles have a local viewer. The editor, server
	# and footprint bake never need the room mesh or a camera.
	stream = get_parent()
	while stream and not stream.has_method("focus"):
		stream = stream.get_parent()
	if not stream:
		return
	shell = $Model.find_children("*","MeshInstance3D",true,false)[0] if not $Model is MeshInstance3D else $Model
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://world/pieces/cutaway.gdshader")
	var material := shell.get_active_material(0) as StandardMaterial3D
	skin.set_shader_parameter("top",maxf(8.2,height))
	if material.albedo_texture:
		skin.set_shader_parameter("paint",material.albedo_texture)
	else:
		skin.set_shader_parameter("tinted",true)
	shell.material_override = skin
	room = MeshInstance3D.new()
	room.visible = false
	add_child(room)
	set_process(true)
	_process(1.0)

func on_porch(_local: Vector3,_margin: float) -> bool:
	return false

# Whether someone is inside, and whether the building hides them from the
# viewer. A round one answers for itself (lighthouse.gd).
func holds(local: Vector3,margin: float) -> bool:
	return absf(local.x)<extent.x+margin and absf(local.z)<extent.y+margin

func hides(local: Vector3,margin: float) -> bool:
	# Behind a building the roof can still hide someone walking
	# away. Test the local viewer's sight line as well.
	var camera := get_viewport().get_camera_3d()
	if not camera or absf(local.x)>=extent.x+2*roof_height or absf(local.z)>=extent.y+2*roof_height:
		return false
	var eye := global_basis.inverse()*camera.global_basis.z
	var roof := AABB(Vector3(-extent.x,0,-extent.y),Vector3(2*extent.x,roof_height,2*extent.y))
	return roof.grow(margin).intersects_ray(local+Vector3.UP*.45,eye)!=null

func _process(dt: float):
	if not stream:
		return
	var p: Vector2 = stream.focus()
	var local := to_local(Vector3(p.x,global_position.y,-p.y))
	# Open on approach before the awning can cover the player. A
	# wider exit margin prevents flicker when steering near the threshold.
	var margin := .38 if opened else 0.0
	opened = holds(local,margin) or on_porch(local,margin) or hides(local,margin)
	var next := move_toward(reveal,1.0 if opened else 0.0,dt*5.0)
	if next==reveal:
		return
	reveal = next
	if reveal>0 and not room.mesh:
		room.mesh = interior()
	room.visible = reveal>0
	shell.visible = reveal<1
	shell.material_override.set_shader_parameter("reveal",reveal)

# Build the room as a single coloured mesh the first time anyone enters.
var batch: SurfaceTool
var cube: Array

func start_mesh():
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	cube = BoxMesh.new().get_mesh_arrays()

func finish_mesh() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	batch.set_material(mat)
	var result := batch.commit()
	batch = null
	return result

func box(x: float,y: float,z: float,w: float,h: float,d: float,colour: String,rotation:=Basis.IDENTITY):
	var vertices: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = cube[Mesh.ARRAY_NORMAL]
	for i in cube[Mesh.ARRAY_INDEX]:
		batch.set_color(Color(colour))
		batch.set_normal(rotation*normals[i])
		batch.add_vertex(Vector3(x,y,z)+rotation*(vertices[i]*Vector3(w,h,d)))

func interior() -> ArrayMesh:
	return null
