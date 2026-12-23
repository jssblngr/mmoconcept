# The forge in shared play (docs/crafting/forge.md): a real server and two real
# clients (tools/forge.sh). Mara is the smith, Thorn blows the fire and strikes
# between. Then Mara's line drops, and Thorn finishes the head.
extends SceneTree

const Forge = preload("res://making/forge.gd")
const Hands = preload("res://making/hands.gd")
var coast
var net
var root_path := ""
var at: Vector2
var along: Vector2
var facing: Vector2
var tuning: Dictionary

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	tuning = Hands.KINDS.forge.tuning
	at = Hands.KINDS.forge.works.yard_anvil.at
	along = Vector2.from_angle(deg_to_rad(tuning.turn))
	facing = Vector2(along.y,-along.x)
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func point(place: float,weight: float) -> Vector2:
	var angle := atan((place-Forge.CENTRE)*tuning.piece/tuning.stand)
	return (facing*cos(angle)+along*sin(angle))*(.08+.86*weight)

func play(heading:=Vector2.ZERO):
	if net.online:
		net.play(heading,1./60)
	await physics_frame

func pause(count: int,heading:=Vector2.ZERO):
	for i in count:
		await play(heading)

func until(test: Callable,label: String,heading:=Vector2.ZERO):
	for i in 2400:
		if test.call():
			print("Pass ",label)
			return
		await play(heading) if not net.get("world") else await physics_frame
	printerr("FAIL ",label," words ",coast.stage.words if coast.stage else "")
	quit(1)
	await process_frame

func shown() -> Array:
	for entry in coast.stage.views.values():
		return entry[0].latest
	return []

func state() -> int:
	return shown()[0] if shown() else -1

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
	await until(func(): return seen("placed") and coast.motion.point.distance_to(at)<8,"placed")
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	quit()

func mara():
	await until(func(): return coast.stage.offered() and coast.action.text=="E    Work the iron","offered")
	coast.interact()
	await until(func(): return coast.stage.at_it and coast.hero.tool!=null and state()==Forge.FIRE,"at it, tongs in hand",point(4,.4))
	mark("begun")
	await until(func(): return seen("joined"),"a friend comes",point(4,.2))
	await until(func(): return Forge.heats_of(shown()[1]).max()>.85,"it comes to yellow",point(4,.6))
	check(coast.zoom<6,"the camera is near")
	coast.interact()
	await until(func(): return state()==Forge.ANVIL,"lifted out",point(4,.8))
	mark("lifted")
	for i in 5:
		coast.interact()
		await pause(58,point(4,.8))
	check(shown()[6]>=5,"blows are seen to land (%d)" % shown()[6])
	mark("struck")
	await until(func(): return seen("answered"),"and answered",point(4,.8))
	mark("dropping")
	net.disconnect_user("test")
	await create_timer(1.0).timeout
	check(coast.stage.views.is_empty() and coast.hero.tool==null and coast.zoom>10,"nothing stays on screen, and the camera is their own again (%.1f)" % coast.zoom)

func thorn():
	await until(func(): return seen("begun") and coast.stage.offered() and coast.action.text=="E    Lend a hand at the forge","offered a place")
	coast.interact()
	await until(func(): return coast.stage.at_it and coast.hero.tool!=null,"beside them")
	mark("joined")
	for i in 3:
		coast.interact()
		await pause(60)
	check(shown()[11]>=2,"the bellows are seen to blow (%d)" % shown()[11])
	await until(func(): return state()==Forge.ANVIL,"seen lifted")
	var before: int = shown()[6]
	for i in 5:
		coast.interact()
		await pause(58,point(3,.7))
	check(shown()[6]-before>=6,"two hammers on one bar (%d)" % (shown()[6]-before))
	mark("answered")
	await until(func(): return seen("dropping") and not net.others.has("Mara"),"Mara gone")
	await until(func(): return coast.stage.words.begins_with("Quench it"),"the bar is Thorn's",-along)
	coast.interact()
	await until(func(): return state()==Forge.DONE,"quenched",-along)
	await until(func(): return coast.stage.words=="Take another bar","and another waits",-along)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	coast._unhandled_input(esc)
	await until(func(): return not coast.stage.at_it and coast.hero.tool==null,"Esc stops")
	mark("finished")

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var w = net.world
	for g in w.people.values():
		g.halt()
	w.people.Mara.fight.motion.point = at-facing*1.6
	w.people.Thorn.fight.motion.point = at-facing*1.4+along*1.1
	await create_timer(.6).timeout
	mark("placed")
	await until(func(): return seen("finished"),"finished")
	if w.making.works.yard_anvil.hands:
		printerr("FAIL somebody is still at it")
		quit(1)
	print("Delay as measured: ",w.people.values().map(func(g): return g.delay))
	quit()
