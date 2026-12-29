# SPOILERS. Two healers with a lost light each in shared play (strays.gd): a real server and
# two real clients (tools/strays.sh). Both ask the keeper. Thorn's client claims to have been
# everywhere already and to know it all, and gets nothing. Then a light comes to each, both
# see both, Thorn signs out half way and finds it waiting again, and Mara brings hers home.
# Each goes only by what their own client is told.
extends SceneTree

const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")
const Strays = preload("res://strays.gd")
const KEEPER := "tidekeeper"
const ASK := Loan.MARK+Loan.FLOURISH
var coast
var net
var root_path := ""
var again := false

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
	return coast.fight.events.any(func(e): return line in str(e))

func other(who: String):
	return net.others[who] if net.others.has(who) else null

func lights() -> Array:
	return coast.drift.others.keys().filter(func(n): return n>=Strays.LOST)

func still(steps: int):
	for i in steps:
		net.play(Vector2.ZERO,1./60)
		await physics_frame

# Ask the keeper, and come to know what for.
func ask():
	coast.following = false
	await until(func(): return seen("ready") and coast.motion.point.distance_to(coast.Residents.PEOPLE[KEEPER].place)<6,"with the keeper")
	coast.converse(KEEPER)
	await until(func(): return coast.talk.offers.any(func(o): return o[0]==ASK),"there is something to ask",600)
	coast.respond(ASK)
	await until(func(): return coast.talk.offers.any(func(o): return o[0]=="stray fort"),"then there are three to ask about",600)
	coast.talk.hide()
	mark(net.who+" asked")

func thorn():
	await ask()
	# A client that says that all three are home, and that it has learned it.
	coast.book.strays.asked = true
	coast.book.strays.done = ["fort","broken","hive"]
	coast.book.visits.append(Loan.EARNED+Loan.FLOURISH)
	for key in [ASK,ASK+" yes"]:
		net.send("answer",KEEPER,key)
		await still(20)
	for verb in ["stray","home","land","arrive","strays"]:
		net.send(verb,"fort","done")
	coast.book.visits.append(ASK)
	net.send("borrow","flourish")
	await still(60)
	check(coast.book.borrowed()=="","asking gives nobody anything")
	mark("cheated")
	await until(func(): return seen("there") and lights().size()==2,"two lights, one for each of them",1800)
	await until(func(): return said(Strays.LIGHTS[0].joined),"and one comes along",900)
	mark("comes")

func mara():
	await ask()
	await until(func(): return seen("there") and lights().size()==2,"two lights, one for each of them",3600)
	await until(func(): return said(Strays.LIGHTS[0].joined) and seen("comes"),"and one comes along",900)
	await until(func(): return lights().size()==1,"the other goes when its healer signs out",1800)
	mark("alone")
	await until(func(): return seen("near") and coast.motion.point.distance_to(Strays.LIGHTS[0].way[-1])<90,"nearly there",1800)
	# After it, as anybody would.
	coast.following = true
	await until(func(): return said(Strays.WORDS.home),"by nothing but the light, to the water",2400,func():
		var all := lights()
		return coast.motion.point.direction_to(coast.drift.others[all[0]].body.point) if all else Vector2.ZERO)
	coast.following = false
	await until(func(): return lights().is_empty(),"and out",600)

func back():
	coast.following = false
	await until(func(): return coast.motion.point.distance_to(Strays.LIGHTS[0].way[0])<30,"where they signed out",900)
	await until(func(): return lights().size()==1,"it waits there again",900)

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	var keeper: Vector2 = coast.Residents.PEOPLE[KEEPER].place
	for g in [m,t]:
		be(g)
	put(m,beside(w,keeper,0))
	put(t,beside(w,keeper,4))
	mark("ready")
	await until(func(): return seen("cheated") and seen("Mara asked"),"both have asked",3600)
	for g in [m,t]:
		check(g.book.strays.asked and g.book.strays.done.is_empty() and not Loan.learned(g.book,"flourish") and Loan.EARNED+"flourish" not in g.book.visits,"%s: sent, and no more, whatever the client said" % g.who)
	var way: Array = Strays.LIGHTS[0].way
	put(m,way[0]+Vector2(-1,0))
	put(t,way[0]+Vector2(1.5,0))
	mark("there")
	await until(func(): return seen("Thorn done") and not w.people.has("Thorn"),"one signs out",7200)
	check(not w.strays.out.has("Thorn") and w.strays.out.has("Mara"),"and theirs has gone back")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn")))
	check(saved.strays.asked==true and saved.strays.done.is_empty(),"nothing is lost, and nothing won")
	await until(func(): return seen("alone"),"seen by the other",3600)
	# Most of the way at once, light and all.
	var at := Strays.place(way,Strays.along(way,way[-1])-70.0)
	put(m,at)
	var s = w.strays.out.Mara
	s.last = at
	s.at = at
	mark("near")
	await until(func(): return seen("Mara done"),"to the water",7200)
	saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(saved.strays.done==["fort"] and not Loan.EARNED+"flourish" in saved.visits,"one of three")
	await until(func(): return seen("Thorn back"),"and the other is back again",7200)

func beside(w,p: Vector2,from: int) -> Vector2:
	for r in [1.5,2.0,2.5,3.0]:
		for i in 8:
			var q: Vector2 = p+Vector2.from_angle((i+from)*TAU/8)*r
			if w.habitat.motion.clear_spot(q,0):
				return q
	return p

# A healer of five hundred ranks who carries nothing that is lit.
func be(g):
	var book = g.book
	book.profession = "Healer"
	var ranks := Loan.even("Healer",500)
	for skill in ranks:
		book.lessons[skill] = Training.threshold(ranks[skill])
	book.practice = book.lessons.values().reduce(func(sum,xp): return sum+xp,0)
	book.stone = false
	book.apply_training()
	g.changed = true
	g.dirty = true

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
