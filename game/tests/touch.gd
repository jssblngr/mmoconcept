# Fingers in place of a mouse and keys (touch.gd, docs/ios.md): what each one does on the
# ground, on buttons and on windows, two at once, and how it is all laid out on a phone.
# Real touches go through the window, as they would on an iPhone.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/touch.gd -- touch
extends SceneTree

const Touch = preload("res://touch.gd")
const Display = preload("res://display.gd")
const Fishing = preload("res://making/fishing.gd")
const Residents = preload("res://residents.gd")
const Earth = preload("res://earth.gd")
const Bow = preload("res://archery.gd")
const PHONE := Vector2i(2556,1179)
const PAD := Vector2i(1366,1024)
var failures := 0
var scene
var touch
var magnified := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "touch" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func frames(n:=2):
	for i in n:
		await process_frame

func wait(ms: int):
	await create_timer(ms/1000.0).timeout
	await frames()

func finger(at: Vector2,on: bool,which:=0,twice:=false):
	var event := InputEventScreenTouch.new()
	event.index = which
	event.position = at
	event.pressed = on
	event.double_tap = twice
	root.push_input(event,true)

func slide(from: Vector2,to: Vector2,which:=0):
	var event := InputEventScreenDrag.new()
	event.index = which
	event.position = to
	event.relative = to-from
	root.push_input(event,true)

func tap(at: Vector2,which:=0):
	finger(at,true,which)
	finger(at,false,which)

