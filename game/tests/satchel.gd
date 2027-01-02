# 0.47 a satchel with a limit: what fits, what is left behind, setting goods
# down for others, larger bags, older saves, and the pages that show it all.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/satchel.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const World = preload("res://world.gd")
const Services = preload("res://services.gd")
const Content = preload("res://content.gd")
const Encounter = preload("res://encounter.gd")
const Protocol = preload("res://protocol.gd")
const Residents = preload("res://residents.gd")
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
	limits()
	larger()
	saves()
	shops()
	shared()
	await solo()
	await windows()
	print("Satchel failures ",failures)
	quit(1 if failures else 0)

# How spaces are counted, and what a full bag does and does not stop.
func limits():
	var b := fresh()
	check(b.spaces()==8 and b.used()==0,"everyone starts with eight spaces")
	b.bag = {"grain":10}
	check(b.used()==1 and b.room_for("grain"),"ten of a good share a space")
	b.add("grain")
	check(b.used()==2,"the eleventh takes another")
	b.bag = {"grain":61,"crown":1}
	check(b.used()==8 and b.room_for("grain") and not b.room_for("silk") and not b.room_for("tide"),"a full bag still tops up its stacks")
	var got := b.gather(["silk","grain","grain","tide"])
	check(got.taken=={"grain":2} and got.left==["silk","tide"] and b.bag.grain==63,"takes what fits and leaves the rest")
	got = b.gather(["crown"])
	check(got.taken.is_empty() and got.left==["crown"],"nobody carries two of a garment")
	# Everything that can be picked up and sold has a picture (0.48).
	for id in Book.PRICES:
		check(preload("res://vellum.gd").PICTURES.has(id),"a picture for "+id)
	# Clothing: a full bag stops taking off, never changing over.
	b.bag = {"grain":70,"rust":1}
	check(b.used()==8 and not b.change("flax",true) and b.worn.Shirt=="flax","no room to take a shirt off")
	check(b.full_line() in b.fight.events,"and it says why")
	check(b.change("rust",false) and b.worn.Shirt=="rust" and b.bag.flax==1 and b.used()==8,"changing shirts always fits")
	# Gifts are never lost.
	b.visits = ["moonpool_raw"] if Book.RAW_STONE=="moonpool_raw" else [Book.RAW_STONE]
	b.reviewing = "Healer"
	check(b.choose("Healer") and b.used()>=8,"a pledge goes through with a full bag")
	# Setting down.
	b.bag = {"grain":5,"rust":1}
	check(b.set_down("rust",false).is_empty() and b.set_down("silk",true).is_empty() and b.set_down("nonsense",true).is_empty(),"clothing and what you lack stay put")
	check(b.set_down("grain",false)==["grain"] and b.bag.grain==4,"set one down")
	check(b.set_down("grain",true).size()==4 and not b.bag.has("grain"),"set all down")

func larger():
	var b := fresh()
	b.glints = 199
	check(b.bag_wants("canvas_pack")=="glints" and not b.buy_bag("quay","canvas_pack") and b.glints==199,"too dear")
	b.glints = 1100
	check(not b.buy_bag("loom","canvas_pack") and not b.buy_bag("quay","satchel") and not b.buy_bag("quay","nonsense"),"only from the maker, only larger")
	check(b.bag_wants("hide_pack")=="hound_hide","hides wanted")
	b.bag = {"hound_hide":5}
	check(b.buy_bag("quay","canvas_pack") and b.spaces()==14 and b.glints==900 and b.bag.hound_hide==5,"canvas pack")
	check(b.buy_bag("quay","hide_pack") and b.spaces()==20 and b.glints==100 and b.bag.hound_hide==1,"hide pack takes its hides")
	check(b.bag_wants("canvas_pack")=="small" and not b.buy_bag("quay","canvas_pack") and b.pack=="hide_pack","never a smaller one")
	check(not b.larger_bag() and "Tarn" not in b.full_line(),"the advice stops naming a larger pack")

