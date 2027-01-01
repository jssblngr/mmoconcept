# A friend who walks along in their sleep, in shared play (server/lucid.gd): a real server
# and two real clients (tools/lucid.sh). They meet, Thorn signs out, Mara takes them along
# to a hound, and Thorn comes back and has dreamt of it. Mara is far away by then, and the
# lucid stays with her until the two meet. Mara's client also asks for all it has no
# right to. Each goes only by what their own client is told.
extends SceneTree

const Training = preload("res://training.gd")
const Lucid = preload("res://server/lucid.gd")
const Balance = preload("res://tests/balance.gd")
var coast
var net
var root_path := ""
var again := false
var apart := false        # from here on nobody may see both Thorn and their lucid

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	again = "again" in OS.get_cmdline_user_args()
	run.call_deferred()

func mark(label: String,words:=""):
	var f := FileAccess.open(root_path+"/"+label,FileAccess.WRITE)
	f.store_string(words)
	f.close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		mark("failed")
		quit(1)

func until(test: Callable,label: String,most:=1800,heading:=Callable()):
	for i in most:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if apart and net.others.has("Thorn") and net.others.keys().any(func(n): return n.begins_with("Thorn~")):
			check(false,"both of them in one place")
			return
		if test.call():
			print("Pass ",label," (%.0f s)" % (i/60.0))
			return
		if not net.world and net.online:
			net.play(heading.call() if heading.is_valid() else Vector2.ZERO,1./60)
		await physics_frame
	check(false,label+" at %s" % coast.motion.point)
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
	mark(net.who+(" again" if again else ""))
	coast.following = true
	if again:
		await back()
	elif net.who=="Thorn":
		await thorn()
	else:
		await mara()
	mark(net.who+(" back" if again else " done"))
	quit()

func said(line: String) -> bool:
	return net.lobby.lines.any(func(l): return line in l)

func still(steps: int):
	for i in steps:
		net.play(Vector2.ZERO,1./60)
		await physics_frame

func ask(message: Array):
	await still(40)              # the server heeds one in half a second
	net.send_json(message)

func thorn():
	coast.following = false
	await until(func(): return seen("known"),"they have walked together",3600)
	await still(30)

func mara():
	coast.following = false
	await until(func(): return seen("ready") and net.others.has("Thorn"),"both there",3600)
	# Nobody comes who isn't a friend, or is awake, or is oneself, or is nobody.
	await ask(["lucid","Thorn"])
	await until(func(): return said(Lucid.line("stranger","Thorn")),"first they must be friends",300)
	await ask(["friend","Thorn"])
	await until(func(): return "Thorn" in net.shares.get("friends",[]),"now they are",300)
	mark("friends")
	for odd in [["lucid","Thorn"],["lucid","Mara"],["lucid","Nobody"],["lucid","Thorn~Mara"],["lucid"],["unlucid","Thorn"]]:
		await ask(odd)
	await until(func(): return said(Lucid.line("none")),"and nobody comes who has no business to",300)
	check(not net.others.keys().any(func(n): return "~" in n),"nobody at all")
	await until(func(): return "Thorn" not in net.shares.names,"Thorn has signed out",3600)
	# As anybody would: the page, the name and the button. Until they have quite gone.
	net.select("Thorn")
	coast.open_page("travelers")
	await still(5)
	check(net.roster.dream_button.visible and net.roster.dream_button.text=="Bring along","the page offers it")
	for i in 30:
		if net.dreams_of("Thorn"):
			break
		net.roster.dream_button.pressed.emit()
		await still(45)
	check(net.dreams_of("Thorn"),"Thorn comes along")
	check(net.roster.dream_button.text=="Let go","and can be let go")
	check(net.others["Thorn~Mara"].tag.text.begins_with("Thorn’s lucid · Healer") and net.others["Thorn~Mara"].veil.size()==2,"seen for what they are: "+net.others["Thorn~Mara"].tag.text)
	check(not net.shares.names.any(func(n): return "~" in n),"and in nobody's list")
	coast.windows.close()
	# Out and back, straight through them.
	coast.following = true
	var worst := [0.0,0.0]
	for way in [Vector2.LEFT,Vector2.RIGHT,Vector2.LEFT,Vector2.RIGHT]:
		for i in 200:
			net.play(way,1./60)
			await physics_frame
			if net.dreams_of("Thorn"):
				worst[0] = maxf(worst[0],net.others["Thorn~Mara"].point.distance_to(coast.motion.point))
				worst[1] = maxf(worst[1],net.prediction.offset.length())
	print("  %.1f m apart at most, and put right by %.2f m" % worst)
	check(worst[0]>1 and worst[0]<10,"they keep up")
	check(worst[1]<.6,"and are never in the way")
	coast.following = false
	await orders()
	mark("walked")
	await until(func(): return seen("hound"),"a hound",600)
	coast.following = true
	await until(func(): return seen("dead"),"it falls",3600,func():
		var foes: Array = coast.fight.roster.list.filter(func(s): return s.health>0)
		return coast.motion.point.direction_to(foes[0].point) if foes and coast.motion.point.distance_to(foes[0].point)>.3 else Vector2.ZERO)
	coast.following = false
	await until(func(): return seen("far"),"Mara is far away",600)
	apart = true
	await until(func(): return said(Lucid.line("stirs","Thorn")),"Thorn signs in again, and she is told",3600)
	var row = coast.orders
	await until(func(): return row.followers and row.followers[0][6]>0 and "Thorn" in net.shares.names,"and how long there is",300)
	check(net.dreams_of("Thorn") and not net.others.has("Thorn"),"the lucid is still with her")
	coast.net.set_process(true)
	var pale: float = row.pale(row.followers[0])
	for i in 120:
		net.play(Vector2.ZERO,1./60)
		await physics_frame
	row._process(1./60)
	check(row.pale(row.followers[0])>pale+.02 and net.others["Thorn~Mara"].veil[0].get_shader_parameter("faint")>pale,"and grows pale: %.2f" % row.pale(row.followers[0]))
	mark("stirred")
	await until(func(): return not net.dreams_of("Thorn") and net.others.has("Thorn"),"they meet: the lucid is gone, and there they are",900)
	await until(func(): return said(Lucid.line("near","Thorn")) and row.followers.is_empty(),"and she is told",300)

