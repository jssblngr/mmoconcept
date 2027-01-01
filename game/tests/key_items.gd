# Key items and the separate windows (0.109, key_items.gd, windows.gd): what is said
# of a thing before and after its owner has been asked, past midnight and as a client
# sees it, the coal, that every thing has a picture, the page itself, and how the
# windows stand beside one another.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/key_items.gd
extends SceneTree

const KeyItems = preload("res://key_items.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Vellum = preload("res://vellum.gd")
const Protocol = preload("res://protocol.gd")
const Services = preload("res://services.gd")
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
	pictures()
	w = World.new(Motion.new(),"user://keys/")
	w.habitat.only([])
	w.join("Mara",1)
	w.people.Mara.book.visits.append_array(Needs.DATA.residents.keys())
	told()
	fetched()
	tovin()
	coal()
	tools()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	await page()
	await side_by_side()
	await any_screen()
	print("Key item failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ every thing there is

func everything() -> Array:
	var out := [Needs.DATA.quiet]
	for id in Needs.DATA.residents:
		out.append_array(Needs.DATA.residents[id].needs)
	return out

func pictures():
	var drawn := {}
	for need in everything():
		var name_: String = KeyItems.KEY+need.thing
		check(Vellum.PICTURES.has(name_) and Vellum.picture(name_)!=null,"a picture of %s" % need.title)
		check(not drawn.has(Vellum.PICTURES.get(name_)),"and its own, %s" % need.title)
		drawn[Vellum.PICTURES.get(name_)] = true
		check(need.has("color") or KeyItems.TINTS.has(need.thing),"and a colour for %s" % need.title)
	check(Vellum.picture(KeyItems.KEY+KeyItems.COAL)!=null and Vellum.picture("keys")!=null,"the coal too, and the page")
	for thing in KeyItems.TINTS:
		check(not Needs.need_by(thing).is_empty(),"nothing left over: %s" % thing)

# ------------------------------------------------------------ travellers on a server

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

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

func day_with(kind: String) -> Array:
	for day in range(floori(w.clock.day)+2,floori(w.clock.day)+400):
		var all := Needs.today(day)
		for id in all:
			if all[id].has(kind):
				return [day,id,all[id]]
	return []

func dawn(day: int):
	w.clock.day = day+.3
	w.clock.hour = 7.2
	for g in w.people.values():
		w.turned_over(g)

# What a client would show, which has to be the same.
func both(g,day: int,label: String):
	var view: Dictionary = Protocol.read_message(Protocol.message(Protocol.S_RECORD,[g.book.view(),[],{},""]))[0]
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(view)
	check(KeyItems.carried(client)==KeyItems.carried(g.book) and KeyItems.wanted(client,day)==KeyItems.wanted(g.book,day),"a client sees the same: "+label)

func told():
	var g = w.people.Mara
	var got := day_with("place")
	dawn(got[0])
	var id: String = got[1]
	var need: Dictionary = got[2]
	check(KeyItems.carried(g.book).is_empty() and KeyItems.wanted(g.book,got[0]).is_empty() and KeyItems.count(g.book)==0,"nothing to begin with")
	# Found before anybody spoke of it.
	stand(g,Needs.at(need))
	act(g,"find")
	var mine := KeyItems.carried(g.book)
	check(mine.size()==1 and mine[0].id==need.thing and mine[0].who=="" and mine[0].line==KeyItems.NOBODY and mine[0].note==KeyItems.ASK_ABOUT,"somebody's, and no more than that (%s)" % [mine])
	check(KeyItems.called(id) not in str(mine) and need.tell not in str(mine),"no name given away")
	both(g,got[0],"found")
	# They say that they miss it.
	meet(g,id)
	act(g,"answer",id,Needs.ASK)
	mine = KeyItems.carried(g.book)
	check(mine[0].who==id and mine[0].line=="For "+KeyItems.called(id) and need.tell in mine[0].note,"then it says whose, and what they said (%s)" % [mine])
	check(KeyItems.trade(id)!="" and KeyItems.trade("")=="","and what they do")
	check(KeyItems.wanted(g.book,got[0]).is_empty(),"nothing left to find")
	both(g,got[0],"asked")
	# Past the first midnight it is still in the pocket, so it still says for whom.
	dawn(got[0]+1)
	check(KeyItems.carried(g.book).size()==1 and KeyItems.carried(g.book)[0].who==id,"remembered past midnight")
	both(g,got[0]+1,"past midnight")
	meet(g,id)
	act(g,"answer",id,Needs.GIVE)
	check(KeyItems.carried(g.book).is_empty() and KeyItems.wanted(g.book,got[0]+1).is_empty(),"handed over, and gone from the page")
	dawn(got[0]+2)
	check(g.book.errands==Needs.blank(),"and nothing of it is kept after that")
	# The save keeps both, and one from before this version is read as it was.
	got = day_with("place")
	dawn(got[0])
	meet(g,got[1])
	act(g,"answer",got[1],Needs.ASK)
	var list := KeyItems.wanted(g.book,got[0])
	check(list.size()==1 and list[0].id==got[2].thing and list[0].who==got[1] and got[2].tell in list[0].note and got[2].place[2] in list[0].note,"asked for and not yet found: who, what and where (%s)" % [list])
	check(KeyItems.count(g.book)==0,"which is not in the pocket")
	both(g,got[0],"still to find")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(g.book.record()))
	var again := Book.new()
	again.bind(Encounter.new())
	again.restore_record(saved)
	check(KeyItems.wanted(again,got[0])==list,"kept in the save")
	dawn(got[0]+1)
	check(KeyItems.wanted(g.book,got[0]+1).is_empty() and g.book.errands.asked.is_empty(),"what was only asked for is over at midnight, as before")

# Something that somebody else has.
func fetched():
	var g = w.people.Mara
	var got := day_with("from")
	dawn(got[0])
	meet(g,got[1])
	act(g,"answer",got[1],Needs.ASK)
	check(KeyItems.wanted(g.book,got[0]).map(func(one): return one.id)==[got[2].thing],"wanted until it is fetched")
	meet(g,got[2].from)
	act(g,"answer",got[2].from,Needs.FETCH+got[1])
	var mine := KeyItems.carried(g.book)
	check(mine.size()==1 and mine[0].who==got[1] and KeyItems.wanted(g.book,got[0]).is_empty(),"then it is in the pocket, for them")
	both(g,got[0],"fetched")
	g.book.errands = Needs.blank()

# Nobody asks for the cup, but whoever pours it says whom it is for.
func tovin():
	var g = w.people.Mara
	g.book.errands.held[Needs.DATA.quiet.thing] = floori(w.clock.day)
	var mine := KeyItems.carried(g.book)
	check(mine.size()==1 and mine[0].who==Needs.DATA.quiet.resident and Needs.DATA.quiet.handed in mine[0].note,"for him (%s)" % [mine])
	both(g,floori(w.clock.day),"a cup")
	g.book.errands = Needs.blank()

func coal():
	var g = w.people.Mara
	var day := floori(w.clock.day)
	var notes := {}
	for warmth in Coal.enough()+1:
		g.book.coal = warmth
		var mine := KeyItems.carried(g.book)
		check(mine.size()==1 and mine[0].id==KeyItems.COAL and mine[0].title==KeyItems.capital(Coal.title(g.book)) and mine[0].line=="From "+KeyItems.called("care"),"the coal, and from whom")
		notes[mine[0].note] = true
		both(g,day,"coal %d" % warmth)
	check(notes.size()>1 and notes.keys().all(func(note): return note.length()<230),"it says how awake it is, in words that fit")
	g.book.coal = Coal.NONE
	g.book.visits.append(Coal.LIT)
	var lit := KeyItems.carried(g.book)
	check(lit.size()==1 and lit[0].line=="For "+KeyItems.called("care"),"lit, it is to be shown to her (%s)" % [lit])
	both(g,day,"lit")
	g.book.visits.erase(Coal.LIT)

# A loan is a mark on the traveller, so this is the only place that shows it.
func tools():
	var g = w.people.Mara
	var day := floori(w.clock.day)
	check(KeyItems.tools(g.book).is_empty() and KeyItems.summary(g.book)=="","nothing lent yet")
	meet(g,"quay")
	act(g,"answer","quay",Services.ROD_TOPIC)
	var mine := KeyItems.tools(g.book)
	check(mine.size()==1 and mine[0].id=="rod" and mine[0].line=="Lent by "+KeyItems.called("quay"),"Tarn's rod, and who lent it (%s)" % [mine])
	check(KeyItems.summary(g.book)=="1 lent to you" and KeyItems.count(g.book)==0,"the satchel says so, and the button doesn't count it for ever (%s)" % KeyItems.summary(g.book))
	both(g,day,"a rod")
	g.book.glints = 50
	meet(g,"quay")
	act(g,"answer","quay","ash_rod")
	check(KeyItems.tools(g.book).map(func(one): return one.id)==["rod","ash_rod"] and "better" in KeyItems.tools(g.book)[0].note,"his better one too (%s)" % [KeyItems.tools(g.book)])
	meet(g,Services.ARCHER)
	act(g,"answer",Services.ARCHER,Services.BOW_TOPIC)
	meet(g,"master")
	act(g,"answer","master","hilt")
	mine = KeyItems.tools(g.book)
	check(mine.map(func(one): return one.id)==["rod","ash_rod","bow","hilt"],"the bow and the hilt (%s)" % [mine.map(func(one): return one.id)])
	check(mine.all(func(one): return one.picture=="bow" or Vellum.picture(one.picture)!=null),"with pictures")
	both(g,day,"all tools")
	act(g,"answer","master","hilt")
	check(KeyItems.tools(g.book).size()==3,"and the hilt is gone when it is given back")
	check("3 lent" not in KeyItems.summary(g.book) and "2 lent to you, 1 bought" in KeyItems.summary(g.book),"lent and bought told apart (%s)" % KeyItems.summary(g.book))

# ------------------------------------------------------------ the page

func key(code: int):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	scene._unhandled_input(event)

func settle():
	for i in 3:
		await process_frame

func click(window,at: Vector2):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	window._gui_input(event)

func page():
	var panel = scene.panel
	var b = scene.book
	key(KEY_K)
	await settle()
	check(panel.visible and panel.page=="keys" and panel.controls.is_empty(),"K opens the page, with nothing on it yet")
	check("Nothing" in scene.dock._get_tooltip(scene.dock.spot(2).get_center()),"and its button says so")
	# As many as anybody could have at once: one of everything.
	var day: int = scene.today()
	var all: Dictionary = Needs.today(day)
	b.coal = 1
	b.visits.append_array(["rod","ash_rod","training_bow","weighted_hilt"])
	for id in Needs.DATA.residents:
		b.errands.held[Needs.DATA.residents[id].needs[0].thing] = day
		b.errands.asked[id] = day
	scene.refresh()
	await settle()
	var rects: Array = panel.controls.keys()
	check(rects.size()==5+Needs.DATA.residents.size(),"a place for each (%d)" % rects.size())
	var foot := Rect2(panel.LEFT,panel.HIGH-18-panel.PAD,panel.ACROSS,panel.PAD)
	for i in rects.size():
		check(Rect2(Vector2.ZERO,panel.size).encloses(rects[i]) and not rects[i].intersects(foot) and rects[i].size.y>=20,"each in its place (%s)" % rects[i])
		for j in i:
			check(not rects[i].intersects(rects[j]),"and not over another")
	# Some in the pocket, the rest still to find.
	b.errands.held.clear()
	for id in ["rod","ash_rod","training_bow","weighted_hilt"]:
		b.visits.erase(id)
	var first: String = all.keys()[0]
	b.errands.held[all[first].thing] = day
	scene.refresh()
	await settle()
	check(panel.controls.size()==1+all.size(),"what is in the pocket, and what is still to find (%d of %d)" % [panel.controls.size(),1+all.size()])
	var last: String = all[all.keys()[-1]].thing
	click(panel,panel.controls.find_key([last,"look"]).get_center())
	check(panel.looked_at==last,"a click chooses one")
	check(scene.dock._get_tooltip(scene.dock.spot(2).get_center()).split("\n").size()==3,"the button names both that are carried")
	# The satchel leads there.
	key(KEY_I)
	await settle()
	check(panel.page=="satchel" and panel.controls.find_key(["keys","page"])!=null,"the satchel says how many there are")
	check(panel.measure("12 key items in your pocket, 3 lent to you, 1 bought  ›",12)<panel.ACROSS-16,"with room for the words")
	click(panel,panel.controls.find_key(["keys","page"]).get_center())
	check(panel.page=="keys","and turns to them")
	# Alone: picking one up says where it went, once.
	key(KEY_K)
	b.errands = Needs.blank()
	b.coal = Coal.NONE
	scene.refresh()
	check(not scene.hud.tidings.said("log").any(func(line): return "key items" in line),"not before there is one")
	var there := 0
	for id in all:
		if all[id].has("place"):
			scene.motion.ensure_at(Needs.at(all[id]))
			scene.motion.point = Needs.at(all[id])
			scene.motion.storey = 0
			scene.pick_up()
			await settle()
			there += 1
			check(b.errands.held.has(all[id].thing) and KeyItems.count(b)==there,"picked up")
	if there:
		await settle()
		check(scene.hud.tidings.said("log").filter(func(line): return "key items" in line).size()==1,"and the log says where it went, once (%s)" % [scene.hud.tidings.said("log")])
	b.errands = Needs.blank()
	scene.refresh()
	# Command-K is for the system.
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_K
	event.meta_pressed = true
	event.ctrl_pressed = true
	scene._unhandled_input(event)
	check(not scene.windows.any(),"with Command held K does nothing")

# ------------------------------------------------------------ the windows

func apart():
	var open: Array = scene.windows.opened
	var view := Rect2(Vector2.ZERO,scene.get_viewport().get_visible_rect().size)
	for i in open.size():
		var one: Rect2 = open[i].get_global_rect()
		check(view.encloses(one) and one.position.x>=scene.windows.GAUGES,"%s is on the screen and clear of the gauges (%s in %s)" % [open[i].page,one,view.size])
		check(not one.intersects(Rect2(scene.dock.global_position,scene.dock.size)),"and of the buttons")
		for j in i:
			check(not one.intersects(open[j].get_global_rect()),"%s and %s stand apart" % [open[i].page,open[j].page])

func showing() -> Array:
	return scene.windows.opened.map(func(window): return window.page)

func side_by_side():
	var windows = scene.windows
	check(windows.all.map(func(window): return window.own)==[["character","satchel","keys"],["abilities","ledger"],["map"],["travelers"]],"what belongs together")
	# Every two of them fit on the smallest screen.
	var keys := {"satchel":KEY_I,"ledger":KEY_L,"map":KEY_M}
	for one in keys:
		for other in keys:
			if one==other:
				continue
			key(keys[one])
			key(keys[other])
			await settle()
			check(showing()==[one,other],"%s and then %s, side by side (%s)" % [one,other,showing()])
			apart()
			check(scene.dock.showing(one) and scene.dock.showing(other),"both buttons are lit")
			key(keys[one])
			await settle()
			check(showing()==[other] and is_equal_approx(windows.opened[0].get_global_rect().end.x,scene.get_viewport().get_visible_rect().size.x-windows.EDGE),"and the other moves up")
			key(keys[other])
			check(not windows.any(),"until both are closed")
	# A third takes the place of whichever has been open longest.
	for code in [KEY_I,KEY_L,KEY_M]:
		key(code)
	await settle()
	check(showing()==["ledger","map"],"room is made for a third (%s)" % [showing()])
	apart()
	# A page of a window that is open only turns it.
	key(KEY_A)
	check(showing()==["abilities","map"],"A turns the page")
	key(KEY_ESCAPE)
	check(not windows.any() and not scene.system.visible,"Escape closes them all, and no more")
	# The chest needs the room of two.
	key(KEY_M)
	scene.panel.unlock(true)
	await settle()
	check(showing()==["satchel"] and scene.panel.by_chest,"the sea chest opens in place of the map")
	apart()
	key(KEY_L)
	await settle()
	check(showing()==["ledger"] and not scene.panel.by_chest,"and closes for the ledger (%s)" % [showing()])
	windows.close()
	# A conversation and the System window take their place.
	key(KEY_I)
	key(KEY_M)
	scene.open_page("system")
	check(scene.system.visible and not windows.any(),"System closes both")
	key(KEY_I)
	check(not scene.system.visible and showing()==["satchel"],"and gives way")
	windows.close()
	# Key items leave the hands as they are, like the map.
	scene.following = true
	key(KEY_K)
	check(scene.following,"K doesn't stop you")
	scene.stop()
	windows.close()

func any_screen():
	for size in [Vector2i(1280,720),Vector2i(1280,800),Vector2i(1720,720),Vector2i(2560,1080)]:
		scene.get_window().size = size
		await settle()
		for code in [KEY_K,KEY_L,KEY_M]:
			key(code)
		await settle()
		apart()
		var right: float = scene.dock.spot(scene.dock.pages().size()-1).end.x
		check(is_equal_approx(right,scene.dock.size.x) and scene.dock.global_position.x>scene.bar.get_global_rect().end.x,"the buttons stop short of the bar at %s (%s, %s)" % [size,scene.dock.get_global_rect(),scene.bar.get_global_rect()])
		scene.windows.close()
	scene.get_window().size = Vector2i(1280,720)
