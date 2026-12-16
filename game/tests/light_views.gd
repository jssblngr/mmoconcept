# Lighting and colour comparison. Run with a display after import:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/light_views.gd -- <folder>
# Saves matched frames of the same places into user://<folder>/ for side-by-side review.
extends SceneTree

const SHOTS := [
	["common",31,20.7,19],["inn",30.65,24,11],["arch",50,31.5,18],["yard",56,40,16],
	["road",35,7,18],["gullcross",35,-26,18],["farm",94,-21,22],["field",150,-40,15],
	["willow",173,-46,19],["madder",246,-27,11]]

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() else "light"
	DirAccess.make_dir_recursive_absolute("user://"+folder)
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 80
	scene.fight.player.facing = Vector2(.5,-.866)
	for i in 8:
		await RenderingServer.frame_post_draw
	for shot in SHOTS:
		scene.zoom = shot[3]
		scene.motion.point = Vector2(shot[1],shot[2]+(scene.motion.SOUTH if shot[2]<0 else 0))
		scene.present(Vector2.ZERO,0)
		for i in 4:
			scene.present(Vector2.ZERO,1./60)
			await RenderingServer.frame_post_draw
		save(folder,shot[0])
	scene.motion.point = scene.fight.spiders[0].home - Vector2.RIGHT*scene.Encounter.CONTACT
	scene.zoom = 14
	scene.fight.rng.seed = 123
	for i in 10:
		scene.fight.step(Vector2.RIGHT,true,1.0/60)
	scene.present(Vector2.RIGHT*.03,1.0/60)
	for i in 3:
		await RenderingServer.frame_post_draw
	save(folder,"contact")
	# The approved healing glow must keep its colour and strength.
	scene.fight.player.mending = 1.0
	scene.motion.point = Vector2(33,21.5)
	scene.zoom = 9
	for i in 4:
		scene.present(Vector2.ZERO,1./60)
		await RenderingServer.frame_post_draw
	save(folder,"glow")
	print(ProjectSettings.globalize_path("user://"+folder))
	quit()

func save(folder: String, label: String):
	root.get_texture().get_image().save_png("user://%s/%s.png" % [folder,label])
	print(label," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
