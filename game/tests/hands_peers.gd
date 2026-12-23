# The example post in shared play: a real server and two real clients
# (tools/hands.sh). Mara works it, Thorn stands by, sees, and walks into the
# log. Works over tools/netem.py as well.
extends SceneTree

const Bench = preload("res://tests/making/bench.gd")
const Post = preload("res://tests/making/post.gd")
const Work = preload("res://making/work.gd")
const Protocol = preload("res://protocol.gd")
const AT := Vector2(1656,3940)
var coast
var net
var root_path := ""
var worst := 0.0
var corrected := 0
var steps := 0

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	var block: Dictionary = Post.BLOCK.duplicate(true)
	block.tuning.merge({"lies":14.0,"gain":.45},true)
	Bench.use({"post":block})
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func play(heading:=Vector2.ZERO):
	if net.online:
		net.play(heading,1./60)
		steps += 1
		if net.prediction.correction>.02:
			corrected += 1
		worst = maxf(worst,net.prediction.correction)
	await physics_frame

func until(test: Callable,label: String,heading:=Vector2.ZERO):
	for i in 1500:
		if test.call():
			print("Pass ",label)
			return
		if net.get("world"):
			await physics_frame
		else:
			await play(heading)
	printerr("FAIL ",label," at ",coast.motion.point," words ",coast.stage.words if coast.stage else "")
	quit(1)
	await process_frame

func view():
	for entry in coast.stage.views.values():
		if entry[0].id=="near_post":
			return entry[0]
	return null

func state() -> int:
	var v = view()
	return v.latest[0] if v and v.latest else -1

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
	await until(func(): return seen("placed") and coast.motion.point.distance_to(AT)<8,"placed")
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	print(net.who," steps ",steps,", corrected over 2 cm ",corrected,", worst ",snappedf(worst,.001)," m")
	quit()

func mara():
	await until(func(): return coast.stage.offered() and coast.action.text=="E    Rock the post","offered")
	coast.interact()
	await until(func(): return coast.stage.at_it and coast.hero.tool!=null,"at it, pole in hand")
	mark("begun")
	await until(func(): return seen("watched"),"seen by another")
	# Push with the swing, as it is on screen.
	var last := -60
	for i in 60*60:
		var v = view()
		if state()!=Post.STANDING:
			break
		var lean: Vector2 = v.drawn[1]
		var with := Vector2(signf(lean.x),0)
		if absf(lean.x)>(.05+.25*v.drawn[2])*.8 and i-last>50:
			last = i
			coast.interact()
		await play(with)
	await until(func(): return state()==Post.LYING and coast.book.bag.get("grain",0)>=2,"brought down, and paid")
	mark("down")
	await until(func(): return state()==Post.STANDING and seen("bumped"),"set up again")
	if not coast.stage.at_it:
		await until(func(): return coast.stage.offered(),"offered again")
		coast.interact()
		await until(func(): return coast.stage.at_it,"at it again")
	mark("again")
	await until(func(): return seen("ready"),"both ready")
	# The line drops in the middle of it.
	net.disconnect_user("test")
	await create_timer(1.5).timeout
	check(coast.stage.views.is_empty() and coast.hero.tool==null,"nothing stays on screen")
	net.quick_login("Mara")
	await until(func(): return net.online and coast.stage.offered(),"back, and offered it afresh")
	mark("returned")

func thorn():
	await until(func(): return seen("begun") and net.others.has("Mara") and net.others.Mara.tool!=null,"Mara seen at work")
	mark("watched")
	await until(func(): return state()==Post.LYING and seen("down"),"seen to fall")
	# Straight at the log, and held by it.
	var way: Vector2 = view().latest[3]
	var side := Vector2(0,1) if coast.motion.point.y>AT.y else Vector2(0,-1)
	var middle := AT+way*2.0
	coast.following = true
	for i in 240:
		var goal := middle+side*2.6
		if coast.motion.point.distance_to(goal)<.3:
			break
		await play(coast.motion.point.direction_to(goal))
	worst = 0
	corrected = 0
	steps = 0
	for i in 100:
		await play(-side)
	coast.following = false
	var off := absf(coast.motion.point.y-AT.y)
	check(off>.5 and off<.75,"the log holds them off (%.2f m from its middle)" % off)
	mark("bumped")
	await until(func(): return state()==Post.STANDING and seen("again"),"it stands again")
	await until(func(): return coast.motion.point.distance_to(AT)<8,"near")
	mark("ready")
	await until(func(): return not net.others.has("Mara"),"Mara gone")
	await until(func(): return state()==Post.STANDING and seen("returned"),"Mara back")
	# Esc.
	coast.following = true
	for i in 200:
		if coast.stage.offered():
			break
		await play(coast.motion.point.direction_to(AT))
	coast.stop()
	coast.interact()
	await until(func(): return coast.stage.at_it,"Thorn begins")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	coast._unhandled_input(esc)
	await until(func(): return not coast.stage.at_it and coast.hero.tool==null,"and stops with Esc")

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var w = net.world
	for s in w.habitat.actors:
		if s.point.distance_to(AT)<120:
			s.health = 0
			s.dead_time = -1e6
	for g in w.people.values():
		g.halt()
	w.people.Mara.fight.motion.point = AT+Vector2(-1.6,-.6)
	w.people.Thorn.fight.motion.point = AT+Vector2(2,4)
	await create_timer(.6).timeout
	mark("placed")
	await until(func(): return seen("returned"),"Mara returned")
	if w.making.works.near_post.hands.any(func(h): return h.who=="Mara"):
		printerr("FAIL a dropped connection kept its place")
		quit(1)
	print("Delay as measured: ",w.people.values().map(func(g): return g.delay))
