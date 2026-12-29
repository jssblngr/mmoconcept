# Where a traveller has walked (walks.gd): which squares are ticked and which
# are not, that nobody is told and nobody can say otherwise, what a spoilt or an
# old save does, and how much room it takes.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/walks.gd
extends SceneTree

const Walks = preload("res://walks.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Map = preload("res://world/map.gd")
const Protocol = preload("res://protocol.gd")
var failures := 0
var w: World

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
	squares()
	spoilt()
	walking()
	claims()
	kept()
	await alone()
	room()
	print("Walk failures ",failures)
	quit(1 if failures else 0)

func squares():
	check(Walks.TILE==Map.TILE,"squares keep to the tiles")
	var walk := Walks.new()
	check(not walk.knows(Vector2(5,5)) and walk.text()=="" and walk.count()==0,"nowhere yet")
	check(walk.tread(Vector2(5,5)) and not walk.tread(Vector2(6,30)),"a square is ticked once")
	check(walk.knows(Vector2(31.9,31.9)) and not walk.knows(Vector2(32.1,5)) and not walk.knows(Vector2(5,-.1)),"and only that one")
	# Every square of a tile, and tiles west and south of nothing.
	for corner in [Vector2(1344,3840),Vector2(-192,-384),Vector2(14208,4032)]:
		var one := Walks.new()
		for y in 6:
			for x in 6:
				var p: Vector2 = corner+Vector2(x+.5,y+.5)*32
				check(not one.knows(p),"not before")
				check(one.tread(p) and one.knows(p),"ticked %s" % p)
				check(one.count()==y*6+x+1,"one at a time")
		check(one.tiles.size()==1 and one.tiles.values()[0]==Walks.EVERY,"they are one tile's")
		var back := Walks.new()
		back.read(one.text())
		check(back.tiles==one.tiles and one.text().length()<=12,"and come back from a save")
	for i in Walks.UNFOUND.size():
		var o: Vector3 = Walks.UNFOUND[i]
		var seeker := Walks.new()
		seeker.tread(Vector2(o.x+o.z+1,o.y))
		seeker.tread(Vector2(o.x+o.z-1,o.y))
		check(seeker.found==0,"by its edge a hidden place is not found")
		seeker.tread(Vector2(o.x+o.z-14,o.y))
		check(seeker.found==1<<i,"in it, it is")
		var again := Walks.new()
		again.read(seeker.text(),float(seeker.found))
		check(again.found==seeker.found,"and stays found")
	for bad in ["x",-1.0,1e30,INF,[],null,{}]:
		var spoilt_ := Walks.new()
		spoilt_.read("",bad)
		check(spoilt_.found==0,"a spoilt count finds nothing")
	check(not walk.tread(Vector2(1e6,0)) and walk.count()==1,"beyond any land nothing is ticked")

func spoilt():
	var good := Walks.new()
	for i in 40:
		good.tread(Vector2(1000+i*50,4000+i*17))
	var text: String = good.text()
	for bad in [null,7,true,[],{},"","x","!!!!","AAAA","AAAAA===",text.left(-1),text.left(-4),"ÿÿÿÿ",text+"\n","=".repeat(28),"A".repeat(4*Walks.MOST*Walks.BYTES)]:
		var walk := Walks.new()
		walk.tread(Vector2(5,5))
		walk.read(bad)
		check(walk.count()==0,"spoilt means nowhere (%s)" % str(bad).left(12))
		check(walk.tread(Vector2(5,5)),"and it goes on from there")
	# Bits that are nobody's square are dropped.
	var odd := PackedByteArray([7,20,0,0,0,0,0xF0,8,20,1,0,0,0,0xF0])
	var walk := Walks.new()
	walk.read(Marshalls.raw_to_base64(odd))
	check(walk.count()==1 and walk.tiles=={Vector2i(8,20):1},"only squares there are")

func step(g,heading: Vector2,frames: int):
	for i in frames:
		w.steer(g,g.sequence+1,heading,heading!=Vector2.ZERO)
		w.step()

func walking():
	w = World.new(Motion.new(),"user://walks/")
	w.habitat.only([])
	check(w.join("Mara",1)=="" and w.join("Thorn",2)=="","two travellers")
	var g = w.people.Mara
	var walk = g.book.walks
	step(g,Vector2.ZERO,30)
	check(walk.count()==0,"nobody has walked who only stands")
	var seen := {}
	var text := ""
	for way in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		for i in 400:
			step(g,way,1)
			seen[Walks.square(g.fight.motion.point)] = true
	check(seen.size()>2 and walk.count()==seen.size(),"as many squares as were walked (%d of %d)" % [walk.count(),seen.size()])
	check(seen.keys().all(func(s): return walk.knows_square(s)),"and the same ones")
	check(w.people.Thorn.book.walks.count()==0,"nobody else's")
	# The fallen go nowhere.
	var n: int = walk.count()
	g.fight.player.health = 0
	step(g,Vector2.RIGHT,400)
	check(walk.count()==n,"nothing for the fallen")
	g.fight.player.health = 100

# A changed client: it can only walk.
func claims():
	var g = w.people.Mara
	var before: Dictionary = g.book.walks.tiles.duplicate()
	var text: String = g.book.walks.text()
	var number: int = g.request
	var all := Walks.new()
	for x in 40:
		all.tread(Vector2(x*32,4000))
	for verb in ["walks","walk","tread","known","squares","map","record","passage","go","wisp","find","ledger","wear","body"]:
		for id in ["","walks","1,1",all.text().left(200)]:
			for key in ["","on","all",all.text().left(200)]:
				number += 1
				w.action(g,number,verb,id,key)
	for bad in [Vector2(40,0),Vector2(NAN,0),Vector2(INF,INF),Vector2(1e9,1e9)]:
		w.steer(g,g.sequence+1,bad,true)
	w.step()
	check(g.book.walks.tiles==before and g.book.walks.text()==text,"no message ticks a square")
	var view: Dictionary = g.book.view()
	check(not view.has("walks") and not str(view).contains(text),"nobody is told of it, not even its owner")
	check(not str(w.snapshot(g)).contains(text) and not g.fight.events.any(func(e): return "walk" in e.to_lower()),"nor in what they see or read")

func kept():
	var g = w.people.Mara
	var before: Dictionary = g.book.walks.tiles.duplicate()
	w.leave("Mara")
	var path: String = w.path_for("Mara")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(saved.walks is String and saved.walks==g.book.walks.text(),"it is in the save")
	w = World.new(Motion.new(),"user://walks/")
	w.habitat.only([])
	check(w.join("Mara",1)=="" and w.people.Mara.book.walks.tiles==before,"and there again after a restart")
	w.leave("Mara")
	w.people.erase("Mara")
	# From before it was kept, and spoilt: they open as they are, with no past.
	for bad in ["",7.0,"????",[1.0],saved.walks.left(-3)]:
		var other: Dictionary = saved.duplicate(true)
		if bad is String and bad=="":
			other.erase("walks")
		else:
			other.walks = bad
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(other))
		file.close()
		check(w.join("Mara",1)=="","a traveller opens with walks %s" % str(bad).left(8))
		if w.people.has("Mara"):
			var m = w.people.Mara
			check(m.book.walks.count()==0 and m.book.glints==int(saved.glints) and m.fight.motion.point.distance_to(Vector2(saved.state.x,saved.state.n))<.1,"and has lost nothing else")
			w.people.erase("Mara")

