# The peoples (0.82, peoples.json, training.gd birth). What somebody is born with
# and what it never touches, a blow with nothing behind it, the gangway in solo
# play and on a server, saves from before, and Tarn's one more crossing.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/born.gd
# How the seven fare is measured by tests/peoples.gd, which passes no judgement.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Training = preload("res://training.gd")
const Content = preload("res://content.gd")
const DT := World.DT
# What the game itself makes of training, and a birth lies on top of.
const NUMBERS := ["vitality","capacity","recovery","swing_cost","shot_cost","precision","hand","miss","quick","dodge","bonus_hit","feeble","regen","spirit_max","spirit_rate","ally_rate","ally_cost","self_speed","self_rate","self_cost","ember","raise_depth"]
var failures := 0
var w: World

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
	w = World.new(Motion.new(),"user://born/")
	w.habitat.only([])
	w.clock.running = false
	table()
	nobody()
	untouched()
	nothing_behind_it()
	gangway()
	saves()
	crossing()
	await solo()
	print("Born failures ",failures)
	quit(1 if failures else 0)

func near(a: float,b: float,by:=.005) -> bool:
	return absf(a-b)<=by

func made(who: String,role:="Traveller",ranks:={}):
	var p = preload("res://player.gd").new()
	var xp := {"Endurance":0,"Poise":0}
	for skill in ranks:
		xp[skill] = Training.threshold(ranks[skill])
	Training.apply(p,role,xp,Training.PEOPLES.born.get(who,{}))
	return p

func numbers(p) -> Array:
	return NUMBERS.map(func(k): return p.get(k))

# ------------------------------------------------------------ what they are born with

func table():
	var born: Dictionary = Training.PEOPLES.born
	check(born.size()==7 and Book.PEOPLES.all(func(id): return born.has(id)),"seven peoples")
	for id in born:
		var sum := 0
		for skill in born[id]:
			sum += born[id][skill]
		check(sum==20,"as much for everybody: %s %d" % [id,sum])
	# A newcomer's body, as the spec has it (Health, Balance, Spirit).
	for row in [["human",106,104,107],["halfling",75,119,100],["dwarf",128,127,78],["elf",78,113,146],["zo",139,100,56],["fen",81,88,100],["thoom",85,100,177]]:
		var p = made(row[0])
		check([roundi(p.vitality),roundi(p.capacity),roundi(p.spirit_max)]==row.slice(1),"%s: %d, %d, %d" % [row[0],roundi(p.vitality),roundi(p.capacity),roundi(p.spirit_max)])
	check(made("halfling").dodge>made("fen").dodge and made("fen").dodge>0 and made("dwarf").dodge<0,"the small and the quick aren’t there when it lands")
	check(made("zo").bonus_hit>.1 and made("zo").feeble==0 and made("halfling").feeble>.1 and made("halfling").bonus_hit==0,"a Knott hits it back, a Halfling doesn’t knock anything down")
	# Quick Spirit is a Healer's own. Whoever is born with it has it as one.
	for id in born:
		for role in ["Traveller","Fighter"]:
			check(made(id,role,{"Tending":50}).spirit_rate==Training.SPIRIT.returns,"a %s %s waits as long as anybody" % [id,role])
	check(near(made("fen","Healer").spirit_rate,1.7,.06) and near(made("thoom","Healer").spirit_rate,.4,.06) and made("human","Healer").spirit_rate>Training.SPIRIT.returns,"short bursts, and an age to fill")
	# It is outgrown, and nothing goes down by learning.
	for id in born:
		for skill in ["Endurance","Poise","Footwork","Dodge","Aim","Force"]:
			var before: Array = numbers(made(id,"Fighter"))
			for n in [1,4,12,40,300]:
				var now: Array = numbers(made(id,"Fighter",{skill:n}))
				for k in ["vitality","capacity","dodge","bonus_hit","quick","hand"]:
					var i := NUMBERS.find(k)
					check(now[i]>=before[i]-1e-9,"%s of a %s never falls with %s, %d" % [k,id,skill,n])
				before = now
	var spread := func(id: String,n: int) -> float:
		return made(id,"Fighter",{"Endurance":n,"Poise":n,"Footwork":n,"Dodge":n,"Aim":n,"Force":n}).vitality
	check(spread.call("zo",0)/spread.call("halfling",0)>1.7 and spread.call("zo",170)/spread.call("halfling",170)<1.06,"plain on the first day, and gone after a thousand ranks")

