# 0.75 Old Marrow's claw: how often he leaves it, who may have it, what Petra makes
# of it, where it is worn and the one thing it does. SPOILERS.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/named.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const World = preload("res://world.gd")
const Encounter = preload("res://encounter.gd")
const Content = preload("res://content.gd")
const Named = preload("res://named.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Chest = preload("res://sea_chest.gd")
const Vault = preload("res://server/vault.gd")
const Motion = preload("res://motion.gd")
const HIM := "old_marrow"
const PART := "old_claw"
const CLAW := "marrows_claw"
const PETRA := "armourer"
var failures := 0
var scene_no := 0
var w
var him

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	words()
	odds()
	memory()
	setting()
	worn()
	saves()
	falling()
	giving()
	await solo()
	print("Named failures ",failures)
	quit(1 if failures else 0)

func fresh() -> Book:
	var b := Book.new()
	b.bind(Encounter.new())
	return b

func said(f,part: String) -> bool:
	return f.events.any(func(l): return str(l).contains(part))

func raw(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file+".json"))

# ---------------------------------------------------------------- the data

func words():
	check(Content.problems_in("named",raw("named")).is_empty(),"nothing wrong in the file: %s" % [Content.problems_in("named",raw("named"))])
	check(not Book.PRICES.has(PART) and not Book.PRICES.has(CLAW),"Nib buys neither")
	check(Residents.PEOPLE[PETRA].title.begins_with("Petra"),"Petra sets it")
	for spoil in [
		[func(d): d.creatures["old_marow"] = d.creatures[HIM],"old_marow"],
		[func(d): d.creatures[HIM].leaves = "bear_hide","rare item"],
		[func(d): d.pieces[CLAW].setter = "armorer","armorer"],
		[func(d): d.pieces[CLAW].part = "antler","antler"],
		[func(d): d.pieces[CLAW].needs = {"rust":1},"not a trade good"],
		[func(d): d.pieces[CLAW].heavy_balance = .5,"heavy_balance"],
		[func(d): d.pieces[CLAW].lines.done = "One part in 100.","numbers"],
		[func(d): d.pieces[CLAW].lines.erase("kept"),"missing"],
		[func(d): d.pieces[CLAW].remarks["nobody"] = "Hm.","nobody"],
		[func(d): d.pieces["torch"] = d.pieces[CLAW],"Neck"]]:
		var d := raw("named")
		spoil[0].call(d)
		var bad := Content.problems_in("named",d)
		check(bad.any(func(l): return spoil[1] in l),"a mistake is named (%s): %s" % [spoil[1],bad])

# ---------------------------------------------------------------- the odds

func odds():
	var n := Named.new()
	n.dice.seed = 74
	check(n.fell("brown_bear",true,1)=="" and n.falls.is_empty(),"only those with a name")
	check(n.fell(HIM,false,1)=="" and n.falls.is_empty(),"nothing counts that taught nobody")
	check(is_equal_approx(n.chance(HIM),.05),"one in twenty at first")
	# One chance each of the world's days.
	n.falls = {HIM:[3,7]}
	check(is_equal_approx(n.chance(HIM),.2),"and one more in twenty each time")
	for i in 200:
		check(n.fell(HIM,true,7)=="" and n.falls[HIM]==[3,7],"once a day, however often he falls")
	n.falls = {HIM:[19,7]}
	check(n.fell(HIM,true,8)==PART and n.falls[HIM]==[0,8],"the twentieth is certain, and it starts again")
	# An hour set back must not shut him up for ever.
	n.falls = {HIM:[19,900]}
	check(n.fell(HIM,true,8)==PART,"nor does a clock set back")
	# Many of them: as many as the plan says, and none that never ends.
	var waits := []
	n.falls = {}
	var since := 0
	for day in 60000:
		since += 1
		if n.fell(HIM,true,day):
			waits.append(since)
			since = 0
	waits.sort()
	var mean: float = waits.reduce(func(a,b): return a+b,0)/float(waits.size())
	check(waits[-1]<=20 and absf(mean-5.29)<.12,"5.3 falls on average, 20 at most: %.2f, %d" % [mean,waits[-1]])
	check(waits[int(waits.size()*.9)]<=9,"nine in ten need nine or fewer")
	n.falls = {}
	n.sure = true
	check(n.fell(HIM,false,3)==PART and not n.sure,"a developer's word is good for one")

