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

# Indoors (0.58, tried on the tavern first). A house that names its doors hides
# the street from whoever is inside. It goes by where they stand and not by a
# clock: the dark closes in over a few metres round the doorway, holds still
# when they do, and opens again if they turn back. Around each door a few
# steps of the street stay in sight, so the way out and whoever is in it show.
#
# The roof is lifted for the eye only. It still keeps the sun and the moon out,
# except where the model has windows (lamps.gd knows them) and doors, so what
# light falls in moves with the hour and falls on people as on the floor.
const Lamps = preload("res://lamps.gd")
const NEAR_DOOR := [-1.5,2.4]     # metres in from the door: still outside, all inside
const STREET := [1.3,3.2]         # metres of street round a door: clear, and gone
const LOW := 3.0                  # awnings under this do not shade the doors
var doors := []                   # both ends of each doorway, in our own metres
var unit := 1.0                   # and how many of the world's go to one of them
var amount := 0.0                 # how far the street is hidden, 0 to 1
var curtain: MeshInstance3D
var roofing: MeshInstance3D
var shafts: MeshInstance3D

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
	if doors:
		enclose()
	set_process(true)
	_process(1.0)

func on_porch(_local: Vector3,_margin: float) -> bool:
	return false

func _process(dt: float):
	if not stream:
		return
	var p: Vector2 = stream.focus()
	var local := to_local(Vector3(p.x,global_position.y,-p.y))
	var x := absf(local.x)
	var z := absf(local.z)
	# Open on approach before the awning can cover the player. A
	# wider exit margin prevents flicker when steering near the threshold.
	var margin := .38 if opened else 0.0
	opened = (x<extent.x+margin and z<extent.y+margin) or on_porch(local,margin)
	# Behind a building the roof can still hide someone walking
	# away. Test the local viewer's sight line as well.
	var camera := get_viewport().get_camera_3d()
	if not opened and camera and x<extent.x+2*roof_height and z<extent.y+2*roof_height:
		var eye := global_basis.inverse()*camera.global_basis.z
		var roof := AABB(Vector3(-extent.x,0,-extent.y),Vector3(2*extent.x,roof_height,2*extent.y))
		opened = roof.grow(margin).intersects_ray(local+Vector3.UP*.45,eye)!=null
	var next := move_toward(reveal,1.0 if opened else 0.0,dt*5.0)
	if next!=reveal:
		reveal = next
		if reveal>0 and not room.mesh:
			room.mesh = interior()
		room.visible = reveal>0
		shell.visible = reveal<1
		shell.material_override.set_shader_parameter("reveal",reveal)
	if doors:
		close_in(Vector2(local.x,local.z))

func enclose():
	unit = global_basis.x.length()
	var windows := panes()
	var to_house := Projection(global_transform.affine_inverse())
	roofing = MeshInstance3D.new()
	roofing.name = "_Roofing"
	roofing.mesh = shell.mesh
	roofing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	roofing.material_override = made("res://world/pieces/roofing.gdshader",{"window_at":windows[0],"window_size":windows[1],"windows":windows[0].size(),"doors":ends(),"door_count":doors.size(),"low":LOW,"inside":extent})
	shell.get_parent().add_child(roofing)
	roofing.global_transform = shell.global_transform
	roofing.visible = false
	shafts = MeshInstance3D.new()
	shafts.name = "_Shafts"
	shafts.mesh = shaft_mesh(windows)
	shafts.material_override = made("res://world/pieces/shafts.gdshader",{"inside":extent})
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shafts.custom_aabb = AABB(Vector3(-extent.x-1,0,-extent.y-1),Vector3(extent.x*2+2,roof_height+3,extent.y*2+2))
	shafts.visible = false
	add_child(shafts)
	# Drawn last, over the whole view (as a cave's is).
	curtain = MeshInstance3D.new()
	curtain.name = "_Curtain"
	curtain.mesh = QuadMesh.new()
	curtain.mesh.size = Vector2(2,2)
	curtain.custom_aabb = AABB(Vector3.ONE*-200,Vector3.ONE*400)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curtain.material_override = made("res://world/pieces/house_curtain.gdshader",{"to_house":to_house,"inside":extent,"unit":unit,"doors":ends(),"door_count":doors.size(),"street":Vector2(STREET[0],STREET[1]),"level":outside()})
	curtain.material_override.render_priority = 127
	curtain.visible = false
	add_child(curtain)

