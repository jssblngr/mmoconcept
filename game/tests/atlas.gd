# 0.55 the traveller's map: which part each owned map clears, how they are
# bought, earned, saved and sent, the gold marker, and the page itself.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/atlas.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const World = preload("res://world.gd")
const Services = preload("res://services.gd")
const Encounter = preload("res://encounter.gd")
const Content = preload("res://content.gd")
const Residents = preload("res://residents.gd")
const Atlas = preload("res://atlas.gd")
const Motion = preload("res://motion.gd")
const Hearsay = preload("res://hearsay.gd")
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
	painting()
	owning()
	far()
	saving()
	faults()
	shared()
	await page()
	await talking()
	print("Atlas failures ",failures)
	quit(1 if failures else 0)

# The built land lies on the painting where the painting shows it.
func painting():
	var seen := {}
	for spot in [
			[Vector2(1440,3936),"pebblewick","the font"],[Vector2(1333,3928),"pebblewick","the pier"],
			[Vector2(1900,3920),"pebblewick","the East Road"],
			[Vector2(1660,4560),"north_farms","North Farms"],[Vector2(1748,4970),"north_farms","the hive's mouth"],
			[Vector2(1560,3480),"south_farms","South Farms"],[Vector2(1800,2950),"south_farms","its far end"],
			[Vector2(960,5600),"moonpool","North Beach"],[Vector2(1440,6048),"moonpool","the Moonpool"],
			[Vector2(3767,3882),"east_road","the halfway fire"],[Vector2(4645,3858),"east_road","Chum’s Toll"],[Vector2(5508,4190),"east_road","Fort Rostock"],
			[Vector2(3860,6720),"cedarhearth","Cedarhearth"],[Vector2(4640,6166),"cedarhearth","the logging camp"],[Vector2(5236,5722),"cedarhearth","Talon Bend"],
			[Vector2(4380,1760),"tamarak","Tamarak"],[Vector2(4608,1712),"tamarak","the shallows"],[Vector2(3600,2560),"tamarak","the Low Meads"],
			[Vector2(2258,1677),"south_wood","the charcoal fire"],[Vector2(2050,1500),"south_wood","the Southern Forest"],
			[Vector2(2300,6500),"north_wood","the North Moor"],[Vector2(4690,7543),"north_wood","the Notch"],[Vector2(5365,8799),"north_wood","the Jam"],
			[Vector2(6104,9624),"longreach","Sinners Refuge"],[Vector2(5562,10334),"longreach","the Last Bench"],[Vector2(6862,9884),"longreach","the east bank"],
			# What nobody has drawn, on purpose.
			[Vector2(912,2038),"","Smuggler’s Rest"],[Vector2(835,2038),"","Ebbrock"],
			[Vector2(5560,3120),"","the Blackspruce"],[Vector2(6800,3440),"","the deep woods"]]:
		var part := Atlas.part_at(Atlas.lay(spot[0]))
		check(part==spot[1],"%s is on “%s”, not “%s”" % [spot[2],spot[1],part])
		seen[part] = true
	check(seen.size()==Book.CHARTS.size()+1,"every map has something real on it")
	check(Atlas.lay(Vector2(1440,3936)).distance_to(Vector2(276,700))<3,"the font is among the houses")
	check(Atlas.lay(Vector2(1440,6120)).distance_to(Vector2(240,398))<3,"Pip's islet is the islet")
	# Walking one way never carries the marker back the other way.
	var folds := []
	for x in range(480,2305,96):
		for n in range(1728,6433,96):
			var p := Vector2(x,n)
			var east := Atlas.lay(p+Vector2(20,0))-Atlas.lay(p)
			var north := Atlas.lay(p+Vector2(0,20))-Atlas.lay(p)
			if east.cross(north)>=0:
				folds.append(p)
	check(folds.is_empty(),"the land does not fold over on itself %s" % [folds.slice(0,4)])
	for label in Content.data("maps").labels:
		check(Atlas.part_at(label.at)==label.chart,"“%s” is written on its own map" % label.words)
	check(Atlas.part_at(Vector2(147,162))=="paper" and Atlas.part_at(Vector2(10,10))=="paper","the compass and the frame are never fogged")
	var map = Motion.new().map
	check(Atlas.surface(map,Vector2(12486,3900)).distance_to(Vector2(1748,4975))<1,"down in the hive, the marker waits at its mouth")
	check(Atlas.surface(map,Vector2(12984,3516)).distance_to(Vector2(1846,2961))<1,"in the Old Cut, at the crack")