func saves():
	var b := fresh()
	check(not b.record().has("pack"),"a first satchel is not written")
	b.file = "user://satchel-save.json"
	b.pack = "hide_pack"
	b.bag = {"grain":12,"silk":3}
	check(b.save(),"save")
	var c := fresh()
	check(c.restore(b.file) and c.pack=="hide_pack" and c.bag==b.bag,"round trip")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	check(d.version==c.archive.NEWEST,"the current archive version")
	# From before the limit: far too much, and nothing about a bag.
	d.erase("pack")
	d.bag = {"grain":900.0,"silk":70.0,"crown":1.0}
	check(c.archive.valid(d,c.ITEMS,c.LESSONS),"an overfull older save is valid")
	var old := fresh()
	old.restore_record(d)
	check(old.pack=="satchel" and old.bag.grain==900 and old.used()>old.spaces(),"and loses nothing")
	check(old.trade("factor","grain",900) and old.glints==1800 and old.used()==8,"and can be sold down")
	d.pack = "sack_of_holding"
	old.restore_record(d)
	check(old.pack=="satchel","an unknown bag is the first one")
	d.pack = 7.0
	check(not c.archive.valid(d,c.ITEMS,c.LESSONS),"a bag that is not a name is refused")

func shops():
	var b := fresh()
	b.bag = {"grain":7,"silk":1}
	check(not b.trade("factor","grain",8) and not b.trade("factor","grain",0) and not b.trade("factor","grain",-3) and b.bag.grain==7 and b.glints==0,"cannot sell more than you have, or less than one")
	var said: Dictionary = Services.answer(b,"factor","all grain",true)
	check(b.glints==14 and not b.bag.has("grain") and "14 glints" in said.message,"sell every one")
	said = Services.answer(b,"factor","all grain",true)
	check(b.glints==14 and said.message.begins_with("Bring some"),"none left")
	for key in ["all ","all tide","all nonsense","all all silk"]:
		Services.answer(b,"factor",key,true)
	Services.answer(b,"loom","all silk",true)
	check(b.glints==14 and b.bag=={"silk":1},"nothing else is bought that way")
	check("Hound" in Book.ITEMS.hound_hide.title and "4 hound hide" in Services.answer(b,"quay","hide_pack",true).message,"told what a pack still needs")
	Services.answer(b,"loom","canvas_pack",true)
	check(b.pack=="satchel","a clothier sells no packs")
	b.glints = 215
	check("Canvas pack" in Services.answer(b,"quay","canvas_pack",true).message and b.spaces()==14 and b.glints==15,"buy a pack by talking")
	b.bag = {"grain":140}
	var refused: String = Services.answer(b,"quay","rust",true).message
	check(b.glints==15 and not b.bag.has("rust") and "room" in refused,"no room for a new shirt, and nothing charged")
	# Boots aren't sold to whoever can't wear them: there is no bringing them back.
	for body in ["human_m","fen_f","halfling_f","halfling_m","thoom_f","thoom_m"]:
		b = fresh()
		b.body = body
		b.glints = 15
		var bare: bool = body.left(-2) in ["halfling","thoom"]
		said = Services.answer(b,"quay","surf",true)
		check(b.bag.has("surf")!=bare and b.glints==(15 if bare else 0) and (said.message==Content.hint("no_boots"))==bare,"surf boots for %s: %s" % [body,said.message])
	# The creator's, 2 January 2027: a mantle is to stand for something.
	check(not Book.STOCK.values().any(func(wares): return wares.keys().any(func(id): return Book.ITEMS[id].slot=="Mantle")),"no mantle or cape in any shop")

func beside(m,id: String) -> Vector2:
	return m.resume(Residents.PEOPLE[id].place+Vector2(1.2,0))

