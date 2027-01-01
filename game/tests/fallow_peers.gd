# The Fallow in shared play (server/fallow.gd): a real server and two real clients
# (tools/fallow.sh). Thorn signs out down there. Mara's own client is told that they lie
# fallow, finds nobody to bring along and sees a bed more that is taken. Then Thorn comes
# back. Each goes only by what their own client is told.
extends SceneTree

const Training = preload("res://training.gd")
const Lucid = preload("res://server/lucid.gd")
const Balance = preload("res://tests/balance.gd")
const Fallow = preload("res://fallow.gd")
const Cave = preload("res://world/pieces/cave.gd")
static var BED := Fallow.AT+Vector2(3.4,-3.4)
var coast
var net
var root_path := ""
var again := false

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	again = "again" in OS.get_cmdline_user_args()
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		mark("failed")
		quit(1)

func until(test: Callable,label: String,most:=1800):
	for i in most:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if test.call():
			print("Pass ",label," (%.0f s)" % (i/60.0))
			return
		if not net.world and net.online:
			net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(false,label)
	await process_frame

func said(line: String) -> bool:
	return net.lobby.lines.any(func(l): return line in l)

func still(steps: int):
	for i in steps:
		net.play(Vector2.ZERO,1./60)
		await physics_frame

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
	mark(net.who+(" again" if again else ""))
	if again:
		await until(func(): return said(Fallow.line("woke")) and said(Fallow.line("settled")),"Thorn slept like a stone, and something settled",300)
		check(Fallow.holds(coast.motion),"and is where they lay down")
		# Who has come and gone is told twice a second. Whoever left sooner was never seen.
		await until(func(): return seen("Mara done"),"and Mara has seen them",3600)
	elif net.who=="Thorn":
		await until(func(): return seen("down") and Fallow.holds(coast.motion),"Thorn is in the Fallow",3600)
		await until(func(): return coast.fight.events.has(Fallow.line("in")) and coast.fight.events.has(Fallow.line("ember")),"it is dark there",300)
		await until(func(): return seen("known"),"and has a friend",3600)
	else:
		await mara()
	mark(net.who+(" back" if again else " done"))
	quit()

func status(who: String) -> String:
	for b in net.roster.list.get_children():
		if b is Button and b.text.begins_with(who):
			return b.text
	return ""

func mara():
	await until(func(): return seen("down"),"both there",3600)
	await still(40)
	net.send_json(["friend","Thorn"])
	await until(func(): return "Thorn" in net.shares.get("friends",[]),"friends",300)
	check(net.fallow.is_empty() and Cave.asleep==Cave.LOCALS,"nobody but the two from the farms")
	mark("friends")
	await until(func(): return "Thorn" not in net.shares.names,"Thorn has signed out",3600)
	await until(func(): return net.fallow==["Thorn"] and Cave.asleep==Cave.LOCALS+1,"and lies fallow, in a bed of their own",300)
	net.select("Thorn")
	coast.open_page("travelers")
	await still(5)
	check(status("Thorn").ends_with("lies fallow"),"which the page says: "+status("Thorn"))
	check(net.roster.dream_button.visible,"one may look for them")
	await still(45)
	net.roster.dream_button.pressed.emit()
	await until(func(): return said(Lucid.line("earth","Thorn")),"and finds only earth",300)
	check(not net.dreams_of("Thorn") and not net.others.has("Thorn~Mara"),"nobody comes")
	mark("looked")
	await until(func(): return "Thorn" in net.shares.names,"Thorn is up again",7200)
	await until(func(): return net.fallow.is_empty() and Cave.asleep==Cave.LOCALS,"and the bed is free",300)
	check("fallow" not in status("Thorn"),"which the page says too: "+status("Thorn"))

func serve():
	var w = net.world
	check(w.dev,"a development server")
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	be(m,"Fighter")
	be(t,"Healer")
	put(m,Fallow.AT+Vector2(8,-19))
	put(t,BED)
	w.fallow.since.Thorn = t.book.practice
	t.book.absorb(2000)
	var before: int = t.book.practice
	mark("down")
	await until(func(): return seen("friends"),"friends",3600)
	w.lucids.met[Lucid.pair("Mara","Thorn")] = 1e6
	mark("known")
	await until(func(): return w.fallow.lies("Thorn"),"Thorn lies fallow",3600)
	await until(func(): return seen("looked"),"Mara has looked for them",3600)
	await until(func(): return seen("Thorn again"),"Thorn is back",7200)
	var gain: int = w.people.Thorn.book.practice-before
	check(gain>0 and gain<=200,"with a little of what they did: %d" % gain)
	check(not w.fallow.lies("Thorn"),"and up")
	await until(func(): return seen("Mara done") and seen("Thorn back"),"both have seen it",3600)
	var file: String = w.storage.path_join("../lucid.json")
	await until(func():
		var now = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
		return now and now.get("fallow",{}).get("Thorn",{}).get("lies",1)==0,"which is written down",900)

func be(g,role: String):
	var book = g.book
	book.profession = role
	var ranks: Dictionary = Balance.spread(role,"even",60)
	for skill in ranks:
		book.lessons[skill] = Training.threshold(int(ranks[skill]))
	book.practice = Lucid.worth(book.lessons)
	book.stone = role=="Healer"
	book.apply_training()
	g.fight.player.health = g.fight.player.vitality
	g.changed = true
	g.dirty = true

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
