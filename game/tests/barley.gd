# The hill that used to be barley (0.119, barley.gd), and the small repairs made with it: who
# can be asked, what counts, what Corrie says and gives, what is saved and what is never sent,
# who hears of it, and the coal, the glass, Bram and the inn. And what Corrie wonders
# afterwards (0.122): the floors below, and the one at the bottom.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/barley.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Barley = preload("res://barley.gd")
const Coal = preload("res://coal.gd")
const Needs = preload("res://needs.gd")
const KeyItems = preload("res://key_items.gd")
const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
const Voices = preload("res://voices.gd")
const Amulet = preload("res://amulet.gd")
var failures := 0
var n := 0
var w: World
var digits := RegEx.create_from_string("[0-9]")
var worker: Dictionary = Encounter.FORMS.redjaw_worker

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
	var ground := Motion.new()
	var field := Vector2(1440,3930)
	ground.map.dens = [{"tile":ground.map.key_at(field),"name":"Trial","creature":"redjaw","count":1,"variant":"redjaw_worker","at":field}]
	w = World.new(ground,"user://barley/")
	w.clock.running = false
	w.join("Mara",1)
	w.join("Thorn",2)
	words()
	asking()
	counting()
	thanks()
	wages()
	below()
	bottom()
	everybody()
	saves()
	wire()
	coal()
	small()
	await solo()
	print("Barley failures ",failures)
	quit(1 if failures else 0)

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func meet(g,id: String) -> Dictionary:
	act(g,"bye")
	g.fight.motion.ensure_at(Residents.PEOPLE[id].place)
	g.fight.motion.point = Residents.PEOPLE[id].place+Vector2(1.25,0)
	g.fight.motion.storey = 0
	return act(g,"meet",id)

func keys(said: Dictionary) -> Array:
	return said.get("offers",[]).map(func(o): return o[0]).filter(func(k): return Barley.ours(k))

# A traveller of their own, at so many ranks, with no amulet.
func someone(ranks: int,role:="Fighter") -> Book:
	var g = w.people.Mara
	var b = g.book
	b.profession = role
	b.worn.erase(Amulet.NECK)
	b.early = 1
	b.focus = ""
	b.exhausted = ""
	b.materials.clear()
	b.starts.clear()
	b.reserve = 0
	b.debt = 0
	b.hill = 0
	b.spared = false
	for id in b.visits.duplicate():
		if str(id).begins_with("barley"):
			b.visits.erase(id)
	for skill in b.lessons:
		b.lessons[skill] = 0
	var skills: Array = ["Endurance","Fitness"] if role=="Traveller" else ["Endurance","Fitness"]+Training.lessons_of(role)
	for i in ranks:
		var skill: String = skills[i%skills.size()]
		if not b.lessons.has(skill):
			b.lessons[skill] = 0
		b.lessons[skill] = Training.threshold(b.level(skill)+1)
	b.practice = b.lessons.values().reduce(func(a,c): return a+c,0)
	return b

func books(b) -> bool:
	return b.lessons.values().reduce(func(a,c): return a+c,0)+b.reserve==b.practice and (not b.focus or b.reserve==0)

# ------------------------------------------------------------ what is said

func words():
	var d: Dictionary = Barley.DATA
	check(d.keeper=="holewatch" and d.many==12 and d.gossip.who=="host","Corrie, a dozen, and Orris")
	# Nobody in the village gives the thing under the hill a name, and nobody counts out loud.
	for line in [d.floors.ask,d.floors.begin,d.floors.wish,d.floors.learned,d.bottom.say,d.bottom.answer,d.bottom.learned]+d.bottom.sown+d.bottom.ale+d.floors.each.map(func(f): return f.answer)+[d.begin,d.deep,d.lower,d.thanks,d.enough,d.gossip.far,d.gossip.near,d.gossip.since]+d.after+d.fewer+d.waits.map(func(s): return s[1])+d.remarks.map(func(r): return r.line):
		check(not digits.search(line) and not "hive" in line.to_lower() and not "queen" in line.to_lower(),"gives nothing away: "+line)
	var v: Dictionary = Content.data("voices")
	for id in ["host","factor","drillmaster","bonesetter"]:
		check(v.greetings[id].any.any(func(l): return "barley" in l.to_lower() or "red ones" in l or "bites" in l),id+" grumbles")
	check(v.exchanges.any(func(e): return e.lines.any(func(l): return "whole hill" in l[1])),"Orris and Nib grumble to each other")
	check(not v.greetings.factor.any.any(func(l): return "{" in l),"with the place filled in")