# The server decides all of it. Goods pass from hand to hand by the ground.
func shared():
	var m := preload("res://motion.gd").new()
	var w = World.new(m)
	w.join("Mara",2)
	w.join("Thorn",3)
	var a = w.people.Mara
	var t = w.people.Thorn
	t.fight.motion.point = m.resume(a.fight.motion.point+Vector2(1,0))
	a.book.bag = {"grain":24,"rust":1}
	w.action(a,1,"drop","grain","one")
	check(w.drops.size()==1 and a.book.bag.grain==23,"one set down")
	w.action(a,2,"drop","grain","all")
	check(w.drops.size()==1 and w.drops.values()[0].items.size()==24 and not a.book.bag.has("grain"),"the same spot, the same pile")
	w.action(a,3,"drop","grain","all")
	w.action(a,4,"drop","rust","all")
	w.action(a,5,"drop","crown","one")
	w.action(a,6,"drop","nonsense","all")
	w.action(a,7,"drop","grain","-3")
	check(w.drops.values()[0].items.size()==24 and a.book.bag=={"rust":1},"nothing from nothing")
	t.book.bag = {"silk":70}
	w.action(t,1,"gather","","")
	check(t.book.bag.grain==10 and w.drops.values()[0].items.size()==14,"Thorn takes what fits; the rest stays")
	check(t.fight.events.has("+ 10  Sun barley") and t.book.full_line() in t.fight.events,"told once each")
	t.fight.events.clear()
	w.action(t,2,"gather","","")
	check(t.book.bag.grain==10 and w.drops.values()[0].items.size()==14,"and cannot take more")
	w.action(a,8,"gather","","")
	check(a.book.bag.grain==14 and w.drops.is_empty(),"Mara takes back the rest")
	# Piles are few, and only the nearest are sent.
	a.book.bag = {"grain":40}
	var home: Vector2 = a.fight.motion.point
	for i in 9:
		a.fight.motion.point = home+Vector2(2*i,0)
		w.action(a,20+i,"drop","grain","one")
	check(w.drops.size()==World.PILES and a.book.bag.grain==40-World.PILES,"no carpet of piles")
	for i in 60:
		w.drops[1000+i] = {"point":home+Vector2(0,.1*i),"items":["grain"],"until":w.tick+900}
	a.fight.motion.point = home
	var seen: Dictionary = w.snapshot(a)[3]
	check(seen.size()==World.PILES_SEEN and seen.has(1000) and not seen.has(1059),"the nearest piles are sent")
	check(Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(a),w.habitat.actors),w.habitat.actors)[3].size()==World.PILES_SEEN,"through the wire")
	w.drops.clear()
	# Not while fallen, and not indoors upstairs.
	a.fight.player.health = 0
	w.action(a,40,"drop","grain","all")
	check(w.drops.is_empty(),"the fallen set nothing down")
	a.fight.player.health = 50
	a.fight.motion.storey = 1
	w.action(a,41,"drop","grain","all")
	check(w.drops.is_empty() and a.book.bag.has("grain"),"not upstairs")
	a.fight.motion.storey = 0
	# A pile goes in the end.
	w.action(a,42,"drop","grain","all")
	w.drops.values()[0].until = w.tick
	w.step()
	check(w.drops.is_empty(),"left lying, it is gone")
	# What the client is told.
	var view: Dictionary = a.book.view()
	var client := fresh()
	client.restore_view(bytes_to_var(var_to_bytes(view)))
	check(client.pack=="satchel" and client.spaces()==8,"the client knows its bag")
	a.book.pack = "canvas_pack"
	client.restore_view(bytes_to_var(var_to_bytes(a.book.view())))
	check(client.spaces()==14,"and a new one")

func key(scene,code: Key):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	scene._unhandled_input(e)

