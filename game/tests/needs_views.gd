# 0.61: renders of the small things people are missing (needs.gd), each where it
# can lie, at play zoom with a traveller beside it. Needs a display (Xvfb works).
# Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/needs_views.gd -- out=/tmp/needs [size=640x480] [zoom=18] [hour=11] [only=lump,cup] [part=0/4]
extends SceneTree

const Needs = preload("res://needs.gd")

func _initialize():
	run.call_deferred()

func run():
	var given := {"out":"user://","size":"640x480","zoom":"18","hour":"11","only":"","part":"0/1"}
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(given.size.get_slice("x",0)),int(given.size.get_slice("x",1)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(given.out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	RenderingServer.render_loop_enabled = false
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.survey(true)
	var clock = scene.clock
	clock.running = false
	clock.hour = float(given.hour)
	var shots := []
	for id in Needs.DATA.residents:
		for need in Needs.DATA.residents[id].needs:
			for i in need.get("places",[]).size():
				if not given.only or need.thing in given.only.split(","):
					shots.append([id,need,i])
	for n in shots.size():
		if n%int(given.part.get_slice("/",1))!=int(given.part.get_slice("/",0)):
			continue
		# Nothing is drawn until everything stands where it should.
		RenderingServer.render_loop_enabled = false
		var need: Dictionary = shots[n][1].duplicate()
		need.place = need.places[shots[n][2]]
		Needs._day = scene.today()
		Needs._today = {shots[n][0]:need}
		var at := Needs.at(need)+Vector2(1.1,-.7)
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = 0
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		scene.zoom = float(given.zoom)
		scene.sync_view()
		scene.light.advance(clock.hour,1.0)
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD and not scene.Ground.deep(key):
				stream.place(key,ResourceLoader.load_threaded_get(stream.Map.scene_path(key)) if stream.asked.erase(key) else load(stream.Map.scene_path(key)))
		stream.coverage_changed.emit()
		for i in 20:
			scene.vista.update(at,.05)
		scene.needs_view.advance(.1)
		scene.hero.reset_physics_interpolation()
		await create_timer(.2).timeout
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		var title := "%s-%d" % [need.thing,shots[n][2]]
		root.get_texture().get_image().save_png(given.out.path_join(title+".png"))
		print("Rendered %s at %s, blocked %s, near %s" % [title,Needs.at(need),scene.motion.map.blocked(Needs.at(need)),scene.lost_here().get("thing","")])
	quit(0)
