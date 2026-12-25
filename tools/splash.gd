extends SceneTree
# The picture on the loading screen (game/splash.gd), which the engine also shows while it starts:
# Gawky, the Frosk whose eyes look two ways, sitting for his likeness.
#   cd game; xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 -s ../tools/splash.gd
# It writes game/art/splash.png. The edges are splash.gd's GROUND, so that it has no edge on a wider screen.
# Behind him hang the Sun, the Moon and the Earth, who lent everybody what they have. Google's Nano Banana
# painted those (docs/art/splash/README.md). He is the game's own, and nothing of him was painted over.
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Painted = preload("res://painted.gd")
const BODY := "thoom_m"
const FACE := 1                          # Gawky
const GROUND := Color("13211e")
const SIZE := Vector2i(1920,1080)
const ONE := 1080                        # the portrait, square
const TOP := -38                         # and where its top edge is
const BEHIND := "res://../docs/art/splash/lenders.jpg"

func _init():
	run()

func run():
	await process_frame
	var glass := SubViewport.new()
	glass.size = Vector2i(ONE,ONE)*2
	glass.own_world_3d = true
	glass.transparent_bg = true
	glass.msaa_3d = Viewport.MSAA_4X
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(glass)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("a9c4b8")
	air.environment.ambient_light_energy = .5
	glass.add_child(air)
	for one in [[Vector3(-38,-38,0),"ffe9c4",1.25],[Vector3(-20,150,0),"d9a860",.9]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = one[0]
		lamp.light_color = Color(one[1])
		lamp.light_energy = one[2]
		glass.add_child(lamp)
	var sitter := Traveler.new()
	sitter.set_body(BODY)
	glass.add_child(sitter)
	sitter.dress("","","flax")
	sitter.arm("")
	var guise := Guise.PLAIN.duplicate()
	guise[Guise.FACE] = FACE
	sitter.set_guise(guise)
	sitter.rotation.y = PI
	var bones: Skeleton3D = sitter.skeleton
	var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
	var head: float = (Painted.CAST[BODY].height-chin.y)*Painted.CAST[BODY].get("head",1.0)
	var lens := Camera3D.new()
	lens.fov = 42
	glass.add_child(lens)
	var aim := Vector3(0,chin.y+head*.30,0)
	lens.position = aim+Vector3(0,-.06,head*1.86*.5/tan(deg_to_rad(21))+.08)
	lens.look_at(aim)
	for i in 6:
		await process_frame
	var likeness := glass.get_texture().get_image()
	likeness.resize(ONE,ONE,Image.INTERPOLATE_LANCZOS)
	var lenders := Image.load_from_file(ProjectSettings.globalize_path(BEHIND))
	lenders.convert(Image.FORMAT_RGB8)
	lenders.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
	# The painter's cloth behind him, lit in the middle, and the dark he fades into.
	var cloth := FastNoiseLite.new()
	cloth.seed = 7
	cloth.frequency = .0042
	cloth.fractal_octaves = 4
	var out := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
	var glow := Color("4f6f5f")
	var left := (SIZE.x-ONE)/2
	for y in SIZE.y:
		for x in SIZE.x:
			var away := Vector2((x-SIZE.x*.5)/640.0,(y-400.0)/470.0).length()
			var lit := pow(clampf(1.0-away,0.0,1.0),1.25)*(1.0+.55*cloth.get_noise_2d(x,y))
			var c := GROUND.lerp(glow,clampf(lit,0.0,1.0))
			# The painting on the cloth, wherever it is the brighter, and none of it near an edge.
			var hung := smoothstep(0.0,140.0,x)*smoothstep(0.0,140.0,SIZE.x-1.0-x)*smoothstep(0.0,30.0,y)*(1.0-smoothstep(560.0,680.0,y))
			var painted := GROUND.lerp(lenders.get_pixel(x,y),hung)
			c = Color(maxf(c.r,painted.r),maxf(c.g,painted.g),maxf(c.b,painted.b))
			var at := Vector2i(x-left,y-TOP)
			if at.x>=0 and at.x<ONE and at.y>=0 and at.y<ONE:
				var p := likeness.get_pixelv(at)
				var low := 1.0-smoothstep(700.0,872.0,y+absf(x-SIZE.x*.5)*.10)
				c = c.lerp(Color(p.r,p.g,p.b),p.a*low)
			out.set_pixel(x,y,c)
	out.save_png(ProjectSettings.globalize_path("res://art/splash.png"))
	quit()
