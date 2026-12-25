# The sea chest as two real clients use it (tools/chest.sh), through their own
# windows, with one of them also asking for what no client should.
extends SceneTree

const Chest = preload("res://sea_chest.gd")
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
		coast.update_actions(1./60)
	await physics_frame

func until(test: Callable,label: String):
	for i in 1800:
		if test.call():
			print("Pass ",label)
			return
		await step()
	check(false,label)

func wait(steps: int):
	for i in steps:
		await step()

func click(rect,twice:=false):
	check(rect!=null,"something to click on")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.double_click = twice
	e.position = rect.get_center()
	coast.panel._gui_input(e)
	await process_frame
	await process_frame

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
	var b = coast.book
	var panel = coast.panel
	await until(func(): return seen("there") and Chest.beside(coast.motion) and b.bag.get("grain")==23,"beside it, with barley")
	await until(func(): return coast.action.text=="E    Open your sea chest","asked to open it")
	coast.interact()
	await process_frame
	await process_frame
	check(panel.by_chest and b.chest.is_empty(),"open, and empty")
	if net.who=="Mara":
		await click(panel.slots.find_key(["grain",false]))
		await click(panel.controls.find_key(["grain","stow"]))
		await until(func(): return b.chest=={"grain":1} and b.bag.grain==22,"one in")
		await click(panel.slots.find_key(["grain",false]),true)
		await until(func(): return b.chest=={"grain":23} and not b.bag.has("grain"),"all in")
		await click(panel.berths.find_key("grain"))
		await click(panel.controls.find_key(["grain","fetch"]))
		await until(func(): return b.chest=={"grain":22} and b.bag.get("grain")==1,"one out again")
		mark("Mara stowed")
		await until(func(): return seen("Thorn looked"),"Thorn has had a look")
		check(b.chest=={"grain":22},"and nothing is gone")
	else:
		await until(func(): return seen("Mara stowed"),"Mara has put hers in")
		await wait(30)
		check(b.chest.is_empty(),"none of it is in Thorn's")
		for ask in [["fetch","grain","all"],["fetch","crown","one"],["stow","grain","99"],["stow","nonsense","all"],["stow","torch","all"]]:
			net.send(ask[0],ask[1],ask[2])
		await wait(60)
		check(b.chest.is_empty() and b.bag.grain==23 and b.bag.has("torch"),"and asking for more brings nothing")
		mark("Thorn looked")
	await until(func(): return seen("away") and not Chest.beside(coast.motion),"across the green")
	await wait(5)
	check(not panel.visible and not panel.by_chest,"it closed behind them")
	var before: Array = [b.bag.duplicate(),b.chest.duplicate()]
	for verb in ["stow","fetch"]:
		net.send(verb,"grain","all")
	await wait(60)
	check([b.bag,b.chest]==before,"and nobody reaches it from here")
	mark(net.who+" done")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both have")
	quit()

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	place(Chest.DATA.stand)
	for who in ["Mara","Thorn"]:
		var g = net.world.people[who]
		g.book.bag = {"grain":23,"torch":1}
		g.changed = true
	mark("there")
	await until(func(): return seen("Mara stowed") and seen("Thorn looked"),"both have used it")
	check(net.world.people.Mara.book.chest=={"grain":22} and net.world.people.Thorn.book.chest.is_empty(),"to each their own")
	# They may be gone again by the time this is asked.
	var hers = net.world.people.Mara.book
	place(net.world.people.Mara.fight.motion.START)
	mark("away")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both have tried from afar")
	check(hers.chest=={"grain":22},"and it is still there")
	for i in 1800:
		if seen("stop"):
			break
		await physics_frame

func place(at: Vector2):
	for who in ["Mara","Thorn"]:
		var g = net.world.people[who]
		g.halt()
		g.fight.motion.ensure_at(at)
		g.fight.motion.point = g.fight.motion.free_spot(at+Vector2(.4,.4) if who=="Thorn" else at-Vector2(.2,.3))
