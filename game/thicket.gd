@tool
# Cutout sprays lean toward our fixed camera. Woody limbs are solid tapered meshes.
extends RefCounted

var rng := RandomNumberGenerator.new()
var under := []
var crown := []
var limbs := []
var trunks: Array[Vector3] = []

func draw(parent):
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://art/sprays.gdshader")
	leaves.set_shader_parameter("atlas",preload("res://art/sprays.png"))
	batch(parent,under,QuadMesh.new(),leaves,false)
	batch(parent,crown,QuadMesh.new(),leaves,true)
	var wood := CylinderMesh.new()
	wood.radial_segments = 7
	wood.rings = 0
	wood.top_radius = .52
	wood.height = 1
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://art/bark.gdshader")
	bark.set_shader_parameter("grain",parent.stone_material.get_shader_parameter("grain"))
	batch(parent,limbs,wood,bark,true)

func batch(parent,items,mesh,mat,shadows):
	var cells := {}
	for item in items:
		var pos: Vector3 = item[0].origin
		var cell := Vector2i(floori(pos.x/18),floori(pos.z/18))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(item)
	for group in cells.values():
		draw_cell(parent,group,mesh,mat,shadows)

func draw_cell(parent,items,mesh,mat,shadows):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i,items[i][0])
		mm.set_instance_color(i,items[i][1])
		mm.set_instance_custom_data(i,items[i][2])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func spray(p:Vector3, w:float, h:float, tile:int, light:float, tree:=false):
	var b := Basis(Vector3.RIGHT,rng.randf_range(-.62,-.24) if tile>=4 else -.18)
	b *= Basis(Vector3.BACK,rng.randf_range(-.45,.45) if tile>=4 else rng.randf_range(-.36,.36))
	b = b.scaled_local(Vector3(w,h,1))
	var items := crown if tree else under
	items.append([Transform3D(b,p),Color(light,light,light,1),Color(tile%4,tile/4,0)])

func limb(a:Vector3,b:Vector3,r:float):
	var axis := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	limbs.append([Transform3D(axis.scaled_local(Vector3(r,a.distance_to(b)*1.12,r)),a.lerp(b,.5)),Color.WHITE,Color.WHITE])

func tree(base:Vector3,h:float):
	trunks.append(base)
	var lean := Vector3.RIGHT.rotated(Vector3.UP,base.x*1.29+base.z)
	var foot := base+Vector3.UP*h*.27+lean*.23
	var fork := foot+Vector3(.32,h*.27,-.17)
	var heel := base+Vector3.UP*.66-lean*.08
	limb(base-Vector3.UP*.22,heel,.53)
	limb(heel,foot,.36)
	limb(foot,fork,.28)
	limb(fork,base+Vector3.UP*h*.92,.19)
	for j in 12:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		if j<7:
			var knee := base+dir*(.27+.10*sin(j*3.7))+Vector3.UP*.16
			var end := base+dir.rotated(Vector3.UP,.21*sin(j))*(.68+.27*cos(j*1.2))-Vector3.UP*.13
			limb(heel-dir*.08,knee,.20+.055*cos(j))
			limb(knee,end,.15)
		var start := foot.lerp(fork,minf(1,j*.13))
		var reach := h*rng.randf_range(.22,.37)*(1-.038*j)
		var bend := start+dir*reach*.55+Vector3.UP*h*.13
		var elbow := start.lerp(bend,.5)+Vector3.UP*.14+lean*.11
		limb(start,elbow,.17)
		limb(elbow,bend,.115)
		for side in [-1,1]:
			var tip: Vector3 = bend+dir.rotated(Vector3.UP,side*.66)*reach*.68+Vector3.UP*h*rng.randf_range(.08,.29)
			limb(bend,tip,.085)
			for k in 4:
				var pos: Vector3 = tip+Vector3(rng.randfn(0,.41),rng.randfn(0,.38),rng.randfn(0,.54))
				var span := rng.randf_range(.77,1.67)*h/7
				var light := clampf(.43+.66*(pos.y-base.y)/h-.07*(pos.x-base.x),.54,1.3)
				spray(pos,span,span*.91,4+(j%2)*2+int(k==0 or j<3),light,true)
