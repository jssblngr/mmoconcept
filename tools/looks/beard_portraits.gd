extends SceneTree
# The small pictures of beards in the barber's mirror (game/voyage/mirror.gd): one sheet a body, a row for each of its
# new faces and in it every beard in the order they are offered, as he came first. Import once before and once after.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/beard_portraits.gd -- [dwarf_m ...]
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Painted = preload("res://painted.gd")
const ONE := 112

func _init():
	run()

func run():
	root.disable_3d = true
	await process_frame
	var bodies: Array = OS.get_cmdline_user_args()
	if bodies.is_empty():
		bodies = Guise.Beard.MEN
	for body in bodies:
		var glass := SubViewport.new()
		glass.size = Vector2i(ONE*3,ONE*3)
		glass.own_world_3d = true
		glass.msaa_3d = Viewport.MSAA_4X
		glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(glass)
		var air := WorldEnvironment.new()
		air.environment = Environment.new()
		air.environment.background_mode = Environment.BG_COLOR
		air.environment.background_color = Color("6f8f7e")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color("f2ece0")
		air.environment.ambient_light_energy = 1.05
		glass.add_child(air)
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-30,-34,0)
		lamp.light_color = Color("fff3dc")
		lamp.light_energy = 1.1
		glass.add_child(lamp)
		var lens := Camera3D.new()
		lens.fov = 20
		glass.add_child(lens)
		var sitter := Traveler.new()
		sitter.set_body(body)
		glass.add_child(sitter)
		sitter.dress("","","flax")
		sitter.arm("")
		sitter.rotation.y = 2.78
		var bones: Skeleton3D = sitter.skeleton
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = Painted.CAST[body].height-chin.y
		var offers := Guise.offers(body,Guise.BEARD)
		var faces := Guise.offers(body,Guise.FACE).filter(func(face): return face>0)
		var sheet := Image.create_empty(ONE*offers.size(),ONE*faces.size(),false,Image.FORMAT_RGB8)
		for face in faces:
			for i in offers.size():
				var guise := Guise.PLAIN.duplicate()
				guise[Guise.FACE] = face
				guise[Guise.BEARD] = offers[i]
				sitter.set_guise(guise)
				# The lower half of the face, and further down for what only Dwarves have.
				var great: bool = Guise.Beard.STYLES.get(Guise.Beard.worn(body,face,offers[i]),{}).get("bodies",[])==Guise.Beard.DWARVES
				var hangs: bool = Guise.Beard.worn(body,face,offers[i])==8
				var across := head*(2.15 if great else 1.42 if hangs else 1.12)
				var middle := chin.y+head*(-.42 if great else .06 if hangs else .24)
				lens.position = Vector3(0,middle,across*.5/tan(deg_to_rad(10)))
				for n in 2:
					await process_frame
				var shot := glass.get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(ONE,ONE,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(shot,Rect2i(0,0,ONE,ONE),Vector2i(ONE*i,ONE*(face-1)))
		sheet.save_jpg(ProjectSettings.globalize_path(Guise.Beard.PIECES+body+"_beards.jpg"),.90)
		print(body,": ",offers.size()," beards on ",faces.size()," faces")
		glass.queue_free()
	quit()
