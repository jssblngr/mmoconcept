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
const Moonlight = preload("res://moonlight.gd")
const MARK := "loan "        # in book.visits, before the loan's id
const KINDLE := "kindle"
const FLOURISH := "flourish"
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

# How much of it they get: all if most of what they know is their own side's, half if
# they stand between, and nothing at home, where nobody borrows.
static func part(book,id: String) -> float:
	if book.profession=="Traveller":
		return DATA.half
	if book.profession!=ALL[id].role:
		return 0.0
	var on: Array = book.Training.leaning(book.Training.levels(book.lessons))
	var own: float = on[1] if book.profession=="Fighter" else on[0]
	return 1.0 if own>=DATA.whole_from*(on[0]+on[1]) else float(DATA.half)

# And for how many seconds they owe it.
static func debt(book,id: String) -> float:
	return float(DATA.owes if part(book,id)>=1 else DATA.owes_half)

static func has(book,id: String) -> bool:
	return learned(book,id) and part(book,id)>0 and (id!=FLOURISH or book.has_ember())

static func owes(book,id: String) -> bool:
	return book.loan.sun>0 if id==KINDLE else book.moon.cold>0 or book.moon.on

# Why it can't be had now, or "". The same on a client, which only asks.
static func refusal(id: String,busy: bool,owing: bool,ready: bool) -> String:
	return DATA.busy if busy else ALL[id].again if owing else "" if ready else ALL[id].hand

# A healer needs their hand for it.
static func ready(book,id: String) -> bool:
	return id!=FLOURISH or book.stone and not book.dark

# They knock. Returns what there is to say.
static func begin(book,id: String) -> String:
	if not has(book,id) or book.fight.player.health<=0:
		return ""
	var no := refusal(id,book.loan.on!="",owes(book,id),ready(book,id))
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
	p.planting = part(book,FLOURISH) if book.loan.on==FLOURISH else 0.0

# It is over, for whatever reason, and they owe all of it, however little they had.
static func end(book) -> String:
	var id: String = book.loan.on
	if id=="":
		return ""
	book.loan.on = ""
	book.loan.left = 0.0
	if id==FLOURISH:
		uproot(book.fight)
		settle(book)
		return Moonlight.chill(book,debt(book,id))
	book.loan.sun = debt(book,id)
	settle(book)
	return ALL[id].over

# Every step while they have one. True when it has just ended.
static func run(book,dt: float) -> bool:
	book.loan.left -= dt
	if book.loan.left>1e-6 and book.fight.player.health>0:
		return false
	var word := end(book)
	if word:
		book.fight.log_event(word)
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

# What anybody may see of it, in one number: the Sun's on them, the Moon's at their
# hands, and that they go on mending from somebody's.
const WARM := 1
const HANDS := 2
const GROWS := 4
static func shown(book) -> int:
	return (WARM if book.loan.on==KINDLE else HANDS if book.loan.on==FLOURISH else 0)|growing(book.fight)

static func growing(fight) -> int:
	return GROWS if fight and fight.player.grows and fight.player.health>0 else 0

# ------------------------------------------------- who tells them how

# Which of them this resident knows about, or "".
static func taught_by(id: String) -> String:
	for kind in ALL:
		if ALL[kind].teacher==id:
			return kind
	return ""

# May they learn this? The one place where it is asked. SILENT: nobody lets on that there
# is anything. NOT_YET: they have come far enough, and something is still to be done first.
# What that is puts EARNED among their visits (strays.gd for the Moon). While there is
# nothing in the game that does, its "quest" in loans.json is false, and it is SILENT for
# everybody.
const SILENT := 0
const NOT_YET := 1
const YES := 2
const EARNED := "earned "      # in book.visits, before the loan's id
# opened: for a try in solo play, while a switch in loans.json is off. Never saved, and
# never set where a server runs.
static var opened := false
static func may_learn(book,id: String) -> int:
	if not (ALL[id].quest or opened) or learned(book,id) or book.ranks()<DATA.from:
		return SILENT
	return YES if EARNED+id in book.visits else NOT_YET

# What can be asked of them about it: [key, words] pairs. Decided where the record
# lives. Whoever has heard that it is nothing for them has asked enough for today.
static func offers(book,id: String) -> Array:
	var kind := taught_by(id)
	if kind=="" or may_learn(book,kind)==SILENT:
		return []
	if book.reviewing==MARK+kind:
		return [[MARK+kind+" yes",ALL[kind].yes]]
	return [] if book.heard.has(id+"/loan") else [[MARK+kind,ALL[kind].ask]]

static func answer(book,id: String,key: String) -> Dictionary:
	var kind := taught_by(id)
	var offered := offers(book,id).any(func(o): return o[0]==key)
	book.reviewing = ""
	if not offered:
		return {}
	var words: Dictionary = ALL[kind]
	var line: String = words.learned
	if part(book,kind)<=0:
		line = words.wrong
		book.heard[id+"/loan"] = [line]
	elif kind==FLOURISH and not book.has_ember():
		# Before they are sent for anything: nobody shall do all that for nothing.
		line = words.halfway
		book.heard[id+"/loan"] = [line]
	elif may_learn(book,kind)!=YES:
		line = words.soon
	elif key==MARK+kind:
		book.reviewing = key
		line = words.says
	else:
		learn(book,kind)
		if book.profession=="Traveller":
			line += " "+words.halfway
	return {"message":line,"review":""}

