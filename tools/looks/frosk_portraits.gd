extends SceneTree
# The Frosk's likenesses in the barber's mirror. As face_portraits.gd, but a Frosk's head is broad and its eyes stand far
# apart, so the lens looks at the middle of the head and takes in both.
#   cd game; xvfb-run -a godot --rendering-driver opengl3 -s ../tools/looks/frosk_portraits.gd -- thoom_f thoom_m
# With "crowns" it makes the small pictures of the women's crowns instead, on a Frosk's head and in the hide's own colour, in
# the order the mirror is to offer them (hair.gd). The first of those is the painted head, which the mirror only shows while
# that one is worn.
#   ... -- crowns thoom_f
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const ONE := 128
# The middle of the head on the figure, a little above the eyes, and how much of it is taken in.
const SEEN := {"thoom_f": [Vector3(0,1.335,-.05),.385],"thoom_m": [Vector3(0,1.255,-.105),.42]}

const CROWNS := [0,30,31,32,33,34,35]
const MODEL := 1                 # Whose head they are shown on: one with little on it to look past.
const CROWN_SEEN := [Vector3(0,1.365,-.05),.40]
const PAINTED_SEEN := [Vector3(0,1.40,.02),.62]

func _init():
	run()

func run():
	await process_frame
	var crowns := "crowns" in OS.get_cmdline_user_args()
	for body in OS.get_cmdline_user_args():
		if body=="crowns":
			continue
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
		await process_frame
		if not crowns:
			aim(lens,sitter,SEEN[body],2.80,0)
		var offers: Array = CROWNS if crowns else Guise.offers(body,Guise.FACE)
		var strip := Image.create_empty(ONE*offers.size(),ONE,false,Image.FORMAT_RGB8)
		for i in offers.size():
			var guise := Guise.PLAIN.duplicate()
			guise[Guise.FACE] = offers[i] if not crowns else MODEL if offers[i]>0 else 0
			sitter.set_guise(guise)
			if crowns and offers[i]==0:
				aim(lens,sitter,PAINTED_SEEN,1.95,0)
			elif crowns:
				aim(lens,sitter,CROWN_SEEN,2.62,16)
				if offers[i]>30:
					var all := Guise.full(body,guise)
					Guise.Face.drop(sitter.skeleton,"Hair")
					crown(sitter.skeleton,body,offers[i],Color(Guise.entry(body,Guise.SKIN,all[Guise.SKIN])[2]))
			for n in 4:
				await process_frame
			var shot := glass.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(ONE,ONE,Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(shot,Rect2i(0,0,ONE,ONE),Vector2i(ONE*i,0))
		var path: String = Guise.Hair.PIECES+body+"_styles.jpg" if crowns else Guise.Face.FACES+body+"_portraits.jpg"
		strip.save_jpg(ProjectSettings.globalize_path(path),.92)
		print(body,": ",offers.size()," pictures, seen from ",lens.position)
		glass.queue_free()
	quit()

# As face.gd top(), for one the lists may not have yet.
func crown(skeleton: Skeleton3D,body: String,style: int,tint: Color):
	var piece: MeshInstance3D = Guise.Hair.piece(body,style,tint)
	piece.skin = Guise.Face.fitted(piece.skin,Guise.Face.known(body,MODEL).get("hang",[]))
	skeleton.add_child(piece)

# The lens on a place on the figure, so much of it across the picture, with the head turned and seen from above.
func aim(lens: Camera3D,sitter: Node3D,seen: Array,turn: float,above: float):
	sitter.rotation.y = turn
	var on: Transform3D = sitter.skeleton.global_transform
	var mid: Vector3 = on*seen[0]
	var far: float = seen[1]*on.basis.get_scale().x*.5/tan(deg_to_rad(10))
	lens.position = mid+Vector3(0,0,far).rotated(Vector3.RIGHT,-deg_to_rad(above))
	lens.look_at(mid)
