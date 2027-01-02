# A rod and a bow are things in the satchel, in both hands while they are used, and what
# goes with one is chosen in the ammo place (0.113, tools.gd): who had them before this
# version, the space each takes, what ends a line, lending and giving back, what a client
# may ask, what others see, and the pages.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tools.gd
extends SceneTree

const Tools = preload("res://tools.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Archery = preload("res://archery.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Angling = preload("res://angling.gd")
const Protocol = preload("res://protocol.gd")
const SeaChest = preload("res://sea_chest.gd")
const Archive = preload("res://archive.gd")
const Places = preload("res://tests/places.gd")
const Deeds = preload("res://abilities.gd")
const BEACH := Vector2(1315,3944)
const WILLOW := "willow_rod"
const ASH := "ash_rod"
const PRACTICE := Tools.PRACTICE
var failures := 0
var n := 0
var w: World
var scene

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	before()
	kept()
	hands()
	w = World.new(Motion.new(),"user://tools/")
	w.habitat.only([])
	w.join("Mara",1)
	w.join("Thorn",2)
	lent()
	bought()
	asked()
	seen()
	fishing()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	await page()
	await bar()
	print("Tools failures ",failures)
	quit(1 if failures else 0)

func fresh() -> Book:
	var book := Book.new()
	book.bind(Encounter.new(Motion.new(),false))
	book.fight.archery = Archery.new()
	return book

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func last(g) -> String:
	return str(g.fight.events.back()) if g.fight.events else ""

func stand(g,at: Vector2):
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = at
	g.fight.motion.storey = 0

func meet(g,id: String):
	act(g,"bye")
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		stand(g,Residents.PEOPLE[id].place+offset)
		if g.fight.motion.clear_spot(Residents.PEOPLE[id].place+offset):
			break
	act(g,"meet",id)

# ------------------------------------------------------------ saved before this

# A traveller's file as 0.111 wrote it, with these marks and this in the satchel.
func older(marks: Array,bag: Dictionary,version:=34) -> Book:
	var book := fresh()
	book.file = "user://older.json"
	check(book.save(),"saved")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.file))
	d.version = version
	d.erase("hook")
	d.visits = marks
	d.bag = bag
	FileAccess.open(book.file,FileAccess.WRITE).store_string(JSON.stringify(d))
	var back := fresh()
	check(back.restore("user://older.json"),"a traveller of %d is read (%s)" % [version,marks])
	return back

func before():
	var b := older(["rod","training_bow","root"],{"grain":3})
	check(b.bag.get(WILLOW,0)==1 and b.bag.get(PRACTICE,0)==1 and not b.owns(ASH),"what was lent is in the satchel (%s)" % b.bag)
	check("rod" not in b.visits and "training_bow" not in b.visits and "root" in b.visits,"and no mark any more, but the others stay (%s)" % [b.visits])
	check(b.in_hands()=="" and b.chest.is_empty(),"in no hand, nor in the chest")
	b = older(["rod","ash_rod","training_bow"],{"grain":Book.STACK*(Book.BAGS[Book.FIRST_BAG].spaces-1)})
	check(b.used()==b.spaces() and b.bag.has(WILLOW) and b.chest=={ASH:1,PRACTICE:1},"what has no room is in their sea chest, and nothing is lost (%s, %s)" % [b.bag,b.chest])
	check(b.visits.is_empty() and Angling.has_rod(b),"all three turned")
	b.file = "user://older.json"
	check(b.save(),"saved with tools in the chest")
	var later := fresh()
	check(later.restore(b.file) and later.chest=={ASH:1,PRACTICE:1} and later.bag==b.bag,"and read again")
	# A branch that isn't on main called its saves 35 as well, and had the marks still.
	b = older(["rod","ash_rod"],{"grain":1},35)
	check(b.bag.has(WILLOW) and b.bag.has(ASH) and b.visits.is_empty(),"marks turn whatever the version says (%s)" % b.bag)
	b = older([],{"grain":1})
	check(Tools.ALL.all(func(id): return not b.owns(id)),"who had none has none")
	# Kept again and read again, it is once and for all.
	b = older(["rod"],{})
	b.file = "user://older.json"
	check(b.save(),"saved as it is now")
	var again := fresh()
	check(again.restore(b.file) and again.bag.get(WILLOW,0)==1 and again.visits.is_empty(),"once")

