extends RefCounted

# What people in Pebblewick are missing (0.62). The words live in
# data/needs.json; this draws the day's lot and keeps what each traveller has
# done about it.
#
# Every day of the world the same few people are each missing one thing, the
# same for everybody, worked out from the day alone. Nobody is told: they
# mutter about it, or say so when they are asked. The thing lies somewhere, or
# somebody else has it. Bringing it earns a word of thanks and nothing that
# could be sold, spent or counted, so there is nothing here to milk. What one
# traveller has found and handed over is only so for them. For everybody else
# it still lies where it lay.
#
# Decided where the traveller's record lives: the server online, the game solo.
# A client works out for itself what lies about, only to draw it.

const Content = preload("res://content.gd")
const REACH := 2.3           # how near a thing can be picked up, m
const GIVE := "give"
const ASK := "missing"
const HERE := -2             # a client is told what is of today, never which day it is
const FETCH := "fetch "      # and whose it is

static var DATA: Dictionary = Content.data("needs")
static var _day := -1
static var _today := {}

# A whole number from 0 to 4294967295 for each n, on every computer the same.
static func lot(n: int) -> int:
	n = ((n^(n>>16))*0x45d9f3b)&0xffffffff
	n = ((n^(n>>16))*0x45d9f3b)&0xffffffff
	return n^(n>>16)

# Who is missing what on this day: id -> need, with place added when it lies
# somewhere. Never the same thing two days running for anybody.
static func today(day: int) -> Dictionary:
	if day==_day:
		return _today
	var people: Dictionary = DATA.get("residents",{})
	var ids := people.keys()
	ids.sort()
	var drawn := []
	for i in ids.size():
		drawn.append([lot(day*64+i),i])
	drawn.sort_custom(func(a,b): return a[0]<b[0])
	_today = {}
	_day = day
	for pair in drawn.slice(0,DATA.get("each_day",0)):
		var id: String = ids[pair[1]]
		var needs: Array = people[id].needs
		var need: Dictionary = needs[posmod(day+pair[1],needs.size())].duplicate()
		if need.has("places"):
			need.place = need.places[lot(day*64+pair[1]+977)%need.places.size()]
		_today[id] = need
	return _today

# What one of them is missing today, or nothing. Tovin always is.
static func need_of(id: String,day: int) -> Dictionary:
	return DATA.quiet if DATA.get("quiet",{}).get("resident","")==id else today(day).get(id,{})

# How many times this traveller has been of use to anybody.
static func kindness(book) -> int:
	return book.slips.values().reduce(func(total,n): return total+n,0)

static func need_by(thing: String) -> Array:
	if DATA.get("quiet",{}).get("thing","")==thing:
		return [DATA.quiet.resident,DATA.quiet]
	for id in DATA.get("residents",{}):
		for need in DATA.residents[id].needs:
			if need.thing==thing:
				return [id,need]
	return []

# ------------------------------------------------------------ what each has done

# asked, held and helped each keep the day it happened, by resident or thing.
static func blank() -> Dictionary:
	return {"asked":{},"held":{},"helped":{}}

# From a save, or whatever stands in its place.
static func read(from) -> Dictionary:
	var out := blank()
	if from is Dictionary:
		for key in out:
			var part = from.get(key)
			if part is Dictionary:
				for id in part:
					if id is String and (part[id] is float or part[id] is int) and out[key].size()<64:
						out[key][id] = int(part[id])
	return out

static func bare(errands: Dictionary) -> bool:
	return errands.asked.is_empty() and errands.held.is_empty() and errands.helped.is_empty()

# Yesterday's are over. A thing still in the pocket after a second midnight has
# been fetched back, and the line that says so is returned with whether anything
# changed. The first midnight takes nothing away, and who wants it is known for as
# long as it is in the pocket (key_items.gd).
static func tidy(book,day: int) -> Array:
	var line := ""
	var changed := false
	var e: Dictionary = book.errands
	for key in ["held","asked","helped"]:
		for id in e[key].keys():
			var past: int = day-e[key][id]
			if past<0 or past>(1 if key=="held" else 0):
				if key=="asked" and past==1 and holds(book,id):
					continue
				changed = true
				if key=="held" and past>0:
					line = DATA.late
				e[key].erase(id)
	return [changed,line]

static func helped(book,id: String,day: int) -> bool:
	return book.errands.helped.get(id,-1) in [day,HERE]

# What this resident is still missing as far as this traveller is concerned.
# Something fetched for them late yesterday counts until it is handed over.
static func open(book,id: String,day: int) -> Dictionary:
	for thing in book.errands.held:
		var found := need_by(thing)
		if found and found[0]==id:
			return found[1]
	return {} if helped(book,id,day) else today(day).get(id,{})

static func holds(book,id: String) -> bool:
	return book.errands.held.keys().any(func(thing): return need_by(thing)[0]==id if need_by(thing) else false)

# Whether there is anybody today whom they could still help.
static func anybody_left(book,day: int) -> bool:
	var quiet: String = DATA.get("quiet",{}).get("resident","")
	return today(day).keys().any(func(id): return not helped(book,id,day)) or quiet!="" and not helped(book,quiet,day)

