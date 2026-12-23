# Fishing in shared play: a real server and two real clients (tools/fishing.sh).
# Mara borrows a rod, casts, reads the float and lands a fish off the beach,
# with a simulated angler's hand on the mouse. Thorn stands by without a rod,
# sees it all, and lifts out her next one. Works over tools/netem.py as well.
# With picture=folder Thorn's client draws, and keeps what a bystander sees.
extends SceneTree

const Anglers = preload("res://tests/making/anglers.gd")
const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")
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
	var who := Anglers.new("careful","west_water",view().at,4)
	var from := Time.get_ticks_msec()
	while who.landed<1 or not coast.book.bag.keys().any(func(id): return id!="torch") or lines().any(func(l): return l.phase==Fishing.HOLDING):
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
	mark("landed")
	await until(func(): return seen("second") and lines().any(func(l): return l.phase==Fishing.FIGHT),"a second one on")
	await until(func(): return lines().any(func(l): return l.phase==Fishing.HOLDING),"and a friend has lifted it out",40)
	check(coast.fight.events.any(func(e): return "Thorn" in e),"told who did it: %s" % [coast.fight.events])
	mark("thanked")
	await until(func(): return seen("free"),"Thorn is free again")

func thorn():
	await until(func(): return net.others.has("Mara") and net.others.Mara.tool!=null,"Mara seen with a rod",90)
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
	await until(func(): return coast.stage.offered() and coast.stage.words=="Lift out Mara’s fish","offered her fish to lift: "+coast.stage.words,90)
	coast.interact()
	await until(func(): return seen("thanked"),"lifted it")
	await until(func(): return not coast.stage.at_it and not coast.stage.words.begins_with("Lift"),"with hands free again")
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
	mark("lent")
	await until(func(): return seen("landed"),"one landed",300)
	# A heavy one on, beaten, and near Thorn.
	var water = w.making.works.west_water
	var hand = w.making.people.Mara
	var line = water.lines[hand]
	var fish = water.shoal.filter(func(f): return f.kind=="pollock")[0]
	m.fight.motion.point = Vector2(1312,3926.5)
	t.fight.motion.point = Vector2(1318.2,3922.6)
	await physics_frame
	await physics_frame
	fish.arrive(Vector2(1316,3921.5),Vector2(1316,3921.5))
	fish.state = Fish.TAKING
	water.hooked(line,fish)
	fish.life = 0
	fish.saw = true
	fish.begin(Fish.SPENT,60)
	mark("second")
	while not seen("free"):
		if line.phase==Fishing.FIGHT:
			line.slack = 0
			fish.clock = 60
		await physics_frame
		if seen("stop"):
			quit(1)
			return
	print("Pass the server saw it through. Delay as measured: ",w.people.values().map(func(g): return g.delay))