# Solo play ticks them too.
func alone():
	change_scene_to_file("res://coast.tscn")
	await process_frame
	await process_frame
	var coast = current_scene
	if coast.voyage:
		coast.book.voyage = {}
		coast.disembark()
	coast.fight.invincible = true
	var from: Vector2 = coast.motion.point
	coast.motion.point = from+Vector2(3,0)
	for i in 20:
		await physics_frame
	var still: int = coast.book.walks.count()
	coast.following = true
	var was: Vector2 = coast.motion.point
	for i in 120:
		coast.motion.velocity = Vector2(5,0)
		await physics_frame
	check(coast.motion.point!=was and coast.book.walks.count()>=1 and coast.book.walks.knows(coast.motion.point),"solo play ticks where you go")
	coast.persist()
	var again := Book.new()
	again.bind(coast.Encounter.new())
	check(again.restore(Book.SAVE) and again.walks.tiles==coast.book.walks.tiles,"and keeps it in its own save")
	coast.reset(true)
	check(coast.book.walks.count()==0 or still==0,"a new traveller has been nowhere")
	coast.queue_free()
	await process_frame

# How much room, for one who has been in every square of the world there is.
func room():
	var map = Map.shared()
	var all := Walks.new()
	for key in map.tile_keys:
		for y in 6:
			for x in 6:
				all.tread(Map.origin(key)+Vector2(x+.5,y+.5)*32)
	check(all.count()==map.tile_keys.size()*36,"everywhere")
	var road := Walks.new()
	var p := Vector2(1440,3936)
	while p.distance_to(Vector2(5520,4180))>1:
		p = p.move_toward(Vector2(5520,4180),5)
		road.tread(p)
	print("Everywhere: %d squares, %d characters. One road to the fort and back: %d squares, %d characters." % [all.count(),all.text().length(),road.count(),road.text().length()])
	# Seven bytes a tile, in base64: it grows with the land (0.100 made it 1302 tiles).
	check(all.text().length()<map.tile_keys.size()*9.5,"under ten characters a tile for everywhere (%d)" % all.text().length())
	var took := {}
	for who in ["nowhere","everywhere"]:
		var book := Book.new()
		book.bind(preload("res://encounter.gd").new(Motion.new(),false))
		book.restore("user://room-%s.json" % who)
		if who=="everywhere":
			book.walks = all
		book.save()
		var t := Time.get_ticks_usec()
		for i in 200:
			book.save()
		took[who] = (Time.get_ticks_usec()-t)/200.0
		print("A save, %s: %d bytes, %.0f us" % [who,FileAccess.get_file_as_bytes("user://room-%s.json" % who).size(),took[who]])
	var t := Time.get_ticks_usec()
	for i in 100:
		all._text = ""
		all.text()
	print("Written out anew, once for each new square: %.0f us" % ((Time.get_ticks_usec()-t)/100.0))
	t = Time.get_ticks_usec()
	for i in 100000:
		all.tread(Vector2(10,10))
	print("A step within one square: %.2f us" % ((Time.get_ticks_usec()-t)/100000.0))
	t = Time.get_ticks_usec()
	Walks.new().read(all.text())
	print("Read again: %.0f us" % float(Time.get_ticks_usec()-t))
