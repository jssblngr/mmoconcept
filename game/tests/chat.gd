# Run with -- client name=Mara and a disposable XDG_DATA_HOME.
extends SceneTree

const Tidings = preload("res://tidings.gd")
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
	var tidings = scene.hud.tidings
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
		check(tidings.fresh.rows.size()==2 or tidings.past.rows.size()==2,"both greetings visible (%s, %s)" % [tidings.fresh.rows,tidings.past.rows])
		var bottom: float = root.get_visible_rect().end.y
		check(absf(chat.input.get_global_rect().end.y-bottom+20)<1,"entry margin "+str(dims))
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://chat%d.png"%dims.x)
		if tidings.open!="chat":
			tidings.turn("chat")
	tidings.turn("chat")
	net.hear("Thorn","café ".repeat(32))
	for i in 4:
		await process_frame
		chat._process(.01)
	check(tidings.fresh.rows.size()==2+Tidings.wrapped(chat.lines[-1],tidings.wide-2*Tidings.EDGE).size() and tidings.fresh.rows.size()>4,"a long line goes on below (%s)" % [tidings.fresh.rows])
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
	tidings.set_process(false)
	await with_log(scene,net,chat,tidings)
	print("Chat failures ",failures)
	quit(1 if failures else 0)

# ---------------------------------------------------------------- beside the log (0.109)

func wait(tidings,seconds: float):
	tidings._process(seconds)
	for i in 2:
		await process_frame

func shown(sheet) -> String:
	return "\n".join(sheet.rows.map(func(row): return row[0])) if sheet.visible else ""

func with_log(scene,net,chat,tidings):
	root.size = Vector2i(1280,720)
	await wait(tidings,20)
	tidings.quiet()
	check(tidings.is_visible_in_tree() and tidings.buttons.chat.visible and tidings.buttons.log.visible and tidings.buttons.emotes.visible and "Enter" in tidings.hint.text,"both tabs, the emotes, and how to speak")
	check(tidings.tabs.get_combined_minimum_size().x<=tidings.WIDE,"no broader than what stands above them (%s)" % tidings.tabs.get_combined_minimum_size().x)
	check(tidings.hint.get_global_rect().end.x<scene.bar.global_position.x,"short of the bar")
	# Both kinds show, in the order they came.
	net.hear("Thorn","Behind you!")
	scene.fight.log_event("You defeat the granary rat.")
	await wait(tidings,.1)
	check(shown(tidings.fresh)=="Thorn    Behind you!\nYou defeat the granary rat.","one below the other (%s)" % [tidings.fresh.rows])
	check(tidings.fresh.rows[0][1]!=tidings.fresh.rows[1][1] and tidings.fresh.rows[0][2]=="Thorn","and told apart")
	# However much happens, what was said stays, and the other way round.
	for i in 12:
		scene.fight.log_event("Another long line of something or other that happened in the fight, number %d" % i)
		await wait(tidings,.01)
	check("Behind you!" in shown(tidings.fresh) and "number 11" in shown(tidings.fresh) and tidings.fresh.rows.size()<=Tidings.ROWS,"a fight doesn't crowd out a friend (%s)" % [tidings.fresh.rows])
	for i in 5:
		net.hear("Thorn","and ".repeat(40))
	await wait(tidings,.01)
	check("number 11" in shown(tidings.fresh),"nor the friend the fight")
	# Each tab has its own, and the other kind still shows above it while it is new.
	tidings.quiet()
	tidings.turn("chat")
	await wait(tidings,.01)
	check("Behind you!" not in shown(tidings.fresh) and "granary rat" not in shown(tidings.past) and tidings.said("chat").size()>=6 and tidings.said("log").size()>=13,"kept apart")
	scene.fight.log_event("You are out of breath.")
	await wait(tidings,.01)
	check(shown(tidings.fresh)=="You are out of breath." and tidings.past.visible and not tidings.fresh.get_global_rect().intersects(tidings.past.get_global_rect()),"with the chat open, what happens shows above it")
	tidings.turn("log")
	await wait(tidings,.01)
	check("out of breath" in shown(tidings.past) and not tidings.fresh.visible,"one tab at a time")
	tidings.turn("log")
	tidings.quiet()
	# A fall is told once on the screen, and kept with both.
	net.on_packet(1,net.Protocol.message(net.Protocol.S_NOTICE,["alert","✦ Thorn has fallen."]))
	await wait(tidings,.1)
	check(shown(tidings.fresh).count("Thorn has fallen")==1 and tidings.said("chat").any(func(l): return "Thorn has fallen" in l) and tidings.said("log").any(func(l): return "Thorn has fallen" in l),"a fall is told once (%s)" % [tidings.fresh.rows])
	tidings.quiet()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_NOTICE,["host","Closing at ten."]))
	await wait(tidings,.1)
	check(shown(tidings.fresh)=="✦  Host · Closing at ten.","so is a word from the host (%s)" % [tidings.fresh.rows])
	# The field takes the place of the tabs.
	tidings.quiet()
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	root.push_input(enter,true)
	await wait(tidings,.1)
	check(chat.input.visible and not tidings.tabs.visible and "Closing at ten" in shown(tidings.fresh),"typing, with the last that was said above it")
	scene.fight.log_event("You are out of breath.")
	await wait(tidings,.1)
	check("out of breath" in shown(tidings.fresh),"and what happens meanwhile")
	enter.keycode = KEY_ESCAPE
	root.push_input(enter,true)
	await wait(tidings,.1)
	check(not chat.input.visible and tidings.tabs.visible and "Closing at ten" not in shown(tidings.fresh),"and back")
	net.teardown_world()
	check(not tidings.is_visible_in_tree() and not tidings.speaks,"gone with the world")
