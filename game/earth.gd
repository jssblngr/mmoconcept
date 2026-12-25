extends RefCounted

# Going to ground, for somebody who has fallen and whom nobody will reach. The
# Earth takes them back, which is his right, and gives them up again at the
# nearest of his statues that they have ever touched. It is theirs to choose, at
# any time and from anywhere, lying there or as a light far off (wisp.gd).
#
# What it costs is told in words before they choose, and never in numbers. It is
# owed in what they learn (wardrobe.gd debt), so nothing finished is taken.
# Decided where the traveller's record lives: the server, or the solo game.

const Content = preload("res://content.gd")
const Stars = preload("res://new_stars.gd")
static var DATA: Dictionary = Content.data("earth")
static var WORDS: Dictionary = DATA.words
static var PRICE: Dictionary = DATA.price
static var STATUES: Array = DATA.statues
const RESTS := 60.0             # seconds of doing nothing at all, and it isn't play

# What is kept of it with the traveller (wardrobe.gd earth): times they have
# gone while their star was up, the minute of the world it goes out, what was
# owed when it was last asked for and the seconds of play until that is over,
# the statues they have touched, and the seconds of mud still on them.
static func blank() -> Dictionary:
	return {"times":0,"until":0,"from":0,"due":0.0,"touched":[],"mud":0.0,"reminded":[]}

static func bare(e: Dictionary) -> bool:
	return e==blank()

# From a save, read with care. A spoilt entry is as if it had never been.
static func read(d) -> Dictionary:
	var e := blank()
	if not d is Dictionary:
		return e
	for key in ["times","until","from"]:
		e[key] = int(number(d.get(key),1e9))
	e.due = number(d.get("due"),PRICE.hours*3600.0)
	e.mud = number(d.get("mud"),DATA.mud)
	if d.get("touched") is Array:
		for id in d.touched:
			if id is String and STATUES.any(func(s): return s.id==id) and not id in e.touched:
				e.touched.append(id)
	if d.get("reminded") is Array:
		for id in d.reminded:
			if id is String and (DATA.reminders.has(id) or DATA.remarks.any(func(r): return id==told(r))) and not id in e.reminded:
				e.reminded.append(id)
	return e

static func number(n,most: float) -> float:
	return clampf(n,0,most) if (n is float or n is int) and is_finite(n) else 0.0

# ------------------------------------------------------------ his statues

# Once a second, for whoever is alive. The line, the first time at each.
static func touch(book,p: Vector2,storey: int) -> String:
	if storey!=0:
		return ""
	for s in STATUES:
		if p.distance_squared_to(s.at)<DATA.touch*DATA.touch and not s.id in book.earth.touched:
			book.earth.touched.append(s.id)
			return s.broken if s.broken else WORDS.touched
	return ""

static func nearest(book,p: Vector2) -> Dictionary:
	var best: Dictionary = STATUES[0]
	var near := INF
	for s in STATUES:
		if s.id in book.earth.touched and not s.broken and p.distance_to(s.at)<near:
			near = p.distance_to(s.at)
			best = s
	return best

# Whether they have ever laid a hand on one that is whole.
static func known(book) -> bool:
	return STATUES.any(func(s): return not s.broken and s.id in book.earth.touched)

# What somebody in town has to say about it, once and never again.
static func reminder(book,who: String) -> String:
	if not DATA.reminders.has(who) or who in book.earth.reminded or known(book):
		return ""
	book.earth.reminded.append(who)
	return DATA.reminders[who]

# What somebody says to whoever comes after something of his: with his earth
# still on them, every time, or once they have touched him, once and not at a
# first meeting (known).
static func remark(book,who: String,known: bool) -> String:
	for r in DATA.remarks:
		if r.who!=who:
			continue
		if r.after=="mud":
			if book.earth.mud>0:
				return r.line
		elif known and not told(r) in book.earth.reminded and STATUES.any(func(s): return s.id in book.earth.touched and (s.broken!="")==(r.after=="broken")):
			book.earth.reminded.append(told(r))
			return r.line
	return ""

static func told(r: Dictionary) -> String:
	return r.who+"/"+r.after

# In front of his lap.
static func lap(s: Dictionary) -> Vector2:
	return s.at+Vector2(0,-1).rotated(-deg_to_rad(s.faces))*2.3

# ------------------------------------------------------------ what he wants

static func times(book,day: float) -> int:
	return book.earth.times if Stars.minute(day)<book.earth.until else 0

static func ask(book,day: float) -> String:
	return WORDS.ask[mini(times(book,day),WORDS.ask.size()-1)]

# In ranks: what the so-many-th time costs, counting from none before it.
static func asks(before: int) -> float:
	return PRICE.first if before==0 else PRICE.second*pow(PRICE.less,before-1)

# Owed from now on. Returns what was added.
static func owe(book,day: float) -> int:
	var e: Dictionary = book.earth
	var before := times(book,day)
	var rank := maxi(int(PRICE.newcomer),book.next_lesson())
	var debt: int = book.debt
	var most := mini(roundi(PRICE.most*rank),1000000)
	book.debt = maxi(debt,mini(debt+roundi(asks(before)*rank),most))
	e.times = before+1
	e.until = Stars.gone_at(Stars.out_at(day,Stars.SOON[1]))
	e.from = book.debt
	e.due = PRICE.hours*3600.0 if book.debt else 0.0
	return book.debt-debt

# Once a second of play: the debt ends with the time, however slowly they learn.
# True when something worth saving has changed.
static func wear(book,seconds: float,busy: bool) -> bool:
	var e: Dictionary = book.earth
	var changed := false
	if e.mud>0:
		e.mud = maxf(0,e.mud-seconds)
		changed = e.mud==0
	if book.debt<=0:
		if e.due>0 or e.from>0:
			e.due = 0.0
			e.from = 0
			changed = true
		return changed
	if not busy or e.due<=0:
		return changed
	e.due = maxf(0,e.due-seconds)
	var left := ceili(e.from*e.due/(PRICE.hours*3600.0))
	if left<book.debt:
		book.debt = left
		changed = true
		if left==0 and book.fight:
			book.fight.log_event(WORDS.paid)
	return changed
