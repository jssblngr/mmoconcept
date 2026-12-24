extends RefCounted

# SPOILERS (docs/teachers.md). The way over the lagoon to Seren and Pip. Rocks
# lie under the water from the south shore to the islet, and they are only there
# while the Moon shines on it: not by day, not under a new moon, and on other
# nights only for the hours it is up. Nothing says so. Until this there were two
# flat stones on the shore, and two people had to stand on them together. The
# stones still lie there and do nothing.
#
# Whether they carry anybody goes by the hour and the moon and nothing else, the
# same for everyone. Decided where the world lives: the server (world.gd) or the
# solo game (coast.gd). Clouds may hide the rocks (lagoon_view.gd) and never take
# them away. The way back toward the shore is always open (motion.gd opening), so
# nobody is ever kept on the islet.

const Clock = preload("res://clock.gd")
const SITE := "lagoon"
static var ENOUGH: float = preload("res://content.gd").data("moonlight").way.light

var stones: Array[Vector2] = []
var centre := Vector2.INF
var open := false

func _init(map):
	var found: Array = map.sites.filter(func(s): return s.site==SITE)
	found.sort_custom(func(a,b): return a.name<b.name)
	for s in found:
		if s.part=="stone":
			stones.append(s.at)
		elif s.part=="centre":
			centre = s.at

# How much of the Moon lies on the water, 0 to 1: nothing before it is night.
static func shine(hour: float,age: float) -> float:
	return Clock.moonlight(hour,age)*Clock.deep(hour)

static func there(hour: float,age: float) -> bool:
	return shine(hour,age)>=ENOUGH

# Twice a second (world.gd, coast.gd). map.open_sites is what everybody walks by.
func look(map,hour: float,age: float):
	heed(map,there(hour,age))

func heed(map,now: bool):
	open = now
	if open:
		map.open_sites[SITE] = true
	else:
		map.open_sites.erase(SITE)
