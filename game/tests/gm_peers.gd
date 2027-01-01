# A game master in shared play (server/gm.gd): a real server and two real clients
# (tools/gm.sh). Mara is made one in the server's own console while she plays, and does
# what is on her panel by pressing it. Thorn is an ordinary player, whose client then asks
# for the same things. Each goes only by what their own client is told.
extends SceneTree

const Gm = preload("res://server/gm.gd")
const Protocol = preload("res://protocol.gd")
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
		if net.online:
			net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(false,label)
	await process_frame

func still(steps: int):
	for i in steps:
		if net.online:
			net.play(Vector2.ZERO,1./60)
		await physics_frame

func said(line: String) -> bool:
	return net.lobby.lines.any(func(l): return line in l)

func key(code: int,shift:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.shift_pressed = shift
	coast._unhandled_input(event)

func here() -> Vector2:
	return coast.motion.point

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	check(not coast.dev.List.master(coast) and coast.dev.find("unhurt").is_empty(),"no such list to begin with")
	await until(func(): return "Mara" in net.shares.names and "Thorn" in net.shares.names,"both there",3600)
	mark(net.who)
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	mark(net.who+" done")
	quit()

func mara():
	await until(func(): return not net.gm.is_empty(),"the console makes her a game master",3600)
	check(said(Gm.LINES.made),"and she is told")
	key(KEY_F12,true)
	check(coast.dev.visible and coast.dev.List.heading(coast)=="Game master","now it opens")
	# Nothing hurts.
	check(coast.dev.use("unhurt"),"a press")
	await until(func(): return coast.fight.invincible and coast.dev.find("unhurt").on,"nothing hurts, and her own bar shows it",300)
	# To a place on the list, on a server where nobody else may.
	var fort: Array = preload("res://content.gd").data("landmarks").groups[0].stops[3]
	coast.list_places()
	coast.go_see(fort[0],fort[1],fort[2],"0:3")
	await until(func(): return here().distance_to(fort[1])<5,"she is at the fort",300)
	# Thorn, by the Travelers page.
	if not coast.dev.visible:
		key(KEY_F12,true)
	check(not coast.dev.use("fetch"),"nobody is chosen yet")
	check(coast.dev.use("choose") and net.picking and coast.panel.visible and coast.panel.page=="travelers" and not coast.dev.visible,"the Travelers page opens")
	await still(20)
	var names: Array = net.roster.list.get_children().filter(func(b): return b is Button and b.text.begins_with("Thorn"))
	check(names.size()==1,"with Thorn on it")
	names[0].pressed.emit()
	check(net.selected=="Thorn" and coast.dev.visible and not coast.panel.visible and not net.picking,"picked, and the panel is back")
	check(coast.dev.use("fetch"),"bring them here")
	await until(func(): return net.others.has("Thorn") and net.others.Thorn.visible,"Thorn is there",600)
	mark("fetched")
	# To everybody.
	check(coast.dev.use("say") and net.lobby.input.visible and net.lobby.calling and not coast.dev.visible,"a line to write on")
	net.lobby.input.text = "The gate opens at dusk."
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	net.lobby._input(enter)
	await until(func(): return said("Mara, game master · The gate opens at dusk."),"everybody reads it, she too",300)
	check(not net.lobby.input.visible,"and it is put away")
	# The sky.
	key(KEY_F12,true)
	check(coast.dev.use("sky_storm"),"a storm")
	await until(func(): return coast.weather.cloud>.95 and coast.weather.fall>.5 and coast.dev.find("sky_storm").on,"over her",600)
	await until(func(): return seen("Thorn tried"),"Thorn has tried all of it",3600)
	check(net.gm.unhurt and net.gm.sky=="storm","and changed none of it")
	# Out with them.
	check(coast.dev.use("away") and coast.dev.asking=="away","it asks first")
	await still(30)
	check("Thorn" in net.shares.names and coast.dev.sure(),"and then")
	await until(func(): return "Thorn" not in net.shares.names,"Thorn is gone",600)
	mark("away")
	# The console takes it back.
	await until(func(): return net.gm.is_empty(),"and then she is one no more",3600)
	await still(5)
	check(not coast.fight.invincible and not coast.dev.visible and said(Gm.LINES.unmade),"with nothing left of it")

func thorn():
	await until(func(): return seen("fetched") and said(Gm.LINES.fetched % "Mara"),"brought to her, and told by whom",7200)
	await until(func(): return net.others.has("Mara"),"there she is",300)
	await until(func(): return said("Mara, game master · The gate opens at dusk."),"Thorn reads it as well",1800)
	await until(func(): return coast.weather.cloud>.95 and coast.weather.fall>.5,"the storm is over them too",1200)
	check(net.gm.is_empty(),"and nothing tells them how")
	# A client that has been tampered with.
	var at := here()
	net.gm = {"unhurt":false,"cloak":false,"sky":"","hours":0}
	key(KEY_F12,true)
	check(coast.dev.visible,"they can open a panel of their own making")
	net.selected = "Mara"
	for id in ["unhurt","cloak","hour","sky_clear","go","fetch","free","up"]:
		coast.dev.use(id)
	net.master("away","Mara")
	net.master("say","I am in charge now.")
	net.send("goto","0:3")
	await still(180)
	check(here().distance_to(at)<2 and not coast.fight.invincible and net.online,"and none of it does a thing")
	check(not said("in charge"),"nobody hears of it")
	check(coast.weather.cloud>.95,"the storm goes on")
	net.gm = {}
	net.selected = ""
	mark("Thorn tried")
	await until(func(): return net.phase=="gate" and not net.online,"sent away",3600)
	check("sent you away" in net.gate.status.text,"and told so: "+net.gate.status.text)
	await still(60)
	net.quick_login("Thorn")
	await until(func(): return net.phase=="gate" and "come back in" in net.gate.status.text,"and not let in again yet: "+net.gate.status.text,900)