func kept():
	var b := fresh()
	b.file = "user://kept.json"
	b.add(WILLOW)
	b.bag.bait = 4
	check(Tools.put_on(b,"bait")!="" and b.on_hook()=="bait","bait on the hook")
	check(b.take_tool(WILLOW) and b.save(),"saved with a rod in hand")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	check(d.version==Archive.NEWEST and d.hook=="bait" and not d.has("tool"),"what is on the hook is kept")
	var back := fresh()
	check(back.restore(b.file) and back.on_hook()=="bait" and back.in_hands()=="","and the rod is put by when they are away")
	for spoilt in [5,null,["bait"],"grain","whale",{}]:
		var bad := d.duplicate(true)
		bad.hook = spoilt
		FileAccess.open(b.file,FileAccess.WRITE).store_string(JSON.stringify(bad))
		back = fresh()
		check(back.restore(b.file) and back.on_hook()==Tools.BREAD and back.bag.get("bait",0)==4,"a spoiled hook is bread, and loses nobody (%s)" % [spoilt])
	# Two of one is nobody's.
	var two := d.duplicate(true)
	two.bag[WILLOW] = 2
	FileAccess.open(b.file,FileAccess.WRITE).store_string(JSON.stringify(two))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.file+".bak"))
	back = fresh()
	check(not back.restore(b.file) or back.bag.get(WILLOW,0)<=1,"nobody reads themselves two of one")

# ------------------------------------------------------------ both hands

func hands():
	var b := fresh()
	check(not b.take_tool(WILLOW) and not b.take_tool("grain") and not b.take_tool("") and not b.put_by(),"nobody takes up what they have not")
	b.bag.clear()
	for id in Tools.ALL:
		b.add(id)
	check(b.used()==3,"each takes a space (%d)" % b.used())
	for id in Tools.ALL:
		check(b.take_tool(id) and b.in_hands()==id and b.used()==3,"%s in hand takes the same space" % id)
		check(not b.take_tool(id),"and can't be taken twice")
	check(b.fight.archery.bow and b.fight.player.tool=="","one thing at a time")
	# One pair of hands.
	b.add(b.TORCH)
	check(b.hold(b.TORCH,"Left") and b.in_hands()=="","a torch puts a tool by")
	check(b.take_tool(ASH) and b.holding(b.TORCH)=="" and b.bag.get(b.TORCH,0)>0,"and a rod puts the torch out, and by")
	b.profession = "Healer"
	check(b.show_stone(true) and b.in_hands()=="" and b.stone,"an ember puts the rod by")
	check(b.take_tool(WILLOW) and not b.stone,"and the rod the ember")
	check(b.sheathe(false) and b.in_hands()=="" and not b.sheathed,"to draw the weapon puts it by")
	b.take_tool(WILLOW)
	check(b.sheathe(true) and b.in_hands()=="" and b.sheathed,"and so does an empty hand")
	# Gone from the satchel, gone from the hands.
	b.take_tool(WILLOW)
	b.spend(WILLOW,1)
	check(b.in_hands()=="" and not b.owns(WILLOW),"what is given away is in no hand")
	b.take_tool(ASH)
	check(SeaChest.put(b,ASH,false) and b.in_hands()=="" and b.chest.get(ASH,0)==1 and b.owns(ASH),"nor what lies in the chest")
	check(Tools.wanting(b,Tools.ROD)=="Your rod is in your sea chest.","which they are told (%s)" % Tools.wanting(b,Tools.ROD))
	check(SeaChest.take(b,ASH,false) and b.bag.get(ASH,0)==1 and not b.chest.has(ASH),"and out again")
	# What a snapshot says of it.
	for id in Tools.ALL:
		check(Tools.at(Tools.place(id))==id,"%s has a place" % id)
	check(Tools.at(0)=="" and Tools.at(99)=="" and Tools.at(-1)=="" and Tools.place("grain")==0,"and nothing else has")
	check(Tools.ALL.size()<32,"all of them fit in five bits (picture.gd)")

