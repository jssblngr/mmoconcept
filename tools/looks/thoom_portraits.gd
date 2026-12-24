extends SceneTree
# The Thoom's likenesses in the barber's mirror. As face_portraits.gd, but a Thoom's eyes stand far apart and the man's
# head hangs far ahead of him, so the lens looks at the middle of the head and takes in both eyes.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/thoom_portraits.gd -- thoom_f thoom_m
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const ONE := 128
# The middle of the head on the figure, a little above the eyes, and how much of it is taken in.
const SEEN := {"thoom_f": [Vector3(0,1.405,-.05),.385],"thoom_m": [Vector3(-.005,1.28,-.17),.43]}

func _init():
	run()

func run():
	await process_frame
	for body in OS.get_cmdline_user_args():
		var glass := SubViewport.new()
		glass.size = Vector2i(ONE*3,ONE*3)
		glass.own_world_3d = true
		glass.msaa_3d = Viewport.MSAA_4X
		glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(glass)
		var air := WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color("2c453b")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color("f2ece0")
		air.environment.ambient_light_energy = .85
		glass.add_child(air)
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-30,-34,0)
		lamp.light_color = Color("fff3dc")
		lamp.light_energy = .95
		glass.add_child(lamp)
		var lens := Camera3D.new()
		lens.fov = 20
		glass.add_child(lens)
		var sitter := Traveler.new()
		sitter.set_body(body)
		glass.add_child(sitter)
		sitter.dress("","","flax")
		sitter.arm("")
		sitter.rotation.y = 2.80
		await process_frame
		var mid: Vector3 = sitter.skeleton.global_transform*SEEN[body][0]
		var across: float = SEEN[body][1]*sitter.skeleton.global_transform.basis.get_scale().x
		lens.position = mid+Vector3(0,0,across*.5/tan(deg_to_rad(10)))
		var offers := Guise.offers(body,Guise.FACE)
		var strip := Image.create_empty(ONE*offers.size(),ONE,false,Image.FORMAT_RGB8)
		for i in offers.size():
			var guise := Guise.PLAIN.duplicate()
			guise[Guise.FACE] = offers[i]
			sitter.set_guise(guise)
			for n in 4:
				await process_frame
			var shot := glass.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(ONE,ONE,Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(shot,Rect2i(0,0,ONE,ONE),Vector2i(ONE*i,0))
		strip.save_jpg(ProjectSettings.globalize_path(Guise.Face.FACES+body+"_portraits.jpg"),.92)
		print(body,": ",offers.size()," likenesses, seen from ",lens.position)
		glass.queue_free()
	quit()
