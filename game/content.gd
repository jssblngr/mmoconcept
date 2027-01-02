extends RefCounted

# Plain-text game content in res://data. Each file is read once, checked and
# turned into the plain dictionaries the game used to keep as constants.
# A mistake is reported with the file and the entry, never quietly replaced
# by a default. boot.gd refuses to start the world while any file is wrong,
# and tests/content.gd runs the same check headless.

const Clock = preload("res://clock.gd")
const FOLDER := "res://data/"
const FILES := ["names","residents","teachers","items","creatures","hints","routines","voices","making","gates","landmarks","maps","voyage","guises","needs","ember","moonlight","wisp","earth","named","weapons","classes","peoples","loans","strays","sunfire","lucid","fallow","upper","refuge","barley","supper","ailing","hearsay","books"]
const SLOTS := ["Shirt","Pants","Boots","Mantle","Head","Neck","Gloves","Hand","Tool",""]
const STARTING := ["Shirt","Pants","Boots"]
const ROLES := ["","Fighter","Healer"]
# Residents' clothing styles, as traveler.gd names them.
const KITS := ["spear","shield","bow"]
# What something that is missing can look like (needs_view.gd draws them).
const LOOKS := ["lump","stool","spoon","cup","bundle","whistle","plumb","flag","arrow","letter","lace","stick","shears","pear"]
# The madder-root errand starts from this question to Iri (services.gd).
const ERRAND_TOPIC := "What makes that red?"
# Ids the code refers to by name, so they cannot be removed in data alone.
const NEEDED := {
	"residents":["care","master","host","factor","loom","ash","moonwright"],
	"regions":[],
	"places":["tallowquay"],
	"creatures":[],
	"hints":["first_steps","choose_path","satchel_first_steps","satchel_choose_path","ledger_empty","ledger_empty_where","sella_first_hunt","satchel_full","satchel_full_largest","chest_full","chest_second","keep_it","amulet_given","amulet_on","amulet_by","amulet_reminder","amulet_saved","materials_out","experience_lost","materials_more","materials_more_switch","materials_last","materials_last_switch","bram_close","not_now","no_boots","no_hats","not_your_cut","no_bow","no_rod","no_arrows","map_fog","map_beyond","map_all","mayor_found","mayor_approved","mayor_first"],
}
# What one rank of each skill may set. training.gd reads exactly these.
const RANKS := {
	"Endurance":["health","health_limit"],
	"Poise":["balance","balance_limit"],
	"Footwork":["balance_per_second","balance_per_second_limit"],
	"Aim":["accuracy","draw","draw_limit"],
	"Dodge":["evasion","evasion_limit"],
	"Force":["extra_damage","extra_damage_limit"],
	"Renewal":["health_per_second","health_per_second_limit"],
	"Spirit":["spirit","spirit_limit"],
	"Flow":["spirit_per_second","spirit_per_second_limit"],
	"Mending":["heal_others","heal_others_limit"],
	"Solace":["heal_self","heal_self_limit"],
	"Fitness":["physical"],
	"Vanguard":["physical"],
	"Kindling":["Flow","Mending","Solace"],
	"Watch":["Force","Footwork","Poise","Endurance"],
	"Tending":["Mending","Flow","Solace","Endurance"],
	"Stewardship":["Spirit","Flow","Mending","Endurance"],
	# 0.40 (training.gd apply, care.gd, encounter.gd, world.gd, motion.gd)
	"Reach":["reach","reach_limit"],
	"Surge":["speed","speed_limit","below","spirit"],
	"Circle":["radius","radius_per_rank","radius_limit","share","share_per_rank","share_limit"],
	"Raising":["depth"],
	"Wellspring":["Spirit","Flow","Raising"],
	"Challenge":["pull","pull_limit","taunt","taunt_per_rank","taunt_limit"],
	"Fury":["extra_damage","extra_damage_limit","below","health"],
	"Pathfinding":["ways"],
	"Houndlore":["evasion","evasion_limit","extra_damage","extra_damage_limit"],
	"Tidewalking":["Footwork","Renewal","Endurance","Pathfinding"],
	# moonlight.gd
	"Moonlight":["lasts","saves","saves_limit","reach","reach_limit"],
}
# The cloth somebody the game has made up may have in a colour of their own (garb.gd).
const CLOTH := ["outer","under","third","hands","apron"]
const HATS := ["straw","cap","felt","circlet"]
# What their clothes have been through (tools/looks/cloth_masks.py), and whose figure it is painted for.
const WEAR := {"scars":["zo_m"],"stains":["human_m","heavy_m","zo_m"],"mends":["human_m","child_m","zo_m"],"blankets":["human_m"]}
# Heads the barber doesn't have (garb.gd), and the body each was made for. They bring their own hair.
const HEADS := {"chum":"heavy_m","tibb":"child_m","three":"human_m","ilse":"child_m","fitch":"child_m"}
# What a hidden teacher may ask before teaching (services.gd allowed()).
const REQUIRES := ["company","standing","carrying","trained_with","trained_ranks","moonlit"]
# Creature settings every kind has, and those each habit adds. The habits
# themselves are code (encounter.gd); creatures.json explains each setting.
const CREATURE := ["habit","shape","health","radius","hold_off","respawn","spread","range","xp","lesson","drops","return_speed","variants"]
const CREATURE_CHOICES := ["underfoot","errand","nocturnal","diurnal"]
# Optional lists of other creatures, by id (0.48): what it hunts.
const CREATURE_LISTS := ["hunts"]
const BITES := ["damage","guard_reduction","bite_interval","wake_delay"]
const CHASES := ["aggro_radius","wake_leash","chase_speed","give_up_distance","leash"]
# How it runs somebody down before it fights them (0.77, temper.gd).
const RUNS := ["run_speed","wind"]
# What a temper changes, and the ways of going about it that a programmer has written.
const TEMPER := ["notice","follow","wait","run","wind"]
const MOVES := ["cut","lurk","skulk","dart","call","flee","track"]
static var HABITS := {
	"skittish":["forage_beat","forage_reach","flee_radius","flee_speed","flee_leash"]+BITES,
	"territorial":CHASES+RUNS+["patrol_speed","patrol_reach"]+BITES,
	"pack":CHASES+RUNS+["patrol_speed","patrol_reach","call_radius"]+BITES,
	"ambusher":CHASES+BITES,
	"roamer":CHASES+RUNS+["patrol_speed","loop_radius","loop_points"]+BITES,
	"sentinel":["watch_radius"]+CHASES+BITES,
	"swarm":CHASES+["patrol_speed","patrol_reach","call_radius","scream_radius","scream_delay","stir_every","stir_for","surge_radius","surge_reach","lies_low","brood_calls","sweep"]+BITES,
	# 0.56, from the open frontier (wild.gd)
	"herd":["watch_radius","flee_radius","flee_speed","flee_distance","flee_leash","patrol_speed","patrol_reach"]+BITES,
	"flock":["watch_radius","flee_radius","flee_speed","flee_distance","flee_leash","patrol_speed","patrol_reach","shore"]+BITES,
	"wary":["watch_radius","flee_radius","flee_speed","flee_leash","hide_for","patrol_speed","patrol_reach","shore"]+BITES,
	"prowler":["watch_radius","flee_radius","flee_speed","flee_leash","patrol_speed","patrol_reach","hunt_radius","chase_speed"]+BITES,
	"guardian":["watch_radius","warn_radius","aggro_radius","warn_for","bluffs","charge_speed","charge_reach","daze","give_up_distance","leash","patrol_speed","patrol_reach"]+BITES,
	"stalker":["watch_radius","aggro_radius","circle_radius","chase_speed","call_radius","courage","hunt_radius","give_up_distance","leash","patrol_speed","patrol_reach"]+BITES,
	"lunger":["aggro_radius","warn_for","charge_speed","charge_reach","daze","give_up_distance","leash"]+BITES,
	"shunner":["watch_radius","torch_radius","ember_radius","chase_speed","flee_speed","give_up_distance","leash"]+BITES,
	"lure":["watch_radius","lead_radius","flee_radius","flee_speed","leash","patrol_speed","elusive","hums","drifts"],
	# Of the Upper Lakes (lake_life.gd)
	"trek":["watch_radius","flee_radius","flee_speed","flee_distance","patrol_speed"]+BITES,
	"diver":["watch_radius","flee_radius","hide_for","patrol_speed","patrol_reach"],
	"builder":["watch_radius","flee_radius","flee_speed","hide_for","patrol_speed","patrol_reach"],
	"romp":["watch_radius","flee_radius","flee_speed","hide_for","patrol_speed","patrol_reach"],
	"guest":["watch_radius","flee_radius","flee_speed","patrol_speed","patrol_reach"],
	# From the loggers' tales (tall_tales.gd)
	"hillwalker":["watch_radius","warn_radius","aggro_radius","warn_for","charge_speed","charge_reach","daze","tempts","totters","lies_for","opens","wise_for","round","give_up_distance","leash","patrol_speed"]+BITES,
	"torchmoth":["watch_radius","settles","drinks","leash","patrol_speed"],
	"bailiff":["warn_radius","aside","warn_for","charge_speed","charge_reach","daze","sheds","within","picks_for","opens","again","give_up_distance","leash","patrol_speed"]+BITES,
	"ashamed":["watch_radius","minds","bears","waits","settles","patrol_speed"],
}
# How each kind is drawn (beast.gd).
const SHAPES := ["rodent","weaver","hopper","crab","stoat","strider","hound","mossback",
	"deer","moose","boar","bear","wolf","fox","marmot","seal","heron","piper","grouse","gull","toad","ant","wisp","lynx","gulon","newt","beetle","grafted",
	"caribou","loon","beaver","otter","camp_jay",
	"slantback","candle_moth","sorry","bailiff"]
const WHOLE := ["health","xp","loop_points"]
# What the log says when a creature falls, by how much it taught.
const KILL_LINES := ["defeat","little","slaughter"]
const VARIANT := ["weight","tint","scale"]
const VARIANT_BONUSES := ["evade","accuracy","training_ranks","respawn_spread"]
# How far a creature can notice or keep after a traveller. Under 50 m: what
# a traveller is sent (world.gd INTEREST), and creatures farther than 60 m
# from everyone sleep (encounter.gd SLEEP) without looking for anyone.
const NOTICING := ["aggro_radius","watch_radius","flee_radius","give_up_distance","call_radius","surge_radius","scream_radius","warn_radius","hunt_radius","torch_radius","ember_radius"]

static var _raw := {}
static var _built := {}

# The game's view of one file, checked once per run.
static func data(file: String) -> Dictionary:
	if not _built.has(file):
		var problems: Array[String] = []
		_built[file] = build(file,{},problems)
		for line in problems:
			push_error(line)
	return _built[file]

static func names() -> Dictionary:
	return data("names")

# Every problem in every file on disk, in plain words. Empty when all is well.
# Includes the workshop tiles' references to these files (world/map.gd).
static func check() -> Array[String]:
	var problems: Array[String] = []
	for file in FILES:
		build(file,{},problems)
	problems.append_array(load("res://world/map.gd").shared().check())
	problems.append_array(load("res://lake_life.gd").check())
	return problems

static func placed_on_tile(id: String) -> bool:
	return load("res://world/map.gd").shared().residents.has(id)

# Check one file's contents without touching the disk copy. Other files
# come from disk unless given in sources (file name -> parsed contents).
static func problems_in(file: String,contents,sources:={}) -> Array[String]:
	var problems: Array[String] = []
	var given: Dictionary = sources.duplicate()
	given[file] = contents
	build(file,given,problems)
	return problems

# Parse text as a data file would be parsed. Returns null and reports a
# problem when it is not valid JSON.
static func parse(file: String,text: String,problems: Array[String]):
	var parser := JSON.new()
	if parser.parse(text)!=OK:
		problems.append("%s, line %d: this is not valid JSON (%s). Look for a missing comma, quote or bracket on that line or just before it." % [path(file),parser.get_error_line()+1,parser.get_error_message()])
		return null
	if not parser.data is Dictionary:
		problems.append("%s: the whole file must be one group in { }." % path(file))
		return null
	return parser.data

static func path(file: String) -> String:
	return "data/"+file+".json"

static func raw(file: String,sources: Dictionary,problems=null):
	if sources.has(file):
		return sources[file]
	if problems==null and _raw.has(file):
		return _raw[file]
	var found: Array[String] = []
	var full := FOLDER+file+".json"
	var result = null
	if not FileAccess.file_exists(full):
		found.append("%s: the file is missing." % path(file))
	else:
		result = parse(file,FileAccess.get_file_as_string(full),found)
	_raw[file] = result
	if problems!=null:
		problems.append_array(found)
	return result

static func build(file: String,sources: Dictionary,problems: Array[String]) -> Dictionary:
	var source = raw(file,sources,problems)
	if source==null:
		return {}
	if not source is Dictionary:
		problems.append("%s: the whole file must be one group in { }." % path(file))
		return {}
	var c := Checker.new(file,problems)
	match file:
		"names": return build_names(c,source)
		"residents": return build_residents(c,source,raw("names",sources))
		"teachers": return build_teachers(c,source,raw("residents",sources),raw("names",sources))
		"routines": return build_routines(c,source,raw("residents",sources))
		"needs": return build_needs(c,source,raw("residents",sources),raw("names",sources))
		"ember": return build_ember(c,source,raw("residents",sources),raw("names",sources))
		"wisp": return build_wisp(c,source)
		"weapons": return build_weapons(c,source,raw("teachers",sources),raw("creatures",sources),raw("residents",sources))
		"classes": return build_classes(c,source,raw("residents",sources),raw("teachers",sources))
		"earth": return build_earth(c,source,raw("residents",sources))
		"named": return build_named(c,source,raw("residents",sources),raw("items",sources),raw("creatures",sources))
		"moonlight": return build_moonlight(c,source,raw("residents",sources),raw("names",sources))
		"loans": return build_loans(c,source,raw("residents",sources))
		"strays": return build_strays(c,source,raw("residents",sources))
		"lucid": return build_lucid(c,source,raw("creatures",sources))
		"fallow": return build_fallow(c,source,raw("residents",sources))
		"sunfire": return build_sunfire(c,source)
		"upper": return build_upper(c,source)
		"refuge": return build_refuge(c,source,raw("residents",sources))
		"barley": return build_barley(c,source,raw("residents",sources),raw("creatures",sources),raw("names",sources))
		"supper": return build_supper(c,source,raw("residents",sources),raw("items",sources))
		"ailing": return build_ailing(c,source,raw("residents",sources),raw("names",sources))
		"hearsay": return build_hearsay(c,source,raw("residents",sources),raw("names",sources))
		"voices": return build_voices(c,source,raw("residents",sources),raw("names",sources),raw("making",sources))
		"making": return build_making(c,source)
		"items": return build_items(c,source,raw("residents",sources))
		"creatures": return build_creatures(c,source,raw("names",sources),raw("items",sources))
		"hints": return build_hints(c,source,raw("names",sources))
		"gates": return build_gates(c,source,raw("residents",sources),raw("names",sources))
		"landmarks": return build_landmarks(c,source,raw("names",sources))
		"books": return build_books(c,source,raw("names",sources))
		"maps": return build_maps(c,source,raw("residents",sources),raw("names",sources),raw("items",sources))
		"voyage": return build_voyage(c,source,raw("names",sources))
		"peoples": return build_peoples(c,source)
		"guises": return build_guises(c,source)
	problems.append("%s: no such data file." % path(file))
	return {}

# The passage from the mainland (0.58): words, how many rats and what the
# captain pays. Everything the game says must be there; names are filled in.
const VOYAGE := {"captain":["name","title","look","early","task","yes","how","learn","given","waiting","done","thanks","sunset","rest","port","hooded","jokes","asks_at_sea","asks_in_port","asks"],
	"barber":["name","title","look","early","hello","trim","style","mirror","fresh","suits","done","again","hooded","jokes","asks"],
	"choices":["yes","switch","sure","unsure","wonder","closet","ours","theirs","bye"],"washroom":["men","women","hello","wash","done","again","other","leave"],
	"closet":["title","empty","hello","wear","on","worn","hang","off","leave"],
	"bunk":["title","hello","sleep","stay","early"],"review":["title","hello","yes","change","how"],
	"gangway":["title","hello","yes","no","warning","early","wait"],"doors":["mess","passage","barber","stair","stores"],
	"steps":["wake","mess","barber","captain","rats","report","bunk","port","cloaked"]}
