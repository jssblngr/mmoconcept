extends "res://making/work.gd"

# One ash: chopped down, and split (docs/crafting/felling.md).
#
# E and they chop, by themselves, until it falls or they walk away. It falls
# away from whoever cut it, turned aside if something stands there, and hurts
# nobody. E again splits the log. There is nothing to aim and nothing to spoil:
# wood is what other crafts are made of, and people will want a lot of it.
#
# Angles are of the ground, 0 east and counted toward north. Depths are shares
# of the trunk's radius, so 1 is the heart.

const STANDING := 0
const FALLING := 1
const LYING := 2
const SPLIT := 3             # the billets lie there
const GROWING := 4

const RING := 24             # places round the trunk a cut is kept for
const STEP := TAU/RING
const TALL := 9.0            # metres to the top
const TRUNK := 5.6           # of it a log
const BUTT := .9             # the log lies this far from the middle of the stump
const GIRTH := .40
const STANCE := 1.05         # feet from the middle of the trunk
const BESIDE := 1.0          # feet from the middle of a log
const CROWN := 1.3           # half the width a falling tree needs between others
const ROOM := 4              # people at one tree
const ELBOW := deg_to_rad(60)    # between two of them

var state := STANDING
var clock := 0.0             # seconds in this state
var since := 0.0             # seconds since it came down
var age := 0.0               # seconds this tree has been watched, for its sway
var look := 0                # 0 to 255: its shape and its grain, the same for all who see it
var lean := Vector2.ZERO     # how the top hangs over, metres. Only for looks
var deep := PackedFloat32Array()
var cut_through := 0.0       # 1 and it goes
var notch := Vector2.ZERO    # the side it was cut from
var last := NAN              # where the last blow went in
var blows := 0
var doing := {}              # who -> what their hands and feet are doing

var way := Vector2.RIGHT     # the way it falls or lies
var angle := 0.0             # 0 upright, PI/2 down
var speed := 0.0
var crashes := 0
var flip := false            # the split runs from the top down
var along := 0.0             # how far it has run, 0 to 1

func ready():
	grow_new()

func grow_new():
	set_state(STANDING)
	since = 0
	look = rng.randi()%256
	lean = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.1,.5)
	deep.resize(RING)
	deep.fill(0)
	cut_through = 0
	notch = Vector2.ZERO
	last = NAN
	angle = 0
	speed = 0
	along = 0

func set_state(to: int):
	state = to
	clock = 0
	doing.clear()

# ---------------------------------------------------------------- the seam

func log_from() -> Vector2:
	return at+way*BUTT

func log_to() -> Vector2:
	return at+way*TRUNK

func away(point: Vector2) -> float:
	if state==LYING:
		return minf(point.distance_to(at),point.distance_to(Geometry2D.get_closest_point_to_segment(point,log_from(),log_to())))
	return point.distance_to(at)

func offer(_hand) -> String:
	match state:
		STANDING: return "Chop down this ash"
		LYING: return "Split this log"
	return ""

func refuses(_hand) -> String:
	if state!=STANDING and state!=LYING:
		return "Not just now."
	if hands.size()>=(2 if state==LYING else ROOM):
		return "There is no room for another."
	return ""

func join(hand):
	if state==STANDING:
		doing[hand.who] = {"cool":.3,"wind":0.0,"home":elbow_room((hand.point-at).angle()),"sway":0.0,"side":1.0}
	elif state==LYING:
		if along<=0:
			flip = hand.point.distance_to(log_to())<hand.point.distance_to(log_from())
		doing[hand.who] = {"side":1.0 if way.cross(hand.point-at)>=0 else -1.0}
		# Whoever comes walking up is not walking off: they stand first.
		hand.rested = false

func part(hand,_why: String):
	doing.erase(hand.who)

func keeps(hand) -> bool:
	return doing.has(hand.who)

# The nearest place round the trunk where they don't stand on a friend's feet.
func elbow_room(theta: float) -> float:
	for i in RING:
		var spot := theta+STEP*ceili(i*.5)*(1 if i%2 else -1)
		if doing.values().all(func(d): return absf(angle_difference(d.home,spot))>=ELBOW):
			return spot
	return theta