# Born with nothing is the game as it was, to the last digit.
func nobody():
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 80:
		var xp := {"Endurance":0,"Poise":0}
		for skill in Training.RANKS:
			if dice.randf()<.4:
				xp[skill] = Training.threshold(dice.randi_range(0,150))
		for role in ["Traveller","Fighter","Healer"]:
			var a = preload("res://player.gd").new()
			var b = preload("res://player.gd").new()
			Training.apply(a,role,xp)
			Training.apply(b,role,xp,{})
			check(numbers(a)==numbers(b) and a.feeble==0,"nobody is born with anything unasked")
	for body in Book.BODIES:
		check(Training.birth(["care","quay"],body).is_empty(),"whatever they look like: "+body)
		check(Training.birth([Training.BORN],body).is_empty()==(body in Book.VEILED),"but by their people once they have said so: "+body)
	check(Training.birth([Training.BORN],Book.HOODED,"zo_m")==Training.PEOPLES.born.zo,"under a hood as well")
	for bad in [null,3,"born",{}]:
		check(Training.birth(bad,"zo_f").is_empty(),"nothing comes of a spoiled mark")
	check(Training.birth([Training.BORN],7,null).is_empty() and Training.birth([Training.BORN],"nonsense").is_empty(),"nor of a spoiled body")

# What it never changes: the price of a lesson, how creatures judge them, how sure
# their hand is, which way they lean, and what they learn from the same creature.
func untouched():
	var ranks := {"Force":12,"Aim":8,"Mending":5}
	var plain = made("","Fighter",ranks)
	for id in Training.PEOPLES.born:
		var p = made(id,"Fighter",ranks)
		check(p.hand==plain.hand and p.ember==plain.ember and p.swing_cost==plain.swing_cost,"the same hand and the same ember, "+id)
	var learned := {}
	for who in ["zo_m","halfling_f",""]:
		var g = arrive("Born"+("a" if who=="zo_m" else "b" if who else "c"),who)
		g.book.lessons = {"Endurance":Training.threshold(4),"Poise":0,"Force":Training.threshold(4)}
		g.book.practice = 800
		g.book.apply_training()
		learned[who] = [g.book.gain_for(Encounter.FORMS.bristleback),Training.standing(g.book.lessons,0),g.book.level("Force")]
	check(learned.zo_m==learned.halfling_f and learned.zo_m==learned[""],"the same creature teaches everybody the same: %s" % learned)

# Somebody in the world, born to a people, or from before.
func arrive(name_: String,body: String):
	name_ = name_.capitalize().replace(" ","")
	w.join(name_,w.people.size()+2)
	var g = w.people[name_]
	if body:
		g.book.body = body
		if Training.BORN not in g.book.visits:
			g.book.visits.append(Training.BORN)
	g.book.apply_training()
	g.fight.player.health = g.fight.player.vitality
	return g

# ------------------------------------------------------------ a blow with nothing behind it

func nothing_behind_it():
	var seen := {}
	for body in ["halfling_m","zo_f",""]:
		var e := Encounter.new(Motion.new(),false)
		Training.apply(e.player,"Traveller",{"Endurance":0,"Poise":0},Training.birth([Training.BORN],body))
		var form: Dictionary = Encounter.FORMS.bristleback.duplicate()
		form.health = 1000000
		var s := Encounter.Creature.new(form,e.motion.point+Vector2(0,.8))
		e.add(s)
		e.rng.seed = 11
		var hardly := 0
		var count := 0
		for i in 3000:
			var had: int = s.health
			s.contributors.clear()
			s.quarry = ""
			e.events.clear()
			e.blow(s,false,"Kit",i)
			if Training.PEOPLES.hardly in e.events:
				hardly += 1
				if s.health!=had or s.contributors.has("Kit") or s.quarry!="Kit":
					count += 1
		seen[body] = hardly/3000.0
		check(count==0,"it does nothing and teaches nothing, but it is noticed enough to be answered")
	check(near(seen.halfling_m,made("halfling").feeble*.92,.03),"as often as a Halfling is short of Force (%.3f)" % seen.halfling_m)
	check(seen.zo_f==0 and seen[""]==0,"and never for anybody who isn’t")

# ------------------------------------------------------------ the gangway

func gangway():
	for births in [false,true]:
		var book := Book.new()
		book.bind(Encounter.new())
		book.voyage = Book.embark()
		check(book.land("zo_f",null,births),"down the gangway")
		check((Training.BORN in book.visits)==births and book.birth().is_empty()==not births,"born to their people where there are births")
		check(near(book.fight.player.vitality,139 if births else 100,.6) and book.fight.player.health==book.fight.player.vitality,"and rested (%d)" % book.fight.player.vitality)
		check(book.glints==Book.CAPTAINS_PAY and book.blade=="Dagger","with the captain’s glints and her dagger")
	# On a server it goes by the server, whatever the client says.
	var before: bool = Training.ABROAD
	for births in [false,true]:
		Training.ABROAD = births
		var who := "Newcomer"+("a" if births else "b")
		check(w.create(who.capitalize(),"acc"),"written down")
		var g = w.passenger(who.capitalize(),"acc")
		check(w.land(g,"halfling_m"),"landed")
		check((Training.BORN in g.book.visits)==births,"the server decides whether anybody is born")
		w.join(who.capitalize(),40+int(births),"acc")
		check(near(w.people[who.capitalize()].fight.player.vitality,75 if births else 100,.6),"and it lasts into the world")
		w.people.erase(who.capitalize())
	Training.ABROAD = before
	# Without births nobody is asked anything either.
	check(Services.offers(Book.new(),"quay",{"births":false}).is_empty(),"nor is there a crossing to ask for")