func middle(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas()*(control.size*.5)

# In the picture, whatever is scaled.
func box(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size)

# A spot with nothing on it and nobody near.
func ground() -> Vector2:
	var room := root.get_visible_rect().size
	for at in [Vector2(.7,.45),Vector2(.65,.6),Vector2(.35,.6),Vector2(.6,.3)]:
		if not touch.covered(at*room) and not touch.on_self(at*room):
			return at*room
	check(false,"somewhere to put a finger")
	return room*.5

func still():
	for i in touch.fingers.keys():
		finger(touch.fingers[i].at,false,i)
	scene.stop()
	await frames()

func run():
	words()
	await asked()
	root.size = PHONE
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	touch = scene.touch
	check(touch!=null,"there with -- touch")
	await frames(4)
	# Out of anybody's hearing.
	scene.motion.point = Vector2(1315,3944)
	scene.sync_view()
	await frames(4)
	await the_ground()
	await alone()
	await the_traveller()
	await the_bow()
	await both()
	await buttons()
	await windows()
	await people()
	await working()
	await falling()
	await layout()
	scene.queue_free()
	await create_timer(.5).timeout
	print("Touch failures ",failures)
	quit(1 if failures else 0)

# No words for keys are left on a screen without any.
func words():
	check(Touch.plain("E    Rest at the font")=="Rest at the font","no E")
	check(Touch.plain(Earth.WORDS.no)!=Earth.WORDS.no and not Touch.plain(Earth.WORDS.no).begins_with("Esc"),"no Esc")
	check(Touch.plain("Resting at the font…")=="Resting at the font…","nothing else is taken away")
	check(Touch.plain("E    Cast"+Touch.CHANGE+"Bread")=="Cast","what Q does has a button of its own")
	check("Click" not in Touch.plain("Click to steer or coast"),"nobody clicks")
	check(Touch.lift(500,400)==114 and Touch.lift(300,400)==0,"lifted clear of the keyboard, and no further")

# How to play, asked as the game opens (client/way.gd). Nothing is running yet that knows of
# fingers, so there Godot makes clicks of them by itself.
func asked():
	root.size = PHONE
	for alone in [false,true]:
		var way = load("res://client/way.gd").new()
		var told := [false]
		way.chosen.connect(func(): told[0] = true)
		root.add_child(way)
		await frames(3)
		var buttons: Array = way.find_children("*","Button",true,false)
		check(buttons.size()==2,"two ways to play")
		var button: Button = buttons[0 if alone else 1]
		check(root.get_visible_rect().encloses(box(button)) and box(button).size.y>=80,"%s is large enough" % button.text)
		for on in [true,false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = middle(button)
			click.global_position = click.position
			click.pressed = on
			root.push_input(click,true)
		check(told[0] and Touch.alone==alone,"%s is taken" % button.text)
		way.free()
	Touch.alone = false

func the_ground():
	await still()
	var at := ground()
	tap(at)
	check(scene.following,"a tap sets off")
	check(touch.cursor()==at,"that way")
	tap(at+Vector2(40,0))
	check(not scene.following,"and another stops")
	finger(at,true)
	check(scene.following,"a finger held runs from the first moment")
	slide(at,at+Vector2(60,20))
	check(touch.cursor()==at+Vector2(60,20),"toward wherever it is")
	await wait(Touch.TAP+40)
	finger(at+Vector2(60,20),false)
	check(not scene.following,"lifted, they stand again")
	scene.steer(true)
	finger(at,true)
	await wait(Touch.TAP+40)
	finger(at,false)
	check(scene.following,"whoever ran on goes on running")
	await still()
	finger(at,true)
	scene.stop()
	await wait(Touch.TAP+40)
	finger(at,false)
	check(not scene.following,"stopped meanwhile, nobody sets off again")
	# Which way a thumb goes, wherever it is.
	touch.thumb = true
	finger(at,true)
	check(not scene.following,"a thumb has to go somewhere first")
	slide(at,at+Vector2(-40,0))
	var room := root.get_visible_rect().size
	check(scene.following and touch.cursor().x<room.x*.5 and is_equal_approx(touch.cursor().y,room.y*.5),"to the left is to the left")
	finger(at+Vector2(-40,0),false)
	touch.thumb = false
	await still()

# With everything hidden there is no key to bring it back (coast.gd survey).
func alone():
	scene.survey(true)
	await frames()
	tap(ground())
	check(not scene.surveying and scene.dock.visible and not scene.following,"a tap brings everything back, and does no more")
	await still()

func the_traveller():
	var her: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85)
	check(touch.on_self(her),"she is where she seems to be")
	finger(her,true)
	await wait(Touch.TAP+60)
	check(not scene.following,"a finger resting on her is no way to run")
	slide(her,her+Vector2(-160,0))
	check(scene.following,"until it goes somewhere")
	finger(her+Vector2(-160,0),false)
	check(not scene.following,"and lifted she stands")
	await still()

# One finger to run, a second to shoot (creator, 31 December).
func the_bow():
	scene.book.visits.append(scene.fight.archery.LOAN)
	scene.book.take_bow(true)
	scene.refresh()
	var bow = scene.fight.archery
	var her: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85)
	var ways := 0
	for way in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(.7,-.7)]:
		var run_to: Vector2 = her-way*190
		var mark: Vector2 = her+way*Vector2(170,110)
		if touch.covered(run_to) or touch.covered(mark):
			continue
		ways += 1
		var arrows: int = bow.arrows
		finger(run_to,true)
		await wait(Touch.TOGETHER+60)
		check(scene.following and touch.cursor()==run_to,"the first finger runs")
		finger(mark,true,1)
		check(bow.aiming and touch.cursor()==mark,"the second one aims, in place of the first")
		scene.motion.velocity = Vector2.ZERO
		for i in 100:
			scene._physics_process(1./60)
		check(bow.nocked(),"drawn, %.1f m" % bow.reach())
		# Where the arrow lands, on the screen.
		var before: Vector2 = scene.motion.point
		var far: float = bow.reach()
		var end: Vector2 = before+scene.fight.player.facing*far
		var lands: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3(end.x-before.x,0,-(end.y-before.y)))
		check(far<Bow.FARTHEST-.1 and lands.distance_to(mark)<8,"%s: %.1f m, lands %.0f from the finger" % [way,far,lands.distance_to(mark)])
		slide(mark,her+way*Vector2(110,75),1)
		scene._physics_process(1./60)
		check(bow.reach()<far,"nearer to her is a shorter shot")
		slide(her+way*Vector2(110,75),mark,1)
		scene._physics_process(1./60)
		finger(mark,false,1)
		check(not bow.aiming and bow.arrows==arrows-1,"lifted, it is loosed")
		check(scene.following and touch.cursor()==run_to,"and she runs on after the first")
		finger(run_to,false)
		await still()
	check(ways>=3,"tried %d ways" % ways)
	# Nobody shoots farther for having a finger.
	finger(her,true)
	await wait(Touch.TOGETHER+60)
	finger(Vector2(root.get_visible_rect().size.x*.03,her.y),true,1)
	for i in 200:
		scene._physics_process(1./60)
	check(bow.aiming and absf(bow.reach()-Bow.FARTHEST)<.05,"at the edge of the screen it goes as far as it goes: %.2f m" % bow.reach())
	bow.lower()
	finger(her,false,1)
	finger(her,false)
	await still()
	# How many are left, under the satchel.
	await frames()
	check(scene.dock.spare==["arrow",bow.arrows],"counted: %s" % [scene.dock.spare])
	var tag: Rect2 = scene.dock.get_global_transform_with_canvas()*scene.dock.counter()
	var bag: Rect2 = scene.dock.get_global_transform_with_canvas()*scene.dock.spot(scene.dock.pages().find("satchel"))
	check(tag.position.y>=bag.end.y and is_equal_approx(tag.get_center().x,bag.get_center().x),"right under it: %s, %s" % [tag,bag])
	check(not touch.covered(tag.get_center()),"and in nobody's way")
	# Second thoughts: back at the traveller nothing flies, and neither does it for a call.
	for end in ["back","call"]:
		var arrows: int = bow.arrows
		var to := her+Vector2(-170,40)
		finger(her,true)
		await wait(Touch.TOGETHER+60)
		finger(to,true,1)
		check(bow.aiming and not scene.following,"aimed standing still, with the first finger on her")
		for i in 60:
			scene._physics_process(1./60)
		if end=="back":
			slide(to,her+Vector2(4,0),1)
			for i in 2:
				scene._physics_process(1./60)
			finger(her+Vector2(4,0),false,1)
		else:
			var gone := InputEventScreenTouch.new()
			gone.index = 1
			gone.position = to
			gone.canceled = true
			root.push_input(gone,true)
		check(not bow.aiming and bow.arrows==arrows,"%s: no arrow is spent" % end)
		finger(her,false)
		await still()
	scene.book.take_bow(false)
	scene.refresh()
	await still()
	check(scene.dock.spare==[],"put away, nothing is counted")