func key(code: int):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	root.push_input(event)

func theirs() -> Vector2:
	return net.others["Thorn~Mara"].point

# As anybody would: the row above the bar, by its keys and with the mouse.
func orders():
	var row = coast.orders
	row._process(0)
	check(row.visible and row.called()=="Thorn" and row.known()==["free","close","wait","lead"],"the orders are there")
	for odd in [["order","dance"],["order"],["order",7],["order","lead","Mara"]]:
		net.send_json(odd)
	await still(20)
	if row.leading():
		row.let_go()
	await until(func(): return not row.leading() and row.followers[0][2]=="free","nothing odd comes of odd ones",600)
	key(KEY_9)
	await until(func(): return row.followers[0][2]=="wait","9 lets them wait",300)
	var post := theirs()
	coast.following = true
	for i in 240:
		net.play(Vector2.LEFT,1./60)
		await physics_frame
	coast.following = false
	await still(30)
	check(theirs().distance_to(post)<.6 and theirs().distance_to(coast.motion.point)>8,"and they do: %.1f m off" % theirs().distance_to(coast.motion.point))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = row.spot(1).get_center()
	row._gui_input(click)
	await until(func(): return row.followers[0][2]=="close" and theirs().distance_to(coast.motion.point)<3,"a click on the second calls them close",900)
	# Led: they go, and Mara doesn't.
	await until(func(): return row.rest()<=0,"ready to be led",3600)
	var stood: Vector2 = coast.motion.point
	coast.following = true
	key(KEY_0)
	check(not coast.following,"Mara stops first")
	await until(func(): return row.leading(),"0 leads them",300)
	check(coast.following,"and who was running runs on, as Thorn")
	var began := theirs()
	var worst := 0.0
	for i in 150:
		net.play(Vector2.RIGHT,1./60)
		await physics_frame
		worst = maxf(worst,net.prediction.offset.length())
	check(theirs().x-began.x>5,"Thorn goes: %.1f m" % (theirs().x-began.x))
	check(coast.motion.point.distance_to(stood)<1.2 and worst<.6,"and Mara doesn't: %.2f m, put right by %.2f" % [coast.motion.point.distance_to(stood),worst])
	coast.net.set_process(true)
	for i in 60:
		row._process(1./60)
	check(coast.orders.view(coast.hero.position).distance_to(net.others["Thorn~Mara"].position)<.7,"the view is with Thorn")
	key(KEY_ESCAPE)
	await until(func(): return not row.leading(),"Esc lets go",300)
	check(not coast.following and row.rest()>0 and row.followers[0][2]=="close","with Mara standing there, and they stay close as before")
	key(KEY_7)
	await until(func(): return row.followers[0][2]=="free" and theirs().distance_to(coast.motion.point)<6,"7, and they do as they see fit",900)

