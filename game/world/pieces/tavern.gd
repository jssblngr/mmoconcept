@tool
extends "res://world/prop.gd"

# A raised floor in the same coordinate system as the porch. Use the
# workshop's level platform and wall shapes for solo, prediction and host.
const HALF := Vector2(3.05,2.76)
const DOOR := .86
const TABLES := [Vector2(-1.83,1.1),Vector2(1.78,.85)]
const BAR := Vector2(-1.75,-1.45)

func ramp() -> Vector3:
	return Vector3(HALF.x,HALF.y,0)

func automatic() -> Array:
	var out := []
	for side in [-1,1]:
		var x: float = HALF.x*side
		# A continuous U around each half, leaving two open doorways.
		row(out,Vector2(side*DOOR,HALF.y),Vector2(x,HALF.y))
		row(out,Vector2(x,HALF.y),Vector2(x,-HALF.y))
		row(out,Vector2(x,-HALF.y),Vector2(side*DOOR,-HALF.y))
		for post in [-2.88,-1.24,1.24,2.88]:
			out.append(Vector3(post,4.2*side,.08))
	for pos in TABLES:
		row(out,pos-Vector2(0,.54),pos+Vector2(0,.54),.38)
	row(out,BAR-Vector2(.85,0),BAR+Vector2(.85,0),.32)
	row(out,Vector2(2.61,-1.9),Vector2(2.61,-1.0),.29)
	return out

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

func _ready():
	super()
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
	skin.set_shader_parameter("paint",shell.get_active_material(0).albedo_texture)
	shell.material_override = skin
	room = MeshInstance3D.new()
	room.visible = false
	add_child(room)
	set_process(true)
	_process(1.0)

func _process(dt: float):
	if not stream:
		return
	var p: Vector2 = stream.focus()
	var local := to_local(Vector3(p.x,global_position.y,-p.y))
	var x := absf(local.x)
	var z := absf(local.z)
	# Open on either porch before the awning can cover the player. A
	# wider exit margin prevents flicker when steering near the threshold.
	var margin := .38 if opened else 0.0
	opened = (x<HALF.x+margin and z<HALF.y+margin) or (x<1.45+margin and z<4.85+margin)
	# Beyond the rear porch the roof can still hide someone walking
	# away. Test the local viewer's orthographic sight line as well.
	var camera := get_viewport().get_camera_3d()
	if not opened and camera and x<15 and z<15:
		var eye := global_basis.inverse()*camera.global_basis.z
		var roof := AABB(Vector3(-HALF.x,0,-HALF.y),Vector3(2*HALF.x,5.4,2*HALF.y))
		opened = roof.grow(margin).intersects_ray(local+Vector3.UP*.45,eye)!=null
	var next := move_toward(reveal,1.0 if opened else 0.0,dt*5.0)
	if next==reveal:
		return
	reveal = next
	if reveal>0 and not room.mesh:
		room.mesh = interior()
		var fire := preload("res://world/pieces/flame.gd").new()
		fire.name = "_Flame"
		fire.position = Vector3(2.52,.29,-1.45)
		fire.bed = .17
		fire.smoke = 0
		fire.embers = 5
		room.add_child(fire)
	room.visible = reveal>0
	shell.visible = reveal<1
	shell.material_override.set_shader_parameter("reveal",reveal)

# Build the room as a single coloured mesh the first time anyone enters.
var batch: SurfaceTool
func box(x: float,y: float,z: float,w: float,h: float,d: float,colour: String):
	var arrays := BoxMesh.new().get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in arrays[Mesh.ARRAY_INDEX]:
		batch.set_color(Color(colour))
		batch.set_normal(normals[i])
		batch.add_vertex(Vector3(x,y,z)+vertices[i]*Vector3(w,h,d))

func interior() -> ArrayMesh:
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var oak := "603927"
	var trim := "402a22"
	var brass := "dda44c"
	box(0,-.24,0,6.28,.43,5.66,trim)
	for i in 22:
		box(0,-.026,(i-10.5)*.25,6.12,.05,.242,["a56f46","a97850","935e3a"][i%3])
	# Runner, woven border and diamonds.
	box(0,.006,0,1.36,.012,5.48,"833638")
	for s in [-1,1]:
		box(s*.58,.015,0,.045,.008,5.42,brass)
		for j in 2:
			box(0,-.066-j*.145,s*(2.94+j*.34),1.62,.13,.34,"867260")
		for end in [-1,1]:
			var h := 1.4 if end<0 else .27
			box(s*1.96,h*.5,end*2.76,2.23,h,.17,"e0bc88")
			box(s*1.96,h,end*2.76,2.28,.1,.23,oak)
			for x in [.86,2.0,3.04]:
				box(s*x,h*.5,end*2.76,.15,h+.17,.22,trim)
		var side_h := 1.4 if s<0 else .27
		box(s*3.05,side_h*.5,0,.18,side_h,5.5,"d8ae7d")
		box(s*3.05,side_h,0,.23,.10,5.56,oak)
		for z in [-1.4,0,1.4]:
			box(s*3.05,side_h*.5,z,.21,side_h+.13,.14,trim)
	for i in range(-3,4):
		for j in range(-3,4):
			box(0,.019,i*.72+j*.065,(4-absi(j))*.13,.008,.065,"d79751")
	# Long counter, ale shelves, brass tankards and trestle tables.
	box(BAR.x,.28,BAR.y,2.2,.55,.54,trim)
	box(BAR.x,.59,BAR.y,2.3,.09,.7,"b57441")
	for h in [.4,.88]:
		box(-1.94,h,-2.57,1.92,.07,.28,oak)
		for j in 8:
			var x := -2.74+j*.22
			var glass: String = ["38574a","8f482e","3b626a"][j%3]
			box(x,h+.14,-2.54,.11,.19,.11,glass)
			box(x,h+.28,-2.54,.05,.1,.05,glass)
	for p in TABLES:
		for side in [-1,1]:
			box(p.x,.20,p.y+side*.44,.53,.4,.10,trim)
			box(p.x+side*.52,.14,p.y,.17,.28,1.06,oak)
		box(p.x,.44,p.y,.77,.09,1.33,"c7854a")
		for side in [-1,1]:
			box(p.x+side*.14,.56,p.y+side*.38,.11,.15,.11,brass)
		box(p.x,.60,p.y,.075,.25,.075,"fff1bb")
	# Stone hearth on the east side.
	box(2.69,.12,-1.45,.66,.24,1.4,"635751")
	box(2.9,.52,-1.45,.2,.88,1.26,"3b3330")
	for z in [-2.02,-.88]:
		box(2.67,.52,z,.55,.78,.17,"89766b")
	# Coals. The flames over them move, so they are a piece of their own.
	for j in 5:
		box(2.49,.255,-1.83+j*.19,.17,.05+.03*(j%2),.16,"8a2f16" if j%2 else "b8501c")
	box(2.67,.97,-1.45,.72,.14,1.42,oak)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	batch.set_material(mat)
	var result := batch.commit()
	batch = null
	return result
