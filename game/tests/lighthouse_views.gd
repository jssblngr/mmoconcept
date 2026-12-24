# 0.62: renders of the lighthouse for review, by night and by day, from its
# gallery and from the town. Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/lighthouse_views.gd -- out=/tmp/light size=1280x720 \
#   deck:rail,150:5:16 hall:0,-3:0:12 pier:=1288,3928:0:21:0
# Each shot is name:where:floor:hour[:moon[:month[:sky[:zoom[:wait]]]]]. Where is
# east,north from the middle of the tower, rail,way for a place at the rail that
# way round by the compass, or =east,north anywhere in the world. play adds the
# controls to the picture.
extends SceneTree

const Lighthouse = preload("res://world/pieces/lighthouse.gd")

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var out := "user://"
	var shots := []
	var view := -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		elif arg.begins_with("view="):
			view = int(arg.trim_prefix("view="))
		elif ":" in arg:
			shots.append(arg.split(":"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	if view>=0:
		scene.set_view(view)
	scene.survey(not "play" in OS.get_cmdline_user_args())
	scene.hint.modulate.a = 1.0 if "play" in OS.get_cmdline_user_args() else 0.0
	var centre: Vector2 = scene.motion.map.sites.filter(func(s): return s.site=="lighthouse")[0].at
	for shot in shots:
		# Nothing is drawn until everything stands where it should.
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot[1].trim_prefix("=").split(",")
		var at := Vector2(float(part[0]),float(part[1]))
		if part[0]=="rail":
			at = centre+Lighthouse.way(float(part[1]),5.35)
		elif not shot[1].begins_with("="):
			at += centre
		var ask := func(i: int,usual: String) -> String: return shot[i] if shot.size()>i and shot[i] else usual
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = int(shot[2])
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		var clock = scene.clock
		clock.running = false
		clock.hour = float(shot[3])
		clock.moon = float(ask.call(4,"4"))
		clock.go_to(clock.month_named(ask.call(5,"summer")))
		clock.day = floorf(clock.day/clock.MONTH)*clock.MONTH+floorf(clock.moon)+clock.hour/24.0
		var weather = scene.weather
		if not weather.running:
			weather.start(clock,[])
		weather.held = ask.call(6,"fair")
		weather.follow(clock)
		weather.lay(0)
		weather.tell(clock.day)
		scene.skies._begun = false
		scene.zoom = float(ask.call(7,"18"))
		scene.sync_view()
		scene.skies.advance(1.0)
		scene.vista.lift = 0.0
		scene.vista.swung = 0.0
		scene.vista.starward = 0.0
		for i in int(float(ask.call(8,"6"))*20.0):
			scene.vista.update(at,.05)
			scene.skies.signs.advance(clock.hour,clock.moon,scene.skies.cloud,scene.skies.fall,scene.vista.lift,.05)
		# What a few seconds on the Mac would have loaded.
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD+stream.far and not scene.Ground.deep(key):
				var path: String = stream.Map.scene_path(key)
				stream.place(key,ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) else load(path))
		stream.coverage_changed.emit()
		scene.farland.advance(at,scene.vista.sees_far(at),.05)
		scene.farland.finish()
		scene.light.advance(clock.hour,1.0)
		scene.lamps.advance(clock.hour,scene.hero.position,3.0)
		scene.lighthouse_view._time = 0.0
		scene.lighthouse_view.advance(6.2)
		scene.hero.reset_physics_interpolation()
		await create_timer(.4).timeout
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("Rendered %s: %s, floor %d, lift %.2f, looks %.0f, %d draws, %d primitives" % [shot[0],at,scene.motion.storey,scene.vista.lift,scene.turn(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit(0)
