extends RefCounted

# The moonstone amulet, a piece of the moon on a cord (0.114). During a closed beta
# everybody has one from the moment they come ashore (0.116, before that it took a path: but
# to stay a Traveller is a way to play too). While it hangs round their neck everything teaches
# them many times over. How many is the host's to say (server.cfg beta_bonus), 1 being
# not at all: then nobody new is given one, and whoever has it keeps it for its looks.
#
# It is for the record's own keeper only: a client is told whether it works, never how
# much. In solo play it never does, since nobody there says so.

const Content = preload("res://content.gd")
const ITEM := "moonstone_amulet"
const NECK := "Neck"
const SPENT := "c9c6bb"      # its colour once it does nothing: plain stone. Before that items.json has it.

static func has(book) -> bool:
	return book.bag.has(ITEM) or book.chest.has(ITEM) or book.worn.values().has(ITEM)

# Whether it does anything at present, for whoever wears it.
static func works(book) -> bool:
	return book.seen.get("early",false) if book.viewing else book.early>1

# And whether it does for this one now.
static func helps(book) -> bool:
	return works(book) and book.worn.get(NECK,"")==ITEM

# Everybody gets one, once, and has it on if nothing else hangs there. Their other clothes
# stay as they are shown.
static func give(book) -> bool:
	if not works(book) or has(book):
		return false
	book.fight.log_event(Content.hint("amulet_given"))
	if book.worn.get(NECK,""):
		book.add(ITEM)
		book.fight.log_event(Content.hint("amulet_by"))
	else:
		book.worn[NECK] = ITEM
		book.fight.log_event(Content.hint("amulet_on"))
	return true

# As they come into the world: theirs, or a word if they have it and it isn't on.
static func greet(book):
	if not give(book) and works(book) and book.bag.has(ITEM):
		book.fight.log_event(Content.hint("amulet_reminder"))
