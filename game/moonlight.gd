extends RefCounted

# SPOILERS (docs/teachers.md). The light the Moon lends: a cold blue that stands
# on somebody and lights the way for them and everybody near. It takes no hand,
# and it runs out. The first of it comes from the pool on the hill
# (moonpool.gd), the same for whoever gets in, and again once it has worn off. Then
# its keeper teaches standing still, and says nothing of that before.
#
# What a traveller has of it lives in book.moon and is only ever changed where
# the record lives. Nobody else is told more than anybody could see: how far up
# them the blue stands and how far it reaches. Words and numbers are in
# data/moonlight.json.

const Content = preload("res://content.gd")
const Clock = preload("res://clock.gd")
const Training = preload("res://training.gd")
static var DATA: Dictionary = Content.data("moonlight")
static var POOL: Dictionary = DATA.pool
static var GIFT: Dictionary = DATA.gift
static var LESSON: Dictionary = DATA.lesson
static var RANK: Dictionary = Training.RANKS[DATA.lesson.skill]
const NEVER := -1

# night: the last one on which the pool gave them any, or NEVER. left: seconds of it they
# still have, counted only while they are in the world. told: whether the keeper
# has had their say about it, which happens once.
static func blank() -> Dictionary:
	return {"night":NEVER,"left":0.0,"told":false}

# A save's word for it. Whatever is spoilt is as if it had never been.
static func read(saved) -> Dictionary:
	var out := blank()
	if not saved is Dictionary or not number(saved.get("night"),0,1e7) or not number(saved.get("left"),0,GIFT.lasts+LESSON.most*RANK.lasts) or not saved.get("told") is bool:
		return out
	return {"night":int(saved.night),"left":float(saved.left),"told":saved.told}

static func number(n,low: float,high: float) -> bool:
	return (n is float or n is int) and is_finite(n) and n>=low and n<=high

static func bare(moon: Dictionary) -> bool:
	return moon.night==NEVER

# Whether they have ever been in the pool.
static func been(book) -> bool:
	return not bare(book.moon)

# Ranks of the lesson. Anybody may take it, whatever else they have trained.
static func ranks(book) -> int:
	return Training.rank(book.lessons.get(LESSON.skill,0))

# Nights are counted from noon to noon, so that midnight changes nothing.
static func night_of(day: float) -> int:
	return floori(day-.5)

# Any hour of a night that has a moon, risen yet or not.
static func moonlit_night(hour: float,age: float) -> bool:
	return Clock.period(hour)=="night" and Clock.phase(age)!="new moon"

# Whether they come with empty hands: a torch or an ember is a light of its own.
static func empty_handed(book) -> bool:
	return book.holding(book.TORCH)=="" and not book.stone

# Whether they carry a light that others see by.
static func warm(book) -> bool:
	return book.holding(book.TORCH)!="" or book.profession=="Healer" and book.stone and book.ember()>0

# Whether the pool has anything for them: not while they still have some.
static func due(book) -> bool:
	return book.moon.left<=0

static func tonight(book,day: float) -> bool:
	return book.moon.night==night_of(day)

static func give(book,day: float):
	book.moon.night = night_of(day)
	book.moon.left = lasts(book)
	book.fight.log_event(POOL.given)

# Some of it has gone by. By day there is nothing left of it. True when it has
# just run out.
static func wane(book,seconds: float,hour: float,day: float) -> bool:
	if book.moon.left<=0:
		return false
	book.moon.left = maxf(0.0,book.moon.left-seconds)
	if not tonight(book,day) or Clock.dark(hour)<=0:
		book.moon.left = 0.0
	return book.moon.left<=0

# How far up them the blue stands, 0 to 1. It sinks again at the end.
static func level(book) -> float:
	return clampf(book.moon.left/GIFT.fades,0.0,1.0)

# How far it lights, in metres: the same for everybody, whatever they have learned.
static func reach(_book) -> float:
	return GIFT.reach

# How many seconds the pool gives them. That is all there is to be seen of the
# lesson, and nobody says that there might be more.
static func lasts(book) -> float:
	return GIFT.lasts+RANK.lasts*mini(ranks(book),LESSON.most)

# What others may see of it (protocol.gd put_row): nothing, or how far up them it
# stands and how far it reaches. climbing: how far it has come in the pool.
static func shown(book,climbing:=0.0) -> Array:
	var stands := maxf(level(book),climbing)
	return [stands,reach(book)] if stands>0 else []

# Is this place lit by moonlight? The one question for everything that only
# shows in it. bearers: [where, what is shown of them] for whoever is on the same
# floor. The light has to stand on them fully, or nearly.
static func falls_on(p: Vector2,bearers: Array) -> bool:
	return bearers.any(func(b): return b[1] and b[1][0]>.5 and p.distance_to(b[0])<=b[1][1])

# What the keeper says the next time they talk that same night, or nothing.
static func scolding(book,id: String,context: Dictionary) -> String:
	if id!=POOL.keeper or book.moon.told or not context.has("day") or not tonight(book,context.day+context.get("hour",0.0)/24.0):
		return ""
	book.moon.told = true
	return POOL.scolds
