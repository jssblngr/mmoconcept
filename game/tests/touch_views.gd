# Renders what a phone and an iPad show (touch.gd, docs/ios.md): walking, a window, a
# conversation, the System window, a work, a fall. Images go to user://views/.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -s "-screen 0 1300x600x24" \
#     godot --audio-driver Dummy --rendering-method mobile --resolution 1300x600 -s tests/touch_views.gd -- touch
# With points=1024 and 1024x768 it is an iPad. Name parts to draw only those: way walking orders thumb aim aimstick
# news activity emotes satchel keys abilities ledger map character talk system fingers graphics work fallen
extends SceneTree

const Touch = preload("res://touch.gd")
const Residents = preload("res://residents.gd")
var scene
var kind := "phone"

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or DisplayServer.get_name()=="headless" or not "touch" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func shot(label: String):
	var parts := Array(OS.get_cmdline_user_args()).filter(func(a): return a not in ["touch","client"] and not "=" in a)
	if parts and not label in parts:
		return
	if scene:
		scene.update_actions(1./60)
	for i in 3:
		await process_frame
	# Nothing is drawn but what is kept.
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://views")
	var where := "user://views/%s-%s.png" % [kind,label]
	root.get_texture().get_image().save_png(where)
	print("Saved ",ProjectSettings.globalize_path(where))
	RenderingServer.render_loop_enabled = false

func stand(at: Vector2):
	scene.motion.point = at
	scene.sync_view()
	for i in 30:
		scene.present(Vector2.ZERO,1./60)
		scene.update_actions(1./60)
	await process_frame

func finger(at: Vector2,on: bool):
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = on
	root.push_input(event,true)

# With others (touch client): the gate, what is said, and the line to write on.
func together():
	var net = scene.net
	net.set_physics_process(false)
	await shot("gate")
	net.updates.meet("99.0.0")
	await shot("newer")
	net.updates.stop()
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	net.snapshot(world.snapshot())
	scene.hud.tidings.quiet()
	net.lobby.hear("Thorn","Are you coming along to the pier? They say the mackerel are running.")
	net.lobby.hear("Mara","On my way",true)
	scene.fight.log_event("Thorn shares their lessons with you now.")
	await shot("heard")
	scene.hud.tidings.turn("chat")
	await shot("chat")
	net.lobby.open()
	await shot("writing")

func run():
	RenderingServer.render_loop_enabled = false
	if Touch.points()>=500:
		kind = "pad"
	var way = load("res://client/way.gd").new()
	root.add_child(way)
	await shot("way")
	way.free()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	if scene.net:
		await together()
		quit()
		return
	scene.book.bag[scene.Tools.PRACTICE] = 1
	await stand(Residents.PEOPLE.fletcher.place+Vector2(1.4,-1.6))
	await shot("walking")
	# What happens and what is said, and each opened (tidings.gd).
	for line in ["You have 12 Health left.","Ferret takes a bite out of you, and then another, because nobody has told it to stop.","Press L to train."]:
		scene.fight.log_event(line)
	scene.hud.tidings.take_events()
	await shot("news")
	scene.hud.tidings.turn("log")
	await shot("activity")
	scene.hud.tidings.turn("log")
	scene.emotes.turn()
	await shot("emotes")
	scene.emotes.put(false)
	scene.hud.tidings.quiet()
	# Somebody's lucid beside them (orders.gd).
	scene.orders.followers = [["Thorn~Mara","Thorn","close",0.0,0.0,["free","close","wait","lead"],-1.0,1.0]]
	scene.orders.show()
	scene.orders.queue_redraw()
	await shot("orders")
	scene.orders.hide()
	scene.orders.followers = []
	var room := root.get_visible_rect().size
	finger(room*Vector2(.24,.62),true)
	var drag := InputEventScreenDrag.new()
	drag.position = room*Vector2(.24,.62)+Vector2(70,-30)
	root.push_input(drag,true)
	await create_timer(.2).timeout
	await shot("thumb")
	finger(drag.position,false)
	scene.stop()
	scene.toggle_tool(scene.Tools.BOW)
	scene.refresh()
	var her: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85)
	finger(room*Vector2(.24,.62),true)
	root.push_input(drag,true)
	await create_timer(.2).timeout
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.pressed = true
	second.position = her+Vector2(-20,-150)
	root.push_input(second,true)
	for i in 90:
		scene._physics_process(1./60)
		scene.present(Vector2.ZERO,1./60)
	await shot("aim")
	# The second finger with a stick of its own.
	scene.fight.archery.lower()
	scene.touch.fingers.erase(1)
	scene.touch.apart = true
	var other := room*Vector2(.8,.55)
	second.position = other
	root.push_input(second,true)
	var aimed := InputEventScreenDrag.new()
	aimed.index = 1
	aimed.position = other+Vector2(24,-72)
	root.push_input(aimed,true)
	for i in 90:
		scene._physics_process(1./60)
		scene.present(Vector2.ZERO,1./60)
	await create_timer(.2).timeout
	await shot("aimstick")
	scene.touch.apart = false
	scene.fight.archery.lower()
	scene.touch.fingers.clear()
	scene.toggle_tool(scene.Tools.BOW)
	scene.stop()
	scene.refresh()
	for page in ["satchel","keys","abilities","ledger","map","character"]:
		scene.open_page(page)
		await shot(page)
		scene.windows.close()
	scene.converse("fletcher")
	await shot("talk")
	scene.talk.hide()
	scene.open_page("system")
	await shot("system")
	scene.system.page = "keys"
	scene.system.queue_redraw()
	await shot("fingers")
	scene.system.page = "graphics"
	scene.system.queue_redraw()
	await shot("graphics")
	scene.system.hide()
	scene.stage.at_it = true
	scene.stage.words = "Cast"+Touch.CHANGE+"Bread"
	for i in 5:
		scene.update_actions(1./60)
	await shot("work")
	scene.stage.at_it = false
	scene.fight.player.health = 0
	scene.drift.down = 100.0
	await shot("fallen")
	quit()
