extends RefCounted

# Borrowing from the next door along: a Fighter from the Sun, a healer from the
# Moon, for a few seconds, and then paying it back for a good while longer.
# SPOILERS for who teaches it. Numbers and words are in data/loans.json.
#
# What somebody has and what they owe lives in book.loan, and is only ever changed
# where the record lives: a client asks, and is told whether it has one and whether
# it owes (wardrobe.gd view). Whether they have learned it is a mark among their
# visits. Only the debt is saved, and somebody who has one of them just then is
# saved as owing it. So neither signing out nor pulling the plug gets round it.

const Content = preload("res://content.gd")
const MARK := "loan "        # in book.visits, before the loan's id
const KINDLE := "kindle"
static var DATA: Dictionary = Content.data("loans")
static var ALL: Dictionary = DATA.loans

# on: which they have now, or "". left: seconds of it. sun: seconds they still owe
# the Sun. What is owed to the Moon is the cold (moonlight.gd).
static func blank() -> Dictionary:
	return {"on":"","left":0.0,"sun":0.0}

static func learned(book,id: String) -> bool:
	return ALL.has(id) and MARK+id in book.visits

static func learn(book,id: String) -> bool:
	if not ALL.has(id) or learned(book,id):
		return false
	book.visits.append(MARK+id)
	return true

# How much of it they get: all, a Traveller's part, or nothing at home, where
# nobody borrows.
static func part(book,id: String) -> float:
	return 1.0 if book.profession==ALL[id].role else float(DATA.traveller) if book.profession=="Traveller" else 0.0

static func has(book,id: String) -> bool:
	return learned(book,id) and part(book,id)>0

static func owes(book,_id: String) -> bool:
	return book.loan.sun>0

# Why it can't be had now, or "". The same on a client, which only asks.
static func refusal(id: String,busy: bool,owing: bool) -> String:
	return DATA.busy if busy else ALL[id].again if owing else ""

# They knock. Returns what there is to say.
static func begin(book,id: String) -> String:
	if not has(book,id) or book.fight.player.health<=0:
		return ""
	var no := refusal(id,book.loan.on!="",owes(book,id))
	if no:
		return no
	book.loan.on = id
	book.loan.left = float(DATA.lasts)
	settle(book)
	return ALL[id].begins

# What it does to them just now. Also whenever their training is worked out anew.
static func settle(book):
	var p = book.fight.player
	p.kindled = 1.0+ALL.kindle.more*part(book,KINDLE) if book.loan.on==KINDLE else 1.0
	p.low = float(ALL.kindle.slower) if book.loan.sun>0 else 1.0

# It is over, for whatever reason, and they owe all of it, however little they had.
static func end(book) -> String:
	var id: String = book.loan.on
	if id=="":
		return ""
	book.loan.on = ""
	book.loan.left = 0.0
	book.loan.sun = float(DATA.owes)
	settle(book)
	return ALL[id].over

# Every step while they have one. True when it has just ended.
static func run(book,dt: float) -> bool:
	book.loan.left -= dt
	if book.loan.left>1e-6 and book.fight.player.health>0:
		return false
	book.fight.log_event(end(book))
	return true

static func idle(book) -> bool:
	return book.loan.sun<=0

# Once a second, while they are here. True when they have just paid the last of it.
static func pay(book,seconds: float) -> bool:
	if idle(book):
		return false
	book.loan.sun = maxf(0.0,book.loan.sun-seconds)
	if book.loan.sun>0:
		return false
	settle(book)
	book.fight.log_event(ALL.kindle.paid)
	return true

# What others may see: which they have, or "".
static func shown(book) -> String:
	return book.loan.on

# How much more a blow of theirs does. near: whether an ember is close to one of
# those in the Blackspruce, where a blow counts double already (shun.gd softened).
static func force(p,near: bool) -> float:
	return 1.0 if near else p.kindled

# ---------------------------------------------------------------- for a try

# Development, solo only (coast.gd try_loan): somebody of the right kind with as many
# ranks as it takes, who has learned it. As they were is put by, and nothing at all is
# saved until they are that again (wardrobe.gd save).
const TRIES := {"Fighter":["Force","Aim","Poise","Footwork"]}
const RANKS := 40

static func try_on(book,id: String):
	if not book.before:
		book.before = book.as_they_stand().duplicate(true)
	var role: String = ALL[id].role
	var Training = book.Training
	if book.profession!=role:
		book.profession = role
		book.stone = false
	var side: int = {"Healer":0,"Fighter":1}[role]
	if Training.leaning(Training.levels(book.lessons))[side]<RANKS:
		for skill in TRIES[role]:
			var each: int = maxi(book.level(skill),RANKS/TRIES[role].size())
			book.lessons[skill] = Training.threshold(each)
	book.focus = ""
	book.exhausted = ""
	book.materials = {}
	book.starts = {}
	book.reserve = 0
	book.practice = book.lessons.values().reduce(func(sum,xp): return sum+xp,0)
	book.loan = blank()
	learn(book,id)
	book.apply_training()
	var p = book.fight.player
	p.health = p.vitality
	p.balance = p.capacity
	p.spirit = p.spirit_max

# As they were, where they stand now.
static func give_back(book):
	var was: Dictionary = book.before
	var now: Dictionary = book.as_they_stand().state
	book.before = {}
	for key in ["x","n","storey","dx","dn","sx","sn"]:
		was.state[key] = now[key]
	was.state.erase("ice")
	if now.has("ice"):
		was.state.ice = now.ice
	book.restore_record(was)

# ---------------------------------------------------------------- the save

# Seconds owed to the Sun, as it is kept. 0 is not written at all.
static func kept(book) -> float:
	return maxf(book.loan.sun,float(DATA.owes) if book.loan.on==KINDLE else 0.0)

# A save's word for it. Whatever is missing or spoilt is nobody owing anything.
static func read(saved) -> Dictionary:
	var out := blank()
	if (saved is float or saved is int) and is_finite(saved) and saved>0 and saved<=DATA.owes:
		out.sun = float(saved)
	return out