func asking():
	var b := someone(10)
	var g = w.people.Mara
	check(keys(meet(g,"host"))==["barley what"],"Orris can be asked what happened")
	check(act(g,"answer","host","barley what").message==Barley.DATA.gossip.far,"somebody small is told not to go yet")
	someone(40)
	meet(g,"host")
	check(act(g,"answer","host","barley what").message==Barley.DATA.gossip.near,"somebody able is told where Corrie is")
	check(Barley.ASKED not in b.visits,"and has promised nothing")
	check(keys(meet(g,"factor")).is_empty(),"Nib only grumbles")
	check(KeyItems.wanted(b,w.today()).all(func(i): return i.id!="barley"),"nothing among the key items yet")
	check(keys(meet(g,"holewatch"))==["barley help"],"Corrie can be asked")
	check(act(g,"answer","holewatch","barley tell").get("message","")=="" and not Barley.thanked(b),"nothing to tell yet")
	check(act(g,"answer","host","barley help").get("message","")=="","and not from over there")
	var said := act(g,"answer","holewatch","barley help")
	check(said.message==Barley.DATA.begin and Barley.asked(b),"says it where one can hear")
	check(keys(said) in [[],["barley how"]],"the question is another one now: %s" % [keys(said)])
	var item: Array = KeyItems.wanted(b,w.today()).filter(func(i): return i.id=="barley")
	check(item.size()==1 and not digits.search(str([item[0].title,item[0].line,item[0].note])) and "Corrie" in item[0].line,"and stands among the key items in words: %s" % [item])
	# Whoever the ones by the door teach nothing is sent lower down.
	someone(320)
	check(Barley.past_the_door(b) and b.gain_for(Encounter.FORMS.redjaw_guard)>0,"at so many ranks the door is over, and not what is below")
	meet(g,"holewatch")
	check(act(g,"answer","holewatch","barley help").message==Barley.DATA.deep,"lower down, then")
	meet(g,"holewatch")
	check(act(g,"answer","holewatch","barley how").message==Barley.DATA.waits[0][1]+" "+Barley.DATA.lower,"and again when asked how it goes")

# ------------------------------------------------------------ what counts

func counting():
	var b := someone(50)
	b.learn(Encounter.FORMS.bristleback)
	b.learn(Encounter.FORMS.rat)
	check(b.hill==0,"only red ones")
	b.learn(worker,0)
	check(b.hill==0,"not one that others did for them, and that taught nothing")
	b.learn(worker)
	b.learn(Encounter.FORMS.redjaw_forager)
	check(b.hill==2,"any of them, whether or not anybody asked")
	b.spared = true
	b.learn(worker)
	b.spared = false
	check(b.hill==2,"not for a game master whom nothing can hurt")
	someone(320)
	b.learn(worker)
	check(b.hill==0,"nor one that teaches them nothing")
	someone(50)
	var heard := []
	for i in 12:
		var said := ""
		for step in Barley.DATA.waits:
			if b.hill>=step[0]:
				said = step[1]
		if said not in heard:
			heard.append(said)
		b.learn(worker)
	check(heard.size()==Barley.DATA.waits.size(),"every line has its time")
	check(b.hill==12 and Barley.enough(b),"a dozen")
	b.learn(worker)
	check(b.hill==12,"and no more than that")
	# In the world, through a real fall with two of them at it.
	someone(50)
	var g = w.people.Mara
	var t = w.people.Thorn
	t.book.hill = 0
	for one in [g,t]:
		one.fight.motion.ensure_at(Vector2(1440,3930))
		one.fight.motion.point = Vector2(1440,3930)
		one.fight.motion.storey = 0
	var s = w.habitat.at_den("Trial")
	s.point = Vector2(1441,3930)
	s.efforts = {"Mara":10.0,"Thorn":10.0}
	s.contributors = {"Mara":w.tick,"Thorn":w.tick}
	var before: int = w.hill.so_far(w.today())
	w.award(s,g)
	check(b.hill==1 and t.book.hill==1,"it counts for both who fought (%d, %d)" % [b.hill,t.book.hill])
	check(w.hill.so_far(w.today())==before+1,"and once for the day")

