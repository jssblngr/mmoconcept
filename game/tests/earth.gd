# Going to ground (earth.gd): what it costs and for how long, what is said
# before, where one comes up and what one has on, his statues and who has
# touched them, saves, and what a client may and may not. A raise costs nothing.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/earth.gd
extends SceneTree

const World = preload("res://world.gd")
const Residents = preload("res://residents.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Content = preload("res://content.gd")
const Earth = preload("res://earth.gd")
const Protocol = preload("res://protocol.gd")
const Stars = preload("res://new_stars.gd")
const NOON := 100.5
var failures := 0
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

func fresh(ranks:=0) -> Book:
	var book := Book.new()
	book.bind(Encounter.new(Motion.new(),false))
	if ranks:
		book.lessons.Fitness = Training.threshold(ranks)
		book.practice = book.lessons.Fitness
	return book

func run():
	price()
	words()
	time()
	paying()
	statues()
	broken()
	standing()
	remarks()
	saves()
	shared()
	data()
	await alone()
	print("Earth failures ",failures)
	quit(1 if failures else 0)

func owed(book) -> float:
	return book.debt/float(maxi(40,book.next_lesson()))

func price():
	for ranks in [0,1,30,400,2000]:
		var book := fresh(ranks)
		var finished: Dictionary = book.lessons.duplicate()
		var after := {1:.5,2:1.5,3:2.4,5:3.939,10:6.626,20:9.149,40:10.0}
		for n in range(1,41):
			Earth.owe(book,NOON)
			if after.has(n):
				check(absf(owed(book)-after[n])<.06,"%d ranks, %d times: %.2f ranks owed" % [ranks,n,owed(book)])
		check(book.lessons==finished,"nothing finished is taken")
		check(book.debt<=1000000,"and it can always be saved")
	check(fresh(400).next_lesson()>fresh(30).next_lesson(),"more of you to rebuild")
	# The star goes out, and it is a first again. What is owed is still owed.
	var book := fresh(30)
	Earth.owe(book,NOON)
	Earth.owe(book,NOON+.5)
	check(Earth.times(book,NOON+1.0)==2,"while the star is up it goes on")
	var out: float = Stars.gone_at(Stars.out_at(NOON+.5,Stars.SOON[1]))/1440.0
	check(Earth.times(book,out-.01)==2 and Earth.times(book,out+.01)==0,"and counts from none when it has gone")
	var before: int = book.debt
	Earth.owe(book,out+.01)
	check(book.debt==before+roundi(.5*book.next_lesson()),"half a rank more")
	# No price at all.
	var kept: Dictionary = Earth.PRICE.duplicate()
	Earth.PRICE.most = 0.0
	book = fresh(30)
	check(Earth.owe(book,NOON)==0 and book.debt==0,"none at all, if the file says so")
	Earth.PRICE.merge(kept,true)

func words():
	var book := fresh(30)
	var said := []
	for n in 5:
		said.append(Earth.ask(book,NOON))
		Earth.owe(book,NOON)
	check(said==["He’ll want something for it, but never what you know already.","He’ll want a good deal more this time.","You’re deep in his debt already. Go to ground anyway?","You’re deep in his debt already. Go to ground anyway?","You’re deep in his debt already. Go to ground anyway?"],"said before %s" % [said])
	for key in Earth.WORDS:
		for line in Earth.WORDS[key] if Earth.WORDS[key] is Array else [Earth.WORDS[key]]:
			check(not digits.search(line) and not "depart" in line.to_lower() and not "font" in line.to_lower(),line)

func time():
	# Ten hours of play and it is over, for somebody who learns nothing at all.
	var book := fresh(400)
	for n in 30:
		Earth.owe(book,NOON)
	var most: int = book.debt
	for i in 1800:
		Earth.wear(book,1.0,false)
	check(book.debt==most,"standing about is not play")
	for i in 18000:
		Earth.wear(book,1.0,true)
	check(absf(book.debt-most*.5)<=2,"half of it after five hours")
	for i in 18000:
		Earth.wear(book,1.0,true)
	check(book.debt==0 and book.fight.events.count(Earth.WORDS.paid)==1,"none after ten, and it is said once")
	# Paid sooner by learning.
	book = fresh(30)
	Earth.owe(book,NOON)
	book.absorb(book.debt)
	Earth.wear(book,1.0,true)
	check(book.debt==0 and book.earth.due==0 and book.fight.events.count(Earth.WORDS.paid)==1,"paid by learning, and forgotten")

func paying():
	var book := fresh()
	book.collect("master","Fitness")
	book.manage("Fitness","train")
	book.absorb(40)
	Earth.owe(book,NOON)
	check(book.debt==40,"half of the next lesson (80)")
	var practice: int = book.practice
	check(book.absorb(30)==0 and book.lessons.Fitness==40 and book.practice==practice and book.debt==10,"the debt first")
	check(book.absorb(30)==20 and book.lessons.Fitness==60 and book.debt==0,"then the lesson")
	check(book.fight.events.back()==Earth.WORDS.paid,"and it is said")

func statues():
	var map = Motion.new().map
	for s in Earth.STATUES:
		var m := Motion.new()
		check(Earth.lap(s).y<s.at.y,"%s looks south, to whoever plays" % s.id)
		m.point = m.resume(Earth.lap(s))
		check(m.point.distance_to(Earth.lap(s))<1.5,"%s has room in front of him (%.1f m)" % [s.id,m.point.distance_to(Earth.lap(s))])
		for gate in map.gates:
			# Nobody may come up past a bar without having paid at it. Sinners Refuge lies
			# further east, but one walks there from Cedarhearth and never sees the bar.
			check(s.at.x<gate.at.x or s.broken or s.id=="sinners_refuge" and s.at.y>gate.at.y+5000,"%s is on this side of the gate" % s.id)
	var book := fresh()
	var far: Dictionary = Earth.STATUES[2]
	check(Earth.nearest(book,far.at).id==Earth.STATUES[0].id,"whoever has touched none comes up at the first")
	check(Earth.touch(book,far.at+Vector2(5,0),0)=="" and Earth.touch(book,far.at+Vector2(2,0),1)=="","not from afar, nor from another floor")
	check(Earth.touch(book,far.at+Vector2(2,0),0)==Earth.WORDS.touched and Earth.touch(book,far.at+Vector2(2,0),0)=="","touched once")
	check(Earth.nearest(book,far.at+Vector2(300,0)).id==far.id,"the nearest they have touched")
	check(Earth.nearest(book,Earth.STATUES[0].at).id==far.id,"which may be far off")

# What somebody says to whoever comes to them with his earth on, or after him.
func remarks():
	var book := fresh(30)
	var said := func(who): return Services.greet(book,who,{}).message
	var line := func(who): return Earth.DATA.remarks.filter(func(r): return r.who==who)[0].line
	check(said.call("hermit")==Residents.PEOPLE.hermit.hello,"clean, to Hodge")
	book.earth.mud = 20.0
	check(said.call("hermit")==line.call("hermit") and said.call("hermit")==line.call("hermit"),"muddy, as often as they come")
	check(Services.greet(fresh(30),"hermit",{}).message==Residents.PEOPLE.hermit.hello,"somebody else is clean")
	book.earth.mud = 0.0
	check(said.call("hermit")!=line.call("hermit"),"and clean again")
	for row in [["sawyer","cedarhearth"],["quay","pebblewick"]]:
		said.call(row[0])
		check(said.call(row[0])!=line.call(row[0]),"nothing about it before: "+row[0])
		book.earth.touched.append(row[1])
		if row[0]=="sawyer":
			check(said.call("quay")!=line.call("quay"),"a broken one is no use to Tarn")
		check(said.call(row[0])==line.call(row[0]),"then "+row[0]+" says it")
		check(said.call(row[0])!=line.call(row[0]),"once")
	var kept := Earth.read(JSON.parse_string(JSON.stringify(book.earth)))
	check("sawyer/broken" in kept.reminded and "quay/whole" in kept.reminded,"and that is saved")

# Each stands where the rules say, solid, with room before it to come up.
func standing():
	var motion := Motion.new()
	for s in Earth.STATUES:
		motion.ensure_at(s.at)
		check(not motion.clear_spot(s.at,0),"he stands in "+s.id)
		check(motion.clear_spot(Earth.lap(s),0),"room in front of him: "+s.id)
		check(Earth.lap(s).distance_to(s.at)<Earth.DATA.touch,"and near enough to touch him: "+s.id)

func broken():
	var book := fresh()
	var bad: Dictionary = Earth.STATUES.filter(func(s): return s.broken)[0]
	check(Earth.touch(book,bad.at,0)=="It’s cold. Nobody’s in." and Earth.touch(book,bad.at,0)=="","the broken one says so, once")
	check(Earth.nearest(book,bad.at).id==Earth.STATUES[0].id,"and gives nobody back")
	check(not Earth.known(book),"nor does it count")
	# People in town bring it up, each of them once.
	for who in Earth.DATA.reminders:
		var line: String = Earth.DATA.reminders[who]
		var said: String = Services.greet(book,who).message
		check(said.begins_with(line) and said.length()>line.length()+5,"%s says it before anything else" % who)
		check(not line in Services.greet(book,who).message,"and never again")
	check(not Services.greet(book,"loom").message.contains("shrine"),"others don't")
	var other := fresh()
	Earth.touch(other,Earth.STATUES[2].at,0)
	for who in Earth.DATA.reminders:
		check(not Earth.DATA.reminders[who] in Services.greet(other,who).message,"nor to somebody who has been to any of them")

func saves():
	var book := fresh()
	check(not book.record().has("earth"),"nothing in the save of whoever never went")
	book.file = "user://earth.json"
	book.fight.player.health = 0
	Services.depart(book)
	Earth.touch(book,Earth.STATUES[1].at,0)
	check(book.save(),"saved")
	var again := fresh()
	check(again.restore("user://earth.json") and again.earth==book.earth and again.debt==book.debt,"and there again %s %s" % [again.earth,book.earth])
	var saved = JSON.parse_string(FileAccess.get_file_as_string("user://earth.json"))
	for bad in [null,7,"x",[],{"times":-1,"until":"x","from":1e300,"due":[],"touched":"x","mud":1e200},{"touched":["nowhere",7,"tamarak","tamarak"],"due":1e12}]:
		var spoilt: Dictionary = saved.duplicate(true)
		spoilt.earth = bad
		var file := FileAccess.open("user://spoilt.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(spoilt))
		file.close()
		again = fresh()
		check(again.restore("user://spoilt.json") and again.debt==book.debt,"a spoilt one opens (%s)" % str(bad).left(20))
		check(again.earth.times>=0 and again.earth.due<=36000 and again.earth.mud<=Earth.DATA.mud and again.earth.touched.size()<=1,"and holds nothing that can't be")
	saved.erase("earth")
	again = fresh()
	again.restore_record(saved)
	check(Earth.bare(again.earth) and again.debt==book.debt,"an old one owes what it owed")

func shared():
	var w := World.new(Motion.new(),"user://earth/")
	w.habitat.only([])
	w.join("Mara",1)
	w.join("Thorn",2)
	var a = w.people.Mara
	var b = w.people.Thorn
	check(w.action(a,1,"ground","","").is_empty() and w.action(a,2,"return","","").is_empty() and a.book.debt==0,"not on one's feet")
	a.fight.player.health = 0
	a.fight.player.lain = 5
	w.step()
	var told: Dictionary = w.action(a,3,"ground","","")
	check(told=={"ground":Earth.WORDS.ask[0]} and a.fight.player.health==0 and a.book.debt==0,"asked, and nothing done")
	a.book.walks.add(preload("res://walks.gd").square(a.fight.motion.point))
	w.action(a,4,"wisp","","on")
	check(a.light!=null,"off as a light")
	check(w.action(a,5,"ground","","")==told,"and asked there too")
	var stars: int = w.weather.new_stars.lit.size()
	w.action(a,6,"return","","")
	check(a.light==null and a.fight.player.health==Earth.DATA.health and a.book.debt==20,"to ground from wherever the light was")
	check(a.fight.motion.point.distance_to(Earth.STATUES[0].at)<4,"up out of his lap")
	check(w.weather.new_stars.lit.size()==stars+1,"and a star, as ever")
	b.fight.motion.point = a.fight.motion.point+Vector2(2,0)
	w.step()
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors),{})
	check(frame[1].Mara[39] and not frame[1].Thorn[39],"muddy, for all to see")
	var clean: int = Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors).size()
	for i in int(Earth.DATA.mud+2)*60:
		w.step()
	frame = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors),{})
	check(not frame[1].Mara[39],"until it has fallen off")
	check(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors).size()==clean,"for not a byte")
	var view: Dictionary = a.book.view()
	check(not view.has("earth") and not view.has("debt"),"nobody is told what is owed")
	# A raise is free.
	b.fight.player.health = 0
	b.fight.player.blow = 5
	w.step()
	b.fight.player.health = 20
	w.step()
	check(b.book.debt==0 and Earth.bare(b.book.earth) or b.book.earth.times==0,"a raise costs nothing")
	# The statue, on foot.
	b.fight.motion.point = Earth.lap(Earth.STATUES[0])
	for i in 70:
		w.step()
	check(Earth.STATUES[0].id in b.book.earth.touched and Earth.WORDS.touched in b.fight.events,"touched by coming close")
	# Sharing pays the debt of whoever is shared with, and makes nothing.
	a.book.debt = 7
	for i in 13:
		w.step()
	w.sharing.share("Thorn","Mara")
	var kind: Dictionary = Encounter.FORMS.bristleback
	var kept: int = w.sharing.divert("Thorn",kind,40)
	check(kept==36 and a.book.debt==3,"a friend's share goes to him first (%d, %d)" % [kept,a.book.debt])

