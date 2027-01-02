# "Heard anything?" (0.121, hearsay.gd): who can be asked, that they tell of somewhere new and
# never of what would be the death of anybody, once a day each, what is kept of it, and that
# whoever gets there finds out what was meant, once, and is given nothing for it.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hearsay.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Hearsay = preload("res://hearsay.gd")
const Residents = preload("res://residents.gd")
const KeyItems = preload("res://key_items.gd")
const Needs = preload("res://needs.gd")
const Training = preload("res://training.gd")
const Wardrobe = preload("res://wardrobe.gd")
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
	w = World.new(Motion.new(),"user://hearsay/")
	w.clock.running = false
	w.clock.day = 8.5
	w.join("Mara",1)
	words()
	asking()
	days()
	finding()
	keeping()
	await window()
	print("Hearsay failures ",failures)
	quit(1 if failures else 0)

func act(verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(w.people.Mara,n,verb,id,key)

func meet(id: String) -> Dictionary:
	act("bye")
	var m = w.people.Mara.fight.motion
	m.ensure_at(Residents.PEOPLE[id].place)
	m.point = Residents.PEOPLE[id].place+Vector2(1.25,0)
	m.storey = 0
	return act("meet",id)

func asked(id: String) -> String:
	meet(id)
	return act("answer",id,Hearsay.ASK).get("message","")

func someone(ranks: int):
	var b = w.people.Mara.book
	b.profession = "Fighter"
	b.visits.clear()
	b.errands = Needs.blank()
	b.walks.tiles.clear()
	b.walks._at = Vector2i(1<<30,0)
	for skill in b.lessons:
		b.lessons[skill] = 0
	var skills: Array = ["Endurance","Fitness"]+Training.lessons_of("Fighter")
	for i in ranks:
		var skill: String = skills[i%skills.size()]
		if not b.lessons.has(skill):
			b.lessons[skill] = 0
		b.lessons[skill] = Training.threshold(b.level(skill)+1)
	b.practice = b.lessons.values().reduce(func(a,c): return a+c,0)
	return b

func words():
	var d: Dictionary = Hearsay.DATA
	for r in d.rumours:
		check(not digits.search(str(r.says.values())+r.title) and not "{" in str(r.says.values()),r.id+" is in words, with its places filled in")
		check(not r.says.is_empty(),r.id+" is known to somebody")
		for keeper in r.says:
			check(d.none.has(keeper) and Residents.PEOPLE.has(keeper),keeper+" keeps something")
		# Nobody is sent next door, or to where they are standing.
		var at = Residents.PEOPLE[r.who].home if r.who and Residents.PEOPLE[r.who].has("home") else Residents.PEOPLE[r.who].place if r.who else r.get("at")
		if at is Vector2:
			for keeper in r.says:
				check(at.distance_to(Residents.PEOPLE[keeper].place)>150,"%s is a walk from %s" % [r.id,keeper])
	# Whoever comes by has something to hear, whatever they are able for.
	for ranks in [0,30,120,300,600]:
		var b = someone(ranks)
		for keeper in ["host","halfway"]:
			if ranks>0 or keeper=="host":
				check(not Hearsay.next(b,keeper).is_empty(),"%s has something for somebody at %d ranks" % [keeper,ranks])

func asking():
	var b = someone(60)
	var said := meet("factor")
	check(said.offers.all(func(o): return not Hearsay.ours(o[0])),"Nib deals in barley")
	check(act("answer","factor",Hearsay.ASK).get("message","")=="","and can’t be asked")
	said = meet("host")
	check(said.offers.any(func(o): return o[0]==Hearsay.ASK and o[1]==Hearsay.DATA.question),"Orris can")
	var before: int = b.practice
	var glints: int = b.glints
	var line: String = act("answer","host",Hearsay.ASK).message
	var open := Hearsay.open(b)
	check(open.size()==1 and line==open[0][0].says.host and open[0][1]=="host","and tells of something: "+line)
	check(open[0][0].from<=60 and Hearsay.DATA.rumours.filter(func(r): return r.says.has("host") and r.from<=60).all(func(r): return r.from<=open[0][0].from),"the furthest they are able for")
	check(b.practice==before and b.glints==glints,"and that is all there is to it")
	var again := asked("host")
	check(again in Hearsay.DATA.enough and Hearsay.open(b).size()==1,"once a day: "+again)
	check(asked("halfway") not in Hearsay.DATA.enough,"somebody else has heard something else")

func days():
	var b = someone(60)
	var told := []
	for day in range(20,60):
		w.clock.day = day+.5
		Needs.tidy(b,day)
		var line := asked("host")
		if line==Hearsay.DATA.none.host:
			break
		told.append(Hearsay.open(b)[-1][0])
	check(told.size()>=5 and told.size()==Hearsay.DATA.rumours.filter(func(r): return r.says.has("host") and r.from<=60).size(),"another one each day until there are no more (%d)" % told.size())
	check(told.all(func(r): return r.from<=60),"and never of anything beyond them")
	check(told.size()==told.map(func(r): return r.id).reduce(func(seen,id): return seen+[id] if id not in seen else seen,[]).size(),"none of them twice")
	check(asked("host")==Hearsay.DATA.none.host,"after that, nothing")
	# What they know already nobody tells them.
	b = someone(60)
	for r in Hearsay.DATA.rumours:
		if r.who:
			b.visits.append(r.who)
		elif r.has("at"):
			b.walks.tread(r.at)
	w.clock.day = 70.5
	var left := Hearsay.next(b,"host")
	check(left.is_empty() or not left.who and not left.has("at"),"somebody who has been everywhere hears only talk")

func finding():
	var b = someone(200)
	var g = w.people.Mara
	var r := Hearsay.rumour("crack")
	b.visits.append("hearsay crack host")
	g.fight.motion.ensure_at(r.at)
	g.fight.motion.point = r.at+Vector2(r.near+5,0)
	w.turned_over(g)
	check(Hearsay.open(b).size()==1,"close is not there")
	g.fight.motion.point = r.at+Vector2(r.near-3,0)
	g.fight.events.clear()
	w.turned_over(g)
	check(Hearsay.open(b).is_empty() and Hearsay.heard(b,"crack"),"and there it is")
	check(g.fight.events.size()==1 and "Orris" in g.fight.events[0] and not "{" in g.fight.events[0],"which the log says, and who told them: %s" % [g.fight.events])
	w.turned_over(g)
	check(g.fight.events.size()==1,"once")
	# Somebody they were told of: it is enough to have met them.
	b.visits.append("hearsay light host")
	meet("keeper")
	g.fight.events.clear()
	w.turned_over(g)
	check(Hearsay.open(b).is_empty() and g.fight.events.size()==1,"or whoever it was about")
	# The dead look at nothing.
	b.visits.append("hearsay village nance")
	g.fight.motion.point = Hearsay.rumour("village").at
	var was: float = g.fight.player.health
	g.fight.player.health = 0
	w.turned_over(g)
	check(Hearsay.open(b).size()==1,"not while they lie there")
	g.fight.player.health = was

func keeping():
	var b = someone(200)
	for mark in ["hearsay light host","hearsay crack host","hearsay toll halfway","hearsay arch host"]:
		b.visits.append(mark)
	var shown := KeyItems.heard(b)
	check(shown.size()==Hearsay.DATA.kept and "arch" in shown[0].id and "crack" in shown[2].id,"the last few, the newest first: %s" % [shown.map(func(s): return s.id)])
	check(shown.all(func(s): return not digits.search(s.title+s.line+s.note)) and "Mab" in shown[1].line,"with who said so")
	check(KeyItems.wanted(b,w.today()).all(func(i): return not i.id.begins_with("hearsay")),"and nobody is waiting for any of it")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(b.record()))
	var again := Wardrobe.new()
	again.bind(w.people.Mara.fight)
	again.restore_record(kept)
	check(Hearsay.open(again).size()==4,"it is saved with them")
	again.restore_view(JSON.parse_string(JSON.stringify(b.view())))
	check(KeyItems.heard(again).map(func(s): return s.id)==shown.map(func(s): return s.id),"and a client sees the same")
	b.bind(w.people.Mara.fight)
	# A save with nonsense in it.
	b.visits.append_array(["hearsay","hearsay nothing host","hearsay light nobody","hearsay light host host"])
	check(Hearsay.open(b).size()==4 and KeyItems.heard(b).size()==3,"nonsense is left out")

func window():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	b.visits.append("host")
	scene.talk.begin("host",b,scene.context())
	var groups: Array = scene.talk.groups()
	var among: Array = groups.filter(func(one): return Hearsay.ASK in str(one[1]))
	check(among.size()==1 and among[0][0] not in ["Do","Decide"],"solo: it stands among the questions: %s" % [groups])
	scene.talk.hide()
	b.visits.append("hearsay font host")
	b.visits.append("hearsay village nance")
	scene.motion.point = Hearsay.rumour("village").at
	scene.weathered()
	check(Hearsay.heard(b,"village") and Hearsay.open(b).is_empty(),"solo: and is found out as well")
	scene.queue_free()
	await process_frame
