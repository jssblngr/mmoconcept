# Who lies hurt in the farms and the woods (0.123, ailing.gd): only farmers and hunters, never
# anybody whom others need; at no set time, never more than there are Healers waiting, and sooner
# the more of them wait; unseen; raised by a real hand in a real world, alone or together; once
# a day for each Healer and no more; and fetched in by the neighbours if nobody comes.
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
const Wardrobe = preload("res://wardrobe.gd")
const Beckons = preload("res://beckons.gd")
const Beckon = preload("res://beckon.gd")
const NAMES := ["Mara","Thorn","Corin","Brand"]
const FONT := Vector2(1440,3938)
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
	who_falls()
	w = World.new(Motion.new(),"user://ailing/")
	w.clock.running = false
	w.clock.day = 12.5
	w.clock.hour = 12.0
	w.folk.start(12.0)
	w.ailing.rng.seed = 123
	for who in NAMES:
		w.join(who,NAMES.find(who)+1)
		healer(who,60)
		stand(w.people[who],FONT)
	places()
	timing()
	unseen()
	lying()
	raising()
	once()
	together()
	neighbours()
	sella()
	guests()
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
	g.fight.player.spirit = g.fight.player.spirit_max
	g.fight.player.ember = 1.0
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

# The world's own steps for this, without all the rest of it.
func step(seconds: float,dt:=DT):
	for i in roundi(seconds/dt):
		w.tick += 1
		var near := []
		for g in w.people.values():
			if g.peer:
				near.append(g.fight.motion.point)
		w.folk.step(dt,w.clock.hour,near,{})
		w.ailing.step(dt,w.clock.day,near,w.healers)
	w.folk.said.clear()

func calm():
	for b in w.ailing.beds.duplicate():
		w.ailing.up(b,[],w.clock.day)
	w.ailing.rests.clear()
	w.ailing.tales.clear()
	w.ailing.wait = w.ailing.gap()
	for g in w.people.values():
		g.book.errands = Needs.blank()
		g.peer = 1+NAMES.find(g.who)

# Somebody lies there now, the first place or the second.
func falls(id: String,which:=0):
	var one: Dictionary = Ailing.row(id)
	return w.ailing.lay(one,one.falls[which],w.clock.day)

# They press that way until somebody is up, as a player does.
func press(g,bed,limit:=60.0) -> float:
	var t := 0.0
	while t<limit and not bed.up:
		t += DT
		g.direction = g.fight.motion.point.direction_to(bed.at)
		g.active = true
		g.fight.player.spirit = maxf(g.fight.player.spirit,1.0)
		step(DT)
		w.helpers()
		w.offer(g)
	g.active = false
	w.offer(g)                   # and let go
	return t

func lessons(g) -> int:
	return g.book.lessons.values().reduce(func(a,c): return a+c,0)+g.book.practice

# ------------------------------------------------------------ who it may be

func who_falls():
	var people: Array = Ailing.DATA.people
	check(people.size()>=Ailing.DATA.when.most+2,"more of them than can lie there at once (%d)" % people.size())
	var needed := {}
	for id in Training.COURSES:
		needed[id] = "teaches"
	for id in Wardrobe.STOCK:
		needed[id] = "sells"
	for id in Needs.DATA.residents:
		needed[id] = "is missing something"
	for t in Content.data("supper").tables:
		for row in t:
			needed[row.who] = "wants a fish"
	for id in Content.data("hearsay").none:
		needed[id] = "keeps an inn"
	for id in [Content.data("barley").keeper,Ailing.DATA.teller,"factor","bonesetter","tibb","chum"]:
		needed[id] = "has something to do"
	for row in people:
		check(Residents.PEOPLE.has(row.who),row.who+" lives there")
		check(not needed.has(row.who),"%s %s, and mustn’t be the one who falls" % [row.who,needed.get(row.who,"")])
		check(not digits.search(row.word) and row.falls.all(func(f): return not digits.search(f.up+f.tale)),row.who+" has no numbers to say")
		check(row.falls.size()>=2,row.who+" falls in more than one way")
		check(not Residents.PEOPLE[row.who].hello.is_empty() and Residents.PEOPLE[row.who].topics.size()>=2,row.who+" has something to say when well")

