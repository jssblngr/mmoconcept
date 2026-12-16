# Character review renders. Run with a display after import:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- <folder> [heads|bodies]
# Saves frames into user://<folder>/ under the game's sun, sky and grading.
extends SceneTree

const Character = preload("res://character.gd")
var camera := Camera3D.new()

func _initialize():
	run.call_deferred()

func figure(body: String, names: Array, palette := {}) -> Node3D:
	var model: Node3D = Character.BODIES["human"].instantiate()
	root.add_child(model)
	var skeleton: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	for child in skeleton.get_children():
		child.free()
	var outfit := MeshInstance3D.new()
	outfit.name = "Outfit"
	skeleton.add_child(outfit)
	outfit.skin = Character.skin(body)
	outfit.mesh = Character.build(body,names.filter(func(n): return Character.has_piece(body,n)),palette)
	if body=="elf":
		model.scale = Vector3.ONE*1.035
	var player: AnimationPlayer = model.get_node_or_null("AnimationPlayer")
	if player:
		player.play("Idle")
		player.pause()
		player.seek(.4,true)
	return model

func light():
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-41,-67,0)
	sun.light_color = Color("ffdcae")
	sun.light_energy = 1.06
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2d3a3c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa9d4")
	env.ambient_light_energy = .5
	env.adjustment_enabled = true
	env.adjustment_saturation = .86
	env.adjustment_contrast = 1.08
	camera.environment = env

func shot(folder: String, label: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s/%s.png" % [folder,label])

func run():
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() else "characters"
	var mode: String = args[1] if args.size()>1 else "heads"
	DirAccess.make_dir_recursive_absolute("user://"+folder)
	root.add_child(camera)
	light()
	var everything := ["Skin","Hands","Eyes","Lashes","Brows","Hair"]
	var people := [figure("human",everything),figure("elf",everything,{"hair":"aaa49a","skin":"d9a98a"})]
	var views := {"front":PI,"three":PI*.78,"side":PI/2,"back":0.0,"rear":-PI*.25,"above":PI*.85}
	if mode=="heads":
		camera.fov = 11
		for who in people.size():
			for i in people.size():
				people[i].visible = i==who
			for view in views:
				people[who].rotation.y = views[view]
				camera.position = Vector3(0,1.68,2.4)
				camera.rotation = Vector3(-.03,0,0)
				if view=="above":
					camera.position = Vector3(0,3.1,2.2)
					camera.look_at(Vector3(0,1.62,0))
				await shot(folder,"head_%s_%s"%[["human","elf"][who],view])
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()
