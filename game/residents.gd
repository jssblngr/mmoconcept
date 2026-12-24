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
			out[id] = person
	return out

static func nearest(p: Vector2) -> String:
	var best := REACH
	var result := ""
	for id in PEOPLE:
		if PEOPLE[id].apart:
			continue
		var distance := p.distance_to(PEOPLE[id].place)
		if distance<best:
			best = distance
			result = id
	return result

# Close enough to go on talking, even when someone else has come nearer.
static func within(p: Vector2,id: String) -> bool:
	return PEOPLE.has(id) and not PEOPLE[id].apart and p.distance_to(PEOPLE[id].place)<LEASH
