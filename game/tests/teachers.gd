# 0.40 teachers: who teaches what, hidden teachers' conditions (decided by
# the server), each new skill's effect, remarks in words and the content
# check's messages.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/teachers.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Places = preload("res://tests/places.gd")

var failures := 0
var digits := RegEx.create_from_string("[0-9]")
var w
var request := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func fresh(role:="Traveller") -> Book:
	var book := Book.new()
	book.bind(Encounter.new())
	book.profession = role
	book.apply_training()
	return book

func trained(role: String,skills: Dictionary) -> Book:
	var book := fresh(role)
	for skill in skills:
		book.lessons[skill] = Training.threshold(skills[skill])
	book.apply_training()
	return book

func beside(m,id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0),Vector2(.9,.9),Vector2(-.9,-.9)]:
		if m.clear_spot(place+offset):
			return place+offset
	return m.resume(place+Vector2(0,1.25))

func act(g,verb: String,id: String,key:="") -> Dictionary:
	request += 1
	return w.action(g,request,verb,id,key)

func run():
	w = World.new(Motion.new())
	roster()
	hidden()
	remarks()
	healing()
	fighting()
	fittings()
	lore()
	blends()
	standing()
	checks()
	print("Teacher failures ",failures)
	quit(1 if failures else 0)

# Fourteen teachers, each a resident with a marker, at least four hidden.
func roster():
	var courses: Dictionary = Training.COURSES
	check(courses.size()==13 and Residents.PEOPLE.has(Training.UNTRAINING.resident),"thirteen teachers and the unteacher (%d)" % courses.size())
	var hidden := 0
	for id in courses:
		check(Residents.ON_TILES.has(id),"%s stands on a tile" % id)
		if courses[id].requires or id in ["pathfinder","tidekeeper"]:
			hidden += 1
	check(hidden>=6,"at least four hidden teachers (%d)" % hidden)
	check(Training.SLOTS==5,"five ledger slots")
	var names := {}
	for id in courses:
		names[courses[id].name] = true
		check(courses[id].remarks.size()>=4,"%s has remarks" % id)
	check(names.size()==courses.size(),"every teacher has their own name")
	var skills := {}
	for id in courses:
		for skill in courses[id].skills:
			skills[skill] = true
	for skill in ["Reach","Surge","Circle","Raising","Wellspring","Challenge","Fury","Pathfinding","Houndlore","Tidewalking"]:
		check(skills.has(skill),"%s is taught" % skill)