func memory():
	check(Named.read(null).is_empty() and Named.read([]).is_empty() and Named.read({"rat":[1,2]}).is_empty(),"nothing from nothing")
	for bad in [3,[1],[1,2,3],["1",2],[-1,2],[1.5,2],[5000,2],{"a":1}]:
		check(Named.read({HIM:bad}).is_empty(),"a spoilt count is as if it had never been: %s" % [bad])
	var vault := Vault.new("user://named-vault/")
	check(vault.prepare()=="","a place for it")
	check(Named.read(vault.named()).is_empty(),"no file yet")
	var n := Named.new()
	n.falls = {HIM:[4,20812]}
	check(vault.keep_named(n.falls) and Named.read(vault.named())==n.falls,"kept through a restart: %s" % [vault.named()])
	check("named.json" in vault.backup_files(),"and in every backup")

# ---------------------------------------------------------------- Petra

func setting():
	var b := fresh()
	b.visits.append(PETRA)
	b.glints = 10
	var ask := func(key): return Services.answer(b,PETRA,key,true)
	check(Services.offers(b,PETRA).is_empty(),"nothing to ask her without it")
	b.bag = {"bear_hide":2}
	for key in ["show "+CLAW,"set "+CLAW,"keep "+CLAW]:
		ask.call(key)
	check(b.bag=={"bear_hide":2} and b.glints==10 and b.reviewing=="","nor by asking all the same")
	b.bag[PART] = 1
	check(Services.offers(b,PETRA)==[["show "+CLAW,Named.PIECES[CLAW].lines.ask]],"one question")
	check(Services.offers(b,"collier").is_empty(),"and only for her")
	# Nothing is done before she has said what it takes.
	check(ask.call("set "+CLAW).message==Named.PIECES[CLAW].lines.kept and b.bag.has(PART) and b.glints==10,"not before she has seen it")
	var r: Dictionary = ask.call("show "+CLAW)
	check(r.message==Named.PIECES[CLAW].lines.shown and r.offers.size()==2,"she knows what it is, and asks")
	check(ask.call("keep "+CLAW).message==Named.PIECES[CLAW].lines.kept and b.reviewing=="" and b.bag[PART]==1,"or not")
	check(ask.call("set "+CLAW).message==Named.PIECES[CLAW].lines.kept and b.bag[PART]==1,"and then it takes asking again")
	for lack in ["glints","hide"]:
		b.glints = 3 if lack=="glints" else 10
		b.bag = {PART:1} if lack=="hide" else {PART:1,"bear_hide":2}
		ask.call("show "+CLAW)
		check(ask.call("set "+CLAW).message==Named.PIECES[CLAW].lines.short and b.bag[PART]==1 and not b.bag.has(CLAW),"short of %s" % lack)
	b.glints = 10
	b.bag = {PART:2,"bear_hide":2,"grain":60}
	check(b.used()==8 and b.used()==b.spaces(),"with a full satchel")
	ask.call("show "+CLAW)
	r = ask.call("set "+CLAW)
	check(r.message==Named.PIECES[CLAW].lines.done and b.bag=={PART:1,"bear_hide":1,"grain":60,CLAW:1} and b.glints==6,"set: %s, %d glints" % [b.bag,b.glints])
	ask.call("show "+CLAW)
	check(ask.call("set "+CLAW).message==Named.PIECES[CLAW].lines.second and b.bag[PART]==1 and b.glints==6,"one is a necklace")
	b.change(CLAW,false)
	ask.call("show "+CLAW)
	check(ask.call("set "+CLAW).message==Named.PIECES[CLAW].lines.second,"worn or not")
	# People notice it, once a visit, and not at a first meeting.
	check(Services.greet(b,"collier").message==Residents.PEOPLE.collier.hello,"Wynn says hello first")
	check(Services.greet(b,"collier").message==Named.PIECES[CLAW].remarks.collier,"then she sees it")
	check(Services.greet(b,"collier").message!=Named.PIECES[CLAW].remarks.collier,"and once will do")
	b.bag.erase("grain")
	check(b.change(CLAW,true),"taken off")
	b.heard.clear()
	check(Services.greet(b,"collier").message!=Named.PIECES[CLAW].remarks.collier,"nobody remarks on what is in a satchel")