func data():
	var file = JSON.parse_string(FileAccess.get_file_as_string("res://data/earth.json"))
	check(Content.problems_in("earth",file).is_empty(),"the file is sound")
	file.words.paid = "You owe 0 now."
	file.words.ask.pop_back()
	file.statues.append(file.statues[0])
	file.price.erase("first")
	var found: Array[String] = Content.problems_in("earth",file)
	for part in ["numbers","3 lines","twice","missing"]:
		check(found.any(func(l): return part in l),"a mistake is found: "+part)
	# No page or line that a player reads says it the old way.
	for name_ in Content.FILES:
		var text := FileAccess.get_file_as_string("res://data/%s.json" % name_)
		for line in ["The font asks","font calls you home.","return to the font","came home by the font"]:
			check(not line in text,"%s: %s" % [name_,line])

func alone():
	change_scene_to_file("res://coast.tscn")
	await process_frame
	await process_frame
	var coast = current_scene
	coast.book.voyage = {}
	coast.disembark()
	coast.set_physics_process(false)
	coast.arrive(Vector2(1570,4180))
	coast.friend_here().fell()
	coast.interact()
	check(coast.drift.question=="","not in the first moment")
	for i in 100:
		coast._physics_process(1.0/60)
	check(Earth.WORDS.offer in coast.action.text,"offered (%s)" % coast.action.text)
	coast.interact()
	coast._physics_process(1.0/60)
	check(Earth.WORDS.ask[0] in coast.action.text and coast.fight.player.health<=0,"told first (%s)" % coast.action.text)
	coast.interact()
	check(coast.fight.player.health<=0,"a hasty second press does nothing")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	coast._unhandled_input(esc)
	check(coast.drift.question=="" and not coast.system.visible,"Esc: not yet")
	coast.interact()
	for i in 40:
		coast._physics_process(1.0/60)
	coast.interact()
	check(coast.fight.player.health==Earth.DATA.health and coast.motion.point.distance_to(Earth.STATUES[0].at)<4 and coast.book.debt>0,"and then it is done")
	coast._physics_process(1.0/60)
	check(coast.drift.soiled and coast.drift.home>0 and coast.drift.muddy>.9 and coast.hero.soil.size()==2 and coast.hero.fallen==0,"up through the earth, and muddy")
	# The light of mending lies over the mud, and neither hides the other.
	coast.hero.show_mending(.3)
	var parts: Array = coast.hero.Guise.Face.parts(coast.hero.skeleton)
	check(not parts.is_empty() and parts.all(func(part): return part.material_overlay in coast.hero.soil) and coast.hero.soil.all(func(skin): return skin.next_pass==coast.hero.rim),"what shines lies over the mud")
	coast.hero.show_mending(0.0)
	check(coast.hero.soil.all(func(skin): return skin.next_pass==null),"and goes, and the mud stays")
	for i in 200:
		coast._physics_process(1.0/60)
	check(coast.drift.home==0 and not coast.drift.mist.visible and coast.meadow.visible,"and the day is there again")
	coast.queue_free()
	await process_frame
