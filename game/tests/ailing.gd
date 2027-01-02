# Who has hurt themselves today (0.122, ailing.gd): the same for everybody, two of them, each in
# turn, somebody a Healer can lay hands on, mended by a real hand in a real world, thanked once
# a day and no more, and hurt again for the next Healer.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/ailing.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Ailing = preload("res://ailing.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Needs = preload("res://needs.gd")
const KeyItems = preload("res://key_items.gd")
const Training = preload("res://training.gd")
const Coal = preload("res://coal.gd")
const Amulet = preload("res://amulet.gd")
const Content = preload("res://content.gd")
const Earth = preload("res://earth.gd")
const DT := 1.0/60
var failures := 0
var n := 0
var w: World
var digits := RegEx.create_from_string("[0-9]")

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
	days()
	w = World.new(Motion.new(),"user://ailing/")
	w.clock.running = false
	w.clock.day = 12.5
	w.clock.hour = 12.0
	w.folk.start(12.0)
	w.join("Mara",1)
	w.join("Thorn",2)
	healer("Mara",60)
	healer("Thorn",60)
	reached()
	fits()
	sits()
	bodies()
	told()
	mending()
	wages()
	again()
	away()
	await solo()
	print("Ailing failures ",failures)
	quit(1 if failures else 0)

# Somebody who can mend, at so many ranks, with no amulet.
func healer(who: String,ranks: int):
	var g = w.people[who]
	var b = g.book
	b.profession = "Healer"
	b.stone = true
	b.dark = false
	b.worn.Hand = "stone"
	b.worn.erase(Amulet.NECK)
	b.early = 1
	b.reserve = 0
	b.focus = ""
	b.errands = Needs.blank()
	for skill in b.lessons:
		b.lessons[skill] = 0
	var skills: Array = ["Endurance","Fitness"]+Training.lessons_of("Healer")
	for i in ranks:
		var skill: String = skills[i%skills.size()]
		if not b.lessons.has(skill):
			b.lessons[skill] = 0
		b.lessons[skill] = Training.threshold(b.level(skill)+1)
	b.practice = b.lessons.values().reduce(func(a,c): return a+c,0)
	b.apply_training()
	g.fight.player.health = g.fight.player.vitality
	return g

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func stand(g,p: Vector2):
	g.fight.motion.ensure_at(p)
	g.fight.motion.point = p
	g.fight.motion.storey = 0

func meet(g,id: String) -> Dictionary:
	act(g,"bye")
	stand(g,Residents.PEOPLE[id].place+Vector2(1.25,0))
	return act(g,"meet",id)

# ------------------------------------------------------------ the days

func days():
	var tables: Array = Ailing.DATA.tables
	check(tables.size()==2 and tables[0].all(func(r): return r.has("word")) and tables[1].all(func(r): return not r.has("word")),"one in the village, whom Sella tells of, and one further off")
	for t in 2:
		var size: int = tables[t].size()
		for start in [0,size*3,size*40]:
			var seen := {}
			for d in size:
				for id in Ailing.today(start+d):
					if tables[t].any(func(r): return r.who==id):
						seen[id] = true
			check(seen.size()==size,"each of them once before anybody again (%d of %d)" % [seen.size(),size])
	for d in range(0,60):
		check(Ailing.today(d).size()==2 and Ailing.today(d).keys()==Ailing.today(d).keys(),"two a day, and always the same two")
	for row in tables[0]+tables[1]:
		check(Residents.PEOPLE.has(row.who) and not digits.search(str(row.values())),row.who+" says it in words")
		check(not Ailing.DATA.teller in row.who,"Sella sends people to somebody else")
	# The one in the village has to be near enough to walk to.
	for row in tables[0]:
		check(Residents.PEOPLE[row.who].place.distance_to(Residents.PEOPLE.care.place)<450,row.who+" is in the village")

# A hand has to get at every one of them, wherever they spend their day (care.gd REACH): a
# spot to stand on right in front of them, with nothing in between.
func reached():
	var m = w.habitat.motion
	var still := 0
	for row in Ailing.DATA.tables[0]+Ailing.DATA.tables[1]:
		for hour in 24:
			w.folk.start(hour+.5)
			var at: Vector2 = Residents.PEOPLE[row.who].place
			if at.x<0 or not at.is_finite() or at.distance_to(w.folk.AWAY)<1:
				continue
			m.ensure_at(at)
			var open := range(24).any(func(i):
				var spot: Vector2 = at+Vector2(.84,0).rotated(i*TAU/24)
				return m.clear_spot(spot) and m.clear_spot(at.lerp(spot,.6)))
			still += int(open)
			check(open,"%s can be got at, at %d o’clock (%s)" % [row.who,hour,at])
	check(still>200,"and most of them are somewhere all day (%d)" % still)
	w.folk.start(12.0)

