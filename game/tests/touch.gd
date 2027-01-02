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
const Tools = preload("res://tools.gd")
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

# By the clock that touch.gd goes by. A timer runs ahead of it on a slow machine.
func wait(ms: int):
	var until := Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<until:
		await process_frame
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

# The bow from their satchel, in both hands or back in it.
func arm(on: bool):
	if on!=scene.fight.archery.bow:
		scene.toggle_tool(Tools.BOW)
	scene.refresh()
	check(scene.fight.archery.bow==on,"the bow is %s" % ("in hand" if on else "put away"))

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
	await the_stick()
	await from_above()
	await alone()
	await the_bow()
	await the_bow_by_stick()
	await both()
	await buttons()
	await windows()
	await people()
	await working()
	await fishing()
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
	# Whatever anybody says to them, in all they have to say.
	var keys := RegEx.create_from_string("[Cc]ursor|[Rr]ight (mouse )?button|or Space|[Pp]ress [A-Z]\\b|\\bQ\\b|\\bEsc\\b|trackpad")
	var heard := 0
	for file in ["residents","voices","teachers","classes","maps","hints","services"]:
		if FileAccess.file_exists("res://data/%s.json" % file):
			for line in spoken(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))):
				heard += 1
				check(keys.search(Touch.plain(line))==null,"%s.json names a key or the cursor: %s" % [file,Touch.plain(line)])
	for line in Fishing.WORDS.values()+[Tools.line(Tools.PRACTICE,true),Tools.line(Fishing.ROD,true)]:
		check(keys.search(Touch.plain(line))==null,"nor does this: %s" % Touch.plain(line))
	check(heard>1000,"all of them were read: %d" % heard)
	check(Touch.lift(500,400)==114 and Touch.lift(300,400)==0,"lifted clear of the keyboard, and no further")

# Every text in there, however deep.
func spoken(from) -> Array:
	if from is String:
		return [from]
	return (from.values() if from is Dictionary else from if from is Array else []).reduce(func(all,one): return all+spoken(one),[])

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

# A thumb put down there and pushed that far, in throws of the stick (creator, 31 December).
func push(at: Vector2,way: Vector2,which:=0) -> Vector2:
	var to: Vector2 = at+way*touch.throw_()
	finger(at,true,which)
	slide(at,to,which)
	return to

# Which way the stick sends them, as it looks on the screen.
func seen_way() -> Vector2:
	var way: Vector2 = scene.wanted().normalized()
	var feet: Vector3 = scene.hero.position
	return (scene.camera.unproject_position(feet+Vector3(way.x,0,-way.y))-scene.camera.unproject_position(feet)).normalized()

func the_stick():
	await still()
	var at := ground()
	tap(at)
	check(not scene.following,"a tap on the ground is no step")
	finger(at,true)
	await wait(Touch.TAP+60)
	check(not scene.following and scene.wanted()==Vector2.ZERO,"neither is a thumb that only rests there")
	slide(at,at+Vector2(Touch.SLIP-4,0))
	check(not scene.following,"or trembles")
	for i in 8:
		var way := Vector2.from_angle(i*TAU/8)
		slide(at,at+way*touch.throw_())
		check(scene.following and is_equal_approx(scene.wanted().length(),1),"pushed to its edge, they run as fast as they can: %.2f" % scene.wanted().length())
		check(seen_way().dot(way)>.995,"%s on the screen is that way for them: %s" % [way,seen_way()])
	var slow := -1.0
	for far in [.05,.3,.5,.7,.9]:
		slide(at,at+Vector2(touch.throw_()*far,0))
		check(scene.wanted().length()>slow or far==.05,"the farther the faster: %.2f at %.2f" % [scene.wanted().length(),far])
		slow = scene.wanted().length()
	slide(at,at)
	check(scene.following and scene.wanted()==Vector2.ZERO,"back in the middle they stop short")
	# Too far, and its middle comes along.
	var far := at+Vector2(touch.throw_()*2.5,0)
	slide(at,far)
	check(is_equal_approx(far.x-touch.fingers[0].from.x,touch.throw_()),"a thumb that goes too far takes it along")
	slide(far,far-Vector2(touch.throw_()*1.5,0))
	check(scene.wanted().x<0 and seen_way().x<-.99,"so that a small push back turns them round: %s" % scene.wanted())
	finger(far,false)
	check(not scene.following,"lifted, they coast")
	await still()
	# Anywhere else it is the same stick.
	var there := push(at+Vector2(-60,30),Vector2(0,-1))
	check(seen_way().y<-.99,"wherever it is put down")
	# Stopped by something else, they stay so until the thumb goes on.
	scene.stop()
	await frames(3)
	check(not scene.following,"stopped meanwhile, nobody sets off again")
	slide(there,there+Vector2(-40,0))
	check(scene.following and seen_way().x<-.99,"until the thumb goes somewhere, from where it is")
	finger(there,false)
	check(not scene.following,"and lifted they stand")
	# A phone call takes the finger away without a word.
	push(at,Vector2(1,0))
	touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(3)
	check(not scene.following,"nobody runs on without a thumb")
	await still()

