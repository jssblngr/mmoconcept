extends RefCounted

# The Fallow (0.105): a dug-out place under the one field in South Farms that nobody sows.
# The Moon can't look into it. Whoever signs out down there is lying fallow: no friend can
# dream of them (server/lucid.gd), and a little of what they did beforehand settles
# (server/fallow.gd). Words and numbers are in data/fallow.json, and what it looks like is
# in world/pieces/cave.gd.
#
# No light goes further than the last step. The same rule where the traveller's record
# lives: on the server, or in the solo game, where nobody learns anything by it.

const Content = preload("res://content.gd")
static var DATA: Dictionary = Content.data("fallow")
static var AT: Vector2 = DATA.at
# The door, and the way out of it, from the middle of the hump: x east, z south. They are
# the same for everything cave.gd digs.
const DOOR := Vector2(6.34,12.6)
const OUT := Vector2(.334,.9426)
const HALF := Vector2(19.0,17.2)
const STEPS := 1.2           # metres in from the door to the last step

# What stands in a traveller's visits: that somebody has dreamt of them, that they have
# lain here, and which remark somebody has made of it already (remark).
const DREAMT := "dreamt_of"
const LAIN := "lain_fallow"
const SAID := "fallow_"

static func line(key: String,who:="") -> String:
	return DATA.lines[key].format({"who":who})

# Whether a place, east and north, is under the field.
static func inside(p: Vector2) -> bool:
	var local := Vector2(p.x-AT.x,AT.y-p.y)
	return absf(local.x)<HALF.x and absf(local.y)<HALF.y and (local/HALF).length_squared()<1.0 and (local-DOOR).dot(OUT)<-STEPS

static func holds(motion) -> bool:
	return motion.storey==0 and inside(motion.point)

# Once a second for whoever is down here: any light they carry goes out. Returns what to
# tell them. The Sun's own fire minds it as little as rain (sunfire.gd).
static func dims(book) -> String:
	if book.fight.player.health<=0:
		return ""
	if book.holding(book.TORCH)!="" and not book.fire.hers and book.hold(book.TORCH,""):
		return line("torch")
	if book.stone and book.show_stone(false):
		return line("ember")
	if book.moon.on or book.moon.left>0:
		book.moon.left = 0.0
		book.Moonlight.put_out(book)
		return line("glow")
	return ""

static func mark(book,what: String) -> bool:
	if what in book.visits:
		return false
	book.visits.append(what)
	return true

# What somebody says of it to a traveller they know, each once.
static func remark(book,who: String) -> String:
	for r in DATA.remarks:
		if r.who==who and SAID+who not in book.visits and (DREAMT if r.after=="dreamt" else LAIN) in book.visits:
			mark(book,SAID+who)
			return r.line
	return ""