# ------------------------------------------------------------ lent and bought

func lent():
	var g = w.people.Mara
	g.book.bag.clear()
	meet(g,"quay")
	act(g,"answer","quay",Services.ROD_TOPIC)
	check(g.book.bag.get(WILLOW,0)==1 and "satchel" in last(g),"Tarn's rod is in the satchel, and the log says so (%s)" % last(g))
	act(g,"answer","quay",Services.ROD_TOPIC)
	check(g.book.bag[WILLOW]==1,"one is all he lends")
	var back := Tools.BACK+WILLOW
	check(Services.Residents.PEOPLE.quay.topics.has(Services.ROD_TOPIC) and Tools.offers(g.book,"quay")==[[back,"Give back the willow rod"]] and Tools.offers(g.book,"host").is_empty(),"he would have it back, and nobody else would")
	act(g,"answer","quay",Tools.BACK+PRACTICE)
	act(g,"answer","quay",Tools.BACK+ASH)
	act(g,"answer","quay",Tools.BACK+"grain")
	check(g.book.bag=={WILLOW:1},"he takes back only what is his")
	var said: Dictionary = act(g,"answer","quay",back)
	check(said.get("message","")==Tools.ITEMS[WILLOW].back and not g.book.owns(WILLOW),"given back (%s)" % [said.get("message")])
	check(act(g,"answer","quay",back).get("message","")!=Tools.ITEMS[WILLOW].back,"once")
	act(g,"answer","quay",Services.ROD_TOPIC)
	check(g.book.bag.get(WILLOW,0)==1,"and lent again")
	# In the chest it is still theirs, so there is no second one.
	SeaChest.put(g.book,WILLOW,false)
	act(g,"answer","quay",Services.ROD_TOPIC)
	check(not g.book.bag.has(WILLOW) and g.book.chest[WILLOW]==1,"no second while the first is in the chest")
	SeaChest.take(g.book,WILLOW,false)
	# A full satchel takes a gift all the same, as it always has.
	var t = w.people.Thorn
	t.book.bag = {"grain":Book.STACK*t.book.spaces()}
	meet(t,Services.ARCHER)
	act(t,"answer",Services.ARCHER,Services.BOW_TOPIC)
	check(t.book.bag.get(PRACTICE,0)==1 and t.fight.archery.bow and t.book.in_hands()==PRACTICE and t.fight.archery.arrows==t.fight.archery.QUIVER,"Linnet's bow, in both hands")
	act(t,"answer",Services.ARCHER,Tools.BACK+PRACTICE)
	check(not t.fight.archery.bow and not t.book.owns(PRACTICE),"and given back out of them")
	t.book.bag = {}
	act(t,"answer",Services.ARCHER,Services.BOW_TOPIC)

func bought():
	var g = w.people.Mara
	var price: int = Book.RODS[ASH].price
	g.book.glints = price*2
	g.book.bag = {"grain":Book.STACK*(g.book.spaces()-1),WILLOW:1}
	meet(g,"quay")
	var said: Dictionary = act(g,"answer","quay",ASH)
	check(not g.book.owns(ASH) and g.book.glints==price*2 and "room" in said.get("message",""),"no room, no rod, and nothing paid (%s)" % [said.get("message")])
	g.book.bag = {WILLOW:1}
	act(g,"answer","quay",ASH)
	check(g.book.bag.get(ASH,0)==1 and g.book.glints==price,"bought")
	said = act(g,"answer","quay",ASH)
	check(g.book.bag[ASH]==1 and g.book.glints==price and "already" in said.get("message",""),"once (%s)" % [said.get("message")])
	check(Angling.rod(g.book)==ASH,"the better one is what they fish with")
	act(g,"tool",WILLOW,"on")
	check(Angling.rod(g.book)==WILLOW,"unless they have the other in hand")
	act(g,"tool",WILLOW,"off")
	check(act(g,"answer","quay",Tools.BACK+ASH).get("message","")=="" or g.book.owns(ASH),"and what is paid for stays theirs")

# ------------------------------------------------------------ what a client may ask