# Seen from high up, along flatter ground and from another side (vista.gd).
func from_above():
	var before: Vector2 = scene.motion.point
	var at := ground()
	for view in [0,1]:
		scene.set_view(view)
		for lift in [0.0,1.0]:
			scene.vista.lift = lift
			scene.camera.rotation_degrees.x = -scene.motion.PITCH*(1-lift*.45)
			for i in 8:
				var way := Vector2.from_angle(i*TAU/8+.2)
				push(at,way)
				check(seen_way().dot(way)>.99,"view %d, lifted %.0f: %s is %s" % [view,lift,way,seen_way()])
				await still()
	scene.vista.lift = 0
	scene.set_view(0)
	scene.motion.point = before
	scene.sync_view()
	await still()

# With everything hidden there is no key to bring it back (coast.gd survey).
func alone():
	scene.survey(true)
	await frames()
	tap(ground())
	check(not scene.surveying and scene.dock.visible and not scene.following,"a tap brings everything back, and does no more")
	await still()

# One finger to run, a second to shoot (creator, 31 December).
func the_bow():
	scene.book.bag[Tools.PRACTICE] = 1
	arm(true)
	var bow = scene.fight.archery
	var her: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3.UP*.85)
	var ways := 0
	for way in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(.7,-.7)]:
		var thumb: Vector2 = root.get_visible_rect().size*Vector2(.2,.6)
		var mark: Vector2 = her+way*Vector2(170,110)
		if touch.covered(thumb) or touch.covered(mark):
			continue
		ways += 1
		var arrows: int = bow.arrows
		var to := push(thumb,-way)
		await wait(Touch.TOGETHER+60)
		var going: Vector2 = scene.wanted()
		check(scene.following and is_equal_approx(going.length(),1),"the thumb runs")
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
		await wait(Touch.TAP)    # what was drawn here in no time takes longer than a tap
		finger(mark,false,1)
		check(not bow.aiming and bow.arrows==arrows-1,"lifted, it is loosed")
		check(scene.following and scene.wanted().is_equal_approx(going),"and she runs on as the thumb says")
		finger(to,false)
		await still()
	check(ways>=3,"tried %d ways" % ways)
	# Nobody shoots farther for having a finger. The thumb only rests.
	var rest: Vector2 = root.get_visible_rect().size*Vector2(.25,.75)
	finger(rest,true)
	await wait(Touch.TOGETHER+60)
	finger(Vector2(root.get_visible_rect().size.x*.03,her.y),true,1)
	for i in 200:
		scene._physics_process(1./60)
	check(bow.aiming and absf(bow.reach()-Bow.FARTHEST)<.05,"at the edge of the screen it goes as far as it goes: %.2f m" % bow.reach())
	bow.lower()
	finger(her,false,1)
	finger(rest,false)
	await still()
	# Both hands at once, far apart, are no zoom while there is a bow.
	var zoom: float = scene.zoom
	finger(rest,true)
	finger(root.get_visible_rect().size*Vector2(.7,.5),true,1)
	check(bow.aiming and touch.busy(["pair"])<0,"a thumb and a finger put down as one still aim")
	bow.lower()
	finger(rest,false,1)
	finger(rest,false)
	check(scene.zoom==zoom,"and nothing comes nearer")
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
		finger(rest,true)
		await wait(Touch.TOGETHER+60)
		finger(to,true,1)
		check(bow.aiming and not scene.following,"aimed standing still, with a thumb that only rests")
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
		finger(rest,false)
		await still()
	arm(false)
	await still()
	check(scene.dock.spare==[],"put away, nothing is counted")