# Where they lie, and the way there from the font (tools/ailing_ways.gd).
func places():
	for row in Ailing.DATA.people:
		for f in row.falls:
			var g = w.people.Mara
			stand(g,f.at)
			var m = g.fight.motion
			check(m.clear_spot(f.at,0),"%s: open ground at %s" % [row.who,f.at])
			var round_ := range(12).filter(func(i): return m.clear_spot(f.at+Vector2.from_angle(TAU*i/12)*.95,0)).size()
			check(round_>=8,"%s: and a Healer can come up to them at %s (%d of 12)" % [row.who,f.at,round_])
			var far: float = f.at.distance_to(Residents.PEOPLE[row.who].home)
			check(far<90,"%s: near where they work (%d m)" % [row.who,far])
			for i in range(1,f.way.size()):
				var long: float = f.way[i-1].distance_to(f.way[i])
				for k in ceili(long):
					var p: Vector2 = f.way[i-1].lerp(f.way[i],k/long)
					m.ensure_at(p)
					if not m.clear_spot(p,0):
						check(false,"%s: the way to %s is blocked at %s" % [row.who,f.at,p])
						break
	stand(w.people.Mara,FONT)

# ------------------------------------------------------------ when

# How long until so many of them lie there, each time begun anew: [mean, least, most].
func until_fall(healers: int,times: int) -> Array:
	var all := []
	for i in times:
		calm()
		for k in NAMES.size():
			w.people[NAMES[k]].book.profession = "Healer" if k<healers else "Fighter"
		var t := 0.0
		while w.ailing.beds.is_empty() and t<3600:
			# Nobody has moved, and only the clock of it counts here.
			w.ailing.step(Ailing.GLANCE,w.clock.day,[FONT],w.healers)
			t += Ailing.GLANCE
		all.append(t)
	return [all.reduce(func(a,b): return a+b,0.0)/times,all.min(),all.max()]

func timing():
	var gap: Array = Ailing.DATA.when.gap
	var one := until_fall(1,40)
	check(one[1]>=gap[0]-1 and one[2]<=gap[1]+1 and one[2]-one[1]>(gap[1]-gap[0])*.5,"one Healer waits a while, and never knows how long: %s" % [one])
	var three := until_fall(3,40)
	check(three[0]<one[0]*.5,"with three the first falls sooner (%.0f s, and %.0f alone)" % [three[0],one[0]])
	print("    the first falls after %.0f s on average for one Healer, %.0f for three" % [one[0],three[0]])
	# As many as wait for one, and no more.
	for healers in [0,1,3,4]:
		calm()
		for k in NAMES.size():
			w.people[NAMES[k]].book.profession = "Healer" if k<healers else "Fighter"
		var most := 0
		for i in 3600:
			w.ailing.step(1.0,w.clock.day,[FONT],w.healers)
			most = maxi(most,w.ailing.beds.size())
		check(most==healers and w.ailing.waiting==healers,"%d Healers wait, and %d lie there" % [healers,most])
		check(w.ailing.beds.map(func(b): return b.id).all(func(id): return w.ailing.beds.filter(func(b): return b.id==id).size()==1),"each of them once")
	# Whoever has done theirs isn't waiting, nor is one who can't help.
	calm()
	for who in NAMES:
		w.people[who].book.profession = "Healer"
	w.people.Mara.book.errands.asked[Ailing.DONE] = w.today()
	w.people.Thorn.book.dark = true
	w.people.Corin.peer = 0
	w.ailing.step(1.0,w.clock.day,[FONT],w.healers)
	check(w.ailing.waiting==NAMES.size()-3,"neither who has done it today, nor whose ember is out, nor who isn’t here (%d wait)" % w.ailing.waiting)
	w.people.Thorn.book.dark = false
	# Never more than there are lights to tell them by, however many wait.
	calm()
	var crowd := {}
	for i in 40:
		crowd[str(i)] = w.people.Mara.book
	var most := 0
	for i in 3600:
		w.ailing.step(1.0,w.clock.day,[FONT],func(): return crowd)
		most = maxi(most,w.ailing.beds.size())
	check(most==Ailing.DATA.when.most and most<=Beckons.MOST,"forty Healers, and never more than %d at once (%d)" % [Ailing.DATA.when.most,most])
	# Not the same place again, and everybody in their turn.
	calm()
	var fell := {}
	var twice := 0
	var last := {}
	for i in 200:
		w.ailing.rests.clear()
		w.ailing.somebody_falls(w.clock.day,[FONT])
		var b = w.ailing.beds[0]
		fell[b.id] = fell.get(b.id,0)+1
		twice += int(last.get(b.id)==b.at)
		last[b.id] = b.at
		w.ailing.up(b,[],w.clock.day)
	check(fell.size()==Ailing.DATA.people.size() and fell.values().min()>=6 and twice==0,"any of them, and never twice running in the same place: %s" % [fell])