func owning():
	var b := fresh()
	check(b.owned_charts()==["pebblewick"] and b.charts.is_empty(),"everyone starts with Pebblewick")
	b.glints = 3
	check(not b.buy_chart("reed","south_farms") and b.glints==3,"four glints, not three")
	var said: Dictionary = Services.answer(b,"reed","south_farms",true)
	check("short" in said.message and not b.has_chart("south_farms"),"and Ula says so")
	b.glints = 5
	check(not b.buy_chart("quay","south_farms"),"only from Ula")
	said = Services.answer(b,"reed","south_farms",true)
	check(b.has_chart("south_farms") and b.glints==1 and "South Farms" in said.message,"bought (%s)" % said.message)
	check(b.fight.events.any(func(line): return "M opens it" in line),"the log says how to look at it")
	b.glints = 9
	said = Services.answer(b,"reed","south_farms",true)
	check(b.glints==9 and b.charts==["south_farms"] and "already" in said.message,"nobody buys it twice")
	check(not b.buy_chart("host","north_farms") and not b.buy_chart("","pebblewick") and not b.buy_chart("reed","nowhere"),"the rest are not for sale")
	# Earned.
	check(Services.offers(b,"host").is_empty(),"Orris has no map for a stranger")
	Services.answer(b,"host","map",true)
	check(not b.has_chart("north_farms"),"and asking does not help")
	# What anybody can ask him at any time (barley.gd), and any innkeeper (0.121, hearsay.gd).
	var always := preload("res://barley.gd").offers(b,"host")+[[Hearsay.ASK,Hearsay.DATA.question]]
	b.rats = 3
	said = Services.answer(b,"host","pay",true)
	check(b.paid and b.glints==12 and b.has_chart("north_farms") and "North Farms" in said.message,"paid, with a map (%s)" % said.message)
	check(said.offers==always,"nothing more to ask him, but about the barley and what he has heard: %s" % [said.offers])
	# Paid before there were maps.
	b = fresh()
	b.paid = true
	check(Services.offers(b,"host")==[["map",Services.ASK_MAP]],"someone paid long ago can ask")
	said = Services.answer(b,"host","map",true)
	check(b.has_chart("north_farms") and b.glints==0 and said.offers==always,"and gets it once")

# 0.107: the rest of the Reach, each part from somebody who lives at the edge of it.
func far():
	for deal in [["halfway","east_road",8],["bridgewarden","cedarhearth",10],["eelcatcher","tamarak",10],
			["collier","south_wood",12],["watchman","north_wood",14],["marl","longreach",14]]:
		var b := fresh()
		b.glints = deal[2]-1
		var said: Dictionary = Services.answer(b,deal[0],deal[1],true)
		check("short" in said.message and not b.has_chart(deal[1]) and b.glints==deal[2]-1,"%s is not sold for less" % deal[1])
		b.glints = deal[2]
		Services.answer(b,"reed",deal[1],true)
		check(not b.has_chart(deal[1]),"%s is not Ula's to sell" % deal[1])
		said = Services.answer(b,deal[0],deal[1],true)
		check(b.has_chart(deal[1]) and b.glints==0 and said.message==Book.CHARTS[deal[1]].handed,"%s is sold by %s" % [deal[1],deal[0]])
		check(Content.data("maps").labels.any(func(label): return label.chart==deal[1]),"%s has names on it" % deal[1])

func saving():
	var b := fresh()
	check(not b.record().has("charts"),"nothing new in a save without maps")
	b.charts = ["south_farms"]
	b.file = "user://atlas-test.json"
	check(b.save(),"saved")
	var again := fresh()
	check(again.restore("user://atlas-test.json") and again.charts==["south_farms"],"and read back")
	var record: Dictionary = JSON.parse_string(JSON.stringify(b.record()))
	check(b.archive.valid(record,Book.ITEMS,Book.LESSONS),"a valid save")
	for bad in ["south_farms",{"a":1},[3],[null]]:
		record.charts = bad
		check(not b.archive.valid(record,Book.ITEMS,Book.LESSONS),"%s is not a list of maps" % [bad])
	# A map taken out of maps.json later does no harm.
	b.charts = ["atlantis","south_farms"]
	check(b.owned_charts()==["pebblewick","south_farms"] and not b.has_chart("atlantis"),"an unknown map shows nothing")
	var client := fresh()
	client.restore_view(b.view())
	check(client.owned_charts()==["pebblewick","south_farms"],"a client is told which it owns")

