# 0.125 the reading screen (open_book.gd) and what is in the books (data/books.json): every
# page fits, a leaf goes over and stops at the ends, the keys it has no use for go on to the
# game, and a book in the world is put down when somebody leaves it.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/books.gd
extends SceneTree

const OpenBook = preload("res://open_book.gd")
const Content = preload("res://content.gd")
const Map = preload("res://world/map.gd")
const SCHOOL := Vector2(1363,3949.5)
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
	for id in Content.data("books"):
		screen.begin(id)
		check(screen.visible and screen.at==0,id+" opens at the front")
		for i in screen.book.pages.size():
			var high: float = screen.lay(screen.book.pages[i]).high
			check(high<=OpenBook.HIGH,"%s: page %d is %d dots too long" % [id,i+1,ceili(high-OpenBook.HIGH)])
		check(not screen.turn(-1) and screen.at==0,id+": nothing before the front")
		var turned := 0
		while screen.turn(1):
			turned += 1
		check(turned==(screen.book.pages.size()-1)/2 and screen.at==screen.last(),"%s has %d openings" % [id,turned+1])
		check(not screen.turn(1),id+": nothing after the end")
		screen.finish()
		screen.begin(id)
		check(screen.at==screen.last(),id+" lies open where it was left")
		for i in turned:
			screen.turn(-1)
		check(screen.at==0,id+" turns back")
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
		check(pictures>=2,"%s has %d pictures" % [id,pictures])
		check(not "{" in words(id),id+": the places have their names")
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
	# What players are to find out for themselves (docs/lore.md).
	for id in books:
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
	var stands: Array = get_nodes_in_group("reading")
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
	scene.queue_free()
	await process_frame