func unseen():
	calm()
	var row: Dictionary = Ailing.DATA.people[0]
	# Somebody stands by every one of them and by every place: nobody falls.
	var everywhere: Array = Ailing.DATA.people.map(func(one): return Residents.PEOPLE[one.who].place)
	check(not w.ailing.somebody_falls(w.clock.day,everywhere) and w.ailing.beds.is_empty(),"nobody falls while they are being looked at")
	var at_all := []
	for one in Ailing.DATA.people:
		for f in one.falls:
			at_all.append(f.at)
	check(not w.ailing.somebody_falls(w.clock.day,at_all),"nor where somebody would see it")
	for i in 30:
		w.ailing.rests.clear()
		w.ailing.somebody_falls(w.clock.day,[row.falls[0].at])
		var b = w.ailing.beds[0]
		if b.at.distance_to(row.falls[0].at)<Ailing.UNSEEN:
			check(false,"%s fell in front of somebody" % b.id)
		w.ailing.up(b,[],w.clock.day)

# ------------------------------------------------------------ lying there

func lying():
	calm()
	var g = w.people.Mara
	var id := "dunstan"
	stand(g,FONT)
	var b = falls(id)
	step(1.0)
	var me: Dictionary = Residents.PEOPLE[id]
	check(me.fallen and me.place==b.at and me.hurt and not me.solid,"he lies where he fell")
	check(w.soul(b.who)==null and w.ailing.bodies().is_empty(),"and with nobody near he has no body to keep")
	for who in NAMES:
		stand(w.people[who],b.at+Vector2(1.3,0))
	step(1.0)
	check(w.ailing.bodies().size()==1 and w.soul(b.who)==b and b.fight.player.health==0,"with somebody near he has")
	check(Residents.nearest(b.at+Vector2(.5,0))!=id and act(g,"meet",id).is_empty(),"he can’t be spoken to")
	w.clock.hour = 20.5
	step(30.0)
	w.clock.hour = 12.0
	check(me.place==b.at and me.fallen,"and whatever the hour is, he lies there")
	w.folk.start(12.0)
	check(me.place==b.at and me.fallen,"even if the day begins anew")
	# A Fighter's hand does nothing, nor a Healer's whose ember is out.
	for how in ["Fighter","dark"]:
		g.book.profession = "Fighter" if how=="Fighter" else "Healer"
		g.book.dark = how=="dark"
		stand(g,b.at+Vector2(.84,0))
		press(g,b,6.0)
		check(not b.up,how+": no hand that can help him")
	g.book.profession = "Healer"
	g.book.dark = false
	for who in NAMES:
		stand(w.people[who],FONT)

