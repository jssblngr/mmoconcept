# The chart in the ledger (lean.gd, chart.gd). A trial in solo play. SPOILERS.
# Where the marker goes and what never moves it, what people say to whoever leans,
# classes found by asking, that a server takes no notice of any of it, what must
# not be given away, and saves.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/leaning.gd
extends "res://tests/ember.gd"

const Lean = preload("res://lean.gd")
const Chart = preload("res://chart.gd")
const Training = preload("res://training.gd")
const Content = preload("res://content.gd")
const Services = preload("res://services.gd")
const EVEN := ["Force","Aim","Footwork","Dodge","Poise"]

func run():
	places()
	marker()
	people()
	secrets()
	mistakes()
	server()
	await solo()
	print("Leaning failures ",failures)
	quit(1 if failures else 0)

func of(ranks: Dictionary) -> Dictionary:
	var out := {}
	for skill in ranks:
		out[skill] = Training.threshold(ranks[skill])
	return out

func even(total: int) -> Dictionary:
	var out := {}
	for skill in EVEN:
		out[skill] = total/EVEN.size()
	return of(out)

# How far out, 0 in the middle and 1 in a corner.
func out(at: Vector3) -> float:
	return (maxf(at.x,maxf(at.y,at.z))-1/3.0)*1.5

func places():
	for skill in Training.PLACES:
		var at: Vector3 = Training.PLACES[skill]
		check(absf(at.x+at.y+at.z-1)<.011 and minf(at.x,minf(at.y,at.z))>=0,"%s stands on the chart" % skill)
	for skill in ["Fitness","Renewal","Endurance","Pathfinding","Tidewalking"]:
		check(not Training.PLACES.has(skill) and Lean.place(skill)==Lean.MIDDLE,"%s belongs to everybody" % skill)
	# Far out is not the same as advanced: Ena's first lesson is as pure as Hesk's.
	for skill in ["Kindling","Mending","Stewardship","Raising"]:
		check(Lean.place(skill)==Vector3(0,1,0),"%s is healing and nothing else" % skill)
	for skill in ["Force","Vanguard","Fury"]:
		check(Lean.place(skill)==Vector3(1,0,0),"%s is fighting and nothing else" % skill)

func marker():
	check(Lean.spot({}).is_equal_approx(Lean.MIDDLE),"everybody begins in the middle")
	check(Lean.stand({"Endurance":0})==Lean.DATA.stand.new,"and is told so")
	check(Lean.spot(of({"Fitness":7,"Endurance":40,"Renewal":30,"Pathfinding":5})).is_equal_approx(Lean.MIDDLE),"what everybody learns leads nowhere")
	var before := 0.0
	for total in [10,30,60,100,300,1000]:
		var far := out(Lean.exact(even(total)))
		check(far>before,"further out at %d ranks (%.2f)" % [total,far])
		before = far
	check(out(Lean.exact(even(10)))<.05,"two lessons throw nobody into a corner")
	var fighter := out(Lean.exact(even(100)))
	check(fighter>.4 and fighter<.6,"a Fighter of a hundred ranks is about half way (%.2f)" % fighter)
	var with := even(100)
	with.merge(of({"Endurance":60,"Fitness":7}))
	check(Lean.exact(with).is_equal_approx(Lean.exact(even(100))),"training Health is no way back")
	# On a few steps only, and never off the chart.
	var seen := {}
	for i in 400:
		var held := {}
		for skill in Training.PLACES:
			held[skill] = chance_xp(i,skill)
		var at := Lean.spot(held)
		seen[at.snappedf(.0001)] = true
		check(absf(at.x+at.y+at.z-1)<.001 and minf(at.x,minf(at.y,at.z))>=0,"on the chart")
		check(at.distance_to(Lean.exact(held))<.045,"on the nearest one")
	check(seen.size()<200,"on one of a few steps (%d)" % seen.size())
	# Whoever learns only from Ena and Tovin, or only fights, never seems to be
	# drawn to the moon.
	for ranks in range(1,90):
		var heals := Lean.spot(of({"Kindling":ranks,"Mending":ranks,"Stewardship":ranks/2}))
		check(heals.z<=heals.x+.001 and heals.z<=1/3.0+.001,"a healer’s way runs to the Sun (%d)" % ranks)
		var fights := Lean.spot(even(ranks*5))
		check(fights.z<=fights.y+.001 and fights.z<=1/3.0+.001,"and a Fighter’s to the Earth (%d)" % ranks)
	check(Lean.way(Lean.spot(of({"Force":40})))==["Earth",1],"far out to the Earth")
	check(Lean.way(Lean.spot(of({"Kindling":40})))==["Sun",1],"and to the Sun")
	check(Lean.way(Lean.spot(of({"Watch":40,"Tending":40})))==["between",0],"and between them")
	for id in Lean.DATA.classes:
		var art: String = preload("res://vellum.gd").PICTURES.get(Lean.DATA.classes[id].picture,"")
		check(art!="" and ["light","lantern","torch","crescent","pearl"].all(func(word): return word not in art),"a picture for %s that gives nothing away" % id)
		for other in Lean.DATA.classes:
			if other!=id:
				check(Chart.at(Lean.DATA.classes[id].spot).distance_to(Chart.at(Lean.DATA.classes[other].spot))>Chart.BADGE*2,"%s and %s side by side" % [id,other])

