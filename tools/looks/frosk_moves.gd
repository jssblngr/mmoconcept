extends SceneTree
# A run and a swing played frame by frame with the cloth moving, as in the game: a clip stopped by hand (face_worn.gd) leaves
# the cloth behind and shows skin through a collar that is closed in play. Six moments across, from the front and from the side.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/frosk_moves.gd -- <out.png> thoom_f 2,4 1.7 .12
# The faces, then how many heads across, and how high the middle is.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")

func _init():
	go()

func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var body: String = a[1]
	var cell := 480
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
	glass.add_child(lamp)
	var lens := Camera3D.new()
	lens.fov = 20
	glass.add_child(lens)
	var faces: Array = Array(a[2].split(",")).map(func(x): return int(x))
	var wide := float(a[3])
	var up := float(a[4])
	var sheet := Image.create_empty(6*cell,faces.size()*2*cell,false,Image.FORMAT_RGB8)
	var y := 0
	for f in faces:
		for turn in [180.,215.]:
			var s := Traveler.new()
			s.set_body(body)
			glass.add_child(s)
			s.dress("","","flax")
			s.arm("")
			s.set_guise([f,0,0,0,0,0,0,0,0])
			var man = preload("res://player.gd").new()
			man.facing = Vector2.ZERO
			var bones: Skeleton3D = s.skeleton
			var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
			var head: float = Painted.CAST[body].height-chin.y
			var mid := Vector3(0,chin.y+head*up,0)
			var t := deg_to_rad(turn)
			lens.position = mid+Vector3(sin(t),0,cos(t))*head*wide*.5/tan(deg_to_rad(10))
			lens.look_at(mid)
			var x := 0
			for i in 70:
				var step := Vector2(0,-.075) if i<40 else Vector2.ZERO
				if i>=45:
					man.cooldown = man.INTERVAL-(i-45)/60.
				s.pose(step,1./60,man,false)
				s.rotation.y = 0
				if i in [30,38,51,56,61,66]:
					await process_frame
					await process_frame
					var im := glass.get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i(x*cell,y*cell))
					x += 1
			y += 1
			glass.remove_child(s)
			s.free()
	sheet.save_png(a[0])
	quit()
