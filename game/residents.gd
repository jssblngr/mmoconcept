extends RefCounted

const Content = preload("res://content.gd")
const REACH := 2.65
# How far off a conversation already open closes. Nobody is stopped for one
# since 0.59.1, so this is about a second at a full run past whoever it is.
const LEASH := 6.0
const ERRAND_TOPIC := Content.ERRAND_TOPIC
# Titles, greetings, topics, places, cuts and sizes live in data/residents.json.
# A resident marker on a workshop tile (world/map.gd) sets where that
# resident stands instead of their "place".
# home is that marker. Since 0.43 residents follow the hours (folk.gd), so
# place is where they are now, heading the way they face, walking whether
# they are on the move and solid whether they stand in the way.
# Someone "apart" (residents.json) keeps to himself: nobody can speak to him,
# here or on the server, and he never hides whoever else is near.
static var ON_TILES: Dictionary = {}
static var PEOPLE: Dictionary = placed(Content.data("residents"))

static func placed(people: Dictionary) -> Dictionary:
	var markers: Dictionary = preload("res://world/map.gd").shared().residents
	var out := {}
	for id in people:
		var person: Dictionary = people[id].duplicate()
		if markers.has(id) and markers[id].at.is_finite():
			person.place = markers[id].at
			ON_TILES[id] = true
		if person.get("place") is Vector2:
			person.home = person.place
			person.heading = Vector2.DOWN
			person.walking = false
			person.solid = true
			person.seated = person.sits
			person.fallen = false     # only Barrow (coach.gd) and whoever works the land (ailing.gd)
			out[id] = person
	return out

# Who stands on which square of ground, so that nobody ever has to go through everybody
# (0.68). Whoever moves somebody says so with put().
const CELL := 32.0
static var _cells := _sort()

static func _sort() -> Dictionary:
	var out := {}
	for id in PEOPLE:
		var cell := Vector2i((PEOPLE[id].place/CELL).floor())
		PEOPLE[id]["cell"] = cell
		if not out.has(cell):
			out[cell] = []
		out[cell].append(id)
	return out

# Everybody in the order of the file again. Who shares a square is otherwise kept in the
# order they came there, and that goes back to days before.
static func line_up():
	_cells = _sort()

static func put(id: String,p: Vector2):
	var person: Dictionary = PEOPLE[id]
	person.place = p
	var cell := Vector2i((p/CELL).floor())
	if cell==person.cell:
		return
	_cells[person.cell].erase(id)
	if _cells[person.cell].is_empty():
		_cells.erase(person.cell)
	person.cell = cell
	if not _cells.has(cell):
		_cells[cell] = []
	_cells[cell].append(id)

# Everybody within reach of a place, in no order.
static func near(p: Vector2,reach: float) -> Array:
	var out := []
	var low := Vector2i(((p-Vector2.ONE*reach)/CELL).floor())
	var high := Vector2i(((p+Vector2.ONE*reach)/CELL).floor())
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			for id in _cells.get(Vector2i(x,y),[]):
				if p.distance_squared_to(PEOPLE[id].place)<=reach*reach:
					out.append(id)
	return out

static func nearest(p: Vector2) -> String:
	var best := REACH
	var result := ""
	for id in near(p,REACH):
		if PEOPLE[id].apart or PEOPLE[id].fallen:
			continue
		var distance := p.distance_to(PEOPLE[id].place)
		if distance<best:
			best = distance
			result = id
	return result

# Close enough to go on talking, even when someone else has come nearer.
static func within(p: Vector2,id: String) -> bool:
	return PEOPLE.has(id) and not PEOPLE[id].apart and not PEOPLE[id].fallen and p.distance_to(PEOPLE[id].place)<LEASH
