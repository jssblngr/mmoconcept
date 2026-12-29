extends RefCounted

# A torch burns down (0.93). It lasts about one night of being lit, and not at all
# while it hangs at the belt. How long the one they have begun has burned is
# book.burned, and it only ever changes where the traveller's record lives: on the
# server, or in solo play. Whoever stands by is told what the torch gives and no
# more, and only in the steps in which its light sinks.
#
# Nobody has more than one begun torch: the begun one is lit first, and lighting the
# next from it uses it up. All others are fresh.

const Content = preload("res://content.gd")
const ITEM := "torch"
const BURNS := 36*60.0       # seconds of being lit. The dark of a night is about 34 minutes
const FULL := 20*60.0        # for so long it gives all it can
const GUTTERS := 2*60.0      # and at the end it gutters for so long
const LOW := .42             # what it gives when it begins to
const LAST := .26            # and when it goes out
const STEPS := 40.0          # in how many steps the light sinks
const AT_BELT := 6           # nobody carries more
const DARK := .5             # clock.gd dark, from which a torch is given for nothing
const KEEPS_COUNT := 15      # seconds of it a crash could give back

const GUTTERING := "Your torch is guttering."
const OUT_MORE := "Your torch has burned out. F lights the next."
const OUT := "Your torch has burned out."

# How a begun torch looks, as its owner is told: never a number.
enum {FRESH,BEGUN,HALF,LITTLE,STUB}
const WORDS := ["","A little burned","Half burned","Burned low","Nearly burned out"]

static func stage(burned: float) -> int:
	if burned<BURNS*.04: return FRESH
	if burned<BURNS*.38: return BEGUN
	if burned<BURNS*.66: return HALF
	return LITTLE if burned<BURNS-GUTTERS else STUB

# What it gives, 1 when fresh: how far its light reaches, and how far whatever minds
# a light minds it (shun.gd). Exactly as others are told, so that nobody minds a
# light that nobody sees.
static func gives(burned: float) -> float:
	var left := BURNS-burned
	if left<=GUTTERS:
		return floorf(lerpf(LAST,LOW-.02,clampf(left/GUTTERS,0,1))*STEPS)/STEPS
	return ceilf(lerpf(LOW,1.0,smoothstep(0,1,(left-GUTTERS)/(BURNS-FULL-GUTTERS)))*STEPS-.0001)/STEPS

# As near as somebody can say who has only seen it at their belt.
static func about(stage_: int) -> float:
	return [1.0,1.0,.95,.6,LOW-.02][clampi(stage_,FRESH,STUB)]

# Whether a light that gives so much is on its last.
static func guttering(gives_: float) -> bool:
	return gives_<LOW-.01

# Whether a torch burns with the Sun's own fire (sunfire.gd) goes along with what it gives,
# for whoever sees it.
const HERS := 2.0
static func told(gives_: float,hers: bool) -> float:
	return gives_+HERS if hers and gives_>0 else gives_

static func plain(told_: float) -> float:
	return told_-HERS if told_>=HERS else told_

# A save's word for it. Whatever is spoilt is a fresh one.
static func read(saved) -> float:
	return clampf(saved,0,BURNS-1.0) if (saved is float or saved is int) and is_finite(saved) else 0.0

# So many seconds of being lit, if it is. The line there is to say, or "".
static func burn(book,seconds: float) -> String:
	if book.holding(ITEM)=="":
		return ""
	var before: float = book.burned
	book.burned += seconds
	if book.burned<BURNS:
		if before<BURNS-GUTTERS and book.burned>=BURNS-GUTTERS:
			return book.Sunfire.WORDS.next if book.fire.hers and book.bag.has(ITEM) else GUTTERING
		return ""
	use_up(book)
	book.Sunfire.lose(book)
	return OUT_MORE if book.bag.has(ITEM) else OUT

static func use_up(book):
	book.worn[book.holding(ITEM)] = ""
	book.burned = 0.0
	if book.hurried:
		book.hurried.spent += 1

# The next one lit from the last of this one, in the same hand and with no dark
# between. Only from one that has burned low: whoever has a better one puts it by. It
# needs no roof in the rain.
static func next(book) -> bool:
	var hand: String = book.holding(ITEM)
	if hand=="" or not book.bag.has(ITEM) or stage(book.burned)<LITTLE:
		return false
	use_up(book)
	return book.hold(ITEM,hand)

# Whoever has none at all is given one after dark, in every place where people live
# (data/items.json torches). What they say with it, or "".
static func give(book,id: String,context: Dictionary) -> String:
	var words: Dictionary = Content.data("items").torches
	if not words.has(id) or book.torches()>0 or preload("res://clock.gd").dark(context.get("hour",12.0))<DARK:
		return ""
	book.add(ITEM)
	return words[id]

# Development, solo only (coast.gd hurry): one night in a minute, and then as if it had
# never been. Nothing of it is saved (wardrobe.gd record), and no server ever does it.
const HURRY := 36.0          # times as fast
const AT_LAST := 10.0        # and while it gutters, or there would be nothing to see
static func haste(book) -> float:
	return 1.0 if not book.hurried else HURRY if stage(book.burned)<STUB else AT_LAST

static func hurry(book,on: bool):
	if on and not book.hurried:
		book.hurried = {"burned":book.burned,"spent":0}
	elif not on and book.hurried:
		if book.hurried.spent>0:
			book.bag[ITEM] = book.bag.get(ITEM,0)+book.hurried.spent
		book.burned = book.hurried.burned
		book.hurried = {}