func step(dt: float,at_it: Array,air: Dictionary):
	clock += dt
	age += dt
	if state!=STANDING:
		since += dt
	for hand in at_it:
		hand.tow = Vector2.ZERO
	match state:
		STANDING: chop(dt,at_it,air)
		FALLING: fall(dt)
		LYING: split(dt,at_it)
		SPLIT:
			if clock>tuning.billets:
				set_state(GROWING)
		GROWING:
			if since>=tuning.regrow:
				grow_new()

func wake(seconds: float):
	if state==STANDING:
		if seconds>tuning.regrow:
			grow_new()
		return
	since += seconds
	if since>=tuning.regrow:
		grow_new()
	elif seconds>tuning.lies and state!=GROWING:
		set_state(GROWING)

# ---------------------------------------------------------------- the axe

func chop(dt: float,at_it: Array,air: Dictionary):
	for hand in at_it:
		var d = doing.get(hand.who)
		if d==null:
			continue
		var there := feet(hand,d)
		d.cool -= dt
		if d.wind>0:
			d.wind -= dt
			if d.wind<=0:
				blow(d,(hand.point-at).angle())
		elif there and d.cool<=0 and not doing.values().any(func(o): return o.wind>0) and hand.spend(tuning.effort):
			# By turns, never two at once.
			d.wind = tuning.windup
			d.cool = tuning.rhythm
	if cut_through>=1:
		topple(at_it,air)

# Their feet find the place by themselves, a little to one side for every blow.
# True once they stand there.
func feet(hand,d: Dictionary) -> bool:
	var out: Vector2 = hand.point-at
	if out.length()<.01:
		out = Vector2.from_angle(d.home)
	var off := angle_difference(out.angle(),d.home+d.sway)
	var far := out.length()-STANCE
	hand.tow = out.normalized().rotated(PI*.5)*clampf(off*5.0,-1.6,1.6)-out.normalized()*clampf(far*5.0,-2.0,2.5)
	hand.turn(-out)
	return absf(off)<deg_to_rad(12) and absf(far)<.3

func blow(d: Dictionary,theta: float):
	blows += 1
	cut_through = minf(1.0,cut_through+1.0/tuning.blows)
	notch += Vector2.from_angle(theta)
	last = theta
	cut(theta,lerpf(.1,.85,cut_through))
	d.side = -d.side
	d.sway = d.side*deg_to_rad(rng.randf_range(8,20))

# A cut is flat, as an axe leaves it: the rest of the trunk stands behind a
# straight line across it.
func cut(theta: float,to: float):
	for i in RING:
		var beside := absf(angle_difference(theta,i*STEP))
		if beside<deg_to_rad(80):
			deep[i] = clampf(maxf(deep[i],1.0-(1.0-to)/cos(beside)),0,1)

# 1 it ticks, 2 it creaks, 3 the crown shivers.
func alarm() -> int:
	return 3 if cut_through>.86 else 2 if cut_through>.65 else 1 if cut_through>.4 else 0

# ---------------------------------------------------------------- the fall

func topple(at_it: Array,air: Dictionary):
	way = open_way(-notch if notch.length()>.5 else -Vector2.from_angle(last))
	angle = .05
	speed = 0.0
	set_state(FALLING)
	for hand in air.near.call(at,TALL+3):
		hand.say("Timber!")
	for hand in at_it:
		hand.done()

# This way, or the nearest to it with nothing standing in it.
func open_way(first: Vector2) -> Vector2:
	first = first.normalized()
	for i in RING*2:
		var turned := first.rotated(STEP*.5*ceili(i*.5)*(1 if i%2 else -1))
		if clear(turned):
			return turned
	return first

func clear(toward: Vector2) -> bool:
	for w in works.values():
		if w==self or w.kind!=kind or w.state!=STANDING:
			continue
		var to: Vector2 = w.at-at
		if to.dot(toward)>0 and to.dot(toward)<TALL and absf(to.cross(toward))<CROWN:
			return false
	for i in 16:
		if not motion.clear_spot(at+toward*(1.5+i*.5),0):
			return false
	return true