func chance_xp(i: int,skill: String) -> int:
	var h := absi(hash([i,skill]))
	return Training.threshold(h%60) if h%3==0 else 0

func book(role: String,held: Dictionary):
	var b := Book.new()
	b.bind(Encounter.new())
	b.profession = role
	b.lessons.merge(held,true)
	b.practice = held.values().reduce(func(a,x): return a+x,0)
	return b

func people():
	var b = book("Fighter",of({"Force":40}))
	check(Lean.known(b)==["traveller","fighter"],"you know what you are")
	check(Lean.notice(b,"captain")==Lean.DATA.pure.captain.Earth[1],"Orla has noticed")
	check(Lean.notice(b,"captain")=="","and says it once")
	check(Lean.notice(b,"hospice")==Lean.DATA.pure.hospice.Earth[1],"so has Tovin")
	check(Lean.notice(b,"master")=="","Bram hasn’t")
	check(Lean.notice(book("Traveller",{}),"captain")=="","there is nothing to say to a newcomer")
	for id in Lean.DATA.classes:
		var about: Dictionary = Lean.DATA.classes[id]
		if not about.teller:
			continue
		var told: String = about.tells if about.tells else Residents.PEOPLE[about.teller].topics[about.asks]
		check(told!="","%s is told about" % id)
		if about.tells:
			check(Lean.question(about.teller)==about.asks and Lean.answer(about.teller,about.asks)==told,"by asking "+about.teller)
			check(about.asks not in Residents.PEOPLE[about.teller].topics,"which nobody could before")
		var one = book("Traveller",{})
		var line := Lean.learn(one,about.teller,about.asks)
		check(about.name in line and Lean.knows(one,id),"%s is on the chart then" % id)
		check(Lean.learn(one,about.teller,about.asks)=="","and the log says so once")
		check(Lean.known(one).size()==2,"nothing else is")

