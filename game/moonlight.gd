extends RefCounted

# SPOILERS (docs/teachers.md). A cold blue light that stands on somebody and
# lights the way for them and everybody near. It takes no hand, and it runs out.
# At first it comes from the pool on the hill (moonpool.gd), the same for whoever
# gets in, and again once it has worn off. Then the keeper of the pool teaches
# standing still, and says nothing of that before. After ten lessons somebody has
# a light of their own.
#
# What a traveller has of it lives in book.moon and is only ever changed where
# the record lives. Nobody else is told more than anybody could see: how far up
# them the blue stands and how far it reaches. Words and numbers are in
# data/moonlight.json.

const Content = preload("res://content.gd")
const Clock = preload("res://clock.gd")
const Training = preload("res://training.gd")
const Residents = preload("res://residents.gd")
const Ground = preload("res://world/ground.gd")
static var DATA: Dictionary = Content.data("moonlight")
static var POOL: Dictionary = DATA.pool
static var GIFT: Dictionary = DATA.gift
static var LESSON: Dictionary = DATA.lesson
static var OWN: Dictionary = DATA.own
static var COLD: Dictionary = DATA.cold
static var RANK: Dictionary = Training.RANKS[DATA.lesson.skill]
const NEVER := -1

# night: the last one on which the pool gave them any, or NEVER. left: seconds of it they
# still have, counted only while they are in the world. told: whether the keeper
# has had their say about it, which happens once. cold: seconds of that they still
# have before them. on: whether their own is lit.
static func blank() -> Dictionary:
	return {"night":NEVER,"left":0.0,"told":false,"cold":0.0,"on":false}

# What is saved of it. owing: whether they have something of the Moon's just now that
# they will be cold for (loan.gd).
static func kept(moon: Dictionary,owing:=0.0) -> Dictionary:
	var out := moon.duplicate()
	out.cold = maxf(out.cold,owing)
	out.erase("on")
	return out

# A save's word for it. Whatever is spoilt is as if it had never been.
static func read(saved) -> Dictionary:
	var out := blank()
	if not saved is Dictionary or not number(saved.get("night"),NEVER,1e7) or not number(saved.get("left"),0,GIFT.lasts+LESSON.most*RANK.lasts) or not saved.get("told") is bool:
		return out
	var cold = saved.get("cold",0.0)
	out.merge({"night":int(saved.night),"left":float(saved.left),"told":saved.told,"cold":float(cold) if number(cold,0,COLD.lasts) else 0.0},true)
	return out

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

# As dark as the pool wants it. The keeper's night lines (voices.gd) go by it too.
static func nightfall(hour: float) -> bool:
	return Clock.dark(hour)>=POOL.dark

# Any hour of a night that has a moon, risen yet or not.
static func moonlit_night(hour: float,age: float) -> bool:
	return nightfall(hour) and Clock.phase(age)!="new moon"

# Whether they come with empty hands: a torch or an ember is a light of its own.
static func empty_handed(book) -> bool:
	return book.holding(book.TORCH)=="" and not book.stone

# Whether they carry a light that others see by.
static func warm(book) -> bool:
	return book.holding(book.TORCH)!="" or book.has_ember() and book.stone and not book.dark

# Whether the pool has anything for them: not while they still have some.
static func due(book) -> bool:
	return book.moon.left<=0

static func tonight(book,day: float) -> bool:
	return book.moon.night==night_of(day)

static func give(book,day: float):
	book.moon.night = night_of(day)
	book.moon.left = lasts(book)
	book.fight.log_event(POOL.given)

# Some of the pool's has gone by. By day there is nothing left of it. True when it has
# just run out.
static func wane(book,seconds: float,hour: float,day: float) -> bool:
	if book.moon.left<=0:
		return false
	book.moon.left = maxf(0.0,book.moon.left-seconds)
	if not tonight(book,day) or Clock.dark(hour)<=0:
		book.moon.left = 0.0
	return book.moon.left<=0

# How far up them the pool's light stands, 0 to 1. It sinks again at the end.
static func level(book) -> float:
	return clampf(book.moon.left/GIFT.fades,0.0,1.0)

# How many seconds the pool gives them. That is all there is to be seen of the
# lesson for a long time, and nobody says that there might be more.
static func lasts(book) -> float:
	return GIFT.lasts+RANK.lasts*mini(ranks(book),LESSON.most)

# What others may see of it (protocol.gd put_row): nothing, or how far up them it
# stands, how far it reaches, and whether it is their own. climbing: how far it has
# come in the pool. The pool's reaches as far for everybody. Their own sinks with the
# last of their Spirit.
static func shown(book,climbing:=0.0) -> Array:
	var out := [maxf(level(book),climbing),float(GIFT.reach),false]
	if book.moon.on:
		var stands := clampf(book.fight.player.spirit/(cost(book)*GIFT.fades),.05,1.0)
		out = [maxf(out[0],stands),maxf(own_reach(book),out[1] if out[0]>0 else 0.0),true]
	return out if out[0]>0 else []