func faults():
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps.json"))
	check(Content.problems_in("maps",raw).is_empty(),"maps.json is sound")
	for fault in [
			[func(d): d.charts.south_farms.seller = "red",'Did you mean "reed"'],
			[func(d): d.charts.south_farms.start = true,"exactly one"],
			[func(d): d.charts.south_farms.color = d.charts.moonpool.color,"same colour"],
			[func(d): d.charts.south_farms.color = "#ffffff","white and black"],
			[func(d): d.charts.south_farms.erase("price"),'"price" is missing'],
			[func(d): d.charts.tamarak.erase("ask"),'"ask" is missing'],
			[func(d): d.charts.pebblewick.erase("start"),'"start": true'],
			[func(d): d.labels[0].place = "peblewick",'Did you mean "pebblewick"'],
			[func(d): d.labels[0].chart = "south",'no chart called'],
			[func(d): d.labels[0].at = [3],"2 numbers"]]:
		var broken: Dictionary = raw.duplicate(true)
		fault[0].call(broken)
		var lines := Content.problems_in("maps",broken)
		check(lines.any(func(line): return fault[1] in line),"%s is reported (%s)" % [fault[1],lines])

# The server decides; a client can only ask, and only of whoever is there.
func shared():
	var world := World.new(Motion.new())
	world.join("Mara",2)
	var g = world.people.Mara
	g.book.glints = 20
	var shore: Vector2 = g.fight.motion.map.residents.reed.at
	g.fight.motion.point = Vector2(1440,3930)
	world.action(g,1,"meet","reed","")
	world.action(g,2,"answer","reed","south_farms")
	check(g.book.charts.is_empty() and g.book.glints==20,"not from across the village")
	g.fight.motion.point = shore+Vector2(1.2,0)
	world.action(g,3,"meet","reed","")
	world.action(g,4,"answer","reed","north_farms")
	check(g.book.charts.is_empty(),"nor one she does not sell")
	world.action(g,5,"answer","reed","south_farms")
	# A long way off it is the same: only of whoever is there.
	world.action(g,6,"answer","halfway","east_road")
	check(g.book.charts==["south_farms"] and g.book.glints==16,"nor of Mab from the shore")
	g.fight.motion.point = g.fight.motion.map.residents.halfway.at+Vector2(1.2,0)
	world.action(g,7,"meet","halfway","")
	world.action(g,8,"answer","halfway","east_road")
	check(g.book.charts==["south_farms","east_road"] and g.book.glints==8,"but from Mab at the fire (%s, %d)" % [g.book.charts,g.book.glints])
	g.book.charts = ["south_farms"]
	g.book.glints = 16
	check(g.book.charts==["south_farms"] and g.book.glints==16 and g.book.view().charts==["south_farms"],"bought on the server (%s)" % [g.book.charts])

func key(scene,code: int):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	scene._unhandled_input(event)