# ------------------------------------------------------------ and what comes of it

func thanks():
	var b := someone(50)
	var g = w.people.Mara
	for i in 12:
		b.learn(worker)
	check(keys(meet(g,"holewatch"))==["barley tell"],"done before anybody asked, it can be told at once")
	var before: int = b.practice
	var due: int = maxi(40,b.next_lesson())
	var glints: int = b.glints
	var said := act(g,"answer","holewatch","barley tell")
	check(said.message==Barley.DATA.thanks and Barley.thanked(b) and not Barley.asked(b),"thanked")
	check(b.practice==before+due and b.glints==glints and books(b),"with one lesson’s worth, and no glints (%d of %d)" % [b.practice-before,due])
	check(act(g,"answer","holewatch","barley tell").get("message","")=="" and b.practice==before+due,"once")
	check(keys(meet(g,"holewatch"))==["barley below"],"and Corrie has begun to wonder about the rest")
	check(w.news.any(func(one): return one.kind=="field" and one.words.who=="Mara"),"people hear of it")
	check(Content.data("voices").news.has("field"),"and have words for it")
	check(KeyItems.wanted(b,w.today()).all(func(i): return i.id!="barley"),"it is off the key items")
	meet(g,"host")
	check(act(g,"answer","host","barley what").message==Barley.DATA.gossip.since,"Orris has heard")
	b.visits.append_array(["factor","drillmaster","bonesetter"].filter(func(id): return id not in b.visits))
	for r in Barley.DATA.remarks:
		b.visits.erase(Barley.SAID+r.who)
		if r.who not in b.visits:
			b.visits.append(r.who)
		var first: String = Services.greet(b,r.who,w.context(g)).message
		check(first==r.line,r.who+" says something about it: "+first)
		check(Services.greet(b,r.who,w.context(g)).message!=r.line,"once")
	b.hill = 0
	b.learn(worker)
	check(b.hill==0,"nothing more is counted")

# What their next lesson takes, whatever state their lessons are in.
func wages():
	for ranks in [0,3,40,120]:
		for state in ["reserve","set","nearly over","over","amulet","owing"]:
			var b := someone(ranks)
			if state in ["set","nearly over","over"]:
				var skill := "Fitness" if Training.remaining("Fitness",b.lessons)!=0 else "Endurance"
				b.collect(Training.teacher(b.profession,skill),skill)
				check(b.manage(skill,"train") and b.focus==skill,"a set of lessons, %s" % skill)
				if state!="set":
					b.study(Training.threshold(b.lesson_end(skill))-b.lessons[skill]-(7 if state=="nearly over" else 0))
					check((b.exhausted!="")==(state=="over"),"which is "+state)
			if state=="amulet":
				b.worn[Amulet.NECK] = Amulet.ITEM
				b.early = 25
			if state=="owing":
				b.debt = 30
			check(books(b),"the sums agree before, %d %s" % [ranks,state])
			var before: int = b.practice
			var due: int = maxi(Book.LEAST_THANKS,b.next_lesson())
			var got: int = b.thank()
			var label := "%d ranks, %s: %d of %d" % [ranks,state,b.practice-before,due]
			check(got==b.practice-before,label)
			check(b.practice-before==(maxi(0,due-30) if state=="owing" else due),"exactly that, "+label)
			check(books(b),"and the sums agree, "+label)
			b.worn.erase(Amulet.NECK)
			b.early = 1

# Somewhere on a floor of it, as its region says.
func inside(region: String) -> Vector2:
	var map = w.habitat.motion.map
	var side: float = w.people.Mara.book.walks.SIDE
	for key: Vector2i in map.tile_keys:
		if key.x*192<Barley.UNDER:
			continue
		for y in 6:
			for x in 6:
				var at := Vector2(key)*192+Vector2(x+.5,y+.5)*side
				if map.region_at(at)==region:
					return at
	return Vector2.INF

