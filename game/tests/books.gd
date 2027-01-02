# 0.125 the reading screen (open_book.gd) and what is in the books (data/books.json): every
# page fits, a leaf goes over and stops at the ends, the keys it has no use for go on to the
# game, and a book in the world is put down when somebody leaves it. Where the seventeen of the
# Reach were left, that each can be got at, and that whoever reads one to its end has read it
# and is never told so (well_read.gd).
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/books.gd
extends SceneTree

const OpenBook = preload("res://open_book.gd")
const Content = preload("res://content.gd")
const Map = preload("res://world/map.gd")
const WellRead = preload("res://well_read.gd")
const LeftBook = preload("res://world/pieces/left_book.gd")
const SCHOOL := Vector2(1363,3949.5)
const LESSONS := ["ties","manual","doors"]       # those on the school's lecterns
var failures := 0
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
	root.size = Vector2i(1280,720)
	await pages()
	what_they_say()
	the_licence()
	where_they_lie()
	on_foot()
	on_the_server()
	await in_the_world()
	print("Books failures ",failures)
	quit(1 if failures else 0)

func pages():
	var screen = OpenBook.new()
	root.add_child(screen)
	await process_frame
	check(not screen.visible and not screen.key(KEY_RIGHT) and not screen.turn(1),"closed, it does nothing")
	screen.begin("nonsense")
	check(not screen.visible,"there is no such book")
	var ended := []
	screen.ended.connect(func(id): ended.append(id))
	for id in Content.data("books"):
		ended.clear()
		screen.begin(id)
		check(screen.visible and screen.at==0,id+" opens at the front")
		for i in screen.book.pages.size():
			var high: float = screen.lay(screen.book.pages[i]).high
			check(high<=OpenBook.HIGH,"%s: page %d is %d dots too long" % [id,i+1,ceili(high-OpenBook.HIGH)])
		check(not screen.turn(-1) and screen.at==0,id+": nothing before the front")
		var turned := 0
		while ended.is_empty() and screen.turn(1):
			turned += 1
		check(ended==[id],"%s is read when its last page lies open, and not before" % id)
		check(turned==(screen.book.pages.size()-1)/2 and screen.at==screen.last(),"%s has %d openings" % [id,turned+1])
		check(not screen.turn(1),id+": nothing after the end")
		screen.finish()
		screen.begin(id)
		check(screen.at==screen.last(),id+" lies open where it was left")
		for i in turned:
			screen.turn(-1)
		check(screen.at==0,id+" turns back")
		screen.finish()
	# Another traveller of the same player finds them shut.
	screen.begin("manual")
	screen.turn(1)
	screen.forget()
	screen.begin("manual")
	check(screen.at==0,"somebody else begins at the front")
	screen.finish()
	# The keys, and those that are somebody else's.
	screen.begin("manual")
	check(screen.key(KEY_RIGHT) and screen.at==2 and screen.key(KEY_SPACE) and screen.at==4 and screen.key(KEY_LEFT) and screen.at==2,"the arrows turn the leaves")
	check(not screen.key(KEY_M) and not screen.key(KEY_L) and screen.visible,"M and L are the game's")
	check(screen.key(KEY_E) and not screen.visible,"E closes it")
	screen.begin("manual")
	check(screen.key(KEY_ESCAPE) and not screen.visible,"and so does Esc")
	# The pointer: the right page goes on, the left one back, and beside the book it is put down.
	screen.begin("ties")
	var all: Rect2 = screen.boards()
	for step in [[all.end-Vector2(60,60),2],[all.position+Vector2(60,60),0]]:
		click(screen,step[0])
		check(screen.at==step[1] and screen.visible,"a click turns to %d" % step[1])
	click(screen,Vector2(5,5))
	check(not screen.visible,"a click beside it closes it")
	screen.queue_free()

func click(screen,at: Vector2):
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	screen._gui_input(e)

func words(id: String) -> String:
	var out := ""
	for page in Content.data("books")[id].pages:
		for piece in page:
			for what in piece:
				if piece[what] is String:
					out += " "+piece[what]
	return out.to_lower()