# They get where they were going, sit down there, and stay until somebody has seen to them.
func sits():
	var id: String = patient()[0]
	var me: Dictionary = Residents.PEOPLE[id]
	var hour := 12.0
	var still := 0
	var where := Vector2.INF
	for i in roundi(150/DT):
		hour += DT*24/6000.0
		var near := [me.place+Vector2(3,0)]
		w.folk.step(DT,hour,near,{})
		w.ailing.step(DT,w.clock.day,near,{})
		if i>roundi(90/DT):
			still += int(me.seated and me.place==where)
			where = me.place
	check(still>roundi(55/DT),"%s sits down with it and stays (%d of %d)" % [id,still,roundi(60/DT)])
	check(me.solid,"and is there to press against")
	w.folk.start(12.0)
	for bed in w.ailing.beds:
		w.ailing.vanish(bed)
	check(not me.hurt,"and nothing is left of it on somebody nobody looks at")

# What is on their mind never runs out of its box, whatever else there was to say (services.gd).
# Nor is anything lost by it: what had to wait is said the next time.
func fits():
	var was: float = w.clock.day
	var waited := 0
	for day in range(20,40):
		w.clock.day = day+.5
		for id in Ailing.today(w.today()):
			var b = healer("Mara",60).book
			b.visits = [id]
			b.heard.clear()
			b.earth.touched.clear()
			b.earth.reminded.clear()
			var lines := range(3).map(func(_i): return Services.greet(b,id,w.context(w.people.Mara)).message)
			check(Ailing.today(w.today())[id].says in lines[0],"%s says first where it hurts: %s" % [id,lines[0]])
			for line in lines:
				check(line.length()<Content.SAID,"%s on day %d fits (%d letters): %s" % [id,day,line.length(),line])
			if Earth.DATA.reminders.has(id) and not Earth.DATA.reminders[id] in "".join(lines):
				waited += 1
				var well: Dictionary = w.context(w.people.Mara)
				well.ailing = {}
				var later := range(3).map(func(_i): return Services.greet(b,id,well).message)
				check(Earth.DATA.reminders[id] in "".join(later),"%s brings up the shrine once that is seen to: %s" % [id,later])
	check(waited>0,"which somebody had to")
	w.clock.day = was
	w.people.Mara.book.visits.clear()
	healer("Mara",60)

func patient() -> Array:
	return Ailing.today(w.today()).keys().filter(func(id): return Ailing.today(w.today())[id].has("word"))

# ------------------------------------------------------------ somebody to lay a hand on

func step(seconds: float):
	for i in roundi(seconds/DT):
		w.tick += 1
		var near := []
		for g in w.people.values():
			near.append(g.fight.motion.point)
		w.ailing.step(DT,w.clock.day,near,{})

func bodies():
	var id: String = patient()[0]
	var me: Dictionary = Residents.PEOPLE[id]
	for g in w.people.values():
		stand(g,Vector2(1440,6000))
	step(1.0)
	check(w.ailing.bodies().is_empty() and w.ailing.report(w.clock.day).has(id),"with nobody near there is no body, and they are hurt all the same")
	check(w.soul("@ailing "+id)==null,"and nothing to lay hands on")
	stand(w.people.Mara,me.place+Vector2(1.2,0))
	step(1.0)
	var bed = w.soul("@ailing "+id)
	check(bed!=null and me.hurt and bed.fight.player.health<bed.fight.player.vitality,"somebody comes, and there they are")
	check(bed.fight.player.health==roundi(Ailing.DATA.vitality*Ailing.DATA.left) or is_equal_approx(bed.fight.player.health,Ailing.DATA.vitality*Ailing.DATA.left),"as hurt as the file says")
	check(me.sore==Ailing.today(w.today())[id].mutters,"with something to mutter about it")
	check(not w.people.has("@ailing "+id) and w.soul("@nobody")==null and w.soul("Mara")==w.people.Mara,"and are no traveller")

