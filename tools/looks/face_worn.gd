extends SceneTree
# Pictures of new faces as the game itself wears them (game/traveler.gd). Run by face_worn.sh.
# jobs {cols, cell, items:[{body, guise:[nine numbers], turn, pitch, wide, full, hood, headless, clip, at, style, tint}]}
# headless: the figure as face_cut.py leaves it, with no face on. wide: how many heads across. style and tint: one of game/hair.gd's, where that file is present.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const HAIR := "res://hair.gd"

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
	air.environment.background_color = Color("27363a")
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
	var sheet := Image.create_empty(cols*cell,ceili(d.items.size()/float(cols))*cell,false,Image.FORMAT_RGB8)
	var man = preload("res://player.gd").new()
	for k in d.items.size():
		var w: Dictionary = d.items[k]
		var body: String = w.body
		var s := Traveler.new()
		s.set_body(body)
		glass.add_child(s)
		s.dress("","","flax")
		s.arm("")
		s.set_guise(Array(w.get("guise",[0,0,0,0,0,0,0,0,0])).map(func(n): return int(n)))
		var bones: Skeleton3D = s.skeleton
		if w.get("headless",false):
			var outfit: MeshInstance3D = bones.get_node("Outfit")
			outfit.mesh = load("res://face.gd").headless(body,outfit.mesh)
		if w.has("style"):
			for own in bones.find_children("FaceHair","",true,false):
				own.visible = false
			bones.add_child(load(HAIR).piece(body,int(w.style),Color(w.get("tint","2a1d14"))))
		if w.get("hood",false):
			s.raise_hood(true)
		for i in 30:
			s.pose(Vector2.ZERO,1.0/60,man,false)
		if w.has("clip"):
			var clips: AnimationPlayer = s.find_children("*","AnimationPlayer",true,false)[0]
			clips.play(w.clip)
			clips.seek(w.get("at",.1),true)
			clips.pause()
		s.rotation.y = 0
		var tall: float = Painted.CAST[body].height
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = tall-chin.y
		var across: float = head*w.get("wide",1.35)
		var mid := Vector3(0,chin.y+head*w.get("up",.42),0)
		if w.get("full",false):
			across = tall*1.15
			mid = Vector3(0,tall*.5,0)
		var t := deg_to_rad(w.get("turn",0))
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
