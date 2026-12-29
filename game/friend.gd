extends RefCounted

# Development, solo only: somebody to be found by. The panel leaves a helper standing
# somewhere. If you fall far from them (the panel does that at will), get up as a light and
# come close, they follow it, at a runner's pace and round whatever a runner has
# to go round, and raise you once they reach your body. Nobody online is ever
# followed by one, and a real friend may do as they like.

const DT := 1.0/60
const NOTICES := 9.0          # metres at which they see the light,
const LOSES := 32.0           # and lose it again
const BODY_NEAR := 9.0        # and see who lies there
const TOUCH := .9
const HANDS := 1.1            # seconds it takes them

var coast
var motion                    # their own feet, on the same ground
var following := false
var held := 0.0
var _stuck := 0.0
var _round := 0.0             # seconds left of a way round something
var _side := 1.0
var _moved := Vector2.ZERO

func stay():
	following = false
	held = 0.0
	motion = null

# X: down where you stand, as from a light blow.
func fell():
	var p = coast.fight.player
	if p.health<=0:
		return
	coast.stop()
	coast.fight.engaged = null
	p.health = 0
	p.blow = coast.fight.care.LIGHT_BLOW
	p.lain = 0
	coast.fight.log_event("Development · You fall.")
	coast.persist()

func advance(dt: float):
	_moved = Vector2.ZERO
	if not coast.helper or not coast.helper_at.is_finite() or coast.fight.player.health>0:
		following = false
		held = 0.0
		return
	var light = coast.drift.light
	var at: Vector2 = coast.helper_at
	if not following:
		if light and coast.helper_level==0 and at.distance_to(light.point)<=NOTICES:
			following = true
			coast.fight.log_event("Your friend looks up. They come after the light.")
		else:
			return
	var body: Vector2 = light.home if light else coast.motion.point
	var goal := body
	var close := TOUCH
	if at.distance_to(body)>BODY_NEAR:
		if not light or at.distance_to(light.point)>LOSES:
			following = false
			coast.fight.log_event("Your friend has lost sight of the light.")
			return
		goal = light.point
		close = 2.4
	if not motion:
		motion = preload("res://motion.gd").new()
		motion.share_map(coast.motion)
		motion.weather = coast.motion.weather
	motion.point = at
	var way := at.direction_to(goal)
	var far := at.distance_to(goal)
	if far>close:
		held = 0.0
		if _round>0:
			_round -= dt
			way = way.rotated(_side*1.35)
		motion.step(way,true,dt)
		_stuck = _stuck+dt if motion.point.distance_to(at)<2.0*dt else 0.0
		if _stuck>.5 and _round<=0:
			_stuck = 0.0
			_round = 1.6
			_side = -_side
	else:
		motion.step(Vector2.ZERO,false,dt)
		if goal==body:
			lift(dt)
	_moved = motion.point-at
	coast.helper_at = motion.point
	coast.helper_state.facing = way if way!=Vector2.ZERO else coast.helper_state.facing

func lift(dt: float):
	held += dt
	if held<HANDS:
		return
	var p = coast.fight.player
	following = false
	held = 0.0
	coast.drift.end()
	p.health = 20.0
	p.blow = 0
	p.lain = 0
	p.hands.clear()
	p.glow()
	coast.fight.log_event("An ember’s warmth puts you back on your feet.")
	coast.persist()

# Drawn walking (coast.gd present). False while they only stand there.
func walks(dt: float) -> bool:
	if _moved==Vector2.ZERO and not following:
		return false
	var h = coast.helper
	h.position = Vector3(coast.helper_at.x,coast.motion.map.height(coast.helper_at,coast.helper_level),-coast.helper_at.y)
	h.pose(_moved,dt,coast.helper_state)
	return true
