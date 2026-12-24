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

# Indoors (0.58). A house that names its doors hides the street from whoever is
# inside, and every house to come should. It goes by where they stand and not by a
# clock: the dark closes in over a few metres round the doorway, holds still
# when they do, and opens again if they turn back. Around each door a few
# steps of the street stay in sight, so the way out and whoever is in it show.
#
# The roof is lifted for the eye only. It still keeps the sun and the moon out,
# except where the model has windows (lamps.gd knows them) and doors, so what
# light falls in moves with the hour and falls on people as on the floor.
const Lamps = preload("res://lamps.gd")
const NEAR_DOOR := [-1.5,2.4]     # metres in from the door: still outside, all inside
const VIEW := 40.0                # metres round the house that the eye can take in
const STREET := [1.3,3.2]         # metres of street round a door: clear, and gone
var doors := []                   # both ends of each doorway, in our own metres
# The rest is for a house to set before prepare(), in its own metres too.
var low := 3.0                    # awnings under this do not shade the doors
var lintel := 1.62                # how high a doorway is
var bar := .035                   # half the thickness of a glazing bar
var thick := Vector3(.22,.14,3.6) # from the model's walls out to the room's, up to a height
var unit := 1.0                   # and how many of the world's go to one of them
var amount := 0.0                 # how far the street is hidden, 0 to 1
var curtain: MeshInstance3D
var roofing: MeshInstance3D
var shafts: MeshInstance3D
var storey_lit := -99             # whose windows the light comes in at
var put_away := []                # what stood outside, and in the way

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
	room.name = "_Room"      # where no snow lies (skies.gd)
	room.visible = false
	add_child(room)
	if doors:
		enclose()
	set_process(true)
	_process(1.0)

func on_porch(_local: Vector3,_margin: float) -> bool:
	return false

# Whether someone is inside, and whether the building hides them from the
# viewer. A round one answers for itself (lighthouse.gd).
func within(local: Vector3,margin: float) -> bool:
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
	var p: Vector2 = stream.steps_in()
	var local := to_local(Vector3(p.x,global_position.y,-p.y))
	# Open on approach before the awning can cover the player. A
	# wider exit margin prevents flicker when steering near the threshold.
	var margin := .38 if opened else 0.0
	opened = within(local,margin) or on_porch(local,margin) or hides(local,margin)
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
	var to_house := Projection(global_transform.affine_inverse())
	roofing = MeshInstance3D.new()
	roofing.name = "_Roofing"
	roofing.mesh = shell.mesh
	roofing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	roofing.material_override = made("res://world/pieces/roofing.gdshader",{"doors":ends(),"low":low,"lintel":lintel,"bar":bar,"thick":thick,"inside":extent})
	shell.get_parent().add_child(roofing)
	roofing.global_transform = shell.global_transform
	roofing.visible = false
	shafts = MeshInstance3D.new()
	shafts.name = "_Shafts"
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
	light_from(0)

# Between which heights a floor's windows are.
func band(_storey: int) -> Vector2:
	return Vector2(-INF,INF)

# Only the windows and doors of the floor one is on let the light in.
func light_from(storey: int):
	if storey==storey_lit:
		return
	storey_lit = storey
	var bottom := band(storey).x
	var top := band(storey).y
	var windows := panes(bottom,top)
	var look: ShaderMaterial = roofing.material_override
	look.set_shader_parameter("window_at",windows[0])
	look.set_shader_parameter("window_size",windows[1])
	look.set_shader_parameter("windows",windows[0].size())
	look.set_shader_parameter("door_count",doors.size() if storey==0 else 0)
	# The beams fall to their own floor.
	shafts.position.y = bottom if is_finite(bottom) else 0.0
	curtain.material_override.set_shader_parameter("base",shafts.position.y)
	shafts.mesh = shaft_mesh(windows,shafts.position.y)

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
func panes(bottom:=-INF,top:=INF) -> Array:
	var at := PackedVector4Array()
	var size := PackedVector4Array()
	for pane in Lamps.KINDS.get(scene_file_path,{}).get("panes",[]):
		if pane[2]<bottom or pane[2]>=top:
			continue
		var shape: Array = Lamps.SHAPES[pane[4]]
		var depth: float = pane[3]*(-1.0 if pane[0][0]=="-" else 1.0)
		at.append(Vector4(depth,pane[2],pane[1],1) if pane[0].ends_with("x") else Vector4(pane[1],pane[2],depth,0))
		size.append(Vector4(shape[0],shape[1],shape[2],float(pane[4]=="round")))
	return [at,size]

