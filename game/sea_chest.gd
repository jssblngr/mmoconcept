extends RefCounted

# Everybody came to the island by ship with one sea chest, and it has stood in the
# Copper Kettle ever since (0.73). Each traveller has their own, in the same place,
# and has to be beside it to put anything in or take anything out. Nobody else sees
# into it, and nothing is ever lost from it.
#
# Decided where the traveller's record lives, as everything is: the server online,
# the game solo. Where it stands and how much it holds are in data/items.json.

const Content = preload("res://content.gd")
static var DATA: Dictionary = Content.data("items").chest

# In the room with it. The circle lies in front of the chest and ends short of the
# street, so nobody opens it through the wall.
static func beside(motion) -> bool:
	return motion.storey==0 and motion.point.distance_squared_to(DATA.stand)<=DATA.reach*DATA.reach

static func used(book) -> int:
	return book.filled(book.chest)

# From the satchel into the chest: one, or all of a kind. False when nothing moved,
# and the log says why if there is something to say.
static func put(book,id: String,every: bool) -> bool:
	var held: int = book.bag.get(id,0)
	if held<=0 or not book.ITEMS.has(id):
		return false
	# What is for the hand hangs at the belt and takes no room (wardrobe.gd).
	if book.ITEMS[id].slot=="Hand":
		return false
	var wanted := held if every else 1
	var moved := mini(wanted,book.fits(book.chest,id,DATA.spaces))
	if moved>0:
		book.spend(id,moved)
		book.chest[id] = book.chest.get(id,0)+moved
	if moved<wanted:
		book.fight.log_event(Content.hint("chest_full"))
	return moved>0

# And back. Nobody goes about with two of a garment, as when they gather
# (wardrobe.gd gather), but the chest may hold a spare.
static func take(book,id: String,every: bool) -> bool:
	var held: int = book.chest.get(id,0)
	if held<=0 or not book.ITEMS.has(id) or (id=="white" and book.profession!="Healer"):
		return false
	var garment: bool = book.ITEMS[id].slot!=""
	if garment and (book.bag.has(id) or book.worn.values().has(id)):
		book.fight.log_event(Content.hint("chest_second"))
		return false
	var wanted := held if every and not garment else 1
	var moved := mini(wanted,book.fits(book.bag,id,book.spaces()))
	if moved>0:
		book.chest[id] = held-moved
		if book.chest[id]<=0:
			book.chest.erase(id)
		book.bag[id] = book.bag.get(id,0)+moved
	if moved<wanted:
		book.warn_full()
	return moved>0
