extends RefCounted

# One place where something is being done: a tree, an anvil, a stretch of
# water. An activity extends this in making/<activity>.gd and knows nothing of
# nodes, drawing or the network. The server runs it in shared play, the solo
# game runs the same class, and tests run it directly (docs/crafting/hands.md).
# A client only draws what shown() and mine() told it.
#
# hands.gd makes the works from data/making.json, keeps the people at them and
# calls everything below. A person is a hand.gd.

var id := ""                 # stable, from making.json
var kind := ""               # the activity
var at := Vector2.ZERO       # east, north
var stand := Vector2.ZERO    # where somebody could stand to begin
var tuning := {}             # this activity's numbers, with this place's own on top
var rng := RandomNumberGenerator.new()    # seeded by whoever runs it, so tests repeat
var reach := 3.0             # near enough to begin
var leash := 6.0             # farther than this and they have walked off
var sight := 40.0            # seen from this far
var hands := []              # who is at it now. hands.gd keeps this
var works := {}              # every work by id, for a tree that falls against another
var motion                   # the ground, to read: motion.clear_spot(p,0), motion.map.kind_at(p)

# Everything above is set. Make the tree, stock the water.
func ready():
	pass

# How far somebody standing here is from it. A stretch of water would answer
# with the distance to its nearest bank.
func away(point: Vector2) -> float:
	return point.distance_to(at)

# What E would do for somebody near who has not begun ("Fell this ash"), or
# "" when there is nothing to begin. Shown after "E".
func offer(_hand) -> String:
	return ""

# "" when this person may start, else why not, in words.
func refuses(_hand) -> String:
	return ""

# What E does for somebody at it, or "" when it does nothing just now.
func says(_hand) -> String:
	return ""

# What is in both their hands while they are at it, a tool of theirs by its id
# (tools.gd), or "". It is taken out of the satchel as they begin, and is hand.tool
# from then on. They are through here as soon as something else is in those hands.
func tool(_hand) -> String:
	return ""

func join(_hand):
	pass

# E. One a tick at most, however fast they come.
func press(_hand):
	pass

# Q. Something else ready in their hand, if this work has a choice of it.
func swap(_hand):
	pass

# They stop: "done" when the work said so (hand.done()), or "left", "walked",
# "threatened", "fell" or "gone".
func part(_hand,_why: String):
	pass

# Every tick while anyone is within sight, with everyone at it. air is the
# world just now (hands.gd weather).
func step(_dt: float,_hands: Array,_air: Dictionary):
	pass

# Nobody was near for this many seconds, and nothing was stepped meanwhile.
func wake(_seconds: float):
	pass

# True keeps this person where they stand: steering only aims, and setting off
# walks them away from the work. False lets them walk about as usual.
func keeps(_hand) -> bool:
	return false

# Circles that block walking now, Vector3(east, north, radius). The radius has
# to include the half metre of whoever walks into it (row). Changes are for
# things that come to rest, not things that roll: a new shape is looked over
# for anybody it would shut in, then takes hold for everybody on the same tick,
# about a second later (solids.gd). So name a log as soon as its fall is sure.
func solids() -> Array:
	return []

# What anyone near may see. Ten a second, and one can get lost on the way, so
# say how things are and count what happens, never only that it happened.
# Floats and vectors are smoothed between messages. Whole numbers, words, true
# and false change at once.
func shown() -> Array:
	return []

# What only this person is told.
func mine(_hand) -> Array:
	return []

# How somebody at it looks to everyone: [what is in their hand, how high they
# hold it (0 low to 1 overhead), how far it leans ahead (0 upright to 1 flat)].
# The view makes the thing itself (view.gd tool). [] leaves them as they are.
func pose(_hand) -> Array:
	return []

# A log, a wall or a pair of feet: circles along a line, near enough together
# that nobody slips between. thick is half its width.
const BODY := .4
static func row(from: Vector2,to: Vector2,thick: float) -> Array:
	var out := []
	var r := thick+BODY
	var n := ceili(from.distance_to(to)/(r*.8))
	for i in n+1:
		var p := from.lerp(to,float(i)/maxi(n,1))
		out.append(Vector3(p.x,p.y,r))
	return out
