# How game masters come and go (passing.gd), as somebody who stands by sees it, and as
# they see it themselves: signing in and out, set down somewhere else, and given the look
# or freed of it. The real client's book-keeping (shared.gd) on the real world.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 60 -s tests/passing.gd -- client name=Mara
extends SceneTree

const Passing = preload("res://passing.gd")
const Picture = preload("res://picture.gd")
const Wardrobe = preload("res://wardrobe.gd")
var failures := 0
var checks := 0
var scene
var net
var world
var passing

func check(ok,label):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "client" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	rules()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	net = scene.net
	net.set_physics_process(false)
	net.cancel()
	net.on_packet(1,net.Protocol.message(net.Protocol.S_ENTERED,{"name":"Mara","motd":""}))
	passing = scene.passing
	world = net.World.new(scene.motion)
	world.join("Mara",2)
	# Somebody is there already as one comes in.
	join("Groat",Vector2(3,0),true)
	await pass_time(.5)
	check(net.others.has("Groat") and passing.acts.is_empty(),"whoever was there already has not just come")
	check(net.others.Groat.sunk==0 and net.others.Groat.visible,"and stands there")
	await pass_time(2.0)
	await coming()
	await elsewhere()
	await going()
	await veiled()
	await cloaked()
	await oneself()
	await lights()
	await others()
	net.teardown_world()
	check(passing.acts.is_empty() and passing.get_child_count()==0,"nothing of it outlasts the world")
	print("Passing: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func master(at: Vector2,storey:=0) -> Array:
	var row := []
	row.resize(47)
	row[0] = at
	row[25] = Wardrobe.MASTER
	row[26] = storey
	return row

func rules():
	var here := master(Vector2(10,10))
	var person := master(Vector2(10,10))
	person[25] = "human_m"
	check(not Passing.elsewhere(here,master(Vector2(10.4,10)),3),"a step is no journey")
	check(not Passing.elsewhere(here,master(Vector2(22,10)),120),"nor is a walk nobody heard of for two seconds")
	check(Passing.elsewhere(here,master(Vector2(40,10)),3),"thirty metres in a twentieth of a second is")
	check(Passing.elsewhere(here,person,3) and Passing.elsewhere(person,here,3),"and so is the look, on and off")
	person = person.duplicate()
	person[0] = Vector2(300,10)
	var also := person.duplicate()
	also[0] = Vector2(10,10)
	check(not Passing.elsewhere(person,also,3),"nobody else has any of it")
	# Somebody who walks up is told of long before they are near enough for it.
	check(Picture.REACH-Passing.FAR>=8.0,"nobody who only walks up seems to come out of the ground")

func join(who: String,off: Vector2,one: bool):
	check(world.join(who,world.people.size()+2)=="",who+" joins")
	var g = world.people[who]
	g.book.body = Wardrobe.MASTER if one else "human_m"
	g.fight.motion.point = world.people.Mara.fight.motion.point+off
	g.fight.motion.storey = world.people.Mara.fight.motion.storey
	return g

# The server's word twenty times a second and everything else sixty times, as in play.
var _beat := 0
func pass_time(seconds: float,each := Callable()):
	for i in roundi(seconds*60):
		if _beat%3==0:
			world.tick += 3
			net.snapshot(world.snapshot(world.people.Mara))
		_beat += 1
		for other in net.others.values():
			other.move(scene,1./60)
		scene.present(Vector2.ZERO,1./60)
		for other in net.others.values():
			other.take_shape(scene,[],Vector2.ZERO)
		if each:
			each.call(i)
		if i%10==0:
			await process_frame

func ground(actor) -> float:
	return scene.motion.map.height(actor.point,0)

func coming():
	var track := []
	join("Farthing",Vector2(-4,1),true)
	await pass_time(Passing.COMING+.3,func(_i):
		var it = net.others.get("Farthing")
		if it:
			track.append([it.sunk,it.position.y-ground(it),it.visible,passing.acts.size()]))
	check(track[0][0]>=1.7 and track[0][3]==1,"they begin under the ground (%.2f m)" % track[0][0])
	# They are put where they stand before the step after works out how far down that is.
	check(range(1,track.size()).all(func(i): return absf(track[i][1]+track[i-1][0])<.02),"and are drawn as far down as they are")
	var falls := 0
	for i in range(1,track.size()):
		if track[i][0]>track[i-1][0]+.0001:
			falls += 1
	check(falls==0,"they only ever come up")
	check(track[-1][0]==0.0 and track[-1][3]==0 and passing.get_child_count()==0,"and then it is over")
	check(track[90][0]==0.0,"they stand there after a second and a half")
	check(track.all(func(t): return t[2]),"and can be seen all the while")

func elsewhere():
	var g = world.people.Farthing
	var was = net.others.Farthing
	var from: Vector2 = g.fight.motion.point
	g.fight.motion.point = world.people.Mara.fight.motion.point+Vector2(9,6)
	await pass_time(.1)
	check(net.others.Farthing!=was and is_instance_valid(was),"set down somewhere else, they go here and come there")
	check(passing.acts.size()==2 and passing.acts.any(func(a): return not a.comes and a.at.distance_to(from)<.1) and passing.acts.any(func(a): return a.comes and a.at.distance_to(g.fight.motion.point)<.1),"each in its own place")
	check(passing.figures()==[was] and was.visible,"whoever goes is still seen going")
	check(not was.tag.visible,"without a name over them")
	await pass_time(Passing.SINKS[1]+.1)
	check(not is_instance_valid(was) and passing.figures().is_empty(),"until they are under")
	await pass_time(Passing.GOING)
	check(passing.acts.is_empty(),"and that is over too")
	# Walking is walking.
	for i in 60:
		g.fight.motion.point += Vector2(-.08,0)
		await pass_time(1/60.)
	check(passing.acts.is_empty(),"nobody who walks sets it off")

func going():
	var was = net.others.Farthing
	net.select("Farthing")
	world.leave("Farthing")
	check(not world.people.has("Farthing"),"gone from the world at once")
	await pass_time(.2)
	check(not net.others.has("Farthing") and passing.figures()==[was] and not was.selected,"they can't be chosen any more, and are seen to go")
	await pass_time(Passing.GOING+.2)
	check(not is_instance_valid(was) and passing.acts.is_empty(),"and have gone")

# One who goes unseen has gone, and comes again where they are seen again. Nothing is
# told of it but that they aren't there (world.gd hide, show).
func veiled():
	var who: String = "Doita"
	var g = join(who,Vector2(-2,3),true)
	await pass_time(Passing.COMING+.2)
	check(net.others.has(who) and passing.acts.is_empty(),"one stands there")
	world.hide(g)
	await pass_time(.3)
	check(not net.others.has(who) and passing.acts.size()==1 and not passing.acts[0].comes and passing.acts[0].actor,"and going unseen, goes before everybody")
	await pass_time(Passing.GOING)
	g.fight.motion.point += Vector2(3,0)
	await pass_time(.3)
	check(passing.acts.is_empty() and not net.others.has(who),"walks about, and there is no sign of it")
	world.show(g)
	await pass_time(.3)
	check(passing.acts.size()==1 and passing.acts[0].comes and net.others[who].sunk>1,"and comes where they are seen again")
	await pass_time(Passing.COMING)
	world.leave(who)
	await pass_time(Passing.GOING+.3)

func cloaked():
	var g = join("Thorn",Vector2(2,3),false)
	await pass_time(.5)
	check(passing.acts.is_empty(),"anybody else is simply there")
	g.book.cloak(true)
	await pass_time(.2)
	check(passing.acts.size()==1 and passing.acts[0].comes and net.others.Thorn.sunk>1,"given the look, they come up where they stood")
	await pass_time(Passing.COMING)
	g.book.cloak(false)
	await pass_time(.2)
	check(passing.acts.size()==1 and not passing.acts[0].comes and not net.others.Thorn.visible,"freed of it, the evening goes first")
	await pass_time(Passing.shut(passing.acts[0])+.1)
	check(net.others.Thorn.visible and net.others.Thorn.body=="human_m" and net.others.Thorn.sunk==0,"and then they stand there themselves")
	await pass_time(Passing.GOING)
	world.leave("Thorn")
	await pass_time(.3)
	check(passing.acts.is_empty() and not net.others.has("Thorn"),"and leave as everybody does")

func oneself():
	var mara = world.people.Mara
	var own := func(): net.update_record(mara.book.view(),[],{},"")
	var seen: Vector3 = scene.camera.position
	mara.book.cloak(true)
	own.call()
	await pass_time(.2)
	check(scene.hero.body==Wardrobe.MASTER and passing.acts.size()==1 and is_same(passing.acts[0].actor,scene.hero) and scene.hero.sunk>1,"one sees oneself come")
	check(scene.camera.position.distance_to(seen)<.05,"and the view stays where it was (%.2f m)" % scene.camera.position.distance_to(seen))
	await pass_time(Passing.COMING)
	check(scene.hero.sunk==0 and passing.acts.is_empty(),"and then stands there")
	# Unseen (server/gm.gd): to everybody else that is going, so it looks so to oneself.
	scene.fight.unseen = true
	await pass_time(.2)
	check(passing.acts.size()==1 and not passing.acts[0].comes and not passing.acts[0].actor and scene.hero.sunk==0 and scene.hero.visible,"going unseen, one sees what the others see of it, and stays to be seen oneself")
	await pass_time(Passing.GOING)
	mara.fight.motion.point = scene.motion.resume(mara.fight.motion.point+Vector2(-40,0))
	await pass_time(.3)
	check(passing.acts.is_empty(),"unseen, one is set down somewhere else and nobody comes")
	scene.fight.unseen = false
	await pass_time(.2)
	check(passing.acts.filter(func(a): return a.comes).size()==1 and is_same(passing.acts[0].actor,scene.hero) and scene.hero.sunk>1,"seen again, one comes")
	await pass_time(Passing.COMING)
	# Set down where another of them is standing already.
	var groat = world.people.Groat
	mara.fight.motion.point = scene.motion.resume(mara.fight.motion.point+Vector2(60,0))
	groat.fight.motion.point = mara.fight.motion.point+Vector2(3,0)
	await pass_time(.3)
	check(passing.acts.filter(func(a): return a.comes).size()==1 and is_same(passing.acts.filter(func(a): return a.comes)[0].actor,scene.hero),"one comes where one is set down, and nobody else there does")
	await pass_time(Passing.GOING)
	mara.book.cloak(false)
	own.call()
	await pass_time(.2)
	check(passing.acts.size()==1 and not passing.acts[0].comes and scene.hero.sunk==0 and scene.hero.visible,"oneself again at once, as the evening goes")
	await pass_time(Passing.GOING)

# One who lies there as a small light (wisp.gd) is told of nobody, and again of everybody.
func lights():
	passing.settle()
	world.leave("Groat")
	await pass_time(.3)
	check(passing.acts.is_empty(),"nobody goes while all of it is news")
	await pass_time(Passing.CALM)

func others():
	# In a crowd of them no more than so many at once.
	for i in Passing.MANY+3:
		join("Doit"+char(97+i),Vector2.from_angle(i)*5,true)
	await pass_time(.3)
	check(passing.acts.size()==Passing.MANY and passing.get_child_count()<=Passing.MANY*2+6,"no more than %d at once" % Passing.MANY)
	await pass_time(Passing.COMING)
	check(net.others.values().all(func(o): return o.sunk==0) and passing.acts.is_empty(),"and nobody is left in the ground")
	# A development server lets anybody try it. No other does.
	var doit = world.people.Doitb
	doit.book.body = "human_f"
	var ask := func(body: String):
		world.action(doit,doit.request+1,"body","",body)
		return doit.book.body
	check(ask.call(Wardrobe.MASTER)=="human_f","nobody is one for the asking")
	world.dev = true
	check(ask.call(Wardrobe.MASTER)==Wardrobe.MASTER and doit.book.under=="human_f","but on a development server")
	check(ask.call(Wardrobe.HOODED)==Wardrobe.MASTER,"where nobody is a newcomer again either")
	check(ask.call("dwarf_f")=="dwarf_f" and doit.book.under=="","and can be somebody else after")
	world.dev = false
	# A friend's dream of one is no game master.
	passing.greet(net.others.Doita,master(net.others.Doita.point),true)
	check(passing.acts.is_empty() and not passing.keep(net.others.Doita,true),"a friend who walks in their sleep is not one who comes")
