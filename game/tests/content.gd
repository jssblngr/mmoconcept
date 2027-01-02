# Checks every file in data/ and proves that typical mistakes are caught with
# a message naming the file and the entry. Run from game/:
#   godot --headless -s tests/content.gd
extends SceneTree

const Content = preload("res://content.gd")
var failures := 0

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func raw(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file+".json"))

# A fixture must produce a message mentioning every expected fragment.
func caught(problems: Array[String],fragments: Array,label: String):
	for line in problems:
		if fragments.all(func(f): return f in line):
			return
	check(false,label+" not reported. Got: "+str(problems))

func _initialize():
	var problems := Content.check()
	for line in problems:
		printerr(line)
	check(problems.is_empty(),"every data file is valid")

	# The game keeps whole numbers whole, as the old constants did.
	var Encounter = load("res://encounter.gd")
	var Wardrobe = load("res://wardrobe.gd")
	var Training = load("res://training.gd")
	var Residents = load("res://residents.gd")
	check(Encounter.FORMS.rat.name==Content.names().creatures.rat and Encounter.FORMS.rat.id=="rat","creature name from names.json")
	check(Wardrobe.PRICES.values().all(func(n): return n is int) and Wardrobe.FIRST_PAY is int,"prices are whole")
	for who in Wardrobe.STOCK:
		check(Wardrobe.STOCK[who].values().all(func(n): return n is int),"stock prices are whole")
	check(Training.SLOTS is int and Training.FITNESS_CAP is int,"ledger numbers are whole")
	for id in Training.COURSES:
		check(Training.COURSES[id].lessons is int,"lesson counts are whole")
	check(Residents.PEOPLE.care.place is Vector2 and Residents.PEOPLE.care.size is Vector3,"places and sizes")
	# Tarn stands where his marker on the harbour tile puts him.
	check(Residents.PEOPLE.quay.place==preload("res://world/map.gd").shared().residents.quay.at,"southern place")
	check(Content.names().places.netting in Residents.PEOPLE.quay.hello and not "{" in Residents.PEOPLE.quay.hello,"place names filled in")

	# Data agrees with what the code can draw and wear.
	var Traveler = load("res://traveler.gd")
	for id in Residents.PEOPLE:
		check(Traveler.Painted.CAST.has(Residents.PEOPLE[id].look.body) or Traveler.Painted.OTHERS.has(Residents.PEOPLE[id].look.body),"resident drawable "+id)
	for body in Wardrobe.BODIES:
		check(Content.names().peoples.has(body),"people name for "+body)

	# Exports carry the data files, so the server and clients read the same.
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg")==OK,"export presets")
	for section in presets.get_sections():
		if section.count(".")==1:
			check("data/*.json" in str(presets.get_value(section,"include_filter","")),"export includes data in "+str(presets.get_value(section,"name")))

	# Broken JSON names the file and the line.
	var found: Array[String] = []
	check(Content.parse("items",'{\n\t"first_pay": 3\n\t"items": {}\n}',found)==null,"bad JSON refused")
	caught(found,["data/items.json","line 3","not valid JSON"],"missing comma")

	# A shop selling an item that does not exist.
	var items := raw("items")
	items.shops.quay["rusty"] = 1
	caught(Content.problems_in("items",items),['data/items.json','shop "quay"','"rusty"','Did you mean "rust"'],"unknown stock item")

	# A price that is not a whole number, and goods sold in a shop.
	items = raw("items")
	items.selling.grain = 2.5
	items.lots.mackrel = 5
	items.shops.factor["silk"] = 3
	var item_problems := Content.problems_in("items",items)
	caught(item_problems,['selling','"grain"','whole number'],"fractional price")
	caught(item_problems,['lots: "mackrel"','Did you mean "mackerel"'],"several of what nobody buys")
	caught(item_problems,['shop "factor"','"silk"','cannot be worn'],"goods in a shop")

	# Bags (0.47): a seller, goods and a size that make sense.
	items = raw("items")
	items.bags.canvas_pack.spaces = 60
	items.bags.canvas_pack.seller = "quey"
	items.bags.hide_pack.needs = {"rust":1}
	items.bags["silk"] = {"title":"Silk","note":"Silk.","spaces":9,"seller":"quay","price":1}
	items.first_bag = "sachel"
	item_problems = Content.problems_in("items",items)
	caught(item_problems,['bag "canvas_pack"','at most 30'],"a bag too large to show")
	caught(item_problems,['bag "canvas_pack"','"quey"','Did you mean "quay"'],"a bag nobody sells")
	caught(item_problems,['bag "hide_pack"','"rust"','not a trade good'],"a bag made of a shirt")
	caught(item_problems,['bag "silk"','already has this id'],"a bag named like an item")
	caught(item_problems,['first_bag','"sachel"','Did you mean "satchel"'],"an unknown first bag")

	# A misspelt creature setting.
	var creatures := raw("creatures")
	creatures.creatures.rat["helth"] = creatures.creatures.rat.health
	creatures.creatures.rat.erase("health")
	var creature_problems := Content.problems_in("creatures",creatures)
	caught(creature_problems,['data/creatures.json','creature "rat"','"helth" is not a setting','Did you mean "health"'],"misspelt key")
	caught(creature_problems,['creature "rat"','"health" is missing'],"missing key")

	# Wrong types and a drop of an unknown item.
	creatures = raw("creatures")
	creatures.creatures.bristleback.health = "five"
	creatures.creatures.bristleback.drops["silks"] = .2
	# Dens live on the tiles since 0.38c (workshop.gd checks den markers);
	# a leftover list here is reported, not silently used.
	creatures.creatures.bristleback["dens"] = [[53.6, 36]]
	creature_problems = Content.problems_in("creatures",creatures)
	caught(creature_problems,['creature "bristleback"','"health" should be a whole number','"five"'],"text for a number")
	caught(creature_problems,['drops "silks"','Did you mean "silk"'],"unknown drop")
	caught(creature_problems,['creature "bristleback"','"dens" is not a setting'],"leftover den list")

	# Habits and shapes are code: a misspelt one is named with a suggestion,
	# and a setting that belongs to another habit is refused.
	creatures = raw("creatures")
	creatures.creatures.bristleback.habit = "teritorial"
	creatures.creatures.rat.shape = "rodnet"
	creatures.creatures.rat["chase_speed"] = 2.0
	creature_problems = Content.problems_in("creatures",creatures)
	caught(creature_problems,['creature "bristleback"','habit "teritorial"','needs a programmer','Did you mean "territorial"'],"unknown habit")
	caught(creature_problems,['creature "rat"','shape "rodnet"','Did you mean "rodent"'],"unknown shape")
	caught(creature_problems,['creature "rat" (skittish)','"chase_speed" is not a setting'],"setting of another habit")

	# A habit setting missing, a habit the file does not explain, and an
	# explanation of a habit the game does not have.
	creatures = raw("creatures")
	creatures.creatures.bristleback.erase("leash")
	creatures.habits.erase("sentinel")
	creatures.habits["sentinal"] = {"about":"x","settings":{}}
	creature_problems = Content.problems_in("creatures",creatures)
	caught(creature_problems,['creature "bristleback"','"leash" is missing'],"missing habit setting")
	caught(creature_problems,['habits','"sentinel" is not explained'],"unexplained habit")
	caught(creature_problems,['habit "sentinal"','Did you mean "sentinel"'],"unknown explained habit")

	# Variants: a misspelt override, a bad tint, a shared id, no names, no weight.
	creatures = raw("creatures")
	var common: Dictionary = creatures.creatures.bristleback.variants.bristleback
	common["chase_sped"] = 3.0
	common.tint = "pale"
	for v in creatures.creatures.bristleback.variants.values():
		v.weight = 0
	creatures.creatures.bristleback.variants["rat"] = {"weight":0,"tint":"ffffff","scale":1}
	creatures.creatures.rat.variants["field_rat"] = {"weight":1,"tint":"ffffff","scale":5}
	creature_problems = Content.problems_in("creatures",creatures)
	caught(creature_problems,['variant "bristleback"','"chase_sped" is not a setting','Did you mean "chase_speed"'],"misspelt variant setting")
	caught(creature_problems,['variant "bristleback"','tint "pale"','hex colour'],"bad tint")
	caught(creature_problems,['creature "bristleback"','at least one variant needs a weight'],"no weight")
	caught(creature_problems,['creature "bristleback" variant "rat"','already used'],"shared variant id")
	caught(creature_problems,['variant "field_rat"','no name in names.json'],"variant without a name")
	caught(creature_problems,['variant "field_rat"','"scale" is 5'],"scale out of range")

	# 0.39: kill lines name the creature in words, and nothing notices from
	# beyond what a traveller can see.
	creatures = raw("creatures")
	creatures.kill_lines.defeat = "You defeat it."
	creatures.kill_lines.little = "The {name} taught you 3 things."
	creatures.kill_lines.erase("slaughter")
	creatures.creatures.strider.variants.crested_strider["give_up_distance"] = 70.0
	creature_problems = Content.problems_in("creatures",creatures)
	caught(creature_problems,['kill_lines','"defeat"','{name}'],"kill line without the creature")
	caught(creature_problems,['kill_lines','"little"','numbers'],"kill line with a number")
	caught(creature_problems,['kill_lines','"slaughter" is missing'],"missing kill line")
	caught(creature_problems,['variant "crested_strider"','"give_up_distance"','under 50 m'],"chase beyond sight")

	# Every variant compiles to a whole definition with its name and look.
	for f in Encounter.FORMS.values():
		check(f.name==Content.names().creatures[f.id] and f.tint is Color and f.scale>0 and f.has("habit"),"variant "+f.id+" is complete")
		for key in ["health","xp"]:
			check(f[key] is int,f.id+" "+key+" is a whole number")
		check(f.respawn is float and f.drops.values().all(func(p): return p is float),f.id+" fractions")

	# A teacher skill without numbers, and a teacher who is not a resident.
	var teachers := raw("teachers")
	teachers.teachers.guard.skills["Archery"] = "Shoot straighter"
	teachers.teachers["gaurd"] = teachers.teachers.guard.duplicate(true)
	teachers.ranks.Dodge.erase("evasion_limit")
	var teacher_problems := Content.problems_in("teachers",teachers)
	caught(teacher_problems,['data/teachers.json','teacher "guard" teaches "Archery"','no numbers'],"skill without coefficient")
	caught(teacher_problems,['teacher "gaurd"','no resident','Did you mean "guard"'],"teacher without resident")
	caught(teacher_problems,['rank "Dodge"','"evasion_limit" is missing'],"missing coefficient")
	# 0.39: combat standing weighs every skill, and the share window is a window.
	teachers = raw("teachers")
	teachers.standing.weights.erase("Aim")
	teachers.standing.weights["Fitnes"] = 1.0
	teachers.standing.share_to = 2.0
	teacher_problems = Content.problems_in("teachers",teachers)
	caught(teacher_problems,['standing weights','"Aim" is missing'],"skill without a standing weight")
	caught(teacher_problems,['standing weights','"Fitnes" is not a skill','Did you mean "Fitness"'],"misspelt standing weight")
	caught(teacher_problems,['"share_to" should be more than "share_from"'],"share window")

	# A place name that does not exist, and a missing errand topic.
	var people := raw("residents")
	people.residents.quay.hello = "Welcome to {netings}."
	people.residents.ash.topics = {"Why red?":"Roots."}
	# Everyone in the west region stands on a marker; one without a marker
	# needs a place.
	people.residents.newcomer = people.residents.care.duplicate(true)
	people.residents.newcomer.erase("place")
	var resident_problems := Content.problems_in("residents",people)
	caught(resident_problems,['data/residents.json','resident "quay"','"{netings}"','Did you mean "netting"'],"unknown place")
	caught(resident_problems,['resident "ash"',Content.ERRAND_TOPIC],"errand topic")
	caught(resident_problems,['resident "newcomer"','"place" is missing'],"missing place")
	# Who they are and what they wear.
	people.residents.care.look = {"body":"human_g","face":3,"cloth":{"outer":"b99f7d"}}
	people.residents.host.look = {"body":"human_f","face":2,"beard":7,"cloth":{"outer":"beige","hat":"7a4a26"}}
	people.residents.loom.look = {"body":"fen_f","cloth":{}}
	people.residents.guard.erase("look")
	resident_problems = Content.problems_in("residents",people)
	caught(resident_problems,['resident "care" look','"human_g"',"halfling_m"],"a body nobody has")
	caught(resident_problems,['resident "host" look',"beard 7 does not go with this body"],"a beard on a woman")
	caught(resident_problems,['resident "host" look cloth','"outer" should be a colour'],"a colour in words")
	caught(resident_problems,['resident "host" look cloth','"hat"'],"cloth that isn't there")
	caught(resident_problems,['resident "loom" look: face is missing'],"a painted head")
	caught(resident_problems,['resident "loom" look cloth: "outer" is missing'],"no colour at all")
	caught(resident_problems,['resident "guard": "look" is missing'],"nobody in particular")

	# Renaming a place reaches residents' words through one edit.
	var names := raw("names")
	names.places.netting = "Frogmere"
	check(Content.problems_in("names",names).is_empty(),"renamed place is valid")
	var built := Content.build("residents",{"names":names},[] as Array[String])
	check("Welcome to Frogmere." in built.quay.hello,"rename reaches residents")
	names.regions.square = "near {tallowqay}"
	caught(Content.problems_in("names",names),['region "square"','"{tallowqay}"'],"unknown place in a region")

	# Hints for new travellers: every one the game shows, place names filled.
	for id in Content.NEEDED.hints:
		# Two of them are filled in as they are said (wardrobe.gd warn_exhausted).
		var line: String = Content.hint(id).replace("{skill}","").replace("{teacher}","") if id=="experience_lost" or id.begins_with("materials_") else Content.hint(id)
		check(line!="" and not "{" in line and not "<" in line,"hint "+id)
	var hints := raw("hints")
	hints.hints.erase("first_steps")
	hints.hints["frist_steps"] = "Walk to {the_wel}."
	var hint_problems := Content.problems_in("hints",hints)
	caught(hint_problems,['data/hints.json','"first_steps" is missing'],"missing hint")
	caught(hint_problems,['hint "frist_steps"','Did you mean "first_steps"'],"misspelt hint")

	# What people would like, who is hurt, and what innkeepers have heard (0.122).
	var supper := raw("supper")
	supper.tables[0][0].fish = "eeel"
	supper.tables[0][1].who = "bonesettr"
	supper.tables[0][2].says = "I want 3 of them."
	var supper_problems := Content.problems_in("supper",supper)
	caught(supper_problems,['data/supper.json','"eeel"','Did you mean "eel"'],"misspelt fish")
	caught(supper_problems,['"bonesettr"','Did you mean "bonesetter"'],"somebody who isn’t there")
	caught(supper_problems,["should not show numbers"],"a number in what is said")
	var ailing := raw("ailing")
	ailing.people[0].falls[0].up = "x".repeat(120)
	ailing.people[1].who = ailing.teller
	ailing.people[2].falls[1].way = []
	ailing.when.most = 9
	ailing.when.gap = [300,20]
	var ailing_problems := Content.problems_in("ailing",ailing)
	caught(ailing_problems,["data/ailing.json","too long to be read"],"more than a bubble holds")
	caught(ailing_problems,["somebody else has to be hurt"],"Sella sending Healers to herself")
	caught(ailing_problems,["way should lead from the font"],"nobody knowing the way to them")
	caught(ailing_problems,["more lights than can be told from each other"],"more of them than there are lights")
	caught(ailing_problems,["gap is the shortest and the longest wait"],"the longest wait being the shortest")
	var hearsay := raw("hearsay")
	hearsay.rumours[0].says["hosst"] = "Something."
	hearsay.rumours[1].id = hearsay.rumours[0].id
	hearsay.rumours[2].says["host"] = "There’s {nowhere}."
	var hearsay_problems := Content.problems_in("hearsay",hearsay)
	caught(hearsay_problems,['"hosst" is not one of the keepers','Did you mean "host"'],"a rumour nobody tells")
	caught(hearsay_problems,["each id is one word, and there once"],"two by one name")
	caught(hearsay_problems,['"{nowhere}" is not a place'],"a place without a name")

	# Making (docs/crafting/hands.md): somebody can walk to every work in the
	# data and begin there, and a place where nobody could is noticed.
	var Hands = load("res://making/hands.gd")
	check(unreachable(Hands).is_empty(),"every work can be walked to: %s" % [unreachable(Hands)])
	var shipped: Dictionary = Hands.KINDS
	var Bench = load("res://tests/making/bench.gd")
	var block: Dictionary = load("res://tests/making/post.gd").BLOCK.duplicate(true)
	block.works["wet_post"] = {"at":[1200,3860]}
	block.works["lost_post"] = {"at":[1656,3950],"stand":[1656,3960]}
	Bench.use({"post":block})
	check(unreachable(Hands)==["lost_post","wet_post"],"works nobody could begin are noticed: %s" % [unreachable(Hands)])
	Hands.KINDS = shipped

	print("Content failures ",failures)
	quit(failures)

# Works nobody could begin: no open ground to stand on, too far off from there,
# or no way to it on foot from whichever resident lives nearest.
func unreachable(Hands) -> Array:
	var motion = load("res://motion.gd").new()
	motion.index_map()
	var people: Dictionary = load("res://residents.gd").PEOPLE
	var out := []
	var hands = Hands.new(motion,1)
	for id in hands.works:
		var w = hands.works[id]
		var from := Vector2.INF
		for person in people.values():
			if person.place.distance_to(w.stand)<from.distance_to(w.stand):
				from = person.place
		# Where nobody lives, from the nearest place on the ways that has a name (tools/penobay/reach.py
		# says whether those can be reached).
		if from.distance_to(w.stand)>900:
			for place in motion.map.regions:
				if place.at.distance_to(w.stand)<from.distance_to(w.stand):
					from = place.at
		var open: bool = motion.clear_spot(w.stand,0) and w.away(w.stand)<=w.reach
		if not open or load("res://tests/places.gd").route(motion,motion.resume(from),w.stand).is_empty():
			out.append(id)
	out.sort()
	return out