func both():
	var at := ground()
	finger(at,true)
	await wait(Touch.TOGETHER+60)
	var there: Vector2 = scene.bar.get_global_transform_with_canvas()*scene.bar.spot(1).get_center()
	check(touch.covered(there),"the bar is there")
	tap(there,1)
	check(scene.book.worn.Left or scene.book.worn.Right,"the other hand takes out a torch")
	check(scene.following and touch.cursor()==at,"while the first runs on, the same way")
	tap(there,1)
	finger(at,false)
	await still()
	var zoom: float = scene.zoom
	finger(at,true)
	finger(at+Vector2(0,80),true,1)
	check(not scene.following,"two together are no way to run")
	slide(at+Vector2(0,80),at+Vector2(0,160),1)
	check(is_equal_approx(scene.zoom,zoom*.5) or scene.zoom<zoom,"spread, they bring it nearer")
	finger(at,false)
	finger(at+Vector2(0,160),false,1)
	check(not scene.following and touch.fingers.is_empty(),"and lifting them does nothing more")
	scene.zoom = zoom
	await still()

func buttons():
	# The button for E, through the window.
	var pressed := [0]
	var count := func(): pressed[0] += 1
	scene.action.pressed.connect(count)
	scene.say("E    Something")
	scene.action.show()
	await frames()
	check(scene.action.text=="Something","the button says no key")
	tap(middle(scene.action))
	check(pressed[0]==1,"pressed once by a tap")
	check(not scene.following,"without a step")
	scene.action.pressed.disconnect(count)
	var gear: Vector2 = scene.dock.get_global_transform_with_canvas()*scene.dock.spot(scene.dock.pages().size()-1).get_center()
	tap(gear)
	await frames()
	check(scene.system.visible,"the cog opens the System window")
	scene.system.hide()
	await still()