static func made(path: String,values: Dictionary) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load(path)
	for key in values:
		look.set_shader_parameter(key,values[key])
	return look

func ends() -> PackedVector4Array:
	var out := PackedVector4Array()
	for d in doors:
		out.append(Vector4(d[0].x,d[0].y,d[1].x,d[1].y))
	return out

# The glass of the model's own windows, as lamps.gd lights it from outside:
# the middle of each, with 1 for one that faces east or west; then half its
# width, how far it goes down and up, and whether it is round.
func panes() -> Array:
	var at := PackedVector4Array()
	var size := PackedVector4Array()
	for pane in Lamps.KINDS.get(scene_file_path,{}).get("panes",[]):
		var shape: Array = Lamps.SHAPES[pane[4]]
		var depth: float = pane[3]*(-1.0 if pane[0][0]=="-" else 1.0)
		at.append(Vector4(depth,pane[2],pane[1],1) if pane[0].ends_with("x") else Vector4(pane[1],pane[2],depth,0))
		size.append(Vector4(shape[0],shape[1],shape[2],float(pane[4]=="round")))
	return [at,size]

# A ribbon of lit air for each window. shafts.gdshader lays them along the light.
static func shaft_mesh(windows: Array) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in windows[0].size():
		var at: Vector4 = windows[0][i]
		for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,0),Vector2(1,1),Vector2(-1,1)]:
			mesh.set_uv(corner)
			mesh.set_uv2(Vector2(windows[1][i].x,at.w))
			mesh.add_vertex(Vector3(at.x,at.y,at.z))
	return mesh.commit()

# Metres in from the nearest doorway, less than nothing outside.
func way_in(p: Vector2) -> float:
	var near := to_door(p)
	return near if absf(p.x)<extent.x and absf(p.y)<extent.y else -near

func to_door(p: Vector2) -> float:
	var near := INF
	for d in doors:
		near = minf(near,Geometry2D.get_closest_point_to_segment(p,d[0],d[1]).distance_to(p))
	return near*unit

func close_in(p: Vector2):
	amount = reveal*smoothstep(NEAR_DOOR[0],NEAR_DOOR[1],way_in(p))
	roofing.visible = reveal>0
	shafts.visible = amount>0
	curtain.visible = amount>0
	curtain.material_override.set_shader_parameter("amount",amount)
	shafts.material_override.set_shader_parameter("amount",amount)
	if amount>0:
		stream.house = self
	elif is_same(stream.house,self):
		stream.house = null

# Whether this is within the walls.
func holds(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x)<extent.x+.2 and absf(p.z)<extent.y+.2

# Whether somebody standing at this place can be seen from inside.
func shows(at: Vector2) -> bool:
	var there := Vector3(at.x,global_position.y,-at.y)
	var p := to_local(there)
	return holds(there) or to_door(Vector2(p.x,p.z))<STREET[1]

# How the ground outside the doors lies to our floor: the lowest of them.
func outside() -> float:
	var low := 0.0
	for d in doors:
		var step: Vector2 = (d[0]+d[1])*.5
		step += step.normalized()*2.0/unit
		var there := to_global(Vector3(step.x,0,step.y))
		low = minf(low,(stream.map.height(Vector2(there.x,-there.z))-global_position.y)/unit)
	return low

func _exit_tree():
	if stream and is_instance_valid(stream) and doors and is_same(stream.house,self):
		stream.house = null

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