# Varn (0.48) makes Fighters, and nobody else does. He is easy to find, says
# who he is, has words for each path and cheers a Fighter on as they grow.
func champion(g):
	var varn: Dictionary = Training.CHAMPION
	var id: String = varn.resident
	var hello: String = Residents.PEOPLE[id].hello
	var home: Vector2 = Residents.PEOPLE[id].home
	var font: Vector2 = g.fight.motion.START
	check(home.distance_to(font)<45,"Varn stands near the font (%.0f m)" % home.distance_to(font))
	check(not Training.COURSES.has(id),"he has no lessons of his own")
	g.book.lessons = {}
	for path in ["Healer","Traveller"]:
		var words: String = varn.healer if path=="Healer" else varn.travellers[0][1]
		g.fight.motion.point = beside(g.fight.motion,id)
		g.book.profession = path
		g.book.visits.erase(id)
		g.book.heard.clear()
		check(act(g,"meet",id).message==hello,"he introduces himself to a "+path)
		check(act(g,"answer",id,"What is your guild?").message==Residents.PEOPLE[id].topics["What is your guild?"],"and answers their questions")
		check(act(g,"meet",id).message.contains(words),"and has kind words for a "+path)
		check(not act(g,"meet",id).message.contains(words),"said once")
	# First a rat, then some training. Any skills count.
	g.book.practice = 0
	check(act(g,"answer",id,"Fighter").message==varn.before,"first a rat")
	g.book.practice = 5
	var heard := []
	for ranks in range(0,int(varn.ranks)+1):
		g.book.lessons = {"Fitness":Training.threshold(mini(ranks,7)),"Endurance":Training.threshold(maxi(0,ranks-7))}
		g.book.heard.clear()
		var line := Services.encourage(g.book)
		if line not in heard:
			heard.append(line)
		if ranks<varn.ranks:
			var early := act(g,"answer",id,"Fighter")
			check(early.message==varn.not_yet and early.review=="","not yet at %d ranks" % ranks)
			act(g,"answer",id,"pledge Fighter")
			g.book.reviewing = "Fighter"
			check(not g.book.choose("Fighter") and g.book.profession=="Traveller","and no way round it")
			g.book.reviewing = ""
	check(heard==varn.travellers.map(func(s): return s[1]),"he cheers a Traveller on until they are ready")
	g.fight.motion.point = beside(g.fight.motion,"care")
	act(g,"meet","care")
	act(g,"answer","care","Fighter")
	act(g,"answer","care","pledge Fighter")
	check(g.book.profession=="Traveller" and g.book.reviewing=="","Sella makes no Fighters")
	g.fight.motion.point = beside(g.fight.motion,id)
	act(g,"meet",id)
	act(g,"answer",id,"Healer")
	act(g,"answer",id,"pledge Healer")
	check(g.book.profession=="Traveller" and g.book.reviewing=="","and Varn no Healers")
	var told := act(g,"answer",id,"Fighter")
	check(told.message==varn.terms and told.review=="Fighter","he says what it means first")
	w.news.clear()
	var met := act(g,"answer",id,"pledge Fighter")
	check(g.book.profession=="Fighter" and met.message==varn.welcome,"then shakes their hand")
	check(w.news.any(func(n): return n.kind=="joined" and n.words.who==g.who),"and the village hears of it")
	var said := []
	for ranks in [0,1,2,4,7,10,14,20,30,60]:
		for skill in ["Force","Aim","Poise","Footwork"]:
			g.book.lessons[skill] = Training.threshold(ranks)
		g.book.heard.clear()
		var line := Services.encourage(g.book)
		if line not in said:
			said.append(line)
	check(said==varn.grown.map(func(s): return s[1]),"his words grow as they do (%d of %d)" % [said.size(),varn.grown.size()])
	# He sends them on when, and only when, she will have them.
	for step in varn.grown:
		check(("Brunna" in step[1])==(step[0]==Training.COURSES.mauler.requires.standing),"he names Brunna at the right time")