# ------------------------------------------------------------ saves

func reread(data: Dictionary) -> Book:
	var book := Book.new()
	book.bind(Encounter.new())
	book.restore_record(JSON.parse_string(JSON.stringify(data)))
	return book

func saves():
	for id in Training.PEOPLES.born:
		var book := Book.new()
		book.bind(Encounter.new())
		book.file = "user://born-%s.json" % id
		book.voyage = Book.embark()
		book.land(id+"_f",null,true)
		check(book.save(),"a %s is saved, with all their Spirit" % id)
		var d = book.archive.read(book.file,Book.ITEMS,Book.LESSONS)
		check(d is Dictionary and d.get("version")==float(preload("res://archive.gd").NEWEST),"and opens again")
		var again := reread(d)
		check(numbers(again.fight.player)==numbers(book.fight.player) and near(again.fight.player.health,again.fight.player.vitality,1e-3),"as they were, "+id)
		# More Spirit than anybody of theirs could have is still refused.
		d.state.spirit = again.fight.player.spirit_max+100
		check(not book.archive.valid(d,Book.ITEMS,Book.LESSONS),"but not with more than they could hold")
	# A mark in a save from before is no mark.
	var old: Dictionary = reread(JSON.parse_string(FileAccess.get_file_as_string("user://born-zo.json"))).record()
	old.version = 24
	check(reread(old).birth().is_empty() and near(reread(old).fight.player.vitality,100),"nobody could be born before 0.82")
	# Travellers of the 0.62 game, in the body of every people.
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/saves_062.json"))
	var read := 0
	for name_ in saved:
		var d = saved[name_]
		if not d is Dictionary or not d.has("lessons"):
			continue
		var first := []
		for body in ["human_m","elf_f","halfling_m","zo_m","fen_f","thoom_m","dwarf_f"]:
			var data: Dictionary = d.duplicate(true)
			data.body = body
			var book := reread(data)
			check(book.birth().is_empty(),"nobody from before is born with anything")
			if first.is_empty():
				first = numbers(book.fight.player)
			check(numbers(book.fight.player)==first,"%s is who they were, as a %s too" % [name_,body])
		read += 1
	check(read>10,"seventeen old travellers (%d)" % read)

# ------------------------------------------------------------ one more crossing

func crossing():
	var before: bool = Training.ABROAD
	Training.ABROAD = true
	var words: Dictionary = Training.PEOPLES.crossing
	w.join("Veteran",30,"")
	var g = w.people.Veteran
	check(words.news in g.fight.events and Services.HAILED in g.book.visits,"they hear of it as they come in")
	g.fight.events.clear()
	Services.hail(g.book,true)
	check(words.news not in g.fight.events,"once")
	g.book.body = "halfling_m"
	g.book.profession = "Fighter"
	g.book.lessons = {"Endurance":Training.threshold(30),"Poise":0,"Force":Training.threshold(30),"Fitness":Training.threshold(7)}
	g.book.practice = 0
	for skill in g.book.lessons:
		g.book.practice += g.book.lessons[skill]
	g.book.apply_training()
	g.book.bag["grain"] = 7
	g.book.glints = 41
	g.book.debt = 12
	var n := 0
	var ask := func(verb: String,key:="") -> Dictionary:
		n += 1
		return w.action(g,g.request+1,verb,"quay",key)
	g.fight.motion.ensure_at(Residents.PEOPLE.quay.place)
	g.fight.motion.point = Residents.PEOPLE.quay.place+Vector2(1.2,0)
	var hello: Dictionary = ask.call("meet")
	check([Services.CROSS,words.ask] in hello.offers,"Tarn can be asked: %s" % [hello.get("offers")])
	check(not ask.call("answer",Services.CROSS+" yes").has("sails"),"but nobody sails without hearing what it means")
	var told: Dictionary = ask.call("answer",Services.CROSS)
	check(told.message==words.warns and told.offers.size()==2,"which he says")
	var no: Dictionary = ask.call("answer",Services.CROSS+" no")
	check(no.message==words.later and [Services.CROSS,words.ask] in no.offers and not g.book.voyage,"and they may stay as they are")
	ask.call("answer",Services.CROSS)
	ask.call("meet")
	check(not ask.call("answer",Services.CROSS+" yes").has("sails"),"a warning from before doesn’t count")
	ask.call("answer",Services.CROSS)
	check(ask.call("answer",Services.CROSS+" yes").get("sails")==true,"or go")
	var had: Dictionary = g.book.record()
	check(g.book.sail_again() and g.book.voyage.people=="halfling","aboard as who they are")
	check(not g.book.could_cross(true),"and there is only one ship to be on")
	check(g.book.land("zo_f",null,true),"ashore as a Knott")
	check(g.book.birth()==Training.PEOPLES.born.zo and Training.BORN in g.book.visits,"born to be one")
	var has: Dictionary = g.book.record()
	for key in ["lessons","practice","glints","bag","worn","profession","chest","pack","charts","blade","debt","stone","materials","reserve"]:
		check(str(has.get(key))==str(had.get(key)),"with everything they had: %s" % key)
	check(not g.book.could_cross(true) and ask.call("meet").offers.filter(func(o): return o[0]==Services.CROSS).is_empty(),"once")
	check(not g.book.birth().is_empty() and g.book.archive.valid(JSON.parse_string(JSON.stringify(g.book.record().merged({"state":{"x":0.0,"n":0.0,"dx":0.0,"dn":1.0,"sx":0.0,"sn":1.0,"spirit":10.0,"quiet":0.0,"pulse":0.0,"blow":0.0,"hp":50.0,"balance":50.0,"cooldown":0.0}},true))),Book.ITEMS,Book.LESSONS),"and it can be saved")
	Training.ABROAD = before
	for line in words.values()+[Training.PEOPLES.hardly]:
		check(not RegEx.create_from_string("[0-9]").search(line),"no figure: "+line)

