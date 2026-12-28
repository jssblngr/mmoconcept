# Fishing in shared play: a real server and two real clients (tools/fishing.sh).
# Mara borrows a rod, casts, hooks a fish off the beach and answers its pulls,
# with a simulated angler's hand on the mouse. Thorn stands by without a rod
# and sees it all. Works over tools/netem.py as well.
# With picture=folder Thorn's client draws, and keeps what a bystander sees.
extends SceneTree

const Anglers = preload("res://tests/making/anglers.gd")
const Fishing = preload("res://making/fishing.gd")
const BEACH := Vector2(1315,3946)
var coast
var net
var root_path := ""
var pictures := ""

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("picture="):
			pictures = arg.trim_prefix("picture=")
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func play(heading:=Vector2.ZERO):
	if net.online:
		net.play(heading,1./60)
	await physics_frame

func until(test: Callable,label: String,most:=60.0):
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec()-from<most*1000:
		if test.call():
			print("Pass ",label)
			return
		if net.get("world"):
			await physics_frame
		else:
			await play()
	printerr("FAIL ",label," at ",coast.motion.point," words ",coast.stage.words if coast.stage else ""," log ",coast.fight.events)
	quit(1)
	await process_frame

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func view():
	for entry in coast.stage.views.values():
		if entry[0].id=="west_water":
			return entry[0]
	return null

func lines() -> Array:
	var v = view()
	return Fishing.read(v.latest,v.at).lines if v and v.latest else []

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
	await until(func(): return seen("placed") and coast.motion.point.distance_to(BEACH)<25,"placed")
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	quit()

func mara():
	await until(func(): return coast.stage.offered() and coast.stage.words=="Fish here","offered the water")
	coast.interact()
	await create_timer(1.0).timeout
	check(not coast.stage.at_it,"no rod, no fishing")
	mark("asked")
	await until(func(): return seen("lent"),"lent a rod")
	await until(func(): return coast.stage.offered(),"offered again")
	coast.interact()
	await until(func(): return coast.stage.at_it and coast.hero.tool!=null,"at it, rod in hand")
	# Bait on the hook, with Q as anybody would.
	await until(func(): return "bread" in coast.stage.words and coast.book.bag.get("bait",0)==9,"bait in the satchel, bread on the hook")
	var key := InputEventKey.new()
	key.keycode = KEY_Q
	key.pressed = true
	coast._unhandled_input(key)
	await until(func(): return "bait (9 left)" in coast.stage.words,"bait on the hook")
	check(not coast.fight.archery.bow,"and no bow taken up")
	var who := Anglers.new("plain","west_water",view().at,4)
	var from := Time.get_ticks_msec()
	while who.landed<1 or not coast.book.bag.keys().any(func(id): return id not in ["torch","bait"]) or lines().any(func(l): return l.phase==Fishing.HOLDING):
		if Time.get_ticks_msec()-from>240000:
			printerr("FAIL nothing landed in four minutes: ",coast.fight.events)
			quit(1)
			return
		var answer: Array = who.mind({"at_it":coast.stage.at_it,"id":coast.stage.id(),"time":Time.get_ticks_msec()/1000.0,"mine":coast.stage.mine.back()[1],
			"shown":view().latest if view() else [],"words":coast.stage.words,"balance":coast.fight.player.balance,"point":coast.motion.point})
		if answer[2]:
			coast.interact()
		if lines().any(func(l): return l.phase==Fishing.FIGHT):
			mark("fighting")
		await play(answer[0])
	print("Pass landed one: ",who.casts," casts, bites after ",who.bites," s, fights of ",who.fights," s, bag ",coast.book.bag)
	check(coast.book.bag.get("bait",0)<9,"bait is used up")
	mark("landed")

func thorn():
	await until(func(): return net.others.has("Mara") and net.others.Mara.tool!=null,"Mara seen with a rod",90)
	await until(func(): return lines().any(func(l): return l.phase==Fishing.WAITING and l.hook==1),"the colour of her float says bait",120)
	await until(func(): return seen("fighting") and lines().any(func(l): return l.phase==Fishing.FIGHT),"her fight seen",240)
	var v = view()
	check(v.actor(0)==net.others.Mara,"the line starts at her rod")
	if pictures:
		coast.zoom = 22
		for k in 3:
			for i in 40:
				await play()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/fishing_company_%d.jpg" % [pictures,k],.9)
	await until(func(): return seen("landed"),"and landed",240)
	check(not coast.stage.at_it,"with hands free")
	mark("free")

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",90)
	var w = net.world
	for s in w.habitat.actors:
		if s.point.distance_to(BEACH)<120:
			s.health = 0
			s.dead_time = -1e6
	var m = w.people.Mara
	var t = w.people.Thorn
	for g in w.people.values():
		g.halt()
	m.fight.motion.point = BEACH
	t.fight.motion.point = BEACH+Vector2(9,14)
	await create_timer(.6).timeout
	mark("placed")
	await until(func(): return seen("asked"),"Mara asked")
	m.book.visits.append(Fishing.ROD)
	m.book.bag.bait = 9
	m.changed = true
	mark("lent")
	await until(func(): return seen("landed") and seen("free"),"one landed, and seen",300)
	print("Pass the server saw it through. Delay as measured: ",w.people.values().map(func(g): return g.delay))