func back():
	coast.following = false
	apart = true
	await until(func(): return said(Lucid.line("dreamt","",{"with":"Mara"})) and said(Lucid.line("learned")),"they remember a face, and know a little more",300)
	check(not net.others.has("Mara") and net.others.is_empty(),"and nobody is there")
	await until(func(): return net.others.has("Mara"),"then Mara is",1800)
	check(not net.others.has("Thorn~Mara"),"alone")

func serve():
	var w = net.world
	check(w.dev,"a development server")
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	be(m,"Fighter")
	be(t,"Healer")
	var field := open_ground(w)
	put(m,field)
	put(t,field+Vector2(3,0))
	mark("ready")
	await until(func(): return w.lucids.acquainted("Mara","Thorn") and seen("friends"),"they know each other",3600)
	mark("known")
	await until(func(): return w.people.has("Thorn~Mara"),"Thorn walks with Mara",7200)
	check(not w.people.has("Thorn"),"and isn't here themselves")
	var path: String = w.path_for("Thorn")
	var was := FileAccess.get_file_as_string(path)
	await until(func(): return seen("walked"),"they walk",3600)
	var s = w.habitat.actors.filter(func(a): return a.definition.id=="holt_hound")[0]
	w.habitat.only([s])
	s.health = s.definition.health
	s.point = m.fight.motion.point+Vector2(-6,0)
	s.home = s.point
	mark("hound")
	await until(func(): return s.health<=0,"it falls",3600)
	mark("dead")
	var gain: int = w.lucids.asleep.Thorn.gain
	check(gain>0,"Thorn has learned something in their sleep: %d" % gain)
	check(FileAccess.get_file_as_string(path)==was,"and their save is as they left it")
	var there: Vector2 = m.fight.motion.point
	put(m,further(w,there))
	await until(func(): return w.people["Thorn~Mara"].fight.motion.point.distance_to(m.fight.motion.point)<4,"Mara is elsewhere, and Thorn comes after her",900)
	mark("far")
	await until(func(): return seen("Thorn again"),"Thorn is back",7200)
	check(w.people.has("Thorn~Mara") and w.people["Thorn~Mara"].dream.up==["Thorn"],"two of them")
	var between: float = w.people["Thorn~Mara"].fight.motion.point.distance_to(w.people.Thorn.fight.motion.point)
	check(between>=Lucid.DATA.both,"%.0f m from each other" % between)
	var due := int(JSON.parse_string(was).practice)+gain
	check(w.people.Thorn.book.practice==due,"with what they dreamt: %d" % due)
	await until(func():
		var now = JSON.parse_string(FileAccess.get_file_as_string(path))
		return now and int(now.practice)==due,"which is saved",600)
	check(FileAccess.file_exists(w.storage.path_join("../lucid.json")),"and so is who knows whom")
	await until(func(): return seen("stirred"),"Mara has seen how it is",900)
	put(m,w.people.Thorn.fight.motion.point+Vector2(3,0))
	await until(func(): return not w.people.has("Thorn~Mara"),"side by side there is one of them",10)
	await until(func(): return seen("Mara done") and seen("Thorn back"),"both have seen it",3600)

# Somewhere with room to walk to and fro.
func open_ground(w) -> Vector2:
	for d in w.habitat.motion.map.dens:
		if d.name=="HoltEast":
			w.habitat.motion.ensure_at(d.at)
			return w.habitat.motion.resume(d.at)
	return Vector2.ZERO

# And as far away as they have to be from each other.
func further(w,from: Vector2) -> Vector2:
	var m = w.habitat.motion
	for i in 32:
		var to: Vector2 = from+Vector2.from_angle(i*TAU/32)*(Lucid.DATA.both+80)
		m.ensure_at(to)
		if range(8).all(func(k): return m.clear_spot(to+Vector2.from_angle(k*TAU/8)*2)):
			return to
	return from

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