func raising():
	calm()
	var g = w.people.Mara
	var took := []
	for row in Ailing.DATA.people:
		for which in row.falls.size():
			calm()
			var b = falls(row.who,which)
			# From the side they come from, as far as a hand reaches.
			var from: Vector2 = b.at+b.at.direction_to(b.spot.way[-2])*.84
			healer("Mara",10)
			stand(g,from)
			step(1.0)
			var before := lessons(g)
			var t := press(g,b)
			took.append(t)
			check(b.up and b.by==["Mara"] and not Residents.PEOPLE[row.who].fallen,"%s %d: on their feet after %.1f s" % [row.who,which,t])
			check(lessons(g)>before and g.fight.events.has(Ailing.DATA.done),"%s: and it taught her something" % row.who)
			# What they say as they get up, and what they tell of it.
			check(Services.greet(g.book,row.who,context(g)).get("message","")!="","%s: they can be spoken to again" % row.who)
	took.sort()
	check(took[-1]<20,"a Healer of ten ranks can raise any of them (%.1f to %.1f s)" % [took[0],took[-1]])
	print("    raised in %.1f to %.1f s" % [took[0],took[-1]])
	# Afterwards they go about their day.
	calm()
	healer("Mara",60)
	var b = falls("pask")
	stand(g,b.at+Vector2(.84,0))
	step(1.0)
	press(g,b)
	var me: Dictionary = Residents.PEOPLE.pask
	step(3.0)
	check(me.place.distance_to(b.at)<.5,"he stands there for a moment")
	step(120.0)
	check(me.place.distance_to(b.at)>5,"and then goes back to his turnips (%.0f m)" % me.place.distance_to(b.at))

func context(g) -> Dictionary:
	return w.context(g)

# ------------------------------------------------------------ once a day each

func once():
	calm()
	var g = healer("Mara",60)
	var t = healer("Thorn",60)
	var first = falls("dunstan")
	stand(g,first.at+Vector2(.84,0))
	step(1.0)
	press(g,first)
	check(first.up and Ailing.learned(g.book,w.today()),"she has raised somebody today")
	var second = falls("pask")
	stand(g,second.at+Vector2(.84,0))
	step(1.0)
	var before := lessons(g)
	press(g,second,15.0)
	check(not second.up and lessons(g)==before,"and her hand passes over the next")
	check(g.fight.events.filter(func(line): return line==Ailing.DATA.enough.format({"who":"Pask"})).size()==1,"which she is told, once")
	check(w.people.values().all(func(one): return not second.fight.player.hands.has(one.fight.get_instance_id())),"nor does she count as a hand for anybody else")
	# So he is there for the next Healer.
	stand(t,second.at+Vector2(0,.84))
	before = lessons(t)
	press(t,second)
	check(second.up and second.by==["Thorn"] and lessons(t)>before,"so he is left for another Healer, who learns as much")
	check(g.book.errands.asked.has(Ailing.DONE),"she has still done hers")
	# The next day of the world.
	w.clock.day += 1
	for one in [g,t]:
		Needs.tidy(one.book,w.today())
	check(not Ailing.learned(g.book,w.today()) and Ailing.waits(g.book,w.today()),"the day after she may again")
	w.ailing.rests.clear()
	var third = falls("dunstan",1)
	stand(g,third.at+Vector2(.84,0))
	step(1.0)
	before = lessons(g)
	press(g,third)
	check(third.up and lessons(g)>before,"and does")
	# Their own game knows it as well, so that it offers them nothing it can't give.
	var client: RefCounted = g.book.get_script().new()
	client.bind(Encounter.new())
	client.restore_view(JSON.parse_string(JSON.stringify(g.book.view())))
	check(Ailing.learned(client,0) and not Beckon.wants(client,0),"their own game knows they have had theirs")
	check(not str(g.book.view().errands).contains(str(w.today())),"and not which day it is")
	# It lasts through leaving and coming back: it is in the record.
	var kept = JSON.parse_string(JSON.stringify(g.book.errands))
	g.book.errands = Needs.read(kept)
	check(Ailing.learned(g.book,w.today()),"nobody gets another by leaving and coming back")
	w.clock.day = 12.5
	calm()