# Hidden teachers answer only when their condition holds. Every check is on
# the server; the client sends only meet and answer.
func hidden():
	check(w.join("Ada",2)=="" and w.join("Bo",3)=="","two travellers")
	var a = w.people.Ada
	var b = w.people.Bo
	var m = a.fight.motion
	a.book.profession = "Healer"
	a.book.apply_training()
	# Oda: only with company.
	m.point = beside(m,"ringkeeper")
	b.fight.motion.point = Places.OPEN
	var met := act(a,"meet","ringkeeper")
	check(met.message.contains(Training.COURSES.ringkeeper.lines.refuse) and met.offers.is_empty(),"Oda refuses one alone")
	act(a,"answer","ringkeeper","Circle")
	check("Circle" not in a.book.materials,"and teaches nothing")
	b.fight.motion.point = m.point+Vector2(2,0)
	met = act(a,"meet","ringkeeper")
	check(not met.offers.is_empty() and not met.message.contains(Training.COURSES.ringkeeper.lines.refuse),"Oda speaks to two")
	act(a,"answer","ringkeeper","Circle")
	check("Circle" in a.book.materials,"and teaches Circle")
	# A fallen or disconnected companion is no company.
	b.fight.player.health = 0
	check(not Services.allowed(a.book,"ringkeeper",w.context(a)),"fallen company does not count")
	b.fight.player.health = 100
	b.peer = 0
	check(not Services.allowed(a.book,"ringkeeper",w.context(a)),"a disconnected companion does not count")
	b.peer = 3
	# Hesk: after training with Tovin.
	m.point = beside(m,"raiser")
	met = act(a,"meet","raiser")
	check(met.offers.is_empty() and met.message.contains("too new"),"Hesk refuses new hands")
	a.book.lessons.Mending = Training.threshold(2)
	a.book.lessons.Solace = Training.threshold(1)
	met = act(a,"meet","raiser")
	check(not met.offers.is_empty(),"Hesk teaches after three ranks with Tovin")
	champion(b)
	b.book.lessons = {}
	# Brunna: standing.
	b.book.profession = "Fighter"
	b.fight.motion.point = beside(b.fight.motion,"mauler")
	met = act(b,"meet","mauler")
	check(met.offers.is_empty() and met.message.contains(Training.COURSES.mauler.lines.refuse),"Brunna refuses the untried")
	b.book.reserve = 9000
	check(b.book.standing()>=5,"savings enough to stand high")
	check(not Services.allowed(b.book,"mauler"),"saved practice alone cannot unlock Brunna")
	b.book.reserve = 0
	b.book.lessons.Fitness = Training.threshold(7)
	check(not Services.allowed(b.book,"mauler"),"Fitness alone is not yet hurt a while")
	for skill in ["Force","Vanguard","Aim","Poise"]:
		b.book.lessons[skill] = Training.threshold(12)
	check(b.book.standing()>=5,"standing five")
	met = act(b,"meet","mauler")
	check(not met.offers.is_empty() and not met.message.contains(Training.COURSES.mauler.lines.refuse),"Brunna teaches the seasoned")
	# Grell: carrying a hound hide.
	b.fight.motion.point = beside(b.fight.motion,"houndwife")
	met = act(b,"meet","houndwife")
	check(met.offers.is_empty(),"Grell refuses town noses")
	b.book.add("hound_hide")
	met = act(b,"meet","houndwife")
	act(b,"answer","houndwife","Houndlore")
	check(not met.offers.is_empty() and "Houndlore" in b.book.materials,"Grell teaches a hound-hide carrier")
	# Forged: answering a teacher you are not beside does nothing.
	b.fight.motion.point = Places.OPEN
	var before: int = b.book.materials.size()
	check(act(b,"answer","pathfinder","Pathfinding").is_empty() and b.book.materials.size()==before,"a forged answer from afar is ignored")
	b.fight.motion.point = beside(b.fight.motion,"pathfinder")
	check(act(b,"answer","pathfinder","Pathfinding").is_empty(),"an answer before meeting is ignored")
	act(b,"meet","pathfinder")
	act(b,"answer","pathfinder","Pathfinding")
	check("Pathfinding" in b.book.materials,"Wick teaches anyone who finds the cove")
	# Wrong role: a Fighter cannot learn Maud's lessons.
	b.fight.motion.point = beside(b.fight.motion,"bonesetter")
	met = act(b,"meet","bonesetter")
	check(met.offers.all(func(o): return preload("res://needs.gd").is_ours(o[0])),"Maud teaches Healers only")

# Remarks: words in uneven bands, never numbers; fresh and done lines.
func remarks():
	for id in Training.COURSES:
		var course = Training.COURSES[id]
		var said := {}
		var first: String = ""
		for ranks in 25:
			var book := fresh(course.role if course.role else "Fighter")
			var skill: String = course.skills.keys()[0]
			book.lessons[skill] = Training.threshold(ranks)
			var line := Services.remark(book,id)
			check(not digits.search(line),"%s says no numbers" % id)
			said[line] = true
			if ranks==0:
				first = line
		check(said.size()>=3,"%s says different things as you grow (%d)" % [id,said.size()])
		check(first==course.remarks[0][1],"%s starts at the first remark" % id)
	# Bands are uneven, so neighbouring counts often share words.
	var book := fresh("Fighter")
	book.lessons.Poise = Training.threshold(5)
	var five := Services.remark(book,"guard")
	book.lessons.Poise = Training.threshold(7)
	check(five==Services.remark(book,"guard"),"several ranks share a remark")
	check(Services.remark(book,"guard")!=Services.remark(book,"captain"),"teachers speak differently")
	# Spent materials: the teacher says so.
	book = fresh("Fighter")
	book.collect("guard","Dodge")
	book.manage("Dodge","train")
	book.absorb(Training.threshold(5))
	check(Services.remark(book,"guard").ends_with(Training.COURSES.guard.lines.fresh),"spent materials need renewing")
	# Capped: nothing more for now.
	book = fresh("Fighter")
	book.lessons.Pathfinding = Training.threshold(6)
	check(Services.remark(book,"pathfinder").ends_with(Training.COURSES.pathfinder.lines.done),"Wick has nothing more at the cap")
	var offers := Services.offers(book,"pathfinder")
	check(offers[0][1].contains("Nothing more") and offers.back()[0]=="progress","offers say so, and ask how you are doing")
	check(book.collect("pathfinder","Pathfinding")==Training.COURSES.pathfinder.lines.done,"and will not give more materials")
	# The ledger shows words.
	book = fresh("Fighter")
	book.collect("guard","Poise")
	book.manage("Poise","train")
	check(book.ledger_rows()[0][2]==0,"fresh materials")
	book.absorb(Training.threshold(1))
	check(book.ledger_rows()[0][2]==1,"begun")
	book.absorb(Training.threshold(3)-Training.threshold(1))
	check(book.ledger_rows()[0][2]==2,"well along")
	book.absorb(Training.threshold(4)-Training.threshold(3))
	check(book.ledger_rows()[0][2]==3,"last lesson")
	book.absorb(Training.threshold(5)-Training.threshold(4))
	check(book.ledger_rows()[0][2]==4,"spent")

