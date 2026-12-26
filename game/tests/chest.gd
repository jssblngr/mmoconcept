# 0.73 the sea chest: what goes in and comes out, who may, and from where; the
# record it is kept in; and the two leaves of the window that show it.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/chest.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const World = preload("res://world.gd")
const Encounter = preload("res://encounter.gd")
const Chest = preload("res://sea_chest.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func fresh() -> Book:
	var b := Book.new()
	b.bind(Encounter.new())
	return b

func run():
	moving()
	saves()
	place()
	shared()
	await solo()
	print("Chest failures ",failures)
	quit(1 if failures else 0)

# Everything there is, wherever it lies.
func all_of(b,id: String) -> int:
	return b.bag.get(id,0)+b.chest.get(id,0)

func moving():
	var b := fresh()
	check(b.chest.is_empty() and Chest.used(b)==0 and Chest.DATA.spaces==40,"an empty chest of forty")
	b.bag = {"grain":14,"rust":1,"torch":1}
	check(Chest.put(b,"grain",false) and b.bag.grain==13 and b.chest=={"grain":1},"one put in")
	check(Chest.put(b,"grain",true) and not b.bag.has("grain") and b.chest.grain==14 and Chest.used(b)==2,"and the rest, ten to a space")
	check(Chest.put(b,"rust",true) and b.chest.rust==1 and Chest.used(b)==3,"a garment takes a space")
	for id in ["grain","torch","nonsense","","silk"]:
		check(not Chest.put(b,id,true),"nothing from nothing, and a torch stays at the belt (%s)" % id)
	check(b.bag=={"torch":1} and b.chest=={"grain":14,"rust":1},"and nothing changed")
	check(Chest.take(b,"grain",false) and b.bag.grain==1 and b.chest.grain==13,"one taken out")
	check(Chest.take(b,"grain",true) and b.bag.grain==14 and not b.chest.has("grain"),"and all of it")
	for id in ["grain","nonsense",""]:
		check(not Chest.take(b,id,true),"none left (%s)" % id)
	# A full satchel takes what fits.
	b.bag = {"silk":75}
	b.chest = {"grain":30,"silk":9}
	b.fight.events.clear()
	check(not Chest.take(b,"grain",true) and b.chest.grain==30 and b.full_line() in b.fight.events,"no room, and it says so")
	check(Chest.take(b,"silk",true) and b.bag.silk==80 and b.chest.silk==4,"but a stack is filled up")
	b.bag = {"silk":61}
	check(Chest.take(b,"grain",true) and b.bag.grain==10 and b.chest.grain==20,"as many as there is room for")
	# An overfull satchel, from before there was a limit, takes nothing and loses nothing.
	b.bag = {"grain":900}
	b.chest = {"silk":1}
	check(not Chest.take(b,"silk",true) and b.chest.silk==1,"overfull")
	# A full chest.
	b.chest = {"silk":395}
	b.fight.events.clear()
	check(Chest.put(b,"grain",true)==false and b.bag.grain==900 and Content.hint("chest_full") in b.fight.events,"the chest is full")
	b.bag = {"silk":9}
	check(Chest.put(b,"silk",true) and b.chest.silk==400 and b.bag.silk==4,"filled to the brim")
	b.chest = {"grain":385}
	b.bag = {"silk":15}
	check(Chest.put(b,"silk",true) and b.chest.silk==10 and b.bag.silk==5 and Chest.used(b)==40,"what fits goes in")
	# Garments: a spare may lie there, but nobody goes about with two.
	b.chest = {}
	b.bag = {"rust":1}
	Chest.put(b,"rust",false)
	b.bag = {"rust":1}
	b.fight.events.clear()
	check(not Chest.take(b,"rust",true) and b.chest.rust==1 and Content.hint("chest_second") in b.fight.events,"not a second one")
	check(Chest.put(b,"rust",false) and b.chest.rust==2 and Chest.used(b)==2,"two in the chest, in two spaces")
	check(Chest.take(b,"rust",true) and b.bag.rust==1 and b.chest.rust==1,"one comes out")
	b.bag = {}
	b.worn.Shirt = "rust"
	check(not Chest.take(b,"rust",false),"nor one to go with what is worn")
	b.chest.white = 1
	check(not Chest.take(b,"white",false) and b.chest.white==1,"the well linen is for Healers")
	b.profession = "Healer"
	check(Chest.take(b,"white",false) and b.bag.white==1,"who may have theirs")
	# Whatever is asked for, nothing appears and nothing goes.
	var luck := RandomNumberGenerator.new()
	luck.seed = 73
	b = fresh()
	b.pack = "hide_pack"
	var kinds := ["grain","silk","quill","shell","crown","rust"]
	b.bag = {"grain":130,"silk":33,"quill":7,"crown":1,"rust":1}
	b.chest = {"grain":200,"shell":95,"silk":20}
	var before := kinds.map(func(id): return all_of(b,id))
	for i in 3000:
		var id: String = kinds[luck.randi()%kinds.size()]
		if luck.randf()<.5:
			Chest.put(b,id,luck.randf()<.5)
		else:
			Chest.take(b,id,luck.randf()<.5)
		if b.used()>b.spaces() or Chest.used(b)>40 or b.bag.values().any(func(n): return n<1) or b.chest.values().any(func(n): return n<1):
			check(false,"within its limits at step %d" % i)
			break
	check(kinds.map(func(id): return all_of(b,id))==before,"3,000 moves and everything is still there")

func saves():
	var b := fresh()
	check(not b.record().has("chest"),"an empty chest is not written")
	b.file = "user://chest-save.json"
	b.bag = {"grain":12}
	b.chest = {"grain":200,"crown":1,"silk":3}
	check(b.save(),"save")
	var c := fresh()
	check(c.restore(b.file) and c.chest==b.chest and c.bag==b.bag,"round trip")
	check(c.chest.values().all(func(n): return n is int),"whole numbers")
	c.chest.grain = 1
	check(b.chest.grain==200,"nobody shares a chest")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	check(d.version==float(preload("res://archive.gd").NEWEST),"the newest archive")
	var spoilt := func(chest) -> bool:
		var e := d.duplicate(true)
		e.chest = chest
		return c.archive.valid(e,c.ITEMS,c.LESSONS)
	check(spoilt.call({}) and spoilt.call({"grain":9000.0}),"however full, a chest is a chest")
	for bad in [[],"grain",{"nonsense":1.0},{"grain":0.0},{"grain":-3.0},{"grain":1.5},{"grain":"9"}]:
		check(not spoilt.call(bad),"refused: %s" % [bad])
	# Somebody from before there was one.
	d.erase("chest")
	d.version = 20.0
	preload("res://tests/places.gd").before_neck(d)
	var old := fresh()
	old.chest = {"grain":5}
	check(c.archive.valid(d,c.ITEMS,c.LESSONS),"archive 20 is still read")
	old.restore_record(d)
	check(old.chest.is_empty() and old.bag.grain==12,"with an empty chest and all they had")

# The prop, the ground before it, and nobody at it through the wall.
func place():
	var m := preload("res://motion.gd").new()
	m.index_map()
	var data: Dictionary = Chest.DATA
	check(m.clear_spot(data.stand),"room to stand before it")
	check(not m.clear_spot(data.at),"and none where it stands")
	check(FileAccess.get_file_as_string("res://world/tiles/7_20.tscn").contains('name="SeaChest"'),"the prop is on the tile")
	var inside := func(p: Vector2) -> bool:
		var d := p-Vector2(1474,3978)
		return absf(d.dot(Vector2(.965926,-.258819)))<=3.05*1.65 and absf(d.dot(Vector2(-.258819,-.965926)))<=2.95*1.65
	var spots := 0
	var outside := 0
	for x in range(-24,25):
		for y in range(-24,25):
			m.point = data.stand+Vector2(x,y)*.1
			if Chest.beside(m) and m.clear_spot(m.point):
				spots += 1
				outside += 0 if inside.call(m.point) else 1
	check(spots>200 and outside==0,"opened from %d places, %d of them in the street" % [spots,outside])
	m.point = data.stand
	m.storey = 1
	check(not Chest.beside(m),"not from another floor")
	# The way in, the bar and the hearth are as open as they were.
	check(Residents.nearest(data.stand)=="","nobody stands in the way of it")

# The server decides, whatever a client asks.
func shared():
	var m := preload("res://motion.gd").new()
	var w = World.new(m)
	w.join("Mara",2)
	w.join("Thorn",3)
	var a = w.people.Mara
	var t = w.people.Thorn
	a.book.bag = {"grain":24,"rust":1}
	w.action(a,1,"stow","grain","all")
	check(a.book.chest.is_empty() and a.book.bag.grain==24,"not from across the town")
	a.fight.motion.point = m.resume(Chest.DATA.stand)
	check(Chest.beside(a.fight.motion),"beside it")
	w.action(a,2,"stow","grain","one")
	check(a.book.chest=={"grain":1} and a.book.bag.grain==23,"one put in")
	a.changed = false
	for ask in [["stow","grain","40"],["stow","grain","-1"],["stow","","all"],["stow","nonsense","all"],["stow","crown","one"],["fetch","silk","all"],["fetch","grain",""],["fetch","grain","ALL"]]:
		w.action(a,a.request+1,ask[0],ask[1],ask[2])
	check(a.book.chest=={"grain":1} and a.book.bag=={"grain":23,"rust":1} and not a.changed,"and nothing else moves")
	w.action(a,a.request+1,"stow","grain","all")
	check(a.changed and a.book.chest=={"grain":24},"all of it")
	var stale: int = a.request
	w.action(a,stale,"fetch","grain","all")
	check(a.book.chest=={"grain":24},"an old request again does nothing")
	# Thorn stands in the same place, at a chest of their own.
	t.fight.motion.point = m.resume(Chest.DATA.stand)
	w.action(t,1,"fetch","grain","all")
	check(t.book.chest.is_empty() and not t.book.bag.has("grain") and a.book.chest.grain==24,"nobody opens somebody else's")
	check(not str(w.snapshot(t)).contains("chest"),"and nobody is told of it")
	# What the client is told, through the wire.
	var client := fresh()
	client.restore_view(bytes_to_var(var_to_bytes(a.book.view())))
	check(client.chest=={"grain":24},"the owner sees it")
	a.fight.player.health = 0
	w.action(a,a.request+1,"fetch","grain","all")
	check(a.book.chest.grain==24,"the fallen reach for nothing")
	a.fight.player.health = 50
	a.fight.motion.storey = 1
	w.action(a,a.request+1,"fetch","grain","all")
	check(a.book.chest.grain==24,"nor anybody on another floor")
	a.fight.motion.storey = 0
	w.action(a,a.request+1,"fetch","grain","all")
	check(a.book.chest.is_empty() and a.book.bag.grain==24,"and it all comes back")

func key(scene,code: Key):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	scene._unhandled_input(e)

func click(panel,at,twice:=false):
	check(at!=null,"something to click on")
	if at==null:
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.double_click = twice
	e.position = at.get_center()
	check(panel._has_point(e.position),"inside the window")
	panel._gui_input(e)
	await process_frame

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	var panel = scene.panel
	b.bag = {"grain":23,"dusk":1,"rust":1,"torch":1}
	b.chest = {}
	scene.refresh()
	scene.motion.point = scene.motion.START
	scene.update_actions(0)
	check(not scene.chest_here() and not "chest" in scene.action.text,"no chest at the font")
	scene.move_across("stow","grain",true)
	check(b.chest.is_empty(),"and nothing goes into it from there")
	scene.motion.point = Chest.DATA.stand
	scene.update_actions(0)
	check(scene.action.visible and scene.action.text=="E    Open your sea chest","E opens it (%s)" % scene.action.text)
	check(not panel._has_point(panel.leaf().get_center()),"closed, it takes no clicks")
	scene.steer(true)
	scene.interact()
	await process_frame
	check(panel.visible and panel.by_chest and panel.page=="satchel","both leaves open")
	check(not scene.following,"and a runner comes to a halt")
	scene.update_actions(0)
	check(scene.action.text=="E    Close your sea chest","and E closes it")
	await click(panel,panel.slots.find_key(["grain",false]))
	await click(panel,panel.controls.find_key(["grain","stow"]))
	check(b.chest=={"grain":1} and b.bag.grain==22,"one put in")
	await click(panel,panel.controls.find_key(["grain","stow_all"]))
	check(b.chest=={"grain":23} and not b.bag.has("grain"),"all put in")
	check(panel.controls.find_key(["grain","all"])==null,"nothing is set down on the floor of the tavern by mistake")
	await click(panel,panel.slots.find_key(["dusk",false]),true)
	check(b.chest.get("dusk")==1 and b.worn.Mantle=="","a double click moves a garment, and does not put it on")
	await click(panel,panel.slots.find_key(["torch",false]))
	check(panel.controls.find_key(["Right","hold"])!=null and panel.controls.find_key(["torch","stow"])==null,"a torch can only be lit")
	check(panel.berths.values().count("grain")==3,"three spaces of barley")
	await click(panel,panel.berths.find_key("grain"))
	await click(panel,panel.controls.find_key(["grain","fetch"]))
	check(b.bag.grain==1 and b.chest.grain==22,"one taken out")
	await click(panel,panel.controls.find_key(["grain","fetch_all"]))
	check(b.bag.grain==23 and not b.chest.has("grain") and panel.picked=="","all taken out, and nothing chosen")
	await click(panel,panel.berths.find_key("dusk"),true)
	check(b.bag.dusk==1 and b.chest.is_empty(),"a double click brings it back")
	# E, Esc and walking off all close it.
	scene.interact()
	check(not panel.visible and not panel.by_chest,"E closes both")
	scene.interact()
	key(scene,KEY_ESCAPE)
	check(not panel.visible and not panel.by_chest,"Esc closes both")
	key(scene,KEY_I)
	await process_frame
	check(panel.visible and not panel.by_chest and panel.berths.is_empty(),"I opens only the satchel")
	scene.interact()
	check(panel.visible and panel.by_chest,"and E the chest beside it")
	key(scene,KEY_C)
	check(panel.visible and panel.page=="character" and not panel.by_chest,"another page closes the chest")
	scene.motion.point = Chest.DATA.stand+Vector2(0,4)
	scene.update_actions(0)
	check(panel.visible,"and stays when they walk off")
	scene.motion.point = Chest.DATA.stand
	scene.interact()
	check(panel.by_chest and panel.page=="satchel","open once more")
	scene.motion.point = Chest.DATA.stand+Vector2(0,4)
	scene.update_actions(0)
	check(not panel.visible and not panel.by_chest,"walking off closes it")
	# Somebody nearer than the chest is spoken to first.
	scene.motion.point = Chest.DATA.stand
	var home: Vector2 = Residents.PEOPLE.host.place
	Residents.put("host",Chest.DATA.stand+Vector2(.3,0))
	check(scene.nearby_resident()=="host" and not scene.chest_here(),"a word with Orris comes first when he is nearer")
	Residents.put("host",Chest.DATA.stand+Vector2(1.6,0))
	check(scene.nearby_resident()=="host" and scene.chest_here(),"and the chest when it is")
	Residents.put("host",home)
	scene.queue_free()
	await process_frame