func below():
	var b := someone(50)
	var g = w.people.Mara
	b.walks.tiles.clear()
	var floors: Dictionary = Barley.DATA.floors
	check(Barley.to_tell(b).is_empty() and Barley.stood(b).is_empty(),"nobody has been anywhere")
	check("barley below" not in keys(meet(g,"holewatch")),"and isn’t asked about it before the thanks")
	# Somebody who crept in and out again, and has killed nothing.
	var first: Dictionary = floors.each[0]
	for f in floors.each:
		check(inside(f.region).is_finite(),"there is a floor called "+f.region)
	b.walks.tread(inside(first.region))
	check(Barley.stood(b)==[first.region],"where they have walked is where they have been: %s" % [Barley.stood(b)])
	check("barley floor "+first.id in keys(meet(g,"holewatch")),"whoever has been in can say what it is like, whatever they did there")
	var before: int = b.practice
	var due: int = maxi(Book.LEAST_THANKS,b.next_lesson())
	var glints: int = b.glints
	var said := act(g,"answer","holewatch","barley floor "+first.id)
	check(said.message==first.answer and b.practice==before+due and b.glints==glints and books(b),"one lesson’s worth for it (%d of %d)" % [b.practice-before,due])
	check(act(g,"answer","holewatch","barley floor "+first.id).get("message","")=="" and b.practice==before+due,"once")
	check(act(g,"answer","holewatch","barley floor "+floors.each[3].id).get("message","")=="" and b.practice==before+due,"and not for one they have not seen")
	check(not Barley.curious(b) and KeyItems.wanted(b,w.today()).all(func(i): return i.id!="floors"),"nothing among the key items until Corrie asks")
	b.visits.append(Barley.THANKED)
	check(keys(meet(g,"holewatch"))==["barley below"],"Corrie wonders about the rest")
	check(act(g,"answer","holewatch","barley below").message==floors.begin and Barley.curious(b),"and says so")
	var item: Array = KeyItems.wanted(b,w.today()).filter(func(i): return i.id=="floors")
	check(item.size()==1 and not digits.search(str([item[0].title,item[0].line,item[0].note])),"which stands among the key items, in words: %s" % [item])
	check("barley below" not in keys(meet(g,"holewatch")),"and is not asked again")
	for f in floors.each.slice(1):
		b.walks.tread(inside(f.region))
	for f in floors.each.slice(1):
		check(keys(meet(g,"holewatch"))==["barley floor "+f.id],"the next one down: "+f.id)
		act(g,"answer","holewatch","barley floor "+f.id)
	check(Barley.all_told(b) and keys(meet(g,"holewatch")).is_empty() and not Barley.curious(b),"and then Corrie knows all of it")
	# It is all in what was saved already.
	var again = w.people.Thorn.book
	again.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	check(Barley.all_told(again) and Barley.stood(again).size()==4,"and read back")
	b.walks.tiles.clear()