# What lies about for this traveller to see: [[id, need]].
static func lying(book,day: int) -> Array:
	var out := []
	var all := today(day)
	for id in all:
		if all[id].has("place") and not book.errands.held.has(all[id].thing) and not helped(book,id,day):
			out.append([id,all[id]])
	return out

static func at(need: Dictionary) -> Vector2:
	return Vector2(need.place[0],need.place[1])

# The one at hand, or nothing.
static func near(book,day: int,p: Vector2,storey: int) -> Dictionary:
	if storey!=0:
		return {}
	var best := REACH
	var found := {}
	for pair in lying(book,day):
		var d := p.distance_to(at(pair[1]))
		if d<best:
			best = d
			found = pair[1]
	return found

# Pick it up. The line for the log, or nothing when there is nothing there.
static func find(book,day: int,p: Vector2,storey: int) -> String:
	var need := near(book,day,p,storey)
	if need.is_empty():
		return ""
	book.errands.held[need.thing] = day
	return need.found

# ------------------------------------------------------------ in conversation

# What a traveller may say to this resident about it: [[key, words]].
static func offers(book,id: String,day: int) -> Array:
	var out := []
	var holding := holds(book,id)
	if holding:
		out.append([GIVE,open(book,id,day).give])
	var all := today(day)
	for other in all:
		var need: Dictionary = all[other]
		if need.get("from","")==id and book.errands.asked.get(other,-1)==day and not book.errands.held.has(need.thing) and not helped(book,other,day):
			out.append([FETCH+other,need.ask])
	var quiet: Dictionary = DATA.get("quiet",{})
	if quiet.get("from","")==id and kindness(book)>=quiet.after and not book.errands.held.has(quiet.thing) and not helped(book,quiet.resident,day):
		out.append([FETCH+quiet.resident,quiet.ask])
	if DATA.get("residents",{}).has(id) and not holding:
		out.append([ASK,DATA.question])
	return out

static func is_ours(key: String) -> bool:
	return key==GIVE or key==ASK or key.begins_with(FETCH)

# {"message"} and, when something was handed over, {"met": id}; or nothing.
static func reply(book,id: String,key: String,day: int,rng: RandomNumberGenerator) -> Dictionary:
	if key==ASK and DATA.get("residents",{}).has(id):
		var need := open(book,id,day)
		if need.is_empty():
			var lines: Array = DATA.done if helped(book,id,day) else DATA.nothing
			return {"message":lines[rng.randi()%lines.size()]}
		book.errands.asked[id] = day
		return {"message":need.tell+(" "+need.place[2] if need.has("place") else "")}
	if key==GIVE and holds(book,id):
		var need := open(book,id,day)
		book.errands.held.erase(need.thing)
		book.errands.helped[id] = day
		var done := {"message":need.thanks[rng.randi()%need.thanks.size()]+" "+slip(book,id),"met":id}
		if need.has("sits"):
			done["sits"] = need.sits
		return done
	if key.begins_with(FETCH):
		var other := key.trim_prefix(FETCH)
		if offers(book,id,day).any(func(o): return o[0]==key):
			var need := need_of(other,day)
			book.errands.held[need.thing] = day
			return {"message":need.handed}
	return {}

# The odd thing they let out about the lighthouse, a new one each time until
# they have told them all.
static func slip(book,id: String) -> String:
	var lines: Array = DATA.quiet.slips if id==DATA.quiet.resident else DATA.residents[id].slips
	var told: int = book.slips.get(id,0)
	book.slips[id] = mini(told+1,999)
	return lines[told%lines.size()]

# Said aloud to nobody by whoever is missing something, or an empty list.
static func mutters(id: String,day: int) -> Array:
	return today(day).get(id,{}).get("mutters",[])

# The first time a traveller comes by on a day somebody is missing something,
# that is what they say. After that they have other things to talk about.
static func on_their_mind(book,id: String,day: int,rng: RandomNumberGenerator) -> String:
	var lines := mutters(id,day)
	if lines.is_empty() or helped(book,id,day) or holds(book,id) or book.heard.get(id+"/need",[])==[day]:
		return ""
	book.heard[id+"/need"] = [day]
	return lines[rng.randi()%lines.size()]

# Whether a line said aloud is about something this traveller has already seen to.
static func settled(book,line: Array,day: int) -> bool:
	return line[1] in mutters(line[0],day) and (helped(book,line[0],day) or holds(book,line[0]))

# What is in a traveller's pocket, in words, for the satchel. The coal too.
static func pocket(book) -> String:
	var names: Array = book.errands.held.keys().map(func(thing): return need_by(thing)[1].title if need_by(thing) else "").filter(func(t): return t!="")
	var coal: String = book.coal_title()
	if coal:
		names.append(coal)
	if names.is_empty():
		return ""
	return "In your pocket: "+(names[0] if names.size()==1 else ", ".join(names.slice(0,-1))+" and "+names[-1])