func told():
	var g = w.people.Mara
	var id: String = patient()[0]
	var row: Dictionary = Ailing.today(w.today())[id]
	g.book.visits.append_array([id,"care"])
	check(KeyItems.wanted(g.book,w.today()).all(func(i): return not i.id.begins_with("ailing")),"nothing is asked of a Healer who has heard nothing")
	var sent: String = meet(g,"care").message
	check(row.word in sent,"Sella sends a Healer there: "+sent)
	check(not row.word in meet(g,"care").message,"once")
	var item: Array = KeyItems.wanted(g.book,w.today()).filter(func(i): return i.id=="ailing "+id)
	check(item.size()==1 and not digits.search(str([item[0].title,item[0].line,item[0].note])) and not "{" in item[0].title,"and it is among the key items: %s" % [item])
	check(meet(g,id).message==row.says+" "+row.asks and meet(g,id).message==row.says+" "+row.asks,"who says so, and asks, as often as it takes")
	# Everybody else hears it once a day, and is asked for nothing.
	var t = w.people.Thorn
	t.book.profession = "Fighter"
	t.book.visits.append_array([id,"care"])
	check(meet(t,id).message==row.says and meet(t,id).message!=row.says,"somebody else only hears about it, once")
	check(not row.word in meet(t,"care").message and KeyItems.wanted(t.book,w.today()).all(func(i): return not i.id.begins_with("ailing")),"and Sella sends nobody who can’t help")
	t.book.profession = "Healer"
	check(Coal.DATA!=null and g.book.errands.helped.is_empty(),"nothing of it counts toward a coal")

# ------------------------------------------------------------ a real hand

# One presses an ember into them until they are well, as a player does it.
func press(who: Array,id: String,limit:=60.0) -> float:
	var me: Dictionary = Residents.PEOPLE[id]
	for i in who.size():
		stand(w.people[who[i]],me.place+Vector2(.84,0).rotated(i*1.2))
	step(.6)
	var t := 0.0
	while t<limit and w.ailing.hurts(id,w.clock.day):
		w.tick += 1
		t += DT
		for name_ in who:
			var g = w.people[name_]
			g.fight.player.spirit = maxf(g.fight.player.spirit,1.0)
			g.direction = g.fight.motion.point.direction_to(me.place)
			g.active = true
			w.offer(g)
		for bed in w.ailing.bodies():
			if bed.fight.player.grows:
				w.grew(bed)
		w.ailing.step(DT,w.clock.day,who.map(func(one): return w.people[one].fight.motion.point),{})
		if w.ailing.well:
			w.mended()
	for name_ in who:
		w.people[name_].active = false
		w.people[name_].fight.care.release()
	return t

func mending():
	var id: String = patient()[0]
	var g = w.people.Mara
	var b = g.book
	w.news.clear()
	var before: int = b.practice
	var due: int = maxi(b.LEAST_THANKS,b.next_lesson())
	w.folk.said.clear()
	var took := press(["Mara"],id)
	check(took<60,"a Healer mends them, in %.0f seconds" % took)
	check(not Residents.PEOPLE[id].hurt and w.soul("@ailing "+id)==null,"and they are well")
	check(w.folk.said.any(func(line): return line[0]==id and line[1]==Ailing.today(w.today())[id].mended),"and say so")
	check(b.practice-before>=due and b.practice-before<due+60,"with a lesson’s worth for the Healer, beside what mending teaches anyway (%d of %d)" % [b.practice-before,due])
	check(g.fight.events.any(func(e): return Ailing.filled(Ailing.DATA.thanks,Ailing.today(w.today())[id]) in str(e)) if "events" in g.fight else true,"and the log says so")
	check(w.news.any(func(one): return one.kind=="mended" and one.words.who=="Mara" and one.words.whom==Ailing.called(id)),"and people hear of it")
	check(KeyItems.wanted(b,w.today()).all(func(i): return not i.id.begins_with("ailing")),"it is off the key items")
	check(not w.ailing.report(w.clock.day).has(id),"nobody says they are hurt")
	check(meet(g,id).message!=Ailing.today(w.today())[id].says+" "+Ailing.today(w.today())[id].asks,"not even they")

# Once a day for each Healer, whoever it was.
func wages():
	var g = w.people.Mara
	var b = g.book
	var all := Ailing.today(w.today())
	var ids: Array = all.keys()
	var before: int = b.practice
	check(Ailing.learned(b,w.today()) and not Ailing.learned(b,w.today()+1),"today’s is had, and tomorrow’s is not")
	for id in ids:
		check(Ailing.teach(b,all[id],w.today())==0 and b.practice==before,"and nobody else’s teaches them more today")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(b.record()))
	var again_ = w.people.Thorn.book
	var was: Dictionary = JSON.parse_string(JSON.stringify(again_.record()))
	again_.restore_record(kept)
	check(Ailing.learned(again_,w.today()),"which is saved with them")
	again_.restore_record(was)
	check(b.errands.helped.is_empty(),"and is no help in waking a coal")
	Needs.tidy(b,w.today()+1)
	check(not Ailing.learned(b,w.today()+1),"over when the day is")
	b.errands.asked["ailing "+ids[0]+" done"] = w.today()

