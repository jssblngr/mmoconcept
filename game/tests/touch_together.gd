# Fingers in shared play (touch.gd): the gate, speaking aloud, choosing somebody nearby, and
# a connection that is lost. What a server would send is handed over here; there is none.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/touch_together.gd -- touch client
extends SceneTree

var failures := 0
var scene
var net
var touch

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "touch" in args or not "client" in args:
		quit(2)
		return
	run.call_deferred()

func frames(n:=2):
	for i in n:
		await process_frame

func tap(at: Vector2):
	for on in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = on
		root.push_input(event,true)

func run():
	root.size = Vector2i(2556,1179)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	net = scene.net
	touch = scene.touch
	net.set_physics_process(false)
	await frames(4)
	check(root.gui_get_focus_owner()==null,"the gate waits to be touched before the keyboard comes up")
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	net.snapshot(world.snapshot())
	await frames(4)
	check(net.online and net.others.has("Thorn"),"together")
	speaking()
	await frames()
	await choosing()
	await shooting()
	await lost()
	scene.queue_free()
	await create_timer(.5).timeout
	print("Touch together failures ",failures)
	quit(1 if failures else 0)

func speaking():
	var i: int = scene.dock.pages().find("speak")
	check(i>=0,"there is a button to speak aloud")
	tap(scene.dock.get_global_transform_with_canvas()*scene.dock.spot(i).get_center())
	check(net.lobby.input.visible and net.lobby.input.has_focus(),"it opens the line to write on")
	var room := root.get_visible_rect().size
	tap(room*Vector2(.62,.62))
	check(not net.lobby.input.visible and not scene.following,"a tap elsewhere puts it away, without a step")

func choosing():
	var him = net.others.Thorn
	var there := Vector2.ZERO
	# Beside the traveller, but far enough off not to be taken for them.
	him.visible = true
	for away in [Vector3(3,0,0),Vector3(-3,0,0),Vector3(0,0,3)]:
		him.global_position = scene.hero.global_position+away
		there = scene.camera.unproject_position(him.global_position+Vector3.UP)
		if not touch.covered(there) and not touch.on_self(there):
			break
	check(net.who_at(there)=="Thorn","he is there")
	tap(there)
	check(net.selected=="Thorn" and not scene.following,"a tap on him chooses him, without a step")
	scene.steer(true)
	tap(there)
	check(not scene.following and net.selected=="Thorn","on the run it stops, like any other")
	scene.stop()

# The same in shared play, where the server hears of it (shared.gd play).
func shooting():
	var bow = scene.fight.archery
	bow.take_up(true)
	bow.arrows = 5
	var her: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85)
	for event in [[0,her],[1,her+Vector2(-200,0)]]:
		var down := InputEventScreenTouch.new()
		down.index = event[0]
		down.position = event[1]
		down.pressed = true
		root.push_input(down,true)
		await create_timer(.2).timeout
	check(bow.aiming,"a second finger aims here too")
	scene._physics_process(1./60)
	var facing: Vector2 = scene.fight.player.facing.rotated(-deg_to_rad(scene.turn()))
	check(facing.x<-.9,"and toward itself: %s" % facing)
	for i in [1,0]:
		var up := InputEventScreenTouch.new()
		up.index = i
		up.position = her
		root.push_input(up,true)
	check(not bow.aiming and not scene.following,"lifted, it is let go")
	bow.take_up(false)

func lost():
	check(touch.others().is_empty(),"nothing to give up")
	net.lose()
	await frames()
	check(touch.asides[0].visible and touch.asides[0].text=="Stop waiting","a lost connection can be given up")
	tap(touch.asides[0].get_global_transform_with_canvas()*(touch.asides[0].size*.5))
	await frames(3)
	check(net.phase=="gate" and not touch.asides[0].visible,"and that leads back to the gate")
	check(root.gui_get_focus_owner()==null,"where the keyboard still waits")