# ------------------------------------------------------------ their own
# From OWN.from ranks on somebody can call it up, wherever it is dark, for as
# long as their Spirit lasts. Then, and for a good while after, they are cold:
# Spirit hardly comes back, whatever they have learned about that. The cold is
# never added up, only begun again, and it only passes while they are here.

# lent: for a try in solo play, without the lessons (coast.gd lend_light). Never
# saved, and never set where a server runs.
static var lent := false

static func owns(book) -> bool:
	return lent or ranks(book)>=OWN.from

static func cost(book) -> float:
	return OWN.costs-Training.mellow(RANK.saves,RANK.saves_limit,ranks(book)-OWN.from)

# In steps as fine as others are told of (protocol.gd put_row), because it carries
# them over the lagoon, and their own game has to know how far.
static func own_reach(book) -> float:
	return snappedf(OWN.reach+Training.mellow(RANK.reach,RANK.reach_limit,ranks(book)-OWN.from),.125)

# Night, or rock or a roof overhead at any hour.
static func dark_enough(motion,hour: float) -> bool:
	return Clock.dark(hour)>=OWN.dark or Ground.under(motion.point) or motion.map.roofed(motion.point)

# Why it cannot be called up now, or "". The same on a client, which only asks.
static func refusal(dim: bool,from_pool: bool,spirit: float) -> String:
	return OWN.day if not dim else OWN.still if from_pool else OWN.empty if spirit<OWN.least else ""

# On or off, as they ask. Returns what there is to say. on is never saved: whoever
# signs out puts it out.
static func turn(book,on: bool,dim: bool) -> String:
	if not owns(book) or on==book.moon.on or book.fight.player.health<=0:
		return ""
	if not on:
		return put_out(book)
	var no := refusal(dim,book.moon.left>0,book.fight.player.spirit)
	if no:
		return no
	book.moon.on = true
	book.fight.motion.lit = own_reach(book)
	return chill(book)

static func put_out(book) -> String:
	if not book.moon.on:
		return ""
	book.moon.on = false
	book.fight.motion.lit = 0.0
	return chill(book)

# The cold begins, or begins again. Said only to somebody who was warm. It is one and the
# same cold whatever it is from, and a short one never cuts a longer one off.
static func chill(book,lasts_:=float(COLD.lasts)) -> String:
	var warm_: bool = book.moon.cold<=0
	book.moon.cold = maxf(book.moon.cold,lasts_)
	book.fight.player.cold = true
	return COLD.feels if warm_ else ""

# Every step while it is on. True when it has just gone out.
static func burn(book,dt: float) -> bool:
	var p = book.fight.player
	p.spirit = maxf(0.0,p.spirit-cost(book)*dt)
	p.quiet = Training.SPIRIT.waits
	if p.spirit>0 and p.health>0:
		book.fight.motion.lit = own_reach(book)
		return false
	put_out(book)
	return true

# Once a second: what is left of the pool's light, of their own by day, and of
# the cold. True when any of it has just ended.
static func pass_by(book,seconds: float,hour: float,day: float) -> bool:
	var ended := wane(book,seconds,hour,day)
	if book.moon.on:
		if not owns(book) or not dark_enough(book.fight.motion,hour):
			put_out(book)
			if owns(book):
				book.fight.log_event(OWN.dawn)
			ended = true
	elif book.moon.cold>0:
		book.moon.cold = maxf(0.0,book.moon.cold-seconds)
		if book.moon.cold<=0:
			book.fight.player.cold = false
			ended = true
	return ended

static func idle(book) -> bool:
	return book.moon.left<=0 and book.moon.cold<=0 and not book.moon.on

# What somebody in town calls out as they come by in a light of their own, once
# each: [who, words], or nothing.
static func noticed(book) -> Array:
	if not book.moon.on or book.fight.motion.storey!=0:
		return []
	for id in DATA.town:
		if not book.heard.has(id+"/moonlit") and Residents.PEOPLE[id].place.distance_squared_to(book.fight.motion.point)<36.0:
			book.heard[id+"/moonlit"] = [DATA.town[id]]
			return [id,DATA.town[id]]
	return []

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

# What whoever has been in the pool may ask its keeper besides: [key, question] pairs,
# and the answers. To anybody else neither is ever let on (services.gd).
static func questions(book,id: String) -> Array:
	return DATA.asked.keys().map(func(key): return [key,DATA.asked[key].ask]) if id==POOL.keeper and been(book) else []

static func answer(book,id: String,key: String) -> String:
	return DATA.asked[key].says if id==POOL.keeper and been(book) and DATA.asked.has(key) else ""

# What Seren says to somebody who was led over the rocks on a night that has no way
# (lagoon.gd), once that night, if they know each other.
static func brought(book,id: String,context: Dictionary) -> String:
	if id!=DATA.way.keeper or book.led==NEVER or not context.has("day"):
		return ""
	var tonight_: bool = book.led==night_of(context.day+context.get("hour",0.0)/24.0)
	book.led = NEVER
	return DATA.way.brought if tonight_ else ""