# ------------------------------------------------------------ the solo game

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	check(scene.births(),"solo play has births")
	scene.book.voyage = Book.embark()
	scene.sail(scene.book.voyage)
	var v = scene.voyage
	v.become("f","")
	v.muster()
	v.reach_stage(v.MESS)
	check(v.fight.player.vitality==100,"nobody yet")
	for id in Book.PEOPLES:
		v.talk(id)
		check("good" in v.parley.live() and v.parley.page.rows[-1].label==v.says.choices.theirs,"%s can be asked what they are good at" % id)
		v.answer("good")
		check(v.parley.page.text==v.says.people[id].good,"and says")
		v.talk(id)
		v.answer("claim")
		check(v.says.people[id].good in v.parley.page.text and v.says.people[id].sure in v.parley.page.text,"it is said before it is settled, %s" % id)
		v.answer("unsure")
	v.weighing = "zo"
	v.talk("zo")
	v.answer("sure")
	check(near(v.fight.player.vitality,139,.6) and v.fight.player.health==v.fight.player.vitality,"in the hold they are a Knott already (%d)" % v.fight.player.vitality)
	v.close()
	v.talk("zo")
	check(v.parley.page.rows[-1].label==v.says.choices.ours,"and one of us")
	v.close()
	v.become("f","halfling")
	v.show_self()
	check(near(v.fight.player.vitality,75,.6),"or a Halfling, if they think again")
	scene.land_as("halfling_f",Book.Guise.plain("halfling_f"))
	check(scene.voyage==null and near(scene.fight.player.vitality,75,.6) and scene.fight.player.health==scene.fight.player.vitality and Training.BORN in scene.book.visits,"ashore as one")
	scene.play_as("zo_f")
	scene.try_birth("zo_f")
	check(near(scene.fight.player.vitality,139,.6) and scene.book.body=="halfling_f" and scene.book.record().body=="halfling_f","the panel tries on a Knott, and the save knows better")
	scene.book.apply_training()
	check(near(scene.fight.player.vitality,75,.6),"which passes")
	# Somebody from before, and Tarn.
	scene.book.visits.erase(Training.BORN)
	scene.book.apply_training()
	scene.fight.player.health = 100
	check(near(scene.fight.player.vitality,100),"somebody from before")
	var at: Vector2 = Residents.PEOPLE.quay.place+Vector2(1.2,0)
	scene.motion.ensure_at(at)
	scene.motion.point = at
	scene.motion.storey = 0
	scene.converse("quay")
	scene.respond(Services.CROSS)
	check(scene.talk.message==Training.PEOPLES.crossing.warns,"Tarn says what it means")
	scene.respond(Services.CROSS+" yes")
	check(scene.voyage!=null and scene.voyage.ported() and not scene.talk.visible,"and they are aboard, in port")
	scene.land_as("thoom_f",Book.Guise.plain("thoom_f"))
	check(scene.book.body=="thoom_f" and near(scene.fight.player.spirit_max,177,.6) and near(scene.fight.player.vitality,85,.6),"and come ashore a Frosk")
	scene.queue_free()
	await process_frame