# Solo play follows the same rules, and E does the sensible thing.
func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	scene.motion.point = beside(scene.motion,"factor")
	b.bag = {"grain":71,"silk":3}
	b.gather([])
	scene.refresh()
	check(b.used()==9,"overfull to begin with")
	scene.mark_bundle(scene.motion.point,["quill","grain"])
	scene.update_actions(0)
	check("Gather" in scene.action.text,"a new pile comes first")
	scene.interact()
	check(scene.bundles.size()==1 and scene.bundles[0].items==["quill"] and b.bag.grain==72,"the barley tops up a stack; the quill waits")
	scene.update_actions(0)
	check("Nib" in scene.action.text,"a pile you cannot carry does not keep you from Nib")
	scene.interact()
	check(scene.talk.visible and scene.talk.speaker=="factor","E speaks to Nib")
	scene.interact()
	check(not scene.talk.visible,"E says farewell")
	scene.set_down("silk",true)
	check(scene.bundles.size()==2 and scene.bundles[1].items==["silk","silk","silk"] and not b.bag.has("silk"),"set down beside you")
	scene.update_actions(0)
	check("Nib" in scene.action.text,"what you set down does not leap back up")
	b.bag.grain = 20
	scene.refresh()
	scene.update_actions(0)
	check("Gather" in scene.action.text,"with room again the quill is worth trying")
	scene.interact()
	check(scene.bundles.is_empty() and b.bag=={"grain":20,"quill":1,"silk":3},"everything gathered, nothing lost")
	# Selling by number key, with rows that keep their places.
	scene.interact()
	await process_frame
	var talk = scene.talk
	check(talk.picks.slice(0,5)==["crown","torch","grain","silk","quill"],"choices are numbered in reading order (%s)" % [talk.picks])
	key(scene,KEY_3)
	check(b.bag.grain==19 and b.glints==2,"3 sells one barley")
	var every: Rect2 = talk.choices.find_key("all grain")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = every.get_center()
	talk._gui_input(click)
	check(not b.bag.has("grain") and b.glints==40,"the rest in one click")
	await process_frame
	check(talk.picks.slice(0,5)==["crown","torch","grain","silk","quill"] and talk.choices.find_key("all grain")==null,"the empty row stays, without buttons")
	talk._gui_input(click)
	check(b.glints==40,"a second click on it does nothing")
	key(scene,KEY_9)
	check(talk.visible,"a number with no row does nothing")
	talk.hide()
	scene.queue_free()
	await process_frame

