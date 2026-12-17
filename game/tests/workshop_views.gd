# Run with a graphical display, after project import. Saves to user://.
# Compares the old map's spawn view with the workshop valley at normal and widest zoom.
extends SceneTree

func _initialize():
	capture.call_deferred()

func save_frame(label: String):
	var path := "user://%s.png" % label
	var result := root.get_texture().get_image().save_png(path)
	if result != OK:
		push_error("Cannot write " + path)
		quit(1)

func measure(label: String):
	await RenderingServer.frame_post_draw
	var values := []
	for metric in [Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME, Performance.RENDER_TOTAL_OBJECTS_IN_FRAME]:
		values.append(int(Performance.get_monitor(metric)))
	print("%s: draw calls %d, primitives %d, objects %d" % [label,values[0],values[1],values[2]])
	save_frame(label)

func settle(scene, frames := 20):
	scene.sync_view()
	for i in frames:
		await RenderingServer.frame_post_draw

func capture():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await settle(scene,12)
	scene.set_physics_process(false)
	for zoom in [18.0,22.0]:
		scene.zoom = zoom
		await settle(scene)
		await measure("old-spawn-zoom%d" % zoom)
	scene.set_physics_process(true)
	scene.workshop(true)
	print("Workshop tiles loaded: %d" % scene.stream.shown.size())
	for zoom in [18.0,22.0]:
		scene.zoom = zoom
		await settle(scene,40)
		await measure("valley-zoom%d" % zoom)
	for spot in [Vector2(530,548),Vector2(551,537),Vector2(576,575),Vector2(540,566),Vector2(545,540)]:
		scene.motion.point = spot
		scene.stream.update(spot)
		scene.zoom = 18.0
		await settle(scene,40)
		await measure("valley-%d-%d" % [spot.x,spot.y])
	print(ProjectSettings.globalize_path("user://"))
	quit()
