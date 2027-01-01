extends RefCounted

# Things for both hands (0.113): a rod, a bow. Each is an item like any other, and
# takes one space in the satchel, in the hands or not, so that there is always room
# to put it away. In use it is in both hands, where the weapon otherwise is, and the
# weapon comes out by itself for a blow (encounter.gd strike).
#
# What goes with one stays in the satchel too. For a rod that is bait or a lure:
# "use" one, and it is on the hook from then on (wardrobe.gd hook). Practice arrows
# come with the bow and take no room (archery.gd).
#
# Most are lent, and whoever lent one takes it back. In data/items.json a tool has
# the slot Tool and "kit", what it is for. "lent" is who lends it and "back" is what
# they say when it comes home.

const Content = preload("res://content.gd")
const SLOT := "Tool"
const ROD := "rod"
const BOW := "bow"
const PRACTICE := "practice_bow"     # the one bow there is so far (archery.gd)
const BREAD := "bread"               # always in the reel box, and no item
const BACK := "back "                # and what it is, to whoever lent it

static var ITEMS: Dictionary = Content.data("items").items
# In the order of items.json. A snapshot sends a place in this list (protocol.gd).
static var ALL: Array = ITEMS.keys().filter(func(id): return ITEMS[id].slot==SLOT)

static func is_one(id: String) -> bool:
	return ITEMS.has(id) and ITEMS[id].slot==SLOT

static func kit(id: String) -> String:
	return ITEMS[id].get("kit","") if ITEMS.has(id) else ""

# Its place in the list, from 1, or 0 for empty hands. And back again.
static func place(id: String) -> int:
	return ALL.find(id)+1

static func at(n: int) -> String:
	return ALL[n-1] if n>0 and n<=ALL.size() else ""

# ---------------------------------------------------------------- in hand

# What the log says once one has been taken in hand or put away.
static func line(id: String,out: bool) -> String:
	if kit(id)==BOW:
		return "Practice bow in hand. Hold the right button, or Space, to aim." if out else "You put your bow away."
	return "%s in hand. Press E by the water." % ITEMS[id].title.get_slice(" and ",0) if out else "You put your rod away."

# Why they can't have one in hand, in words: it is at home in the chest, or not theirs.
static func wanting(book,kit_: String) -> String:
	if ALL.any(func(id): return kit(id)==kit_ and book.chest.has(id)):
		return "Your %s is in your sea chest." % kit_
	return Content.hint("no_bow" if kit_==BOW else "no_rod")

# ---------------------------------------------------------------- on the hook

static func baits(id: String) -> bool:
	return ITEMS.has(id) and ITEMS[id].get("hook",false)

# Use some bait or a lure: it goes on the hook from now on. Bread takes it off again.
# Returns what is said of it, and nothing when nothing came of it.
static func put_on(book,id: String) -> String:
	if id==book.on_hook() or (id!=BREAD and (not baits(id) or book.bag.get(id,0)<=0)):
		return ""
	if not ALL.any(func(one): return kit(one)==ROD and book.owns(one)):
		return Content.hint("no_rod")
	book.hook = id
	return "Bread goes on your hook." if id==BREAD else "%s goes on your hook." % ("Bait" if id=="bait" else "A "+ITEMS[id].title.to_lower())

# What is loaded, for the corner of the screen while a rod is in hand (hud.gd).
static func loaded(book) -> String:
	if kit(book.in_hands())!=ROD:
		return ""
	var id: String = book.on_hook()
	return "Bread on the hook" if id==BREAD else "%s on the hook, %d left" % [ITEMS[id].title,book.bag.get(id,0)]

# ---------------------------------------------------------------- lent

# What this resident would take back, if they have it with them.
static func offers(book,who: String) -> Array:
	return ALL.filter(func(id): return ITEMS[id].get("lent","")==who and book.bag.has(id)).map(func(id): return [BACK+id,"Give back the %s" % ITEMS[id].title.get_slice(" and ",0).to_lower()])

static func lends(who: String,id: String) -> bool:
	return is_one(id) and ITEMS[id].get("lent","")==who

# It goes home. What they say of it, or "".
static func give_back(book,who: String,key: String) -> String:
	var id := key.trim_prefix(BACK)
	if not key.begins_with(BACK) or not lends(who,id) or not book.bag.has(id):
		return ""
	book.spend(id,1)
	return ITEMS[id].back

# ---------------------------------------------------------------- before 0.113

# Until then a rod or a bow was only a mark among somebody's visits. Each becomes the
# thing itself: in the satchel, or in their sea chest when the satchel has no room.
const MARKS := {"rod":"willow_rod","ash_rod":"ash_rod","training_bow":PRACTICE}
static func from_marks(book):
	for mark in MARKS:
		if mark not in book.visits:
			continue
		book.visits = book.visits.filter(func(other): return other!=mark)
		var id: String = MARKS[mark]
		if book.owns(id):
			continue
		if book.room_for(id):
			book.add(id)
		else:
			book.chest[id] = 1
