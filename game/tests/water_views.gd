# 0.54: water renders for review. Any place, hour and zoom, still or moving.
# Needs a display (Xvfb works). Not a pass/fail suite.
# xvfb-run -a -s "-screen 0 2560x1440x24" godot --path game --audio-driver Dummy \
#   --rendering-driver opengl3 -s tests/water_views.gd -- out=/tmp/water size=2560x1440 \
#   pier:1300,3928:15:18 wend:2022,3664:15:18:0:24:12
# Each shot is name:east,north:hour[:zoom[:view[:frames[:fps]]]]. The size is
# what the Mac draws: 2560 x 1440 stands in for its Retina screen. More than
# one frame writes name_000.png and on, that many a second of the water's time.
# moon=0 to 28 sets its phase (14 is full).
# every=8 saves only each eighth frame, which ripples need: they are worked out
# at 60 a second. walk=2,0 walks the traveller that many metres a second.
# lagoon=0 to 1 draws the rocks in Moonpool under that much moonlight.
# bare=1 leaves the surface off, to see the bed.
# open=1 waits for the view from high ground to open; time=1 prints how long a
# frame takes to draw, for comparing one version with another on one machine.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var out := "user://"
	var size := Vector2i(1280,720)
	var shots := []
	var opening := false
	var timing := false
	var moon := 14.0
	var every := 1
	var lagoon := 0.0
	var bare := false
	var walk := Vector2.ZERO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			var both := arg.trim_prefix("size=").split("x")
			size = Vector2i(int(both[0]),int(both[1]))
		elif arg.begins_with("lagoon="):
			lagoon = float(arg.trim_prefix("lagoon="))
		elif arg.begins_with("every="):
			every = int(arg.trim_prefix("every="))
		elif arg.begins_with("walk="):
			var pace := arg.trim_prefix("walk=").split(",")
			walk = Vector2(float(pace[0]),float(pace[1]))
		elif arg.begins_with("moon="):
			moon = float(arg.trim_prefix("moon="))
		elif arg=="bare=1":
			bare = true
		elif arg=="open=1":
			opening = true
		elif arg=="time=1":
			timing = true
		elif ":" in arg:
			shots.append(arg.split(":"))
	root.mode = Window.MODE_WINDOWED
	root.size = size
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	for shot in shots:
		# Settling needs no pictures, and a software renderer takes a second each.
		RenderingServer.render_loop_enabled = false
		var place: PackedStringArray = shot[1].split(",")
		var at := Vector2(float(place[0]),float(place[1]))
		scene.clock.hour = float(shot[2])
		scene.clock.moon = moon
		scene.zoom = float(shot[3]) if shot.size()>3 and shot[3] else 18.0
		scene.view_index = int(shot[4]) if shot.size()>4 and shot[4] else 0
		var frames := int(shot[5]) if shot.size()>5 and shot[5] else 1
		var fps := float(shot[6]) if shot.size()>6 and shot[6] else 12.0
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.sync_view()
		scene.vista.update(at,10.0)
		if opening:
			scene.vista.update(at,10.0)
		await create_timer(1.2).timeout
		scene.set_process(false)
		scene.set_physics_process(false)
		scene.sea.seconds = 200.0
		for skin in scene.find_children("Water_*","GeometryInstance3D",true,false):
			skin.visible = not bare
		if lagoon>0:
			scene.lagoon_view.there = 1.0
			scene.lagoon_view.advance(scene.motion.point,true,lagoon,0.0,.01)
		RenderingServer.render_loop_enabled = true
		if timing:
			# The first frames compile and load. Count what comes after.
			for i in 3:
				await RenderingServer.frame_post_draw
			var from := Time.get_ticks_usec()
			for i in 8:
				scene.sea.advance(scene.clock.hour,1.0/60)
				await RenderingServer.frame_post_draw
			print("%s: %.0f ms a frame" % [shot[0],(Time.get_ticks_usec()-from)/8000.0])
			scene.sea.seconds = 200.0
		for i in frames:
			if i and walk:
				scene.motion.point += walk/fps
				scene.sync_view()
			# Only the water's own small pictures are needed in between.
			root.disable_3d = i%every!=0
			scene.sea.advance(scene.clock.hour,1.0/fps if i else 0.0)
			await process_frame
			await RenderingServer.frame_post_draw
			if i%every:
				continue
			var file: String = shot[0]+("_%03d" % i if frames>1 else "")+".png"
			root.get_texture().get_image().save_png(out.path_join(file))
		scene.set_process(true)
		scene.set_physics_process(true)
		print("Rendered %s at %s hour %s, %d draws, %d primitives" % [shot[0],at,shot[2],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit(0)
