extends SceneTree
# The small likenesses in the barber's mirror (game/voyage/mirror.gd): one strip a body, the painted face first.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/face_portraits.gd -- human_m ...
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Painted = preload("res://painted.gd")
const ONE := 128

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
		sitter.rotation.y = 2.86
		var bones: Skeleton3D = sitter.skeleton
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = (Painted.CAST[body].height-chin.y)*Painted.CAST[body].get("head",1.0)
		var across := head*1.22
		lens.position = Vector3(0,chin.y+head*.50,across*.5/tan(deg_to_rad(10)))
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
		print(body,": ",offers.size()," likenesses")
		glass.queue_free()
	quit()
