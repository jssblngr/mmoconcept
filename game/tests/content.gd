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
	for kind in [Encounter.RAT,Encounter.BRISTLEBACK]:
		for key in ["health","xp","limit"]:
			check(kind[key] is int,kind.name+" "+key+" is a whole number")
		check(kind.respawn is float and kind.drops.values().all(func(p): return p is float),kind.name+" fractions")
	check(Encounter.RAT.name==Content.names().creatures.rat and Encounter.RAT.id=="rat","creature name from names.json")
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
		check(Traveler.CUTS.has(Residents.PEOPLE[id].cut),"resident cut drawable "+id)
	for cut in Content.CUTS:
		check(Traveler.CUTS.has(cut),"known cut "+cut)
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
	items.shops.factor["silk"] = 3
	var item_problems := Content.problems_in("items",items)
	caught(item_problems,['selling','"grain"','whole number'],"fractional price")
	caught(item_problems,['shop "factor"','"silk"','cannot be worn'],"goods in a shop")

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

	# A teacher skill without numbers, and a teacher who is not a resident.
	var teachers := raw("teachers")
	teachers.teachers.guard.skills["Archery"] = "Shoot straighter"
	teachers.teachers["gaurd"] = teachers.teachers.guard.duplicate(true)
	teachers.ranks.Dodge.erase("evasion_limit")
	var teacher_problems := Content.problems_in("teachers",teachers)
	caught(teacher_problems,['data/teachers.json','teacher "guard" teaches "Archery"','no numbers'],"skill without coefficient")
	caught(teacher_problems,['teacher "gaurd"','no resident','Did you mean "guard"'],"teacher without resident")
	caught(teacher_problems,['rank "Dodge"','"evasion_limit" is missing'],"missing coefficient")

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
		check(Content.hint(id)!="" and not "{" in Content.hint(id),"hint "+id)
	var hints := raw("hints")
	hints.hints.erase("first_steps")
	hints.hints["frist_steps"] = "Walk to {the_wel}."
	var hint_problems := Content.problems_in("hints",hints)
	caught(hint_problems,['data/hints.json','"first_steps" is missing'],"missing hint")
	caught(hint_problems,['hint "frist_steps"','Did you mean "first_steps"'],"misspelt hint")

	print("Content failures ",failures)
	quit(failures)
