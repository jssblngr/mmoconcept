# Two real clients and a server (tools/wisp.sh): Mara falls far off, gets up as
# a light and drifts into town to Thorn, who sees a light without a name. She
# can't make herself heard, he can. He raises her while she is far away.
extends SceneTree

const Walks = preload("res://walks.gd")
const Wisp = preload("res://wisp.gd")
const TOWN := Vector2(1456,3926)
const FELL := TOWN+Vector2(20,300)
var coast
var net
var path := ""

func _initialize():
	path = OS.get_environment("XDG_DATA_HOME")
	if not path.begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func mark(label): FileAccess.open(path+"/"+label,FileAccess.WRITE).close()
func seen(label) -> bool: return FileAccess.file_exists(path+"/"+label)

func check(ok,label):
	if ok:
		print("Pass ",label)
	else:
		printerr("FAIL ",label)

func until(test: Callable,label: String,way:=func(): return Vector2.ZERO):
	for i in 1500:
		if not net.get("world") and net.online:
			var to: Vector2 = way.call()
			coast.following = to!=Vector2.ZERO
			net.play(to,1./60)
		if test.call():
			print("Pass ",label)
			return
		await physics_frame
	printerr("FAIL ",label,"  at ",coast.motion.point," ",net.others.keys().map(func(o): return [o,net.others[o].point,net.others[o].state.fall]) if net.get("others") is Dictionary else ""," spirit ",coast.fight.player.spirit," health ",coast.fight.player.health," log ",coast.fight.events.slice(-4))
	quit(1)
	await process_frame

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		return await stage()
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	mark("done"+net.who)
	quit()

# On the server: who stands and lies where. Everything else they do themselves.
func stage():
	var w = net.world
	w.habitat.only([])
	while w.people.size()<2:
		await physics_frame
	var m = w.people.Mara
	var t = w.people.Thorn
	for x in range(-12,13):
		for y in range(-12,13):
			m.book.walks.add(Walks.square(TOWN)+Vector2i(x,y))
	m.fight.motion.ensure_at(FELL)
	m.fight.motion.point = m.fight.motion.resume(FELL)
	t.fight.motion.point = t.fight.motion.resume(TOWN)
	m.fight.player.health = 0
	m.fight.player.blow = 9
	t.book.profession = "Healer"
	t.book.stone = true
	for g in [m,t]:
		g.changed = true
	mark("staged")
	while not seen("lead"):
		await physics_frame
	# He runs as she leads; the way itself is in the solo test.
	t.fight.motion.ensure_at(FELL)
	t.fight.motion.point = m.fight.motion.point+Vector2(-.85,0)
	mark("there")

func mara():
	while not seen("staged"):
		await until(func(): return seen("staged"),"staged")
	await until(func(): return coast.fight.player.health<=0,"down")
	var body: Vector2 = coast.motion.point
	net.send("wisp","","on")
	await until(func(): return coast.drift.down>1.6,"a moment to breathe")
	# On a busy machine her first try may have come late enough to count. Then
	# another would lay her down again.
	if not coast.drift.out():
		coast.drift.ask()
	await until(func(): return coast.drift.out(),"up as a light")
	var began := Time.get_ticks_msec()
	var off := []                # how far each word of the server's moved her
	var heard := [-1]
	await until(func():
		if net.prediction.last_tick!=heard[0]:
			heard[0] = net.prediction.last_tick
			off.append(net.prediction.correction)
		return coast.motion.point.distance_to(TOWN)<4,"in town",func(): return coast.motion.point.direction_to(TOWN))
	off.sort()
	print("%.0f m in %.1f s, corrected by %.3f m as a rule and %.3f m at most, %d times told" % [body.distance_to(TOWN),(Time.get_ticks_msec()-began)/1000.0,off[off.size()/2],off.back(),off.size()])
	# A word that comes late costs a step or more, as it does a walker, and on a
	# busy machine some do. So it is the usual one that counts: a wrong reckoning
	# would show in every one of them (tests/wisp.gd has it to the last digit).
	check(off.size()>50 and off[off.size()/2]<.02,"her own eyes and the server agree, but for a late word now and then")
	check(coast.drift.light.home.distance_to(body)<.5,"she knows where she lies")
	await until(func(): return net.others.has("Thorn"),"she sees Thorn")
	await until(func(): return coast.motion.velocity.length()<.1,"still")
	mark("arrived")
	net.send("say","","It is me, Mara!")
	net.send_json(["share","Thorn"])
	net.send_json(["sense","Thorn"])
	await until(func(): return coast.fight.events.any(func(e): return e==Wisp.WORDS.voiceless),"no voice")
	await until(func(): return net.lobby.lines.any(func(l): return "Hello, little light" in l),"she hears him")
	check(not net.lobby.lines.any(func(l): return "It is me" in l),"her words went nowhere")
	mark("lead")
	await until(func(): return coast.fight.player.health>0,"raised",func(): return Vector2.LEFT)
	check(not coast.drift.out() and coast.motion.point.distance_to(body)<1.5,"home at once, from far away")
	net.send("say","","Thank you.")
	await until(func(): return net.lobby.lines.any(func(l): return "Thank you" in l),"and a voice again")

# The lights somebody has become. While anybody in the village is hurt there is one more by
# the font for each of them that nobody is (beckon.gd, 0.122), and only its number tells it from
# the others.
func lights() -> Array:
	return coast.drift.others.keys().filter(func(n): return n<Wisp.OURS or n>=Wisp.LOST).map(func(n): return coast.drift.others[n])

func thorn():
	await until(func(): return seen("staged"),"staged")
	await until(func(): return not lights().is_empty(),"a light comes into town")
	await until(func(): return seen("arrived"),"she is there")
	for i in 60:
		net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(lights().size()==1 and not net.others.has("Mara"),"a light, and nobody's name")
	check(coast.drift.others.values().all(func(l): return l.lift.find_children("*","Label3D",true,false).is_empty()),"nor one over it")
	check(lights()[0].body.point.distance_to(TOWN)<8,"where she is")
	check(not net.lobby.lines.any(func(l): return "Mara" in l and not "arrived" in l) and not coast.fight.events.any(func(e): return "Mara" in e),"nothing said of her")
	net.send("say","","Hello, little light")
	await until(func(): return seen("there") and net.others.has("Mara"),"at the body there is a name")
	await until(func(): return coast.fight.events.any(func(e): return e.begins_with("Raised")),"he raises her",func(): return Vector2.RIGHT)
	await until(func(): return lights().is_empty(),"and the light is gone")
	await until(func(): return net.lobby.lines.any(func(l): return "Thank you" in l),"her voice")
