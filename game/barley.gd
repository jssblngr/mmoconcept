extends RefCounted

# The hill that used to be barley (0.119, docs/review-0.118-goals.md, data/barley.json):
# the village grumbles about it, Orris can be asked, and Corrie at the hole would like the
# red ones to be fewer.
#
# Nobody is given a task. It counts from the first red one that still teaches them
# anything, asked or not, as with Orris and his rats, and nobody is told how many are left.
# Corrie thanks them once, with what their next lesson takes (wardrobe.gd thank).
#
# Everything is decided where the record lives. hill, how many it has been, is saved and
# never sent. That they were asked and thanked are marks among the visits, which the
# client has, for the key items.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const KEY := "barley "          # before what they say, in the answers
const ASKED := "barley_asked"
const THANKED := "barley_thanked"
const SAID := "barley_said_"    # and who has said something about it
static var DATA: Dictionary = Content.data("barley")

static func ours(key: String) -> bool:
	return key.begins_with(KEY)

static func counts(kind: Dictionary) -> bool:
	return kind.get("kind","")==DATA.kind

static func asked(book) -> bool:
	return ASKED in book.visits and THANKED not in book.visits

static func thanked(book) -> bool:
	return THANKED in book.visits

static func enough(book) -> bool:
	return book.hill>=DATA.many

# One of them has fallen, and they had a hand in it (wardrobe.gd learn).
static func fell(book,kind: Dictionary):
	if not counts(kind) or thanked(book) or enough(book) or book.gain_for(kind)<=0:
		return
	book.hill += 1
	if enough(book) and asked(book) and book.fight:
		book.fight.log_event(DATA.enough)

# Whether those by the door teach them nothing any more.
static func past_the_door(book) -> bool:
	return book.gain_for(load("res://encounter.gd").FORMS[DATA.above])<=0

# What can be brought up with them now: [key, label] pairs.
static func offers(book,id: String) -> Array:
	if id==DATA.gossip.who:
		return [[KEY+"what",DATA.gossip.ask]]
	if id!=DATA.keeper or thanked(book):
		return []
	if enough(book):
		return [[KEY+"tell",DATA.tell]]
	return [[KEY+"how",DATA.how]] if asked(book) else [[KEY+"help",DATA.offer]]

static func answer(book,id: String,key: String) -> Dictionary:
	if not offers(book,id).any(func(o): return o[0]==key):
		return {}
	var said := ""
	match key.trim_prefix(KEY):
		"what":
			said = DATA.gossip.since if thanked(book) else DATA.gossip.near if book.ranks()>=DATA.gossip.ready else DATA.gossip.far
		"help":
			book.visits.append(ASKED)
			said = DATA.deep if past_the_door(book) else DATA.begin
		"how":
			for step in DATA.waits:
				if book.hill>=step[0]:
					said = step[1]
			if past_the_door(book):
				said += " "+DATA.lower
		"tell":
			if ASKED not in book.visits:
				book.visits.append(ASKED)
			book.visits.append(THANKED)
			said = DATA.thanks
			book.fight.log_event(DATA.learned)
			book.thank()
	return {"message":said,"review":""}

# How the keeper greets somebody they know: by what sort of day it has been, or by what
# this one has done. "" for the usual.
static func hail(book,id: String,context: Dictionary,rng: RandomNumberGenerator) -> String:
	if id!=DATA.keeper:
		return ""
	var lines: Array = DATA.fewer if context.get("fewer",0)>=DATA.busy else DATA.after if thanked(book) and rng.randf()<.5 else []
	return preload("res://voices.gd").pick(book,id,lines,rng) if lines else ""

# What others say of it to whoever did it, each once.
static func remark(book,who: String) -> String:
	if not thanked(book) or SAID+who in book.visits:
		return ""
	for r in DATA.remarks:
		if r.who==who:
			book.visits.append(SAID+who)
			return r.line
	return ""

# How many have fallen today, whoever did it. Kept for as long as the world runs.
class Toll:
	var day := -1
	var many := 0
	func fell(kind: Dictionary,today: int):
		if kind.get("kind","")!=Content.data("barley").kind:
			return
		many = so_far(today)+1
		day = today
	func so_far(today: int) -> int:
		return many if day==today else 0
