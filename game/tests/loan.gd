# SPOILERS for who teaches it. Borrowing and paying it back (loan.gd): how long, how much
# heavier a blow gets, what is owed, that nothing gets round owing it, spoilt and older
# saves, whom it is no use to, the thing in the Blackspruce, the bar, and the key that
# lends it for a try.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/loan.gd [-- part ...]
extends SceneTree

const Motion = preload("res://motion.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Archive = preload("res://archive.gd")
const Loan = preload("res://loan.gd")
const Shun = preload("res://shun.gd")
const Bar = preload("res://bar.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60
const PARTS := ["kindle","blows","arrows","ember","balance","falling","whose","records","bars","solo"]

var failures := 0
var checks := 0
var motion := Motion.new()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	motion.index_map()
	var parts := OS.get_cmdline_user_args()
	for part in PARTS:
		if parts.is_empty() or part in parts:
			await call(part)
	print("Loans: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func book_of(role:="Fighter",id:="kindle") -> Wardrobe:
	var b := Wardrobe.new()
	b.profession = role
	b.bind(Encounter.new(motion,false))
	Loan.learn(b,id)
	return b

func near(a: float,b: float,by:=1e-3) -> bool:
	return absf(a-b)<=by

# Until it ends, in steps. How long that took.
func out(b) -> float:
	var steps := 0
	while b.loan.on and steps<60*300:
		Loan.run(b,DT)
		steps += 1
	return steps*DT

func kindle():
	var b := book_of()
	var p = b.fight.player
	check(p.kindled==1.0 and p.low==1.0,"nobody begins with any")
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.begins and b.borrowed()=="kindle","they knock and have it")
	check(near(p.kindled,1.5),"half as heavy again")
	check(Loan.begin(b,"kindle")==Loan.DATA.busy and near(b.loan.left,Loan.DATA.lasts),"asking again meanwhile gives nothing more")
	check(near(out(b),Loan.DATA.lasts,.05),"for fifteen seconds")
	check(p.kindled==1.0 and near(p.low,.75) and b.owing("kindle") and b.loan.sun==Loan.DATA.owes,"then all of it is owed")
	check(Loan.ALL.kindle.over in b.fight.events.back(),"and they are told")
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.again and b.borrowed()=="","that door doesn't open twice")
	var seconds := 0
	while not Loan.pay(b,1.0) and seconds<999:
		seconds += 1
	check(seconds+1==int(Loan.DATA.owes) and p.low==1.0 and not b.owing("kindle"),"two minutes later they are even: %d" % seconds)
	check(Loan.begin(b,"kindle")==Loan.ALL.kindle.begins,"and may knock again")

# One of these, that never falls and can't be missed.
func dummy(f,kind:="rat"):
	var s := Encounter.Creature.new(Encounter.FORMS.values().filter(func(d): return d.kind==kind)[0].duplicate(),f.motion.point)
	s.definition.bites = false
	s.definition.elusive = 0.0
	s.health = 1000000
	s.point = f.motion.point+Vector2(1,0)
	f.player.hand = 999.0
	f.player.miss = 0.0
	return s

# Health taken by so many blows.
func struck(b,s,blows: int) -> float:
	var before: float = s.health-s.pierced
	for i in blows:
		b.fight.blow(s,false,"",0)
	return (before-(s.health-s.pierced))/blows

func blows():
	for id in ["Sword","Dagger","Short"]:
		var b := book_of()
		b.arms = [id]
		b.blade = id
		b.apply_training()
		var s = dummy(b.fight)
		b.fight.rng.seed = 7
		var plain := struck(b,s,3000)
		b.fight.rng.seed = 7
		Loan.begin(b,"kindle")
		var warm := struck(b,s,3000)
		check(plain>0 and near(warm/plain,1.5,.01),"every blow of a %s does half as much again: %.3f, %.3f" % [id,plain,warm])

func arrows():
	for force: float in [.05,1.0]:
		var b := book_of()
		var s = dummy(b.fight)
		var before: float = s.health
		for i in 400:
			b.fight.pierce(s,force)
		var plain: float = before-s.health+s.pierced
		s.pierced = 0.0
		before = s.health
		Loan.begin(b,"kindle")
		var dealt := 0
		for i in 400:
			dealt += b.fight.pierce(s,force)
		check(near((before-s.health+s.pierced)/plain,1.5,.08),"and every arrow: %.2f of %.2f" % [before-s.health+s.pierced,plain])
		check(dealt==before-s.health and s.pierced<1.0,"and none of it waits in the wound for later")

# The creator chose their strength: near an ember a blow counts double, and no more.
func ember():
	var b := book_of()
	var f = b.fight
	var kind: Dictionary = Encounter.FORMS.values().filter(func(d): return Shun.is_one({"definition":d}))[0]
	var s = dummy(f,kind.kind)
	s.definition = kind.duplicate()
	s.definition.bites = false
	f.player.hand = 999.0
	var got := {}
	for lit_ in [false,true]:
		f.roster.sight.fires = [[s.point,1.0,true,1.0]] if lit_ else []
		for warm in [1.0,1.5]:
			f.player.kindled = warm
			s.pierced = 0.0
			s.health = 1000000
			f.rng.seed = 11
			for i in 2000:
				# The blow by itself: rung and struck have more to do with how it takes it.
				var soft: float = Shun.softened(f,s)
				s.pierced += soft*Loan.force(f.player,soft>=Shun.SOFT[1])
			got[[lit_,warm]] = s.pierced/2000.0
	check(near(got[[false,1.0]],1.0) and near(got[[false,1.5]],1.5),"away from an ember it is worth as much as anywhere: %s" % got)
	check(near(got[[true,1.0]],2.0) and near(got[[true,1.5]],2.0),"near one it adds nothing: %s" % got)

func balance():
	var b := book_of()
	var p = b.fight.player
	var times := []
	for owes in [false,true]:
		b.loan.sun = 60.0 if owes else 0.0
		Loan.settle(b)
		p.balance = 0.0
		var steps := 0
		while p.balance<p.capacity and steps<10000:
			p.steady(DT)
			steps += 1
		times.append(steps*DT)
	check(near(times[1]/times[0],1/.75,.01),"Balance comes back a quarter slower while they owe: %s" % [times])
	b.loan.sun = 60.0
	b.apply_training()
	check(near(p.low,.75),"and no lesson learned meanwhile makes that good")

func falling():
	var b := book_of()
	Loan.begin(b,"kindle")
	b.fight.player.health = 0.0
	check(Loan.run(b,DT) and b.loan.on=="" and b.loan.sun==Loan.DATA.owes,"it ends when they fall, and all of it is owed")
	check(Loan.begin(b,"kindle")=="" and b.loan.on=="","and nobody who lies there gets any")

func whose():
	var b := book_of("Traveller")
	Loan.begin(b,"kindle")
	check(near(b.fight.player.kindled,1.25),"a Traveller gets half of it")
	out(b)
	check(near(b.fight.player.low,.75) and b.loan.sun==Loan.DATA.owes,"and pays all of it")
	b = book_of("Healer")
	check(not Loan.has(b,"kindle") and Loan.begin(b,"kindle")=="" and b.fight.player.kindled==1.0,"nobody borrows at home")
	b = book_of()
	b.visits.clear()
	check(not Loan.has(b,"kindle") and Loan.begin(b,"kindle")=="","nor anybody who has not learned how")

func kept(b) -> Dictionary:
	return JSON.parse_string(JSON.stringify(b.as_they_stand()))

func back(data) -> Wardrobe:
	var b := Wardrobe.new()
	b.bind(Encounter.new(motion,false))
	b.restore_record(data)
	return b

func records():
	var archive := Archive.new()
	var b := book_of()
	check(not kept(b).has("sun"),"nobody who owes nothing is written down")
	Loan.begin(b,"kindle")
	Loan.run(b,3.0)
	var saved := kept(b)
	check(archive.valid(saved,Wardrobe.ITEMS,Wardrobe.LESSONS),"a save with it is a good one")
	var again := back(saved)
	check(again.loan.on=="" and again.loan.sun==Loan.DATA.owes and near(again.fight.player.low,.75) and again.fight.player.kindled==1.0,"whoever leaves while they have it comes back owing all of it")
	b.loan = {"on":"","left":0.0,"sun":47.0}
	check(back(kept(b)).loan.sun==47.0,"and whoever leaves owing comes back owing as much")
	var older := kept(b)
	older.erase("sun")
	check(back(older).loan==Loan.blank(),"a save from before is nobody owing anything")
	for spoilt in ["much",-3.0,1e9,[],{},true,null,NAN,INF]:
		check(Loan.read(spoilt)==Loan.blank(),"nor is a spoilt one: %s" % [spoilt])

func bars():
	check("kindle" in Bar.later("sword,torch,stone,bow,mend,still|",Bar.FIRST),"a bar from before will have it once it is learned")
	check(Bar.later("sword,torch,stone,bow,mend,still||2",Bar.FIRST).is_empty(),"and one it was taken off will not")
	check("still" in Bar.later("sword,torch,stone,bow,mend,",["sword","torch","stone","bow","mend",""]),"and the oldest still wait for the light")

func key(code: int,shift:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.shift_pressed = shift
	root.push_input(event)

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.motion.point = Places.OPEN
	var book = scene.book
	book.file = "user://try.json"
	book.profession = "Healer"
	book.glints = 7
	book.apply_training()
	check(book.save(),"kept")
	var disk := FileAccess.get_file_as_string(book.file)
	var before := kept(book)
	for i in 3:
		await process_frame
	check(scene.bar.key_of("kindle")==0,"nobody sees it who hasn't got it")
	key(KEY_B,true)
	for i in 3:
		await process_frame
	check(book.profession=="Fighter" and Loan.has(book,"kindle") and book.Training.leaning(book.Training.levels(book.lessons))[1]>=40,"Shift+B: a Fighter of forty ranks who has learned it")
	var slot: int = scene.bar.key_of("kindle")
	check(slot>0,"and finds it on their bar")
	key(KEY_0+slot)
	check(book.borrowed()=="kindle" and near(book.fight.player.kindled,1.5),"one key, and they have it")
	for i in 30:
		scene._physics_process(DT)
	check(scene.hero.loan and scene.hero.loan.visible and scene.hero.loan.level>.99,"and it is to be seen")
	for i in 60*15:
		scene._physics_process(DT)
	check(book.borrowed()=="" and book.owing("kindle") and scene.fight.player.low<1,"until they have burned low")
	for i in 60:
		scene._physics_process(DT)
	check(not scene.hero.loan.visible,"and then nothing is")
	var owed: float = book.loan.sun
	for i in 600:
		scene._physics_process(DT)
	check(near(owed-book.loan.sun,10.0,1.01),"it is paid by the second: %.1f" % (owed-book.loan.sun))
	key(KEY_0+slot)
	check(book.borrowed()=="" and Loan.ALL.kindle.again in str(scene.fight.events.back()),"and the door stays shut")
	scene.persist()
	check(FileAccess.get_file_as_string(book.file)==disk,"nothing of the try is saved")
	key(KEY_B,true)
	await process_frame
	var after := kept(book)
	for data in [before,after]:
		data.erase("state")
	check(after==before and not scene.fight.player.low<1,"Shift+B again: exactly as they were")
	if after!=before:
		for k in before:
			if after.get(k)!=before[k]:
				printerr("   ",k,": ",before[k]," is now ",after.get(k))
	check(FileAccess.get_file_as_string(book.file)!="" and book.save(),"and they are saved again from now on")
	scene.queue_free()
	await process_frame
