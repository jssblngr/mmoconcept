extends SceneTree
# The small pictures of hairstyles and crests in the barber's mirror (game/voyage/mirror.gd): one strip a
# body, in the order they are offered, and one of what can be worn in the hair, bare first. All are on the face
# that body starts with. The first of the hairstyles only keeps the count: the mirror shows the face being worn.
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
var heart: Vector3          # the middle of this one's head
var stand: Vector3          # where the camera stands for hairstyles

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
		heart = skull(bones,chin.y+head*.12)
		stand = lens.position
		var looks := []
		for style in Guise.offers(body,Guise.HAIR):
			looks.append(Guise.plain(body))
			looks[-1][Guise.HAIR] = style
		await strip(glass,sitter,looks,Hair.PIECES+body+"_styles.jpg")
		var worn := Guise.offers(body,Guise.ORNAMENT)
		if worn.size()>1:
			# On a plain hairstyle, beads on a plait that hangs before the shoulder, and any other on one that takes it.
			var hair := Guise.offers(body,Guise.HAIR).slice(1)
			hair = [15,8,13,24].filter(func(style): return style in hair)+hair
			looks = []
			for n in worn:
				looks.append(Guise.plain(body))
				looks[-1][Guise.HAIR] = hair.filter(func(style): return Guise.Ornament.goes(body,style,n))[0]
				looks[-1][Guise.ORNAMENT] = n
			await strip(glass,sitter,looks,Guise.Ornament.FOLDER+body+".jpg",lens,head)
		glass.queue_free()
	quit()

# What hangs behind is looked at from behind, a comb with room above it, beads close, where the plait ends:
# how far they are turned, how much higher to look, in heads, and how much closer.
const SEEN := {"ear": [2.3,0.0,.86], "brow": [2.3,.06,.86], "comb": [.95,.10,.92], "knot": [.62,-.06,1.05], "ends": [2.62,.0,1.0], "feathers": [2.3,.14,1.05]}

func strip(glass: SubViewport,sitter: Node3D,looks: Array,to: String,lens: Camera3D = null,head := 0.0):
	var out := Image.create_empty(ONE*looks.size(),ONE,false,Image.FORMAT_RGB8)
	for i in looks.size():
		sitter.set_guise(looks[i])
		if lens:
			var n: int = looks[i][Guise.ORNAMENT]
			var seen: Array = SEEN["feathers" if n==12 else Guise.Ornament.HANGS.get(n,"ear")]
			sitter.rotation.y = seen[0]
			var skull: Vector3 = sitter.basis*heart
			lens.position = Vector3(skull.x,stand.y+head*seen[1],stand.z*seen[2])
			if n==7:
				var ends: Array = Guise.Ornament.places(sitter_body(sitter.skeleton),looks[i][Guise.HAIR]).ends.map(func(row): return sitter.basis*Vector3(row[0],row[1],row[2]))
				ends.sort_custom(func(a,b): return a.z>b.z)
				lens.position = ends[0]+Vector3(0,head*.09,head*.36/tan(deg_to_rad(10)))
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