# Two lay hands on the same one: both have raised him, and both have done theirs.
func together():
	calm()
	var g = healer("Mara",60)
	var t = healer("Thorn",60)
	var c = healer("Corin",60)
	c.book.errands.asked[Ailing.DONE] = w.today()
	var b = falls("ebba")
	stand(g,b.at+Vector2(.84,0))
	stand(t,b.at+Vector2(-.84,0))
	stand(c,b.at+Vector2(0,.84))
	step(1.0)
	var were := [lessons(g),lessons(t),lessons(c)]
	# As deep a fall as it takes the two of them to raise.
	b.fight.player.blow = g.fight.player.raise_depth*1.25
	check(b.fight.player.blow>g.fight.player.raise_depth,"deeper than one of them can reach")
	var time := 0.0
	while time<60 and not b.up:
		time += DT
		step(DT)
		w.helpers()
		for one in [g,t,c]:
			one.direction = one.fight.motion.point.direction_to(b.at)
			one.active = true
			one.fight.player.spirit = maxf(one.fight.player.spirit,1.0)
			if not b.up:
				w.offer(one)
	for one in [g,t,c]:
		one.active = false
		w.offer(one)
	check(b.up and b.by.size()==2 and "Mara" in b.by and "Thorn" in b.by,"two raise her together (%s, %.1f s)" % [b.by,time])
	check(lessons(g)>were[0] and lessons(t)>were[1],"each of them learns from it")
	check(lessons(c)==were[2],"and whoever had done theirs already doesn’t")
	check(Ailing.learned(g.book,w.today()) and Ailing.learned(t.book,w.today()),"and it was the one of today for both")
	check(w.news.any(func(one): return one.kind=="raised" and one.words.who=="Ebba" and one.words.helper in ["Mara","Thorn"]),"people talk about it by name")
	calm()

# ------------------------------------------------------------ and if nobody comes

func neighbours():
	calm()
	var g = healer("Mara",60)
	stand(g,FONT)
	for who in NAMES:
		if who!="Mara":
			w.people[who].book.profession = "Fighter"
	var b = falls("gorse")
	step(5.0)
	w.clock.day += Ailing.DATA.when.stays+.02
	b.led = "Mara"
	step(2.0)
	check(not b.up,"while a light is bringing somebody, nobody fetches her in")
	b.led = ""
	stand(g,b.at+Vector2(20,0))
	step(2.0)
	check(not b.up,"nor while somebody is looking")
	stand(g,FONT)
	step(2.0)
	check(b.up and b.by.is_empty() and not Residents.PEOPLE.gorse.fallen,"after half a day the neighbours do")
	check(Residents.PEOPLE.gorse.place.distance_to(b.at)>5,"and she is back at her wall")
	check(not w.ailing.report(w.clock.day).tell.has("gorse"),"and says nothing of it")
	w.clock.day = 12.5
	# With no Healer left who could come, sooner.
	b = falls("gorse",1)
	step(10.0)
	check(not b.up,"she lies there, for the one who waits")
	g.book.errands.asked[Ailing.DONE] = w.today()
	step(Ailing.DATA.when.alone-20,Ailing.GLANCE)
	check(not b.up,"with nobody waiting any more she does for a while,")
	step(40.0,Ailing.GLANCE)
	check(b.up,"and is then fetched in")
	calm()
	for who in NAMES:
		w.people[who].book.profession = "Healer"

# ------------------------------------------------------------ what is said of it

