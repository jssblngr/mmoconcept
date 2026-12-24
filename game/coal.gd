extends RefCounted

# The coal a Traveller carries on the way to becoming a Healer (0.61). Sella
# puts it in their hand, black and cold. It wakes a little each time they
# bring somebody in Pebblewick what they were missing (needs.gd), and when it
# is wide awake it can be lit in the lighthouse (sunglass.gd). Then Sella
# makes them a Healer.
#
# How awake it is lives in book.coal: -1 without one, then 0 up to enough. It
# is only ever said in words (data/ember.json). Decided where the record lives.

const Content = preload("res://content.gd")
const NONE := -1
# Kept from when Healers had moonstones, because saves have them: somebody the
# spring had answered, and somebody whose ember is lit but not yet theirs.
const CALLED := "moonpool_call"
const LIT := "unbound_moonstone"
static var DATA: Dictionary = Content.data("ember")

static func enough() -> int:
	return DATA.enough

static func carried(book) -> bool:
	return book.profession=="Traveller" and book.coal>=0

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

# Asked about healing, for whoever has nothing lit yet: {"message", "log"}.
static func ask_sella(book) -> Dictionary:
	if CALLED in book.visits:
		book.visits.erase(CALLED)
		book.coal = enough()
		return {"message":DATA.sella.spring,"log":DATA.coal[enough()].feels}
	if not carried(book):
		book.coal = 0
		return {"message":DATA.sella.gives,"log":DATA.coal[0].feels}
	return {"message":DATA.sella.ready if awake(book) else DATA.sella.waits[book.coal],"log":""}

# The lighthouse has done it.
static func light(book):
	book.coal = NONE
	if LIT not in book.visits:
		book.visits.append(LIT)
	book.fight.log_event(DATA.done)

# ------------------------------------------------------------ the keeper

static func keeps(id: String) -> bool:
	return id==DATA.keeper.resident

# What the keeper says first to somebody with something in their hand.
static func hello(book) -> String:
	var k: Dictionary = DATA.keeper
	return k.golden if lit(book) else k.warm if awake(book) else k.chilly if carried(book) else ""

static func offers(book) -> Array:
	var out := []
	if carried(book):
		out.append(["glass",DATA.keeper.ask])
		if awake(book):
			out.append(["how",DATA.keeper.how])
	return out

# sky is what the glass makes of it (sunglass.gd sky). {"message"} and, if the
# keeper takes the rope, {"turn": true}.
static func ask_keeper(book,key: String,sky: String) -> Dictionary:
	var k: Dictionary = DATA.keeper
	if not carried(book) or key not in ["glass","how"]:
		return {}
	if key=="how":
		return {"message":k.told} if awake(book) else {}
	if not awake(book):
		return {"message":k.cold}
	if sky=="night" or sky=="":
		return {"message":k.night}
	return {"message":{"cloud":k.cloud,"busy":k.busy}.get(sky,k.yes),"turn":true}
