extends SceneTree
# What the first look at them after a fresh start costs, frame by frame, and that it
# comes, goes on and goes away. Run it with a screen for times worth reading.
#   xvfb-run -a -s "-screen 0 640x360x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 -s tests/grafted_start.gd
# With "cold" it leaves out making ready, for comparison.

var failed := 0

func check(ok: bool,what: String):
	if not ok:
		failed += 1
		print("FAIL ",what)

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(160,90)
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	# Nothing is drawn until everybody stands there. This needs --fixed-fps 60, and must go if anything
	# here comes to use GPU particles.
	RenderingServer.render_loop_enabled = false
	for i in 5:
		await process_frame
	scene.arrive(load("res://grafted_show.gd").HERE)
	scene.clock.hour = 23.4
	for i in 60:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	var Ready = load("res://grafted_ready.gd")
	if "cold" in OS.get_cmdline_user_args():
		Ready.done = true
	var usual := []
	for i in 7:
		usual.append(await frame())
	usual.sort()
	scene.look_at_them()
	check(scene.wood_show!=null,"the key brings them")
	var worst := 0.0
	var each := []
	var waited := 0
	for i in 13:
		each.append(roundi(await frame()))
		worst = maxf(worst,each[-1])
		if scene.wood_show.waiting:
			waited += 1
	check(not scene.wood_show.waiting and scene.wood_show.all.size()==5,"five have come")
	print("an ordinary frame %.0f ms, the longest of the next thirteen %.0f ms, %d frames of making ready: %s" % [usual[3],worst,waited,each])
	for i in 3:
		scene.look_at_them()
		await process_frame
	check(scene.wood_show!=null,"three things more to ask of them")
	scene.look_at_them()
	await process_frame
	check(scene.wood_show==null,"and then they are gone")
	print("Grafted start failures %d" % failed)
	quit(1 if failed else 0)

func frame() -> float:
	var began := Time.get_ticks_usec()
	if DisplayServer.get_name()=="headless":
		await process_frame
	else:
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec()-began)/1000.0
