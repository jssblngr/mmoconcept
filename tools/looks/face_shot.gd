extends SceneTree
# Close pictures of new faces on the painted body. Run by face_shot.sh.
# jobs {cols, cell, items:[{id, face, hair, skin:[r,g,b], mask, turn, pitch, full, clip, at, up, tall, hood}]}
# face and hair name files (without .glb) in game/art/painted/faces or an absolute path. It shows how a swap works:
# the old head is dropped by cut(), the new piece is hung on the same skeleton by bone name.
const P = preload("res://painted.gd")
const FACES := "res://art/painted/faces/"
# The painted man's neck stands clear of his collar all round: skin ends 77 mm from the neck's axis and cloth begins
# at 82. Lower down in front the open collar is a little wider, and above the collar everything is head.
const AXIS := Vector2(.008,.018)
const NECK := .0795
const THROAT := .088
const COLLAR := 1.452
# Pieces of collar that reach in as far as the skin does, by their middles (found by their colour in his picture).
const CLOTH := [Vector3(-0.0006,1.4805,-0.0671),Vector3(0.0004,1.4885,-0.0603),Vector3(-0.0045,1.4879,-0.0589),Vector3(-0.0163,1.4843,-0.0630),Vector3(-0.0218,1.4852,-0.0640),Vector3(-0.0227,1.4908,-0.0605),Vector3(-0.0248,1.4965,-0.0600),Vector3(-0.0182,1.4888,-0.0571),Vector3(-0.0132,1.4849,-0.0604),Vector3(-0.0222,1.4938,-0.0562),Vector3(-0.0227,1.4904,-0.0548),Vector3(-0.0231,1.5037,-0.0533),Vector3(-0.0295,1.5028,-0.0501),Vector3(0.0015,1.4905,-0.0555)]

static func old_head(c: Vector3) -> bool:
	var out := (Vector2(c.x,c.z)-AXIS).length()
	if c.y>1.605 or c.y>1.562 and c.z<-.02:
		return out<.16
	if c.y<COLLAR or out>(THROAT if c.y<1.505 and c.z<-.02 else NECK):
		return false
	for k in CLOTH:
		if c.distance_squared_to(k)<4e-7:
			return false
	return true

static func cut(mesh: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0,ix.size(),3):
		var c := (v[ix[i]]+v[ix[i+1]]+v[ix[i+2]])/3.0
		if old_head(c):
			continue
		keep.append_array([ix[i],ix[i+1],ix[i+2]])
	a[Mesh.ARRAY_INDEX] = keep
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},mesh.surface_get_format(0)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS))
	return out

static func picture(path: String, flat := false) -> ImageTexture:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.generate_mipmaps(flat)
	return ImageTexture.create_from_image(img)

static func piece(path: String, rig: Skeleton3D) -> MeshInstance3D:
	var d := GLTFDocument.new(); var s := GLTFState.new()
	d.append_from_file(ProjectSettings.globalize_path(path+".glb"),s)
	var made := d.generate_scene(s)
	var from: MeshInstance3D = made.find_children("*","MeshInstance3D",true,false)[0]
	var m := MeshInstance3D.new(); m.mesh = from.mesh; m.name = "New"
	# Bound by bone name, as an imported scene is; loading from a file binds by number.
	var own: Skeleton3D = made.find_children("*","Skeleton3D",true,false)[0]
	m.skin = Skin.new()
	for i in from.skin.get_bind_count():
		var bone: String = from.skin.get_bind_name(i)
		m.skin.add_named_bind(bone if bone else own.get_bone_name(from.skin.get_bind_bone(i)),from.skin.get_bind_pose(i))
	var skin := StandardMaterial3D.new()
	var ends := ".png" if FileAccess.file_exists(ProjectSettings.globalize_path(path+"_color.png")) else ".jpg"
	skin.albedo_texture = picture(path+"_color"+ends)
	skin.normal_enabled = true; skin.normal_texture = picture(path+"_relief.jpg",true)
	skin.roughness = .85; skin.metallic_specular = .3; skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ends==".png":
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; skin.alpha_scissor_threshold = .45
		skin.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	rig.add_child(m); m.skeleton = NodePath(".."); m.set_surface_override_material(0,skin)
	made.free()
	return m

func _init(): go()
func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cell := int(d.cell); var cols := int(d.cols)
	var vp := SubViewport.new(); vp.size = Vector2i(cell,cell); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("27363a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("dfe6ee"); env.environment.ambient_light_energy = .75
	vp.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35,25,0); sun.light_energy = .9; vp.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 24; vp.add_child(cam); cam.current = true
	var n: int = d.items.size()
	var sheet := Image.create_empty(cols*cell,ceili(n/float(cols))*cell,false,Image.FORMAT_RGB8)
	var k := 0
	for it in d.items:
		var f: Node3D = P.figure(it.id)
		var rig: Skeleton3D = f.get_node("Traveler/Skeleton3D")
		var body: MeshInstance3D = rig.get_node("Outfit")
		for c in rig.get_children():
			if c.name!="Outfit" and not it.get("held",false): c.visible = false
		vp.add_child(f)
		if it.get("face",""):
			body.mesh = cut(body.mesh)
			for part in ["face","hair"]:
				if it.get(part,""):
					piece(it[part] if it[part].begins_with("/") else FACES+it[part],rig)
			if it.get("mask",""):
				var m := ShaderMaterial.new(); m.shader = P.DYED
				m.set_shader_parameter("picture",load(P.FOLDER+it.id+"_color.jpg")); m.set_shader_parameter("relief",load(P.FOLDER+it.id+"_relief.jpg"))
				m.set_shader_parameter("mask",picture(it.mask)); m.set_shader_parameter("painted",P.AS_PAINTED[it.id])
				m.set_shader_parameter("skin",Color(it.skin[0],it.skin[1],it.skin[2]))
				body.set_surface_override_material(0,m)
		if it.get("hood",false):
			P.hood(it.id,rig).piece.visible = true
		var ap: AnimationPlayer = f.find_children("*","AnimationPlayer",true,false)[0]
		if it.get("clip",""): ap.play(it.clip); ap.seek(it.get("at",.1),true); ap.pause()
		elif it.get("full",false): ap.play("Idle"); ap.seek(.1,true); ap.pause()
		var mid := Vector3(.008,it.get("up",1.676),.01); var tall: float = it.get("tall",.357)
		if it.get("full",false): mid = Vector3(0,.9,0); tall = 2.0
		var back := tall*.5/tan(deg_to_rad(12))
		var t := deg_to_rad(it.get("turn",0)); var p := deg_to_rad(it.get("pitch",0))
		cam.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*back; cam.look_at(mid)
		await process_frame; await process_frame
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i((k%cols)*cell,(k/cols)*cell)); k += 1
		vp.remove_child(f); f.free()
	sheet.save_png(a[1]); quit()