func asked():
	var g = w.people.Mara
	act(g,"bye")
	g.book.bag = {WILLOW:1,"bait":2,"grain":3,"fern":1}
	g.book.hook = Tools.BREAD
	for ask in [["",""],["grain","on"],["fern","on"],[WILLOW,"up"],[WILLOW,""],["sword","on"],["bait","on"],[PRACTICE,"off"]]:
		act(g,"tool",ask[0],ask[1])
		check(g.book.in_hands()=="" and g.book.bag=={WILLOW:1,"bait":2,"grain":3,"fern":1},"“tool %s %s” does nothing" % ask)
	act(g,"tool",ASH,"on")
	check(g.book.in_hands()=="" and "Tarn" in last(g),"no rod of ash, and who lends one (%s)" % last(g))
	act(g,"tool",PRACTICE,"on")
	check(not g.fight.archery.bow and "Linnet" in last(g),"nor a bow (%s)" % last(g))
	act(g,"bow","","on")
	check(not g.fight.archery.bow,"the old word for it is none any more")
	# On the hook: only what goes there and is theirs.
	for id in ["lure","grain","fern",WILLOW,"","whale"]:
		act(g,"use",id)
		check(g.book.on_hook()==Tools.BREAD,"“use %s” puts nothing on" % id)
	check(g.book.bag.get(WILLOW,0)==1 and g.book.bag.grain==3,"and uses nothing up")
	act(g,"use","bait")
	check(g.book.on_hook()=="bait" and g.book.bag.bait==2 and "Bait" in last(g),"bait is on, and still in the satchel (%s)" % last(g))
	act(g,"use",Tools.BREAD)
	check(g.book.on_hook()==Tools.BREAD,"and off")
	g.book.bag.erase(WILLOW)
	act(g,"use","bait")
	check(g.book.on_hook()==Tools.BREAD and "Tarn" in last(g),"without a rod there is no hook (%s)" % last(g))
	g.book.add(WILLOW)
	# It is not for leaving about, nor for selling.
	act(g,"tool",WILLOW,"on")
	for how in ["one","all"]:
		act(g,"drop",WILLOW,how)
	check(g.book.in_hands()==WILLOW and w.drops.is_empty(),"nobody sets a tool down")
	check(not Book.PRICES.has(WILLOW) and not g.book.trade("factor",WILLOW,1) and g.book.bag[WILLOW]==1,"nor sells it")
	act(g,"wear",WILLOW,"on")
	act(g,"hold",WILLOW,"Right")
	check(g.book.bag.get(WILLOW,0)==1 and not g.book.worn.values().has(WILLOW),"nor in one hand")
	act(g,"tool",WILLOW,"on")
	act(g,"blade","","on")
	check(g.book.in_hands()=="" and not g.book.sheathed,"the weapon drawn, the rod put by")

# ------------------------------------------------------------ what others see

func seen():
	var g = w.people.Mara
	var t = w.people.Thorn
	act(g,"bye")
	act(t,"bye")
	g.book.bag = {WILLOW:1,ASH:1,PRACTICE:1}
	stand(g,BEACH)
	stand(t,BEACH+Vector2(3,0))
	for id in ["",WILLOW,ASH,PRACTICE]:
		g.book.put_by()
		if id:
			act(g,"tool",id,"on")
		w.step()
		for who in [t,g]:
			var row: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(who),w.habitat.actors),{})[1].Mara
			check(row.size()==48 and row[29]==(id==PRACTICE) and Tools.at(row[46])==("" if id==PRACTICE else id),"%s sees “%s” in Mara's hands (%s, %s)" % [who.who,id,row[29],row[46]])
	check(not JSON.stringify(t.book.view()).contains("willow"),"and nobody is told what is in another's satchel")

# ------------------------------------------------------------ at the water