# Reach, Surge and Circle on a real pair (and a third) in the world.
func healing():
	var reach := touch({},1.3)
	check(reach<=0,"without Reach a touch does not carry 1.3 m")
	reach = touch({"Reach":5},1.3)
	check(reach>0,"with Reach it does")
	check(touch({"Reach":30},2.05)>0,"a well-trained touch carries about two metres")
	check(touch({"Reach":30},2.2)<=0,"and no further: Reach is limited")
	# Surge: faster on the badly hurt, dearer in Spirit.
	var plain := surge({},30)
	var quick := surge({"Surge":6},30)
	var well := surge({"Surge":6},70)
	check(quick[0]>plain[0]*1.5,"Surge heals the badly hurt faster (%.1f vs %.1f)" % [quick[0],plain[0]])
	check(quick[1]/quick[0]>plain[1]/plain[0]*1.3,"at a higher Spirit price")
	check(is_equal_approx(well[0],surge({},70)[0]),"and changes nothing on the lightly hurt")
	# Circle: a third traveller beside the patient shares the healing.
	var heal := World.new(Motion.new())
	heal.join("Hana",2)
	heal.join("Pat",3)
	heal.join("Bys",4)
	var h = heal.people.Hana
	var p = heal.people.Pat
	var by = heal.people.Bys
	h.book.profession = "Healer"
	h.book.stone = true
	h.book.lessons.Circle = Training.threshold(4)
	h.book.apply_training()
	h.fight.motion.point = Places.OPEN
	p.fight.motion.point = Places.OPEN+Vector2(.82,0)
	by.fight.motion.point = Places.OPEN+Vector2(.82,1.4)
	p.fight.player.health = 50
	by.fight.player.health = 50
	for i in 200:
		heal.steer(h,i+1,Vector2.RIGHT,true)
		heal.step()
	check(p.fight.player.health>55 and by.fight.player.health>50.5 and by.fight.player.health<p.fight.player.health,"Circle shares healing with someone beside the patient")
	by.fight.motion.point = Places.OPEN+Vector2(.82,4.5)
	var far: float = by.fight.player.health
	for i in 60:
		heal.steer(h,i+91,Vector2.RIGHT,true)
		heal.step()
	check(is_equal_approx(by.fight.player.health,far),"but not with someone further off")

# Health a Healer restores in two seconds pressing toward a patient this far.
func touch(skills: Dictionary,distance: float) -> float:
	var healer := trained("Healer",skills)
	healer.stone = true
	var patient := Encounter.new()
	healer.fight.motion.point = Places.OPEN
	patient.motion.point = Places.OPEN+Vector2(distance,0)
	patient.player.health = 50
	for i in 120:
		healer.fight.care.press(healer,Vector2.RIGHT,true,[patient],1.0/60)
	return patient.player.health-50