# The same with a stick for the second finger, so that it hides nothing (docs/ios.md).
func the_bow_by_stick():
	arm(true)
	touch.apart = true
	var bow = scene.fight.archery
	var room := root.get_visible_rect().size
	var thumb := room*Vector2(.2,.6)
	var other := room*Vector2(.78,.5)
	var reach: float = touch.throw_(Touch.DRAW)
	check(not touch.covered(thumb) and not touch.covered(other),"room for two thumbs")
	var feet: Vector2 = scene.camera.unproject_position(scene.hero.position)
	for i in 8:
		var way := Vector2.from_angle(i*TAU/8)
		var arrows: int = bow.arrows
		bow.fill()
		arrows = bow.arrows
		scene.fight.player.balance = 100.0
		var to := push(thumb,Vector2(1,0))
		await wait(Touch.TOGETHER+60)
		var going: Vector2 = scene.wanted()
		finger(other,true,1)
		check(bow.aiming,"the other thumb aims")
		scene._physics_process(1./60)
		check(bow.reach()==0,"at nothing, until it goes somewhere")
		var fars := []
		for part in [.35,.7,1.0]:
			slide(other,other+way*reach*part,1)
			for n in 110:
				scene._physics_process(1./60)
			fars.append(bow.reach())
			var end: Vector2 = scene.fight.player.facing*bow.reach()
			var lands: Vector2 = scene.camera.unproject_position(scene.hero.position+Vector3(end.x,0,-end.y))-feet
			check(lands.normalized().dot(way)>.985,"%s goes %s on the screen" % [way,lands.normalized()])
		check(fars[0]>=Bow.NEAREST and fars[0]<fars[1]-1 and fars[1]<fars[2]-1 and absf(fars[2]-Bow.FARTHEST)<.05,"the farther the farther, and no farther than it goes: %s" % [fars])
		finger(other+way*reach,false,1)
		check(not bow.aiming and bow.arrows==arrows-1,"lifted, it is loosed")
		check(scene.following and scene.wanted().is_equal_approx(going),"and she runs on")
		finger(to,false)
		await still()
	# Past its edge the middle comes along, and back in it nothing flies.
	var left: int = bow.arrows
	finger(thumb,true)
	await wait(Touch.TOGETHER+60)
	finger(other,true,1)
	slide(other,other-Vector2(reach*2,0),1)
	check(is_equal_approx(touch.fingers[1].from.x-touch.fingers[1].at.x,reach),"a thumb that goes too far takes it along")
	for n in 110:
		scene._physics_process(1./60)
	slide(other-Vector2(reach*2,0),other-Vector2(reach,0),1)
	scene._physics_process(1./60)
	finger(other-Vector2(reach,0),false,1)
	check(not bow.aiming and bow.arrows==left,"back in the middle, no arrow is spent")
	finger(thumb,false)
	touch.apart = false
	arm(false)
	await still()

func both():
	var at := ground()
	var to := push(at,Vector2(1,0))
	await wait(Touch.TOGETHER+60)
	var going: Vector2 = scene.wanted()
	var there: Vector2 = scene.bar.get_global_transform_with_canvas()*scene.bar.spot(1).get_center()
	check(touch.covered(there),"the bar is there")
	tap(there,1)
	check(scene.book.worn.Left or scene.book.worn.Right,"the other hand takes out a torch")
	check(scene.following and scene.wanted()==going,"while the thumb runs on, the same way")
	tap(there,1)
	tap(at+Vector2(0,90),1)
	check(scene.following and scene.wanted()==going,"a tap on the ground changes nothing")
	finger(to,false)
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
	# Android's way back: it closes what is open, and never the game.
	check(not quit_on_go_back,"the way back doesn't close the game")
	scene.touch.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(not scene.system.visible,"it closes the window that is open")
	scene.touch.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(scene.system.visible,"and with nothing open it leads to the System window, as Esc does")
	scene.system.hide()
	await still()

func windows():
	for page in ["satchel","keys","ledger","map","character","abilities"]:
		scene.open_page(page)
		await frames(3)
		check(scene.windows.opened.size()==1 and scene.windows.showing(page) and touch.covers(),"%s is open, and nothing else" % page)
		var it := box(scene.windows.opened[0])
		check(root.get_visible_rect().encloses(it),"%s fits: %s" % [page,it])
		scene.update_actions(1./60)
		check(not scene.action.visible,"no button over it")
		check(not scene.dock.visible or scene.dock.modulate.a==0,"in the place of the buttons")
		check(scene.bar.visible==scene.bar.arranging(),"the bar only where it can be arranged")
		var beside := Vector2(it.position.x*.5,root.get_visible_rect().size.y*.6)
		tap(beside)
		check(not scene.windows.any() and not scene.following,"a tap beside %s closes it, and does no more" % page)
		await frames()
	scene.open_page("system")
	await frames(3)
	check(root.get_visible_rect().encloses(box(scene.system)),"System fits: %s" % box(scene.system))
	for page in ["keys","graphics"]:
		scene.system.page = page
		scene.system.queue_redraw()
		await frames(3)
	scene.system.hide()
	# One after another, never two.
	scene.open_page("satchel")
	scene.open_page("map")
	await frames(3)
	check(scene.windows.opened==[scene.windows.chart],"the map takes the satchel's place")
	check(scene.windows.chart.edges(Vector2(2,200))==Vector2i.ZERO,"it can't be pulled about on a phone")
	# An ability is dragged to the bar.
	scene.open_page("abilities")
	await frames(3)
	var where = scene.windows.skills.sources.find_key("where")
	check(where!=null,"there is something to drag")
	if where:
		var from: Vector2 = scene.windows.skills.get_global_transform_with_canvas()*where.get_center()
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
	scene.windows.close()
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
	# A thumb there is a stick like any other, and on the run another finger speaks.
	push(there,Vector2(-1,0))
	check(scene.following and not scene.talk.visible,"pushed, one runs past them")
	await wait(Touch.TOGETHER+60)
	tap(there,1)
	await frames(3)
	check(scene.talk.visible and not scene.following,"a tap with the other hand stops, and speaks to them")
	finger(there,false)
	scene.talk.hide()
	# With a bow in hand as well, and no arrow flies at them.
	arm(true)
	var bow = scene.fight.archery
	var arrows: int = bow.arrows
	push(there+Vector2(-200,60),Vector2(-1,0))
	await wait(Touch.TOGETHER+60)
	finger(there,true,1)
	check(bow.aiming,"with a bow another finger aims")
	finger(there,false,1)
	check(scene.talk.visible and not bow.aiming and bow.arrows==arrows,"but a tap speaks to them, and shoots at nobody")
	finger(there,false)
	scene.talk.hide()
	arm(false)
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

