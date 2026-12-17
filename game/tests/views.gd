# Run with a graphical display, after project import. Saves to user://.
extends SceneTree

func _initialize():
	capture.call_deferred()

func save_frame(label: String):
	var path := "user://%s.png" % label
	var result := root.get_texture().get_image().save_png(path)
	if result != OK:
		push_error("Cannot write " + path)
		quit(1)

func capture():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 12:
		await RenderingServer.frame_post_draw
	print("Draw calls, primitives, objects at spawn")
	for metric in [Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME, Performance.RENDER_TOTAL_OBJECTS_IN_FRAME]:
		print(Performance.get_monitor(metric))
	print(ProjectSettings.globalize_path("user://"))
	save_frame("approach")
	scene.set_physics_process(false)
	for north in [31.5,32.0,32.5,34.0]:
		scene.motion.point = Vector2(50,north)
		scene.sync_view()
		await RenderingServer.frame_post_draw
		save_frame("arch%s" % north)
	scene.motion.point = scene.fight.at_den("ReedSouth").home - Vector2.RIGHT*scene.Encounter.CONTACT
	scene.fight.rng.seed = 123
	for i in 10:
		scene.fight.step(Vector2.RIGHT,true,1.0/60)
	scene.present(Vector2.RIGHT*.03,1.0/60)
	await RenderingServer.frame_post_draw
	save_frame("contact")
	quit()