# It goes again, so that there is something for the next one. Two together are both thanked.
func again():
	var id: String = patient()[0]
	check(not w.ailing.hurts(id,w.clock.day),"well for now")
	w.clock.day += Ailing.DATA.rests+.01
	healer("Mara",60)
	healer("Thorn",60)
	w.people.Mara.book.errands.asked["ailing "+id+" done"] = w.today()
	stand(w.people.Mara,Residents.PEOPLE[id].place+Vector2(1.2,0))
	w.folk.said.clear()
	step(1.0)
	check(w.ailing.hurts(id,w.clock.day) and w.soul("@ailing "+id)!=null,"some time later it has gone again")
	check(w.folk.said.any(func(line): return line[0]==id and line[1]==Ailing.today(w.today())[id].again),"and they say how")
	var before: Array = [w.people.Mara.book.practice,w.people.Thorn.book.practice]
	var due: int = w.people.Thorn.book.next_lesson()
	var took := press(["Mara","Thorn"],id)
	check(took<60,"two of them are quicker (%.0f s)" % took)
	check(w.people.Thorn.book.practice-before[1]>=due,"the one who had none today is thanked (%d of %d)" % [w.people.Thorn.book.practice-before[1],due])
	check(w.people.Mara.book.practice-before[0]<due,"and the one who had, not again (%d)" % (w.people.Mara.book.practice-before[0]))

func away():
	var id: String = patient()[0]
	w.clock.day += Ailing.DATA.rests+.01
	stand(w.people.Mara,Residents.PEOPLE[id].place+Vector2(1.2,0))
	stand(w.people.Thorn,Vector2(1440,6000))
	step(1.0)
	check(w.soul("@ailing "+id)!=null,"hurt once more")
	stand(w.people.Mara,Vector2(1440,6000))
	step(Ailing.ALONE+2)
	check(w.soul("@ailing "+id)==null and not Residents.PEOPLE[id].hurt and w.ailing.hurts(id,w.clock.day),"nobody is left near, and there is no body to keep")
	w.clock.day = floorf(w.clock.day)+1.3
	step(.1)
	check(w.ailing.beds.map(func(b): return b.id)==Ailing.today(w.today()).keys(),"a new day, and others")
	# A game master whom nothing can hurt learns nothing from it.
	var b = w.people.Mara.book
	b.spared = true
	check(b.thank()==0,"and somebody who is spared is not taught by it")
	b.spared = false

# ------------------------------------------------------------ alone

func solo():
	for id in Residents.PEOPLE:
		Residents.PEOPLE[id]["hurt"] = false
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	await process_frame
	scene.clock.running = false
	scene.folk.start(scene.clock.hour)
	var id: String = Ailing.today(scene.today()).keys().filter(func(one): return Ailing.today(scene.today())[one].has("word"))[0]
	var b = scene.book
	b.profession = "Healer"
	b.stone = true
	b.worn.Hand = "stone"
	b.visits.append(id)
	b.apply_training()
	scene.motion.ensure_at(Residents.PEOPLE[id].place)
	scene.motion.point = Residents.PEOPLE[id].place+Vector2(.84,0)
	for i in 60:
		scene.live(DT)
	check(scene.ailing.bodies().size()==1 and scene.patients().has(scene.ailing.bodies()[0].fight),"solo: they can be mended as well")
	var says: String = Services.greet(b,id,scene.context()).message
	check(Ailing.today(scene.today())[id].says in says,"solo: and they say so: "+says)
	var before: int = b.practice
	var t := 0.0
	while t<90 and scene.ailing.hurts(id,scene.clock.day):
		t += DT
		scene.fight.player.spirit = maxf(scene.fight.player.spirit,1.0)
		scene.tend(scene.motion.point.direction_to(Residents.PEOPLE[id].place),true,DT)
		scene.live(DT)
	check(t<90 and b.practice-before>=40,"solo: mended in %.0f seconds, and thanked (%d)" % [t,b.practice-before])
	scene.queue_free()
	await process_frame
