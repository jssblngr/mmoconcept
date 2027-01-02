extends RefCounted

# "Heard anything?" (0.121, data/hearsay.json). Whoever keeps an inn, a fire or a store has
# heard something from somebody who came through.
#
# They tell of a place where this traveller has never been, or of somebody they have never
# met, and never of one that would be the death of them. It is no task. Nobody waits for them
# to go, nobody asks how it was, and there is nothing to be had for it. Whoever gets there
# finds out what was meant, and the log says so, once.
#
# Decided where the record lives. What they have been told stands among their visits, in the
# order they heard it, which the client has, for the key items: "hearsay light host" until
# they have been, and "hearsay light" from then on.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const Residents = preload("res://residents.gd")
const KEY := "hearsay "
const ASK := "hearsay ask"
const TODAY := "hearsay "       # and by whom, among what they have been asked today (needs.gd)
static var DATA: Dictionary = Content.data("hearsay")
static var _by := {}            # id -> rumour

static func ours(key: String) -> bool:
	return key.begins_with(KEY)

static func rumour(id: String) -> Dictionary:
	if _by.is_empty():
		for r in DATA.rumours:
			_by[r.id] = r
	return _by.get(id,{})

# What they have heard and not seen for themselves, the oldest first: [[rumour, keeper]].
static func open(book) -> Array:
	var out := []
	for mark in book.visits:
		if mark is String and mark.begins_with(KEY):
			var parts: PackedStringArray = mark.split(" ")
			if parts.size()==3 and rumour(parts[1]) and DATA.none.has(parts[2]):
				out.append([rumour(parts[1]),parts[2]])
	return out

static func heard(book,id: String) -> bool:
	return book.visits.any(func(mark): return mark is String and mark.begins_with(KEY) and mark.get_slice(" ",1)==id)

# Whether they have been there already, or know whoever it is about.
static func knows(book,r: Dictionary) -> bool:
	if r.get("who",""):
		return r.who in book.visits
	return r.has("at") and book.walks.knows(r.at)

static func offers(_book,id: String) -> Array:
	return [[ASK,DATA.question]] if DATA.none.has(id) else []

# What this keeper would tell them next: the nearest to what they are able for.
static func next(book,id: String) -> Dictionary:
	var best := {}
	var able: int = book.ranks()
	for r in DATA.rumours:
		if r.says.has(id) and r.from<=able and (not best or r.from>best.from) and not heard(book,r.id) and not knows(book,r):
			best = r
	return best

static func answer(book,id: String,day: int,rng: RandomNumberGenerator) -> Dictionary:
	if not DATA.none.has(id):
		return {}
	if book.errands.asked.get(TODAY+id,-1)==day:
		return {"message":DATA.enough[rng.randi()%DATA.enough.size()],"review":""}
	var r := next(book,id)
	if r.is_empty():
		return {"message":DATA.none[id],"review":""}
	book.errands.asked[TODAY+id] = day
	book.visits.append(KEY+r.id+" "+id)
	return {"message":r.says[id],"review":""}

# Once a second, for whoever is on their feet: whether they stand where somebody said. The
# line for the log, or "".
static func found(book,p: Vector2) -> String:
	var line := ""
	for pair in open(book):
		var r: Dictionary = pair[0]
		if r.who in book.visits if r.get("who","") else r.has("at") and p.distance_to(r.at)<=r.near:
			book.visits[book.visits.find(KEY+r.id+" "+pair[1])] = KEY+r.id
			line = DATA.found.format({"teller":Residents.PEOPLE[pair[1]].title.get_slice("  ·  ",0)})
	return line

# The last few of them, the newest first.
static func wanted(book) -> Array:
	var out := open(book)
	out.reverse()
	return out.slice(0,DATA.kept)