const ABOARD := ["one","build","name","title","look","hello","sure","good","knew","again","jokes","wish","back","talk","asks"]
# How somebody turns out against the cloak they came in, which all wear alike.
const BUILDS := ["short","even","tall"]
const VOYAGERS := ["human","elf","dwarf","halfling","zo","thoom","fen"]
const NUMBERS := ["no","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]

static func build_voyage(c: Checker,source: Dictionary,names) -> Dictionary:
	c.only(source,["about","ship","rats","pay","people","deck","sleep","welcome"]+VOYAGE.keys(),"the file")
	var out := {"ship":c.text(source,"ship","the file"),"rats":clampi(c.whole(source,"rats","the file",1),1,12),"pay":c.whole(source,"pay","the file",0)}
	if source.get("rats") is float and source.rats>12:
		c.say("rats: twelve is plenty.")
	var known := section(names,"places").duplicate()
	known.merge({"ship":out.ship,"rats":NUMBERS[out.rats],"pay":NUMBERS[out.pay] if out.pay<NUMBERS.size() else str(out.pay)},true)
	for who in ["captain","barber"]:
		known[who] = c.text(c.group(source,who,"the file"),"name",who)
	for part in VOYAGE:
		var group: Dictionary = c.group(source,part,"the file")
		c.only(group,VOYAGE[part],part)
		for key in VOYAGE[part]:
			c.missing(group,key,part)
		out[part] = filled(c,group,known,part)
		if "look" in VOYAGE[part]:
			out[part]["look"] = build_look(c,group,part)
	var aboard: Dictionary = c.group(source,"people","the file")
	c.only(aboard,VOYAGERS,"people")
	out["people"] = {}
	for id in VOYAGERS:
		var person: Dictionary = c.group(aboard,id,"people")
		c.only(person,ABOARD,"people "+id)
		for key in ABOARD:
			c.missing(person,key,"people "+id)
		if not person.get("build") in BUILDS:
			c.say('people %s: build should be one of %s.' % [id,", ".join(BUILDS)])
		var own: Dictionary = known.duplicate()
		own["people"] = person.get("one","")
		out.people[id] = filled(c,person,own,"people "+id)
		# As a man or a woman, by who is asking (voyage.gd muster).
		var looks: Dictionary = c.group(person,"look","people "+id)
		c.only(looks,["m","f"],"people "+id+" look")
		out.people[id]["look"] = {}
		for sex in ["m","f"]:
			var look := build_look(c,{"look":c.group(looks,sex,"people "+id+" look")},"people %s %s" % [id,sex])
			if look.body!=id+"_"+sex:
				c.say("people %s look: %s should have the body %s_%s." % [id,sex,id,sex])
			out.people[id].look[sex] = look
	for kind in ["hair","thoom","fen"]:
		if not out.barber.get("mirror") is Dictionary or not out.barber.mirror.get(kind) is String:
			c.say("barber: mirror needs a line for %s." % kind)
	for part in [out.captain,out.barber]+out.people.values():
		var jokes = part.get("jokes")
		if not jokes is Dictionary or not BUILDS.all(func(build): return jokes.get(build) is String):
			c.say("%s: jokes needs a line each for %s." % [part.get("name","someone"),", ".join(BUILDS)])
	# What the captain says at the rail is timed, a line to each quarter of it.
	if not out.captain.get("sunset") is Array or out.captain.sunset.size()!=4 or not out.captain.sunset.all(func(line): return line is String):
		c.say("captain: sunset needs four lines.")
		out.captain.sunset = ["","","",""]
	out["deck"] = filled(c,c.text(source,"deck","the file"),known,"deck")
	out["sleep"] = filled(c,source.get("sleep",[]),known,"sleep")
	out["welcome"] = filled(c,c.text(source,"welcome","the file"),known,"welcome")
	return out

# What somebody is born with (0.82, training.gd birth). Everybody has as much.
const INBORN := ["Endurance","Poise","Footwork","Aim","Dodge","Force","Renewal","Spirit","Flow","Mending","Solace"]
const CROSSING := ["news","ask","warns","go","stay","later"]
static func build_peoples(c: Checker,source: Dictionary) -> Dictionary:
	c.only(source,["about","online","hardly","born","crossing"],"the file")
	if not source.get("online") is bool:
		c.say("online should be true or false.")
	var out := {"online":source.get("online")==true,"hardly":c.text(source,"hardly","the file"),"born":{},"crossing":{}}
	var born: Dictionary = c.group(source,"born","the file")
	c.only(born,VOYAGERS,"born")
	for id in VOYAGERS:
		var d: Dictionary = c.group(born,id,"born")
		c.only(d,INBORN,"born "+id)
		var gifts := 0
		var short := 0
		var ranks := {}
		for skill in d:
			if not (d[skill] is float or d[skill] is int) or d[skill]!=floorf(d[skill]) or absf(d[skill])>30:
				c.say("born %s: %s should be a whole number of ranks, thirty at most." % [id,skill])
				continue
			ranks[skill] = int(d[skill])
			gifts += maxi(0,int(d[skill]))
			short -= mini(0,int(d[skill]))
		if [gifts,short]!=([20,0] if id=="human" else [40,20]):
			c.say("born %s: everybody has twenty ranks in all, 40 of gifts and 20 of shortfalls, or 20 and none for a human. This is %d and %d." % [id,gifts,short])
		out.born[id] = ranks
	var words: Dictionary = c.group(source,"crossing","the file")
	c.only(words,CROSSING,"crossing")
	for key in CROSSING:
		out.crossing[key] = c.text(words,key,"crossing")
	for line in [out.hardly]+out.crossing.values():
		if digits.search(line):
			c.say('"%s" should not show numbers.' % line)
	return out

# Every text in there with its names filled in, and a capital to start with.
static func filled(c: Checker,thing,known: Dictionary,where: String):
	if thing is String:
		var line: String = c.fill(thing,known,where)
		if line:
			line = line if where.get_slice(" ",where.get_slice_count(" ")-1) in ["one","look","body","build"] else line[0].to_upper()+line.substr(1)
		for stop in [". ","? ","! "]:
			var at := line.find(stop)
			while at>=0 and at+2<line.length():
				line = line.substr(0,at+2)+line[at+2].to_upper()+line.substr(at+3)
				at = line.find(stop,at+2)
		return line
	if thing is Array:
		return thing.map(func(t): return filled(c,t,known,where))
	if thing is Dictionary:
		var out := {}
		for key in thing:
			out[key] = filled(c,thing[key],known,where+" "+key) if key!="look" else thing[key]
		return out
	return thing

# Other files are only consulted when they could be read. Their own
# problems are reported against them, not repeated here.
static func section(other,key: String) -> Dictionary:
	if other is Dictionary and other.get(key) is Dictionary:
		return other[key]
	return {}

# The colours and patterns a traveller may choose (guise.gd). Each list keeps its
# order for good: a saved traveller remembers a place in it.
const GUISES := {"skins":1,"hides":3,"coats":3,"hairs":1,"crests":1,"eyes":1,"markings":1,"coat_patterns":0,"hide_patterns":0}
const GUISE_LISTS := {"skin":{"thoom":"hides","fen":"coats","":"skins"},"tone":{"thoom":"crests","":"hairs"},"eyes":{"":"eyes"},
	"pattern":{"thoom":"hide_patterns","fen":"coat_patterns"},"mark":{"thoom":"markings","fen":"markings"}}

static func build_guises(c: Checker,source: Dictionary) -> Dictionary:
	c.only(source,["about","offers","faces","ornaments","adorned"]+GUISES.keys(),"the file")
	var out := {}
	for list in GUISES:
		out[list] = []
		var rows = source.get(list)
		if not rows is Array or rows.is_empty() or rows.size()>255:
			c.say("%s should be a list of up to 255." % list)
			continue
		for i in rows.size():
			var row = rows[i]
			var tints: int = GUISES[list]
			var good: bool = row is Array and row.size()==1+maxi(tints,1) and row.all(func(v): return v is String and v!="")
			if good and tints>0:
				good = row.slice(1).all(func(v): return v.length()==6 and v.is_valid_hex_number())
			if not good:
				c.say("%s, number %d: should be a name and %s." % [list,i+1,"the name of its picture" if tints==0 else "a colour like \"b5501f\"" if tints==1 else "three colours like \"b5501f\""])
				row = ["?","808080"] if tints<2 else ["?","808080","808080","808080"]
			out[list].append(row)
	out["faces"] = {}
	var faces: Dictionary = c.group(source,"faces","the file")
	for body in faces:
		if not (body.get_slice("_",0) in VOYAGERS and body.get_slice("_",1) in ["m","f"] and body.get_slice_count("_")==2):
			c.say("faces: there is nobody called %s." % body)
			continue
		var rows := []
		for name in faces[body] if faces[body] is Array else []:
			if not name is String or name=="":
				c.say("faces %s, number %d: should be a name." % [body,rows.size()+1])
				name = "?"
			rows.append([name])
		if not faces[body] is Array or rows.size()>255:
			c.say("faces %s: should be a list of up to 255 names." % body)
		elif rows:
			out.faces[body] = rows
	# What is worn in the hair: a list of names, and who has which by number.
	out["ornaments"] = []
	var names = source.get("ornaments")
	if not names is Array or names.size()>255 or not names.all(func(name): return name is String and name!=""):
		c.say("ornaments should be a list of up to 255 names.")
	else:
		out.ornaments = names.map(func(name): return [name])
	out["adorned"] = {}
	var adorned: Dictionary = c.group(source,"adorned","the file")
	for body in adorned:
		var good: bool = adorned[body] is Array and adorned[body].all(func(n): return (n is int or n is float) and n==floorf(n) and n>=1 and n<=out.ornaments.size())
		if not (body.get_slice("_",0) in VOYAGERS and body.get_slice("_",1) in ["m","f"] and body.get_slice_count("_")==2):
			c.say("adorned: there is nobody called %s." % body)
		elif not good:
			c.say("adorned %s: should be numbers from the list of ornaments." % body)
		elif adorned[body]:
			out.adorned[body] = adorned[body].map(func(n): return int(n))
	var offers: Dictionary = c.group(source,"offers","the file")
	c.only(offers,VOYAGERS,"offers")
	out["offers"] = {}
	for who in VOYAGERS:
		var wants: Dictionary = c.group(offers,who,"offers")
		out.offers[who] = {}
		for field in wants:
			var lists: Dictionary = GUISE_LISTS.get(field,{})
			var list: String = lists.get(who,lists.get("",""))
			if list=="":
				c.say("offers %s: there is no %s to choose." % [who,field])
				continue
			var chosen := []
			for value in wants[field] if wants[field] is Array else []:
				if not value is float or value!=floorf(value) or value<1 or value>out[list].size() or int(value) in chosen:
					c.say("offers %s, %s: %s is not a number from 1 to %d, or is there twice." % [who,field,value,out[list].size()])
				else:
					chosen.append(int(value))
			out.offers[who][field] = chosen
	return out

static func build_names(c: Checker,source: Dictionary) -> Dictionary:
	c.only(source,["about","places","regions","peoples","creatures"],"the file")
	var out := {}
	var places: Dictionary = c.texts(source,"places","the file")
	var resolved := {}
	for id in places:
		resolved[id] = c.fill(places[id],places,'place "%s"' % id)
	out["places"] = resolved
	for group in ["regions","peoples","creatures"]:
		var entries: Dictionary = c.texts(source,group,"the file")
		var filled := {}
		for id in entries:
			filled[id] = c.fill(entries[id],places,'%s "%s"' % [group.trim_suffix("s"),id])
		out[group] = filled
	for group in ["places","regions","creatures"]:
		for id in NEEDED[group]:
			if source.get(group) is Dictionary and not out[group].has(id):
				c.say('%s: "%s" is missing. The game uses it, so keep the id and change only the words.' % [group,id])
	return out

# Lines that guide new travellers, keyed by id, with place names filled in.
static func build_hints(c: Checker,source: Dictionary,names) -> Dictionary:
	c.only(source,["about","hints"],"the file")
	var places := section(names,"places").duplicate()
	places.merge({"skill":"<skill>","teacher":"<teacher>"})     # said by wardrobe.gd warn_exhausted
	var lines: Dictionary = c.texts(source,"hints","the file")
	var out := {}
	for id in lines:
		if id not in NEEDED.hints:
			c.say('hint "%s" is not one the game shows.%s' % [id,c.guess(id,NEEDED.hints)])
			continue
		out[id] = c.fill(lines[id],places,'hint "%s"' % id).replace("<skill>","{skill}").replace("<teacher>","{teacher}")
	if source.get("hints") is Dictionary:
		for id in NEEDED.hints:
			if not lines.has(id):
				c.say('hints: "%s" is missing. The game shows it, so keep the id and change only the words.' % id)
	return out

static func hint(id: String) -> String:
	return data("hints").get(id,"")

# Somebody the game has made up: a body, the numbers a traveller picks at the
# barber's (guise.gd FIELDS) and the cloth they wear (garb.gd). A number left out is 0,
# a colour left out stays as painted.
static func build_look(c: Checker,d: Dictionary,where: String) -> Dictionary:
	var Guise = load("res://guise.gd")
	var look: Dictionary = c.group(d,"look",where)
	where += " look"
	c.only(look,["body","head","cloth","hat"]+WEAR.keys()+Guise.FIELDS,where)
	var body := c.text(look,"body",where)
	var bodies: Array = data("guises").faces.keys()
	if look.has("head"):
		return build_head(c,look,body,where)
	if body not in bodies:
		if look.has("body"):
			c.say('%s: body "%s" should be one of %s.' % [where,body,", ".join(bodies)])
		body = "human_m"
	var guise := []
	for field in Guise.FIELDS:
		guise.append(c.whole(look,field,where) if look.has(field) else 0)
	if guise[Guise.FACE]==0:
		c.say("%s: face is missing. The painted heads belong to nobody but travellers." % where)
	var worn: Array = Guise.tidy(body,guise)
	for i in guise.size():
		if worn[i]!=guise[i]:
			c.say("%s: %s %d does not go with this body, face or hair (docs/looks.md)." % [where,Guise.FIELDS[i],guise[i]])
	var cloth := build_cloth(c,look,body,where)
	# A kind of hat, its colour and its band's.
	if look.has("hat"):
		var hat = look.hat
		if not hat is Array or hat.size()<2 or hat.size()>3 or hat[0] not in HATS or not hat.slice(1).all(func(h): return h is String and Color.html_is_valid(h)):
			c.say('%s: hat should be one of %s and a colour or two, like ["straw", "b98f4a", "7a2c22"].' % [where,", ".join(HATS)])
		elif body.begins_with("thoom"):
			c.say("%s: a Frosk has eyes where a hat would go." % where)
		else:
			cloth["hat"] = hat
	return {"body":body,"guise":worn,"cloth":cloth}

# Somebody with a head of their own. Their guise is only what else is known of them, as of a Human man.
static func build_head(c: Checker,look: Dictionary,body: String,where: String) -> Dictionary:
	var Guise = load("res://guise.gd")
	var head := c.text(look,"head",where)
	if not HEADS.has(head):
		c.say('%s: head "%s" should be one of %s.' % [where,head,", ".join(HEADS.keys())])
		return {"body":"human_m","guise":Guise.plain("human_m"),"cloth":{"outer":"555555"}}
	if body!=HEADS[head]:
		c.say('%s: the head "%s" goes on the body %s.' % [where,head,HEADS[head]])
	c.only(look,["body","head","hair","tone","skin","eyes","cloth"]+WEAR.keys(),where)
	var cloth := build_cloth(c,look,HEADS[head],where)
	cloth["head"] = head
	# Another hairstyle, colour, skin or eyes than they come with, of those a Human man may have.
	var guise: Array = Guise.plain("human_m")
	for field in [Guise.HAIR,Guise.TONE,Guise.SKIN,Guise.EYES]:
		var wanted: int = c.whole(look,Guise.FIELDS[field],where) if look.has(Guise.FIELDS[field]) else 0
		if wanted in Guise.offers("human_m",field) or field==Guise.HAIR and Guise.Hair.fitting("human_m",wanted)>0:
			guise[field] = wanted
		else:
			c.say("%s: %s %d does not go with this head (docs/looks.md)." % [where,Guise.FIELDS[field],wanted])
	return {"body":HEADS[head],"guise":guise,"cloth":cloth}

static func build_cloth(c: Checker,look: Dictionary,body: String,where: String) -> Dictionary:
	var cloth: Dictionary = c.texts(look,"cloth",where)
	c.only(cloth,CLOTH,where+" cloth")
	c.missing(cloth,"outer",where+" cloth")
	for part in cloth:
		if not Color.html_is_valid(cloth[part]):
			c.say('%s cloth: "%s" should be a colour like "a55836".' % [where,part])
	for wear in WEAR:
		if look.get(wear,false)==true:
			if body not in WEAR[wear]:
				c.say("%s: %s are only painted for %s." % [where,wear," and ".join(WEAR[wear])])
			else:
				cloth[wear] = true
	return cloth

static func build_residents(c: Checker,source: Dictionary,names) -> Dictionary:
	c.only(source,["about","residents"],"the file")
	var places := section(names,"places")
	var people: Dictionary = c.group(source,"residents","the file")
	var out := {}
	for id in people:
		var where := 'resident "%s"' % id
		var d = people[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["title","place","size","hello","topics","look","wears","kit","waiting","apart","sits","shivers","drives","perch","naps"],where)
		var person := {}
		person["title"] = c.text(d,"title",where)
		# Made, but not in the world yet: no place and nothing to say (residents.gd placed()).
		if d.get("waiting",false)==true:
			c.only(d,["title","size","look","waiting"],where)
			person["look"] = build_look(c,d,where)
			var large: Array = c.numbers(d,"size",3,where) if d.has("size") else [1,1,1]
			person["size"] = Vector3(large[0],large[1],large[2]) if large.size()==3 else Vector3.ONE
			out[id] = person
			continue
		# A resident marker on a workshop tile can give the place instead.
		if d.has("place") or not placed_on_tile(id):
			person["place"] = c.point(d,"place",where)
		var size: Array = c.numbers(d,"size",3,where) if d.has("size") else [1,1,1]
		person["size"] = Vector3(size[0],size[1],size[2]) if size.size()==3 else Vector3.ONE
		# drives: on the road by the clock, and none of folk.gd's (coach.gd).
		for key in ["sits","shivers","drives"]:
			person[key] = d.get(key,false)
			if not person[key] is bool:
				c.wrong(where,key,"true or false",person[key])
				person[key] = false
		# perch: metres above the ground under them, for somebody on a bench or a roof.
		# naps: from this hour to that one they sit asleep where they are (0 to 24: always).
		person["perch"] = c.number(d,"perch",where,0,12) if d.has("perch") else 0.0
		person["naps"] = c.numbers(d,"naps",2,where) if d.has("naps") else []
		# Someone apart is never spoken to, so there is nothing to answer.
		person["apart"] = d.get("apart",false)
		if not person.apart is bool:
			c.wrong(where,"apart","true or false",person.apart)
			person.apart = false
		if person.apart and (d.has("hello") or d.has("topics")):
			c.say('%s: nobody can speak to someone apart, so "hello" and "topics" are never heard. Put what they mutter under asides in voices.json.' % where)
		person["hello"] = "" if person.apart else c.fill(c.text(d,"hello",where),places,where+" hello")
		var topics: Dictionary = {} if person.apart else c.texts(d,"topics",where)
		var filled := {}
		for topic in topics:
			filled[topic] = c.fill(topics[topic],places,'%s topic "%s"' % [where,topic])
		person["topics"] = filled
		# 0.48: what they carry, for those who stand guard (kit.gd).
		if d.has("kit"):
			person["kit"] = c.text(d,"kit",where)
			if person.kit not in KITS:
				c.say('%s: kit "%s" is not something they can carry. Use one of %s.' % [where,person.kit,", ".join(KITS)])
		person["look"] = build_look(c,d,where)
		# 0.48: things a traveller can own too. Whoever wears a shirt of their
		# own also carries a sword, as travellers do (traveler.gd dress).
		if d.has("wears"):
			var wears: Dictionary = c.texts(d,"wears",where)
			c.only(wears,["Head","Shirt","Pants","Boots"],where+" wears")
			var items := section(raw("items",{}),"items")
			for slot in wears:
				if not items.has(wears[slot]) or items[wears[slot]].get("slot")!=slot:
					c.say('%s wears "%s", which is not something for %s in items.json.%s' % [where,wears[slot],slot,c.guess(wears[slot],items.keys())])
			person["wears"] = wears
		out[id] = person
	if source.get("residents") is Dictionary:
		for id in NEEDED.residents:
			if not out.has(id):
				c.say('resident "%s" is missing. The game refers to them by this id.' % id)
		if out.has("ash") and source.residents.ash.get("topics") is Dictionary and ERRAND_TOPIC not in out.ash.topics:
			c.say('resident "ash": keep the topic "%s". The madder-root errand starts there; change its answer freely.' % ERRAND_TOPIC)
	return out

# 0.48: guarded gates (toll.gd).
static func build_gates(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","gates"],"the file")
	var people := section(residents,"residents")
	var places := section(names,"places")
	var gates: Dictionary = c.group(source,"gates","the file")
	var out := {}
	for id in gates:
		var where := 'gate "%s"' % id
		var d = gates[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		var lines := ["wave","halt","paid","used","ask","offer","thanks","poor"]
		c.only(d,["ranks","toll","keeper","takes","judged"]+lines,where)
		var gate := {"ranks":c.whole(d,"ranks",where),"toll":c.whole(d,"toll",where),"keeper":c.text(d,"keeper",where),"takes":[],"judged":[]}
		for who in [gate.keeper]+(d.takes if d.get("takes") is Array else []):
			if not people.has(who):
				c.say('%s: "%s" is not in data/residents.json.' % [where,who])
		if d.get("takes") is Array:
			gate.takes = d.takes
		for key in lines:
			gate[key] = c.fill(c.text(d,key,where).replace("{toll}",str(gate.toll)),places,where+" "+key)
		var last := -1.0
		for pair in (d.judged if d.get("judged") is Array else []):
			if not (pair is Array and pair.size()==2 and pair[0] is float and pair[1] is String) or pair[0]<=last:
				c.say('%s judged: each line is [share, "words"], with the shares rising from 0.' % where)
				continue
			if RegEx.create_from_string("\\d").search(pair[1]):
				c.say('%s judged: say it without numbers. Players are never told their ranks.' % where)
			last = pair[0]
			gate.judged.append([pair[0],c.fill(pair[1],places,where+" judged")])
		if gate.judged.is_empty() or gate.judged[0][0]>0:
			c.say('%s judged: the first line should start at 0.' % where)
		out[id] = gate
	return out

# 0.48: the places the development panel lists in solo play (landmarks.gd).
const WAITING := ["canoe","river","narrows","crosswind","refuge"]   # what a stop may have waiting there (coast.gd go_see)
static func build_landmarks(c: Checker,source: Dictionary,names) -> Dictionary:
	c.only(source,["about","groups"],"the file")
	var places := section(names,"places")
	var groups := []
	for d in (source.groups if source.get("groups") is Array else []):
		if not (d is Dictionary and d.get("title") is String and d.get("stops") is Array):
			c.say('each group needs a "title" and its "stops".')
			continue
		c.only(d,["title","stops"],'group "%s"' % d.title)
		var stops := []
		for stop in d.stops:
			if not (stop is Array and stop.size() in [3,4] and (stop.size()==3 or stop[3] in WAITING) and stop[0] is String and stop[1] is float and stop[2] is float):
				c.say('group "%s": each stop is ["what the list says", metres east, metres north], and perhaps "canoe", "river", "narrows", "crosswind" or "refuge".' % d.title)
				continue
			var label: String = c.fill(stop[0],places,'landmark "%s"' % stop[0])
			stops.append([label.left(1).to_upper()+label.substr(1),Vector2(stop[1],stop[2]),stop[3] if stop.size()==4 else ""])
		groups.append({"title":c.fill(d.title,places,'group "%s"' % d.title),"stops":stops})
	if groups.is_empty():
		c.say('"groups" needs at least one group.')
	return {"groups":groups}

# 0.43: where residents go through the day (folk.gd).
const SPOT_MANNERS := ["up","line","still","bench","chair","bed"]
static func build_routines(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","spots","residents"],"the file")
	var known := section(residents,"residents")
	var out := {"spots":{},"residents":{}}
	var spots: Dictionary = c.group(source,"spots","the file")
	for id in spots:
		var where := 'spot "%s"' % id
		if id=="home":
			c.say('%s: "home" always means a resident\'s own marker. Call this spot something else.' % where)
		var v = spots[id]
		var manner := ""
		if v is Array and v.size()==5 and v[4] is String and v[4] in SPOT_MANNERS:
			manner = v[4]
			v = v.slice(0,4)
		if not v is Array or v.size() not in [2,4] or v.any(func(n): return not (n is float or n is int)):
			c.wrong(where,"at","[east, north] or [east, north, look east, look north], with \"up\" after that for someone who looks at the sky, \"line\" for someone who sits and fishes there, or \"still\", \"bench\", \"chair\" or \"bed\"",v)
			continue
		out.spots[id] = {"at":Vector2(v[0],v[1])}
		if v.size()==4:
			out.spots[id].face = Vector2(v[2],v[3])
			out.spots[id].manner = manner
	var people: Dictionary = c.group(source,"residents","the file")
	for id in people:
		var where := 'routine "%s"' % id
		if residents is Dictionary and not known.has(id):
			c.say('%s: there is no resident with this id in residents.json.%s' % [where,c.guess(id,known.keys())])
		if not people[id] is Array or people[id].is_empty():
			c.say('%s should be a list of hours in [ ].' % where)
			continue
		var hours := []
		var last := -1.0
		for entry in people[id]:
			if not entry is Dictionary:
				c.say('%s: each hour should be a group in { }.' % where)
				continue
			c.only(entry,["from","at","linger","potter","stray","over"],where)
			var from := c.number(entry,"from",where,0,24)
			if from<=last:
				c.say('%s: hours should run from early to late. %s comes after %s.' % [where,str(from),str(last)])
			last = from
			var at = entry.get("at",["home"])
			if not at is Array or at.is_empty() or at.any(func(n): return not n is String):
				c.wrong(where,"at",'a list of spots like ["home", "well"]',at)
				at = ["home"]
			var over := c.text(entry,"over",where) if entry.has("over") else ""
			for name in at+([over] if over else []):
				if name!="home" and not spots.has(name):
					c.say('%s: there is no spot "%s".%s' % [where,name,c.guess(name,spots.keys()+["home"])])
			var linger: Array = c.numbers(entry,"linger",2,where) if entry.has("linger") else [50.0,120.0]
			if linger.size()==2 and (linger[0]<5 or linger[1]<linger[0]):
				c.say('%s: linger is the shortest and longest stay in seconds, like [50, 120].' % where)
			hours.append({"from":from,"spots":at,"linger":linger if linger.size()==2 else [50.0,120.0],
				"potter":c.number(entry,"potter",where,0,12) if entry.has("potter") else 0.0,
				"stray":c.number(entry,"stray",where,0,6) if entry.has("stray") else 0.0,"over":over})
		out.residents[id] = hours
	return out

# 0.43: how residents vary what they say (voices.gd).
const PERIODS := ["dawn","day","dusk","night"]
const MOODS := ["any","dawn","day","dusk","night","hurt","Fighter","Healer"]
# What the world remembers of what travellers did, and the words each may use.
const NEWS := {"field":["who"],"bottom":["who"],"joined":["who"],"raised":["who","helper"],"fell":["who"],"hunt":["who","beast"],"pledge":["who","role"]}
const LINE := 200          # letters that fit the conversation panel
const SPOKEN := 80         # and a speech bubble
const AILING_MOST := 6     # small lights at the font that can be told from each other (beckons.gd)

static func build_voices(c: Checker,source: Dictionary,residents,names,making) -> Dictionary:
	c.only(source,["about","soon","unsure","greetings","topics","asides","exchanges","news"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var out := {"greetings":{},"topics":{},"asides":{},"exchanges":[],"news":{}}
	for key in ["soon","unsure"]:
		out[key] = c.lines(source,key,"the file",LINE,places)
	var someone := func(id,where):
		if residents is Dictionary and not known.has(id):
			c.say('%s: there is no resident with this id in residents.json.%s' % [where,c.guess(id,known.keys())])
	var greetings: Dictionary = c.group(source,"greetings","the file")
	for id in greetings:
		var where := 'greetings "%s"' % id
		someone.call(id,where)
		var g: Dictionary = c.group(greetings,id,where)
		c.only(g,MOODS,where)
		out.greetings[id] = {"any":c.lines(g,"any",where,LINE,places)}
		for mood in MOODS.slice(1):
			if g.has(mood):
				out.greetings[id][mood] = c.lines(g,mood,where,LINE,places)
	var topics: Dictionary = c.group(source,"topics","the file")
	for id in topics:
		var where := 'topics "%s"' % id
		someone.call(id,where)
		var asked: Dictionary = c.group(topics,id,where)
		out.topics[id] = {}
		for question in asked:
			var real := section(known.get(id,{}),"topics")
			if residents is Dictionary and not real.has(question):
				c.say('%s: "%s" is not a question this resident is asked in residents.json.%s' % [where,question,c.guess(question,real.keys())])
			out.topics[id][question] = c.lines(asked,question,where,LINE+30,places)
	var asides: Dictionary = c.group(source,"asides","the file")
	for id in asides:
		someone.call(id,'asides "%s"' % id)
		out.asides[id] = build_asides(c,asides,id,places)
	if not source.get("exchanges") is Array:
		c.say('exchanges should be a list in [ ].')
	else:
		for i in source.exchanges.size():
			var where := "exchange %d" % (i+1)
			var e = source.exchanges[i]
			if not e is Dictionary or not e.get("lines") is Array or e.lines.is_empty():
				c.say('%s should be a group with "lines", each like ["host", "Another?"].' % where)
				continue
			c.only(e,["when","lines"],where)
			var when = e.get("when",[])
			if not when is Array or when.any(func(p): return p not in PERIODS):
				c.wrong(where,"when","a list from "+", ".join(PERIODS),when)
				when = []
			var lines := []
			for pair in e.lines:
				if not pair is Array or pair.size()!=2 or not pair[0] is String or not pair[1] is String:
					c.say('%s: each line should be like ["host", "Another?"].' % where)
					continue
				someone.call(pair[0],where)
				if pair[1].length()>SPOKEN:
					c.say('%s: "%s…" is too long for a speech bubble. Keep it under %d letters.' % [where,pair[1].left(24),SPOKEN])
				lines.append([pair[0],c.fill(pair[1],places,where)])
			out.exchanges.append({"when":when,"lines":lines})
	var news: Dictionary = c.group(source,"news","the file")
	# And what an activity says is worth talking about (making.json news).
	var told: Dictionary = NEWS.duplicate()
	for activity in section(making,"kinds").values():
		told.merge(section(activity,"news"))
	c.only(news,told.keys(),"news")
	for kind in told:
		var words := places.duplicate()
		for word in told[kind]:
			words[word] = "<"+word+">"
		out.news[kind] = c.lines(news,kind,"news",LINE-30,words).map(func(line):
			for word in told[kind]:
				line = line.replace("<"+word+">","{"+word+"}")
			return line)
	return out

# A line to nobody is text, or {"say": ..., "when": ...} for one that is only true
# at certain moments (voices.gd fits). Months go by the figures of zodiac.json.
const WHEN := ["time","hours","moon","up","season","month","clear","bailiff"]
static func build_asides(c: Checker,asides: Dictionary,id: String,places: Dictionary) -> Array:
	var where := 'asides "%s"' % id
	if not asides[id] is Array or not asides[id].any(func(one): return one is Dictionary):
		return c.lines(asides,id,"asides",SPOKEN,places)
	var known := {"time":PERIODS,"moon":Clock.PHASES,"season":Clock.SEASONS,"month":Clock.SIGNS.map(func(s): return s.name)}
	var out := []
	for one in asides[id]:
		var say: Array = c.lines({"line":[one.get("say") if one is Dictionary else one]},"line",where,SPOKEN,places)
		if not one is Dictionary:
			out.append(say[0])
			continue
		c.only(one,["say","when"],where)
		var spoken := '%s, "%s"' % [where,say[0]]
		var given: Dictionary = c.group(one,"when",spoken)
		c.only(given,WHEN,spoken)
		if given.is_empty():
			c.say('%s: "when" is empty. For a line that fits at any time, write only the line.' % spoken)
		var when := {}
		for key in given:
			var v = given[key]
			if key in known:
				if not v is Array or v.is_empty() or v.any(func(word): return word not in known[key]):
					c.wrong(spoken,key,"a list from "+", ".join(known[key]),v)
					continue
				when[key] = v.map(func(word): return known[key].find(word)) if key=="month" else v
			elif key=="hours":
				var span: Array = c.numbers(given,key,2,spoken)
				if span.size()!=2 or span.any(func(h): return h<0 or h>24):
					c.wrong(spoken,key,"two hours from 0 to 24, such as [21, 4]",v)
					continue
				when[key] = span
			elif key in WHEN:
				if not v is bool:
					c.wrong(spoken,key,"true or false",v)
					continue
				when[key] = v
		out.append({"say":say[0],"when":when})
	return out

# 0.62: the small things people in Pebblewick are missing (needs.gd).
const NEED := ["thing","title","mutters","tell","give","thanks"]
static func build_needs(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","each_day","question","nothing","done","late","residents","quiet"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var out := {"each_day":c.whole(source,"each_day","the file",1),"question":c.text(source,"question","the file"),"late":c.text(source,"late","the file"),"residents":{}}
	for key in ["nothing","done"]:
		out[key] = c.lines(source,key,"the file",LINE,places)
	var things := []
	var people: Dictionary = c.group(source,"residents","the file")
	if people.size()<out.each_day:
		c.say('"each_day" is %d, but only %d people are listed.' % [out.each_day,people.size()])
	for id in people:
		var where := 'resident "%s"' % id
		if residents is Dictionary and not known.has(id):
			c.say('%s: there is no resident with this id in residents.json.%s' % [where,c.guess(id,known.keys())])
		var person: Dictionary = c.group(people,id,"residents")
		c.only(person,["slips","needs"],where)
		var made := {"slips":c.lines(person,"slips",where,LINE,places),"needs":[]}
		if not person.get("needs") is Array or person.needs.is_empty():
			c.say('%s: "needs" should be a list with at least one thing in it.' % where)
			continue
		for i in person.needs.size():
			var at := "%s, need %d" % [where,i+1]
			var n = person.needs[i]
			if not n is Dictionary:
				c.say("%s should be a group in { }." % at)
				continue
			var lies: bool = n.has("places")
			c.only(n,NEED+(["look","color","places","found"] if lies else ["from","ask","handed"]),at)
			var need := {}
			for key in ["thing","title","tell","give"]+(["look","color","found"] if lies else ["from","ask","handed"]):
				need[key] = c.fill(c.text(n,key,at),places,at)
			need.mutters = c.lines(n,"mutters",at,SPOKEN,places)
			need.thanks = c.lines(n,"thanks",at,LINE,places)
			if need.thing in things:
				c.say('%s: "%s" is used twice. Give every thing an id of its own.' % [at,need.thing])
			things.append(need.thing)
			if lies:
				if not need.look in LOOKS:
					c.wrong(at,"look","one of "+", ".join(LOOKS),need.look)
				if not Color.html_is_valid(need.color):
					c.wrong(at,"color",'a colour like "9a6a2c"',need.color)
				need.places = []
				if not n.places is Array or n.places.is_empty():
					c.say('%s: "places" should be a list, each like [1291, 3925, "At the end of the pier."].' % at)
				else:
					for p in n.places:
						if not p is Array or p.size()!=3 or not (p[0] is float or p[0] is int) or not (p[1] is float or p[1] is int) or not p[2] is String:
							c.say('%s: each place should be like [1291, 3925, "At the end of the pier."].' % at)
							continue
						need.places.append([float(p[0]),float(p[1]),c.fill(p[2],places,at)])
						if (need.tell+" "+p[2]).length()>LINE+30:
							c.say('%s: "tell" and "%s…" together are too long to be read. Keep them under %d letters.' % [at,p[2].left(20),LINE+30])
			elif not people.has(need.from) or need.from==id:
				c.say('%s: "from" should be somebody else in this file.%s' % [at,c.guess(need.from,people.keys())])
			for line in need.thanks:
				for slip in made.slips:
					if (line+" "+slip).length()>LINE+40:
						c.say('%s: "%s…" and "%s…" are said together and are too long. Keep them under %d letters.' % [at,line.left(16),slip.left(16),LINE+40])
			made.needs.append(need)
		out.residents[id] = made
	# Somebody who is always missing something and never says so.
	var q: Dictionary = c.group(source,"quiet","the file")
	c.only(q,["resident","after","thing","title","from","ask","handed","give","thanks","sits","slips"],"quiet")
	var quiet := {"after":c.whole(q,"after","quiet"),"sits":c.number(q,"sits","quiet",0,600),
		"thanks":c.lines(q,"thanks","quiet",LINE,places),"slips":c.lines(q,"slips","quiet",LINE,places)}
	for key in ["resident","thing","title","from","ask","handed","give"]:
		quiet[key] = c.fill(c.text(q,key,"quiet"),places,"quiet")
	for key in ["resident","from"]:
		if residents is Dictionary and not known.has(quiet[key]):
			c.say('quiet: "%s" is "%s", but there is no resident with this id.%s' % [key,quiet[key],c.guess(quiet[key],known.keys())])
	if people.has(quiet.resident):
		c.say('quiet: "%s" is also under residents. They can only be in one of the two.' % quiet.resident)
	if quiet.thing in things:
		c.say('quiet: "%s" is used twice. Give every thing an id of its own.' % quiet.thing)
	for line in quiet.thanks:
		for slip in quiet.slips:
			if (line+" "+slip).length()>LINE+40:
				c.say('quiet: "%s…" and "%s…" are said together and are too long. Keep them under %d letters.' % [line.left(16),slip.left(16),LINE+40])
	out["quiet"] = quiet
	return out

# 0.62: the coal, and what is said while it is lit (coal.gd, sunglass.gd).
const CALLS := ["begin","cloud","clear","up","down","half","nearly","lit","cold","night"]
static func build_ember(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","enough","coal","sella","keeper","done","done_fighter","helped","dulled","again"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var out := {"enough":c.whole(source,"enough","the file",1),"coal":[],"sella":{},"keeper":{}}
	for key in ["done","done_fighter","helped","dulled"]:
		out[key] = c.fill(c.text(source,key,"the file"),places,"the file")
	if not source.get("coal") is Array or source.coal.size()!=out.enough+1:
		c.say('"coal" should be a list with one entry more than "enough", which is %d.' % out.enough)
	for i in source.coal.size() if source.get("coal") is Array else 0:
		var where := "coal, step %d" % (i+1)
		var step = source.coal[i]
		if not step is Dictionary:
			c.say("%s should be a group in { }." % where)
			step = {}
		c.only(step,["title","feels"],where)
		out.coal.append({"title":c.text(step,"title",where),"feels":c.fill(c.text(step,"feels",where),places,where)})
	var sella: Dictionary = c.group(source,"sella","the file")
	var fighter := ["asks_fighter","gives_fighter","grow","grown","asks_low","low"]
	c.only(sella,["gives","knows","handed","waits","ready","spring","lit","terms","dark"]+fighter,"sella")
	for key in ["gives","knows","handed","ready","spring","lit","terms","dark"]+fighter:
		out.sella[key] = c.fill(c.text(sella,key,"sella"),places,"sella")
	out.sella["waits"] = c.lines(sella,"waits","sella",LINE,places)
	if out.sella.waits.size()!=out.enough:
		c.say('sella: "waits" should have %d lines, one for each step before the coal is awake.' % out.enough)
	var keeper: Dictionary = c.group(source,"keeper","the file")
	var said := ["warm","chilly","golden","dark","how","told","ask","cold","night","cloud","busy","yes"]
	c.only(keeper,said+["resident","calls","wait"],"keeper")
	var words := places.duplicate()
	words["wait"] = "<wait>"
	for key in said+["resident"]:
		out.keeper[key] = c.fill(c.text(keeper,key,"keeper"),words if key=="night" else places,"keeper").replace("<wait>","{wait}")
	# From so many minutes on, how long it is until morning.
	out.keeper["wait"] = build_steps(c,keeper,"wait","keeper")
	if residents is Dictionary and not known.has(out.keeper.resident):
		c.say('keeper: there is no resident "%s" in residents.json.%s' % [out.keeper.resident,c.guess(out.keeper.resident,known.keys())])
	for group in [out.sella,out.keeper]:
		for key in group:
			if group[key] is String and group[key].length()>LINE+10:
				c.say('"%s…" is too long to be read. Keep it under %d letters.' % [group[key].left(24),LINE])
	var again: Dictionary = c.group(source,"again","the file")
	c.only(again,["out","cold","given","gave","lamp"],"again")
	out["again"] = {}
	for key in ["out","cold","given","gave","lamp"]:
		out.again[key] = c.fill(c.text(again,key,"again"),places,"again")
	var calls: Dictionary = c.group(keeper,"calls","keeper")
	c.only(calls,CALLS,"keeper calls")
	out.keeper["calls"] = {}
	for key in CALLS:
		out.keeper.calls[key] = c.lines(calls,key,"keeper calls",SPOKEN,places)
	return out

# Borrowing from the Sun and the Moon, and paying it back (loan.gd). Spoilers.
const LOANS := {"kindle":["role","more","slower","begins","over","again","paid"]+LENT,"flourish":["role","begins","mended","again","hand"]+LENT}
const LENT := ["teacher","ask","says","yes","learned","soon","wrong","halfway"]
static func build_loans(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","lasts","owes","half","owes_half","whole_from","from","busy","loans"],"the file")
	var out := {"lasts":c.number(source,"lasts","the file",1,120),"owes":c.number(source,"owes","the file",1,600),
		"half":c.number(source,"half","the file",0,1),"owes_half":c.number(source,"owes_half","the file",1,600),"whole_from":c.number(source,"whole_from","the file",0,1),"from":c.whole(source,"from","the file",0),"busy":c.text(source,"busy","the file"),"loans":{}}
	var known := section(residents,"residents")
	var loans: Dictionary = c.group(source,"loans","the file")
	c.only(loans,LOANS.keys(),"loans")
	for id in LOANS:
		var one: Dictionary = c.group(loans,id,"loans")
		c.only(one,LOANS[id]+["quest"],id)
		out.loans[id] = {"quest":one.get("quest")==true}
		if not one.get("quest") is bool:
			c.say('%s: "quest" should be true or false.' % id)
		for key in LOANS[id]:
			out.loans[id][key] = c.number(one,key,id,0,3) if key=="more" else c.number(one,key,id,.05,1) if key=="slower" else c.text(one,key,id)
		if out.loans[id].role not in ["Fighter","Healer"]:
			c.say('%s: "role" should be Fighter or Healer.' % id)
		if residents is Dictionary and not known.has(out.loans[id].teacher):
			c.say('%s: there is no resident "%s" in residents.json.%s' % [id,out.loans[id].teacher,c.guess(out.loans[id].teacher,known.keys())])
	return out

# Friends who walk along in their sleep (server/lucid.gd).
const LUCID := ["together","together_dev","near","a_day","day_most","rest","stays","waits","lead","lead_rest","reach","wakes","wakes_dev","almost","over","both"]
const LUCID_LINES := ["comes","goes","none","already","stranger","new","own","awake","woke","full","danger","down","tired","fallen","lost","behind","leads","opens","start","sleepy","hands","apart","stirs","almost","near","door","under","earth","settles","dreamt","crowd","learned"]
static func build_lucid(c: Checker,source: Dictionary,creatures) -> Dictionary:
	c.only(source,["about","most","places","milestones","whole","whole_most","lines"]+LUCID,"the file")
	var out := {"most":c.whole(source,"most","the file",0),"places":c.whole(source,"places","the file",0),"milestones":[],"whole":[],"whole_most":c.number(source,"whole_most","the file",0,1),"lines":{}}
	for key in LUCID:
		out[key] = c.number(source,key,"the file",0,86400)
	var known := section(creatures,"creatures").keys()
	for kind in section(creatures,"creatures").values():
		if kind is Dictionary and kind.get("variants") is Dictionary:
			known += kind.variants.keys()
	for one in source.get("milestones") if source.get("milestones") is Array else []:
		if not one is Dictionary:
			c.say("milestones: every milestone should be a group in { }.")
			continue
		c.only(one,["falls","people"],"milestones")
		var id := c.text(one,"falls","milestones")
		out.milestones.append({"falls":id,"people":c.whole(one,"people","milestones",1)})
		if creatures is Dictionary and id not in known:
			c.say('milestones: there is no creature "%s" in creatures.json.%s' % [id,c.guess(id,known)])
	for skill in source.get("whole") if source.get("whole") is Array else []:
		if skill is String:
			out.whole.append(skill)
		else:
			c.say('"whole" should be a list of skills in quotes.')
	var lines: Dictionary = c.group(source,"lines","the file")
	c.only(lines,LUCID_LINES,"lines")
	for key in LUCID_LINES:
		out.lines[key] = c.text(lines,key,"lines")
	return out

# Where nobody can be dreamt of (fallow.gd).
static func build_fallow(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","at","part","a_day","keeps","day_dev","lines","remarks"],"the file")
	var out := {"at":c.point(source,"at","the file"),"part":c.number(source,"part","the file",0,1),"a_day":c.number(source,"a_day","the file",0,1),
		"keeps":c.number(source,"keeps","the file",0,365),"day_dev":c.number(source,"day_dev","the file",1,86400),"lines":{},"remarks":[]}
	var lines: Dictionary = c.group(source,"lines","the file")
	var said := ["in","torch","ember","glow","woke","settled","quit"]
	c.only(lines,said,"lines")
	for key in said:
		out.lines[key] = c.text(lines,key,"lines")
	for r in source.get("remarks") if source.get("remarks") is Array else []:
		if not r is Dictionary:
			c.say("each of the remarks should be a group in { }.")
			continue
		c.only(r,["who","after","line"],"remarks")
		var one := {"who":c.text(r,"who","remarks"),"after":c.text(r,"after","remarks"),"line":c.text(r,"line","remarks")}
		if residents is Dictionary and not section(residents,"residents").has(one.who):
			c.say('remarks: there is no resident "%s" in residents.json.%s' % [one.who,c.guess(one.who,section(residents,"residents").keys())])
		if one.after not in ["dreamt","lain"]:
			c.say('remarks: "after" should be dreamt or lain, not "%s".' % one.after)
		if out.remarks.any(func(other): return other.who==one.who):
			c.say('remarks: "%s" is there twice. Each of them says one thing.' % one.who)
		if digits.search(one.line):
			c.say('remarks: "%s" should not show numbers.' % one.line)
		out.remarks.append(one)
	return out

# The lost lights a healer brings home (strays.gd). Spoilers.
const STRAYS := ["dark","seen","joins","still","behind","ahead","rests","home","peace"]
static func build_strays(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","keeper","words","lights"]+STRAYS,"the file")
	var known := section(residents,"residents")
	var out := {"keeper":c.text(source,"keeper","the file"),"words":{},"lights":[]}
	for key in STRAYS:
		out[key] = c.number(source,key,"the file",.1,100)
	if residents is Dictionary and not known.has(out.keeper):
		c.say('there is no resident "%s" in residents.json.%s' % [out.keeper,c.guess(out.keeper,known.keys())])
	var words: Dictionary = c.group(source,"words","the file")
	c.only(words,["tells","again","hides","gone","dawn","home","counts"],"words")
	for key in ["tells","again","hides","gone","dawn","home"]:
		out.words[key] = c.text(words,key,"words")
	out.words["counts"] = words.get("counts",[])
	if not source.get("lights") is Array or source.lights.is_empty():
		c.say('"lights" should be a list with at least one light in it.')
		return out
	if not out.words.counts is Array or out.words.counts.size()!=source.lights.size():
		c.say('words: "counts" needs one line for each light.')
	for one in source.lights:
		if not one is Dictionary:
			c.say("lights: every light should be a group in { }.")
			continue
		var where := 'light "%s"' % one.get("id","")
		c.only(one,["id","ask","says","joined","way","notices"],where)
		var made := {"way":[],"notices":[]}
		for key in ["id","ask","says","joined"]:
			made[key] = c.text(one,key,where)
		for step in one.get("way") if one.get("way") is Array else []:
			if step is Array and step.size()==2:
				made.way.append(Vector2(step[0],step[1]))
		if made.way.size()<2 or made.way.size()!=one.way.size():
			c.say('%s: "way" should be a list of places, [east, north], at least two.' % where)
		for n in one.get("notices") if one.get("notices") is Array else []:
			if residents is Dictionary and not known.has(n.get("who","")):
				c.say('%s: there is no resident "%s" in residents.json.%s' % [where,n.get("who",""),c.guess(str(n.get("who","")),known.keys())])
			if n.has("line") and str(n.line).length()>SPOKEN:
				c.say("%s: what somebody says aloud should be under %d letters." % [where,SPOKEN])
			made.notices.append(n)
		out.lights.append(made)
	return out

# Sinners Refuge (refuge.gd). Every line there is one somebody says.
static func build_refuge(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","keeper","ask","change","asks","asks_again","deeds","share","hails","buyer","buys","sold","errand","bailiff"],"the file")
	var known := section(residents,"residents")
	var someone := func(id):
		if residents is Dictionary and not known.has(id):
			c.say('there is no resident "%s" in residents.json.%s' % [id,c.guess(str(id),known.keys())])
	var out := {"share":c.number(source,"share","the file",0,1),"bailiff":maxi(2,c.whole(source,"bailiff","the file")),"deeds":{},"hails":{},"buys":{},"errand":{"steps":[]}}
	for key in ["keeper","ask","change","asks","asks_again","buyer","sold"]:
		out[key] = c.text(source,key,"the file")
	for id in [out.keeper,out.buyer]:
		someone.call(id)
	var deeds: Dictionary = c.group(source,"deeds","the file")
	for id in deeds:
		var where := 'deed "%s"' % id
		var d: Dictionary = c.group(deeds,id,where)
		c.only(d,["did","says","called"],where)
		out.deeds[id] = {"did":c.text(d,"did",where),"says":c.text(d,"says",where),"called":c.text(d,"called",where)}
	if out.deeds.size()<2 or out.deeds.size()>8:
		c.say("deeds: from two to eight. More would not fit under what she says.")
	var hails: Dictionary = c.group(source,"hails","the file")
	for id in hails:
		someone.call(id)
		out.hails[id] = c.lines(hails,id,"hails",LINE,{"called":"<called>"}).map(func(line): return line.replace("<called>","{called}"))
	var buys: Dictionary = c.group(source,"buys","the file")
	c.only(buys,["one","some","all","lot","none"],"buys")
	for key in ["one","some","all","lot","none"]:
		out.buys[key] = c.text(buys,key,"buys")
	var errand: Dictionary = c.group(source,"errand","the file")
	c.only(errand,["from","to","ask","begin","steps"],"errand")
	for key in ["from","to","ask","begin"]:
		out.errand[key] = c.text(errand,key,"errand")
	for step in errand.get("steps") if errand.get("steps") is Array else []:
		if not step is Dictionary:
			c.say("errand: every step should be a group in { }.")
			continue
		c.only(step,["to","say","answer"],"errand step")
		someone.call(step.get("to"))
		out.errand.steps.append({"to":c.text(step,"to","errand step"),"say":c.text(step,"say","errand step"),"answer":c.text(step,"answer","errand step")})
	if out.errand.steps.is_empty():
		c.say("errand: there should be at least one step.")
	return out

# [from how many on, words] pairs, the first from 0 and each further than the last.
static func build_steps(c: Checker,source: Dictionary,key: String,where: String) -> Array:
	var out := []
	for step in source.get(key) if source.get(key) is Array else []:
		if not step is Array or step.size()!=2 or not step[0] is float or not step[1] is String or step[1]=="":
			c.say('%s: each of "%s" should be like [4, "words"].' % [where,key])
			continue
		if step[0]<=out.back()[0] if out else step[0]!=0:
			c.say('%s: "%s" should begin at 0 and go up.' % [where,key])
		if digits.search(step[1]):
			c.say('%s: "%s" should not show numbers.' % [where,step[1]])
		out.append([step[0],step[1]])
	if out.is_empty():
		c.say('%s: "%s" should have at least one step, like [0, "words"].' % [where,key])
		out.append([0.0,""])
	return out

# What stands to be read (open_book.gd): each page is a list of pieces, one thing in each. What
# a piece is says its first word; "says" goes under a picture or a figure, and "tall" is how
# high it may be. Whether a page is too full only the letters can tell (tests/books.gd).
const PIECES := ["title","by","head","text","big","part","reply","aside","verse","hand","sign","item","warn","picture","figure","rule","space"]
const FIGURES := ["triangle","turning"]
# How one is held together: between boards, sewn into a paper cover, or not at all.
const BOUND := ["boards","sewn","loose"]

static func build_books(c: Checker,source: Dictionary,names) -> Dictionary:
	c.only(source,["about","books"],"the file")
	var places := section(names,"places")
	var out := {}
	var given: Dictionary = c.group(source,"books","the file")
	for id in given:
		var where := 'book "%s"' % id
		if not given[id] is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		var b: Dictionary = given[id]
		c.only(b,["title","short","scholar","cover","bound","print","pages"],where)
		var made := {"title":c.fill(c.text(b,"title",where),places,where),"short":c.fill(c.text(b,"short",where),places,where),"cover":c.text(b,"cover",where),"pages":[]}
		if made.cover and not Color.html_is_valid(made.cover):
			c.wrong(where,"cover",'a colour like "6b4a33"',made.cover)
			made.cover = "6b4a33"
		made["bound"] = b.get("bound","boards")
		if made.bound not in BOUND:
			c.wrong(where,"bound","one of "+", ".join(BOUND),made.bound)
			made.bound = "boards"
		made["scholar"] = b.get("scholar",false)
		if not made.scholar is bool:
			c.wrong(where,"scholar","true, or left out",made.scholar)
			made.scholar = false
		made["print"] = int(c.number(b,"print",where,15,26)) if b.has("print") else 18
		# It stands on the button that opens it.
		if made.short.length()>34:
			c.say('%s: "short" is %d letters. It should be at most 34.' % [where,made.short.length()])
		if not b.get("pages") is Array or b.pages.is_empty():
			c.say('%s: "pages" should be a list of pages in [ ], each a list of pieces.' % where)
			continue
		for i in b.pages.size():
			var on := "%s, page %d" % [where,i+1]
			var page := []
			if not b.pages[i] is Array:
				c.say("%s should be a list of pieces in [ ]." % on)
				continue
			for piece in b.pages[i]:
				var one := book_piece(c,piece,places,on)
				if one:
					page.append(one)
			made.pages.append(page)
		out[id] = made
	return out

static func book_piece(c: Checker,piece,places: Dictionary,on: String) -> Dictionary:
	var kind := ""
	if piece is Dictionary:
		for k in PIECES:
			if piece.has(k):
				kind = k
				break
	if not kind:
		c.say("%s: each piece should be a group in { } with one of %s." % [on,", ".join(PIECES)])
		return {}
	var shown := kind in ["picture","figure"]
	c.only(piece,[kind]+(["says","tall"] if shown else [])+(["paper"] if kind=="picture" else []),on)
	match kind:
		"space":
			return {"space":c.number(piece,kind,on,0,400)}
		"rule":
			return {"rule":true}
	var out := {kind:c.text(piece,kind,on)}
	if not shown:
		out[kind] = c.fill(out[kind],places,on)
		if out[kind].count("*")%2:
			c.say("%s: a * that begins slanted words has none to end them." % on)
		return out
	out["tall"] = c.number(piece,"tall",on,40,500)
	if kind=="picture":
		out["paper"] = c.text(piece,"paper",on) if piece.has("paper") else "ffffff"
		if not Color.html_is_valid(out.paper):
			c.wrong(on,"paper",'a colour like "fce0b7"',out.paper)
			out.paper = "ffffff"
	if piece.has("says"):
		out["says"] = c.fill(c.text(piece,"says",on),places,on)
	if kind=="figure" and out.figure not in FIGURES:
		c.say('%s: open_book.gd draws no figure called "%s".%s' % [on,out.figure,c.guess(out.figure,FIGURES)])
		return {}
	if kind=="picture" and not ResourceLoader.exists("res://art/books/%s.jpg" % out.picture):
		c.say('%s: there is no picture "%s" in art/books.' % [on,out.picture])
		return {}
	return out

# The hill that used to be barley (barley.gd).
static func build_barley(c: Checker,source: Dictionary,residents,creatures,names) -> Dictionary:
	var said := ["offer","begin","deep","how","lower","tell","thanks","learned","enough","wish"]
	c.only(source,["about","keeper","kind","many","above","busy","waits","after","fewer","gossip","remarks","floors","bottom"]+said,"the file")
	var known := section(residents,"residents")
	var someone := func(id):
		if residents is Dictionary and not known.has(id):
			c.say('there is no resident "%s" in residents.json.%s' % [id,c.guess(str(id),known.keys())])
	var out := {"keeper":c.text(source,"keeper","the file"),"kind":c.text(source,"kind","the file"),"above":c.text(source,"above","the file"),
		"many":maxi(1,c.whole(source,"many","the file",1)),"busy":maxi(1,c.whole(source,"busy","the file",1)),"waits":build_steps(c,source,"waits","the file"),"remarks":[]}
	someone.call(out.keeper)
	var kinds := section(creatures,"creatures")
	if creatures is Dictionary and not section(kinds.get(out.kind,{}),"variants").has(out.above):
		c.say('above: creatures.json has no "%s" among the variants of "%s".' % [out.above,out.kind])
	if out.waits.back()[0]>=out.many:
		c.say('waits: nobody hears the last of them. It should begin below "many", which is %d.' % out.many)
	for key in said:
		out[key] = c.text(source,key,"the file")
	for key in ["after","fewer"]:
		out[key] = c.lines(source,key,"the file",LINE,{})
	var gossip: Dictionary = c.group(source,"gossip","the file")
	c.only(gossip,["who","ready","ask","far","near","since"],"gossip")
	out["gossip"] = {"ready":c.whole(gossip,"ready","gossip",0)}
	for key in ["who","ask","far","near","since"]:
		out.gossip[key] = c.text(gossip,key,"gossip")
	someone.call(out.gossip.who)
	for r in source.get("remarks") if source.get("remarks") is Array else []:
		if not r is Dictionary:
			c.say("each of the remarks should be a group in { }.")
			continue
		c.only(r,["who","line"],"remarks")
		var one := {"who":c.text(r,"who","remarks"),"line":c.text(r,"line","remarks")}
		someone.call(one.who)
		if out.remarks.any(func(other): return other.who==one.who):
			c.say('remarks: "%s" is there twice. Each of them says one thing.' % one.who)
		out.remarks.append(one)
	var floors: Dictionary = c.group(source,"floors","the file")
	c.only(floors,["ask","begin","wish","learned","each"],"floors")
	out["floors"] = {"each":[]}
	var heard := []
	for key in ["ask","begin","wish","learned"]:
		out.floors[key] = c.text(floors,key,"floors")
		heard.append(out.floors[key])
	for row in rows(c,floors,"each","floors",["id","region","say","answer"]):
		var f := {}
		for key in ["id","region","say","answer"]:
			f[key] = c.text(row,key,"floors")
		if names is Dictionary and not section(names,"regions").has(f.region):
			c.say('floors: names.json has no region "%s".%s' % [f.region,c.guess(f.region,section(names,"regions").keys())])
		if " " in f.id or out.floors.each.any(func(other): return other.id==f.id):
			c.say('floors: each id is one word, and there once. "%s" is not.' % f.id)
		out.floors.each.append(f)
		heard.append_array([f.say,f.answer])
	var bottom: Dictionary = c.group(source,"bottom","the file")
	c.only(bottom,["kind","thanks","say","answer","learned","sown","ale"],"bottom")
	out["bottom"] = {"kind":c.text(bottom,"kind","bottom"),"thanks":c.whole(bottom,"thanks","bottom",1)}
	for key in ["say","answer","learned"]:
		out.bottom[key] = c.text(bottom,key,"bottom")
		heard.append(out.bottom[key])
	for key in ["sown","ale"]:
		out.bottom[key] = c.lines(bottom,key,"bottom",LINE,{})
	if creatures is Dictionary and not section(kinds.get(out.kind,{}),"variants").has(out.bottom.kind):
		c.say('bottom: creatures.json has no "%s" among the variants of "%s".' % [out.bottom.kind,out.kind])
	if out.bottom.thanks>5:
		c.say("bottom: thanks is how many lessons’ worth. Five is plenty.")
	# waits and lower may be said together.
	for line in said.map(func(key): return out[key])+[out.gossip.far,out.gossip.near,out.gossip.since]+out.waits.map(func(step): return step[1]+" "+out.lower)+out.remarks.map(func(r): return r.line)+heard:
		if digits.search(line):
			c.say('"%s…" should not show numbers.' % line.left(24))
		if line.length()>LINE+10:
			c.say('"%s…" is too long to be read. Keep it under %d letters.' % [line.left(24),LINE])
	return out

# A list of groups, each with these settings and no others.
static func rows(c: Checker,source: Dictionary,key: String,where: String,allowed: Array) -> Array:
	var out := []
	if not source.get(key) is Array or source[key].is_empty():
		c.say('%s: "%s" should be a list with something in it.' % [where,key])
		return out
	for row in source[key]:
		if not row is Dictionary:
			c.say('%s: each of "%s" should be a group in { }.' % [where,key])
			continue
		c.only(row,allowed,where+" "+key)
		out.append(row)
	return out

# Words that somebody says: no digits, and short enough to be read.
static func spoken(c: Checker,row: Dictionary,key: String,where: String,longest := LINE+10) -> String:
	var line := c.text(row,key,where)
	if digits.search(line):
		c.say('%s: "%s…" should not show numbers.' % [where,line.left(24)])
	if line.length()>longest:
		c.say('%s: "%s…" is too long to be read. Keep it under %d letters.' % [where,line.left(24),longest])
	return line

# Tables from which each day of the world takes one (supper.gd drawn).
static func tables(c: Checker,source: Dictionary,residents,read_one: Callable) -> Array:
	var out := []
	var seen := []
	for t in source.get("tables") if source.get("tables") is Array else []:
		var table := []
		for row in t if t is Array else []:
			if not row is Dictionary:
				c.say("tables: each of them should be a group in { }.")
				continue
			var who := c.text(row,"who","tables")
			if residents is Dictionary and not section(residents,"residents").has(who):
				c.say('tables: there is no resident "%s" in residents.json.%s' % [who,c.guess(who,section(residents,"residents").keys())])
			if who in seen:
				c.say('tables: "%s" is there twice.' % who)
			seen.append(who)
			table.append(read_one.call(row,'"%s"' % who))
		if table.size()<2:
			c.say("tables: each table needs two people at least, or it would be the same one every day.")
			continue
		out.append(table)
	if out.is_empty():
		c.say("tables: there should be at least one.")
	return out

# What somebody would like for their supper (supper.gd).
static func build_supper(c: Checker,source: Dictionary,residents,items) -> Dictionary:
	c.only(source,["about","tables"],"the file")
	return {"tables":tables(c,source,residents,func(row,where):
		c.only(row,["who","fish","says","give","thanks"],where)
		var fish := c.text(row,"fish",where)
		if items is Dictionary and not section(items,"items").has(fish):
			c.say('%s: there is no "%s" in items.json.%s' % [where,fish,c.guess(fish,section(items,"items").keys())])
		return {"who":row.get("who",""),"fish":fish,"says":spoken(c,row,"says",where),"give":spoken(c,row,"give",where,60),"thanks":spoken(c,row,"thanks",where)})}

# Who lies hurt in the farms and the woods (ailing.gd), and the light that fetches a Healer (beckon.gd).
static func build_ailing(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","teller","when","light","thanks","done","enough","wish","people"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var out := {"teller":c.text(source,"teller","the file"),"when":{},"light":{},"people":[]}
	for key in ["thanks","done","enough","wish"]:
		out[key] = spoken(c,source,key,"the file",SPOKEN)
	if residents is Dictionary and not known.has(out.teller):
		c.say('teller: there is no resident "%s" in residents.json.' % out.teller)
	var when: Dictionary = c.group(source,"when","the file")
	c.only(when,["gap","most","stays","alone","rests"],"when")
	out.when = {"gap":c.numbers(when,"gap",2,"when"),"most":c.whole(when,"most","when",1),"stays":c.number(when,"stays","when",.05,5),
		"alone":c.number(when,"alone","when",1,3600),"rests":c.number(when,"rests","when",0,5)}
	if out.when.gap.size()!=2 or out.when.gap[0]<1 or out.when.gap[1]<out.when.gap[0]:
		c.say("when: gap is the shortest and the longest wait in seconds, like [90, 480].")
		out.when.gap = [90.0,480.0]
	if out.when.most>AILING_MOST:
		c.say("when: %d is more lights than can be told from each other. %d is the most." % [out.when.most,AILING_MOST])
	var light: Dictionary = c.group(source,"light","the file")
	var here := "light"
	c.only(light,["about","round","ahead","most","beside","right","doubts","rests","strayed","there","far","sinks","title","says","waits","follow","on","leave","joined","left","arrived","before","gone"],here)
	var it := {"about":c.point(light,"about",here)}
	for one in [["round",2,40],["ahead",2,8],["most",3,10],["beside",.5,4],["right",-1,1],["doubts",.05,3],["rests",.1,5],["strayed",1.5,15],["there",1,8],["far",12,80],["sinks",.1,10]]:
		it[one[0]] = c.number(light,one[0],here,one[1],one[2])
	if it.most<it.ahead:
		c.say("light: it can’t go ahead (%s) further than it ever lets itself get (most, %s)." % [it.ahead,it.most])
	for key in ["says","waits"]:
		it[key] = spoken(c,light,key,here)
	for key in ["title","follow","on","leave","joined","left","arrived","before","gone"]:
		it[key] = spoken(c,light,key,here,SPOKEN)
	out.light = it
	for row in rows(c,source,"people","the file",["who","word","falls"]):
		var who := c.text(row,"who","people")
		var where := '"%s"' % who
		if residents is Dictionary and not known.has(who):
			c.say('people: there is no resident "%s" in residents.json.%s' % [who,c.guess(who,known.keys())])
		if who==out.teller:
			c.say("%s sends Healers to the others, so somebody else has to be hurt." % where)
		if out.people.any(func(other): return other.who==who):
			c.say("people: %s is there twice." % where)
		var one := {"who":who,"word":c.fill(spoken(c,row,"word",where),places,where),"falls":[]}
		if one.word.length()>SAID:
			c.say("%s: with the names filled in, word is too long to be read." % where)
		for fall in rows(c,row,"falls",where,["at","up","tale","way"]):
			var made := {"at":c.point(fall,"at",where),"up":spoken(c,fall,"up",where,SPOKEN),"tale":spoken(c,fall,"tale",where),"way":PackedVector2Array()}
			for step in fall.get("way") if fall.get("way") is Array else []:
				if step is Array and step.size()==2:
					made.way.append(Vector2(step[0],step[1]))
			if made.way.size()<2 or made.way[0].distance_to(it.about)>12 or made.way[-1].distance_to(made.at)>3:
				c.say("%s: way should lead from the font to where they lie. tools/ailing_ways.gd finds it." % where)
				made.way = PackedVector2Array([it.about,made.at])
			one.falls.append(made)
		if one.falls.is_empty():
			c.say("%s: falls should say where and how they fall, once at least." % where)
			continue
		out.people.append(one)
	if out.people.is_empty():
		c.say("people: somebody has to be there to be hurt.")
	return out

# What innkeepers have heard (hearsay.gd).
static func build_hearsay(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","question","kept","enough","found","none","rumours"],"the file")
	var places := section(names,"places")
	var known := section(residents,"residents")
	var out := {"question":c.text(source,"question","the file"),"kept":c.whole(source,"kept","the file",1),"enough":c.lines(source,"enough","the file",LINE,places),
		"found":c.text(source,"found","the file"),"none":{},"rumours":[]}
	var none: Dictionary = c.group(source,"none","the file")
	for id in none:
		if residents is Dictionary and not known.has(id):
			c.say('none: there is no resident "%s" in residents.json.%s' % [id,c.guess(id,known.keys())])
		out.none[id] = c.fill(spoken(c,none,id,"none"),places,"none")
	for row in rows(c,source,"rumours","the file",["id","title","from","who","at","near","says"]):
		var id := c.text(row,"id","rumours")
		var where := 'rumour "%s"' % id
		if id=="" or " " in id or out.rumours.any(func(other): return other.id==id):
			c.say("%s: each id is one word, and there once." % where)
		var one := {"id":id,"title":spoken(c,row,"title",where,40),"from":c.whole(row,"from",where),"who":"","says":{}}
		if row.has("who"):
			one.who = c.text(row,"who",where)
			if residents is Dictionary and not known.has(one.who):
				c.say('%s: there is no resident "%s" in residents.json.%s' % [where,one.who,c.guess(one.who,known.keys())])
		elif row.has("at"):
			one["at"] = c.point(row,"at",where)
			one["near"] = c.number(row,"near",where,3,500)
		var says: Dictionary = c.group(row,"says",where)
		for keeper in says:
			if not none.has(keeper):
				c.say('%s: "%s" is not one of the keepers, who are listed under none.%s' % [where,keeper,c.guess(keeper,none.keys())])
			if keeper==one.who:
				c.say("%s: nobody tells of themselves." % where)
			one.says[keeper] = c.fill(spoken(c,says,keeper,where),places,where)
			if one.says[keeper].length()>LINE+10:
				c.say("%s: with the names filled in that is too long to be read." % where)
		out.rumours.append(one)
	return out

# The Sun's fire that a Fighter takes to the kneeling company (sunfire.gd). Spoilers.
const SUNFIRE := ["tells","again","ask","where","lit","takes","gives","rain","out","next","taking","caught","cold","smoke","flame"]
static func build_sunfire(c: Checker,source: Dictionary) -> Dictionary:
	var numbers := ["near","catches","burns","warms"]
	c.only(source,["about","hearth","gap","words"]+numbers,"the file")
	var out := {"words":{}}
	for key in numbers:
		out[key] = c.number(source,key,"the file",.5,3600)
	for key in ["hearth","gap"]:
		var at = source.get(key)
		if at is Array and at.size()==2 and at.all(func(v): return v is float or v is int):
			out[key] = Vector2(at[0],at[1])
		else:
			out[key] = Vector2.ZERO
			c.say('"%s" should be a place, [east, north].' % key)
	var words: Dictionary = c.group(source,"words","the file")
	c.only(words,SUNFIRE,"words")
	for key in SUNFIRE:
		out.words[key] = c.text(words,key,"words")
	return out

# What answers somebody round the Upper Lakes (upper.gd). Spoilers.
static func build_upper(c: Checker,source: Dictionary) -> Dictionary:
	c.only(source,["about","camp","stones","island"],"the file")
	var camp: Dictionary = c.group(source,"camp","the file")
	var stones: Dictionary = c.group(source,"stones","the file")
	var island: Dictionary = c.group(source,"island","the file")
	c.only(camp,["at","burns","light","lay","lit","laid"],"camp")
	c.only(stones,["at","stands","hears","said"],"stones")
	c.only(island,["at","west","near","waits","looks"],"island")
	var at := func(value,where: String) -> Vector2:
		if value is Array and value.size()==2 and value.all(func(v): return v is float or v is int):
			return Vector2(value[0],value[1])
		c.say('%s should be a place, [east, north].' % where)
		return Vector2.ZERO
	var pair := func(value,where: String) -> Array:
		if value is Array and value.size()==2:
			return value.map(func(v): return at.call(v,where))
		c.say("%s should be two places." % where)
		return [Vector2.ZERO,Vector2.ZERO]
	var said := func(d: Dictionary,key: String,where: String) -> Array:
		var list = d.get(key)
		if list is Array and not list.is_empty() and list.all(func(l): return l is String and l and l.length()<=SPOKEN):
			return list
		c.say('%s "%s" should be a list of lines under %d letters.' % [where,key,SPOKEN])
		return [""]
	return {
		"camp":{"at":at.call(camp.get("at"),"camp at"),"burns":c.number(camp,"burns","camp",10,3600),"light":c.text(camp,"light","camp"),"lay":c.text(camp,"lay","camp"),
			"lit":said.call(camp,"lit","camp"),"laid":said.call(camp,"laid","camp")},
		"stones":{"at":pair.call(stones.get("at"),"stones at"),"stands":c.number(stones,"stands","stones",1,12),"hears":c.number(stones,"hears","stones",1,16),"said":said.call(stones,"said","stones")},
		"island":{"at":at.call(island.get("at"),"island at"),"west":pair.call(island.get("west"),"island west"),"near":c.number(island,"near","island",5,80),
			"waits":c.number(island,"waits","island",0,600),"looks":c.number(island,"looks","island",1,600)}}

# The pool on the hill and the light that comes off it (moonlight.gd). Spoilers.
const THREE := ["earth","sun","moon"]
static func build_moonlight(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","way","pool","asked","gift","lesson","own","cold","town"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var pool: Dictionary = c.group(source,"pool","the file")
	c.only(pool,["keeper","beside","reach","near","dark","waits","climbs","spoils","given","scolds"],"pool")
	var out := {"pool":{"keeper":c.text(pool,"keeper","pool"),"beside":[0.0,0.0]},"gift":{}}
	if residents is Dictionary and not known.has(out.pool.keeper):
		c.say('pool: there is no resident "%s" in residents.json.%s' % [out.pool.keeper,c.guess(out.pool.keeper,known.keys())])
	var beside := c.numbers(pool,"beside",2,"pool")
	if beside:
		out.pool.beside = beside
	for key in ["reach","near","waits","climbs","spoils"]:
		out.pool[key] = c.number(pool,key,"pool",.1)
	out.pool["dark"] = c.number(pool,"dark","pool",.01,1)
	for key in ["given","scolds"]:
		out.pool[key] = c.fill(c.text(pool,key,"pool"),places,"pool")
	if out.pool.climbs>=out.pool.waits:
		c.say('pool: "climbs" should be less than "waits": the blue needs time to climb.')
	if out.pool.near<out.pool.spoils+4:
		c.say('pool: "near" should be at least four metres more than "spoils", or somebody running up with a torch is seen too late.')
	var way: Dictionary = c.group(source,"way","the file")
	c.only(way,["light","keeper","brought"],"way")
	out["way"] = {"light":c.number(way,"light","way",.001,1),"keeper":c.text(way,"keeper","way"),"brought":c.fill(c.text(way,"brought","way"),places,"way")}
	if residents is Dictionary and not known.has(out.way.keeper):
		c.say('way: there is no resident "%s" in residents.json.%s' % [out.way.keeper,c.guess(out.way.keeper,known.keys())])
	out["asked"] = {}
	var asked: Dictionary = c.group(source,"asked","the file")
	for key in asked:
		var one: Dictionary = c.group(asked,key,"asked")
		c.only(one,["ask","says"],'asked "%s"' % key)
		out.asked[key] = {"ask":c.text(one,"ask",'asked "%s"' % key),"says":c.fill(c.text(one,"says",'asked "%s"' % key),places,"asked")}
	var gift: Dictionary = c.group(source,"gift","the file")
	c.only(gift,["lasts","reach","fades"],"gift")
	for key in ["lasts","reach","fades"]:
		out.gift[key] = c.number(gift,key,"gift",.1)
	if out.gift.fades>out.gift.lasts or out.gift.reach>25:
		c.say('gift: "fades" is part of "lasts", and "reach" can be 25 metres at the most.')
	var lesson: Dictionary = c.group(source,"lesson","the file")
	c.only(lesson,["skill","most","place"],"lesson")
	out["lesson"] = {"skill":c.text(lesson,"skill","lesson"),"most":c.whole(lesson,"most","lesson",1),"place":{}}
	if out.lesson.skill not in RANKS:
		c.say('lesson: the game does not know the skill "%s".%s' % [out.lesson.skill,c.guess(out.lesson.skill,RANKS.keys())])
	var place: Dictionary = c.group(lesson,"place","lesson")
	c.only(place,THREE,"lesson place")
	var whole := 0.0
	for side in THREE:
		out.lesson.place[side] = c.number(place,side,"lesson place",0,1)
		whole += out.lesson.place[side]
	if absf(whole-1.0)>.001:
		c.say("lesson place: the three should come to 1 together.")
	var own: Dictionary = c.group(source,"own","the file")
	c.only(own,["from","dark","costs","reach","least","day","still","empty","dawn"],"own")
	out["own"] = {"from":c.whole(own,"from","own",1)}
	for key in ["dark","costs","reach","least"]:
		out.own[key] = c.number(own,key,"own",.01,25)
	for key in ["day","still","empty","dawn"]:
		out.own[key] = c.fill(c.text(own,key,"own"),places,"own")
	var cold: Dictionary = c.group(source,"cold","the file")
	c.only(cold,["lasts","returns","feels"],"cold")
	out["cold"] = {"lasts":c.number(cold,"lasts","cold",0,1e5),"returns":c.number(cold,"returns","cold",0),"feels":c.fill(c.text(cold,"feels","cold"),places,"cold")}
	out["town"] = {}
	var town: Dictionary = c.texts(source,"town","the file")
	for id in town:
		if residents is Dictionary and not known.has(id):
			c.say('town: there is no resident "%s" in residents.json.%s' % [id,c.guess(id,known.keys())])
		if town[id].length()>SPOKEN:
			c.say('town: "%s…" is too long to be called out. Keep it under %d letters.' % [town[id].left(24),SPOKEN])
		out.town[id] = c.fill(town[id],places,"town")
	return out

# Where things are made, and each activity's numbers (making/hands.gd). An
# activity checks its own tuning: static func problems(tuning) -> Array of
# lines, in its script.
# The kind's tuning with the place's own over it. What a place says of single fish, or
# whatever else is under "kinds", goes over those alone (0.100, the lakes).
static func tuned(kind: Dictionary,place: Dictionary) -> Dictionary:
	var out: Dictionary = kind.tuning.merged(place.tuning,true)
	if place.tuning.get("kinds") is Dictionary:
		out.kinds = kind.tuning.kinds.merged(place.tuning.kinds,true)
	return out

static func build_making(c: Checker,source: Dictionary) -> Dictionary:
	c.only(source,["about","kinds"],"the file")
	var kinds: Dictionary = c.group(source,"kinds","the file")
	var out := {"kinds":{}}
	var used := {}
	for kind in kinds:
		var where := 'kind "%s"' % kind
		var k: Dictionary = c.group(kinds,kind,"kinds")
		c.only(k,["about","reach","leash","sight","news","tuning","works","script"],where)
		var script := str(k.get("script","res://making/"+kind))
		for part in [".gd","_view.gd"]:
			if not ResourceLoader.exists(script+part):
				c.say('%s: there is no %s, so nothing can be done there.' % [where,script+part])
		var made := {"reach":c.number(k,"reach",where,.5,20) if k.has("reach") else 3.0,
			"leash":c.number(k,"leash",where,1,40) if k.has("leash") else 6.0,
			"sight":c.number(k,"sight",where,10,50) if k.has("sight") else 40.0,
			"news":section(k,"news"),"tuning":section(k,"tuning"),"works":{}}
		if k.has("script"):
			made["script"] = script
		if made.leash<=made.reach:
			c.say('%s: "leash" is how far off counts as walking away. It should be more than "reach".' % where)
		var works: Dictionary = c.group(k,"works",where)
		for id in works:
			var spot := '%s work "%s"' % [where,id]
			if used.has(id):
				c.say('%s: another work already has this id.' % spot)
			used[id] = true
			var d: Dictionary = c.group(works,id,where)
			c.only(d,["about","at","stand","tuning"],spot)
			var place := {"at":c.point(d,"at",spot),"tuning":section(d,"tuning")}
			place["stand"] = c.point(d,"stand",spot) if d.has("stand") else place.at
			made.works[id] = place
			if ResourceLoader.exists(script+".gd"):
				var rules = load(script+".gd")
				if rules.has_method("problems"):
					for line in rules.problems(tuned(made,place)):
						c.say('%s: %s' % [spot,line])
		out.kinds[kind] = made
	return out

static func build_teachers(c: Checker,source: Dictionary,residents,names) -> Dictionary:
	c.only(source,["about","ledger_slots","fitness_cap","standing","helping","titles","spirit","mending","giving","ember","turning","landing","raising","untraining","champion","progress","teachers","ranks","places"],"the file")
	var known := section(residents,"residents")
	var out := {}
	out["slots"] = c.whole(source,"ledger_slots","the file",1)
	out["fitness_cap"] = c.whole(source,"fitness_cap","the file",1)
	out["standing"] = build_standing(c,source)
	out["helping"] = build_helping(c,source)
	out["titles"] = c.texts(source,"titles","the file")
	for skill in out.titles:
		if skill not in RANKS:
			c.say('titles: "%s" is not a skill.%s' % [skill,c.guess(skill,RANKS.keys())])
		if digits.search(out.titles[skill]) or out.titles[skill].length()<3 or out.titles[skill].length()>14:
			c.say('titles: "%s" should be a word of 3 to 14 letters.' % skill)
	var spirit: Dictionary = c.group(source,"spirit","the file")
	c.only(spirit,["about","returns","waits"],"spirit")
	out["spirit"] = {
		"returns":c.number(spirit,"returns","spirit",0.0,100.0),
		"waits":c.number(spirit,"waits","spirit",0.0,3.0),
	}
	out["mending"] = build_mending(c,source)
	out["giving"] = build_giving(c,source)
	out["landing"] = build_landing(c,source)
	out["ember"] = build_brightness(c,source)
	out["turning"] = build_turning(c,source)
	out["raising"] = build_raising(c,source)
	out["untraining"] = build_untraining(c,source,known)
	out["champion"] = build_champion(c,source,known,section(names,"places"))
	out["progress"] = c.text(source,"progress","the file")
	var ranks: Dictionary = c.group(source,"ranks","the file")
	var effects := {}
	for skill in ranks:
		var where := 'rank "%s"' % skill
		if skill not in RANKS:
			c.say('%s: the game does not know this skill. A new skill needs a programmer.%s' % [where,c.guess(skill,RANKS.keys())])
			continue
		var d = ranks[skill]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,RANKS[skill],where)
		var values := {}
		for key in RANKS[skill]:
			values[key] = c.number(d,key,where)
		effects[skill] = values
	if source.get("ranks") is Dictionary:
		for skill in RANKS:
			if not ranks.has(skill):
				c.say('ranks: "%s" is missing. Every skill needs its numbers.' % skill)
	out["ranks"] = effects
	var teachers: Dictionary = c.group(source,"teachers","the file")
	var courses := {}
	for id in teachers:
		var where := 'teacher "%s"' % id
		var d = teachers[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		if residents is Dictionary and not known.has(id):
			c.say('%s: there is no resident with this id in residents.json.%s' % [where,c.guess(id,known.keys())])
		c.only(d,["name","role","calls","lessons","skills","caps","requires","remarks","lines"],where)
		var course := {}
		course["role"] = c.text(d,"role",where)
		if d.get("role") is String and d.role not in ROLES:
			c.say('%s: role "%s" should be Fighter, Healer or empty "".' % [where,d.role])
		course["name"] = c.text(d,"name",where)
		course["lessons"] = c.whole(d,"lessons",where,1)
		course["calls"] = c.text(d,"calls",where) if d.has("calls") else "Training"
		course["skills"] = c.texts(d,"skills",where)
		for skill in course.skills:
			if source.get("ranks") is Dictionary and not effects.has(skill):
				c.say('%s teaches "%s", but ranks has no numbers for it.%s' % [where,skill,c.guess(skill,RANKS.keys())])
		course["caps"] = {}
		if d.has("caps"):
			var caps: Dictionary = c.group(d,"caps",where)
			for skill in caps:
				if skill not in course.skills:
					c.say('%s caps "%s", which this teacher does not teach.' % [where,skill])
				course.caps[skill] = c.whole(caps,skill,where+" caps",1)
		course["requires"] = build_requires(c,d,where,known,teachers)
		course["remarks"] = build_remarks(c,d,where)
		var lines: Dictionary = c.texts(d,"lines",where)
		c.only(lines,["gives","fresh","done","refuse","asks_alone","alone","pulls"],where+" lines")
		if lines.has("alone")!=lines.has("asks_alone"):
			c.say('%s lines: "asks_alone" is what a Fighter with an ember asks, and "alone" the answer. It needs both or neither.' % where)
		for key in ["fresh","done"]:
			if not lines.has(key):
				c.say('%s lines: "%s" is missing.' % [where,key])
		if lines.has("pulls")!=(course.role!=""):
			c.say('%s lines: "pulls" is what a teacher of Fighters says to a healer, and the other way round. They need it, and nobody else does.' % where)
		elif lines.has("pulls") and lines.pulls.length()>WARNED:
			c.say('%s lines: "pulls" is too long. What it costs is said after it. Keep it under %d letters.' % [where,WARNED])
		if course.requires and not course.requires.has("moonlit") and not lines.has("refuse"):
			c.say('%s lines: "refuse" is missing. A teacher who asks something first needs a line for when it is not met.' % where)
		for key in lines:
			if digits.search(lines[key]):
				c.say('%s lines: "%s" should not show numbers. Progress stays hidden.' % [where,key])
		course["lines"] = lines
		courses[id] = course
	# One teacher per skill and role, so the ledger knows whose set it is.
	var taught := {}
	for id in courses:
		for skill in courses[id].skills:
			for role in (["Fighter","Healer"] if courses[id].role=="" else [courses[id].role]):
				var key: String = skill+" "+role
				if taught.has(key):
					c.say('teachers "%s" and "%s" both teach %s to %ss. Give the skill to one of them.' % [taught[key],id,skill,role])
				taught[key] = id
	out["courses"] = courses
	out["places"] = build_places(c,source,courses)
	return out

# Where each lesson stands between Earth, Sun and Moon (lean.gd). Only those that
# lean somewhere are kept; [] stands in the middle.
static func build_places(c: Checker,source: Dictionary,courses: Dictionary) -> Dictionary:
	var out := {}
	var given: Dictionary = c.group(source,"places","the file")
	var taught := {}
	for id in courses:
		for skill in courses[id].skills:
			taught[skill] = true
	for skill in given:
		if not taught.has(skill):
			c.say('places: nobody teaches "%s".%s' % [skill,c.guess(skill,taught.keys())])
		elif given[skill] is Array and given[skill].is_empty():
			continue
		else:
			out[skill] = shares(c,given,skill,"places")
	if source.get("places") is Dictionary:
		for skill in taught:
			if not given.has(skill):
				c.say('places: "%s" is missing. Every lesson stands somewhere between Earth, Sun and Moon, or in the middle with [].' % skill)
	return out

# Three shares that add up to one: Earth, Sun, Moon.
static func shares(c: Checker,d: Dictionary,key: String,where: String) -> Vector3:
	var v := c.numbers(d,key,3,where)
	if v.size()!=3:
		return Vector3.ONE/3
	if v.min()<0 or absf(v[0]+v[1]+v[2]-1)>.01:
		c.say('%s: "%s" should be three shares, for Earth, Sun and Moon, that add up to 1.' % [where,key])
	return Vector3(v[0],v[1],v[2])

# The chart in the ledger (lean.gd, chart.gd): the classes, who tells about them,
# and what people say to somebody by where they lean. Words only, no numbers.
const SAID := 230            # letters that fit in a conversation
static func build_classes(c: Checker,source: Dictionary,residents,teachers) -> Dictionary:
	c.only(source,["about","middle","steps","near","far","fog","open","found","ask","classes","people","pure","stand"],"the file")
	var people := section(residents,"residents")
	var courses := section(teachers,"teachers")
	var out := {"middle":c.whole(source,"middle","the file",1),"steps":c.whole(source,"steps","the file",3),
		"near":c.number(source,"near","the file",0.0,1.0),"far":c.number(source,"far","the file",0.0,1.0),
		"found":c.text(source,"found","the file"),"ask":c.text(source,"ask","the file"),"classes":{},"people":{},"pure":{},"stand":{}}
	var fog: Dictionary = c.group(source,"fog","the file")
	c.only(fog,["most","half"],"fog")
	out["fog"] = {"most":c.number(fog,"most","fog",0.0,.9),"half":c.number(fog,"half","fog",1.0,1000.0)}
	if out.far<=out.near:
		c.say('"far" should be further out than "near".')
	if not "{class}" in out.found:
		c.say('found: say which class, with {class}.')
	var plain := func(line: String,where: String):
		if digits.search(line):
			c.say('%s should not show numbers. Where somebody stands is never a sum.' % where)
		if line.length()>SAID:
			c.say('%s: "%s…" is too long to fit. Keep it under %d letters.' % [where,line.left(24),SAID])
	# Somebody who never lets on to a traveller is not given away here either.
	var known := func(id: String,where: String) -> bool:
		if residents is Dictionary and not people.has(id):
			c.say('%s: there is no resident "%s" in residents.json.%s' % [where,id,c.guess(id,people.keys())])
			return false
		if courses.get(id) is Dictionary and courses[id].get("requires") is Dictionary and courses[id].requires.has("moonlit"):
			c.say('%s: "%s" is a secret, and the chart would give it away.' % [where,id])
			return false
		return true
	var classes: Dictionary = c.group(source,"classes","the file")
	for id in classes:
		var where := 'class "%s"' % id
		var d = classes[id]
		if not d is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		c.only(d,["name","picture","spot","teller","asks","tells","note"],where)
		var one := {"name":c.text(d,"name",where),"picture":c.text(d,"picture",where),"spot":shares(c,d,"spot",where),
			"note":c.text(d,"note",where),"teller":"","asks":"","tells":""}
		if d.has("teller"):
			one.teller = c.text(d,"teller",where)
			one.asks = c.text(d,"asks",where)
			if known.call(one.teller,where):
				var topics = people.get(one.teller,{}).get("topics")
				var theirs: bool = topics is Dictionary and topics.has(one.asks)
				if theirs and d.has("tells"):
					c.say('%s: they already answer "%s" in residents.json, so leave "tells" out.' % [where,one.asks])
				elif not theirs and residents is Dictionary:
					one.tells = c.text(d,"tells",where)
		elif d.has("asks") or d.has("tells"):
			c.say('%s: "asks" and "tells" need a "teller".' % where)
		for key in ["name","note","asks","tells"]:
			plain.call(one[key],where+" "+key)
		out.classes[id] = one
	var open = source.get("open",[])
	if not open is Array:
		c.wrong("the file","open",'a list like ["traveller"]',open)
		open = []
	for id in open:
		if not out.classes.has(id):
			c.say('open: there is no class "%s".%s' % [id,c.guess(str(id),out.classes.keys())])
	for id in out.classes:
		if id not in open and not out.classes[id].teller:
			c.say('class "%s": somebody has to tell about it. Give it a "teller", or put it in "open".' % id)
	out["open"] = open
	var stands: Dictionary = c.texts(source,"people","the file")
	for id in stands:
		if known.call(id,"people"):
			out.people[id] = stands[id]
		if not out.classes.has(stands[id]):
			c.say('people: there is no class "%s".%s' % [stands[id],c.guess(stands[id],out.classes.keys())])
	# Two lines each way: near, and far out.
	var ways := func(d: Dictionary,keys: Array,where: String) -> Dictionary:
		var made := {}
		for key in keys:
			made[key] = c.lines(d,key,where,SAID,{})
			if made[key].size()!=2:
				c.say('%s: "%s" should be two lines, for near and for far out.' % [where,key])
				made[key] = [made[key][0],made[key][0]]
			for line in made[key]:
				plain.call(line,where+" "+key)
		return made
	var pure: Dictionary = c.group(source,"pure","the file")
	for id in pure:
		var where := 'pure "%s"' % id
		if not pure[id] is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		c.only(pure[id],["middle","Earth","Sun"],where)
		if known.call(id,where):
			out.pure[id] = ways.call(pure[id],["Earth","Sun"],where)
			out.pure[id]["middle"] = c.text(pure[id],"middle",where)
			plain.call(out.pure[id].middle,where+" middle")
	var stand: Dictionary = c.group(source,"stand","the file")
	c.only(stand,["new","middle","between","Earth","Sun","Moon"],"stand")
	out.stand = ways.call(stand,["Earth","Sun","Moon"],"stand")
	for key in ["new","middle","between"]:
		out.stand[key] = c.text(stand,key,"stand")
		plain.call(out.stand[key],"stand "+key)
	return out

static var digits := RegEx.create_from_string("[0-9]")

# What a hidden teacher asks before they will teach (services.gd allowed()).
# The champion (0.48): the one resident who makes Fighters, and what he says to
# each as they grow, by combat standing. In words only.
static func build_champion(c: Checker,source: Dictionary,known: Dictionary,places: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"champion","the file")
	var where := "champion"
	var said := ["before","not_yet","terms","welcome","joined","healer"]
	c.only(d,["about","resident","ranks","travellers","grown"]+said,where)
	var out := {}
	out.resident = c.text(d,"resident",where)
	if known and out.resident not in known:
		c.say('champion: there is no resident "%s".%s' % [out.resident,c.guess(out.resident,known.keys())])
	out.ranks = c.whole(d,"ranks",where,0)
	var words := func(line,what: String) -> String:
		if not line is String or line.strip_edges()=="":
			c.say('champion %s: this needs words in quotes.' % what)
			return ""
		if digits.search(line):
			c.say('champion %s: "%s" should not show numbers. Progress stays hidden.' % [what,line])
		if line.length()>LINE:
			c.say('champion %s: "%s…" is too long to fit. Keep it under %d letters.' % [what,line.left(24),LINE])
		return c.fill(line,places,"champion "+what)
	for key in said:
		out[key] = words.call(d.get(key),key)
	for key in ["travellers","grown"]:
		out[key] = []
		var last := -1.0
		for step in (d[key] if d.get(key) is Array else []):
			if not step is Array or step.size()!=2 or not (step[0] is float or step[0] is int):
				c.say('champion %s: each step should be like [2, "words"].' % key)
				continue
			if step[0]<=last or (out[key].is_empty() and step[0]!=0):
				c.say('champion %s: the steps should start at 0 and rise.' % key)
			last = step[0]
			out[key].append([float(step[0]),words.call(step[1],key)])
		if out[key].is_empty():
			c.say('champion %s should be a list of steps like [0, "words"].' % key)
	if out.travellers and out.travellers[-1][0]!=out.ranks:
		c.say('champion travellers: the last step tells them they are ready, so it should be at the ranks he asks for (%d).' % out.ranks)
	return out

static func build_requires(c: Checker,d: Dictionary,where: String,known: Dictionary,teachers: Dictionary) -> Dictionary:
	if not d.has("requires"):
		return {}
	var r: Dictionary = c.group(d,"requires",where)
	c.only(r,REQUIRES,where+" requires")
	var out := {}
	if r.has("company"):
		out.company = c.whole(r,"company",where+" requires",1)
	if r.has("standing"):
		out.standing = c.number(r,"standing",where+" requires",0.0,100.0)
	if r.has("carrying"):
		out.carrying = c.text(r,"carrying",where+" requires")
		var items = raw("items",{}).get("items",{}) if raw("items",{}) is Dictionary else {}
		if items is Dictionary and out.carrying not in items:
			c.say('%s requires carrying "%s", which is not an item in items.json.%s' % [where,out.carrying,c.guess(out.carrying,items.keys())])
	if r.has("trained_with") or r.has("trained_ranks"):
		out.trained_with = c.text(r,"trained_with",where+" requires")
		out.trained_ranks = c.whole(r,"trained_ranks",where+" requires",1)
		if out.trained_with not in teachers:
			c.say('%s requires training with "%s", who is not a teacher.%s' % [where,out.trained_with,c.guess(out.trained_with,teachers.keys())])
	if r.has("moonlit"):
		out.moonlit = true
		if not r.moonlit is bool or not r.moonlit:
			c.say('%s requires: "moonlit" can only be true.' % where)
	return out

# Remarks: [ranks completed with this teacher, words], in uneven steps so the
# count cannot be read off the words. At least four, starting at 0.
static func build_remarks(c: Checker,d: Dictionary,where: String) -> Array:
	if c.missing(d,"remarks",where):
		return []
	var list = d.remarks
	if not list is Array or list.size()<4:
		c.wrong(where,"remarks","a list of at least four [ranks, words] pairs",list)
		return []
	var out := []
	var steps := {}
	for i in list.size():
		var pair = list[i]
		if not pair is Array or pair.size()!=2 or not (pair[0] is float or pair[0] is int) or not pair[1] is String:
			c.say('%s remarks: entry %d should be [ranks, "words"].' % [where,i+1])
			continue
		if out and pair[0]<=out.back()[0]:
			c.say('%s remarks: the ranks should go up, but entry %d does not.' % [where,i+1])
		if digits.search(pair[1]):
			c.say('%s remarks: entry %d should not show numbers.' % [where,i+1])
		if out:
			steps[int(pair[0])-int(out.back()[0])] = true
		out.append([int(pair[0]),pair[1]])
	if out and out[0][0]!=0:
		c.say('%s remarks: the first should start at 0 ranks, for someone who has learned nothing yet.' % where)
	if out.size()>=4 and steps.size()<2:
		c.say('%s remarks: make the steps uneven, so nobody can count ranks from the words.' % where)
	return out

# What a traveller learns by helping in easier country (0.48, world.gd).
static func build_helping(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"helping","the file")
	var where := "helping"
	c.only(d,["about","part","near","lately","learned","wasted"],where)
	var out := {}
	# More than half and helping would pay better than hunting.
	out.part = c.number(d,"part",where,0.0,0.5)
	out.near = c.number(d,"near",where,0.0,50.0)
	out.lately = c.number(d,"lately",where,0.0,600.0)
	for key in ["learned","wasted"]:
		out[key] = c.text(d,key,where)
		if digits.search(out[key]):
			c.say('helping: "%s" should not show numbers.' % key)
	return out

# How a new Healer mends (care.gd), and what mending teaches once the creature
# has fallen (world.gd credit_sores).
static func build_mending(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"mending","the file")
	var where := "mending"
	c.only(d,["about","first","spends","cheapest","own","own_spends","after","within","learned"],where)
	var out := {}
	out.first = c.number(d,"first",where,0.1,100.0)
	out.spends = c.number(d,"spends",where,0.0,100.0)
	out.cheapest = c.number(d,"cheapest",where,0.1,100.0)
	out.own = c.number(d,"own",where,0.1,100.0)
	out.own_spends = c.number(d,"own_spends",where,0.01,100.0)
	# As much as in the fight, or more, and leaving friends hurt would pay.
	out.after = c.number(d,"after",where,0.0,0.9)
	out.within = c.number(d,"within",where,0.0,600.0)
	out.learned = c.text(d,"learned",where)
	if digits.search(out.learned):
		c.say('mending: "learned" should not show numbers.')
	return out

# A Healer who goes on with their own Health (0.68, care.gd).
static func build_giving(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"giving","the file")
	c.only(d,["about","least","cost","beat","pale","spent","yours"],"giving")
	var out := {}
	out.least = c.number(d,"least","giving",0.1,100.0)
	# At one for one or less, Health would only be a second Spirit.
	out.cost = c.number(d,"cost","giving",1.0,100.0)
	out.beat = c.number(d,"beat","giving",0.5,100.0)
	out.pale = c.number(d,"pale","giving",0.0,1.0)
	for key in ["spent","yours"]:
		out[key] = c.text(d,key,"giving")
		if digits.search(out[key]):
			c.say('giving: "%s" should not show numbers.' % key)
	return out

# How bright an ember burns by what somebody has learned (training.gd bright).
static func build_brightness(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"ember","the file")
	c.only(d,["about","raises_from","halves","own","own_spends","faint","low"],"ember")
	var out := {"raises_from":c.number(d,"raises_from","ember",0.0,1.0),"halves":[],
		"own":c.number(d,"own","ember",0.01,100.0),"own_spends":c.number(d,"own_spends","ember",0.01,100.0)}
	for skill in d.get("halves") if d.get("halves") is Array else []:
		if not skill is String or skill not in RANKS:
			c.say('ember halves: the game does not know the skill "%s".%s' % [skill,c.guess(str(skill),RANKS.keys())])
		else:
			out.halves.append(skill)
	for key in ["faint","low"]:
		out[key] = c.text(d,key,"ember")
		if digits.search(out[key]):
			c.say('ember: "%s" should not show numbers.' % key)
	return out

# What learning from the other side costs, and who counts as what (turning.gd).
const TURNING_WORDS := ["wears","wears_little","forgets","fading","stop","marked","back","anyway","keep","kept","no_ember"]
const WARNED := 140           # letters of a teacher's own before what it costs
static func build_turning(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"turning","the file")
	c.only(d,["about","rate","vow","from","to","glimmer","grasp","little","words"],"turning")
	var out := {"rate":c.number(d,"rate","turning",0.0,10.0),"vow":c.number(d,"vow","turning",0.1,100.0),"from":c.number(d,"from","turning",0.0,1.0),
		"to":c.number(d,"to","turning",0.0,1.0),"glimmer":c.number(d,"glimmer","turning",0.0,0.5),"grasp":c.number(d,"grasp","turning",0.0,1.0),"little":c.number(d,"little","turning",0.0,10.0),"words":{}}
	if out.from>=out.to:
		c.say("turning: from should be less than to.")
	var words: Dictionary = c.group(d,"words","turning")
	c.only(words,TURNING_WORDS,"turning words")
	for key in TURNING_WORDS:
		var line := c.text(words,key,"turning words")
		if digits.search(line):
			c.say('turning words: "%s" should not show numbers.' % key)
		for part in (["{lesson}","{skills}"] if key.begins_with("wears") else ["{skills}"] if key=="forgets" else ["{lesson}"] if key=="fading" else []):
			if not line.contains(part):
				c.say('turning words: "%s" needs %s in it.' % [key,part])
		out.words[key] = line
	return out

# How much harder a dangerous creature is to hit (0.48, encounter.gd).
static func build_landing(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"landing","the file")
	c.only(d,["about","base","fighter","aim","force","scale","knee","half","most","weak","weak_most","turns_from","turns_to","easy","sure_from","sure_half","sure_most","elusive_at","elusive_over"],"landing")
	var out := {}
	for key in ["base","fighter","aim","force","weak","easy","sure_from"]:
		out[key] = c.number(d,key,"landing",0.0,100.0)
	for key in ["scale","knee","half","sure_half"]:
		out[key] = c.number(d,key,"landing",0.1,100.0)
	# At one, some creatures could never be hit at all.
	out.most = c.number(d,"most","landing",0.0,0.95)
	out.elusive_at = c.number(d,"elusive_at","landing",0.0,100.0)
	out.elusive_over = c.number(d,"elusive_over","landing",0.1,100.0)
	out.sure_most = c.number(d,"sure_most","landing",0.0,1.0)
	out.weak_most = c.number(d,"weak_most","landing",0.0,0.99)
	out.turns_from = c.number(d,"turns_from","landing",0.0,10000.0)
	out.turns_to = c.number(d,"turns_to","landing",0.0,10000.0)
	if out.turns_to<=out.turns_from:
		c.say("landing: turns_to must be more than turns_from.")
	return out

# Raising the fallen (0.40, care.gd).
static func build_raising(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"raising","the file")
	var where := "raising"
	var numbers := ["light","per_mending","deepen_per_minute","hurry_minutes","then_slower","deepest","helpers","together","cost","cost_per_depth","learn_whole"]
	var lines := ["beyond","almost","wait","alone","depart","learned"]
	c.only(d,["about","learn_light"]+numbers+lines,where)
	var out := {}
	for key in numbers:
		out[key] = c.number(d,key,where,0.0,1000.0)
	# More than one and letting friends fall would pay better than mending.
	out.learn_light = c.number(d,"learn_light",where,0.0,1.0)
	for key in lines:
		out[key] = c.text(d,key,where)
		if digits.search(out[key]):
			c.say('raising: "%s" should not show numbers.' % key)
	return out

# Going to ground, and what it costs (earth.gd).
# What is held to fight with (weapons.gd). How a weapon moves is code (moves.gd).
static func build_weapons(c: Checker,source: Dictionary,teachers,creatures,residents) -> Dictionary:
	c.only(source,["about","changing","clumsy","covers","weapons"],"the file")
	var out := {"changing":c.number(source,"changing","the file",0.0,5.0),"clumsy":{},"covers":{},"weapons":{}}
	var clumsy: Dictionary = c.group(source,"clumsy","the file")
	c.only(clumsy,["slower","lighter","dearer","wide"],"clumsy")
	for key in ["slower","lighter","dearer","wide"]:
		out.clumsy[key] = c.number(clumsy,key,"clumsy",0.0,.9)
	var covers: Dictionary = c.group(source,"covers","the file")
	for cover in covers:
		if not covers[cover] is Array:
			c.say('covers: "%s" should be a list of creatures.' % cover)
			continue
		out.covers[cover] = covers[cover].duplicate()
		for id in covers[cover]:
			if creatures is Dictionary and not section(creatures,"creatures").has(id):
				c.say('covers, %s: there is no creature "%s" in creatures.json.' % [cover,id])
	var all: Dictionary = c.group(source,"weapons","the file")
	for id in ["Sword","Dagger","Short"]:
		if not all.has(id):
			c.say('weapons: "%s" is missing, and saves say it.' % id)
	for id in all:
		var where := "weapon "+str(id)
		if not all[id] is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		var w: Dictionary = all[id]
		c.only(w,["title","picture","hands","blow","every","balance","lands","commits","asks","better_on","note","taken","badly","refused","ready","beside","sold"],where)
		var one := {"hands":c.whole(w,"hands",where,1),"commits":w.get("commits",false)==true,"asks":{},"better_on":{},"beside":{},"sold":{},"badly":"","refused":""}
		if one.hands>2:
			c.say('%s: "hands" should be 1 or 2.' % where)
		const RANGE := {"blow":[.05,5.0],"every":[.2,5.0],"balance":[0.0,100.0],"lands":[.02,1.0]}
		for key in RANGE:
			one[key] = c.number(w,key,where,RANGE[key][0],RANGE[key][1])
		one["ready"] = c.number(w,"ready",where,0.0,5.0) if w.has("ready") else out.changing
		var beside: Dictionary = c.group(w,"beside",where) if w.has("beside") else {}
		for other in beside:
			if not all.has(other):
				c.say('%s, beside: there is no weapon "%s".' % [where,other])
			one.beside[other] = c.text(beside,other,where+" beside")
		var sold: Dictionary = c.group(w,"sold",where) if w.has("sold") else {}
		for who in sold:
			var stall := "%s, sold by %s" % [where,who]
			if residents is Dictionary and not section(residents,"residents").has(who):
				c.say('%s: there is no such resident in residents.json.' % stall)
			var terms: Dictionary = c.group(sold,who,where+" sold")
			c.only(terms,["price","thanks","short","first"],stall)
			one.sold[who] = {"price":c.whole(terms,"price",stall,1),"thanks":c.text(terms,"thanks",stall),"short":c.text(terms,"short",stall),"first":c.text(terms,"first",stall) if terms.has("first") else ""}
			for key in ["thanks","short","first"]:
				if digits.search(one.sold[who][key]):
					c.say('%s: "%s" should not show numbers.' % [stall,key])
		if one.lands>=one.every:
			c.say('%s: a blow has to get there before the next swing.' % where)
		var asks: Dictionary = c.group(w,"asks",where) if w.has("asks") else {}
		for skill in asks:
			if teachers is Dictionary and not section(teachers,"ranks").has(skill):
				c.say('%s asks for "%s", which nobody teaches.' % [where,skill])
			one.asks[skill] = c.number(asks,skill,where+" asks",.1,1000.0)
		var better: Dictionary = c.group(w,"better_on",where) if w.has("better_on") else {}
		for cover in better:
			if not covers.has(cover):
				c.say('%s is better on "%s", which is not one of the covers.' % [where,cover])
			one.better_on[cover] = c.number(better,cover,where+" better_on",0.0,3.0)
		for key in ["title","picture","note","taken"]+(["badly","refused"] if asks else []):
			one[key] = c.text(w,key,where)
			if digits.search(one[key]):
				c.say('%s: "%s" should not show numbers.' % [where,key])
		out.weapons[id] = one
	return out

static func build_earth(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","statues","remarks","reminders","touch","price","health","mud","words"],"the file")
	var out := {"statues":[],"price":{},"words":{"ask":[]}}
	out["touch"] = c.number(source,"touch","the file",1.0,10.0)
	out["health"] = c.number(source,"health","the file",1.0,100.0)
	out["mud"] = c.number(source,"mud","the file",0.0,3600.0)
	var price: Dictionary = c.group(source,"price","the file")
	var kept := {"first":[0.0,20.0],"second":[0.0,20.0],"less":[0.0,1.0],"most":[0.0,20.0],"hours":[0.1,100.0],"newcomer":[0.0,1000.0]}
	c.only(price,kept.keys(),"price")
	for key in kept:
		out.price[key] = c.number(price,key,"price",kept[key][0],kept[key][1])
	var ids := []
	if not source.get("statues") is Array or source.statues.is_empty():
		c.say('"statues" should be a list with at least one in it.')
	for s in source.statues if source.get("statues") is Array else []:
		if not s is Dictionary:
			c.say("each of the statues should be a group in { }.")
			continue
		c.only(s,["id","at","faces","broken"],"statues")
		var id := c.text(s,"id","statues")
		if id in ids:
			c.say('statues: "%s" is there twice.' % id)
		ids.append(id)
		out.statues.append({"id":id,"at":c.point(s,"at","statue "+id),"faces":c.number(s,"faces","statue "+id,-360.0,360.0),"broken":c.text(s,"broken","statue "+id) if s.has("broken") else ""})
	if out.statues and out.statues[0].broken:
		c.say('"statues": the first is where everybody comes up, so it can’t be broken.')
	out["reminders"] = {}
	var reminders: Dictionary = c.group(source,"reminders","the file")
	for id in reminders:
		if residents is Dictionary and not section(residents,"residents").has(id):
			c.say('reminders: there is no resident "%s" in residents.json.' % id)
		out.reminders[id] = c.text(reminders,id,"reminders")
	out["remarks"] = []
	for r in source.get("remarks") if source.get("remarks") is Array else []:
		if not r is Dictionary:
			c.say("each of the remarks should be a group in { }.")
			continue
		c.only(r,["who","after","line"],"remarks")
		var one := {"who":c.text(r,"who","remarks"),"after":c.text(r,"after","remarks"),"line":c.text(r,"line","remarks")}
		if residents is Dictionary and not section(residents,"residents").has(one.who):
			c.say('remarks: there is no resident "%s" in residents.json.' % one.who)
		if one.after not in ["mud","whole","broken"]:
			c.say('remarks: "after" should be mud, whole or broken, not "%s".' % one.after)
		if digits.search(one.line):
			c.say('remarks: "%s" should not show numbers.' % one.line)
		out.remarks.append(one)
	var words: Dictionary = c.group(source,"words","the file")
	var said := ["yes","no","offer","touched","up","owed","paid"]
	c.only(words,said+["ask"],"words")
	for key in said:
		out.words[key] = c.text(words,key,"words")
	out.words.ask = c.lines(words,"ask","words",LINE,{})
	if out.words.ask.size()!=3:
		c.say('words: "ask" should have 3 lines: the first time, the second, and after that.')
	for line in out.words.ask+out.reminders.values()+said.map(func(key): return out.words[key]):
		if digits.search(line):
			c.say('words: "%s" should not show numbers.' % line)
	return out

# Creatures with names, what they leave and what is made of it (named.gd). Spoilers.
const SETTING := ["ask","shown","set","keep","kept","short","second","done"]
static func build_named(c: Checker,source: Dictionary,residents,items,creatures) -> Dictionary:
	c.only(source,["about","step","rest","creatures","pieces"],"the file")
	var people := section(residents,"residents")
	var catalogue := section(items,"items")
	var forms := []
	for id in section(creatures,"creatures"):
		var d = creatures.creatures[id]
		if d is Dictionary and d.get("variants") is Dictionary:
			forms.append_array(d.variants.keys())
	var digits := RegEx.create_from_string("[0-9]")
	var out := {"step":c.number(source,"step","the file",.001,1.0),"rest":c.whole(source,"rest","the file"),"creatures":{},"pieces":{}}
	var parts := []
	var named: Dictionary = c.group(source,"creatures","the file")
	for id in named:
		var where := 'creature "%s"' % id
		if not named[id] is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		if creatures is Dictionary and id not in forms:
			c.say('%s: there is no creature or variant with that id in creatures.json.%s' % [where,c.guess(id,forms)])
		c.only(named[id],["leaves","found","road","waits"],where)
		var one := {"leaves":c.text(named[id],"leaves",where),"found":c.text(named[id],"found",where)}
		# The way it walks, for one that has a way of its own (tall_tales.gd).
		if named[id].has("road"):
			one["road"] = PackedVector2Array()
			one["waits"] = c.number(named[id],"waits",where,0.0)
			var points = named[id].road
			if points is Array and points.size()>=2 and points.all(func(p): return p is Array and p.size()==2 and p.all(func(q): return q is float or q is int)):
				for p in points:
					one.road.append(Vector2(p[0],p[1]))
			else:
				c.say('%s: road should be two or more points, each as [east, north].' % where)
		parts.append(one.leaves)
		if items is Dictionary and (not catalogue.has(one.leaves) or catalogue[one.leaves].get("slot")!="" and not catalogue[one.leaves].has("cut") or not catalogue[one.leaves].get("rare",false)):
			c.say('%s: "%s" should be a rare item in items.json that isn’t worn.%s' % [where,one.leaves,c.guess(one.leaves,catalogue.keys())])
		out.creatures[id] = one
	var pieces: Dictionary = c.group(source,"pieces","the file")
	for id in pieces:
		var where := 'piece "%s"' % id
		var d = pieces[id]
		if not d is Dictionary:
			c.say("%s should be a group in { }." % where)
			continue
		c.only(d,["part","setter","needs","price","heavy_balance","lines","remarks"],where)
		if items is Dictionary and catalogue.get(id,{}).get("slot")!="Neck":
			c.say('%s should be an item in items.json worn at the Neck.' % where)
		var p := {"part":c.text(d,"part",where),"setter":c.text(d,"setter",where),"price":c.whole(d,"price",where),"needs":{},"lines":{},"remarks":{}}
		if d.get("part") is String and p.part not in parts:
			c.say('%s: nothing with a name leaves "%s".%s' % [where,p.part,c.guess(p.part,parts)])
		if residents is Dictionary and not people.has(p.setter):
			c.say('%s: there is no resident "%s" in residents.json.%s' % [where,p.setter,c.guess(p.setter,people.keys())])
		if d.has("heavy_balance"):
			p["heavy_balance"] = c.number(d,"heavy_balance",where,.9,1.0)
		var needs: Dictionary = c.group(d,"needs",where)
		for item in needs:
			if items is Dictionary and catalogue.get(item,{}).get("slot")!="":
				c.say('%s needs "%s", which is not a trade good in items.json.%s' % [where,item,c.guess(item,catalogue.keys())])
			p.needs[item] = c.whole(needs,item,where+" needs",1)
		var lines: Dictionary = c.group(d,"lines",where)
		c.only(lines,SETTING,where+" lines")
		for key in SETTING:
			p.lines[key] = c.text(lines,key,where+" lines")
		var remarks: Dictionary = c.texts(d,"remarks",where)
		for who in remarks:
			if residents is Dictionary and not people.has(who):
				c.say('%s remarks: there is no resident "%s" in residents.json.%s' % [where,who,c.guess(who,people.keys())])
		p.remarks = remarks
		for line in p.lines.values()+remarks.values():
			if line.length()>LINE:
				c.say('%s: "%s…" is too long to fit. Keep it under %d letters.' % [where,line.left(24),LINE])
			if digits.search(line):
				c.say('%s: "%s" should not show numbers.' % [where,line])
		out.pieces[id] = p
	return out

# Somebody who has fallen and gets up as a small light (wisp.gd).
static func build_wisp(c: Checker,source: Dictionary) -> Dictionary:
	var numbers := {"faster":[1.0,4.0],"gathers":[5.0,400.0],"settles":[5.0,400.0],"thickens":[1.0,30.0],"sees":[8.0,50.0],"rejoins":[1.0,20.0],"catches_breath":[0.0,10.0]}
	var said := ["rise","lie","risen","lain","voiceless"]
	c.only(source,["about","words","bonds_know","havens","unfound"]+numbers.keys(),"the file")
	var out := {"words":{},"bonds_know":source.get("bonds_know")==true}
	if not source.get("bonds_know") is bool:
		c.wrong("the file","bonds_know","true or false",source.get("bonds_know"))
	for key in numbers:
		out[key] = c.number(source,key,"the file",numbers[key][0],numbers[key][1])
	out["unfound"] = []
	var unfound = source.get("unfound")
	if not unfound is Array or unfound.size()>30 or unfound.any(func(h): return not h is Array or h.size()!=3 or h.any(func(n): return not n is float)):
		c.wrong("the file","unfound","a list of at most 30 places like [1443, 6118, 97]",unfound)
	else:
		for h in unfound:
			out.unfound.append(Vector3(h[0],h[1],h[2]))
	out["havens"] = []
	var havens = source.get("havens")
	if not havens is Array or havens.size()>12 or havens.any(func(h): return not h is Array or h.size()!=2 or h.any(func(n): return not n is float)):
		c.wrong("the file","havens","a list of at most 12 places like [1440, 3936]",havens)
	else:
		for h in havens:
			out.havens.append(Vector2(h[0],h[1]))
	var words: Dictionary = c.group(source,"words","the file")
	c.only(words,said,"words")
	for key in said:
		out.words[key] = c.text(words,key,"words")
		if digits.search(out.words[key]):
			c.say('words: "%s" should not show numbers.' % key)
	return out

# The unteacher (0.40, wardrobe.gd unlearn).
static func build_untraining(c: Checker,source: Dictionary,known: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"untraining","the file")
	var where := "untraining"
	var lines := ["ask","warn","confirm","decline","done","poor","nothing","kept","home"]
	c.only(d,["about","resident","lost","lost_more","lost_most","price"]+lines,where)
	var out := {}
	out.resident = c.text(d,"resident",where)
	if known and out.resident not in known:
		c.say('untraining: there is no resident "%s".' % out.resident)
	out.lost = c.number(d,"lost",where,0.0,1.0)
	out.lost_more = c.number(d,"lost_more",where,0.0,1.0)
	out.lost_most = c.number(d,"lost_most",where,0.0,1.0)
	out.price = c.whole(d,"price",where,0)
	for key in lines:
		out[key] = c.text(d,key,where)
		if digits.search(out[key]):
			c.say('untraining: "%s" should not show numbers.' % key)
	return out

# Combat standing and how creatures' teaching fades with it (wardrobe.gd,
# training.gd teaching()). Every skill needs a weight, so a new skill is
# never silently left out.
static func build_standing(c: Checker,source: Dictionary) -> Dictionary:
	var d: Dictionary = c.group(source,"standing","the file")
	var where := "standing"
	c.only(d,["about","weights","unspent","unspent_split","fade_over","above_per_rank","above_most","little_below","share_from","share_to","scale","knee","blow_slack"],where)
	var out := {}
	var weights: Dictionary = c.group(d,"weights",where)
	var w := {}
	for skill in weights:
		if skill not in RANKS:
			c.say('standing weights: "%s" is not a skill.%s' % [skill,c.guess(skill,RANKS.keys())])
			continue
		w[skill] = c.number(weights,skill,"standing weights",0.0,5.0)
	if d.get("weights") is Dictionary:
		for skill in RANKS:
			if not weights.has(skill):
				c.say('standing weights: "%s" is missing. Every skill needs a weight, even 0.' % skill)
	out["weights"] = w
	out["unspent"] = c.number(d,"unspent",where,0.0,5.0)
	out["unspent_split"] = c.whole(d,"unspent_split",where,1)
	out["fade_over"] = c.number(d,"fade_over",where,0.1,100.0)
	out["above_per_rank"] = c.number(d,"above_per_rank",where,0.0,1.0)
	out["above_most"] = c.number(d,"above_most",where,0.0,2.0)
	out["little_below"] = c.number(d,"little_below",where,0.0,1.0)
	out["share_from"] = c.number(d,"share_from",where,0.0,100.0)
	out["share_to"] = c.number(d,"share_to",where,0.0,100.0)
	out["scale"] = c.number(d,"scale",where,0.1,100.0)
	out["knee"] = c.number(d,"knee",where,0.1,1000.0)
	out["blow_slack"] = c.number(d,"blow_slack",where,0.0,100.0)
	if out.share_to<=out.share_from and d.has("share_to") and d.has("share_from"):
		c.say('standing: "share_to" should be more than "share_from".')
	return out

static func build_items(c: Checker,source: Dictionary,residents) -> Dictionary:
	c.only(source,["about","items","starting_bag","starting_clothes","shops","selling","lots","by_the","first_pay","errand_pay","stack","first_bag","rods","bags","chest","barred","torches"],"the file")
	var known := section(residents,"residents")
	var out := {}
	var items: Dictionary = c.group(source,"items","the file")
	var catalogue := {}
	for id in items:
		var where := 'item "%s"' % id
		var d = items[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["title","slot","note","color","rare","use","cut","dye","only","band","soon","hook","sold","stack","kit","lent","back"],where)
		var item := {}
		item["title"] = c.text(d,"title",where)
		item["slot"] = c.text(d,"slot",where)
		if d.get("slot") is String and d.slot not in SLOTS:
			c.say('%s: slot "%s" should be Shirt, Pants, Boots, Gloves, Mantle, Head, Neck, Hand, Tool or empty "".' % [where,d.slot])
		item["note"] = c.text(d,"note",where)
		item["color"] = c.text(d,"color",where)
		if d.get("color") is String and not Color.html_is_valid(d.color):
			c.say('%s: color "%s" is not a hex colour such as "31888b".' % [where,d.color])
		# Drawn for among those who fought, never first come (server/draw.gd).
		if d.has("rare"):
			if d.rare is bool:
				item["rare"] = d.rare
			else:
				c.wrong(where,"rare","true or false",d.rare)
		# A garment that is a piece of its own (worn.gd): its folder in art/worn, a dye if it
		# has one, for women or men alone, and whether it is a band and no hat.
		for key in ["cut","dye","only"]:
			if d.has(key):
				item[key] = c.text(d,key,where)
		if d.has("dye") and d.dye is String and not Color.html_is_valid(d.dye):
			c.say('%s: dye "%s" is not a hex colour such as "31888b".' % [where,d.dye])
		if d.has("only") and d.only not in ["m","f"]:
			c.say('%s: only should be "m" or "f".' % where)
		# band: a band, which even those wear who can wear no hat. soon: nobody can come by it yet.
		for key in ["band","soon"]:
			if d.has(key):
				if d[key] is bool:
					item[key] = d[key]
				else:
					c.wrong(where,key,"true or false",d[key])
		# Gone once it has been used. What it does is in dressing.gd.
		if d.has("use"):
			if d.use is bool and not (d.use and item.slot):
				item["use"] = d.use
			else:
				c.wrong(where,"use","true or false, and only for goods with an empty slot",d.use)
		# For a fishing hook (making/fishing.gd), and what is said as it is handed over.
		if d.has("hook"):
			if d.hook is bool and not (d.hook and item.slot):
				item["hook"] = d.hook
			else:
				c.wrong(where,"hook","true or false, and only for goods with an empty slot",d.hook)
		# Something for both hands (tools.gd): what it is for, who lends it if anybody does, and
		# what they say when it comes back.
		if d.get("slot")=="Tool" or d.has("kit"):
			item["kit"] = c.text(d,"kit",where)
			if d.get("slot")!="Tool" or d.get("kit") not in ["rod","bow"]:
				c.say('%s: kit should be "rod" or "bow", and only for something whose slot is Tool.' % where)
		if d.has("lent") or d.has("back"):
			item["lent"] = c.text(d,"lent",where)
			item["back"] = c.text(d,"back",where)
			if d.get("slot")!="Tool":
				c.say('%s: only a tool is lent.' % where)
			elif residents is Dictionary and item.lent and not known.has(item.lent):
				c.say('%s: there is no resident with the id "%s" in residents.json.%s' % [where,item.lent,c.guess(item.lent,known.keys())])
		if d.has("stack"):
			item["stack"] = c.whole(d,"stack",where,1)
		if d.has("sold"):
			item["sold"] = c.text(d,"sold",where)
		catalogue[id] = item
	out["items"] = catalogue
	# Which peoples can wear nothing in a place.
	out["barred"] = {}
	var barred: Dictionary = c.group(source,"barred","the file") if source.has("barred") else {}
	for slot in barred:
		if slot not in SLOTS or not barred[slot] is Array or barred[slot].any(func(p): return p not in ["human","elf","dwarf","halfling","zo","thoom","fen"]):
			c.say('barred: "%s" should be a place things are worn, with a list of peoples.' % slot)
		else:
			out.barred[slot] = barred[slot]
	var listed: bool = source.get("items") is Dictionary
	for id in ["white","torch","willow_rod","practice_bow"]:
		if listed and not catalogue.has(id):
			c.say('item "%s" is missing. The game gives it out by this id.' % id)
	var basics: Dictionary = c.texts(source,"starting_clothes","the file")
	c.only(basics,STARTING,"starting_clothes")
	for slot in STARTING:
		if source.get("starting_clothes") is Dictionary and not basics.has(slot):
			c.say('starting_clothes: "%s" is missing.' % slot)
		elif basics.has(slot) and listed and catalogue.get(basics[slot],{}).get("slot")!=slot:
			c.say('starting_clothes: "%s" should name an item worn as %s.' % [basics[slot],slot])
	out["basics"] = basics
	var bag := {}
	var packed = source.get("starting_bag",[])
	if not packed is Array:
		c.wrong("the file","starting_bag",'a list of item ids such as ["torch"]',packed)
		packed = []
	for id in packed:
		if not id is String or (listed and not catalogue.has(id)):
			c.say('starting_bag: "%s" is not an item.%s' % [id,c.guess(str(id),catalogue.keys())])
		elif bag.has(id) and catalogue.get(id,{}).get("slot","")!="Hand" or basics.values().has(id):
			c.say('starting_bag: "%s" is given twice.' % id)
		else:
			bag[id] = bag.get(id,0)+1
	out["bag"] = bag
	# Who gives a torch after dark to whoever has none, and what they say with it (torch.gd).
	out["torches"] = {}
	var lights: Dictionary = c.group(source,"torches","the file") if source.has("torches") else {}
	for who in lights:
		if residents is Dictionary and not known.has(who):
			c.say('torches: there is no resident with the id "%s" in residents.json.%s' % [who,c.guess(who,known.keys())])
		out.torches[who] = c.text(lights,who,"torches")
	var stock := {}
	var shops: Dictionary = c.group(source,"shops","the file")
	for who in shops:
		var where := 'shop "%s"' % who
		if residents is Dictionary and not known.has(who):
			c.say('%s: there is no resident with this id in residents.json.%s' % [where,c.guess(who,known.keys())])
		var wares := {}
		var d = shops[who]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		for id in d:
			wares[id] = c.whole(d,id,where,0)
			if listed and not catalogue.has(id):
				c.say('%s sells "%s", but there is no item with that id.%s' % [where,id,c.guess(id,catalogue.keys())])
			elif listed and catalogue[id].slot=="" and not catalogue[id].get("use",false) and not catalogue[id].get("hook",false):
				c.say('%s sells "%s", which cannot be worn or used. Goods go under selling.' % [where,id])
		stock[who] = wares
	out["stock"] = stock
	# What a shop sells so many of at once, for the one price.
	var parcels := {}
	var each: Dictionary = c.group(source,"by_the","the file") if source.has("by_the") else {}
	for id in each:
		parcels[id] = c.whole(each,id,"by_the",2)
		if not stock.values().any(func(w): return w.has(id)):
			c.say('by_the: "%s" is not in any shop.%s' % [id,c.guess(id,catalogue.keys())])
	out["parcels"] = parcels
	var prices := {}
	var selling: Dictionary = c.group(source,"selling","the file")
	for id in selling:
		prices[id] = c.whole(selling,id,"selling",0)
		if listed and not catalogue.has(id):
			c.say('selling: "%s" is not an item.%s' % [id,c.guess(id,catalogue.keys())])
		elif listed and catalogue[id].slot!="":
			c.say('selling: "%s" is clothing. Only goods with an empty slot can be sold.' % id)
	out["prices"] = prices
	# 0.84.1: what goes for a glint only by the so many.
	var lots := {}
	var by_the: Dictionary = c.group(source,"lots","the file") if source.has("lots") else {}
	for id in by_the:
		lots[id] = c.whole(by_the,id,"lots",2)
		if not selling.has(id):
			c.say('lots: "%s" is not under selling, so nobody buys it.%s' % [id,c.guess(id,selling.keys())])
	out["lots"] = lots
	out["first_pay"] = c.whole(source,"first_pay","the file",0)
	out["errand_pay"] = c.whole(source,"errand_pay","the file",0)
	build_bags(c,source,out,known if residents is Dictionary else {},catalogue)
	return out

# 0.47: how much a traveller can carry (wardrobe.gd spaces and used).
const MOST_SPACES := 30    # what the satchel page shows at once
const MOST_IN_CHEST := 42  # and what the chest beside it does
static func build_bags(c: Checker,source: Dictionary,out: Dictionary,residents: Dictionary,catalogue: Dictionary):
	out["stack"] = c.whole(source,"stack","the file",1)
	out["first_bag"] = c.text(source,"first_bag","the file")
	var bags: Dictionary = c.group(source,"bags","the file")
	var built := {}
	for id in bags:
		var where := 'bag "%s"' % id
		var d = bags[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["title","note","spaces","seller","price","needs"],where)
		var bag := {"title":c.text(d,"title",where),"note":c.text(d,"note",where),"spaces":c.whole(d,"spaces",where,1),"seller":"","price":0,"needs":{}}
		if bag.spaces>MOST_SPACES:
			c.say('%s: spaces can be at most %d, which is what the satchel shows.' % [where,MOST_SPACES])
		if catalogue.has(id):
			c.say('%s: an item already has this id. Give the bag another.' % where)
		if id!=out.first_bag:
			bag.seller = c.text(d,"seller",where)
			if residents and bag.seller and not residents.has(bag.seller):
				c.say('%s: there is no resident with the id "%s" in residents.json.%s' % [where,bag.seller,c.guess(bag.seller,residents.keys())])
			bag.price = c.whole(d,"price",where,0)
			var needs: Dictionary = c.group(d,"needs",where) if d.has("needs") else {}
			for item in needs:
				bag.needs[item] = c.whole(needs,item,where+" needs",1)
				if catalogue and catalogue.get(item,{}).get("slot","?")!="":
					c.say('%s needs "%s", which is not a trade good in items.%s' % [where,item,c.guess(item,catalogue.keys())])
		built[id] = bag
	if source.get("bags") is Dictionary and not built.has(out.first_bag):
		c.say('first_bag: there is no bag with the id "%s".%s' % [out.first_bag,c.guess(out.first_bag,built.keys())])
	out["bags"] = built
	# 0.84: rods to fish with, better than the one Tarn lends (angling.gd). What each is
	# called and looks like is with the items (tools.gd).
	var rods: Dictionary = c.group(source,"rods","the file") if source.has("rods") else {}
	out["rods"] = {}
	for id in rods:
		var where := 'rod "%s"' % id
		var d: Dictionary = c.group(rods,id,"rods")
		c.only(d,["misses","seller","price"],where)
		var made := {"title":catalogue.get(id,{}).get("title",""),"note":catalogue.get(id,{}).get("note",""),"misses":c.whole(d,"misses",where,1),"seller":c.text(d,"seller",where),"price":c.whole(d,"price",where,0)}
		if residents and made.seller and not residents.has(made.seller):
			c.say('%s: there is no resident with the id "%s" in residents.json.%s' % [where,made.seller,c.guess(made.seller,residents.keys())])
		if catalogue.get(id,{}).get("kit","")!="rod":
			c.say('%s: there should be an item with this id, whose slot is Tool and whose kit is "rod".%s' % [where,c.guess(id,catalogue.keys())])
		out.rods[id] = made
	# 0.73: the sea chest (sea_chest.gd). at is where it stands and stand the middle
	# of the ground it is opened from, reach metres to every side.
	var chest: Dictionary = c.group(source,"chest","the file")
	c.only(chest,["title","note","spaces","at","stand","reach"],"chest")
	out["chest"] = {"title":c.text(chest,"title","chest"),"note":c.text(chest,"note","chest"),"spaces":c.whole(chest,"spaces","chest",1),
		"at":c.point(chest,"at","chest"),"stand":c.point(chest,"stand","chest"),"reach":c.number(chest,"reach","chest",.5,4.0)}
	if out.chest.spaces>MOST_IN_CHEST:
		c.say('chest: spaces can be at most %d, which is what its page shows.' % MOST_IN_CHEST)

# 0.55: the maps a traveller can own and the names written on them (atlas.gd).
static func build_maps(c: Checker,source: Dictionary,residents,names,items) -> Dictionary:
	c.only(source,["about","charts","labels"],"the file")
	var known := section(residents,"residents")
	var places := section(names,"places")
	var resolved := {}
	for id in places:
		resolved[id] = str(places[id]).format(places)
	var charts: Dictionary = c.group(source,"charts","the file")
	var out := {"charts":{},"labels":[]}
	var colors := {}
	for id in charts:
		var where := 'chart "%s"' % id
		var d = charts[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["title","note","color","start","seller","price","given_by","ask","handed"],where)
		var chart := {"title":c.text(d,"title",where),"note":c.text(d,"note",where),"color":c.text(d,"color",where),"start":false,"seller":"","price":0,"given_by":"","ask":"","handed":""}
		if chart.color and not (chart.color.begins_with("#") and chart.color.length()==7 and Color.html_is_valid(chart.color)):
			c.say('%s: "color" should be a colour like "#6fa04a", not "%s".' % [where,chart.color])
		elif Color(chart.color) in [Color.WHITE,Color.BLACK]:
			c.say('%s: white and black already mean something on regions.png. Choose another colour.' % where)
		elif colors.has(Color(chart.color)):
			c.say('%s has the same colour as "%s". Each chart needs its own.' % [where,colors[Color(chart.color)]])
		colors[Color(chart.color)] = id
		if section(items,"items").has(id) or section(items,"bags").has(id):
			c.say('%s: something in items.json already has this id. Give the chart another.' % where)
		var ways := ["start","seller","given_by"].filter(func(key): return d.has(key))
		if ways.size()!=1:
			c.say('%s needs exactly one of "start", "seller" or "given_by", so there is one way to come by it.' % where)
		if d.has("start"):
			chart.start = d.start is bool and d.start
			if not chart.start:
				c.wrong(where,"start","true, or left out",d.start)
		for key in ["seller","given_by"]:
			if d.has(key):
				chart[key] = c.text(d,key,where)
				if known and chart[key] and not known.has(chart[key]):
					c.say('%s: there is no resident with the id "%s" in residents.json.%s' % [where,chart[key],c.guess(chart[key],known.keys())])
		if d.has("seller"):
			chart.price = c.whole(d,"price",where,0)
		elif d.has("price"):
			c.say('%s has a price but no seller.' % where)
		if not chart.start:
			chart.handed = c.fill(c.text(d,"handed",where),places,where)
			chart.ask = c.fill(c.text(d,"ask",where),places,where)
		out.charts[id] = chart
	if source.get("charts") is Dictionary and not out.charts.values().any(func(chart): return chart.start):
		c.say('charts: at least one needs "start": true, or a new traveller has nothing but fog.')
	var labels = source.get("labels",[])
	if not labels is Array:
		c.wrong("the file","labels","a list in [ ]",labels)
		return out
	for i in labels.size():
		var where := "label %d" % (i+1)
		var d = labels[i]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["chart","place","at","size","water","turn"],where)
		var label := {"chart":c.text(d,"chart",where),"at":c.point(d,"at",where),"size":c.whole(d,"size",where,8),"water":d.get("water",false)==true,"turn":c.number(d,"turn",where,-90,90) if d.has("turn") else 0.0}
		var place: String = c.text(d,"place",where)
		if place and not places.has(place):
			c.say('%s: "%s" is not a place in names.json.%s' % [where,place,c.guess(place,places.keys())])
		if label.chart and not out.charts.has(label.chart):
			c.say('%s: there is no chart called "%s".%s' % [where,label.chart,c.guess(label.chart,out.charts.keys())])
		# On a map it is "East Road", not "the East Road".
		var words: String = resolved.get(place,place)
		label["words"] = words.trim_prefix("the ").trim_prefix("The ")
		out.labels.append(label)
	return out

static func build_creatures(c: Checker,source: Dictionary,names,items) -> Dictionary:
	c.only(source,["about","settings","habits","tempers","kill_lines","creatures"],"the file")
	var tempers := creature_tempers(c,source)
	var called := section(names,"creatures")
	var catalogue := section(items,"items")
	explain_creatures(c,source)
	var lines: Dictionary = c.texts(source,"kill_lines","the file")
	c.only(lines,KILL_LINES,"kill_lines")
	for key in KILL_LINES:
		if source.get("kill_lines") is Dictionary and not lines.has(key):
			c.say('kill_lines: "%s" is missing.' % key)
		elif lines.has(key):
			if not "{name}" in lines[key]:
				c.say('kill_lines: "%s" should name the creature with {name}.' % key)
			if RegEx.create_from_string("[0-9]").search(lines[key]):
				c.say('kill_lines: "%s" should not show numbers. What a creature teaches stays hidden.' % key)
	var creatures: Dictionary = c.group(source,"creatures","the file")
	var out := {}
	var seen := {}
	for id in creatures:
		var where := 'creature "%s"' % id
		var d = creatures[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		var habit: String = c.text(d,"habit",where)
		if d.get("habit") is String and not HABITS.has(habit):
			c.say('%s: habit "%s" is not one the game knows (%s). A new habit needs a programmer.%s' % [where,habit,", ".join(HABITS.keys()),c.guess(habit,HABITS.keys())])
		var shape: String = c.text(d,"shape",where)
		if d.get("shape") is String and shape not in SHAPES:
			c.say('%s: shape "%s" is not one the game can draw (%s). A new shape needs a programmer.%s' % [where,shape,", ".join(SHAPES),c.guess(shape,SHAPES)])
		var settings: Array = HABITS.get(habit,[])
		var numbers: Array = CREATURE.filter(func(k): return k not in ["habit","shape","drops","variants"])+settings
		c.only(d,CREATURE+CREATURE_CHOICES+CREATURE_LISTS+["tempers"]+settings,where+" ("+habit+")" if HABITS.has(habit) else where)
		var base := {"habit":habit,"shape":shape,"kind":id}
		for key in CREATURE_CHOICES:
			base[key] = false
			if d.has(key):
				if d[key] is bool:
					base[key] = d[key]
				else:
					c.wrong(where,key,"true or false",d[key])
		for key in numbers:
			base[key] = creature_number(c,d,key,where)
		if d.has("hunts"):
			var prey: Array = d.hunts if d.hunts is Array else []
			if not d.hunts is Array:
				c.wrong(where,"hunts","a list of creature ids in [ ]",d.hunts)
			for other in prey:
				if not creatures.has(other):
					c.say('%s hunts "%s", but there is no creature with that id.%s' % [where,other,c.guess(str(other),creatures.keys())])
			base["hunts"] = prey
		if d.has("tempers"):
			base["nature"] = creature_nature(c,d,where,habit,tempers)
		base["drops"] = creature_drops(c,d,where,items,catalogue)
		if settings.has("loop_points") and d.get("loop_points") is float and (d.loop_points<2 or d.loop_points>12):
			c.say('%s: "loop_points" should be 2 to 12.' % where)
		var variants: Dictionary = c.group(d,"variants",where)
		if d.get("variants") is Dictionary and variants.is_empty():
			c.say('%s: "variants" needs at least one variant.' % where)
		var forms := []
		var weights := []
		for v in variants:
			var there := '%s variant "%s"' % [where,v]
			if seen.has(v):
				c.say('%s: the id "%s" is already used by creature "%s". Every variant needs its own id.' % [there,v,seen[v]])
				continue
			seen[v] = id
			var e = variants[v]
			if not e is Dictionary:
				c.say('%s should be a group in { }.' % there)
				continue
			c.only(e,VARIANT+numbers+["drops","tempers"]+VARIANT_BONUSES,there)
			var form := base.duplicate(true)
			for key in numbers:
				if e.has(key):
					form[key] = creature_number(c,e,key,there)
			if e.has("drops"):
				form["drops"] = creature_drops(c,e,there,items,catalogue)
			# A coat of its own may mean manners of its own (0.77).
			if e.has("tempers"):
				form["nature"] = creature_nature(c,e,there,habit,tempers)
			var weight: float = c.number(e,"weight",there,0.0,1000.0)
			var tint: String = c.text(e,"tint",there)
			if e.get("tint") is String and not Color.html_is_valid(tint):
				c.say('%s: tint "%s" is not a hex colour such as "c8a070".' % [there,tint])
			var scale: float = c.number(e,"scale",there,0.3,3.0)
			if e.has("accuracy"):
				form.accuracy = c.number(e,"accuracy",there,0.0,.3)
			if e.has("training_ranks"):
				form.training_ranks = c.number(e,"training_ranks",there,1,1000)
			if e.has("evade"):
				form.evade = c.number(e,"evade",there,0.0,.5)
			if e.has("respawn_spread"):
				form.respawn_spread = c.number(e,"respawn_spread",there,0.0,3.0)
			form["id"] = v
			form["index"] = forms.size()
			form["tint"] = Color(tint) if Color.html_is_valid(tint) else Color.WHITE
			form["scale"] = scale
			form["radius"] = form.radius*scale
			form["hold_off"] = form.hold_off*scale
			form["reach"] = maxf(form.hold_off,1.25)+.14
			form["bites"] = form.get("damage",0.0)>0
			form["name"] = called.get(v,v)
			for key in NOTICING:
				if form.get(key,0.0) is float and form.get(key,0.0)>=50.0:
					c.say('%s: "%s" is %s; it should be under 50 m. Creatures notice nothing beyond what a traveller can see, and sleep 60 m from everyone.' % [there,key,form[key]])
			if names is Dictionary and not called.has(v):
				c.say('%s has no name in names.json under creatures.' % there)
			forms.append(form)
			weights.append(weight)
		if not weights.is_empty() and weights.reduce(func(a,b): return a+b)<=0:
			c.say('%s: at least one variant needs a weight above 0.' % where)
		out[id] = {"id":id,"habit":habit,"shape":shape,"forms":forms,"weights":weights,
			"bites":forms.any(func(f): return f.bites)}
	# Kept apart from the kinds so a kind can never be called kill_lines.
	return {"kinds":out,"kill_lines":lines}

# What each temper makes of a creature (0.77): shares of its kind's own numbers, and
# for some a way of going about it, which is code (temper.gd).
static func creature_tempers(c: Checker,source: Dictionary) -> Dictionary:
	var out := {}
	var given: Dictionary = c.group(source,"tempers","the file")
	for id in given:
		var where := 'temper "%s"' % id
		var d = given[id]
		if not d is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(d,["about","move"]+TEMPER,where)
		c.text(d,"about",where)
		var one := {"move":""}
		for key in TEMPER:
			one[key] = c.number(d,key,where,.1,4.0)
		if d.has("move"):
			one.move = c.text(d,"move",where)
			if d.move is String and d.move not in MOVES:
				c.say('%s: move "%s" is not one the game knows (%s). A new one needs a programmer.%s' % [where,d.move,", ".join(MOVES),c.guess(d.move,MOVES)])
		out[id] = one
	return out

# How often a kind has each temper. Some ways of going about it need a creature that
# runs people down (run_speed); what charges can only "cut".
static func creature_nature(c: Checker,d: Dictionary,where: String,habit: String,tempers: Dictionary) -> Dictionary:
	var out := {}
	var given: Dictionary = c.group(d,"tempers",where)
	var runs: bool = "run_speed" in HABITS.get(habit,[])
	var total := 0.0
	for id in given:
		if not tempers.has(id):
			c.say('%s has the temper "%s", but there is no temper with that id.%s' % [where,id,c.guess(str(id),tempers.keys())])
			continue
		if tempers[id].move and not runs and not (tempers[id].move=="cut" and habit in ["guardian","lunger"]):
			c.say('%s: the habit "%s" cannot have the temper "%s".' % [where,habit,id])
		var one: Dictionary = tempers[id].duplicate()
		one["often"] = c.number(given,id,where+" tempers",0.0,1000.0)
		total += one.often
		out[id] = one
	if total<=0:
		c.say('%s: at least one temper needs a number above 0.' % where)
	return out

# The habits and settings the file explains must be the ones the game has.
static func explain_creatures(c: Checker,source: Dictionary):
	var settings: Dictionary = c.texts(source,"settings","the file")
	c.only(settings,CREATURE+CREATURE_CHOICES+CREATURE_LISTS+["tempers"]+VARIANT_BONUSES,"settings")
	for key in CREATURE+CREATURE_CHOICES+CREATURE_LISTS+["tempers"]:
		if source.get("settings") is Dictionary and not settings.has(key):
			c.say('settings: "%s" is not explained.' % key)
	var habits: Dictionary = c.group(source,"habits","the file")
	for habit in habits:
		var where := 'habit "%s"' % habit
		if not HABITS.has(habit):
			c.say('%s is not one the game knows. A new habit needs a programmer.%s' % [where,c.guess(habit,HABITS.keys())])
			continue
		var h = habits[habit]
		if not h is Dictionary:
			c.say('%s should be a group in { }.' % where)
			continue
		c.only(h,["about","settings"],where)
		c.text(h,"about",where)
		var told: Dictionary = c.texts(h,"settings",where)
		c.only(told,HABITS[habit],where+" settings")
		for key in HABITS[habit]:
			if h.get("settings") is Dictionary and not told.has(key):
				c.say('%s settings: "%s" is not explained.' % [where,key])
	for habit in HABITS:
		if source.get("habits") is Dictionary and not habits.has(habit):
			c.say('habits: "%s" is not explained.' % habit)

static func creature_number(c: Checker,d: Dictionary,key: String,where: String):
	if key in WHOLE:
		return c.whole(d,key,where,1 if key!="xp" else 0)
	return c.number(d,key,where,0.0)

static func creature_drops(c: Checker,d: Dictionary,where: String,items,catalogue: Dictionary) -> Dictionary:
	var drops := {}
	var given: Dictionary = c.group(d,"drops",where)
	for item in given:
		drops[item] = c.number(given,item,where+" drops",0.0,1.0)
		if items is Dictionary and not catalogue.has(item):
			c.say('%s drops "%s", but there is no item with that id.%s' % [where,item,c.guess(item,catalogue.keys())])
	return drops

# Reads values and records problems in plain words.
class Checker:
	var prefix: String
	var problems: Array[String]

	func _init(file: String,list: Array[String]):
		prefix = "data/"+file+".json"
		problems = list

	func say(line: String):
		problems.append("%s, %s" % [prefix,line])

	# Suggest the closest known word for a likely typo.
	func guess(word: String,options: Array) -> String:
		var best := ""
		var nearest := mini(3,maxi(1,word.length()/3)+1)
		for option in options:
			var d := distance(word.to_lower(),String(option).to_lower())
			if d<nearest:
				nearest = d
				best = option
		return ' Did you mean "%s"?' % best if best else ""

	# Edits needed to turn a into b, counting a swap of neighbours as one.
	static func distance(a: String,b: String) -> int:
		var rows := []
		for i in a.length()+1:
			var row := []
			row.resize(b.length()+1)
			row[0] = i
			rows.append(row)
		for j in b.length()+1:
			rows[0][j] = j
		for i in range(1,a.length()+1):
			for j in range(1,b.length()+1):
				var cost := 0 if a[i-1]==b[j-1] else 1
				rows[i][j] = mini(mini(rows[i-1][j]+1,rows[i][j-1]+1),rows[i-1][j-1]+cost)
				if i>1 and j>1 and a[i-1]==b[j-2] and a[i-2]==b[j-1]:
					rows[i][j] = mini(rows[i][j],rows[i-2][j-2]+1)
		return rows[a.length()][b.length()]

	func only(d: Dictionary,allowed: Array,where: String):
		for key in d:
			if key not in allowed:
				say('%s: "%s" is not a setting I know.%s' % [where,key,guess(key,allowed)])

	func missing(d: Dictionary,key: String,where: String) -> bool:
		if d.has(key):
			return false
		say('%s: "%s" is missing.' % [where,key])
		return true

	func wrong(where: String,key: String,wanted: String,value):
		say('%s: "%s" should be %s, not %s.' % [where,key,wanted,JSON.stringify(value)])

	func text(d: Dictionary,key: String,where: String) -> String:
		if missing(d,key,where):
			return ""
		if not d[key] is String:
			wrong(where,key,"text in quotes",d[key])
			return ""
		return d[key]

	func number(d: Dictionary,key: String,where: String,low:=-1e9,high:=1e9) -> float:
		if missing(d,key,where):
			return 0.0
		var v = d[key]
		if not (v is float or v is int) or not is_finite(v):
			wrong(where,key,"a number",v)
			return 0.0
		if v<low or v>high:
			say('%s: "%s" is %s, but should be between %s and %s.' % [where,key,str(v),str(low),str(high)])
		return v

	func whole(d: Dictionary,key: String,where: String,low:=0) -> int:
		if missing(d,key,where):
			return 0
		var v = d[key]
		if not (v is float or v is int) or v!=floorf(v) or absf(v)>1e9:
			wrong(where,key,"a whole number",v)
			return 0
		if v<low:
			say('%s: "%s" should be at least %d.' % [where,key,low])
		return int(v)

	func group(d: Dictionary,key: String,where: String) -> Dictionary:
		if missing(d,key,where):
			return {}
		if not d[key] is Dictionary:
			wrong(where,key,"a group in { }",d[key])
			return {}
		return d[key]

	# A list of spoken lines, each short enough for where it is shown.
	func lines(d: Dictionary,key: String,where: String,longest: int,places: Dictionary) -> Array:
		if missing(d,key,where):
			return [""]
		var v = d[key]
		if not v is Array or v.is_empty() or v.any(func(line): return not line is String or line.strip_edges().is_empty()):
			wrong(where,key,'a list of lines like ["Hello.", "You again."]',v)
			return [""]
		var out := []
		for line in v:
			if line.length()>longest:
				say('%s %s: "%s…" is too long to fit. Keep it under %d letters.' % [where,key,line.left(24),longest])
			out.append(fill(line,places,where+" "+key))
		return out

	# A group whose every value is text.
	func texts(d: Dictionary,key: String,where: String) -> Dictionary:
		var g := group(d,key,where)
		var out := {}
		for k in g:
			if g[k] is String:
				out[k] = g[k]
			else:
				wrong(where+" "+key,k,"text in quotes",g[k])
		return out

	func numbers(d: Dictionary,key: String,count: int,where: String) -> Array:
		if missing(d,key,where):
			return []
		var v = d[key]
		if not v is Array or v.size()!=count or v.any(func(n): return not (n is float or n is int)):
			wrong(where,key,"a list of %d numbers like [1, 2%s]" % [count,", 3" if count==3 else ""],v)
			return []
		return v

	func point(d: Dictionary,key: String,where: String) -> Vector2:
		var v := numbers(d,key,2,where)
		return Vector2(v[0],v[1]) if v.size()==2 else Vector2.ZERO

	# Replace {place} with its name. Unknown names are reported.
	func fill(line: String,places: Dictionary,where: String) -> String:
		var pattern := RegEx.create_from_string("\\{([^{}]*)\\}")
		for m in pattern.search_all(line):
			var id := m.get_string(1)
			if not places.has(id):
				say('%s: "{%s}" is not a place in names.json.%s' % [where,id,guess(id,places.keys())])
			elif "{" in str(places[id]):
				say('%s: "{%s}" names a place that is itself made from another place. Use the other place directly.' % [where,id])
		return line.format(places)
