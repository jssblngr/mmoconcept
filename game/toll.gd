extends RefCounted

# Guarded gates (0.48). The captain at Chum's Toll turns away anyone too
# green to help Fort Rostock, unless they pay. A gate is a line across a road
# (a gate marker on a tile, world/map.gd gates); who may cross is worked out
# here, on the server online and in the game solo, and told to a traveller's
# own client only as the name of a way that is open to them (motion.gd
# passes). Rules, price and words are in data/gates.json.

const Content = preload("res://content.gd")
static var GATES: Dictionary = Content.data("gates")
const NEAR := 7.0            # how close before the keeper speaks
const FORGET := 16.0         # and how far before they would again
const ACROSS := 30.0         # a toll is used up this far beyond the bar

# Ways and gates share one list of what is open to a traveller.
static func key(id: String) -> String:
	return "gate "+id

static func admitted(book,id: String) -> bool:
	return book.ranks()>=GATES[id].ranks

static func open(book,gates: Array) -> Dictionary:
	var out := {}
	for gate in gates:
		if GATES.has(gate.gate) and (gate.gate in book.tolls or admitted(book,gate.gate)):
			out[key(gate.gate)] = true
	return out

# The keeper's opinion, in words.
static func opinion(book,id: String) -> String:
	var share: float = book.ranks()/maxf(1.0,GATES[id].ranks)
	var line := ""
	for pair in GATES[id].judged:
		if share>=pair[0]:
			line = pair[1]
	return line

static func pay(book,id: String) -> bool:
	var price: int = GATES[id].toll
	if id in book.tolls or admitted(book,id) or book.glints<price:
		return false
	book.glints -= price
	book.tolls.append(id)
	book.apply_training()
	return true

# Whether any keeper could have something to say to somebody here.
static func close(map,p: Vector2) -> bool:
	for gate in map.gates:
		if p.distance_squared_to(gate.at)<NEAR*NEAR:
			return true
	return false

# After each step: the keeper speaks to whoever walks up, and a toll is used
# up once its traveller is well across. True when the traveller's own record
# changed. book.hailed is never saved or sent.
static func watch(book) -> bool:
	var motion = book.fight.motion
	var changed := false
	for gate in motion.map.gates:
		var id: String = gate.gate
		if not GATES.has(id):
			continue
		var off: Vector2 = motion.point-gate.at
		var past: float = off.dot(gate.along)
		if past>ACROSS and id in book.tolls:
			book.tolls.erase(id)
			book.apply_training()
			changed = true
			if off.length()<ACROSS*2:
				book.fight.log_event(GATES[id].used)
		if past<0 and off.length()<NEAR:
			if not book.hailed.has(id):
				book.hailed[id] = true
				book.fight.log_event(GATES[id].wave if admitted(book,id) else GATES[id].paid if id in book.tolls else GATES[id].halt)
		elif off.length()>FORGET:
			book.hailed.erase(id)
	return changed

# ------------------------------------------------------------- in conversation

static func taken_by(who: String) -> String:
	for id in GATES:
		if who in GATES[id].takes:
			return id
	return ""

static func offers(book,who: String) -> Array:
	var id := taken_by(who)
	if id=="":
		return []
	var out := []
	if who==GATES[id].keeper:
		out.append(["gate judge",GATES[id].ask])
	if not admitted(book,id) and id not in book.tolls:
		out.append(["gate pay",GATES[id].offer])
	return out

static func answer(book,who: String,what: String) -> Dictionary:
	var id := taken_by(who)
	if id=="" or what not in ["gate judge","gate pay"]:
		return {}
	if what=="gate judge":
		return {"message":opinion(book,id)}
	if admitted(book,id):
		return {"message":opinion(book,id)}
	if id in book.tolls or pay(book,id):
		return {"message":GATES[id].thanks}
	return {"message":GATES[id].poor}