# A fish is hooked by holding still on oneself (making/fishing.gd), and then followed.
func fishing():
	var go := func(count: int):
		for i in count:
			scene._physics_process(1./60)
	scene.visit("west_water")
	scene.motion.point = Vector2(1315,3944)
	scene.clock.hour = 12.0
	if not scene.book.owns(Fishing.ROD):
		scene.book.add(Fishing.ROD)
	go.call(60)
	await frames(3)
	scene.interact()
	go.call(30)
	check(scene.stage.at_it,"at the water")
	var w = scene.making.works.west_water
	var line = w.lines.values()[0]
	var fish = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
	fish.arrive(scene.motion.point+Vector2(-8,0),scene.motion.point+Vector2(-8,0))
	line.to = fish.spot
	w.splash(line)
	line.fish = fish
	fish.state = fish.TAKING
	line.wait = 0
	line.left = 0
	# The finger that pointed at the water is long gone, and what it said still counts.
	tap(root.get_visible_rect().size*.5+Vector2(-200,20))
	go.call(30)
	check(line.open>0 and line.ring==0,"a bite, and nobody is holding still yet: %.2f" % line.ring)
	var her: Vector2 = root.get_visible_rect().size*.5
	check(not touch.covered(her),"nothing lies over the traveller")
	finger(her+Vector2(6,-8),true)
	go.call(40)
	check(line.ring>.5,"a finger held on oneself fills the ring: %.2f" % line.ring)
	go.call(40)
	check(line.phase==Fishing.FIGHT and not scene.following,"and hooks it, without a step")
	finger(her+Vector2(6,-8),false)
	# Any way the fish pulls, the finger can go there.
	for i in 8:
		var way := Vector2.from_angle(i*TAU/8)
		var to: Vector2 = her+way*180
		if touch.covered(to):
			continue
		finger(to,true)
		check(scene.stage.steer(Vector2.ZERO,touch.cursor()-her).length()>.3,"%s can be followed" % way)
		finger(to,false)
	touch.leave_work()
	go.call(10)
	check(not scene.stage.at_it,"and there is a way to stop")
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
		# What happens and the emotes begin where the gauges do, and what is in them beside the camera.
		var lower = scene.hud.tidings
		scene.emotes.put(true)
		await frames(3)
		var tab := box(lower.buttons.log)
		var feel := box(scene.emotes)
		var first: Rect2 = scene.emotes.get_global_transform_with_canvas()*scene.emotes.spot(1)
		check(absf(tab.position.x-gauge.position.x)<2 and absf(feel.position.x-gauge.position.x)<2,"%s: the tabs and the emotes in line with the gauges: %s, %s, %s" % [page[0],tab,feel,gauge])
		check(edge.x==0 or first.position.x>=edge.x-11*pt and tab.end.y<(Touch.points()*.5-63)*pt,"%s: and nothing to press under the camera: %s, %s" % [page[0],first,tab])
		check(room.encloses(feel) and not feel.intersects(box(scene.bar)),"%s: the emotes fit: %s" % [page[0],feel])
		scene.emotes.put(false)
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
	for control in [scene.windows.traveler,scene.bar,scene.dock,scene.hud.tidings]:
		check(root.get_visible_rect().encloses(box(control)),"all in sight: %s" % box(control))
	scene.windows.close()