func what_they_say():
	var books: Dictionary = Content.data("books")
	check(books.size()>=3,"several books")
	for id in books:
		var pictures := 0
		for page in books[id].pages:
			for piece in page:
				pictures += int(piece.has("picture") or piece.has("figure"))
		check(pictures>=2 or id not in LESSONS,"%s has %d pictures" % [id,pictures])
		check(not "{" in words(id),id+": the places have their names")
	check(books.keys().filter(func(id): return not books[id].scholar)==LESSONS and WellRead.wanted().size()==17,"a scholar has to have read all but the school's")
	for bound in Content.BOUND:
		check(books.values().any(func(b): return b.bound==bound),"some of them are "+bound)
	# The manual is a manual. It draws the triangle and leaves the rest to the others.
	var figures := []
	for page in books.manual.pages:
		for piece in page:
			if piece.has("figure"):
				figures.append(piece.figure)
	check("triangle" in figures,"the manual draws the triangle")
	for word in ["debt","owe","lend","lent","borrow","spirit","magic","star","god","soul"]:
		check(RegEx.create_from_string("\\b"+word).search(words("manual"))==null,"the manual says nothing of \"%s\"" % word)
	check("owes" in words("doors") and "warning" in words("doors"),"the story warns")
	# What players are to find out for themselves (docs/lore.md), and not at school.
	for id in LESSONS:
		for word in ["requited","requits","wisp","statue"]:
			check(not word in words(id),"%s keeps quiet about \"%s\"" % [id,word])

# The letters may be used in anything, sold or not, as long as every copy has their licence with
# it. CREDITS.md goes into all of them, and the gate shows it (client/gate.gd).
func the_licence():
	var whole := FileAccess.get_file_as_string("res://art/books/OFL.txt").strip_edges()
	var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	check(whole.length()>4000 and whole in credits,"the licence of the letters is in the credits, word for word")
	var shown: String = preload("res://client/gate.gd").credits(credits)
	for line in whole.split("\n"):
		if line.strip_edges():
			check(line in shown,"and can be read in the game: "+line)
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg")==OK,"the downloads are described")
	for i in 20:
		if presets.has_section("preset.%d" % i):
			check("CREDITS.md" in String(presets.get_value("preset.%d" % i,"include_filter")).split(","),"and come with the download for "+String(presets.get_value("preset.%d" % i,"name")))

func in_the_world():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.motion.point = SCHOOL+Vector2(0,-1)
	scene.motion.ensure_at(SCHOOL)
	for i in 400:
		scene.stream.update(SCHOOL,true)
		await process_frame
		if scene.stream.shown.has(Map.key_at(SCHOOL)) and i>20:
			break
	var stands: Array = get_nodes_in_group("reading").filter(func(s): return not s is LeftBook)
	check(stands.size()==3,"%d books in the school" % stands.size())
	var read := {}
	for stand in stands:
		# From every side of it where there is room.
		var ways := 0
		for i in 16:
			var p: Vector2 = stand.spot()+Vector2.from_angle(i*TAU/16)*1.1
			scene.motion.point = p
			if not scene.motion.clear_spot(p,0) or not scene.reading_here():
				continue
			check(scene.reading_here()==stand,"it is this one that is read, at %s" % p)
			ways += 1
		check(ways>=5,"%s can be read from %d sides" % [stand.book,ways])
		read[stand.book] = stand
	check(read.keys().all(func(id): return OpenBook.known(id)) and read.size()==3,"each another book")
	var stand = read.manual
	scene.motion.point = stand.spot()+Vector2(0,-1.1)
	scene.interact()
	check(scene.reader.visible and scene.reader.id=="manual","E opens it")
	scene.update_actions(.02)
	check(scene.reader.visible and not scene.action.visible,"and the words below are out of the way")
	scene.motion.point = stand.spot()+Vector2(0,-stand.REACH-.3)
	scene.update_actions(.02)
	check(not scene.reader.visible,"whoever walks off puts it down")
	scene.motion.point = stand.spot()+Vector2(0,-1.1)
	scene.read_book("manual")
	scene.fight.player.health = 0
	scene.update_actions(.02)
	check(not scene.reader.visible,"and so does whoever falls")
	scene.fight.player.health = 50
	scene.motion.point = SCHOOL+Vector2(0,-12)
	check(scene.reading_here()==null,"none of them through the wall")
	check(scene.book.read.is_empty(),"nobody has read what they only opened")
	await left_lying()
	scene.queue_free()
	await process_frame

