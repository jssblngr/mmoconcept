# Run with -- client name=Mara and a disposable XDG_DATA_HOME.
extends SceneTree

var failures := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "client" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	net.set_physics_process(false)
	# No server runs here: stop the development sign-in before it fails.
	net.cancel()
	# Enter through the real packet path, as the server would announce it.
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	check(net.who=="Mara" and not net.gate.visible_gate(),"entered past the gate")
	var chat = net.lobby
	chat.set_process(false)
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	net.snapshot(world.snapshot())
	scene.zoom = 12
	scene.present(Vector2.ZERO,1./60)
	net.others.Thorn.animate(scene,1./60)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ENTER
	scene.following = true
	root.push_input(key,true)
	check(scene.following and chat.input.has_focus(),"steer while typing")
	chat.input.text = "Meet you by the well"
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(800,300)
	root.push_input(click,true)
	check(not scene.following,"coast while typing")
	root.push_input(click,true)
	check(scene.following and chat.input.has_focus(),"resume while typing")
	net.hear("Mara","Ready?")
	net.hear("Thorn","Let's go!")
	chat._process(.1)
	for i in 4:
		await process_frame
		chat._process(.01)
	var first = chat.bubbles.Mara
	var other = chat.bubbles.Thorn
	check(first.visible and other.visible and not first.get_rect().intersects(other.get_rect()),"separate bubbles")
	for dims in [Vector2i(800,450),Vector2i(980,640),Vector2i(800,450)]:
		root.size = dims
		for i in 4:
			await process_frame
			chat._process(.01)
		check(chat.history.get_visible_line_count()==2,"both greetings visible")
		var bottom: float = root.get_visible_rect().end.y
		check(absf(chat.input.get_global_rect().end.y-bottom+20)<1,"entry margin "+str(dims))
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://chat%d.png"%dims.x)
		chat.expanded = true
		chat.redraw()
	chat.expanded = false
	net.hear("Thorn","café ".repeat(32))
	for i in 4:
		await process_frame
		chat._process(.01)
	check(chat.history.get_visible_line_count()==6,"wrapped history")
	check(other.visible and other.get_visible_line_count()==3,"long speech stays compact")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://long.png")
	chat._process(.1)
	check(chat.bubbles.size()==2 and other.text.length()==160,"replace previous speech")
	key.keycode = KEY_ESCAPE
	root.push_input(key,true)
	check(scene.following and not chat.input.visible and chat.input.text=="","cancel without braking")
	chat._process(12)
	check(chat.bubbles.is_empty() and chat.lines.size()==3,"expire bubbles and keep history")
	print("Chat failures ",failures)
	quit(1 if failures else 0)