# [Health restored, Spirit spent] in one second on a patient at this Health.
func surge(skills: Dictionary,health: float) -> Array:
	var healer := trained("Healer",skills)
	healer.stone = true
	var patient := Encounter.new()
	healer.fight.motion.point = Places.OPEN
	patient.motion.point = Places.OPEN+Vector2(.82,0)
	for i in 23:
		healer.fight.care.press(healer,Vector2.RIGHT,true,[patient],1.0/60)
	patient.player.health = health
	healer.fight.player.spirit = 100
	for i in 60:
		healer.fight.care.press(healer,Vector2.RIGHT,true,[patient],1.0/60)
		patient.player.health = minf(patient.player.health,health+40)
	return [patient.player.health-health,100-healer.fight.player.spirit]

# Challenge and Fury, in the world with a real bristleback.
func fighting():
	var arena := World.new(Motion.new())
	arena.join("Fen",2)
	arena.join("Hal",3)
	var f = arena.people.Fen
	var hl = arena.people.Hal
	f.book.profession = "Fighter"
	var s = arena.habitat.at_den("ReedSouth")
	s.home = Places.BEAST
	s.point = s.home
	# Without Challenge the creature goes for whoever is nearest.
	hl.fight.motion.point = s.point+Vector2(-2.0,0)
	f.fight.motion.point = s.point+Vector2(2.4,0)
	s.alert = true
	s.quarry = "Hal"
	arena.advance(s)
	check(s.quarry=="Hal","it keeps after the Healer")
	f.book.lessons.Challenge = Training.threshold(3)
	f.book.apply_training()
	check(f.fight.player.taunt>=2.5,"Challenge taunts within a few metres")
	arena.advance(s)
	check(s.quarry=="Fen","a challenger close by turns it")
	check(not s.contributors.has("Fen"),"drawing attention alone earns nothing")
	f.fight.motion.point = s.point+Vector2.RIGHT*s.definition.hold_off
	s.cooldown = 0
	f.fight.retaliate("Fen",arena.tick,[s])
	check(s.contributors.has("Fen") and not s.intercept,"taking the redirected attack counts")
	s.contributors.clear()
	s.cooldown = 0
	f.fight.retaliate("Fen",arena.tick+1)
	check(s.contributors.is_empty(),"no repeat credit")
	f.fight.motion.point = s.point+Vector2(8.0,0)
	s.quarry = "Hal"
	arena.advance(s)
	check(s.quarry=="Hal","but not from far off")
	# A creature choosing: the challenger seems nearer than they are.
	s.alert = false
	s.quarry = ""
	f.fight.motion.point = s.point+Vector2(3.4,0)
	hl.fight.motion.point = s.point+Vector2(-2.6,0)
	arena.advance(s)
	check(s.quarry=="Fen","a roused creature picks the challenger (%s)" % s.quarry)
	# Fury: more double blows when badly hurt; less Health.
	var calm := trained("Fighter",{})
	var furious := trained("Fighter",{"Fury":5})
	check(furious.fight.player.vitality<calm.fight.player.vitality,"Fury costs Health")
	check(doubles(furious,1.0)==doubles(calm,1.0),"no extra blows when well")
	check(doubles(furious,.2)>doubles(calm,.2)+80,"many more blows when badly hurt (%d vs %d)" % [doubles(furious,.2),doubles(calm,.2)])

# Second blows in 500 swings at this share of Health.
func doubles(book: Book,share: float) -> int:
	var f = book.fight
	f.rng.seed = 7
	var target = Encounter.Creature.new(Encounter.FORMS.bristleback,Places.BEAST)
	var count := 0
	for i in 500:
		f.player.health = f.player.vitality*share
		if f.rng_double(target):
			count += 1
	return count