# The map knows each of them once, and so does a server.
func where_they_lie():
	var map = Map.shared()
	for id in Content.data("books"):
		check(map.books.filter(func(b): return b.book==id).size()==1,id+" lies in one place")
	check(map.books.size()==Content.data("books").size(),"and nothing else does")
	check(map.books.filter(func(b): return b.storey!=0).map(func(b): return b.book)==["who_came_first"],"one of them is upstairs")

# A scholar has to have read them all, and only a Traveller becomes one. So each can be walked to
# from the font in Pebblewick by whoever has learned nothing and knows of no hidden way. The
# toll is open to anybody with the glints.
func on_foot():
	var map = Map.shared()
	var start: Vector2 = preload("res://motion.gd").new().START
	for b in map.books:
		check(walk(map,start,b.at)<=7.0,b.book+" can be walked to from the font")

# How near one gets, over a grid of four metres with every metre of each step looked at.
const STEP := 4
const WAYS := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]

func walk(map,start: Vector2,to: Vector2) -> float:
	var goal := Vector2((to-start)/STEP)
	var cost := {Vector2i.ZERO:0.0}
	var done := {}
	# What is still to be looked at, by how long the way would be: one list for every step of it.
	var lists := {0:[Vector2i.ZERO]}
	var at := 0
	var near := INF
	while lists:
		while not lists.has(at):
			at += 1
		var c: Vector2i = lists[at].pop_back()
		if lists[at].is_empty():
			lists.erase(at)
		if done.has(c):
			continue
		done[c] = true
		var p := start+Vector2(c)*STEP
		near = minf(near,p.distance_to(to))
		if near<=7.0:
			return near
		for way in WAYS:
			var q: Vector2i = c+way
			var far: float = cost[c]+Vector2(way).length()
			if done.has(q) or cost.get(q,INF)<=far:
				continue
			if range(1,STEP+1).any(func(k): return not map.covers(p+Vector2(way)*k) or map.blocked(p+Vector2(way)*k)):
				continue
			cost[q] = far
			var whole := maxi(at,int(far+1.3*Vector2(q).distance_to(goal)))
			if not lists.has(whole):
				lists[whole] = []
			lists[whole].append(q)
	return near

# A client says that it came to the end of a book. The server looks where they stand, writes it
# down and tells them nothing.
func on_the_server():
	var w = preload("res://world.gd").new(preload("res://motion.gd").new(),"user://books/")
	check(w.join("Mara",1)=="" and w.join("Thorn",2)=="","two travellers")
	var g = w.people.Mara
	var map = g.fight.motion.map
	var n := [0]
	var say := func(id: String):
		n[0] += 1
		return w.action(g,n[0],WellRead.VERB,id,"")
	var before: Dictionary = g.book.view()
	g.fight.events.clear()
	check(say.call("red_sail")=={} and g.book.read.is_empty(),"not from the other end of the island")
	check(say.call("nonsense")=={} and say.call("")=={} and g.book.read.is_empty(),"nor one there is not")
	var done := []
	for b in map.books:
		g.fight.motion.point = b.at+Vector2(1.2,0)
		g.fight.motion.storey = b.storey+1
		say.call(b.book)
		check(b.book not in g.book.read,b.book+" is on another floor")
		g.fight.motion.storey = b.storey
		g.dirty = false
		check(not WellRead.all_read(g.book) or b.book in LESSONS,"%s is still wanting" % b.book)
		check(say.call(b.book)=={} and g.book.read.back()==b.book and g.dirty,b.book+" is read, and to be saved")
		g.dirty = false
		say.call(b.book)
		check(g.book.read.count(b.book)==1 and not g.dirty,"and once is enough")
		done.append(b.book)
	check(WellRead.all_read(g.book) and not WellRead.all_read(w.people.Thorn.book),"one of them has read everything")
	check(g.fight.events.is_empty() and g.book.view()==before,"and neither their log nor their client says so")
	# An unseen game master reads like anybody else, and is not told that they can't.
	g.book.read.clear()
	g.unseen = true
	g.fight.motion.point = map.books[0].at
	g.fight.motion.storey = 0
	say.call(map.books[0].book)
	check(g.book.read.size()==1 and g.fight.events.is_empty(),"so does somebody unseen")
	g.unseen = false
	# Somebody who lies there reads nothing.
	g.book.read.clear()
	var hp: float = g.fight.player.health
	g.fight.player.health = 0
	say.call(map.books[0].book)
	check(g.book.read.is_empty(),"and nobody who has fallen")
	g.fight.player.health = hp
	# It comes back out of the save, and whatever is spoiled in there costs nobody their traveller.
	g.book.read = ["manual","red_sail"]
	check(g.book.save(),"saved")
	var path: String = g.book.file
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(kept.get("read")==["manual","red_sail"],"by name")
	for what in [["manual","red_sail"],["manual","manual",7,null,"",["x"],"red_sail"]]:
		kept.read = what
		put(path,kept)
		var again = preload("res://wardrobe.gd").new()
		check(again.restore(path) and again.read==["manual","red_sail"],"read back from %s" % [what])
	for what in [7,"manual",{"manual":true},null]:
		kept.read = what
		put(path,kept)
		var again = preload("res://wardrobe.gd").new()
		check(again.restore(path) and again.read==[],"nothing from %s" % [what])
	kept.erase("read")
	put(path,kept)
	var old = preload("res://wardrobe.gd").new()
	check(old.restore(path) and old.read==[] and not old.record().has("read"),"a save from before has read nothing")

