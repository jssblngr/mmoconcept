extends RefCounted

# How a canoe goes over a lake. Only sums: nothing here draws, sounds or saves, and it
# asks nothing but the map, so a server could run it as it runs walking (motion.gd).
#
# THE FEEL. These are the numbers to change. Save, and press F5.
# The creator, after paddling it: "the canoe glide was perfect". Leave them unless asked.
const TOP := 4.0          # metres a second, paddling straight ahead with all you have
const GATHER := 2.6       # seconds to gather way. More is heavier.
const GLIDE := 7.0        # seconds it glides on after you let go. More is longer.
const TURN := 42.0        # degrees a second it turns, under way. Less is a wider arc.
const KEEL := .8          # seconds it slides sideways out of a turn. More is more like ice.
const STROKE := 1.5       # seconds from one stroke of the paddle to the next

# The rest matters less.
const PIVOT := .55        # how much of TURN is left when it hardly moves
const SWING := .45        # seconds until it answers the paddle
const HOLD := 1.1         # seconds to stop with the paddle held still in the water
const BACKS := 1.1        # metres a second backwards, off a shore
const LENGTH := 4.4       # metres
const RIBS := [1.95,-1.95,1.0,-1.0,0.0]   # where along it is asked what is in the way
const HULL := .6          # metres kept from the middle of a shore's edge
const BRACES := 2.6       # metres before a shore, where it begins to slow
const RUNS := Vector2(.07,.17)   # how fast water runs, m/s, where it begins to turn you back

const Motion = preload("res://motion.gd")
const Ground = preload("res://world/ground.gd")

var at := Vector2.ZERO       # east and north
var velocity := Vector2.ZERO
var heading := 0.0           # radians, from east toward north, as an angle on the map
var spin := 0.0              # radians a second
var stroke := 0.0            # 0 to 1: the blade goes in at IN and comes out at OUT
var side := 1                # which side it goes in on: 1 right, -1 left
var next_side := -1
var paddling := false
var holding := false         # the paddle held still, to stop
var turned_back := 0.0       # 0 to 1: how firmly running water turns it back
const IN := .10
const OUT := .55
const CROSS := .62           # from here on the paddle goes to its next side

func ahead() -> Vector2:
	return Vector2.from_angle(heading)

func right() -> Vector2:
	return ahead().orthogonal()*-1.0

# want points where to go, as a heading on foot does (motion.gd steer), 0 to 1 long.
func step(motion: Motion,want: Vector2,active: bool,dt: float):
	var speed := velocity.dot(ahead())
	var aside := velocity.dot(right())
	var flow := current(at)
	turned_back = smoothstep(RUNS.x,RUNS.y,flow.length())
	var faster := flow.normalized()
	paddling = active and want.length()>.08
	holding = active and not paddling
	var to_turn := 0.0
	var room := look_ahead(motion,1.0 if speed>-.35 else -1.0)
	if paddling:
		var aim := want.normalized()
		var out := aim.dot(faster)
		if turned_back>0 and out>0:
			aim -= faster*out*2.0*turned_back
		to_turn = angle_difference(heading,aim.angle()) if aim.length()>.05 else 0.0
	stroke_on(to_turn,want.length(),dt)
	var goal := 0.0
	if paddling:
		# Turning hard, most of the strength goes into the turn.
		var wanted := TOP*minf(want.length(),1.0)*lerpf(.35,1.0,maxf(cos(to_turn),0.0))
		if absf(to_turn)>.5 and speed<1.0 and nosed_in(motion):
			# The bow is against the shore: back off first, turning.
			speed = move_toward(speed,-BACKS,BACKS*dt)
		elif speed<wanted:
			var pull := .5+.5*(1.0/(OUT-IN) if stroke>=IN and stroke<OUT else 0.0)
			speed += (wanted-speed)*minf(dt/GATHER*pull,1.0)
		else:
			speed *= exp(-dt/GLIDE)
		goal = clampf(to_turn*2.0,-1.0,1.0)*deg_to_rad(TURN)*lerpf(PIVOT,1.0,clampf(speed/2.0,0.0,1.0))
	else:
		speed *= exp(-dt/(HOLD if holding else GLIDE))
		speed = move_toward(speed,0.0,.05*dt)
	spin = lerpf(spin,goal,1.0-exp(-dt/(SWING if paddling else SWING*2.0)))
	aside *= exp(-dt/KEEL)
	speed = brace(speed,room,dt)
	velocity = ahead()*speed+right()*aside
	if turned_back>0:
		var may := lerpf(TOP,-.4,turned_back)
		var goes := velocity.dot(faster)
		if goes>may:
			velocity -= faster*minf(goes-may,2.5*dt)
	go(motion,dt)

