extends SceneTree
# Run by hair_shot.sh. args: jobs.json out.png
# jobs {cols, cell, back, items: [{id, style, bald, tint, turn, pitch, wide, full, play, clip, at, hood, label}]}
const P = preload("res://painted.gd")
const H = preload("res://hair.gd")
func _init(): go()
func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cell := int(d.cell); var cols := int(d.cols)
	var vp := SubViewport.new(); vp.size = Vector2i(cell,cell); vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X if d.get("fine",true) else Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(d.get("back","27363a"))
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
			if c.name!="Outfit": c.visible = false
		vp.add_child(f)
		if it.get("bald",false) or int(it.get("style",0))>0:
			dress(rig,it)
		var cloths := []
		if it.get("cloth",it.has("clip") or it.get("hood",false)):
			if P.has_cape(it.id): cloths.append(P.cape(it.id,rig))
			if P.has_mantle(it.id): cloths.append(P.mantle(it.id,rig))
			if it.get("hood",false):
				cloths.append(P.hood(it.id,rig))
				for m in rig.find_children("*","MeshInstance3D",true,false):
					var tuck: int = m.find_blend_shape_by_name("HoodTuck")
					if tuck>=0: m.set_blend_shape_value(tuck,1.0)
		var ap: AnimationPlayer = f.find_children("*","AnimationPlayer",true,false)[0]
		if it.get("clip","") and not cloths.is_empty():
			# Run the clip up to the moment asked for, so capes and hair hang as they would then.
			ap.play(it.clip); var speed: float = it.get("speed",0.0); var t0 := 0.0; var want: float = it.get("at",.1)
			ap.seek(0,true)
			while t0<want:
				t0 += 1.0/60; ap.seek(fmod(t0,ap.current_animation_length),true)
				for c in cloths: c.advance(Vector2(0,speed/60),0,1.0/60)
				H.move(rig,Vector2(0,speed/60),0,1.0/60)
			ap.pause()
		elif it.get("clip",""): ap.play(it.clip); ap.seek(it.get("at",.1),true); ap.pause()
		elif it.get("full",false): ap.play("Idle"); ap.seek(.1,true); ap.pause()
		if not it.has("clip"):
			for c in cloths: c.advance(Vector2.ZERO,0,0)
		var head := rig.get_bone_global_rest(rig.find_bone("Head")).origin
		var top: float = P.CAST[it.id].height
		var mid := Vector3(head.x,(top+head.y)/2.0-.01,head.z); var tall := top-head.y+.13
		if it.get("full",false): mid = Vector3(0,top*.5,0); tall = 2.35
		mid += Vector3(0,it.get("up",0.0),0)
		var back: float = tall*.5/tan(deg_to_rad(12))
		var t := deg_to_rad(it.get("turn",0)); var p := deg_to_rad(it.get("pitch",0))
		cam.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*back*it.get("wide",1.0); cam.look_at(mid)
		await process_frame; await process_frame
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i((k%cols)*cell,(k/cols)*cell)); k += 1
		vp.remove_child(f); f.free()
	sheet.save_png(a[1]); quit()

func dress(rig: Skeleton3D, it: Dictionary):
	var outfit: MeshInstance3D = rig.get_node("Outfit")
	var made: Dictionary = H.bald(it.id)
	var first: StandardMaterial3D = outfit.get_surface_override_material(0)
	outfit.mesh = made.mesh; outfit.skin = made.skin
	outfit.set_surface_override_material(0,first)
	var scalp: StandardMaterial3D = first.duplicate()
	scalp.albedo_texture = load(made.scalp); scalp.normal_enabled = false
	outfit.set_surface_override_material(1,scalp)
	if int(it.get("style",0))>0:
		rig.add_child(H.piece(it.id,int(it.style),Color(it.get("tint","4a3020"))))