func sella():
	calm()
	var g = healer("Mara",60)
	var b = falls("merrit")
	g.book.visits.append("care")
	g.book.visits.append("merrit")
	var says: String = meet(g,"care").message
	check(b.row.word in says,"Sella knows whose light it is: "+says)
	check(KeyItems.wanted(g.book,w.today()).any(func(i): return i.title=="Merrit’s light" and not digits.search(i.title+i.line+i.note)),"and it is among the key items")
	check(not b.row.word in meet(g,"care").message,"she says it once")
	g.book.errands = Needs.blank()
	g.book.profession = "Fighter"
	check(not b.row.word in meet(g,"care").message,"and to a Fighter not at all")
	g.book.profession = "Healer"
	meet(g,"care")
	w.ailing.raised(b,{},w.clock.day)
	check(b.up,"somebody else was quicker")
	step(1.0)
	check(KeyItems.wanted(g.book,w.today()).filter(func(i): return "Merrit" in i.title).is_empty() and g.changed,"and then it is gone from the key items")
	# What happened, for a while, and once to everybody who asks.
	g.book.heard.clear()
	b = falls("merrit",1)
	w.ailing.raised(b,{"Mara":g.book},w.clock.day)
	var tells: String = meet(g,"merrit").message
	check(b.spot.tale in tells,"he tells how it happened: "+tells)
	check(not b.spot.tale in meet(g,"merrit").message,"once")
	var t = w.people.Thorn
	t.book.profession = "Fighter"
	t.book.visits.erase("merrit")
	t.book.heard.clear()
	check(b.spot.tale in meet(t,"merrit").message,"and to anybody, if they have never met")
	t.book.heard.clear()
	w.clock.day += Ailing.DATA.when.rests+.01
	check(not b.spot.tale in meet(t,"merrit").message,"but not for ever")
	w.clock.day = 12.5
	t.book.profession = "Healer"
	for who in ["Mara","Thorn"]:
		act(w.people[who],"bye")
	calm()

func guests():
	# A game master whom nothing can hurt learns nothing from it, and nobody falls for them.
	var b = w.people.Mara.book
	b.spared = true
	check(b.thank()==0 and not Ailing.waits(b,w.today()),"somebody who is spared is not taught by it, nor waited for")
	b.spared = false

# ------------------------------------------------------------ alone

func solo():
	calm()
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	await process_frame
	scene.clock.running = false
	scene.clock.day = 12.5
	scene.clock.hour = 12.0
	scene.folk.start(12.0)
	var b = scene.book
	scene.motion.ensure_at(FONT)
	scene.motion.point = FONT
	for i in 1200:
		scene.ailing.step(1.0,scene.clock.day,[FONT],func(): return {"you":b})
	check(scene.ailing.beds.is_empty(),"solo: for a Traveller nobody falls")
	b.profession = "Healer"
	b.stone = true
	b.worn.Hand = "stone"
	b.apply_training()
	for i in 1200:
		scene.ailing.step(1.0,scene.clock.day,[FONT],func(): return {"you":b})
	check(scene.ailing.beds.size()==1,"solo: for a Healer one does, and no more")
	var bed = scene.ailing.beds[0]
	scene.motion.ensure_at(bed.at)
	scene.motion.point = bed.at+bed.at.direction_to(bed.spot.way[-2])*.84
	for i in 60:
		scene.live(DT)
	check(scene.patients().has(bed.fight),"solo: and can be raised")
	var before: int = b.practice
	var t := 0.0
	while t<60 and not bed.up:
		t += DT
		scene.fight.player.spirit = maxf(scene.fight.player.spirit,1.0)
		scene.tend(scene.motion.point.direction_to(bed.at),true,DT)
		scene.live(DT)
	check(bed.up and b.practice-before>=40 and Ailing.learned(b,scene.today()),"solo: on their feet in %.0f seconds, and it taught them something (%d)" % [t,b.practice-before])
	for i in 2400:
		scene.ailing.step(1.0,scene.clock.day,[FONT],func(): return {"you":b})
	check(scene.ailing.beds.is_empty(),"solo: and nobody else falls today")
	bed = scene.ailing.lay(Ailing.row("ivo"),Ailing.row("ivo").falls[0],scene.clock.day)
	scene.motion.point = bed.at+Vector2(.84,0)
	for i in 60:
		scene.live(DT)
	check(bed.fight!=null and not scene.patients().has(bed.fight),"solo: or could be raised, if they did")
	scene.tend(Vector2.LEFT,true,DT)
	check(scene.fight.events.has(Ailing.DATA.enough.format({"who":"Ivo"})),"solo: which the log says")
	scene.queue_free()
	await process_frame