# ---------------------------------------------------------------- worn

func worn():
	var b := fresh()
	var plain: float = b.fight.player.swing_cost
	b.bag = {CLAW:1}
	check(b.change(CLAW,false) and b.worn.Neck==CLAW and not b.bag.has(CLAW),"worn at the neck")
	check(b.fight.player.swing_cost==plain,"an ordinary blow costs what it did")
	b.visits.append("weighted_hilt")
	b.apply_training()
	check(is_equal_approx(b.fight.player.swing_cost,(plain+6)*.99),"a heavy one a hundredth less (%.2f)" % b.fight.player.swing_cost)
	check(b.change(CLAW,true) and b.worn.Neck=="" and b.bag[CLAW]==1 and is_equal_approx(b.fight.player.swing_cost,plain+6),"and in the satchel it does nothing")
	check(b.set_down(CLAW,false)==[CLAW] and b.bag.is_empty(),"it can be given away")
	check(b.gather([CLAW]).taken=={CLAW:1} and b.gather([CLAW]).left==[CLAW],"but nobody goes about with two")
	check(b.set_down("flax",false).is_empty(),"and nobody gives away their shirt")
	check(not b.recover(CLAW) and b.bag[CLAW]==1 and b.chest[CLAW]==1,"a second one comes back to the sea chest")
	check(Chest.put(b,CLAW,true) and b.chest[CLAW]==2 and Chest.take(b,CLAW,true) and b.bag[CLAW]==1,"where it can lie")
	b.fight.log_event("")
	check(b.kill_line(Encounter.FORMS[HIM]).begins_with("You defeat Old Marrow."),"he has a name: "+b.kill_line(Encounter.FORMS[HIM]))
	check("the brown bear" in b.kill_line(Encounter.FORMS.brown_bear).to_lower(),"and others have not")

func saves():
	var b := fresh()
	b.file = "user://named-save.json"
	b.bag = {PART:1,"torch":1}
	b.worn.Neck = CLAW
	check(b.save(),"saved")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	check(d.version==float(preload("res://archive.gd").NEWEST) and d.worn.Neck==CLAW,"the newest archive")
	check(not str(d).contains("falls"),"and nothing in it of how often he fell")
	var c := fresh()
	check(c.restore(b.file) and c.worn==b.worn and c.bag==b.bag,"round trip")
	for bad in ["flax","torch",PART,"nonsense",null]:
		var e := d.duplicate(true)
		e.worn.Neck = bad
		check(not c.archive.valid(e,c.ITEMS,c.LESSONS),"not at the neck: %s" % [bad])
	d.worn.erase("Neck")
	d.worn.erase("Gloves")
	check(not c.archive.valid(d,c.ITEMS,c.LESSONS),"nor a record without one")
	d.version = 21.0
	check(c.archive.valid(d,c.ITEMS,c.LESSONS),"but one from 0.73 opens")
	c = fresh()
	c.restore_record(d)
	check(c.worn.Neck=="" and c.save() and c.bag==b.bag.merged({"torch":3},true),"with nothing at the neck")
	# What the owner's client is told, and nobody else's.
	var client := fresh()
	client.restore_view(bytes_to_var(var_to_bytes(b.view())))
	check(client.worn.Neck==CLAW,"the owner sees it")

# ---------------------------------------------------------------- in the world

