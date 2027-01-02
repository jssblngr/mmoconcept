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
#
# Afterwards Corrie wonders what they do down there (0.121). Whoever has stood on one of the
# floors, however they got there, can say what colour it is, and is thanked for each of them
# once. Where they have stood is known from where they have walked (walks.gd). And last there is
# the one at the bottom: everybody who had a real part in her end is thanked for it once, as often
# as she comes back. While she is gone Corrie has a row sown, and the ale is better.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const KEY := "barley "          # before what they say, in the answers
const ASKED := "barley_asked"
const THANKED := "barley_thanked"
const SAID := "barley_said_"    # and who has said something about it
const CURIOUS := "barley_curious" # asked what they do down there
const FLOOR := "barley_floor_"  # and which of the floors they have told of
const SLEW := "barley_bottom"   # had a part in the end of the one at the bottom, and
const TOLD := "barley_told"     # has said so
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
	if id!=DATA.keeper:
		return []
	var out := []
	if not thanked(book):
		out.append([KEY+"tell",DATA.tell] if enough(book) else [KEY+"how",DATA.how] if asked(book) else [KEY+"help",DATA.offer])
	var floor_ := to_tell(book)
	if floor_:
		out.append([KEY+"floor "+floor_.id,floor_.say])
	elif thanked(book) and CURIOUS not in book.visits and not all_told(book):
		out.append([KEY+"below",DATA.floors.ask])
	if had_part(book) and TOLD not in book.visits:
		out.append([KEY+"bottom",DATA.bottom.say])
	return out

# The uppermost floor they have stood on and not told of, or nothing.
static func to_tell(book) -> Dictionary:
	var left: Array = DATA.floors.each.filter(func(f): return FLOOR+f.id not in book.visits)
	if left.is_empty():
		return {}
	var been := stood(book)
	for f in left:
		if f.region in been:
			return f
	return {}

static func all_told(book) -> bool:
	return DATA.floors.each.all(func(f): return FLOOR+f.id in book.visits)

# The regions under the ground in which they have set foot. They lie far out to the east of
# everything else (world/doorway.gd), so only those squares are looked at.
const UNDER := 12000.0
static func stood(book) -> Array:
	var out := []
	var map = book.fight.motion.map if book.fight else null
	if not map:
		return out
	var walks = book.walks
	for tile: Vector2i in walks.tiles:
		if tile.x*walks.TILE<UNDER:
			continue
		for y in walks.ACROSS:
			for x in walks.ACROSS:
				if walks.tiles[tile]>>(y*walks.ACROSS+x)&1:
					var region: String = map.region_at((Vector2(tile*walks.ACROSS+Vector2i(x,y))+Vector2(.5,.5))*walks.SIDE)
					if region not in out:
						out.append(region)
	return out

# Whether they have had a part in the end of the one at the bottom. Before 0.121 that was only
# written down where at least three were there, for the friends who walk in their sleep
# (server/lucid.gd DEED). It counts as well.
const STOOD := "stood_"
static func had_part(book) -> bool:
	return SLEW in book.visits or STOOD+DATA.bottom.kind in book.visits

# She has fallen, and this traveller had a part in it. Whether it is news.
static func slew(book,kind: Dictionary) -> bool:
	if kind.get("id","")!=DATA.bottom.kind or book.spared or SLEW in book.visits:
		return false
	book.visits.append(SLEW)
	return true

# Whether somebody is greeted differently while she is gone, so that the world needs to look.
static func minds(id: String) -> bool:
	return id in [DATA.keeper,DATA.gossip.who]

# Whether she is dead just now. The dead stay in the list until they are back, however far
# everybody is from there (encounter.gd waken).
static func gone(roster) -> bool:
	return roster.list.any(func(s): return s.health<=0 and s.definition.id==DATA.bottom.kind)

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
		"below":
			book.visits.append(CURIOUS)
			said = DATA.floors.begin
		"bottom":
			book.visits.append(TOLD)
			said = DATA.bottom.answer
			book.fight.log_event(DATA.bottom.learned)
			for i in DATA.bottom.thanks:
				book.thank()
	if key.begins_with(KEY+"floor "):
		var floor_ := to_tell(book)
		book.visits.append(FLOOR+floor_.id)
		said = floor_.answer
		book.fight.log_event(DATA.floors.learned)
		book.thank()
	return {"message":said,"review":""}

# How the keeper greets somebody they know: by what sort of day it has been, or by what
# this one has done. "" for the usual.
static func hail(book,id: String,context: Dictionary,rng: RandomNumberGenerator) -> String:
	if context.get("gone",false) and minds(id):
		return preload("res://voices.gd").pick(book,id,DATA.bottom.sown if id==DATA.keeper else DATA.bottom.ale,rng)
	if id!=DATA.keeper:
		return ""
	var lines: Array = DATA.fewer if context.get("fewer",0)>=DATA.busy else DATA.after if thanked(book) and rng.randf()<.5 else []
	return preload("res://voices.gd").pick(book,id,lines,rng) if lines else ""

# Whether Corrie is still waiting to hear what colour it is down there.
static func curious(book) -> bool:
	return CURIOUS in book.visits and not all_told(book)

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
