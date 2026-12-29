extends RefCounted

# Sinners Refuge (docs/upper-lakes.md, data/refuge.json): the Slate, what people there call
# whoever is on it, and the two who don't speak and send others to say so.
#
# What somebody did is one word out of eight, kept with the traveller (wardrobe.gd deed,
# saved). A client only says which, and everything is looked up here, where the record lives.
# It never touches anything that counts. What is carried between the two is for this visit.

const Content = preload("res://content.gd")
const KEY := "slate "            # before a deed's id, in what is said to Una
const SLATE := "slate"           # in book.reviewing, while she waits for an answer
const WORD := "word "            # passing something on
const CARRIED := "refuge/word"   # in book.heard: how many of them have been said
static var DATA: Dictionary = Content.data("refuge")

static func ours(key: String) -> bool:
	return key==SLATE or key.begins_with(KEY) or key.begins_with(WORD)

static func deed(d) -> String:
	return d if d is String and DATA.deeds.has(d) else ""

static func said(book) -> int:
	return int(book.heard[CARRIED][0]) if book.heard.has(CARRIED) else -1

# What can be brought up with them now: [key, label] pairs.
static func offers(book,id: String) -> Array:
	var out := []
	if id==DATA.keeper:
		if book.reviewing==SLATE:
			return DATA.deeds.keys().map(func(d): return [KEY+d,DATA.deeds[d].did])
		out.append([SLATE,DATA.change if book.deed else DATA.ask])
	var steps: Array = DATA.errand.steps
	var at := said(book)
	if at<0 and id==DATA.errand.from:
		out.append([WORD+"ask",DATA.errand.ask])
	elif at>=0 and at<steps.size() and steps[at].to==id:
		out.append([WORD+"tell",steps[at].say])
	return out

static func answer(book,id: String,key: String) -> Dictionary:
	if not offers(book,id).any(func(o): return o[0]==key):
		return {}
	var asked: bool = book.reviewing==SLATE
	book.reviewing = ""
	if key==SLATE:
		book.reviewing = SLATE
		return {"message":DATA.asks_again if book.deed else DATA.asks,"review":""}
	if key.begins_with(KEY) and asked:
		book.deed = key.trim_prefix(KEY)
		return {"message":DATA.deeds[book.deed].says,"review":""}
	var at := said(book)
	book.heard[CARRIED] = [at+1]
	return {"message":DATA.errand.begin if at<0 else DATA.errand.steps[at].answer,"review":""}

# What they say to somebody who is on the Slate, now and then. "" most of the time.
static func hail(book,id: String,rng: RandomNumberGenerator) -> String:
	if not book.deed or not DATA.hails.has(id) or rng.randf()>=DATA.share:
		return ""
	var lines: Array = DATA.hails[id]
	var line: String = lines[rng.randi()%lines.size()].format({"called":DATA.deeds[book.deed].called})
	return line.left(1).to_upper()+line.substr(1)

# What the buyer here says to goods, given how many were sold (0 for none) and what of.
static func bought(count: int,left: int,lot: int,glints: String) -> String:
	var kind := "none" if count<=0 and left<=0 else "lot" if count<=0 else "one" if count==1 else "some" if left>0 else "all"
	return DATA.buys[kind].format({"count":count,"lot":lot,"glints":glints})

# Whether the Bailiff has been, on a day of the world. The same everywhere, for everybody.
static func been(day: float) -> bool:
	return posmod(floori(day)*7+4,DATA.bailiff)==0
