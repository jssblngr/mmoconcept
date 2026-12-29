extends RefCounted

# Where somebody leans between Earth, Sun and Moon, by what they have learned, and
# the classes they have been told about (data/classes.json). SPOILERS.
# A trial, in solo play only: services.gd looks here only when the context says
# there is a chart, which a server never does, and the ledger and conversations
# only when the book is their own (here).
# It is for looking at. No lesson, price, blow or ember depends on it. Where the
# lessons stand is in teachers.json (places).
# Not to be joined with leaning() in training.gd: that has two sides, counts ranks
# and decides how bright an ember burns. This has three, counts hours and decides
# nothing.

const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
const Moonlight = preload("res://moonlight.gd")
const MIDDLE := Vector3(1/3.0,1/3.0,1/3.0)
const WAYS := ["Earth","Sun","Moon"]
const MARK := "class "          # in book.visits, before the class's id
static var DATA: Dictionary = Content.data("classes")

static func here(book) -> bool:
	return book!=null and not book.viewing

# Where a lesson stands. One that belongs to everybody stands in the middle.
static func place(skill: String) -> Vector3:
	return Training.PLACES.get(skill,MIDDLE)

# Where somebody stands: the middle, drawn outward by every hour spent on a lesson
# that leans. Hours and not ranks, because later ranks take longer. Lessons that
# belong to everybody are left out, or training Health would seem to lead back.
static func exact(lessons: Dictionary) -> Vector3:
	# What so many ranks take somebody who learns five things evenly.
	var weight: float = 5.0*Training.threshold(roundi(DATA.middle/5.0))
	var sum := MIDDLE*weight
	for skill in lessons:
		if Training.PLACES.has(skill):
			sum += Training.PLACES[skill]*lessons[skill]
			weight += lessons[skill]
	return sum/weight

# The same on the nearest of a few steps, so that it can't be read as a sum. The
# three have to add up, so whichever was rounded most gives way. On a tie the Moon
# loses: nobody may seem to be drawn into the fog by a rounding.
static func spot(lessons: Dictionary) -> Vector3:
	var off: Vector3 = (exact(lessons)-MIDDLE)*DATA.steps
	var to := off.round()
	var over := signf(roundf(to.x+to.y+to.z))
	if over:
		var by := (to-off)*over+Vector3(0,0,.001*over)
		to[by.max_axis_index()] -= over
	var at: Vector3 = MIDDLE+to/DATA.steps
	at = at.max(Vector3.ZERO)
	return at/(at.x+at.y+at.z)

# Which way that is: [way, 0 near or 1 far out]. Way is Earth, Sun, Moon, middle or
# between (Earth and Sun).
static func way(at: Vector3) -> Array:
	var most := maxf(at.x,maxf(at.y,at.z))
	if absf(at.x-at.y)<.12 and minf(at.x,at.y)>.4:
		return ["between",0]
	var out := (most-MIDDLE.x)/(1-MIDDLE.x)
	if out<DATA.near:
		return ["middle",0]
	return [WAYS[[at.x,at.y,at.z].find(most)],1 if out>=DATA.far else 0]

# How far the fog has thinned, 0 to 1: a little with each lesson from Pip, less each
# time, and never all of it. Nothing on the page says so or why. Whoever has been
# lent the light for a try (coast.gd lend_light) sees what comes with it.
static func clear(book) -> float:
	var ranks: float = maxf(Moonlight.ranks(book),Moonlight.OWN.from if Moonlight.lent else 0)
	return DATA.fog.most*ranks/(ranks+DATA.fog.half)

static func begun(lessons: Dictionary) -> bool:
	return lessons.values().any(func(xp): return xp>0)

# What the chart says about it.
static func stand(lessons: Dictionary) -> String:
	if not begun(lessons):
		return DATA.stand.new
	var to := way(spot(lessons))
	return DATA.stand[to[0]][to[1]] if to[0] in WAYS else DATA.stand[to[0]]

# ---------------------------------------------------------------- the classes

# Everybody knows what they are themselves.
static func knows(book,id: String) -> bool:
	return id in DATA.open or id==book.profession.to_lower() or MARK+id in book.visits

static func known(book) -> Array:
	return DATA.classes.keys().filter(func(id): return knows(book,id))

# What can be asked of somebody about their class, or "". One of their own
# questions (residents.json) is already among the rest.
static func question(id: String) -> String:
	for kind in DATA.classes.values():
		if kind.teller==id and kind.tells:
			return kind.asks
	return ""

static func answer(id: String,key: String) -> String:
	return "" if question(id)!=key else DATA.classes.values().filter(func(kind): return kind.teller==id and kind.asks==key)[0].tells

# They have been told. What the log says, the first time.
static func learn(book,id: String,key: String) -> String:
	for kind in DATA.classes:
		var about: Dictionary = DATA.classes[kind]
		if about.teller==id and about.asks==key and MARK+kind not in book.visits:
			var new := not knows(book,kind)
			book.visits.append(MARK+kind)
			return DATA.found.format({"class":about.name}) if new else ""
	return ""

# The class somebody stands for, once the traveller knows of it, or "".
static func stands_for(book,id: String) -> String:
	var kind: String = DATA.people.get(id,"")
	return kind if kind and knows(book,kind) else ""

# What somebody at a corner says about how a traveller has turned out: once a
# session, and again when that changes. Never about the Moon.
static func notice(book,id: String) -> String:
	if not DATA.pure.has(id) or not begun(book.lessons):
		return ""
	var to := way(spot(book.lessons))
	if to[0]=="Moon":
		return ""
	var line: String = DATA.pure[id][to[0]][to[1]] if to[0] in WAYS else DATA.pure[id].middle
	var key := id+"/lean"
	if line in book.heard.get(key,[]):
		return ""
	book.heard[key] = [line]
	return line
