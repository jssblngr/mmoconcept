# What a gift from the Sun and from the Moon look like in shared
# play (loan.gd): a real server and two real clients (tools/loan.sh). Thorn's client
# claims what he never learned and gets nothing. Then he learns it, and borrows. Mara
# sees that, borrows herself, and touches him; he goes on mending when she has let go.
# He signs out with it on him, and comes back owing it. Each goes only by what their
# own client is told.
extends SceneTree

const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")
const Places = preload("res://tests/places.gd")
const HERE := Places.OPEN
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

# What somebody else shows, as this client draws it: at least so much of one part.
func shows(who: String,part: String,much:=.9) -> bool:
	var actor = other(who)
	return actor!=null and actor.loan!=null and actor.loan.get(part).level>=much

func nothing(who: String) -> bool:
	var actor = other(who)
	return actor!=null and (actor.loan==null or not actor.loan.visible)

func still(steps: int):
	for i in steps:
		net.play(Vector2.ZERO,1./60)
		await physics_frame

func press(id: String):
	var slot: int = coast.bar.key_of(id)
	check(slot>0,"%s is on their bar" % id)
	coast.bar.number(slot,false)

func thorn():
	coast.following = false
	await until(func(): return seen("ready") and other("Mara")!=null,"side by side")
	# A client that says it has learned both, and has one, and asks for each.
	coast.book.visits.append(Loan.MARK+"kindle")
	coast.book.visits.append(Loan.MARK+"flourish")
	coast.book.seen["loan"] = ["kindle",[]]
	for id in ["kindle","flourish"]:
		net.send("borrow",id)
	await still(90)
	check(not said(Loan.ALL.kindle.begins) and (coast.hero.loan==null or not coast.hero.loan.visible),"asking gives nobody anything")
	mark("cheated")
	await until(func(): return seen("taught") and coast.book.seen.get("loan",["",[]])[0]=="" and coast.bar.shown("kindle"),"until it is learned",1800)
	await until(func(): return coast.bar.key_of("kindle")>0,"and has found its place",300)
	press("kindle")
	await until(func(): return coast.book.borrowed()=="kindle" and coast.hero.loan and coast.hero.loan.warm.level>=.9,"one key, and it is on them",300)
	check(said(Loan.ALL.kindle.begins),"and the log says so")
	mark("warm")
	await until(func(): return shows("Mara","hands"),"the Moon's is seen at the other's hands",900)
	await until(func(): return coast.hero.loan.green.level>=.9 and said(Loan.ALL.flourish.mended),"a touch, and it goes on closing",600)
	await until(func(): return seen("let go"),"the hand lets go",600)
	await still(20)
	var had: float = coast.fight.player.health
	await still(90)
	check(coast.fight.player.health>had+1,"and they go on mending: %.1f, %.1f" % [had,coast.fight.player.health])
	check(coast.book.borrowed()=="kindle","all of it within the fifteen seconds")

func mara():
	coast.following = false
	await until(func(): return seen("cheated") and other("Thorn")!=null,"side by side")
	check(nothing("Thorn"),"nothing is seen on somebody who only says so")
	await until(func(): return seen("warm") and shows("Thorn","warm"),"the Sun's is seen on them",1800)
	press("flourish")
	await until(func(): return coast.book.borrowed()=="flourish" and coast.hero.loan and coast.hero.loan.hands.level>=.9,"a key of her own",300)
	coast.following = true
	await until(func(): return shows("Thorn","green"),"a hand on them",600,func(): return coast.motion.point.direction_to(other("Thorn").point))
	coast.following = false
	await still(10)
	mark("let go")
	await until(func(): return not net.others.has("Thorn"),"they sign out with it on them",1800)
	await until(func(): return coast.book.owing("flourish"),"then hers is over",1200)
	check(coast.fight.player.cold and said(Loan.Moonlight.COLD.feels),"and it is cold")
	check(coast.hero.loan.hands.on==false and Loan.ALL.flourish.again==preload("res://abilities.gd").refusal(coast,"flourish"),"and nothing happens if she asks again")

func back():
	coast.following = false
	await until(func(): return coast.book.owing("kindle"),"they are told that they owe it",600)
	check(coast.fight.player.low<1 and coast.book.borrowed()=="" and not coast.hero.loan,"the bar is pale, and nothing is on them")
	net.send("borrow","kindle")
	await until(func(): return said(Loan.ALL.kindle.again),"the door doesn't open twice",300)
	await still(30)
	check(coast.book.borrowed()=="" and not coast.hero.loan,"whoever asks")

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	w.habitat.only([])
	be(m,"Healer","Mending")
	be(t,"Fighter","Force")
	put(m,HERE)
	put(t,HERE+Vector2(1.1,0))
	mark("ready")
	await until(func(): return seen("cheated"),"asked for",3600)
	check(t.book.loan==Loan.blank() and not Loan.learned(t.book,"kindle") and t.fight.player.kindled==1.0 and t.book.moon.cold==0.0,"in vain, whatever the client said")
	Loan.learn(t.book,"kindle")
	Loan.learn(m.book,"flourish")
	for g in [m,t]:
		g.changed = true
		g.dirty = true
	t.fight.player.health = 20.0
	mark("taught")
	await until(func(): return seen("Thorn done") and not w.people.has("Thorn"),"signed out",7200)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn")))
	check(saved.get("sun",0.0)==Loan.DATA.owes and not saved.has("loan"),"with all of it owed (%s s)" % saved.get("sun"))
	await until(func(): return seen("Thorn back"),"and back again",7200)
	# Seen the moment they are back, nothing may be paid yet.
	var owed := func() -> float: return w.people.Thorn.book.loan.sun if w.people.has("Thorn") else JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn"))).sun
	await until(func(): return owed.call()<Loan.DATA.owes,"paying again",1200)
	var left: float = owed.call()
	check(left>90 and left<Loan.DATA.owes,"it was paid only while they were here (%.0f s left)" % left)
	await until(func(): return seen("Mara done"),"both are done",3600)

# Somebody of that calling who has learned nothing else yet.
func be(g,role: String,skill: String):
	var book = g.book
	book.profession = role
	book.lessons[skill] = book.Training.threshold(40)
	book.materials[skill] = 40
	book.starts[skill] = 38
	book.practice += book.lessons[skill]
	book.show_stone(role=="Healer")
	book.apply_training()
	g.fight.player.spirit = g.fight.player.spirit_max
	g.changed = true
	g.dirty = true

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
