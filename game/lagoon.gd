extends RefCounted

# The lagoon (0.40), a shared discovery in the spirit of The Tidal Gate.
# Nothing explains it. Two flat stones lie far apart on the lagoon shore and
# a spring wells up north of the water. Standing on a stone presses it down.
# With both stones pressed at the same moment for a little while, the water
# draws back and stepping stones rise along the causeway to the islet. The
# way stays open while anyone still stands on a stone and closes a little
# after the last one steps off. A Healer's moonstone touch on the spring
# while the water is back sets the tide: it stays open for a long while
# with nobody on the stones, so three (or two who think of it) can all go.
#
# Decided where the world lives: the server (world.gd) or the solo game
# (coast.gd), never a client. Fallen and disconnected travellers hold
# nothing. The causeway can always be walked back toward the shore, so the
# islet never traps anyone (motion.gd opening).
#
# Positions come from the site markers on tile 2_15 (world/markers/site.gd).
# Numbers are prototype tuning (docs/decisions.md 0.40).

const SITE := "lagoon"
const HOLD := 1.4          # standing this near a stone's centre presses it
const TOUCH := 1.5         # a Healer pressing toward the spring this near
const TOGETHER := 2.0      # both stones pressed this long draws the water back
const LINGER := 3.0        # open this long after the last stone is let go
const SET_FOR := 90.0      # a set tide stays open this long
const EASE := .4           # water level moved per second (0 high .. 1 low)

var stones: Array[Vector2] = []
var spring := Vector2.INF
var centre := Vector2.INF
var held := 0              # bit per stone, in marker order; spring is bit 2
var together := 0.0
var open := false
var set_left := 0.0
var idle := 0.0
var level := 0.0
var touched := false

func _init(map):
	var found: Array = map.sites.filter(func(s): return s.site==SITE)
	found.sort_custom(func(a,b): return a.name<b.name)
	for s in found:
		if s.part=="stone":
			stones.append(s.at)
		elif s.part=="spring":
			spring = s.at
		elif s.part=="centre":
			centre = s.at

func present() -> bool:
	return stones.size()==2 and spring.is_finite()

# people: [point, touching] for every living, connected traveller (and the
# solo helper). touching: a Healer with their moonstone pressing toward a
# spot this tick (see touching()).
func advance(dt: float,people: Array):
	if not present():
		return
	held = 0
	touched = false
	for person in people:
		var point: Vector2 = person[0]
		for i in stones.size():
			if point.distance_to(stones[i])<=HOLD:
				held |= 1<<i
		if person[1] and point.distance_to(spring)<=TOUCH:
			touched = true
	if touched:
		held |= 4
	var both := held&3==3
	together = together+dt if both else 0.0
	if not open and together>=TOGETHER:
		open = true
	if open and touched:
		set_left = SET_FOR
	set_left = maxf(0,set_left-dt)
	if open:
		idle = 0.0 if held&3 or set_left>0 else idle+dt
		if idle>=LINGER:
			open = false
			idle = 0.0
	# The water answers each step: a little while both are pressed, fully
	# once open.
	var want := 1.0 if open else (.18 if both else 0.0)
	level = move_toward(level,want,EASE*dt)

# Whether a Healer is touching toward a spot: moonstone out, pressing, and
# heading toward it.
static func touching(healer: bool,active: bool,point: Vector2,heading: Vector2,spot: Vector2) -> bool:
	if not healer or not active or not spot.is_finite() or heading.length()<.18:
		return false
	var to := spot-point
	return to.length()<=TOUCH and (to.length()<.3 or heading.normalized().dot(to.normalized())>.7)

# What a snapshot carries: [held bits, water level, open, set].
func state() -> Array:
	return [held,level,open,set_left>0]

func reset():
	held = 0
	together = 0.0
	open = false
	set_left = 0.0
	idle = 0.0
	level = 0.0
	touched = false
