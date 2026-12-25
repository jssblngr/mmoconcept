extends RefCounted

# SPOILERS (docs/crafting/named.md). Creatures with names leave a part now and
# then, somebody sets it, and it is worn at the neck (0.75). Old Marrow's claw is
# the first. Words and numbers are in data/named.json.
#
# How often one has fallen without leaving anything belongs to the creature, not to
# whoever fought it: the server keeps it (named.json in world-data), or the solo
# game for itself. It is in nobody's save and no client is ever told.

const Content = preload("res://content.gd")
const FILE := "named.json"
static var DATA: Dictionary = Content.data("named")
static var CREATURES: Dictionary = DATA.creatures
static var PIECES: Dictionary = DATA.pieces
const NECK := "Neck"
const ASK := "show "
const SET := "set "
const KEEP := "keep "

# ---------------------------------------------------------------- the odds

# creature id -> [how often it has fallen since it last left anything, the day it last counted]
var falls := {}
var changed := false
var sure := false            # development, solo only: the next one leaves it
var dice := RandomNumberGenerator.new()

# A file's word for it. Whatever is spoilt is as if it had never been.
static func read(saved) -> Dictionary:
	var out := {}
	for id in saved if saved is Dictionary else {}:
		var was = saved[id]
		if CREATURES.has(id) and was is Array and was.size()==2 and was.all(func(n): return (n is float or n is int) and is_finite(n) and n==floorf(n)) and was[0]>=0 and was[0]<=1000:
			out[id] = [int(was[0]),int(was[1])]
	return out

static func leaves(id: String) -> String:
	return CREATURES[id].leaves if CREATURES.has(id) else ""

func chance(id: String) -> float:
	return minf(1.0,DATA.step*(falls.get(id,[0,0])[0]+1))

# One has fallen. taught: whether anybody there still learns from it. The item it
# leaves, or "".
func fell(id: String,taught: bool,day: int) -> String:
	if not CREATURES.has(id):
		return ""
	var was: Array = falls.get(id,[0,-1000000])
	if not sure and (not taught or absi(day-was[1])<DATA.rest):
		return ""
	var given := sure or dice.randf()<chance(id)
	sure = false
	falls[id] = [0 if given else was[0]+1,day]
	changed = true
	return leaves(id) if given else ""

# ---------------------------------------------------------------- worn

# What a heavy blow costs whoever wears this, 1 being the usual.
static func heavy_balance(worn: Dictionary) -> float:
	return PIECES.get(worn.get(NECK,""),{}).get("heavy_balance",1.0)

# Too much of a find for a heap that is gone in a minute and a half.
static func precious(item: Dictionary) -> bool:
	return item.get("rare",false) or item.slot==NECK

# ---------------------------------------------------------------- being set

static func has_piece(book,id: String) -> bool:
	return book.bag.has(id) or book.worn.values().has(id)

# What somebody who sets one can be asked: first what it is, then for the work.
static func offers(book,who: String) -> Array:
	for id in PIECES:
		var p: Dictionary = PIECES[id]
		if p.setter!=who or book.bag.get(p.part,0)<=0:
			continue
		if book.reviewing==SET+id:
			return [[SET+id,p.lines.set],[KEEP+id,p.lines.keep]]
		return [[ASK+id,p.lines.ask]]
	return []

static func ours(key: String) -> bool:
	return [ASK,SET,KEEP].any(func(verb): return key.begins_with(verb) and PIECES.has(key.trim_prefix(verb)))

# Decided where the traveller's record lives. {} when it is none of theirs.
static func answer(book,who: String,key: String) -> Dictionary:
	if not ours(key):
		return {}
	var id := key.get_slice(" ",1)
	var p: Dictionary = PIECES[id]
	if p.setter!=who or book.bag.get(p.part,0)<=0:
		return {}
	var asked: bool = book.reviewing==SET+id
	book.reviewing = ""
	if key==ASK+id:
		book.reviewing = SET+id
		return {"message":p.lines.shown}
	if key==KEEP+id or not asked:
		return {"message":p.lines.kept}
	if has_piece(book,id):
		return {"message":p.lines.second}
	if book.glints<p.price or p.needs.keys().any(func(item): return book.bag.get(item,0)<p.needs[item]):
		return {"message":p.lines.short}
	book.glints -= p.price
	for item in p.needs:
		book.spend(item,p.needs[item])
	book.spend(p.part,1)
	# It takes the room its part had, so it never needs any.
	book.add(id)
	book.fight.log_event("%s is in your satchel." % book.ITEMS[id].title)
	return {"message":p.lines.done,"selected":id}

# What somebody says to whoever wears one, once a visit.
static func remark(book,who: String) -> String:
	var id: String = book.worn.get(NECK,"")
	var line: String = PIECES.get(id,{}).get("remarks",{}).get(who,"")
	if not line or book.heard.has(who+"/"+id):
		return ""
	book.heard[who+"/"+id] = [line]
	return line