# What nobody may learn from this page.
func secrets():
	var words := JSON.stringify([Lean.DATA.stand,Lean.DATA.pure,Lean.DATA.found,Lean.DATA.ask,Lean.DATA.classes.values().map(func(k): return [k.name,k.asks,k.tells,k.note])])
	words = words.replace('"Moon"','')
	for word in ["Moon","moon","cholar","Pip","Seren","pool","night","lagoon","egg","rock","amp","antern","ighthouse","lass ","hrine","Cobb","Requited","nights"]:
		check(word not in words,'nothing says "%s"' % word)
	check(not digits.search(words.replace("\\u","")),"no numbers")
	for id in ["moonwright","tidekeeper"]:
		check(not Lean.DATA.people.has(id) and not Lean.DATA.pure.has(id) and Lean.question(id)=="",id+" is no different")
	check(Lean.DATA.classes.values().all(func(k): return k.spot.z<.34),"no class stands in the fog")
	# The fog thins with every lesson from Pip, for nothing else, and never goes.
	check(Lean.clear(book("Traveller",{}))==0 and Lean.clear(book("Healer",of({"Kindling":90,"Wellspring":60})))==0,"nobody else’s fog thins")
	var before := 0.0
	for ranks in [1,2,3,6,10,30,300]:
		var thin := Lean.clear(book("Healer",of({"Moonlight":ranks})))
		check(thin>before and thin<=Lean.DATA.fog.most and thin<.9,"a little thinner after %d (%.2f)" % [ranks,thin])
		before = thin
	check(Lean.clear(book("Healer",of({"Moonlight":1})))<.1,"by very little at first")
	Lean.Moonlight.lent = true
	check(is_equal_approx(Lean.clear(book("Traveller",{})),Lean.clear(book("Traveller",of({"Moonlight":Lean.Moonlight.OWN.from})))),"and for a light that is lent")
	Lean.Moonlight.lent = false
	var b = book("Traveller",{})
	b.visits.append(Lean.MARK+"nobody")
	check(Lean.known(b)==["traveller"],"a mark nobody knows is no class")

func mistakes():
	var teachers: Dictionary = Content.raw("teachers",{})
	var classes: Dictionary = Content.raw("classes",{})
	var broken := func(file: String,source: Dictionary,change: Callable) -> String:
		var copy: Dictionary = source.duplicate(true)
		change.call(copy)
		return "\n".join(Content.problems_in(file,copy))
	check(broken.call("teachers",teachers,func(d): pass)=="" and broken.call("classes",classes,func(d): pass)=="","the files are well")
	check('"Force" is missing' in broken.call("teachers",teachers,func(d): d.places.erase("Force")),"a lesson without a place")
	check("add up to 1" in broken.call("teachers",teachers,func(d): d.places.Force = [1,1,0]),"shares that don’t add up")
	check('nobody teaches "Forse"' in broken.call("teachers",teachers,func(d): d.places.Forse = []),"a lesson nobody teaches")
	check("is a secret" in broken.call("classes",classes,func(d): d.people.moonwright = "healer"),"a secret kept")
	check("already answer" in broken.call("classes",classes,func(d): d.classes.fighter.tells = "No."),"two answers to one question")
	check("should not show numbers" in broken.call("classes",classes,func(d): d.stand.new = "You are 0 out."),"numbers")
	check("somebody has to tell" in broken.call("classes",classes,func(d): d.open = []),"a class nobody could find")

