extends SceneTree
# Run by shot.sh, which says what a job may hold.
# args: jobs.json out.png ; jobs {cols, cell, items:[{id, turn, pitch, full, picture, glb, guise}]}
const P = preload("res://painted.gd")
var G   # guise.gd, on a build that has it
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
		for c in rig.get_children():
			if c.name!="Outfit" and not String(c.name).begins_with("Fen_"): c.visible = false
		vp.add_child(f)
		if it.get("mesh",""):
			var gd := GLTFDocument.new(); var gs := GLTFState.new(); gd.append_from_file(it.mesh,gs); var src := gd.generate_scene(gs)
			var mi: MeshInstance3D = src.find_child("Outfit",true,false); var mat = rig.get_node("Outfit").get_surface_override_material(0)
			rig.get_node("Outfit").mesh = mi.mesh; rig.get_node("Outfit").set_surface_override_material(0,mat); src.free()
		if it.get("picture",""):
			var img := Image.load_from_file(it.picture); img.generate_mipmaps()
			rig.get_node("Outfit").get_surface_override_material(0).albedo_texture = ImageTexture.create_from_image(img)
		if it.get("relief",""):
			var img := Image.load_from_file(it.relief); img.generate_mipmaps()
			rig.get_node("Outfit").get_surface_override_material(0).normal_texture = ImageTexture.create_from_image(img)
		if it.get("glb",""):
			var g := GLTFDocument.new(); var st := GLTFState.new(); g.append_from_file(it.glb,st)
			var s := g.generate_scene(st); 
			vp.add_child(s); s.name = "extra"
			if it.get("only",false): f.visible = false
		var ap: AnimationPlayer = f.find_children("*","AnimationPlayer",true,false)[0]
		if it.has("guise"):
			if not G: G = load("res://guise.gd")
			G.wear(rig,it.id,it.guise)
		if it.get("full",false): ap.play("Idle"); ap.seek(.1,true); ap.pause()
		var head := rig.get_bone_global_rest(rig.find_bone("Head")).origin
		var top: float = P.CAST[it.id].height
		var mid := Vector3(head.x,(top+head.y)/2.0-.01,head.z); var tall := top-head.y+.13
		if it.get("full",false): mid = Vector3(0,top*.5,0); tall = 2.35
		var back := tall*.5/tan(deg_to_rad(12))
		var t := deg_to_rad(it.get("turn",0)); var p := deg_to_rad(it.get("pitch",0))
		cam.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*back*it.get("wide",1.0); cam.look_at(mid)
		await process_frame; await process_frame
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i((k%cols)*cell,(k/cols)*cell)); k += 1
		for c in vp.get_children():
			if c is Node3D and not c is Camera3D and not c is DirectionalLight3D: vp.remove_child(c); c.free()
	sheet.save_png(a[1]); quit()
