# Review renders for the fine-detail character trial (tools/fine.py).
# Run from game/ with a display, after import:
#   godot --audio-driver Dummy --resolution 1122x1402 -s tests/fine.gd -- <folder> <mode> [body]
# Modes: sheet (front and back, framed like the concept sheet), face, close (head,
# chest, waist and boots from six sides), turn, play (a row of four at the
# play camera's angle and two zooms), motion (frames of the six clips) and
# world (the real coast, played as him). Saves into user://<folder>/.
# sheet, close and turn use a soft key from the front left, as the concept
# sheets are lit; add `sun` for the game's own light. The rest use the game's.
extends SceneTree

const Character = preload("res://character.gd")
var camera := Camera3D.new()
var body := "elf_m"

func _initialize():
	run.call_deferred()

func figure(armed := false) -> Node3D:
	var actor = load("res://traveler.gd").new()
	root.add_child(actor)
	actor.set_body(body)
	actor.dress("","","flax" if armed else "npc","slate","hide")
	actor.tree.active = false
	return actor

func rest(actor: Node3D):
	actor.skeleton.reset_bone_poses()

# The game's own sun and sky, or for the sheet a soft key from the front left
# with a warm fill, as the concept sheets are lit.
func light(studio := false, backdrop := "cdbfa8"):
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-38,-32,0) if studio else Vector3(-41,-67,0)
	sun.light_color = Color("ffe6c8") if studio else Color("ffdcae")
	sun.light_energy = .95 if studio else 1.06
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(backdrop)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4b5a6") if studio else Color("8fa9d4")
	env.ambient_light_energy = .7 if studio else .5
	env.adjustment_enabled = true
	env.adjustment_saturation = .86
	env.adjustment_contrast = 1.08
	camera.environment = env

func ground(tone := "8d8468"):
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40,40)
	floor.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tone)
	m.roughness = 1.0
	floor.material_override = m
	root.add_child(floor)

func shot(folder: String, label: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s/%s.png" % [folder,label])

func run():
	var args := Array(OS.get_cmdline_user_args())
	var folder: String = args[0] if args.size() else "fine"
	var mode: String = args[1] if args.size()>1 else "sheet"
	if args.size()>2:
		body = args[2]
	DirAccess.make_dir_recursive_absolute("user://"+folder)
	if mode=="world":
		await world(folder)
		return
	root.add_child(camera)
	light(mode!="play" and mode!="motion" and not args.has("sun"))
	var tall: float = 1.75*Character.DRAW[body]
	if mode=="sheet":
		ground("6f6658")
		var front := figure()
		var back := figure()
		rest(front)
		rest(back)
		front.position.x = -.42
		front.rotation.y = PI
		back.position.x = .42
		camera.fov = 20
		camera.position = Vector3(0,tall*.5+.03,5.95)
		camera.rotation = Vector3.ZERO
		await shot(folder,"sheet")
	if mode=="close" or mode=="turn":
		var p := figure()
		rest(p)
		var views := {"front":PI,"three":PI*.78,"side":PI*.5,"back":0.0,"rear":-PI*.22,"left":PI*1.22}
		if mode=="turn":
			camera.fov = 20
			for view in views:
				p.rotation.y = views[view]
				camera.position = Vector3(0,tall*.5,7.0)
				camera.rotation = Vector3.ZERO
				await shot(folder,"turn_"+view)
		else:
			for region in [["head",tall-.17,7.5],["chest",tall*.72,11.5],["waist",tall*.52,11.5],["boots",.3,11.5]]:
				for view in views:
					p.rotation.y = views[view]
					camera.fov = region[2]
					camera.position = Vector3(0,region[1]+.12,5.2)
					camera.look_at(Vector3(0,region[1],0))
					await shot(folder,"%s_%s"%[region[0],view])
	if mode=="face":
		# The face alone, as near as a portrait, from three sides.
		var p := figure()
		rest(p)
		for view in [["front",PI],["three",PI*.8],["side",PI*.55]]:
			p.rotation.y = view[1]
			camera.fov = 4.2
			camera.position = Vector3(0,tall-.15,5.2)
			camera.look_at(Vector3(0,tall-.165,0))
			await shot(folder,"face_"+view[0])
	if mode=="play":
		ground("7c8a55")
		var row := []
		for i in 4:
			var p := figure(true)
			p.pose(Vector2.ZERO,0,load("res://player.gd").new())
			p.position.x = (i-1.5)*1.3
			p.rotation.y = [PI*.78,PI*.2,-PI*.3,PI*1.2][i]
			row.append(p)
		camera.fov = 25
		for zoom: float in [18.0,11.0]:
			var distance: float = 40.6*zoom/18.0
			camera.position = Vector3(0,.9,0)+Vector3(0,sin(deg_to_rad(34)),cos(deg_to_rad(34)))*distance
			camera.look_at(Vector3(0,.9,0))
			await shot(folder,"play%d"%int(zoom))
	if mode=="motion":
		var p := figure(true)
		camera.fov = 25
		for clip in ["Idle","Walk","Run","Swing","Hit","Fall"]:
			var length: float = p.player.get_animation(clip).length
			for i in 4:
				p.player.play(clip)
				p.player.seek(length*(i+.5)/4.0,true)
				p.player.pause()
				for view in ["three","back"]:
					p.rotation.y = PI*.7 if view=="three" else 0.0
					camera.position = Vector3(0,.95*tall/1.76,5.4*tall/1.76)
					camera.rotation = Vector3(-.01,0,0)
					await shot(folder,"move_%s%d_%s"%[clip,i,view])
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()

# The real game, played as this body: `world` in the mode stands him at a few
# places on the coast at the play camera's two extremes of zoom.
func world(folder: String):
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.play_as(body)
	# 18 is where play starts and 11 its closest; 6 is the size the figures
	# have in The Tidal Gate, closer than the game lets the camera come today.
	# West region (0.38c): the square, the quay, North Street and the forest edge.
	for place in [["square",301.6,604],["quay",186,612],["street",300,640],["forest",1003,642]]:
		for zoom: float in [18.0,11.0,6.0]:
			for turn in (["a","b"] if zoom<7 else ["a"]):
				scene.zoom = zoom
				scene.motion.point = Vector2(place[1],place[2])
				scene.fight.player.facing = Vector2(.55,-.83) if turn=="a" else Vector2(-.7,.7)
				scene.present(Vector2.ZERO,0)
				for i in 3:
					scene.present(Vector2.ZERO,1./60)
					await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://%s/%s%d%s.png" % [folder,place[0],int(zoom),turn if zoom<7 else ""])
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()