# The window's pages (satchel.gd), without a display.
func windows():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	var panel = scene.panel
	b.bag = {"grain":23,"dusk":1,"ember":1}
	scene.refresh()
	check(panel.tabs()==["character","satchel","keys"] and scene.dock.pages()==["character","satchel","keys","abilities","ledger","map","system"] and scene.windows.of("travelers")==null,"no travelers page alone")
	key(scene,KEY_O)
	check(not scene.windows.any(),"O does nothing alone")
	key(scene,KEY_C)
	await process_frame
	check(panel.visible and panel.page=="character" and panel.part=="Mantle","C opens the character page")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = panel.controls.find_key(["dusk","wear"]).get_center()
	panel._gui_input(click)
	check(b.worn.Mantle=="dusk","wear a mantle from the character page")
	await process_frame
	click.position = panel.controls.find_key(["Shirt","part"]).get_center()
	panel._gui_input(click)
	await process_frame
	check(panel.part=="Shirt" and panel.controls.find_key(["flax","bare"])!=null,"look at another place")
	key(scene,KEY_I)
	await process_frame
	check(panel.page=="satchel" and panel.cells().map(func(c): return [c.id,c.count])==[["ember",1],["grain",10],["grain",10],["grain",3]],"garments first, then stacks (%s)" % [panel.cells()])
	click.position = panel.slots.find_key(["grain",false]).get_center()
	panel._gui_input(click)
	await process_frame
	click.position = panel.controls.find_key(["grain","one"]).get_center()
	panel._gui_input(click)
	check(b.bag.grain==22 and scene.bundles.size()==1,"set one down from the page")
	click.position = panel.slots.find_key(["ember",false]).get_center()
	click.double_click = true
	panel._gui_input(click)
	check(b.worn.Mantle=="ember" and b.bag.has("dusk"),"double-click wears it")
	click.double_click = false
	# The torch (0.46) hangs at the belt, whatever else is carried.
	await process_frame
	b.bag = {"grain":80,"torch":1}
	scene.refresh()
	check(b.used()==8 and panel.cells().all(func(c): return c.id!="torch"),"a torch takes no space")
	await process_frame
	click.position = panel.slots.find_key(["torch",false]).get_center()
	panel._gui_input(click)
	await process_frame
	click.position = panel.controls.find_key(["Right","hold"]).get_center()
	panel._gui_input(click)
	check(b.worn.Right=="torch","light it in the right hand")
	await process_frame
	click.position = panel.controls.find_key(["","hold"]).get_center()
	panel._gui_input(click)
	check(b.worn.Right=="" and b.bag.torch==1,"and put it out with a full satchel")
	key(scene,KEY_C)
	await process_frame
	click.position = panel.controls.find_key(["Left hand","part"]).get_center()
	panel._gui_input(click)
	await process_frame
	click.position = panel.controls.find_key(["Left","hold"]).get_center()
	panel._gui_input(click)
	check(b.worn.Left=="torch","or from the character page")
	b.profession = "Healer"
	await process_frame
	panel.queue_redraw()
	await process_frame
	click.position = panel.controls.find_key(["","stone"]).get_center()
	panel._gui_input(click)
	check(b.stone and b.worn.Left=="" and b.worn.Right=="torch","a moonstone sends the torch to the other hand")
	await process_frame
	click.position = panel.controls.find_key(["","stone"]).get_center()
	panel._gui_input(click)
	check(not b.stone and b.worn.Right=="torch","and an empty hand stows it")
	b.profession = "Traveller"
	key(scene,KEY_L)
	var skills = scene.windows.skills
	check(skills.visible and skills.page=="ledger" and panel.visible and panel.page=="character","L opens the ledger beside it")
	key(scene,KEY_A)
	check(skills.visible and skills.page=="abilities","A turns the page there")
	key(scene,KEY_A)
	check(not skills.visible and panel.visible,"A again closes it, and that alone")
	key(scene,KEY_C)
	check(not scene.windows.any(),"and C the other")
	for size in [Vector2(1280,720),Vector2(1280,800),Vector2(1720,720)]:
		scene.get_window().size = size
		await process_frame
		var view: Vector2 = scene.get_viewport().get_visible_rect().size
		var window := Rect2(panel.position,panel.size)
		var dock := Rect2(scene.dock.position,scene.dock.size)
		var talk := Rect2(scene.talk.position,Vector2(scene.talk.WIDE,scene.talk.MOST))
		check(Rect2(Vector2.ZERO,view).encloses(window) and Rect2(Vector2.ZERO,view).encloses(dock) and Rect2(Vector2.ZERO,view).encloses(talk),"inside the screen at %s" % size)
		check(not window.intersects(dock) and not talk.intersects(dock) and talk.position.x>view.x*.5+100,"apart from each other and clear of the middle at %s" % size)
	# Whatever the cursor rests on says what it is: the weapon and the ember too.
	b.profession = "Healer"
	b.stone = true
	key(scene,KEY_I)
	for i in 3:
		await process_frame
	var over := []
	for rect in panel.slots:
		over.append(panel.slots[rect][0])
		check(panel._get_tooltip(rect.get_center())!="" or over[-1]=="","%s says what it is" % over[-1])
	check("sword" in over and "stone" in over,"weapon and ember among them (%s)" % [over])
	panel.toggle()
	# Everything in any bag there is has a cell to be drawn in.
	for id in Book.BAGS:
		b.pack = id
		check(b.spaces()<=panel.rows()*6,"the grid holds a full "+id)
	scene.queue_free()
	await process_frame