func page():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var panel = scene.windows.chart
	var atlas = panel.atlas
	check(panel.tabs()==["map"] and "map" in scene.dock.pages(),"a button and a window for it")
	scene.following = true
	key(scene,KEY_M)
	await process_frame
	check(panel.visible and panel.page=="map" and atlas.is_visible_in_tree() and scene.following,"M opens it without breaking your stride")
	check(atlas.on_view(Atlas.lay(scene.motion.point)).distance_to(atlas.VIEW.size*.5)<1,"you are in the middle")
	scene.motion.point = Vector2(1660,4560)
	await process_frame
	check(Rect2(Vector2.ZERO,atlas.VIEW.size).grow(-60).has_point(atlas.on_view(Atlas.lay(scene.motion.point))),"and in sight as you go")
	check(atlas.fog_note()=="map_fog","who draws the rest")
	# Who the line under the map sends them to: [where, maps owned, who is named].
	var ula := ["south_farms","moonpool"]
	for ask in [[Vector2(1440,3936),[],"Ula"],[Vector2(1440,3936),ula,""],[Vector2(1660,4560),[],"Orris"],[Vector2(1660,4560),["north_farms"],"Aldous"],
			[Vector2(4645,3858),[],"Mab"],[Vector2(4645,3858),["east_road"],""],[Vector2(4400,1764),[],"Dov"],[Vector2(2050,1500),[],"Wynn"],
			[Vector2(3860,6720),[],"Aldous"],[Vector2(3860,6720),["cedarhearth"],"Tam"],[Vector2(3860,6720),["cedarhearth","north_wood"],""],
			[Vector2(5365,8799),[],"Tam"],[Vector2(5365,8799),["north_wood"],""],[Vector2(6104,9624),[],"Marl"]]:
		scene.motion.point = ask[0]
		scene.book.charts = ask[1].duplicate()
		var line: String = atlas.fog_line()
		check(line.begins_with("The rest is fog.") and (ask[2] in line if ask[2] else line=="The rest is fog."),"at %s with %s it names “%s” (%s)" % [ask[0],ask[1],ask[2],line])
		check(panel.measure(line,12)<=atlas.WIDE-60,"and it fits (%s)" % line)
	scene.book.charts = []
	scene.motion.point = Vector2(5560,3120)
	check(atlas.fog_note()=="map_beyond" and atlas.fog_line()=="Nobody has drawn this far out yet.","but nobody has drawn the Blackspruce")
	scene.book.charts = Book.CHARTS.keys()
	check(atlas.fog_line()=="Nobody has drawn the rest yet.","and with every map there is no one left to ask")
	scene.book.charts = []
	scene.motion.point = Vector2(1660,4560)
	# A wheel over the map is for the map.
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = atlas.VIEW.get_center()
	for i in 40:
		atlas._gui_input(wheel)
	check(is_equal_approx(atlas.zoom,atlas.farthest()),"out as far as the whole painting")
	atlas.zoom = 2.0
	atlas.dragging = true
	var move := InputEventMouseMotion.new()
	move.position = atlas.VIEW.get_center()
	move.relative = Vector2(-60,0)
	var before: Vector2 = atlas.middle
	atlas._gui_input(move)
	check(atlas.middle.is_equal_approx(before+Vector2(30,0)) and not atlas.following and scene.following,"dragging slides it, and you run on meanwhile")
	atlas.dragging = false
	atlas.press_button(2)
	check(atlas.following,"and one button finds you again")
	check(not atlas._has_point(Vector2(atlas.WIDE-60,20)) and atlas._has_point(Vector2(40,200)),"the top of the window stays in reach")
	# Each window has room for the words at its top.
	for window in scene.windows.all:
		var right := 0.0
		for i in window.own.size():
			check(window.tab(i).position.x>=right-.01 and window.tab(i).size.x>=window.measure(window.TABS[window.own[i]],window.LETTERS),"room for the word %s" % window.own[i])
			right = window.tab(i).end.x
		check(right<=window.CLOSE.position.x,"and for the button that closes it")
	key(scene,KEY_M)
	check(not panel.visible,"M closes it")
	# A new map is marked until it is looked at, then lifts its fog.
	check(not atlas.fresh(),"nothing new yet")
	scene.book.charts.append("north_farms")
	scene.refresh()
	check(atlas.fresh(),"something new")
	key(scene,KEY_M)
	check(atlas.lifting==0 and not atlas.fresh() and Atlas.part_at(atlas.middle)=="north_farms","it opens on the new part as the fog lifts")
	atlas._process(9.0)
	check(atlas.lifting==1,"which ends")
	key(scene,KEY_M)
	key(scene,KEY_M)
	check(atlas.lifting==1 and atlas.following,"and does not happen again")
	key(scene,KEY_ESCAPE)
	check(not panel.visible,"Escape closes it")
	scene.queue_free()
	await process_frame

# Whatever anyone has to say and sell stays inside the window.
func talking():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var talk = scene.talk
	var tight := []
	for state in ["new","seasoned"]:
		if state=="seasoned":
			scene.book.bag.merge({"grain":5,"silk":5,"shell":2,"quill":2,"scute":1,"chitin":1},true)
			scene.book.practice = 900
			scene.book.visits.append("root")
			scene.book.rats = 3
		for id in Residents.PEOPLE:
			talk.begin(id,scene.book,{})
			if talk.height(talk.groups())>talk.MOST:
				tight.append(id+" "+state)
	check(tight.is_empty(),"everything fits in the window %s" % [tight])
	# Marl has more to buy and sell than there is room for: page by page one gets to all of it.
	talk.begin("marl",scene.book,{})
	var met := []
	for page in 4:
		for group in talk.groups():
			for r in group[1]:
				if r.kind in ["ware","sale"] and r.key not in met:
					met.append(r.key)
		talk.sale_page += 1
	check(["torch","bandage","grain","silk","shell","quill","scute","chitin"].all(func(id): return id in met),"and Marl gets round to everything (%s)" % [met])
	# Bait and lures are for whoever has a rod (0.91).
	var hooks: Array = Book.STOCK.quay.keys().filter(func(id): return Book.ITEMS[id].get("hook",false))
	for rod in [false,true]:
		if rod:
			scene.book.add("willow_rod")
		talk.begin("quay",scene.book,{})
		var sold := {}
		for i in 12:
			for group in talk.groups():
				for r in group[1]:
					if r.kind=="ware":
						sold[r.key] = true
			talk.sale_page += 1
		check(talk.height(talk.groups())<=talk.MOST,"and still fits")
		var theirs: int = Book.STOCK.quay.size()-(0 if rod else hooks.size())
		for shelf in [Book.BAGS,Book.RODS]:
			theirs += shelf.values().filter(func(d): return d.seller=="quay").size()
		check(sold.size()==theirs and hooks.size()>1 and hooks.all(func(id): return sold.has(id)==rod),"every one of Tarn's goods can be reached %s" % [sold.keys()])
	scene.queue_free()
	await process_frame
