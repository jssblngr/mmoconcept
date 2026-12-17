extends RefCounted

const Content = preload("res://content.gd")
const REACH := 2.65
const ERRAND_TOPIC := Content.ERRAND_TOPIC
# Titles, greetings, topics, places, cuts and sizes live in data/residents.json.
static var PEOPLE: Dictionary = Content.data("residents")

static func nearest(p: Vector2) -> String:
	var best := REACH
	var result := ""
	for id in PEOPLE:
		var distance := p.distance_to(PEOPLE[id].place)
		if distance<best:
			best = distance
			result = id
	return result