func fishing():
	var g = w.people.Mara
	var water = w.making.works.west_water
	act(g,"bye")
	g.book.put_by()
	g.book.bag = {WILLOW:1,"bait":2,g.book.TORCH:1}
	g.book.profession = "Fighter"
	g.fight.player.health = g.fight.player.vitality
	stand(g,BEACH)
	var settle := func():
		for i in 4:
			w.step()
	settle.call()
	var begin := func():
		g.fight.motion.velocity = Vector2.ZERO
		act(g,"work","west_water","begin")
		settle.call()
	act(g,"wear",g.book.TORCH,"left")
	check(g.book.holding(g.book.TORCH)=="Left","a torch is lit")
	begin.call()
	check(w.making.busy("Mara") and g.book.in_hands()==WILLOW and g.book.holding(g.book.TORCH)=="","E takes the rod out, in both hands, and a torch goes out (%s)" % [g.fight.events.slice(-3)])
	check(not w.making.tied("Mara"),"and their hands are not tied")
	act(g,"use","bait")
	settle.call()
	check(water.hook_of(water.lines.values()[0])=="bait","bait from the satchel is on the hook at once")
	# Whatever else they take up ends it.
	for end in [["blade","","on"],["tool",WILLOW,"off"]]:
		act(g,end[0],end[1],end[2])
		settle.call()
		check(not w.making.busy("Mara") and g.book.in_hands()=="","“%s %s” ends it" % [end[0],end[2]])
		begin.call()
		check(w.making.busy("Mara"),"and they can begin again")
	# A rat comes along the beach, and their weapon comes out for it by itself.
	var rat = Places.first_beast(g.fight)
	rat.point = g.fight.motion.point+Vector2(1,0)
	rat.health = 999
	g.fight.engaged = rat
	g.fight.player.cooldown = 0
	g.fight.player.balance = g.fight.player.capacity
	g.fight.strike("Mara",w.tick)
	check(g.book.in_hands()=="" and not g.book.sheathed,"a blow brings the weapon out in place of the rod")
	rat.health = 0
	g.fight.engaged = null
	settle.call()
	check(not w.making.busy("Mara"),"and ends it too")
	begin.call()
	w.making.stop("Mara","left")
	settle.call()
	check(g.book.in_hands()==WILLOW,"done, and the rod stays in their hands until they put it by")
	# In the chest it is no use.
	g.book.put_by()
	SeaChest.put(g.book,WILLOW,false)
	begin.call()
	check(not w.making.busy("Mara") and "sea chest" in " ".join(g.fight.events.slice(-3)),"a rod in the chest catches nothing (%s)" % [g.fight.events.slice(-2)])

# ------------------------------------------------------------ the pages

func settle():
	for i in 3:
		await process_frame

func key(code: int):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	scene._unhandled_input(event)

func click(at: Vector2,twice:=false):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.double_click = twice
	event.position = at
	scene.panel._gui_input(event)

func spot(what: Array) -> Vector2:
	var rect = scene.panel.controls.find_key(what)
	check(rect!=null,"there is a button for %s (%s)" % [what,scene.panel.controls.values()])
	return rect.get_center() if rect!=null else Vector2.ZERO

func cell(id: String) -> Vector2:
	for rect in scene.panel.slots:
		if scene.panel.slots[rect]==[id,false]:
			return rect.get_center()
	check(false,"%s is in the satchel" % id)
	return Vector2.ZERO

