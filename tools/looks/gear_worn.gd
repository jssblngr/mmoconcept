extends SceneTree
# Pictures of travellers in the clothes they wear, as the game wears them (game/traveler.gd). Run by gear_worn.sh.
# jobs {cols, cell, items:[{body, worn:[mantle,head,shirt,trousers,boots], guise:[ten numbers], turn, pitch, wide, up, full,
#   head, walk, clip, at, painted, hold, headless}]}
# full: the whole figure, else the head and shoulders, wide heads across. walk: metres a second for a second before the picture,
# so that cloth trails. clip, at: a pose of one clip. painted: in their people's own outfit. hold: Sword, Torch or Bow.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")

func _init():
	go()

func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cell := int(d.cell)
	var cols := int(d.cols)
	var tall_cell := int(d.get("tall",cell))
	var glass := SubViewport.new()
	glass.size = Vector2i(cell,tall_cell)
	glass.own_world_3d = true
	glass.msaa_3d = Viewport.MSAA_4X
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(glass)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(d.get("back","66737a"))
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe6ee")
	air.environment.ambient_light_energy = .75
	glass.add_child(air)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35,25,0)
	lamp.light_energy = .9
	glass.add_child(lamp)
	var lens := Camera3D.new()
	lens.fov = 20
	glass.add_child(lens)
	var sheet := Image.create_empty(cols*cell,ceili(d.items.size()/float(cols))*tall_cell,false,Image.FORMAT_RGB8)
	for k in d.items.size():
		var w: Dictionary = d.items[k]
		var body: String = w.body
		var man = preload("res://player.gd").new()
		var s := Traveler.new()
		s.set_body(body)
		s.geared = not w.get("painted",false)
		glass.add_child(s)
		var worn: Array = w.get("worn",["","","flax","slate","hide"])
		s.dress(worn[0],worn[1],worn[2],worn[3],worn[4])
		s.arm("Sword" if w.get("hold","")=="Sword" else "")
		s.set_guise(Array(w.get("guise",Guise.plain(body))).map(func(n): return int(n)))
		if w.get("hold","")=="Torch":
			s.show_torch("Left")
		if w.get("hold","")=="Bow":
			s.show_bow(true)
		var bones: Skeleton3D = s.skeleton
		if w.get("headless",false):
			for piece in ["Face","Hair","FaceHair","Beard"]:
				if bones.has_node(piece):
					bones.get_node(piece).visible = false
		var pace: float = w.get("walk",0.0)
		for i in 75 if pace else 30:
			if w.get("clip","")=="Swing":
				man.cooldown = man.INTERVAL-maxf(0.0,float(w.at)-(29-i)/60.0)
			s.pose(Vector2(0,pace/60),1.0/60,man,false)
			if i%8==0:
				await process_frame
		if w.has("clip") and w.clip!="Swing":
			var clips: AnimationPlayer = s.player
			clips.play(w.clip)
			clips.seek(w.get("at",.1),true)
			clips.pause()
		s.rotation.y = 0
		var tall: float = Painted.CAST[body].height
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = tall-chin.y
		var across: float = head*w.get("wide",1.6)
		var mid := Vector3(0,chin.y+head*w.get("up",.25),0)
		if w.get("full",false):
			across = (tall if not d.get("scale",0.0) else float(d.scale))*1.14
			mid = Vector3(0,across/1.14*.5,0)
		var t := deg_to_rad(w.get("turn",0))
		var p := deg_to_rad(w.get("pitch",0))
		lens.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*across*.5/tan(deg_to_rad(10))
		lens.look_at(mid)
		await process_frame
		await process_frame
		var im := glass.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,tall_cell),Vector2i((k%cols)*cell,(k/cols)*tall_cell))
		glass.remove_child(s)
		s.free()
	sheet.save_png(a[1])
	quit()