# Houndlore: better against hounds only.
func lore():
	var plain := trained("Fighter",{})
	var learned := trained("Fighter",{"Houndlore":5})
	var hound = Encounter.Creature.new(Encounter.FORMS.holt_hound,Places.BEAST)
	var bristle = Encounter.Creature.new(Encounter.FORMS.bristleback,Places.BEAST)
	check(learned.fight.player.lore.has("hound"),"Houndlore knows hounds")
	plain.fight.rng.seed = 3
	learned.fight.rng.seed = 3
	var a := 0
	var b := 0
	for i in 400:
		a += int(plain.fight.rng_double(hound))
		b += int(learned.fight.rng_double(hound))
	check(b>a+80,"more second blows against hounds (%d vs %d)" % [b,a])
	plain.fight.rng.seed = 3
	learned.fight.rng.seed = 3
	a = 0
	b = 0
	for i in 400:
		a += int(plain.fight.rng_double(bristle))
		b += int(learned.fight.rng_double(bristle))
	check(a==b,"and none against anything else")
	check(evaded(learned,hound)>evaded(plain,hound)+10 and evaded(learned,bristle)==evaded(plain,bristle),"and dodges hounds better")

func evaded(book: Book,s) -> int:
	var f = book.fight
	f.rng.seed = 11
	var count := 0
	for i in 400:
		f.player.health = 100
		f.player.balance = 0
		f.events.clear()
		f.bite(s,Vector2.RIGHT)
		if f.events.back()=="You evade the bite.":
			count += 1
	return count

# Blends: Wellspring and Tidewalking add shares of other skills, in
# different proportions from Ena's and Tovin's.
func blends():
	var ena := trained("Healer",{"Kindling":5})
	var tovin := trained("Healer",{"Stewardship":8})
	var oda := trained("Healer",{"Wellspring":8})
	check(oda.fight.player.spirit_max>100 and oda.fight.player.spirit_rate>Training.SPIRIT.returns,"Wellspring deepens and quickens Spirit")
	check(oda.fight.player.raise_depth>tovin.fight.player.raise_depth,"and reaches a little deeper")
	check(oda.fight.player.spirit_rate>tovin.fight.player.spirit_rate and oda.fight.player.ally_rate<tovin.fight.player.ally_rate,"more Flow than Stewardship, no Mending")
	check(ena.fight.player.spirit_max==100 and ena.fight.player.spirit_rate>oda.fight.player.spirit_rate and ena.fight.player.ally_rate>oda.fight.player.ally_rate,"Kindling: Spirit sooner and kinder hands, and no deeper")
	var walker := trained("Fighter",{"Tidewalking":4})
	var plain := trained("Fighter",{})
	check(walker.fight.player.recovery>plain.fight.player.recovery and walker.fight.player.regen>0 and walker.fight.player.vitality>plain.fight.player.vitality,"Tidewalking: footing, renewal, a little Health")
	check(walker.fight.motion.passes.has("WendFord") and not walker.fight.motion.passes.has("LowTide"),"and a little Pathfinding")
	# Fitness and Stewardship spread their ranks as ever; what the ranks are
	# worth eases off as they add up (0.48).
	var fit := trained("Fighter",{"Fitness":4})
	check(is_equal_approx(fit.fight.player.vitality,100+Training.mellow(3,500,4/6.0)) and is_equal_approx(fit.fight.player.capacity,100+Training.mellow(2,300,4/6.0)),"Fitness spreads evenly")
	check(is_equal_approx(tovin.fight.player.spirit_max,100+Training.mellow(3.5,900,.35*8)),"Stewardship spreads as before")

# One measure for both paths (0.48): every step takes longer than the last,
# healing weighs about half, and nobody is starved or runs on for ever.
func standing():
	var spread := {}
	for skill in ["Kindling","Mending","Solace","Stewardship","Reach","Surge","Circle","Raising","Wellspring"]:
		spread[skill] = Training.threshold(5)
	var at := Training.standing(spread,0)
	var blows := {}
	for skill in ["Fitness","Force","Vanguard","Aim","Poise","Footwork","Dodge","Endurance","Challenge","Tidewalking"]:
		blows[skill] = Training.threshold(5)
	var fighter := Training.standing(blows,0)
	check(at<fighter and at>fighter-2,"a wide Healer stands a little below a Fighter of as many ranks (%.2f, %.2f)" % [at,fighter])
	var last := 0.0
	var before := 0.0
	var slower := true
	for ranks in range(10,3000,10):
		var now := Training.measure(ranks)
		slower = slower and now>before and (last==0.0 or now-before<=last+1e-9)
		last = now-before
		before = now
	check(slower,"standing always rises, each step more slowly")
	check(Training.teaching(at,Encounter.FORMS.bristleback.lesson)>.5,"bristlebacks still teach them")
	check(Training.standing({"Renewal":Training.threshold(5)},0)<Training.standing({"Force":Training.threshold(5)},0),"care counts for less than blows")
	check(Training.standing({"Pathfinding":Training.threshold(6)},0)==0.0,"knowing the ways costs nothing")
	# Saved experience counts as if spread over many skills (untraining.gd
	# checks that saving is never better or worse than spending).
	check(Training.standing({},Training.threshold(6))>0.0,"unspent experience counts")