# ------------------------------------------------- what goes on mending by itself

# A healer's hand is on somebody (care.gd contact). They go on at that healer's own
# speed, whatever Spirit the healer has left. It raises nobody.
static func plant(f,patient):
	var p = f.player
	var ally = patient.player
	if p.planting<=0 or p.ember<=0 or ally.health<=0:
		return
	var id: int = f.get_instance_id()
	if not ally.grows.has(id):
		patient.log_event(ALL.flourish.mended)
		if patient.get_instance_id() not in f.care.planted:
			f.care.planted.append(patient.get_instance_id())
	ally.grows[id] = [p.ally_rate*p.ember*p.planting,float(DATA.lasts)]

# The healer's own is over, and with it all that came of it.
static func uproot(f):
	for id in f.care.planted:
		var patient = instance_from_id(id)
		if patient:
			patient.player.grows.erase(f.get_instance_id())
	f.care.planted.clear()

# Every step for whoever has some of it on them. Two healers' never add up: the
# quicker counts. Returns [whose it was, how much Health], or nothing.
static func grow(f,dt: float) -> Array:
	var p = f.player
	if p.grows.is_empty():
		return []
	if p.health<=0:
		p.grows.clear()
		return []
	var whose := 0
	var rate := 0.0
	for id in p.grows.keys():
		var one: Array = p.grows[id]
		one[1] -= dt
		if one[1]<=0:
			p.grows.erase(id)
		elif one[0]>rate:
			whose = id
			rate = one[0]
	var amount := minf(p.vitality-p.health,rate*dt)
	if amount<=1e-9:
		return []
	p.health = p.vitality if p.vitality-p.health-amount<1e-9 else p.health+amount
	p.blow = 0
	return [whose,amount]

# How much more a blow of theirs does. near: whether an ember is close to one of
# those in the Blackspruce, where a blow counts double already (shun.gd softened).
static func force(p,near: bool) -> float:
	return 1.0 if near else p.kindled

# ---------------------------------------------------------------- for a try

# Development, solo only (coast.gd try_loan): somebody of the right kind with as many
# ranks as it takes, who has learned it. Whoever is of that kind and has as many keeps
# their own. As they were is put by, and nothing at all is saved until they are that
# again (wardrobe.gd save).
const EVEN := {"Fighter":{"Endurance":1.0,"Poise":1.0,"Footwork":1.0,"Dodge":1.0,"Aim":.5,"Force":1.0,"Vanguard":1.0},
	"Healer":{"Kindling":1.5,"Endurance":1.0,"Mending":1.1,"Solace":.4,"Stewardship":.7,"Raising":.8,"Wellspring":.3}}

# Exactly so many ranks in all, spread evenly over what their side has.
static func even(role: String,ranks: int) -> Dictionary:
	var out := {"Fitness":mini(7,ranks)}
	var left: int = ranks-out.Fitness
	var weight: float = EVEN[role].values().reduce(func(sum,w): return sum+w,0.0)
	for skill in EVEN[role]:
		var some := mini(left,roundi(left*EVEN[role][skill]/weight))
		out[skill] = some
		left -= some
		weight -= EVEN[role][skill]
	return out

static func try_on(book,id: String):
	if not book.before:
		book.before = book.as_they_stand().duplicate(true)
	var role: String = ALL[id].role
	var Training = book.Training
	if book.profession!=role or book.ranks()<DATA.from:
		var ranks_ := even(role,DATA.from)
		book.lessons = {"Endurance":0,"Poise":0}
		for skill in ranks_:
			book.lessons[skill] = Training.threshold(ranks_[skill])
		book.melted = 0
	if book.profession!=role:
		book.profession = role
		book.stone = false
		if role=="Healer":
			book.show_stone(true)
	book.focus = ""
	book.exhausted = ""
	book.materials = {}
	book.starts = {}
	book.reserve = 0
	book.practice = book.lessons.values().reduce(func(sum,xp): return sum+xp,0)
	book.loan = blank()
	book.moon.cold = 0.0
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
	return maxf(book.loan.sun,debt(book,KINDLE) if book.loan.on==KINDLE else 0.0)

# And how long they will be cold for what they have of the Moon's.
static func chills(book) -> float:
	return debt(book,FLOURISH) if book.loan.on==FLOURISH else 0.0

# A save's word for it. Whatever is missing or spoilt is nobody owing anything.
static func read(saved) -> Dictionary:
	var out := blank()
	if (saved is float or saved is int) and is_finite(saved) and saved>0 and saved<=DATA.owes:
		out.sun = float(saved)
	return out