func bottom():
	var b := someone(50)
	var g = w.people.Mara
	var t = w.people.Thorn
	var d: Dictionary = Barley.DATA.bottom
	var queen: Dictionary = Encounter.FORMS[d.kind]
	check(not Barley.slew(b,worker) and Barley.SLEW not in b.visits,"any of them won’t do")
	for id in t.book.visits.duplicate():
		if str(id).begins_with("barley"):
			t.book.visits.erase(id)
	# In the world, through a real fall: one who struck it, one who looked on.
	for one in [g,t]:
		one.fight.motion.ensure_at(Vector2(1440,3930))
		one.fight.motion.point = Vector2(1440,3930)
		one.fight.motion.storey = 0
	var s = w.habitat.at_den("Trial")
	var was: Dictionary = s.definition
	s.definition = queen
	s.point = Vector2(1441,3930)
	s.efforts = {"Mara":10.0}
	s.contributors = {"Mara":w.tick}
	w.award(s,g)
	check(Barley.SLEW in b.visits and Barley.SLEW not in t.book.visits,"whoever had a part in it, and nobody who watched")
	s.efforts = {"Thorn":10.0}
	s.contributors = {"Thorn":w.tick}
	w.award(s,t)
	check(Barley.SLEW in t.book.visits,"and the next time it is the others’ turn")
	s.health = 0
	w.habitat.waken([])
	check(s in w.habitat.roster.list,"the dead are kept in mind with nobody near")
	g.speaker = "host"
	check(w.context(g).gone,"the world knows that she is gone")
	g.speaker = "factor"
	check(not w.context(g).gone,"and looks only for those who would say so")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	check(Barley.hail(b,"holewatch",{"gone":true},rng) in d.sown and Barley.hail(b,"host",{"gone":true},rng) in d.ale,"Corrie has sown, and the ale is better, whoever is asking")
	check("barley bottom" in keys(meet(g,"holewatch")),"they can say that they did it")
	var before: int = b.practice
	var due := 0
	# What three in a row come to, as the lessons go on.
	var twin = w.people.Thorn.book
	twin.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	for i in d.thanks:
		due += twin.thank()
	check(act(g,"answer","holewatch","barley bottom").message==d.answer and b.practice==before+due and due>0 and books(b),"three lessons’ worth (%d of %d)" % [b.practice-before,due])
	check(act(g,"answer","holewatch","barley bottom").get("message","")=="" and b.practice==before+due,"once")
	check(w.news.any(func(one): return one.kind=="bottom" and one.words.who=="Mara") and Content.data("voices").news.has("bottom"),"and people hear of it")
	check(not Barley.slew(b,queen),"the next time she falls is nothing new")
	# Whoever was there before anybody asked about it: the server had that written down for
	# something else.
	check(Barley.STOOD==preload("res://server/lucid.gd").DEED,"by the same name as there")
	b.visits.erase(Barley.SLEW)
	b.visits.erase(Barley.TOLD)
	check(not "barley bottom" in keys(meet(g,"holewatch")),"somebody who wasn’t there has nothing to tell")
	b.visits.append(Barley.STOOD+d.kind)
	check("barley bottom" in keys(meet(g,"holewatch")) and act(g,"answer","holewatch","barley bottom").message==d.answer,"and whoever was there in an older version has")
	check(not "barley bottom" in keys(meet(g,"holewatch")),"once as well")
	s.definition = was
	s.health = 10.0

func everybody():
	var b := someone(50)
	var g = w.people.Mara
	var day: int = w.today()
	var toll := Barley.Toll.new()
	for i in 7:
		toll.fell(worker,day)
	toll.fell(Encounter.FORMS.rat,day)
	check(toll.so_far(day)==7 and toll.so_far(day+1)==0,"so many today, and none tomorrow")
	toll.fell(worker,day+1)
	check(toll.so_far(day+1)==1,"a new day starts again")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	check(Barley.hail(b,"holewatch",{"fewer":7},rng)=="" and Barley.hail(b,"host",{"fewer":20},rng)=="","an ordinary day, or an ordinary person")
	check(Barley.hail(b,"holewatch",{"fewer":8},rng) in Barley.DATA.fewer,"Corrie notices a busy one, whoever it was")
	b.visits.append(Barley.THANKED)
	var heard := {}
	for i in 60:
		heard[Barley.hail(b,"holewatch",{"fewer":0},rng)] = true
	check(heard.has("") and heard.keys().any(func(l): return l in Barley.DATA.after),"and remembers, now and then")
	check(w.context(g).has("fewer"),"the world says how busy it was")

# ------------------------------------------------------------ records

func saves():
	var b := someone(50)
	check(not b.record().has("hill"),"nothing is kept of nothing")
	b.hill = 5
	b.visits.append(Barley.ASKED)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(b.record()))
	check(kept.hill==5.0,"how many is kept")
	var again = w.people.Thorn.book
	again.restore_record(kept)
	check(again.hill==5 and Barley.asked(again),"and read back")
	for spoiled in [[-3,0],[1e12,12],["x",0],[null,0],[{},0],[NAN,0],[INF,0]]:
		kept.hill = spoiled[0]
		again.restore_record(kept)
		check(again.hill==spoiled[1],"spoiled: %s" % [spoiled])
	kept.erase("hill")
	again.restore_record(kept)
	check(again.hill==0,"an older save has none")

