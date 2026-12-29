# SPOILERS. Renders of what answers round the Upper Lakes (upper.gd), for review. Not pass or fail.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 \
#     -s tests/upper_views.gd -- out=/tmp/upper name:east,north:hour:what[:zoom] ...
# what: lit (the fire burns), out (it has gone out), eye (it is open), breath, stone (it says something) or none.
# Everything else is looked at with tests/deep_views.gd.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var out := "user://"
	var shots := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif ":" in arg:
			shots.append(arg.split(":"))
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	for shot in shots:
		# Nothing is drawn while the land is read. Needs --fixed-fps, and to go if the game ever has GPU particles.
		RenderingServer.render_loop_enabled = false
		var place: PackedStringArray = shot[1].split(",")
		var at := Vector2(float(place[0]),float(place[1]))
		var u = scene.upper
		u.laid = shot[3]!="out"
		u.burns = 500.0 if shot[3]=="lit" else 0.0
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.clock.hour = float(shot[2])
		scene.clock.moon = 14.0
		scene.zoom = float(shot[4]) if shot.size()>4 else 18.0
		scene.refresh()
		scene.sync_view()
		scene.vista.update(at,10.0)
		for i in 420:
			if shot[3]=="eye":
				u.eye = 1.0
				u.quiet = 99.0
				u.looked = 1.0
			elif shot[3]=="breath":
				scene.clock.hour = float(shot[2])
			if shot[3]=="stone" and i==400:
				scene.upper_view.speak("Is that you?")
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("Rendered %s · %s · draws %d · triangles %d" % [shot[0],scene.whereabouts(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit(0)