# One stroke on this side and one on that. In a turn all of them are on the outside.
func stroke_on(to_turn: float,strength: float,dt: float):
	if not paddling and stroke<=0:
		return
	var before := stroke
	stroke += dt/STROKE*(lerpf(.75,1.0,minf(strength,1.0)) if paddling else 1.0)
	if before<CROSS and stroke>=CROSS:
		next_side = -side if absf(to_turn)<.3 else 1 if to_turn>0 else -1
	if stroke>=1:
		stroke = stroke-1 if paddling else 0.0
		side = next_side

# Metres of water before the bow, or behind the stern, as far as it matters.
func look_ahead(motion: Motion,which: float) -> float:
	var way := ahead()*which
	var end := at+way*float(RIBS[0])
	var room := 0.0
	while room<BRACES:
		var p := end+way*(room+.4)
		if not bears(motion,p) or shove(motion,p)!=Vector2.ZERO:
			break
		room += .4
	return room

func nosed_in(motion: Motion) -> bool:
	return look_ahead(motion,1.0)<1.2 and look_ahead(motion,-1.0)>.3

# Slower before it touches: whoever paddles sees the shore as well.
func brace(speed: float,room: float,dt: float) -> float:
	if absf(speed)<.35 or room>=BRACES:
		return speed
	var may := .35+1.4*room
	return speed if absf(speed)<=may else signf(speed)*maxf(may,absf(speed)-6.0*dt)

func go(motion: Motion,dt: float):
	var to := at+velocity*dt
	var turned := heading+spin*dt
	var pushed := Vector2.ZERO
	for turn in 4:
		var met := false
		for rib: float in RIBS:
			var arm := Vector2.from_angle(turned)*rib
			var by := shove(motion,to+arm)
			if by==Vector2.ZERO:
				continue
			met = true
			to += by*.7
			pushed += by
			turned += arm.cross(by)/(arm.length_squared()+1.0)*.6
		if not met:
			break
	if pushed!=Vector2.ZERO:
		# Along a shore it slides. What went into it is gone.
		var off := pushed.normalized()
		velocity += off*maxf(-velocity.dot(off),0.0)
		spin *= .9
	if fits(motion,to,turned):
		at = to
		heading = turned
	elif fits(motion,to,heading):
		at = to
		spin *= .5
	else:
		velocity *= .8
		spin *= .8
		if fits(motion,at,turned):
			heading = turned
	heading = wrapf(heading,-PI,PI)

# How far shores, piles and rocks push somebody at p away.
static func shove(motion: Motion,p: Vector2) -> Vector2:
	motion.ensure_at(p)
	var cell := motion.cell_at(p)
	var out := p
	for s: AABB in motion.lines.get(cell,[]):
		var r := s.position.z if s.size.z==0.0 else minf(s.position.z,HULL)
		var on := Geometry2D.get_closest_point_to_segment(out,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y))
		var off := out-on
		if off.length_squared()>=r*r or off==Vector2.ZERO:
			continue
		var way := off.normalized()
		if s.size.z!=0.0 and motion.map.kind_at(on+way*1.2)!=Ground.WATER and motion.map.kind_at(on-way*1.2)==Ground.WATER:
			way = -way           # on the wrong side of the shore's edge: out to the lake
		out = on+way*r
	for o: Vector3 in motion.props.get(cell,[]):
		var off := out-Vector2(o.x,o.y)
		if off.length_squared()<o.z*o.z and off!=Vector2.ZERO:
			out += off.normalized()*(o.z-off.length())
	return out-p

# Still, open water: no river, no sea, no ice, and not beyond the edge of the land.
static func bears(motion: Motion,p: Vector2) -> bool:
	return motion.map.covers(p) and motion.map.kind_at(p)==Ground.WATER and Motion.still(p) and not motion.frozen(p) and not Ground.under(p)

static func fits(motion: Motion,p: Vector2,turned: float) -> bool:
	var arm := Vector2.from_angle(turned)*float(RIBS[0])
	return bears(motion,p) and bears(motion,p+arm) and bears(motion,p-arm) and bears(motion,p+arm*.5) and bears(motion,p-arm*.5)

# Lying free, with nothing that pushes.
static func lies_free(motion: Motion,p: Vector2,turned: float) -> bool:
	return fits(motion,p,turned) and RIBS.all(func(rib): return shove(motion,p+Vector2.from_angle(turned)*rib)==Vector2.ZERO)

# How fast the water runs about here, as long as that and pointing to where it runs
# faster. The chart knows only a few speeds, so it is asked all round.
static func current(p: Vector2) -> Vector2:
	var way := Vector2.ZERO
	var sum := 0.0
	for i in 8:
		var out := Vector2.from_angle(i*TAU/8)
		var w := Ground.water_here(p+out*12.0)
		var runs := Vector2(w.x,w.y).length()
		way += out*runs
		sum += runs
	return way.normalized()*sum/8.0
