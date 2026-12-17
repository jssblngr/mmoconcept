extends RefCounted

const Content = preload("res://content.gd")
const REACH := 2.65
const ERRAND_TOPIC := Content.ERRAND_TOPIC
# Titles, greetings, topics, places, cuts and sizes live in data/residents.json.
# A resident marker on a workshop tile (world/map.gd) sets where that
# resident stands instead of their "place".
# Residents standing on tiles. Their solid circle comes from the bake.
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
			out[id] = person
	return out

static func nearest(p: Vector2) -> String:
	var best := REACH
	var result := ""
	for id in PEOPLE:
		var distance := p.distance_to(PEOPLE[id].place)
		if distance<best:
			best = distance
			result = id
	return result