func stage(names: Array):
	scene_no += 1
	var motion := Motion.new()
	motion.index_map()
	w = World.new(motion,"user://named%d" % scene_no)
	him = w.habitat.actors.filter(func(s): return s.definition.id==HIM)[0]
	for s in w.habitat.actors:
		if s!=him and s.point.distance_to(him.point)<200:
			s.health = 0
			s.dead_time = -1e9
	him.alert = true
	for i in names.size():
		check(w.join(names[i],i+2)=="","%s joins" % names[i])
		var g = w.people[names[i]]
		g.fight.motion.point = motion.resume(him.point+Vector2.from_angle(i*2.0)*3)
		w.tally(him,g,10)
		him.contributors[names[i]] = w.tick

func find() -> int:
	for n in w.drops:
		if w.drops[n].has("draw"):
			return n
	return -1

func falling():
	stage(["Mara","Thorn"])
	w.named.falls = {HIM:[19,w.today()-1]}
	w.award(him,w.people.Mara)
	var n := find()
	check(n>=0 and w.drops[n].items==[PART] and w.drops[n].draw["for"].size()==2,"it lies by itself, for both of them")
	check(w.notices.any(func(l): return Named.CREATURES[HIM].found in l[1]),"and they are told: %s" % [w.notices])
	check(w.named.falls=={HIM:[0,w.today()]} and w.named.changed,"he has given it")
	check(not str(w.snapshot(w.people.Mara)).contains("falls") and not str(w.people.Mara.book.view()).contains("falls"),"nobody is told how often he fell")
	# The same day he comes back, and has nothing.
	w.drops.clear()
	w.named.falls[HIM][0] = 19
	him.contributors = {"Mara":w.tick}
	w.award(him,w.people.Mara)
	check(find()<0,"not twice in a day")
	# With only somebody there who has nothing left to learn from him.
	stage(["Mara"])
	w.named.falls = {HIM:[19,w.today()-1]}
	var b = w.people.Mara.book
	b.seasoned = 1000.0
	if b.gain_for(him.definition)>0:
		b.lessons.Endurance = 100000000
	check(b.gain_for(him.definition)==0,"somebody he can't teach (%d)" % b.gain_for(him.definition))
	w.award(him,w.people.Mara)
	check(find()<0 and w.named.falls[HIM][0]==19,"doesn't count")

func act(who: String,verb: String,id:="",key:=""):
	var g = w.people[who]
	return w.action(g,g.request+1,verb,id,key)

func pass_time(seconds: float):
	for i in int(seconds*60):
		for g in w.people.values():
			g.received = w.tick
		w.step()

func giving():
	stage(["Mara","Thorn"])
	him.health = 0
	him.alert = false
	him.dead_time = -1e9
	var m = w.people.Mara
	var t = w.people.Thorn
	t.fight.motion.point = m.fight.motion.point
	for g in [m,t]:
		g.fight.engaged = null
	m.book.bag = {CLAW:1,PART:1,"grain":3}
	act("Mara","drop",CLAW,"one")
	check(not m.book.bag.has(CLAW) and w.drops.size()==1,"set down for somebody")
	check(m.book.bag.has(PART),"the rest stays")
	t.book.bag = {}
	act("Thorn","gather")
	check(t.book.bag.get(CLAW)==1 and w.drops.is_empty(),"and taken: %s %s" % [t.book.bag,w.drops])
	act("Thorn","wear",CLAW,"on")
	check(t.book.worn.Neck==CLAW,"and worn")
	# What nobody takes goes back. Barley doesn't.
	act("Mara","drop",PART,"one")
	act("Mara","drop","grain","all")
	t.fight.motion.point = w.habitat.motion.resume(m.fight.motion.point+Vector2(30,0))
	pass_time(91)
	check(w.drops.is_empty() and m.book.bag=={PART:1},"the find comes back: %s" % [m.book.bag])
	check(said(m.fight,"Nobody took it"),"and says so")
	# When the host stops the server meanwhile.
	act("Mara","drop",PART,"one")
	w.give_back("Thorn")
	check(not m.book.bag.has(PART) and w.drops.size()==1,"not for somebody else's sake")
	w.give_back("Mara")
	check(m.book.bag=={PART:1} and w.drops.is_empty(),"it is theirs before the world is saved")
	# And when they leave before it is taken.
	act("Mara","drop",PART,"one")
	check(not m.book.bag.has(PART),"set down once more")
	w.leave("Mara")
	check(m.book.bag=={PART:1} and w.drops.is_empty(),"it goes with them")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(kept.bag.get(PART)==1.0,"and is saved")
	# Not while something is after them.
	him.health = 100
	him.dead_time = 0
	him.alert = true
	t.fight.motion.point = w.habitat.motion.resume(him.point+Vector2(3,0))
	check(t.threatened(),"he is after Thorn")
	act("Thorn","wear",CLAW,"off")
	check(t.book.worn.Neck==CLAW and said(t.fight,Content.hint("not_now")),"it takes a quiet moment")
	act("Thorn","wear","flax","off")
	check(t.book.worn.Shirt=="","unlike a shirt")