func windows():
	for page in ["satchel","ledger","map","character","abilities"]:
		scene.open_page(page)
		await frames(3)
		check(scene.panel.visible and touch.covers(),"%s is open" % page)
		var it := box(scene.panel)
		check(root.get_visible_rect().encloses(it),"%s fits: %s" % [page,it])
		scene.update_actions(1./60)
		check(not scene.action.visible,"no button over it")
		check(not scene.dock.visible or scene.dock.modulate.a==0,"in the place of the buttons")
		check(scene.bar.visible==scene.bar.arranging(),"the bar only where it can be arranged")
		var beside := Vector2(it.position.x*.5,root.get_visible_rect().size.y*.6)
		tap(beside)
		check(not scene.panel.visible and not scene.following,"a tap beside %s closes it, and does no more" % page)
		await frames()
	scene.open_page("system")
	await frames(3)
	check(root.get_visible_rect().encloses(box(scene.system)),"System fits: %s" % box(scene.system))
	for page in ["keys","graphics"]:
		scene.system.page = page
		scene.system.queue_redraw()
		await frames(3)
	scene.system.hide()
	# An ability is dragged to the bar.
	scene.open_page("abilities")
	await frames(3)
	var where = scene.panel.sources.find_key("where")
	check(where!=null,"there is something to drag")
	if where:
		var from: Vector2 = scene.panel.get_global_transform_with_canvas()*where.get_center()
		var to: Vector2 = scene.bar.get_global_transform_with_canvas()*scene.bar.spot(5).get_center()
		finger(from,true)
		slide(from,from+Vector2(30,0))
		await frames(1)
		check(root.gui_is_dragging(),"a finger drags it")
		slide(from+Vector2(30,0),to)
		await frames(1)
		finger(to,false)
		await frames()
		check(not root.gui_is_dragging(),"and lets go of it")
		if DisplayServer.get_name()!="headless":
			check(scene.bar.layout[5]=="where","on the bar: %s" % [scene.bar.layout])
	scene.panel.toggle()
	await still()

func people():
	var before: Vector2 = scene.motion.point
	var id := "fletcher"
	scene.motion.point = Residents.PEOPLE[id].place+Vector2(0,-2.2)
	scene.sync_view()
	await frames(4)
	check(scene.nearby_resident()==id,"beside the fletcher: %s" % scene.nearby_resident())
	var there: Vector2 = scene.camera.unproject_position(scene.neighbors.somebody(id).position+Vector3.UP)
	check(not touch.covered(there),"in plain sight")
	finger(there,true)
	check(not scene.following,"a finger on somebody takes no step")
	finger(there,false)
	await frames()
	check(scene.talk.visible and not scene.following,"and lifted at once, it speaks to them")
	check(root.get_visible_rect().encloses(box(scene.talk)),"the conversation fits: %s" % box(scene.talk))
	check(not scene.bar.visible and scene.dock.modulate.a==0,"with nothing in its way")
	var clear := Vector2(root.get_visible_rect().size.x*.3,root.get_visible_rect().size.y*.55)
	check(not touch.covered(clear),"there is ground beside it")
	tap(clear)
	check(not scene.talk.visible and not scene.following,"a tap beside it ends it")
	# Held down, it is ground like any other.
	finger(there,true)
	await wait(Touch.TAP+60)
	check(scene.following and not scene.talk.visible,"held, one runs past them")
	finger(there,false)
	scene.motion.point = before
	scene.sync_view()
	await still()

func working():
	scene.stage.at_it = true
	scene.stage.words = "Cast"+Touch.CHANGE+"Bread"
	check(touch.others().map(func(o): return o[0])==["Stop","Change bait"],"at the water there is a way to stop, and to change bait")
	check(Touch.CHANGE in FileAccess.get_file_as_string("res://making/fishing.gd"),"written there as it is looked for here")
	scene.update_actions(1./60)
	check(scene.action.visible and scene.action.text=="Cast","and the button says no more than what it does: %s" % scene.action.text)
	var at := ground()
	finger(at,true)
	check(not scene.following and touch.cursor()==at,"a finger only points")
	slide(at,at+Vector2(30,0))
	check(touch.cursor()==at+Vector2(30,0),"and goes on pointing")
	finger(at+Vector2(30,0),false)
	check(not scene.following,"without a step")
	scene.stage.at_it = false
	scene.stage.words = ""
	await still()

