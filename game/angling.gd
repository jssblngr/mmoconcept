extends RefCounted

# How good somebody is at fishing, and what that means for a fish on their line
# (docs/crafting/fishing.md). Skill comes from fish and from nothing else. It
# is never shown as a number: the line tells them, and so does Tarn.
#
# A fish above their skill wears the line at every pull, answered or not. So
# one a little too strong can be held by somebody who makes no mistake, and one
# far too strong by nobody. There are no dice in it.
#
# The numbers and the words are under tuning in the fishing block of
# data/making.json, and the rods under rods in data/items.json.

const Content = preload("res://content.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Tools = preload("res://tools.gd")
const CRAFT := "fishing"     # its name among a traveller's crafts (wardrobe.gd)
const LOAN := "willow_rod"   # the one Tarn lends (data/items.json)
const FISH := 100            # what one fish of their own level teaches
const MOST := 100.0
const SEEN := "purse_seen"   # among their visits: they have looked down Old Arrears’ throat (making/fishing.gd)
const TOLD := "purse_told"   # and Tarn has heard of it

# Asked for when needed and never kept as this file loads: reading making.json
# loads the rules of fishing, and they load this.
static func numbers() -> Dictionary:
	return Content.data("making").get("kinds",{}).get("fishing",{}).get("tuning",{})

# ---------------------------------------------------------------- skill

# From all that fish have taught them. The first come quickly.
static func skill(taught: float,tuning:=numbers()) -> float:
	return minf(MOST,tuning.skill.slope*log(1.0+tuning.skill.step*maxf(0,taught)/FISH))

static func skill_of(book,tuning:=numbers()) -> float:
	return skill(book.craft(CRAFT),tuning)

# What a fish has to teach somebody: most when it is as good as they are or
# better, and next to nothing when it is far below them.
static func lesson(spec: Dictionary,able: float,tuning:=numbers()) -> float:
	return FISH*clampf(1.0+(spec.level-able)/tuning.skill.fades,.05,1.25)

# ---------------------------------------------------------------- a fight

# needs: pulls to answer. wear: what each pull that was answered takes from the
# line, where a missed one takes 1. limit: what the line stands. beyond: more
# than it can stand, however well they do.
static func fight(spec: Dictionary,able: float,spare:=0,tuning:=numbers()) -> Dictionary:
	var pulls := int(spec.pulls)
	var above: float = spec.level-able
	var out := {"needs":pulls,"wear":0.0,"limit":float(spec.misses)+spare,"beyond":false}
	if above>0:
		# At so much above them (reach) a line without a rod to help it parts
		# at the very last pull.
		out.wear = minf(1.0,float(spec.misses)/maxi(1,pulls-1)*above/tuning.skill.reach)
		out.beyond = out.wear*(pulls-1)>=out.limit-.0001
	else:
		out.needs = clampi(pulls-int(-above/tuning.skill.eases),mini(pulls,int(tuning.skill.least)),pulls)
	return out

# Whether they can expect to bring one in, with room for a mistake.
static func ready(spec: Dictionary,able: float,spare:=0,tuning:=numbers()) -> bool:
	var f := fight(spec,able,spare,tuning)
	return f.wear*(f.needs-1)<=f.limit*tuning.skill.ready+.0001

# ---------------------------------------------------------------- rods

# The rod they fish with: the one in their hands, or else the best they have with
# them. "" for nobody's. anywhere: the one in their sea chest counts as well.
static func rod(book,anywhere:=false) -> String:
	var held: String = book.in_hands()
	if Tools.kit(held)==Tools.ROD and not anywhere:
		return held
	var best := ""
	for id in Tools.ALL:
		if Tools.kit(id)==Tools.ROD and (book.bag.has(id) or anywhere and book.owns(id)) and (not best or spare(id)>spare(best)):
			best = id
	return best

# Whether they have one at all, for whoever sells what goes with it.
static func has_rod(book) -> bool:
	return rod(book,true)!=""

# Missed pulls it forgives beyond what the borrowed one does.
static func spare(id: String) -> int:
	return Wardrobe.RODS[id].misses if Wardrobe.RODS.has(id) else 0

static func best_spare() -> int:
	return Wardrobe.RODS.values().reduce(func(most,r): return maxi(most,r.misses),0)

# ---------------------------------------------------------------- hooks

# Why Tarn won't sell somebody this for their hook yet, or "". A lure brings fish
# that would only take it from a beginner.
static func unready(book,id: String) -> String:
	var row: Dictionary = numbers().hooks.get(id,{})
	if not row.has("asks") or ready(numbers().kinds[row.asks],skill_of(book),spare(rod(book,true))):
		return ""
	return row.refused

# ---------------------------------------------------------------- Tarn

# The kinds from the easiest up.
static func ladder(tuning:=numbers()) -> Array:
	var kinds: Array = tuning.kinds.values()
	kinds.sort_custom(func(a,b): return a.level<b.level)
	return kinds

# How they are getting on, in his words.
static func remark(book) -> String:
	var said: Dictionary = numbers().tarn
	if book.craft(CRAFT)<=0:
		return said.dry
	var able := skill_of(book)
	var held := spare(rod(book,true))
	var line: String = said.after if SEEN in book.visits else said.done
	for spec in ladder():
		if not ready(spec,able,held):
			line = spec.next
			break
	if held<best_spare():
		line += " "+said.rod
	return line

# What he says to the first of it, once: somebody has had Old Arrears out of the water, and
# seen where his purse is.
static func purse(book) -> String:
	if SEEN not in book.visits or TOLD in book.visits:
		return ""
	book.visits.append(TOLD)
	return numbers().tarn.purse

# What somebody is ready for now and wasn't before, in words.
static func news(before: float,after: float,held: int,tuning:=numbers()) -> Array:
	return ladder(tuning).filter(func(s): return not ready(s,before,held,tuning) and ready(s,after,held,tuning)).map(func(s): return s.ready)

static func problems(tuning: Dictionary) -> Array:
	var wrong := []
	var numbers = tuning.get("skill")
	for key in ["slope","step","reach","eases","least","ready","fades","lost"]:
		var n = numbers.get(key) if numbers is Dictionary else null
		if not (n is float or n is int) or n<=0:
			wrong.append('skill "%s" should be a number above 0.' % key)
	for key in ["asks","dry","done","rod","purse","after"]:
		if not tuning.get("tarn",{}).get(key) is String:
			wrong.append('tarn "%s" should be words.' % key)
	if wrong:
		return wrong
	for kind in tuning.get("kinds",{}):
		var spec: Dictionary = tuning.kinds[kind]
		var level = spec.get("level")
		if not (level is float or level is int) or level<0 or level>MOST:
			wrong.append('kinds "%s" needs a level from 0 to %d.' % [kind,int(MOST)])
		elif spec.get("pulls",0)>0 and spec.get("misses",0)>0 and not ready(spec,0,0,tuning) and not (spec.get("next") is String and spec.get("ready") is String):
			wrong.append('kinds "%s" is too strong for a beginner, so it needs "next" (what Tarn says until then) and "ready".' % kind)
	return wrong
