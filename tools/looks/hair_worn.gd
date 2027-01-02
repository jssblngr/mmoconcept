extends SceneTree
# Pictures of whole looks as the game wears them, standing, running or swinging, with the hair
# and what is worn in it moving. Run by hair_women.py.
# jobs {cols, cell, items: [{body, guise: [ten numbers], turn, pitch, wide, up, full, hood, hat: name, wear: [cut, shirt, legs, boots], run: seconds, swing: seconds}]}
# wear: what traveler.gd's dress takes, to see hair lie on it. Without it they wear what their guise says.
# hat: one of headgear.gd's put on there, to see what it would have to clear.
# wide: how many heads across. up: how far up the head to look, in heads. full: the whole of them, from the game's own height.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const DT := 1.0/60.0

func _init():
	go()

func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cell := int(d.cell)
	var cols := int(d.cols)
	var glass := SubViewport.new()
	glass.size = Vector2i(cell,cell)
	glass.own_world_3d = true
	glass.msaa_3d = Viewport.MSAA_4X
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(glass)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(d.get("back","27363a"))
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe6ee")
	air.environment.ambient_light_energy = .75
	glass.add_child(air)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35,205,0)
	lamp.light_energy = .9
	glass.add_child(lamp)
	var lens := Camera3D.new()
	lens.fov = 20
	glass.add_child(lens)
	var sheet := Image.create_empty(cols*cell,ceili(d.items.size()/float(cols))*cell,false,Image.FORMAT_RGB8)
	for k in d.items.size():
		var w: Dictionary = d.items[k]
		var body: String = w.body
		var man = preload("res://player.gd").new()
		var s := Traveler.new()
		s.set_body(body)
		s.geared = w.has("wear")          # before it is in the scene: after, clothes hang on the painted figure, whose head is elsewhere
		glass.add_child(s)
		if s.geared:
			# Clothes first, as in the game: a face put on before them brings the cloth of its painted cloak along.
			s.dress(w.wear[0],"",w.wear[1],w.wear[2],w.wear[3] if w.wear.size()>3 else "")
			s.arm("")
			s.set_guise(Array(w.guise).map(func(n): return int(n)))
		else:
			s.dress("","","flax")
			s.arm("")
			s.set_guise(Array(w.guise).map(func(n): return int(n)))
		var bones: Skeleton3D = s.skeleton
		if w.get("hood",false):
			s.raise_hood(true)
		if w.has("hat"):
			preload("res://headgear.gd").wear(bones,body,w.hat)
			preload("res://face.gd").tuck(bones,true)
		for i in 20:
			s.pose(Vector2.ZERO,DT,man,false)
		for i in roundi(w.get("run",0.0)/DT):
			s.pose(Vector2(0,4.6*DT),DT,man,false)
		if w.has("swing"):
			for i in roundi(w.swing/DT)+1:
				man.cooldown = man.INTERVAL-i*DT
				s.pose(Vector2.ZERO,DT,man,false)
		s.rotation.y = 0
		var tall: float = Painted.CAST[body].height
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = tall-chin.y
		var across: float = head*w.get("wide",1.75)
		var skull: Array = w.get("skull",[0,0,chin.z])
		var mid := Vector3(skull[0],chin.y+head*w.get("up",.36),skull[2])
		if w.has("run") or w.has("swing"):
			var now: Vector3 = bones.get_bone_global_pose(bones.find_bone("Head")).origin
			mid += Vector3(now.x,now.y-chin.y,now.z-chin.z)
		if w.get("full",false):
			across = tall*1.15
			mid = Vector3(0,tall*.5,0)
		# Seen as the game sees it: so many metres from the top of the window to the bottom.
		if w.has("zoom"):
			across = float(w.zoom)*cell/1080.0
			mid = Vector3(0,tall*.55,0)
		var t := deg_to_rad(w.get("turn",0)+180)
		var p := deg_to_rad(w.get("pitch",0))
		lens.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*across*.5/tan(deg_to_rad(10))
		lens.look_at(mid)
		await process_frame
		await process_frame
		var im := glass.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i((k%cols)*cell,(k/cols)*cell))
		glass.remove_child(s)
		s.free()
	sheet.save_png(a[1])
	quit()