func page():
	var b = scene.book
	var panel = scene.panel
	b.bag = {WILLOW:1,PRACTICE:1,"bait":5,"lure":2,"mackerel":3}
	key(KEY_I)
	scene.refresh()
	await settle()
	check(panel.cells().slice(0,2).map(func(c): return c.id)==[WILLOW,PRACTICE],"tools come first in the satchel (%s)" % [panel.cells().map(func(c): return c.id)])
	click(cell(WILLOW))
	await settle()
	check(panel.selected==WILLOW and not panel.controls.values().any(func(v): return v[0]==WILLOW and v[1] in ["one","all"]),"nobody is offered to set it down")
	click(spot([WILLOW,"take"]))
	await settle()
	check(b.in_hands()==WILLOW,"Take in hand")
	check(panel.on_them("Right hand")==WILLOW and panel.on_them("Left hand")==WILLOW and panel.on_them("Sword")==WILLOW,"in both hands")
	check(panel.ammo()==["bread",-1],"with bread on the hook")
	click(spot([WILLOW,"away"]))
	await settle()
	check(b.in_hands()=="","and Put away")
	click(cell(PRACTICE),true)
	await settle()
	check(b.in_hands()==PRACTICE and panel.ammo()==["arrows",scene.fight.archery.arrows],"a double click takes it up too")
	click(cell(WILLOW),true)
	await settle()
	check(b.in_hands()==WILLOW,"and one for the other")
	# Bait, from the satchel and in the ammo place.
	click(cell("bait"))
	await settle()
	check(panel.controls.find_key(["bait","one"])!=null and panel.controls.find_key(["bait","all"])!=null,"bait can still be set down")
	click(spot(["bait","use"]))
	await settle()
	check(panel.ammo()==["bait",5] and b.bag.bait==5,"Use puts it on the hook, and it stays in the satchel (%s)" % [panel.ammo()])
	check(Tools.loaded(b)=="Bait on the hook, 5 left","which the corner says (%s)" % Tools.loaded(b))
	click(spot([Tools.BREAD,"use"]))
	await settle()
	check(panel.ammo()==["bread",-1],"and off again")
	key(KEY_C)
	panel.part = "Ammo"
	panel.queue_redraw()
	await settle()
	click(spot(["lure","use"]))
	await settle()
	check(panel.ammo()==["lure",2],"a lure, from the character page")
	check(panel.take_off("Ammo") and panel.ammo()==["bread",-1],"and taken off there")
	# No label and no place runs into another.
	for each in ["character","satchel"]:
		b.profession = "Healer"
		scene.open_page(each)
		await settle()
		var rects: Array = panel.controls.keys()+(panel.places.keys() if each=="satchel" else [])
		for i in rects.size():
			check(Rect2(Vector2.ZERO,panel.size).encloses(rects[i]),"%s is on the page (%s)" % [rects[i],each])
			for j in i:
				check(not rects[i].intersects(rects[j]),"%s, and not over %s (%s)" % [rects[i],rects[j],each])
	check(panel.on_and_about().size()==11,"all eleven places at the belt")
	# The sword's own card, while a rod is where it goes.
	check(panel.visible and panel.page=="satchel","the satchel is still open")
	for away in [false,true]:
		b.put_by()
		b.sheathed = away
		b.take_tool(WILLOW)
		panel.selected = "sword"
		panel.worn = false
		panel.queue_redraw()
		await settle()
		click(spot(["on","blade"]))
		await settle()
		check(b.in_hands()=="" and not b.sheathed,"the sword out in place of the rod, by its card (%s)" % away)
		b.take_tool(WILLOW)
		panel.in_hand("sword")
		check(b.in_hands()=="" and not b.sheathed,"and by a double click")
	# The last tool gone while the page is open: drawn once more, and not for ever.
	var drawn := [0]
	var count := func(): drawn[0] += 1
	panel.draw.connect(count)
	b.bag = {"grain":1}
	b.put_by()
	for i in 12:
		await process_frame
	panel.draw.disconnect(count)
	check(drawn[0] in range(1,4),"the page comes to rest (%d)" % drawn[0])
	check(panel.ammo().is_empty() and "Ammo" not in panel.on_and_about() and panel.on_them("Ammo")=="","without a tool there is no ammo")
	panel.part = "Ammo"
	scene.open_page("character")
	await settle()

func bar():
	var b = scene.book
	var row = scene.bar
	scene.windows.close()
	b.bag = {WILLOW:1}
	b.profession = "Traveller"
	row.start_over()
	await settle()
	check(row.layout==row.FIRST and "rod" not in row.coming,"a rod takes nobody else's place (%s)" % [row.layout])
	check("rod" in Deeds.listed(scene,"hands") and not Deeds.lit(scene,"rod"),"but it is on the Abilities page")
	row.start_over()
	row.clear(5)
	await settle()
	check(row.key_of("rod")==6,"and takes one that is really free (%s)" % [row.layout])
	key(KEY_6)
	check(b.in_hands()==WILLOW and Deeds.lit(scene,"rod") and not Deeds.lit(scene,"sword"),"6 takes it in hand")
	key(KEY_6)
	check(b.in_hands()=="","and puts it by")
	check(row.later("sword,torch,stone,bow,mend,still||2",row.FIRST)==["rod"],"a bar of before hears of the rod, and of nothing it was cleared of")
	check(row.later("sword,torch,stone,bow,mend,still||3",row.FIRST).is_empty(),"once")
