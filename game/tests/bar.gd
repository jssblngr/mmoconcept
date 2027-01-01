# The bar on the keys 1 to 6 and the Abilities page: which hand things
# go to, what a press takes away, arranging it by key and by mouse, and what is
# remembered. Real events go through the window, as in play.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/bar.gd
# With a real pointer, for the dropping: xvfb-run -a godot --audio-driver Dummy -s tests/bar.gd
extends SceneTree

const Bar = preload("res://bar.gd")
const Deeds = preload("res://abilities.gd")
const Profile = preload("res://client/profile.gd")
var failures := 0
var scene
var bar
var book

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(code: int,shift:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.shift_pressed = shift
	root.push_input(event)

func frames(n:=2):
	for i in n:
		await process_frame

func point(at: Vector2,held:=false):
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = Vector2(12,0)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(event)

func button(at: Vector2,pressed: bool,which:=MOUSE_BUTTON_LEFT):
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = pressed
	event.position = at
	event.global_position = at
	root.push_input(event)

func click(at: Vector2):
	point(at)
	button(at,true)
	button(at,false)

# Where something is dropped is read from the real pointer, never from the
# event. With a display (xvfb-run) that is moved there. Headless there is none,
# so what is dropped on the bar is handed to it here.
func drag(from: Vector2,to: Vector2):
	point(from)
	button(from,true)
	point(from+Vector2(20,0),true)
	await frames(1)
	check(root.gui_is_dragging()==bar.arranging(),"dragging only while arranging")
	if DisplayServer.get_name()=="headless":
		var data = root.gui_get_drag_data()
		var local: Vector2 = to-bar.global_position
		if data and bar._has_point(local):
			check(bar._can_drop_data(local,data),"taken")
			bar._drop_data(local,data)
			bar.dragged = -1
	else:
		Input.warp_mouse(to)
		await create_timer(.1).timeout
	point(to,true)
	await frames(1)
	button(to,false)
	await frames()

func slot(n: int) -> Vector2:
	return bar.global_position+bar.spot(n-1).get_center()

func source(id: String) -> Vector2:
	return scene.windows.skills.global_position+scene.windows.skills.sources.find_key(id).get_center()

# What is in the hands, left then right.
func hands() -> String:
	if scene.fight.archery.bow:
		return "bow"
	return ("torch" if book.worn.Left else "stone" if book.stone else "-")+" "+("torch" if book.worn.Right else "sword")

func bare(profession:="Fighter"):
	if scene.fight.archery.bow:
		scene.toggle_bow()
	book.hold(book.TORCH,"")
	book.profession = profession
	book.stone = false
	scene.refresh()

func run():
	root.size = Vector2i(1280,720)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	bar = scene.bar
	book = scene.book
	await frames()
	await who_has_what()
	which_hand()
	await while_busy()
	await arranged()
	await by_mouse()
	remembered()
	scene.queue_free()
	await create_timer(.3).timeout
	print("Bar failures ",failures)
	quit(1 if failures else 0)

func who_has_what():
	check(bar.visible and bar.layout==Bar.FIRST,"there from the start")
	bare("Traveller")
	check(Deeds.listed(scene,"hands")==["sword","torch"] and Deeds.listed(scene,"deeds")==["where"],"a new traveller has no more than that")
	var before: int = scene.fight.events.size()
	for code in [KEY_3,KEY_4,KEY_5,KEY_6]:
		key(code)
	check(hands()=="- sword" and scene.fight.events.size()==before,"and an empty place says and does nothing")
	bare("Healer")
	check(Deeds.listed(scene,"hands")==["sword","torch","stone"] and "mend" in Deeds.listed(scene,"deeds"),"a Healer has an ember and can mend")
	key(KEY_3)
	check(hands()=="stone sword","and finds it on 3 the same day")
	book.visits.append(scene.fight.archery.LOAN)
	key(KEY_4)
	check(hands()=="bow","as whoever has been lent a bow finds it on 4")
	key(KEY_4)
	check(hands()=="- sword","4 again puts it away")

# From, key, Shift, and what is then in the left hand and the right.
func which_hand():
	for row in [
		["Fighter","",KEY_2,false,"torch sword","a torch goes left, and the sword stays"],
		["Fighter","torch sword",KEY_2,false,"- sword","2 again puts it out"],
		["Fighter","torch sword",KEY_2,true,"- torch","Shift, the other hand"],
		["Fighter","",KEY_2,true,"- torch","Shift from the belt as well"],
		["Fighter","- torch",KEY_1,false,"torch sword","the sword sends it left"],
		["Fighter","torch sword",KEY_1,false,"torch sword","a sword that is out stays out"],
		["Fighter","bow",KEY_1,false,"- sword","the sword puts the bow away"],
		["Fighter","bow",KEY_2,false,"torch sword","so does the torch"],
		["Healer","stone sword",KEY_2,false,"stone torch","an ember keeps the left, so the torch goes right"],
		["Healer","stone torch",KEY_1,false,"stone sword","no hand is left for the torch then"],
		["Healer","stone torch",KEY_3,false,"- torch","3 again stows it"],
		["Healer","torch sword",KEY_3,false,"stone torch","taking it up moves the torch"],
		["Healer","bow",KEY_3,false,"stone sword","straight from the bow to care"],
		["Healer","stone torch",KEY_4,false,"bow","a bow takes both"],
	]:
		bare(row[0])
		match row[1]:
			"torch sword": book.hold(book.TORCH,"Left")
			"- torch": book.hold(book.TORCH,"Right")
			"stone sword": book.show_stone(true)
			"stone torch":
				book.show_stone(true)
				book.hold(book.TORCH,"Right")
			"bow": book.take_bow(true)
		check(row[1]=="" or hands()==row[1],"starts with %s (%s)" % [row[1],hands()])
		key(row[2],row[3])
		check(hands()==row[4],"%s: %s and %s gives %s" % [row[5],row[1],OS.get_keycode_string(row[2]),hands()])
	# One hand and no other.
	bare("Healer")
	book.show_stone(true)
	bar.put("torch:Left",5)
	key(KEY_6)
	check(hands()=="torch sword","a torch for the left takes the left, whatever was there")
	check(Deeds.hand(scene,"torch:Left")=="L" and Deeds.lit(scene,"torch") and not Deeds.lit(scene,"torch:Right"),"and says so")
	key(KEY_6,true)
	check(hands()=="- torch","Shift, the other")
	key(KEY_6)
	key(KEY_6)
	check(hands()=="- sword","and out")
	bar.start_over()

func while_busy():
	bare("Healer")
	scene.fight.player.health = 40
	key(KEY_5)
	check(not scene.fight.care.self_active and "ember" in str(scene.fight.events.back()),"told why it cannot be done")
	key(KEY_3)
	key(KEY_5)
	check(scene.fight.care.self_active,"5 still mends")
	key(KEY_5)
	check(not scene.fight.care.self_active,"and stops")
	# An ember gone dark is held all the same, and mends nobody.
	book.dark = true
	var said: String = Deeds.refusal(scene,"mend")
	key(KEY_5)
	check(not scene.fight.care.self_active and said==str(scene.fight.events.back()) and Deeds.title(scene,"stone")=="Dark ember","a dark ember says so")
	book.dark = false
	# An open page keeps up with what ends by itself, and is otherwise at rest.
	scene.open_page("abilities")
	scene.fight.care.self_active = true
	await frames(3)
	var drawn := [0]
	var count := func(): drawn[0] += 1
	scene.windows.skills.draw.connect(count)
	await frames(3)
	check(drawn[0]==0,"the page rests while nothing changes")
	scene.fight.care.self_active = false
	await frames(3)
	check(drawn[0]>0,"and shows that mending has ended")
	scene.windows.skills.draw.disconnect(count)
	scene.windows.close()
	# The numbers answer whoever is spoken to.
	scene.talk.begin("care",book)
	await frames()
	check(not bar.visible,"away during a conversation")
	key(KEY_1)
	check(hands()=="stone sword","where 1 is an answer")
	scene.talk.hide()
	await frames()
	check(bar.visible,"and back after it")
	scene.fight.player.health = 0
	key(KEY_2)
	check(hands()=="stone sword","nothing for the fallen")
	scene.fight.player.health = scene.fight.player.vitality
	# Nobody who is running is stopped by it.
	scene.following = true
	for code in [KEY_1,KEY_2,KEY_3,KEY_6]:
		key(code)
	check(scene.following,"and a runner runs on")
	scene.stop()
	scene.survey(true)
	await frames()
	check(not bar.visible,"F4 hides it")
	scene.survey(false)

func arranged():
	bare("Healer")
	key(KEY_A)
	await frames()
	check(scene.windows.showing("abilities"),"A opens the page")
	check(scene.windows.skills.sources.values().has("torch:Right") and not scene.windows.skills.sources.values().has("places"),"with what this traveller has")
	point(source("where"))
	key(KEY_6)
	check(bar.key_of("where")==6,"point and press")
	point(source("sword"))
	key(KEY_2)
	check(bar.layout.slice(0,2)==["torch","sword"],"what was there changes places")
	check(hands()=="- sword","and nothing is taken in hand")
	point(source("torch"))
	key(KEY_1)
	check(hands()=="torch sword" and bar.key_of("torch")==1,"unless it is on that number already")
	key(KEY_1)
	point(Vector2(300,300))
	key(KEY_1)
	check(hands()=="torch sword","pointing elsewhere, the keys do what they do")
	key(KEY_1)
	key(KEY_I)
	await frames()
	var belt = scene.panel.slots.keys().filter(func(r): return scene.panel.slots[r][0]=="torch")[0]
	point(scene.panel.global_position+belt.get_center())
	key(KEY_6)
	check(bar.key_of("torch")==6,"the torch in the satchel goes on the bar too")
	scene.windows.close()
	bar.start_over()
	# Shared play has one more window.
	var others := Control.new()
	scene.windows.social.guest = others
	check("travelers" in scene.dock.pages() and scene.windows.of("travelers")==scene.windows.social,"and a button for it")
	scene.windows.social.guest = null
	check(not "travelers" in scene.dock.pages(),"which solo play has not")
	others.free()
	# What cannot be seen is not lost.
	bare("Fighter")
	bar.clear(5)
	bar.put("where",2)
	check(bar.layout[2]=="where" and bar.key_of("stone")==6,"what is to come moves over")
	bar.start_over()
	# Nor when there is no empty place left for it.
	var lent: Array = book.visits.duplicate()
	book.visits.erase(scene.fight.archery.LOAN)
	bar.put("where",2)
	bar.put("torch:Left",5)
	check(bar.coming==Bar.LATER+["stone","still"],"or waits (%s)" % [bar.coming])
	await frames()
	check(bar.coming.size()==4 and bar.key_of("stone")==0,"until it is theirs")
	bare("Healer")
	await frames()
	check(bar.coming==Bar.LATER+["still","bow"] and bar.key_of("stone")==4 and bar.key_of("where")==3 and bar.key_of("torch:Left")==6,"and then takes the first place that looks empty (%s, %s)" % [bar.layout,bar.coming])
	# On a full bar it doesn't push in, then or later.
	bar.start_over()
	bar.put("where",3)
	bar.put("torch:Left",5)
	check(bar.coming==Bar.LATER+["bow","still"],"both wait (%s)" % [bar.coming])
	book.visits.append(scene.fight.archery.LOAN)
	await frames()
	check(bar.key_of("bow")==0 and bar.coming==Bar.LATER+["still"] and bar.layout.all(func(id): return bar.shown(id)),"no room, no change (%s)" % [bar.layout])
	bar.clear(3)
	await frames()
	check(bar.layout[3]=="","nor when there is some again")
	book.visits = lent
	bare("Healer")
	bar.start_over()

func by_mouse():
	bare("Healer")
	await frames()
	click(slot(2))
	check(hands()=="torch sword","a click does what the key does")
	click(slot(2))
	check(hands()=="- sword" and not scene.following,"and does not steer")
	click(slot(6))
	check(scene.following,"an empty place is not in the way")
	scene.stop()
	book.take_bow(true)
	point(slot(1))
	button(slot(1),true,MOUSE_BUTTON_RIGHT)
	check(scene.fight.archery.aiming,"nor is the bar, for aiming")
	button(slot(1),false,MOUSE_BUTTON_RIGHT)
	bare("Healer")
	await drag(slot(1),slot(3))
	check(bar.layout==Bar.FIRST,"nothing moves unless the page is open")
	bare("Healer")
	key(KEY_A)
	await frames()
	await drag(source("where"),slot(6))
	check(bar.key_of("where")==6,"dragged onto the bar (%s)" % [bar.layout])
	await drag(slot(1),slot(3))
	check(bar.key_of("sword")==3 and bar.key_of("stone")==1,"dragged along it (%s)" % [bar.layout])
	check(hands()=="- sword","without using it")
	await drag(slot(6),Vector2(400,300))
	check(bar.key_of("where")==0 and bar.layout[5]=="","dragged off (%s)" % [bar.layout])
	await drag(source("torch:Right"),Vector2(400,300))
	check(bar.key_of("torch:Right")==0,"dropped short, nothing happens")
	click(slot(2))
	await frames()
	check(hands()=="torch sword","a click still works with the page open")
	click(scene.windows.skills.global_position+scene.windows.skills.controls.find_key(["","over"]).get_center())
	check(bar.layout==Bar.FIRST,"as it was at first")
	key(KEY_A)
	check(not scene.windows.any(),"A closes it")

func remembered():
	check(not FileAccess.file_exists(Profile.FILE),"a test's scene keeps nothing")
	current_scene = scene
	bar.recall()
	check(bar.layout==Bar.FIRST,"nothing kept, nothing changed")
	bar.put("where",0)
	bar.put("torch:Right",3)
	var kept: Array = bar.layout.duplicate()
	bar.start_over()
	bar.layout = kept
	bar.keep()
	bar.layout = []
	bar.recall()
	check(bar.layout==kept and bar.layout[0]=="where","remembered next time")
	for line in ["","sword,torch","nonsense","sword,sword,,,,,,,"]:
		check(Bar.read(line)==Bar.FIRST,"“%s” in the file is as good as nothing" % line)
	check(Bar.read("sword,sword,torch:Up,stone:Left,mend,wings")==["sword","","","","mend",""],"and what is unknown is an empty place")
	# What waits is remembered too. A bar kept by 0.63 knew nothing of the light, and one from before 0.95 nothing of borrowing.
	check(Bar.later("sword,torch,where,bow,mend,places|stone",Bar.read("sword,torch,where,bow,mend,places|stone"))==["stone"]+Bar.LATER,"what waits is kept")
	check(Bar.read("sword,torch,where,bow,mend,places|stone")[5]=="places","beside the six")
	for line in ["","sword,torch,stone,bow,mend,","sword,torch,stone,bow,mend,places","sword,torch,stone,bow,mend,|","sword,torch,stone,bow,mend,|wings,mend,,:"]:
		check(Bar.later(line,Bar.read(line))==((["still"] if line and not "|" in line else [])+Bar.LATER),"“%s” %s" % [line,Bar.later(line,Bar.read(line))])
	bar.start_over()
	bare("Fighter")
	bar.put("where",2)
	bar.put("where",5)
	var waits: Array = bar.coming.duplicate()
	bar.coming = []
	bar.recall()
	check(bar.coming==waits and not waits.is_empty(),"and read again (%s)" % [bar.coming])
	bar.layout = kept
	bar.coming = []
	bar.keep()
	# A traveller each.
	Profile.keep(null,"bar",{"host_1_Mara":"mend,,,,,"})
	bar.recall()
	check(bar.layout==kept,"somebody else's is not mine")
	current_scene = null
