# A book as two real clients read it (tools/books.sh). Mara reads one to the end and another
# only halfway. Thorn says to have read them all. What the server keeps is right, and neither
# client is told a word of it (well_read.gd).
extends SceneTree

const Map = preload("res://world/map.gd")
const WHICH := "first_winter"
const HALF := "manual"
var coast
var net
var root_path := ""

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func step():
	if not net.get("world") and net.online:
		net.play(Vector2.ZERO,1./60)
		coast.stream.update(coast.motion.point)
		coast.update_actions(1./60)
	await physics_frame

func until(test: Callable,label: String):
	for i in 2400:
		if test.call():
			print("Pass ",label)
			return
		await step()
	check(false,label)

func wait(steps: int):
	for i in steps:
		await step()

func lies(id: String) -> Vector2:
	return Map.shared().books.filter(func(b): return b.book==id)[0].at

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		await serve()
		return
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	mark(net.who)
	if net.who=="Mara":
		await until(func(): return seen("there") and coast.reading_here() and coast.reading_here().book==WHICH,"beside it")
		var told: int = coast.fight.events.size()
		coast.interact()
		check(coast.reader.visible and coast.reader.id==WHICH,"and it is open")
		while coast.reader.turn(1):
			await wait(25)
		await wait(30)
		check(coast.reader.visible and coast.fight.events.size()==told,"read to the end, and nothing is said")
		check(coast.book.read.is_empty() and not coast.book.seen.has("read"),"nor sent")
		coast.reader.finish()
		mark("Mara read")
		await until(func(): return coast.reading_here() and coast.reading_here().book==HALF,"at school")
		coast.interact()
		coast.reader.turn(1)
		await wait(30)
		check(coast.reader.visible and coast.reader.at<coast.reader.last(),"and that one only halfway")
		mark("Mara half")
	else:
		await until(func(): return seen("there"),"somewhere else")
		for id in coast.Content.data("books"):
			net.send("read",id)
			await wait(3)
		await wait(40)
		check(coast.book.read.is_empty(),"Thorn hears nothing of it either")
		mark("Thorn lied")
	await until(func(): return seen("looked"),"the server has looked")
	mark(net.who+" done")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both have")
	quit()

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var mara = net.world.people.Mara
	var thorn = net.world.people.Thorn
	place(mara,lies(WHICH))
	mark("there")
	await until(func(): return seen("Mara read") and seen("Thorn lied"),"one has read, and one has said so")
	check(mara.book.read==[WHICH],"hers is written down")
	check(thorn.book.read.is_empty(),"and none of Thorn's")
	place(mara,lies(HALF))
	await until(func(): return seen("Mara half"),"halfway through another")
	check(mara.book.read==[WHICH],"which doesn't count")
	mark("looked")
	for i in 2400:
		if seen("stop"):
			break
		await physics_frame

func place(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = g.fight.motion.free_spot(at+Vector2(0,-1.1))
