extends RefCounted

# Which books somebody has read to the end (open_book.gd), for whatever comes of it. Nothing
# does yet. The way to the Scholar will ask all_read().
#
# The player is never told, and not that it is kept either: what they have read is for them
# to remember. So it stands in a field of its own (wardrobe.gd read) and not among their
# visits, which their own client is sent, and it is in no view (tests/wire.gd).
#
# A book is read once its last page has lain open. Only a client knows that. Whether there is
# such a book where they stand, the server sees for itself, from the map.

const Content = preload("res://content.gd")
const VERB := "read"
const REACH := 1.55          # metres from it that somebody can still turn the pages
const SLACK := 1.0           # and this much more where a server and a client see them differently
const MOST := 200            # ids in a save

# Those a scholar has to have read: "scholar" in data/books.json.
static func wanted() -> Array:
	var books: Dictionary = Content.data("books")
	return books.keys().filter(func(id): return books[id].scholar)

static func has_read(book,id: String) -> bool:
	return id in book.read

static func all_read(book) -> bool:
	return wanted().all(func(id): return id in book.read)

# Whether that book lies where they are. On a desk or through a wall is for the client, which
# has the walls: this is so that nobody has read one they have never been to.
static func beside(motion,id: String) -> bool:
	return motion.map.books.any(func(b): return b.book==id and b.storey==motion.storey and b.at.distance_to(motion.point)<=REACH+SLACK)

# They have come to the end of it. True if it is the first time.
static func note(book,id: String) -> bool:
	if not Content.data("books").has(id) or has_read(book,id):
		return false
	book.read.append(id)
	return true

# Out of a save. Whatever isn't a name is left out and never loses the traveller. One that no
# longer stands in the data stays: it may be back.
static func tidy(d) -> Array:
	var out := []
	for id in d if d is Array else []:
		if id is String and id and id.length()<=40 and id not in out and out.size()<MOST:
			out.append(id)
	return out
