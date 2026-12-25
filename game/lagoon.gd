extends RefCounted

# SPOILERS (docs/teachers.md). The way over the lagoon to Seren and Pip. Rocks
# lie under the water from the south shore to the islet, and they are only there
# while the Moon shines on it: not by day, not under a new moon, and on other
# nights only for the hours it is up. Nothing says so. Until 0.64 there were two
# flat stones on the shore, and two people had to stand on them together. They
# are gone since 0.68.1.
#
# Whether they carry anybody goes by the hour and the moon, the same for everyone.
# Decided where the world lives: the server (world.gd) or the solo game (coast.gd).
# Clouds may hide the rocks (lagoon_view.gd) and never take them away. The way back
# toward the shore is always open (motion.gd opening), so nobody is ever kept on the
# islet.
#
# On any other night somebody's own moonlight will do (moonlight.gd turn), as far as
# it reaches, for them and for whoever keeps close to them. What the pool has given
# does nothing to the water.

const Clock = preload("res://clock.gd")
const SITE := "lagoon"
static var ENOUGH: float = preload("res://content.gd").data("moonlight").way.light

var centre := Vector2.INF
var open := false
const NEAR := 60.0           # nobody further off than this lights any of it

func _init(map):
	for s in map.sites:
		if s.site==SITE and s.part=="centre":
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

# Whether this whole night has no way, an hour before or after midnight alike.
static func moonless(hour: float,age: float) -> bool:
	var since := fposmod(hour-12.0,24.0)
	for i in range(14,36):
		if there(fposmod(12.0+i*.5,24.0),fposmod(age+(i*.5-since)/24.0,28.0)):
			return false
	return true

# Whether they stand on the rocks, out on the water.
static func on_rocks(motion) -> bool:
	return motion.storey==0 and motion.map.blocked(motion.point) and motion.map.ways.any(func(way): return way.site==SITE and motion.point.distance_to(Geometry2D.get_closest_point_to_segment(motion.point,way.a,way.b))<=way.r)
