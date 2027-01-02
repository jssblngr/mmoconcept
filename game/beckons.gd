extends RefCounted

# The small lights in Pebblewick (beckon.gd): one for everybody who lies in the farms and the woods
# (ailing.gd), all of them at once, each with its own errand. The world and solo play have one of
# these, and ask it and not the lights themselves.

const Beckon = preload("res://beckon.gd")
const Wisp = preload("res://wisp.gd")
const MOST := (Wisp.LOST-Wisp.OURS)/3   # lights that can be told from each other

var folk
var ailing
var lights: Array = []

func _init(company,hurt):
	folk = company
	ailing = hurt

# people: where every living traveller is, out of doors. book_of: whoever a light leads, by name,
# or null if they aren't here.
func step(dt: float,people: Array,book_of: Callable):
	for bed in ailing.beds:
		if not lights.any(func(l): return l.bed==bed):
			for n in MOST:
				if not lights.any(func(l): return l.slot==n):
					lights.append(Beckon.new(folk,bed,n))
					break
	for l in lights.duplicate():
		l.step(dt,people,book_of.call(l.who) if l.who else null,ailing.day)
		if l.bed.up and l.mode==Beckon.AWAY:
			lights.erase(l)

func out() -> bool:
	return lights.any(func(l): return l.mode!=Beckon.AWAY)

# The one that leads them, or null.
func leads(name_: String):
	for l in lights:
		if l.who==name_:
			return l
	return null

# They follow the nearest that they can ask, or leave theirs be. Nobody follows two.
func ask(name_: String,book,key: String):
	var it = leads(name_)
	if not it and key=="follow":
		var best := INF
		for l in lights:
			var d: float = l.at.distance_to(book.fight.motion.point)
			if d<best and l.may(name_,book,ailing.day):
				best = d
				it = l
	if it:
		it.ask(name_,book,key,ailing.day)

# What whoever is there sees of them: [number, how far off], as wisp.gd about.
func about(name_: String,centre: Vector2,reach: float) -> Array:
	var told := []
	for l in lights:
		if l.mode!=Beckon.AWAY and l.at.distance_squared_to(centre)<=reach*reach:
			told.append([l.number(name_),l.at-centre])
	return told

func seen(centre: Vector2,reach: float) -> bool:
	return lights.any(func(l): return l.mode!=Beckon.AWAY and l.at.distance_squared_to(centre)<=reach*reach)
