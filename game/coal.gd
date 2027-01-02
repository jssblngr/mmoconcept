extends RefCounted

# The coal a Traveller carries on the way to becoming a Healer (0.62). Sella
# puts it in their hand, black and cold. It wakes a little each time they
# bring somebody in Pebblewick what they were missing (needs.gd), and when it
# is wide awake it can be lit in the lighthouse (sunglass.gd). Then Sella
# makes them a Healer.
#
# How awake it is lives in book.coal: -1 without one, then 0 up to enough. It
# is only ever said in words (data/ember.json). Decided where the record lives.
#
# A Fighter may ask her for one as well. They wake it and light it in the same
# way and stay a Fighter, and there is no pledge: once it is lit it is theirs. How
# little it burns at first, and what makes it brighter, is in training.gd bright.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const NONE := -1
# Kept from when Healers had moonstones, because saves have them: somebody the
# spring had answered, and somebody whose ember is lit but not yet theirs.
const CALLED := "moonpool_call"
const LIT := "unbound_moonstone"
static var DATA: Dictionary = Content.data("ember")

static func enough() -> int:
	return DATA.enough

static func carried(book) -> bool:
	return book.coal>=0 and (book.profession=="Traveller" or book.profession=="Fighter" and LIT not in book.visits)

static func awake(book) -> bool:
	return carried(book) and book.coal>=enough()

static func lit(book) -> bool:
	return book.profession=="Traveller" and LIT in book.visits

# What it is called, or "" for whoever has none.
static func title(book) -> String:
	return DATA.coal[mini(book.coal,enough())].title if carried(book) else ""

# Somebody has been helped. The line for the log, if there is a coal to notice.
static func warm(book) -> String:
	if not carried(book) or awake(book):
		return ""
	book.coal += 1
	return DATA.coal[book.coal].feels

# What they have done for people today counts as well, before they had a coal (0.119): one
# short of awake, as long as there is anybody left today whom they could still help.
const NO_DAY := -999999
static func so_far(book,day: int) -> int:
	if day==NO_DAY:
		return 0
	var done: int = book.errands.helped.keys().filter(func(id): return Needs.helped(book,id,day)).size()
	return mini(done,enough()-1 if Needs.anybody_left(book,day) else enough())

# Asked about healing, for whoever has nothing lit yet: {"message", "log"}.
static func ask_sella(book,day:=NO_DAY) -> Dictionary:
	var fights: bool = book.profession=="Fighter"
	if CALLED in book.visits:
		book.visits.erase(CALLED)
		book.coal = enough()
		return {"message":DATA.sella.spring,"log":DATA.coal[enough()].feels}
	if not carried(book):
		book.coal = so_far(book,day)
		if book.coal>0:
			return {"message":DATA.sella.ready if awake(book) else DATA.sella.knows,"log":DATA.sella.handed+" "+DATA.coal[book.coal].feels}
		return {"message":DATA.sella.gives_fighter if fights else DATA.sella.gives,"log":DATA.coal[0].feels}
	return {"message":DATA.sella.ready if awake(book) else DATA.sella.waits[book.coal],"log":""}

# The lighthouse has done it.
static func light(book):
	book.coal = NONE
	if LIT not in book.visits:
		book.visits.append(LIT)
	book.fight.log_event(DATA.done_fighter if book.profession=="Fighter" else DATA.done)
	if book.profession=="Fighter":
		# Nobody has to make it theirs.
		book.show_stone(true)
		book.apply_training()

# What Sella says to a Fighter who has one: once while it is small, and once when
# it has grown.
static func shown_sella(book) -> String:
	if book.profession!="Fighter" or not book.has_ember() or book.dark:
		return ""
	var now := "grow" if book.ember()<BRIGHT else "grown"
	if now in book.heard.get("care/ember",[]):
		return ""
	book.heard["care/ember"] = book.heard.get("care/ember",[])+[now]
	return DATA.sella[now]

# As bright as this, it does somebody credit.
const BRIGHT := .4

# ------------------------------------------------------------ gone dark
# A Healer's ember goes dark when they depart, and not when they are raised.
# It stays awake, so another Healer can light it from theirs by pressing close,
# and so can the lamp of the lighthouse, at any hour (sunglass.gd).

const TAKES := 1.6           # seconds of a lit ember held to a dark one
const NEAR := 1.7            # and how close, m

static func dark(book) -> bool:
	return book.dark and book.has_ember()

# Services.depart, beside the new star. The line for the log, or nothing.
static func put_out(book) -> String:
	if not book.has_ember() or book.dark:
		return ""
	book.dark = true
	return DATA.again.out

static func rekindle(book,how: String):
	book.dark = false
	book.fight.log_event(DATA.again[how])

# Whether somebody is holding their ember to another's: lit, more than a glow,
# pressing, and toward them. As close as mending.
static func holds_to(book,active: bool,heading: Vector2,from: Vector2,to: Vector2) -> bool:
	return book.fight.care.shines(book) and active and heading.length()>.18 and from.distance_to(to)<NEAR and heading.normalized().dot(from.direction_to(to))>.7

# ------------------------------------------------------------ the keeper

static func keeps(id: String) -> bool:
	return id==DATA.keeper.resident

# What the keeper says first to somebody with something in their hand.
static func hello(book) -> String:
	var k: Dictionary = DATA.keeper
	return k.dark if dark(book) else k.golden if lit(book) else k.warm if awake(book) else k.chilly if carried(book) else ""

static func offers(book) -> Array:
	var out := []
	if carried(book):
		out.append(["glass",DATA.keeper.ask])
		if awake(book):
			out.append(["how",DATA.keeper.how])
	return out

# sky is what the glass makes of it (sunglass.gd sky). {"message"} and, if the
# keeper takes the rope, {"turn": true}.
static func ask_keeper(book,key: String,sky: String,hour:=-1.0) -> Dictionary:
	var k: Dictionary = DATA.keeper
	if not carried(book) or key not in ["glass","how"]:
		return {}
	if key=="how":
		return {"message":k.told} if awake(book) else {}
	if not awake(book):
		return {"message":k.cold}
	if sky=="night" or sky=="":
		return {"message":k.night.format({"wait":till_morning(hour)})}
	return {"message":{"cloud":k.cloud,"busy":k.busy}.get(sky,k.yes),"turn":true}

# How long until the glass has Sun again, in words (sunglass.gd FROM). A day is 100 minutes.
static func till_morning(hour: float) -> String:
	var wait: Array = DATA.keeper.wait
	if hour<0:
		return wait.back()[1]
	var minutes := fposmod(load("res://sunglass.gd").FROM-hour,24.0)/24.0*preload("res://clock.gd").DAY/60.0
	var said: String = wait[0][1]
	for step in wait:
		if minutes>=step[0]:
			said = step[1]
	return said
