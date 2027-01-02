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

func clock(ms: int):
	var until := Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<until:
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
	# Every screen of it is in sight, and its fields are as tall as a finger wants them.
	for page in ["login","register","recover","server"]:
		net.gate.call("show_"+page)
		await frames(3)
		check(root.get_visible_rect().encloses(box(net.gate.panel)),"%s fits: %s" % [page,box(net.gate.panel)])
		if page=="login":
			check(box(net.gate.fields.account).size.y*393/root.get_visible_rect().size.y>=26,"and is large enough: %.0f points" % (box(net.gate.fields.account).size.y*393/root.get_visible_rect().size.y))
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
	await chatting()
	await choosing()
	await shooting()
	await lost()
	await newer()
	scene.queue_free()
	await create_timer(.5).timeout
	print("Touch together failures ",failures)
	quit(1 if failures else 0)

func speaking():
	var button: Button = scene.hud.tidings.speak
	check(button!=null and button.is_visible_in_tree(),"there is a button to speak aloud")
	tap(button.get_global_transform_with_canvas()*(button.size*.5))
	check(net.lobby.input.visible and net.lobby.input.has_focus(),"it opens the line to write on")
	var room := root.get_visible_rect().size
	tap(room*Vector2(.62,.62))
	check(not net.lobby.input.visible and not scene.following,"a tap elsewhere puts it away, without a step")

# What is said and what happens, each behind a button, and the line to write on in their place.
func chatting():
	var lower = scene.hud.tidings
	net.lobby.hear("Thorn","Are you coming along to the pier? They say the mackerel are running.")
	await frames()
	for kind in ["chat","log"]:
		var button: Button = lower.buttons[kind]
		check(button.is_visible_in_tree(),"there is a button for %s" % kind)
		tap(middle(button))
		await frames()
		check(lower.open==kind and lower.past.visible and not lower.fresh.visible,"%s opens, and nothing beside it" % kind)
		check(root.get_visible_rect().encloses(box(lower.past)) and not box(lower.past).intersects(box(scene.bar)),"it fits: %s" % box(lower.past))
	tap(middle(lower.buttons.chat))
	await frames()
	check(lower.past.rows[0][2]=="Thorn","it says who spoke")
	# What is said stands over whoever says it, friend or resident.
	net.lobby.hear(net.who,"On my way")
	var speech: Label = net.lobby.bubbles[net.who]
	var murmur: Label = preload("res://speech.gd").new()
	scene.murmurs.add_child(murmur)
	murmur.speak("Mind the step there")
	murmur.remaining = 9
	await frames(3)
	for bubble in [speech,murmur]:
		bubble.follow(scene.hero,scene.camera,[])
		var head: Vector2 = scene.camera.unproject_position(scene.hero.get_global_transform_interpolated().origin+Vector3.UP*2.05)
		var tip: Vector2 = bubble.tail.get_global_transform_with_canvas()*Vector2.ZERO
		check(bubble.visible and absf(tip.x-head.x)<3 and head.y-tip.y>0 and head.y-tip.y<30,"its tip is over their head: %s, %s" % [tip,head])
		check(absf(box(bubble).get_center().x-head.x)<3,"and so is the rest of it")
	murmur.queue_free()
	tap(middle(lower.buttons.emotes))
	await frames()
	check(scene.emotes.visible and not lower.open and not lower.past.visible,"the emotes take the chat's place")
	tap(middle(lower.buttons.chat))
	await frames()
	check(not scene.emotes.visible and lower.open=="chat","and it theirs")
	tap(middle(lower.buttons.chat))
	await frames()
	var row := box(lower.buttons.chat)
	tap(middle(lower.speak))
	await frames()
	var field := box(net.lobby.input)
	check(absf(field.position.y-row.position.y)<4 and absf(field.position.x-row.position.x)<4,"one writes where the buttons were: %s, %s" % [field,row])
	net.lobby.write(false)
	await frames()

func middle(control: Control) -> Vector2:
	return box(control).get_center()

func box(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size)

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
		await clock(200)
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

# A server that has moved on. Nothing is fetched on a phone: Apple brings it (updates.gd).
func newer():
	var mine: String = net.Protocol.version()
	var says := func(): return net.gate.stack.find_children("*","Label",true,false).map(func(l): return l.text)+net.gate.stack.find_children("*","Button",true,false).map(func(b): return b.text)
	check(net.asks() and not net.Updates.can(),"it asks, and fetches nothing")
	net.updates.meet("99.0.0")
	check(net.updates.state=="store" and net.gate.screen=="update" and "Open TestFlight" in says.call(),"it says where the new one is: %s" % [says.call()])
	var android: Dictionary = net.gate.shop_of("Android")
	check(android.name=="Google Play" and android.link.ends_with("id=org.mmoconcept.kettlewick"),"and on Android in Google Play: %s" % [android])
	net.updates.meet(mine)
	check(net.updates.state=="same" and "Open TestFlight" not in says.call(),"but not for one that isn't out: %s" % [says.call()])
	net.updates.meet("0.1.0")
	check(net.updates.state=="older","nor where the server is behind")
	net.updates.stop()
	net.gate.show_login()
	await frames()
