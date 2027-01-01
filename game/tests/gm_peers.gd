# A game master in shared play (server/gm.gd): a real server and two real clients
# (tools/gm.sh). Mara is made one in the server's own console while she plays, and does
# what is on her panel by pressing it. Thorn is an ordinary player, whose client then asks
# for the same things. Each goes only by what their own client is told.
extends SceneTree

const Gm = preload("res://server/gm.gd")
const Gaol = preload("res://server/gaol.gd")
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
	check(coast.dev.use("choose") and net.picking and coast.windows.showing("travelers") and not coast.dev.visible,"the Travelers page opens")
	await still(20)
	var names: Array = net.roster.list.get_children().filter(func(b): return b is Button and b.text.begins_with("Thorn"))
	check(names.size()==1,"with Thorn on it")
	names[0].pressed.emit()
	check(net.selected=="Thorn" and coast.dev.visible and not coast.windows.any() and not net.picking,"picked, and the panel is back")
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
	# Nobody sees her, and she sees and hears them.
	check(coast.dev.use("unseen"),"unseen")
	await until(func(): return net.gm.unseen and coast.fight.unseen and not coast.hero.veil.is_empty() and coast.dev.find("unseen").on,"her own bar says so, and she is pale to herself",300)
	check(net.prediction.neighbors.is_empty() or net.prediction.neighbors.size()==1,"still told of Thorn")
	mark("veiled")
	await until(func(): return said("Is she gone?"),"she hears Thorn",1800)
	check(net.others.has("Thorn"),"and sees them")
	var from := here()
	# Straight through them, which both ends have to think possible.
	var there: Vector2 = net.about.Thorn[0]
	var way: Vector2 = from.direction_to(there)
	var off := 0.0
	coast.following = true
	for i in 90:
		net.play(way,1./60)
		await physics_frame
		off = maxf(off,net.prediction.offset.length())
	coast.following = false
	await still(30)
	check(here().distance_to(from)>from.distance_to(there)+1 and off<.3,"she walks, through Thorn, and the server agrees where (%.1f m, %.1f to them, %.2f off at most)" % [here().distance_to(from),from.distance_to(there),off])
	net.send("say","","Here I am.")
	await until(func(): return coast.fight.events.has(Gm.LINES.mute),"nobody hears her, and she is told so",300)
	# Out and in again, and still nobody hears of her.
	net.sign_out()
	await still(60)
	net.quick_login("Mara")
	await until(func(): return net.online and net.gm.get("unseen")==true and coast.fight.unseen,"back, and as unseen as before",1800)
	await until(func(): return net.others.has("Thorn") and "Mara" in net.shares.names,"among the others",600)
	await still(60)
	mark("back")
	await until(func(): return seen("Thorn alone"),"Thorn has seen and heard nothing of it",3600)
	if not coast.dev.visible:
		key(KEY_F12,true)
	check(coast.dev.use("unseen"),"and here she is")
	await until(func(): return not net.gm.unseen and not coast.fight.unseen and coast.hero.veil.is_empty() and coast.fight.invincible,"as herself again",300)
	mark("shown")
	await until(func(): return seen("Thorn sees"),"for Thorn as well",3600)
	net.selected = "Thorn"
	# Everybody near her to a place on the list, and she stays.
	if not coast.dev.visible:
		key(KEY_F12,true)
	await until(func(): return net.near_me()==["Thorn"],"Thorn is near",300)
	var stays := here()
	check(coast.dev.use("send_near") and coast.landmarks.visible and coast.landmarks.whom=="*","the list of places, for everybody near")
	var font: Array = preload("res://content.gd").data("landmarks").groups[3].stops[0]
	coast.landmarks.hide()
	coast.landmarks.chosen.emit(font[0],font[1],font[2],"3:0")
	await until(func(): return not net.others.has("Thorn") and coast.fight.events.has(Gm.LINES.gone % [font[0],"Thorn"]),"Thorn is off, and she is told",600)
	check(here().distance_to(stays)<.1,"she stays")
	await until(func(): return seen("Thorn sent"),"Thorn is there",3600)
	# Into the gaol, and out again.
	key(KEY_F12,true)
	check(coast.dev.use("jail") and coast.dev.asking=="jail" and coast.dev.sure(),"half an hour for Thorn, once she is sure")
	await until(func(): return net.gm.gaol.has("Thorn") and coast.fight.events.has(Gm.LINES.jailed % ["Thorn",Gaol.WORDS.bars,"30 minutes"]),"and her list says so",600)
	await until(func(): return seen("Thorn behind bars"),"Thorn is in there",3600)
	if not coast.dev.visible:
		key(KEY_F12,true)
	check(coast.dev.use("solitary") and coast.dev.use("jail") and coast.dev.sure(),"and then alone")
	await until(func(): return coast.fight.events.has(Gm.LINES.jailed % ["Thorn",Gaol.WORDS.alone,"30 minutes"]),"which she is told as well",600)
	await until(func(): return seen("Thorn shut in"),"Thorn is in there too",3600)
	if not coast.dev.visible:
		key(KEY_F12,true)
	check(coast.dev.use("release"),"and out")
	await until(func(): return not net.gm.gaol.has("Thorn"),"which her list says too",600)
	await until(func(): return seen("Thorn let out"),"Thorn is back",3600)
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
	net.gm = {"unhurt":false,"unseen":false,"cloak":false,"sky":"","hours":0}
	key(KEY_F12,true)
	check(coast.dev.visible,"they can open a panel of their own making")
	net.selected = "Mara"
	for id in ["unhurt","unseen","cloak","hour","sky_clear","go","fetch","free","up"]:
		coast.dev.use(id)
	net.master("away","Mara")
	net.master("send","3:0 *")
	net.master("send","3:0 Mara")
	net.master("say","I am in charge now.")
	net.master("jail","30 Mara")
	net.master("solitary","30 Mara")
	net.send("goto","0:3")
	await still(180)
	check(here().distance_to(at)<2 and not coast.fight.invincible and net.online,"and none of it does a thing")
	check(not said("in charge"),"nobody hears of it")
	check(coast.weather.cloud>.95,"the storm goes on")
	net.gm = {}
	net.selected = ""
	mark("Thorn tried")
	await until(func(): return seen("veiled"),"Mara goes unseen",3600)
	await until(func(): return not net.others.has("Mara") and "Mara" not in net.shares.names,"she is nowhere, and on no list",600)
	net.send("say","","Is she gone?")
	# Every step until she is back: she walks, speaks, signs out and signs in meanwhile.
	var told := []
	for i in 7200:
		if seen("back") or seen("failed"):
			break
		if net.others.has("Mara") or "Mara" in net.shares.names or net.prediction.neighbors.size()>0 or said("Here I am.") or said("arrived"):
			told.append(i)
		net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(seen("back") and told.is_empty(),"and stays so, whatever she does: %s" % [told.slice(0,5)])
	mark("Thorn alone")
	await until(func(): return seen("shown"),"she shows herself",3600)
	await until(func(): return net.others.has("Mara") and net.others.Mara.visible and "Mara" in net.shares.names,"there she is again",600)
	mark("Thorn sees")
	var font: Array = preload("res://content.gd").data("landmarks").groups[3].stops[0]
	await until(func(): return here().distance_to(font[1])<5 and said(Gm.LINES.sent % ["Mara",font[0]]),"sent to the font, and told by whom",3600)
	await until(func(): return not net.others.has("Mara"),"without her",300)
	mark("Thorn sent")
	await until(func(): return here().distance_to(Gaol.place(0,0,true))<.5 and said("Mara, a game master, has put you behind bars in the gaol"),"behind the bars, and told by whom",3600)
	# Out of the cell and through the gate on foot, which isn't shut, and back again.
	coast.following = true
	for spot in [Vector2(-7.5,.35),Vector2(1.8,.35)]:
		var to := Vector2(Gaol.AT.x+spot.x,Gaol.AT.y-spot.y)
		for i in 600:
			if here().distance_to(to)<.3:
				break
			net.play(here().direction_to(to),1./60)
			await physics_frame
		await still(20)
		check(here().distance_to(to)<.8,"out of the cell and along the passage: %s" % Gaol.inside(here()))
	var far := -INF
	for i in 600:
		if said("Not past the bars"):
			break
		net.play(Vector2.RIGHT,1./60)
		await physics_frame
		far = maxf(far,Gaol.inside(here()).x)
	await still(30)
	check(said("Not past the bars") and Gaol.behind(coast.motion) and far>Gaol.BARS and far<Gaol.HALF.x,"and not past the gate for long: %.1f m, then %s" % [far,Gaol.inside(here())])
	mark("Thorn behind bars")
	await until(func(): return here().distance_to(Gaol.place(0))<.5 and said("Mara, a game master, has put you in solitary in the gaol"),"into a cell, and told by whom",3600)
	for i in 90:
		net.play(Vector2.RIGHT,1./60)
		await physics_frame
	check(here().distance_to(Gaol.place(0))>.3,"into its wall: %s" % Gaol.inside(here()))
	coast.following = false
	net.send("goto","0:3")
	await still(90)
	check(Gaol.cell_at(coast.motion)==0,"and no way out of it: %s" % Gaol.inside(here()))
	mark("Thorn shut in")
	await until(func(): return here().distance_to(font[1])<5 and said(Gaol.WORDS.out),"let out, back to the font",3600)
	mark("Thorn let out")
	await until(func(): return net.phase=="gate" and not net.online,"sent away",3600)
	check("sent you away" in net.gate.status.text,"and told so: "+net.gate.status.text)
	await still(60)
	net.quick_login("Thorn")
	await until(func(): return net.phase=="gate" and "come back in" in net.gate.status.text,"and not let in again yet: "+net.gate.status.text,900)
