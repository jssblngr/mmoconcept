extends Node3D

# How one work looks and sounds on somebody's screen. An activity extends this
# in making/<activity>_view.gd. stage.gd makes one when the work comes within
# sight, calls show_state() on every step of the world with what it was told,
# smoothed, and frees it when the work is out of sight. Never decide anything
# here: the server does, and what it tells may be a tenth of a second old.
#
# The node sits on the ground at the work. Children go in local metres: x east,
# y up, z south (so north is -z). place() turns a point of the world into that.

var id := ""
var kind := ""
var at := Vector2.ZERO
var tuning := {}
var coast                    # the scene, to read: coast.camera, coast.sea, coast.clock
var land                     # landscape.gd, whose part() makes simple pieces
var latest := []             # shown() as last heard, not smoothed

# Once, before the first show_state.
func build():
	pass

# shown and mine as the work gave them. mine is [] unless this player is at it.
func show_state(_shown: Array,_mine: Array,_dt: float):
	pass

# This player just pressed E, and the server has yet to hear of it. For a sound
# or a twitch of the hand, never for what comes of it.
func pressed():
	pass

# Where the cursor steers while this player is at it: heading as it would be, and
# how far the cursor is from the middle of the screen. Answer with another one
# when the work needs the screen's own left and right.
func steer(heading: Vector2,_offset: Vector2) -> Vector2:
	return heading

# Whether the cursor is what they play with just now, so that a click, which would
# set them walking, is only a click. Esc still stops them.
func pointing() -> bool:
	return false

# The thing a pose names, to put in somebody's right fist: the grip at the
# origin, the working end along -z. Null leaves the hand empty.
func tool(_name: String) -> Node3D:
	return null

func place(point: Vector2,up:=0.0) -> Vector3:
	return Vector3(point.x,coast.motion.map.height(point)+up,-point.y)-position

# Something that jumps rather than slides: call after moving it.
func settle(node: Node3D):
	node.reset_physics_interpolation()