# A ribbon of lit air for each window. shafts.gdshader lays them along the light.
static func shaft_mesh(windows: Array,ground:=0.0) -> ArrayMesh:
	if windows[0].is_empty():
		return null
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in windows[0].size():
		var at: Vector4 = windows[0][i]
		for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,0),Vector2(1,1),Vector2(-1,1)]:
			mesh.set_uv(corner)
			mesh.set_uv2(Vector2(windows[1][i].x,at.w))
			mesh.add_vertex(Vector3(at.x,at.y-ground,at.z))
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

# How far our feet are above our own ground floor, in the world's metres.
func climbed() -> float:
	return 0.0

# How much the street doors count: not from another floor.
func ajar() -> float:
	return 1.0-smoothstep(.4,1.5,absf(climbed()))

# Between two floors one room gives way to another at the middle of the stair.
# All but the traveller goes dark as they come to it and comes back after, so
# neither is seen to go. up is how far they are, 0 on one floor to 1 on the next.
static func dip(up: float) -> float:
	return smoothstep(.10,.48,up) if up<.5 else smoothstep(.90,.52,up)

func close_in(p: Vector2):
	var open := ajar()
	amount = reveal*maxf(smoothstep(NEAR_DOOR[0],NEAR_DOOR[1],way_in(p)),1.0-open)
	roofing.visible = reveal>0
	shafts.visible = amount>0
	curtain.visible = amount>0
	curtain.material_override.set_shader_parameter("amount",amount)
	curtain.material_override.set_shader_parameter("ajar",open)
	curtain.material_override.set_shader_parameter("feet",climbed()/unit)
	shafts.material_override.set_shader_parameter("amount",amount)
	shafts.material_override.set_shader_parameter("bolt",bolt())
	clear_view(amount>=1.0)
	if amount>0:
		stream.house = self
	elif is_same(stream.house,self):
		stream.house = null

# How much of a flash of lightning is at the windows (skies.gd).
func bolt() -> float:
	var coast = stream.get("coast") if stream else null
	var skies = coast.get("skies") if coast else null
	return skies.flash if skies else 0.0

# Once the dark is whole, whatever stands outside is taken away as well: a
# tree or a torch between the eye and the room would be a black shape on it.
func clear_view(clear: bool):
	if clear!=put_away.is_empty():
		return
	if not clear:
		for thing in put_away:
			if is_instance_valid(thing):
				thing.visible = true
		put_away.clear()
		return
	put_away = [self]        # so that it is only looked for once
	if not stream.get("shown") is Dictionary:
		return
	for tile in stream.shown.values():
		if tile.has_node("Props"):
			put_by(tile.get_node("Props"))

func put_by(group: Node):
	for thing in group.get_children():
		if not thing is Node3D or thing==self or not thing.visible:
			continue
		if not thing.scene_file_path:
			put_by(thing)
		elif thing.global_position.distance_to(global_position)<VIEW and not shows(Vector2(thing.global_position.x,-thing.global_position.z)):
			thing.visible = false
			put_away.append(thing)

# Whether this is within the walls.
func holds(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x)<extent.x+.2 and absf(p.z)<extent.y+.2

# Whether somebody standing at this place can be seen from inside.
func shows(at: Vector2) -> bool:
	var there := Vector3(at.x,global_position.y,-at.y)
	var p := to_local(there)
	return holds(there) or ajar()>.5 and to_door(Vector2(p.x,p.z))<STREET[1]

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
	clear_view(false)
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