func fall(dt: float):
	# Slowly at first, while the last of the wood lets go.
	speed += tuning.weight*sin(angle)*lerpf(.25,1.0,smoothstep(0.0,1.6,clock))*dt
	angle += speed*dt
	if angle>=PI*.5:
		angle = PI*.5
		crashes += 1
		since = 0.0
		along = 0.0
		set_state(LYING)

# ---------------------------------------------------------------- splitting

# The grain across the log at x, 0 the end the split starts from to 1. From the
# tree's look alone. The split follows it.
static func grain(look_: int,x: float) -> float:
	var wide := .10+.38*fposmod(look_*.6180,1.0)
	var phase := TAU*fposmod(look_*.3719,1.0)
	var waves := .55+.65*fposmod(look_*.7549,1.0)
	return wide*(sin(TAU*waves*x+phase)-sin(phase)*(1-x)*(1-x))

func split_at(x: float) -> Vector2:
	return log_to().lerp(log_from(),x) if flip else log_from().lerp(log_to(),x)

func split(dt: float,at_it: Array):
	if at_it.is_empty():
		if clock>tuning.lies:
			set_state(GROWING)
		return
	var here := split_at(along)
	var there := false
	for hand in at_it:
		var d: Dictionary = doing[hand.who]
		var spot: Vector2 = here+way.rotated(PI*.5)*BESIDE*d.side
		hand.tow = ((spot-hand.point)*3.0).limit_length(2.8)
		hand.turn(here-hand.point)
		there = there or hand.point.distance_to(spot)<1.2
	# Somebody who can't get there gets it done all the same.
	if there or clock>3.0:
		along += dt/tuning.split*at_it.size()
	if along<1:
		return
	along = 1.0
	set_state(SPLIT)
	for hand in at_it:
		hand.say("Two good billets of ash.")
		hand.done()

# ---------------------------------------------------------------- what is told

func solids() -> Array:
	var out := [Vector3(at.x,at.y,GIRTH-.04+BODY)]
	for rock in tuning.get("rocks",[]):
		out.append(Vector3(rock[0],rock[1],rock[2]+BODY))
	# In time to be solid when it lies there, and not while it is overhead.
	if state==LYING or state==FALLING and angle>.42:
		out.append_array(row(log_from(),log_to(),.32))
	return out

# Six depths to a number, five bits each.
static func pack(values: PackedFloat32Array) -> Array:
	var out := []
	for i in range(0,RING,6):
		var n := 0
		for k in 6:
			n |= clampi(roundi(values[i+k]*31),0,31)<<(k*5)
		out.append(n)
	return out

static func unpack(numbers: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for n in numbers:
		for k in 6:
			out.append(((n>>(k*5))&31)/31.0)
	return out

static func turn_byte(theta: float) -> int:
	return -1 if is_nan(theta) else posmod(roundi(theta/TAU*256),256)

func shown() -> Array:
	if state==STANDING:
		return [state,look,lean]+pack(deep)+[blows,turn_byte(last),alarm()]
	return [state,look,way,angle,along,crashes,int(flip),clampi(int(100*since/tuning.regrow),0,100)]

func pose(hand) -> Array:
	var d = doing.get(hand.who)
	if d==null:
		return []
	if state==LYING:
		return ["maul",.35+.25*absf(sin(age*3.0)),.75]
	if d.wind>0:
		var up: float = clampf(d.wind/tuning.windup*1.6,0,1)
		return ["axe",lerpf(.35,1.0,up),lerpf(1.0,.1,up)]
	var ready_: float = clampf(1.0-d.cool/tuning.rhythm,0,1)
	return ["axe",lerpf(.3,.85,ready_),lerpf(.95,.35,ready_)]

static func problems(tuning_: Dictionary) -> Array:
	for key in ["blows","rhythm","windup","effort","weight","split","billets","lies","regrow"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			return ['tuning "%s" should be a number.' % key]
	for rock in tuning_.get("rocks",[]):
		if not rock is Array or rock.size()!=3:
			return ['every one of "rocks" should be [east, north, radius].']
	return []
