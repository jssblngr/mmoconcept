# Selecting another traveler with Command/Control-click or the player list,
# and the share hotkeys, without any steering, striking or care.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/select.gd -- client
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

func click(at: Vector2,command: bool):
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	e.global_position = at
	if OS.get_name()=="macOS":
		e.meta_pressed = command
	else:
		e.ctrl_pressed = command
	root.push_input(e,true)

func key(code: Key,command:=false):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	if OS.get_name()=="macOS":
		e.meta_pressed = command
	else:
		e.ctrl_pressed = command
	root.push_input(e,true)

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	net.set_physics_process(false)
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	world.people.Thorn.fight.motion.point = world.people.Mara.fight.motion.point+Vector2(1.6,0)
	net.snapshot(world.snapshot())
	scene.zoom = 9
	scene.sync_view()
	for i in 3:
		scene.present(Vector2.ZERO,1./60)
		net.others.Thorn.animate(scene,1./60)
		await process_frame
	var thorn = net.others.Thorn
	var at: Vector2 = scene.camera.unproject_position(thorn.global_position+Vector3.UP)
	var health: float = scene.fight.player.health
	var spirit: float = scene.fight.player.spirit
	check(not scene.following,"standing still")
	click(at,true)
	check(net.selected=="Thorn","command or control click selects")
	check(not scene.following and not scene.tending and not scene.fight.care.self_active,"selection does not steer or heal")
	thorn.animate(scene,1./60)
	check(thorn.selected and thorn.ring.visible and thorn.tag.visible,"subtle ring and name on the selection")
	check(scene.fight.player.health==health and scene.fight.player.spirit==spirit,"selection costs nothing")
	key(KEY_S)
	check(net.last_social==["share","Thorn"],"S shares with the selection")
	key(KEY_U)
	check(net.last_social==["unshare","Thorn"],"U unshares")
	net.last_social = []
	key(KEY_S,true)
	check(net.last_social.is_empty(),"Command-S is not a share")
	# Roster: names only, select from the list.
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ROSTER,{"names":["Mara","Thorn"],"out":["Thorn"],"in":[],"friends":["Wren"]}))
	key(KEY_O)
	check(scene.windows.showing("travelers") and net.roster.is_visible_in_tree(),"O opens the travelers page")
	await process_frame
	var buttons: Array = net.roster.list.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())
	check(buttons.size()==3 and "Wren" in buttons[0].text and "away" in buttons[0].text,"a friend stays listed while away")
	buttons.pop_front()
	check("→" in buttons[1].text and "(you)" in buttons[0].text,"list marks you and your shares")
	check(not buttons.any(func(b): return b.text.contains("Fighter") or b.text.contains("Healer") or b.text.contains("near")),"list shows names only")
	net.select("")
	check(not thorn.selected and not thorn.ring.visible,"clearing removes the ring")
	buttons[1].pressed.emit()
	check(net.selected=="Thorn","select from the list")
	await process_frame
	check(net.roster.chosen.text=="Thorn" and net.roster.share_button.text=="Unshare" and not net.roster.sense_button.disabled,"list offers unshare and sense")
	net.roster.sense_button.pressed.emit()
	check(net.last_social==["sense","Thorn"],"sense from the list")
	check(net.roster.friend_button.text=="Befriend","list offers friendship")
	net.roster.friend_button.pressed.emit()
	check(net.last_social==["friend","Thorn"],"befriend from the list")
	# An away friend can be chosen, but only to let them go.
	net.select("Wren")
	check(net.selected=="Wren" and net.roster.share_button.disabled and net.roster.friend_button.text=="Unfriend","an away friend")
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ROSTER,{"names":["Mara","Thorn"],"out":["Thorn"],"in":[],"friends":["Wren"]}))
	check(net.selected=="Wren","stays chosen while away")
	# Typing a name neither speaks nor opens anything else.
	net.select("")
	net.roster.find.grab_focus()
	net.roster.find.text = "sorrel"
	net.roster.refresh()
	key(KEY_I)
	key(KEY_S)
	check(not scene.panel.visible and net.last_social==["friend","Thorn"],"letters stay in the search field")
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.pressed = true
	net.lobby._input(press)
	check(not net.lobby.input.visible,"Enter in the search field does not open speech")
	net.roster.find.text_submitted.emit("sorrel")
	check(net.last_social==["friend","Sorrel"],"Enter adds a friend by name")
	key(KEY_ESCAPE)
	check(not net.roster.typing() and scene.windows.social.visible,"Escape leaves the field first")
	net.roster.find.text = ""
	net.roster.refresh()
	# Talk and the windows never overlap.
	key(KEY_C)
	check(scene.panel.page=="character" and scene.panel.visible and net.roster.is_visible_in_tree(),"C opens the character page beside it")
	scene.make_way()
	check(not scene.windows.any(),"what needs the room closes both")
	scene.talk.begin("care",scene.book)
	net.roster.toggle()
	check(not scene.talk.visible and scene.windows.showing("travelers"),"a page closes the conversation")
	key(KEY_O)
	check(not scene.windows.any(),"O again closes it")
	# Command-click on empty ground clears. Plain click still steers.
	click(Vector2(40,40),true)
	check(net.selected=="" and not scene.following,"command-click elsewhere clears")
	click(at,false)
	check(scene.following and net.selected=="","plain click steers as before")
	# A fallen traveler can still select and signal.
	scene.following = false
	scene.fight.player.health = 0
	click(at,true)
	key(KEY_S)
	check(net.selected=="Thorn" and net.last_social==["share","Thorn"],"fallen traveler can still signal")
	# Slash commands work for keyboard-only players.
	net.slash("/unshare Thorn")
	check(net.last_social==["unshare","Thorn"],"/unshare")
	if DisplayServer.get_name()!="headless":
		scene.fight.player.health = 80
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://select.png")
	print("Selection failures ",failures)
	quit(1 if failures else 0)
