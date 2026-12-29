# SPOILERS. Say and Pardon in shared play, and the fire at the Open Camp (upper.gd): a real
# server and two real clients (tools/upper.sh). What Mara says at one stone the other stone
# says to Thorn, six hundred metres off, and nobody hears it on the way; the limits of
# speech hold as they do anywhere. Then Mara lights the fire and Thorn sees it burn. Each
# goes only by what their own client is told.
extends SceneTree

const Upper = preload("res://upper.gd")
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

func until(test: Callable,label: String,most:=2400):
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

func still(steps: int):
	for i in steps:
		if not net.world:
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
	mark(net.who)
	coast.following = true
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	mark(net.who+" done")
	quit()

func heard(line: String) -> Array:
	return net.lobby.lines.filter(func(l): return line in l)

func at_stone(k: int) -> bool:
	return coast.motion.point.distance_to(Upper.DATA.stones.at[k])<6

func mara():
	await until(func(): return seen("placed") and at_stone(0),"at one stone")
	await until(func(): return seen("Thorn listens"),"and somebody at the other")
	net.send("say","","Is there anybody there")
	await until(func(): return heard("Yes and it is cold"),"an answer")
	check(heard("Yes and it is cold")[0].begins_with(Upper.STONE),"out of the stone, whoever it was")
	check(coast.upper_view.bubble!=null and coast.upper_view.bubble.text=="Yes and it is cold","and over it")
	# Nobody can say more there than anywhere else.
	await still(60)
	net.send("say","","x".repeat(161))
	net.send("say","","One")
	net.send("say","","Two at once")
	mark("said")
	await until(func(): return seen("between"),"he goes")
	await still(60)
	net.send("say","","A secret")
	await still(60)
	mark("secret")
	await until(func(): return seen("back"),"he is back")
	await still(60)
	net.send("say","","Good night")
	await until(func(): return seen("camp") and coast.motion.point.distance_to(Upper.camp())<4,"at the Open Camp")
	await until(func(): return coast.upper_view.laid.visible or coast.upper_view.offer(coast.motion)=="light","it is laid")
	net.send(Upper.VERB,"","lay")
	coast.tend_fire("light")
	await until(func(): return coast.upper_view.fire>.9,"it burns")
	check(coast.upper_view.offer(coast.motion)=="","and wants nothing")
	mark("lit")
	await until(func(): return seen("Thorn done"),"and he has seen it")

func thorn():
	await until(func(): return seen("placed") and at_stone(1),"at the other")
	await still(30)
	mark("Thorn listens")
	await until(func(): return heard("Is there anybody there"),"the stone says something")
	check(heard("Is there anybody there")[0].begins_with(Upper.STONE),"and not who")
	net.send("say","","Yes and it is cold")
	await until(func(): return heard("One"),"and it goes on")
	await still(40)
	check(heard("xxxx").is_empty() and heard("Two at once").is_empty(),"no longer and no faster than anybody speaks")
	mark("heard")
	await until(func(): return seen("secret"),"on the way back he listens")
	check(heard("A secret").is_empty(),"and hears nothing")
	mark("nothing")
	await until(func(): return heard("Good night"),"at the stone he does")
	mark("night")
	await until(func(): return seen("lit"),"the fire")
	await until(func(): return coast.upper_view.fire>.9,"burns for him as well")

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	var a: Vector2 = Upper.DATA.stones.at[0]
	var b: Vector2 = Upper.DATA.stones.at[1]
	put(m,a+Vector2(0,-3))
	put(t,b+Vector2(0,-3))
	mark("placed")
	await until(func(): return seen("heard"),"they have spoken",7200)
	put(t,b+Vector2(-20,-30))
	mark("between")
	await until(func(): return seen("nothing"),"nobody in between hears",7200)
	put(t,b+Vector2(0,-3))
	mark("back")
	await until(func(): return seen("night"),"good night",7200)
	put(m,Upper.camp()+Vector2(0,-1.6))
	put(t,Upper.camp()+Vector2(4,-6))
	mark("camp")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both have seen the fire",7200)
	check(w.upper.burns>100 and not w.upper.laid,"which the server keeps")

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