func wire():
	var b := someone(50)
	b.hill = 5
	var out: Dictionary = b.view()
	check(not out.has("hill") and not "hill" in out.keys(),"a client is never told how many")

# ------------------------------------------------------------ the small repairs

func coal():
	# Whoever helps first and asks Sella later loses none of it.
	var g = w.people.Mara
	for day in range(3,33):
		var b := someone(3,"Traveller")
		b.coal = Coal.NONE
		b.errands = Needs.blank()
		var people: Array = Needs.today(day).keys()
		for id in people.slice(0,5):
			b.errands.helped[id] = day
		var told := Coal.ask_sella(b,day)
		check(b.coal==Coal.enough()-1 and told.message==Coal.DATA.sella.knows and Coal.DATA.coal[4].feels in told.log,"five helped, and one to go (day %d: %d)" % [day,b.coal])
		check(not Coal.awake(b),"it still has to be seen to wake")
		b.errands.helped[people[5]] = day
		Coal.warm(b)
		check(Coal.awake(b),"and that does it, the same day")
	var all := someone(3,"Traveller")
	all.coal = Coal.NONE
	all.errands = Needs.blank()
	for id in Needs.today(5).keys()+[Needs.DATA.quiet.resident]:
		all.errands.helped[id] = 5
	check(Coal.ask_sella(all,5).message==Coal.DATA.sella.ready and Coal.awake(all),"nobody left to help: it is awake")
	all.coal = Coal.NONE
	all.errands = Needs.blank()
	all.errands.helped[Needs.today(4).keys()[0]] = 4
	check(Coal.ask_sella(all,5).message==Coal.DATA.sella.gives and all.coal==0,"yesterday’s don’t count")
	all.coal = Coal.NONE
	# How long until the glass has Sun again, in words.
	var said := {}
	for i in 120:
		var hour := fposmod(19.5+i*.1,24.0)
		if hour<19.5 and hour>=7.0:
			continue
		said[Coal.till_morning(hour)] = true
	check(said.size()>=4 and not said.keys().any(func(s): return digits.search(s)),"the keeper says how long, in words: %s" % [said.keys()])
	check(Coal.till_morning(6.9)==Coal.DATA.keeper.wait[0][1] and Coal.till_morning(19.6)==Coal.DATA.keeper.wait[-1][1],"short before morning, long in the evening")
	all.coal = Coal.enough()
	var night: String = Coal.ask_keeper(all,"glass","night",5.0).message
	check(not "{" in night and night.contains(Coal.till_morning(5.0)),"and it is in the line: "+night)
	all.coal = Coal.NONE

func small():
	check(JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json")).places.kilnside=="the Copper Kettle","the Copper Kettle")
	for file in DirAccess.get_files_at("res://data"):
		check(not "Salt and Lantern" in FileAccess.get_file_as_string("res://data/"+file),"and nobody calls it anything else, "+file)
	# Bram says it when one rat would do.
	var b := someone(0,"Traveller")
	b.visits.append("master")
	b.reserve = 24
	b.practice = 24
	check(not Services.one_short(b),"two short is not one short")
	b.reserve = 36
	b.practice = 36
	check(Services.one_short(b) and Content.hint("bram_close") in Services.greet(b,"master").message,"Bram says how close they are")
	b.reserve = 48
	b.practice = 48
	check(not Services.one_short(b) or b.practice<40,"and not once they have it")
	check("Nib" in str(Content.data("gates")) and not "Orris buys" in str(Content.data("gates")),"the toll sends them to who buys pelts")

# ------------------------------------------------------------ alone

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	b.hill = 0
	b.visits.append("holewatch")
	for i in 12:
		scene.reward(worker,scene.motion.point)
	check(b.hill==12 and scene.context().fewer==12,"solo: it counts as well")
	check(Services.greet(b,"holewatch",scene.context()).offers.any(func(o): return o[0]=="barley tell"),"and can be told")
	scene.talk.begin("holewatch",b,scene.context())
	var groups: Array = scene.talk.groups()
	var among: Array = groups.filter(func(one): return "barley tell" in str(one[1]))
	check(among.size()==1 and among[0][0] not in ["Do","Decide"],"the window has it among the questions: %s" % [groups])
	scene.talk.hide()
	scene.queue_free()
	await process_frame