# The content check explains mistakes in plain words.
func checks():
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/teachers.json"))
	var broken: Dictionary = raw.duplicate(true)
	broken.teachers.guard.remarks[1][1] = "You have 3 ranks."
	broken.teachers.captain.remarks[0][0] = 1
	broken.teachers.mauler.erase("lines")
	broken.teachers.houndwife.requires.carrying = "bone"
	broken.teachers.spring.remarks = [[0,"a"],[2,"b"],[4,"c"],[6,"d"]]
	broken.teachers.bonesetter.skills["Leaping"] = "Jump"
	var problems := Content.problems_in("teachers",broken)
	var text := "\n".join(problems)
	check(text.contains("should not show numbers"),"numbers in a remark are refused")
	check(text.contains("should start at 0"),"remarks start at 0")
	check(text.contains('"fresh" is missing') or text.contains('"lines" is missing'),"lines are needed")
	check(text.contains('"bone", which is not an item'),"an unknown item is named")
	check(text.contains("uneven"),"even steps are refused")
	check(text.contains("A new skill needs a programmer") or text.contains("no numbers for it"),"a new skill needs code")
	broken = raw.duplicate(true)
	broken.teachers.drillmaster.skills["Poise"] = "Also balance"
	check("\n".join(Content.problems_in("teachers",broken)).contains("both teach Poise"),"one teacher per skill and role")
	check(Content.problems_in("teachers",raw).is_empty(),"the real file is clean")

func fittings():
	var b := fresh()
	var f = b.fight
	var p = f.player
	var cost: float = p.swing_cost
	Services.answer(b,"master","hilt",true)
	check(p.heavy and p.swing_cost==cost+6,"borrow heavy hilt")
	b.file = "user://fitting.json"
	var copy := fresh()
	check(b.save() and copy.restore(b.file) and copy.fight.player.heavy,"return with hilt")
	var hound := Encounter.Creature.new(Encounter.FORMS.surf_hound,Places.BEAST)
	f.engaged = hound
	p.miss = 0
	p.hand = 99
	hound.cooldown = 0
	f.strike()
	check(hound.health==hound.definition.health-2 and p.balance==100-cost-6,"heavy opening")
	p.cooldown = 0
	f.strike()
	check(hound.health==hound.definition.health-3,"ordinary follow-up")
	Services.answer(b,"master","hilt",true)
	check(not p.heavy and p.swing_cost==cost,"return heavy hilt")
	var aim := trained("Fighter",{"Aim":3})
	var force := trained("Fighter",{"Force":3})
	hound.cooldown = hound.definition.bite_interval
	var aimed: float = 1-aim.fight.miss_chance(hound)
	var strong: float = (1-force.fight.miss_chance(hound))*(1+force.fight.player.bonus_hit)
	check(aimed>strong,"precision favoured just after a surf hound bites")
	hound.cooldown = 0
	# 0.48: a surf hound is beyond three ranks of either, and Aim reads it better.
	check(is_equal_approx(force.fight.miss_chance(hound),1-(1-force.fight.player.miss)*(1-Training.wide(force.fight.player.hand,hound.definition.lesson))),"normal odds after recovery")
	force.fight.player.hand = 99
	aim.fight.player.hand = 99
	check(force.fight.miss_chance(hound)==force.fight.player.miss,"none harder within one's measure")
	check(1-aim.fight.miss_chance(hound)<(1-force.fight.miss_chance(hound))*(1+force.fight.player.bonus_hit),"force favoured against a steady target")