# Shared play knows nothing of it, whatever a client asks.
func server():
	w = World.new(Motion.new(),"user://leaning/")
	w.habitat.only([])
	w.clock.running = false
	w.weather.start(w.clock,["weather=clear"])
	w.join("Mara",1)
	var g = w.people.Mara
	g.book.profession = "Fighter"
	g.book.lessons.merge(of({"Force":40,"Aim":10}),true)
	g.book.practice = 90000
	check(not w.context(g).has("chart"),"a server has no chart")
	for id in Lean.DATA.classes:
		var about: Dictionary = Lean.DATA.classes[id]
		if about.teller:
			meet(g,about.teller)
			var said := act(g,"answer",about.teller,about.asks)
			check(about.tells=="" or said.get("message","")!=about.tells,"nobody answers for "+id)
	check(not g.book.visits.any(func(v): return v.begins_with(Lean.MARK)),"and nothing is written down")
	var pure := []
	for id in Lean.DATA.pure:
		for lines in Lean.DATA.pure[id].values():
			pure.append_array(lines if lines is Array else [lines])
	for i in 30:
		for id in Lean.DATA.pure:
			var said: String = meet(g,id).message
			check(pure.all(func(line): return line not in said),"nor does anybody remark on it")
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(JSON.parse_string(JSON.stringify(g.book.view())))
	check(client.viewing and not Lean.here(client),"their client shows no chart")

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.running = false
	var b = scene.book
	var go := func(id: String):
		scene.talk.hide()
		var at: Vector2 = Residents.PEOPLE[id].place+Vector2(1.25,0)
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = 0
		scene.converse(id)
	var rows := func(): return scene.talk.groups().map(func(group): return group[1]).reduce(func(a,x): return a+x,[])
	check(scene.context().chart and Lean.here(b),"solo: there is a chart")
	b.profession = "Fighter"
	b.lessons.merge(of({"Fitness":7,"Force":30,"Aim":12}),true)
	b.practice = b.lessons.values().reduce(func(a,x): return a+x,0)
	b.apply_training()
	go.call("drillmaster")
	var asks: String = Lean.DATA.classes.anchor.asks
	check(rows.call().any(func(r): return r.key==asks),"solo: Hale can be asked")
	check(Lean.stands_for(b,"drillmaster")=="","and isn’t called anything yet")
	check(scene.panel.chart.find(Chart.at(Lean.DATA.classes.anchor.spot))=="","nor is anything on the chart")
	scene.respond(asks)
	check(scene.talk.message==Lean.DATA.classes.anchor.tells and Lean.stands_for(b,"drillmaster")=="anchor","solo: he says what he is")
	check(scene.panel.chart.find(Chart.at(Lean.DATA.classes.anchor.spot))=="anchor","and it is on the chart")
	check(rows.call().filter(func(r): return scene.talk.leans(r)).size()==1,"a small chart beside his lesson")
	go.call("master")
	check(rows.call().filter(func(r): return r.kind=="lesson" and not scene.talk.leans(r)).map(func(r): return r.key)==["hilt"],"but none beside the hilt")
	# Whoever won’t teach yet won’t say what they are either.
	go.call("ringkeeper")
	check(scene.talk.curious=="" and not Services.allowed(b,"ringkeeper",scene.context()),"solo: Oda says nothing to one alone")
	scene.respond(Lean.DATA.classes.beacon.asks)
	check(not Lean.knows(b,"beacon"),"even when asked")
	go.call("captain")
	go.call("captain")
	check(scene.talk.message in Lean.DATA.pure.captain.Earth or b.heard.has("captain/lean"),"solo: Orla has noticed")
	# Both leaves of the ledger.
	scene.talk.hide()
	scene.panel.open("ledger")
	check(not scene.panel.chart.visible,"solo: the ledger opens at the training")
	scene.panel.act(["chart","leaf"])
	check(scene.panel.chart.visible and scene.panel.leaning,"solo: and turns to the chart")
	scene.panel.open("satchel")
	check(not scene.panel.chart.visible,"which stays in the ledger")
	scene.panel.open("ledger")
	check(scene.panel.chart.visible,"where it was left")
	b.viewing = true
	scene.panel.settle()
	check(not scene.panel.chart.visible,"and never in shared play")
	b.viewing = false
	# Kept, and read again: the marks are ones any save of this version may hold.
	b.file = "user://leaning.json"
	check(b.save() and FileAccess.file_exists(b.file),"solo: saved")
	var again := Book.new()
	again.bind(Encounter.new())
	check(again.restore(b.file) and not again.fresh,"solo: and opens again")
	check(Lean.knows(again,"anchor") and not Lean.knows(again,"mauler"),"what they were told is kept")
	check(Lean.spot(again.lessons).is_equal_approx(Lean.spot(b.lessons)),"and where they stand")
