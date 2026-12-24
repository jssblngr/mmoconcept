extends RefCounted

# What residents say after the first meeting (0.43). The words live in
# data/voices.json; this chooses among them. Chosen where the traveller's
# record lives (the server online, the game solo), like every other reply.
#
# A line is only repeated once everything else that suits the moment has
# been said. What has been said is remembered for the session, never saved.
# Words only: nothing here changes a lesson, a price or an errand, and the
# first answer to a question is always the full one in residents.json.

const Content = preload("res://content.gd")
const Clock = preload("res://clock.gd")
const Moonlight = preload("res://moonlight.gd")
const HURT := .45          # of their Health
const SOON := 20000        # ms since they last spoke
const NEWS := 6

static var VOICES: Dictionary = Content.data("voices")

# context: hour, hurt (0 to 1 of Health left), news (what others did lately)
# and me (this traveller's name), as world.gd and coast.gd fill it in.
static func greeting(book,id: String,hello: String,context: Dictionary,rng: RandomNumberGenerator) -> String:
	var g: Dictionary = VOICES.get("greetings",{}).get(id,{})
	var now := Time.get_ticks_msec()
	var since: int = now-book.greeted.get(id,-SOON*2)
	book.greeted[id] = now
	if g.is_empty():
		return hello
	if context.get("health",1.0)<HURT and g.has("hurt"):
		return pick(book,id,g.hurt,rng)
	if since<SOON and rng.randf()<.6:
		return pick(book,id,VOICES.soon,rng)
	var told := gossip(book,context,rng)
	if told and rng.randf()<.4:
		return told
	var hour: float = context.get("hour",Clock.CALM)
	var fitting: Array = g["any"]+g.get("night" if id==Moonlight.POOL.keeper and Moonlight.nightfall(hour) else Clock.period(hour),[])
	fitting += g.get(book.profession,[])
	return pick(book,id,fitting,rng)

# Something another traveller really did, once each. Never about the listener.
static func gossip(book,context: Dictionary,rng: RandomNumberGenerator) -> String:
	var fresh: Array = context.get("news",[]).filter(func(n):
		return n.id not in book.told and context.get("me","") not in [n.words.get("who",""),n.words.get("helper","")])
	if fresh.is_empty():
		return ""
	var item: Dictionary = fresh.back()
	book.told.append(item.id)
	var lines: Array = VOICES.news.get(item.kind,[])
	return "" if lines.is_empty() else String(lines[rng.randi()%lines.size()]).format(item.words)

# The full answer the first time, then other ways of putting it.
static func topic(book,id: String,question: String,full: String,rng: RandomNumberGenerator) -> String:
	var others: Array = VOICES.get("topics",{}).get(id,{}).get(question,[])
	var key := id+"/"+question
	if others.is_empty() or not book.heard.has(key):
		book.heard[key] = [full]
		return full
	return pick(book,key,[full]+others,rng)

# Any line not yet used; once all are, any but the last one said.
static func pick(book,key: String,lines: Array,rng: RandomNumberGenerator) -> String:
	var used: Array = book.heard.get(key,[])
	var left := lines.filter(func(line): return line not in used)
	if left.is_empty():
		var last = used.back()
		used = used.filter(func(line): return line not in lines or line==last)
		left = lines.filter(func(line): return line!=last)
		if left.is_empty():
			left = lines
	var line: String = left[rng.randi()%left.size()]
	used.append(line)
	book.heard[key] = used
	return line

# Said when an open question (muse.gd) finds no answer.
static func shrug(book,rng: RandomNumberGenerator) -> String:
	return pick(book,"unsure",VOICES.unsure,rng)

# Talk between residents who stand together, or one muttering alone, as
# [[id, line], ...]. Empty when there is nothing to say.
# missing: what they say when they have lost something (needs.gd), which is then
# on their mind more than anything else.
static func exchange(id: String,beside: Array,hour: float,rng: RandomNumberGenerator,missing:=[]) -> Array:
	if missing and rng.randf()<.6:
		return [[id,missing[rng.randi()%missing.size()]]]
	var period := Clock.period(hour)
	var fitting: Array = VOICES.get("exchanges",[]).filter(func(e):
		return e.lines.any(func(l): return l[0]==id) and e.lines.all(func(l): return l[0]==id or l[0] in beside) and (e.when.is_empty() or period in e.when))
	if fitting:
		return fitting[rng.randi()%fitting.size()].lines
	var alone: Array = VOICES.get("asides",{}).get(id,[])
	if alone.is_empty() or not beside.is_empty() and rng.randf()<.5:
		return []
	return [[id,alone[rng.randi()%alone.size()]]]