# ---------------------------------------------------------------- alone

func click(panel,at):
	check(at!=null,"something to click on")
	if at==null:
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at.get_center()
	panel._gui_input(e)
	await process_frame

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	var kind: Dictionary = Encounter.FORMS[HIM]
	scene.named.falls = {HIM:[19,scene.today()-1]}
	scene.reward(kind,scene.motion.point)
	var finds: Array = scene.bundles.filter(func(x): return x.items==[PART])
	check(finds.size()==1 and scene.bundles.size()==2,"it lies apart from the hide")
	check(said(scene.fight,Named.CREATURES[HIM].found),"and he is told")
	check(not FileAccess.file_exists("user://named.json"),"a test keeps nothing")
	var e := InputEventKey.new()
	e.keycode = KEY_K
	e.shift_pressed = true
	e.pressed = true
	scene._unhandled_input(e)
	check(scene.named.sure and not scene.fight.invincible,"Shift+K, for trying it")
	scene.motion.point = scene.motion.resume(Vector2(3478,1417))
	scene.fight.step(Vector2.ZERO,false,1.0/60)
	var bear = scene.fight.roster.list.filter(func(s): return s.definition.id==HIM)
	check(bear.size()==1 and bear[0].health==100,"he is himself")
	scene._physics_process(1.0/60)
	check(bear and bear[0].health==1,"and then one blow from falling")
	scene._unhandled_input(e)
	check(not scene.named.sure,"until it is pressed again")
	b.bag = {PART:1,CLAW:1,"torch":1}
	for id in [PART,CLAW]:
		scene.set_down(id,false)
		check(b.bag.has(id) and said(scene.fight,Content.hint("keep_it")),"alone it isn't left lying (%s)" % id)
	scene.refresh()
	scene.open_page("satchel")
	await process_frame
	var panel = scene.panel
	await click(panel,panel.slots.find_key([CLAW,false]))
	check(panel.controls.find_key([CLAW,"one"])!=null,"it can be set down")
	bear[0].alert = true
	check(scene.threatened(),"with him beside them")
	await click(panel,panel.controls.find_key([CLAW,"wear"]))
	check(b.worn.Neck=="" and said(scene.fight,Content.hint("not_now")),"but not worn")
	scene.motion.point = scene.motion.START
	bear[0].alert = false
	await click(panel,panel.controls.find_key([CLAW,"wear"]))
	check(b.worn.Neck==CLAW,"and worn, from the satchel, in a quiet place")
	await click(panel,panel.slots.find_key([CLAW,true]))
	await click(panel,panel.controls.find_key([CLAW,"bare"]))
	check(b.worn.Neck=="" and b.bag.has(CLAW),"and taken off")
	scene.open_page("character")
	await process_frame
	await click(panel,panel.controls.find_key(["Neck","part"]))
	await process_frame
	await click(panel,panel.controls.find_key([CLAW,"wear"]))
	check(b.worn.Neck==CLAW,"and from the character page")
	scene.queue_free()
	await process_frame