func put(path: String,what: Dictionary):
	for end in [".bak",".new"]:
		if FileAccess.file_exists(path+end):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+end))
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(what))
	f.close()

# Each where it was left: from every side with room, on its own floor, by somebody who can walk
# up to it from some way off. And then to the end.
func left_lying():
	for b in Map.shared().books.filter(func(b): return b.book not in LESSONS):
		scene.motion.point = b.at
		scene.motion.storey = b.storey
		scene.motion.ensure_at(b.at)
		for i in 400:
			scene.stream.update(b.at,true)
			await process_frame
			if scene.stream.shown.has(Map.key_at(b.at)) and i>3:
				break
		var from := []
		for far in [.5,.8,1.1,1.4]:
			for i in 16:
				var p: Vector2 = b.at+Vector2.from_angle(i*TAU/16)*far
				scene.motion.point = p
				if not scene.motion.clear_spot(p):
					continue
				for k in 2:
					scene.stream.update(p,true)
				var here = scene.reading_here()
				if here and here.book==b.book:
					from.append(p)
		check(from.size()>=8,"%s can be read from %d spots" % [b.book,from.size()])
		if from.is_empty():
			continue
		# One of these may be a corner behind a bench. Most are not.
		var open := from.filter(func(p): return way_off(p,b.at)>=12.0) if way_off(from[0],b.at)<12.0 else from
		check(open.size()*2>from.size(),"%s can be walked up to, at %d of %d" % [b.book,open.size(),from.size()])
		var stand: Vector2 = open[0] if open else from[0]
		scene.motion.point = stand
		scene.stream.update(stand,true)
		scene.interact()
		check(scene.reader.visible and scene.reader.id==b.book and not WellRead.has_read(scene.book,b.book),b.book+" opens")
		while scene.reader.at<scene.reader.last():
			scene.reader.turn(1)
		check(WellRead.has_read(scene.book,b.book),b.book+" has been read")
		scene.reader.finish()
		# Not from another floor.
		scene.motion.storey = b.storey+1
		check(scene.reading_here()==null or scene.reading_here().book!=b.book,b.book+" is on its own floor")
		scene.motion.storey = b.storey
	check(WellRead.all_read(scene.book) and scene.book.read.size()==17,"all seventeen")
	check(scene.book.record().read.size()==17 and not scene.book.view().has("read"),"kept, and never shown")

# How far somebody gets on foot from there.
func way_off(from: Vector2,at: Vector2) -> float:
	var seen := {Vector2i.ZERO:true}
	var todo := [Vector2i.ZERO]
	var far := 0.0
	while todo and far<12.0 and seen.size()<12000:
		var c: Vector2i = todo.pop_front()
		far = maxf(far,(from+Vector2(c)*.35).distance_to(at))
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if not seen.has(c+d) and scene.motion.clear_spot(from+Vector2(c+d)*.35):
				seen[c+d] = true
				todo.append(c+d)
	return far
