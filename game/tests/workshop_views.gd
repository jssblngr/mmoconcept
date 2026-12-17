# Run with a graphical display, after project import. Saves to user://.
# Views of the west region at play zoom (18 and widest, 22), with draw calls
# and primitives for each: the town centre, the dock, a farm, both halves of
# the east field, the three crossings and the forest.
#   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/workshop_views.gd
# Add -- only=dock,ford to take some of them.
extends SceneTree

const SPOTS := {
	"town-centre":Vector2(301.6,604.0),
	"dock":Vector2(186.0,612.0),
	"netting":Vector2(214.0,640.0),
	"bellward":Vector2(296.0,690.0),
	"farm":Vector2(305.0,880.0),
	"highsward":Vector2(780.0,925.0),
	"reedsward":Vector2(700.0,440.0),
	"bridge":Vector2(912.0,604.0),
	"ford":Vector2(896.0,290.0),
	"steps":Vector2(925.0,776.0),
	"forest-edge":Vector2(1003.0,642.0),
	"deep-forest":Vector2(1070.0,560.0),
}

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
	var only := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await settle(scene,12)
	scene.set_physics_process(false)
	for label in SPOTS:
		if only and not label in only:
			continue
		var spot: Vector2 = SPOTS[label]
		scene.motion.point = scene.motion.resume(spot)
		scene.stream.update(scene.motion.point)
		for zoom in [18.0,22.0]:
			scene.zoom = zoom
			await settle(scene,30)
			await measure("%s-zoom%d" % [label,zoom])
	print("Tiles shown at the end: %d" % scene.stream.shown.size())
	print(ProjectSettings.globalize_path("user://"))
	quit()
