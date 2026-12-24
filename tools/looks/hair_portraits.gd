extends SceneTree
# The small pictures of hairstyles and crests in the barber's mirror (game/voyage/mirror.gd): one strip a
# body, in the order they are offered, as painted first, and one of what can be worn in the hair, bare first.
# Import once before and once after.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/hair_portraits.gd -- [human_m ...]
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Hair = preload("res://hair.gd")
const Painted = preload("res://painted.gd")
const ONE := 128
# How far each is turned, so that what hangs behind can be seen beside the face.
const TURN := 2.18
const TURNS := {"thoom_m": 1.95, "thoom_f": 1.95}

func _init():
	run()

func run():
	await process_frame
	var bodies: Array = OS.get_cmdline_user_args()
	if bodies.is_empty():
		bodies = Painted.CAST.keys().filter(func(b): return Hair.styles(b).size()>1)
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
		air.environment.background_color = Color("3b5a4d")
		air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.environment.ambient_light_color = Color("f2ece0")
		air.environment.ambient_light_energy = .95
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
		sitter.rotation.y = TURNS.get(body,TURN)
		var bones: Skeleton3D = sitter.skeleton
		bones.set_meta("who",body)
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = (Painted.CAST[body].height-chin.y)*Painted.CAST[body].get("head",1.0)
		var across := head*(1.75 if Guise.people(body)=="thoom" else 1.52)
		var middle: Vector3 = sitter.basis*skull(bones,chin.y+head*.12)
		lens.position = Vector3(middle.x+head*.10*signf(middle.x-(sitter.basis*Vector3(0,0,-1)).x),chin.y+head*.50,across*.5/tan(deg_to_rad(10)))
		var looks := []
		for style in Guise.offers(body,Guise.HAIR):
			looks.append(Guise.PLAIN.duplicate())
			looks[-1][Guise.HAIR] = style
		await strip(glass,sitter,looks,Hair.PIECES+body+"_styles.jpg")
		var worn := Guise.offers(body,Guise.ORNAMENT)
		if worn.size()>1:
			# On one hairstyle that takes most of them, and any other on one that takes it.
			var hair := Guise.offers(body,Guise.HAIR).slice(1)
			var takes := func(style): return worn.filter(func(n): return Guise.Ornament.goes(body,style,n)).size()
			var most: int = hair.reduce(func(best,style): return style if takes.call(style)>takes.call(best) else best)
			looks = []
			for n in worn:
				looks.append(Guise.PLAIN.duplicate())
				looks[-1][Guise.HAIR] = most if Guise.Ornament.goes(body,most,n) else hair.filter(func(style): return Guise.Ornament.goes(body,style,n))[0]
				looks[-1][Guise.ORNAMENT] = n
			# A little closer, and turned to the ear they are worn over.
			lens.position.z *= .86
			await strip(glass,sitter,looks,Guise.Ornament.FOLDER+body+".jpg")
		glass.queue_free()
	quit()

func strip(glass: SubViewport,sitter: Node3D,looks: Array,to: String):
	var out := Image.create_empty(ONE*looks.size(),ONE,false,Image.FORMAT_RGB8)
	for i in looks.size():
		sitter.set_guise(looks[i])
		for n in 4:
			await process_frame
		var shot := glass.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(ONE,ONE,Image.INTERPOLATE_LANCZOS)
		out.blit_rect(shot,Rect2i(0,0,ONE,ONE),Vector2i(ONE*i,0))
	out.save_jpg(ProjectSettings.globalize_path(to),.92)
	print(to.get_file(),": ",looks.size())

# The middle of the bare head, which on many of them is not over the feet.
func skull(bones: Skeleton3D,above: float) -> Vector3:
	var made := Hair.bald(sitter_body(bones))
	var mesh: Mesh = made.mesh if made else bones.get_node("Outfit").mesh
	var box := AABB()
	for i in mesh.get_surface_count():
		for p in mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if p.y>above and absf(p.x)<.12:
				box = AABB(p,Vector3.ZERO) if box==AABB() else box.expand(p)
	return box.get_center()

func sitter_body(bones: Skeleton3D) -> String:
	return bones.get_meta("who")