func falling():
	check(touch.others().is_empty(),"nothing more to press on two feet")
	scene.fight.player.health = 0
	scene.drift.down = 100.0
	check(touch.others().size()==1,"fallen, there is a way to rise")
	check(not "Space" in str(touch.others()),"and it names no key")
	scene.fight.player.health = scene.fight.player.vitality
	scene.drift.end()
	await still()

func layout():
	for page in [["a phone",PHONE,393],["a large phone",Vector2i(2868,1320),440],["a small phone",Vector2i(1334,750),375]]:
		Touch.high = page[2]
		root.size = page[1]
		touch.arrange()
		await frames(4)
		var room := root.get_visible_rect()
		var edge: Vector4 = touch.insets()
		var clear := Rect2(edge.x*.4,0,room.size.x-(edge.x+edge.z)*.4,room.size.y)
		scene.say("E    Pick up the thing that lies here")
		scene.action.show()
		await frames(3)
		for control in [scene.bar,scene.action,scene.dock]:
			check(clear.encloses(box(control)),"%s: %s is clear of the corners: %s in %s" % [page[0],control.name,box(control),clear])
		check(not box(scene.bar).intersects(box(scene.action)),"%s: the button and the bar apart" % page[0])
		# The gauges, in the corner.
		var gauge: Rect2 = scene.hud.get_global_transform_with_canvas()*Rect2(Vector2(20,20)+scene.hud.corner,Vector2(248,63))
		var pt := room.size.y/Touch.points()
		check(room.encloses(gauge) and gauge.position.x<=25*pt and gauge.position.y<=11*pt,"%s: the gauges are in the corner: %s" % [page[0],gauge])
		check(edge.x==0 or Vector2(55,55).distance_to(gauge.position/pt)<57,"%s: and clear of its round" % page[0])
		# Whoever walks with them, with four orders (orders.gd).
		scene.orders.followers = [["Thorn~Mara","Thorn","free",0.0,0.0,["free","close","wait","lead"],-1.0,1.0]]
		var button := box(scene.action)
		scene.orders.show()
		touch.hold_low()
		var row := box(scene.orders)
		var one: Rect2 = scene.orders.get_global_transform_with_canvas()*scene.orders.spot(3)
		check(scene.orders.known().size()==4 and room.encloses(row) and row.grow(-1).encloses(one),"%s: the row of orders is there: %s" % [page[0],row])
		for control in [scene.bar,scene.action,scene.dock]:
			check(not row.intersects(box(control)),"%s: and in nobody's way: %s" % [page[0],box(control)])
		check(box(scene.action)==button,"%s: the button stays where it was" % page[0])
		var her: Vector2 = scene.camera.unproject_position(scene.hero.position)
		check(button.position.y>her.y,"%s: below the traveller" % page[0])
		print("  %s: an order %.0f points" % [page[0],one.size.y/pt])
		scene.orders.followers = []
		scene.orders.hide()
		var high: float = scene.bar.spot(0).size.y*scene.bar.get_global_transform_with_canvas().get_scale().y*Touch.points()/room.size.y
		check(high>=40,"%s: large enough for a finger: %.0f points" % [page[0],high])
		print("  %s: things %.2f, windows %.2f, a place on the bar %.0f points" % [page[0],touch.large,touch.wide,high])
	Touch.high = 1024
	root.size = PAD
	touch.arrange()
	await frames(4)
	check(touch.large==1 and touch.wide==1,"on an iPad everything stays as large as on a Mac")
	scene.open_page("satchel")
	await frames(3)
	check(not touch.covers() and scene.bar.visible,"with room for a window and the rest")
	for control in [scene.panel,scene.bar,scene.dock]:
		check(root.get_visible_rect().encloses(box(control)),"all in sight: %s" % box(control))
	scene.panel.toggle()
