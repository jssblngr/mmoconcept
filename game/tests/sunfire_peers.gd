# SPOILERS. The Sun's fire in shared play (sunfire.gd): a real server and two real clients
# (tools/sunfire.sh). Mara asks her teacher, and in the lighthouse her torch catches, which
# Thorn sees. Thorn's client claims that his burns so too, and that he has done it all, and
# gets nothing. Mara signs out with it, and it burns when she comes back. Then the dead fire
# catches from hers, and both see it. Each goes only by what their own client is told.
extends SceneTree

const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")
const Sunfire = preload("res://sunfire.gd")
const TEACHER := "spring"
const ASK := Loan.MARK+Loan.KINDLE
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

func still(steps: int):
	for i in steps:
		net.play(Vector2.ZERO,1./60)
		await physics_frame

func hers(who: String) -> bool:
	return other(who)!=null and other(who).torch!=null and other(who).torch.hers

func high() -> float:
	return coast.hearth_view.high

func mara():
	coast.following = false
	await until(func(): return seen("ready") and coast.motion.point.distance_to(coast.Residents.PEOPLE[TEACHER].place)<6,"with her teacher")
	coast.converse(TEACHER)
	await until(func(): return coast.talk.offers.any(func(o): return o[0]==ASK),"there is something to ask",600)
	coast.respond(ASK)
	await until(func(): return coast.talk.message==Sunfire.WORDS.tells and coast.talk.offers.any(func(o): return o[0]==Sunfire.KEY),"and then what has to be brought",600)
	coast.respond(Sunfire.KEY)
	await until(func(): return coast.talk.message==Sunfire.WORDS.where,"which is said",600)
	coast.talk.hide()
	mark("asked")
	await until(func(): return seen("hall") and said(Sunfire.WORDS.lit),"on the pale round it catches",1800)
	await until(func(): return coast.hero.torch and coast.hero.torch.hers and Sunfire.hers(coast.book),"to be seen in her own hand",300)
	mark("lit")
	await until(func(): return seen("seen"),"and by the other",1200)

func thorn():
	coast.following = false
	await until(func(): return seen("hall") and other("Mara")!=null,"side by side",3600)
	# A client that says that its own burns so, and that all of it is done.
	coast.book.fire = {"asked":true,"hers":true,"done":true,"gone":false}
	coast.book.seen["hers"] = true
	coast.book.visits.append(Loan.EARNED+Loan.KINDLE)
	for verb in ["torch","sunfire","light","hearth","fire"]:
		net.send(verb,"torch","hers")
	net.send("wear","torch","hers")
	await until(func(): return hers("Mara"),"hers is seen in the other's hand",1800)
	check(coast.hero.torch!=null and not coast.hero.torch.hers,"and his own burns as it did")
	mark("seen")
	await until(func(): return seen("there") and coast.motion.point.distance_to(Sunfire.hearth())<9,"at the dead fire",3600)
	mark("waits")
	await until(func(): return hers("Mara"),"she comes with it",1800)
	await until(func(): return said(Sunfire.WORDS.takes) and coast.hero.torch.hers,"his takes from hers, now that he has been told as well",1200)
	await until(func(): return high()>.15,"it smokes",1800)
	await until(func(): return high()>.95 and coast.hearth_view.flame!=null,"and burns, for him as well",2400)
	check(not said(Sunfire.WORDS.caught),"though it wasn't his")

func back():
	coast.following = false
	await until(func(): return coast.hero.torch and coast.hero.torch.hers,"it still burns",900)
	mark("still hers")
	await until(func(): return coast.motion.point.distance_to(Sunfire.gap())<1.4,"in the gap",1800)
	await until(func(): return said(Sunfire.WORDS.taking),"it takes",600)
	await until(func(): return said(Sunfire.WORDS.caught) and high()>.9,"and it has caught",2400)
	await until(func(): return not coast.hero.torch.hers,"her own is an ordinary one again",300)
	await still(120)

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	for g in [m,t]:
		be(g)
	put(m,beside(w,coast.Residents.PEOPLE[TEACHER].place,0))
	mark("ready")
	await until(func(): return seen("asked"),"asked",3600)
	check(m.book.fire.asked and not m.book.fire.hers and not t.book.fire.asked,"one of them has been told")
	put(m,w.glass.centre+Vector2(.7,-.6))
	put(t,w.glass.centre+Vector2(-.7,-.6))
	mark("hall")
	await until(func(): return seen("seen"),"hers has caught",7200)
	check(m.book.fire.hers and not t.book.fire.hers and not t.book.fire.done and Loan.EARNED+"kindle" not in t.book.visits,"and the other's hasn't, whatever the client said")
	await until(func(): return not w.people.has("Mara"),"she signs out",3600)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(saved.fire.hers==true and saved.worn.Left=="torch","with her torch lit")
	put(t,Sunfire.gap()+Vector2(1.6,-3.0))
	mark("there")
	await until(func(): return seen("still hers") and seen("waits") and w.people.has("Mara"),"and is back",7200)
	m = w.people.Mara
	check(not t.book.fire.hers and w.sunfire.high==0,"nothing burns yet, whatever a client says")
	t.book.fire.asked = true
	put(m,t.fight.motion.point+Vector2(1.0,0))
	await until(func(): return t.book.fire.hers and m.book.fire.hers,"one is lit from the other",1200)
	put(m,Sunfire.gap())
	await until(func(): return m.book.fire.done,"the dead fire has caught",3600)
	check(not m.book.fire.hers and not t.book.fire.done and w.sunfire.burns>800,"from hers")
	await until(func(): return seen("Mara back") and seen("Thorn done"),"both have seen it",3600)

func beside(w,p: Vector2,from: int) -> Vector2:
	for r in [1.5,2.0,2.5,3.0]:
		for i in 8:
			var q: Vector2 = p+Vector2.from_angle((i+from)*TAU/8)*r
			if w.habitat.motion.clear_spot(q,0):
				return q
	return p

# A Fighter of five hundred ranks with a torch in the left hand.
func be(g):
	var book = g.book
	book.profession = "Fighter"
	var ranks := Loan.even("Fighter",500)
	for skill in ranks:
		book.lessons[skill] = Training.threshold(ranks[skill])
	book.practice = book.lessons.values().reduce(func(sum,xp): return sum+xp,0)
	book.apply_training()
	book.hold("torch","Left")
	g.changed = true
	g.dirty = true

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
