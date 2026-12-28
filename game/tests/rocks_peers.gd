# SPOILERS (docs/teachers.md). The lagoon on a night without a moon, in shared
# play: a real server and two real clients (tools/rocks.sh). Mara has a light of
# their own. Thorn has none, tries it alone, and is led over by Mara. Then the light
# goes out, and Thorn goes home without. Each goes only by what their own client is
# told.
extends SceneTree

const Moonlight = preload("res://moonlight.gd")
const Training = preload("res://training.gd")
const SHORE := Vector2(1440,5998.5)
const ISLET := Vector2(1440,6041.5)
const SIDE := Vector2(1.1,0)
var coast
var net
var root_path := ""
var worst := 0.0
# The most their own game may be off while they walk over. A step that comes too late
# is .075 m, and that happens on dry land as well.
const JERK := .23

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

func until(test: Callable,label: String,most:=1800,heading:=Callable()):
	for i in most:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if test.call():
			print("Pass ",label," (%.0f s)" % (i/60.0))
			return
		if not net.world and net.online:
			net.play(heading.call() if heading.is_valid() else Vector2.ZERO,1./60)
			worst = maxf(worst,net.prediction.correction)
		await physics_frame
	check(false,label+" at %s" % coast.motion.point)
	await process_frame

func toward(at: Vector2) -> Vector2:
	var way: Vector2 = at-coast.motion.point
	return way.normalized()*clampf(way.length()*1.1,.2,1.0) if way.length()>.15 else Vector2.ZERO

func there(at: Vector2) -> Callable:
	return func(): return coast.motion.point.distance_to(at)<.5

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
	coast.following = true
	if net.who=="Thorn":
		await thorn()
	else:
		await mara()
	mark(net.who+" done")
	quit()

func mara():
	await until(func(): return seen("ready") and coast.motion.point.distance_to(SHORE-SIDE)<3 and coast.book.own_light(),"on the shore, and it is theirs to light")
	await until(func(): return seen("alone"),"until Thorn has tried it alone")
	coast.bar.number(6,false)
	await until(func(): return coast.motion.lit==Moonlight.OWN.reach,"lit, and their own game knows how far",600)
	check(not coast.lagoon.open,"without a moon there is no way")
	mark("lit")
	# Not at a run, so that the other can keep up.
	await until(func(): return coast.motion.point.y>6009,"out on the rocks",1800,func(): return toward(ISLET-SIDE)*.8)
	worst = 0.0
	await until(there(ISLET-SIDE),"over the water in their own light",1800,func(): return toward(ISLET-SIDE)*.8)
	check(worst<JERK,"without a jerk (%.3f m)" % worst)
	await until(func(): return seen("led"),"until Thorn is there",1800)
	coast.bar.number(6,false)
	await until(func(): return coast.motion.lit==0.0,"and out",600)
	mark("out")

func thorn():
	await until(func(): return seen("ready") and coast.motion.point.distance_to(SHORE+SIDE)<3,"on the shore")
	for i in 240:
		net.play(Vector2(0,1),1./60)
		await physics_frame
	check(coast.motion.point.y<6006 and not coast.lagoon_view.rocks.visible,"alone they stand before water (at %s)" % coast.motion.point)
	mark("alone")
	await until(func(): return seen("lit") and coast.motion.map.bearers.size()==1,"somebody has a light")
	# Beside Mara and a little behind. Whoever runs on to the very edge of the light
	# is off by a step or two there, now and then, and so is whoever pushes against
	# the water at the moment it is lit.
	var beside := func():
		var m: Vector2 = net.others.Mara.point
		return toward(ISLET+SIDE if m.distance_to(ISLET-SIDE)<1.5 else m+SIDE*2-Vector2(0,1))
	await until(func(): return coast.motion.point.y>6009,"out on the rocks",1800,beside)
	worst = 0.0
	await until(there(ISLET+SIDE),"led over the water",1800,beside)
	check(worst<JERK,"without a jerk either (%.3f m)" % worst)
	check(coast.motion.lit==0.0 and not coast.book.own_light(),"in a light that isn’t theirs")
	mark("led")
	await until(func(): return seen("out") and coast.motion.map.bearers.is_empty(),"it is dark again",1800)
	await until(there(SHORE+SIDE),"and home without",1800,func(): return toward(SHORE+SIDE))
	for i in 240:
		net.play(Vector2(0,1),1./60)
		await physics_frame
	check(coast.motion.point.y<6006,"and not over again (at %s)" % coast.motion.point)

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	put(m,SHORE-SIDE)
	put(w.people.Thorn,SHORE+SIDE)
	var skill: String = Moonlight.LESSON.skill
	m.book.lessons[skill] = Training.threshold(10)
	m.book.materials[skill] = 10
	m.book.starts[skill] = 6
	m.book.practice += m.book.lessons[skill]
	m.book.apply_training()
	m.fight.player.spirit = m.fight.player.spirit_max
	m.changed = true
	mark("ready")
	await until(func(): return seen("led"),"on the server",7200)
	# Their own game is there first. The last steps are still on their way to the server.
	await until(func(): return w.people.Thorn.fight.motion.point.distance_to(ISLET+SIDE)<1,"and the last steps",60)
	check(not w.lagoon.open and w.people.Thorn.book.led!=Moonlight.NEVER and w.people.Thorn.fight.motion.point.distance_to(ISLET+SIDE)<1,"Thorn is over, and it is known that somebody led them")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both are done",7200)

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
