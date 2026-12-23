extends RefCounted

# Turning on the spot, and a bow (0.56 trial, solo play only). Hold the right
# button, or Space, and the traveller stops where they stand and turns away
# from the cursor, as if pulling a string back toward it. With a bow in hand a
# curved line shows where the arrow will go. Letting go looses it.
#
# One of these belongs to a traveller's encounter (encounter.gd archery) and
# nothing on the server makes one, so online play and seeded replays are as
# they were. The bow and its arrows are not items yet and are never saved. It
# is told only a direction, how far back the string is pulled and when to let
# go, which is what a client would send. It never holds its encounter: two
# things holding each other are never let go of.

const Training = preload("res://training.gd")
const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Wild = preload("res://wild.gd")

# Prototype tuning (docs/decisions.md). Training draws the bow sooner and
# makes an arrow surer and heavier. It never sends one further.
const NEAREST := 2.5         # metres, the shortest shot
const FARTHEST := 9.0        # about what a creature of open country notices from
const DRAW := 1.5            # seconds for the whole of it, before any training
const STANCE := 6.0          # seconds after aiming that the view stays level
const SPEED := 22.0          # metres a second
const QUIVER := 20
const WIDTH := .22           # how near a creature's side counts as meeting it
const SMALLEST := .3         # and no creature is a smaller mark than this
const SLACK := .03           # cursor to traveller, in heights of the screen:
const FULL := .38            # nothing nearer than this, everything beyond that
const HAND := 1.25           # metres above the ground an arrow leaves from
const ARCH := .13            # how high it climbs, by how far it goes
const STEP := .25            # how finely its way is looked over
const LIES := 20.0           # seconds a spent arrow is seen
enum {EARTH,SOLID,WATER}     # what stops it

var bow := false             # in hand, in place of the sword
var arrows := QUIVER
var toward := false          # the trial's other way: shoot at the cursor
var aiming := false
var pull := 0.0              # how far off the cursor is, 0 to 1
var drawn := 0.0             # metres the bow would send an arrow by now
var stance := 0.0
var loosed := 0              # shots so far, for whoever draws or sounds them
var flights: Array[Dictionary] = []
var spent: Array[Dictionary] = []

# ------------------------------------------------------------ the bow

func take_up(up: bool):
	bow = up
	arrows = QUIVER
	lower()

func begin(e):
	if aiming or e.player.health<=0:
		return
	aiming = true
	pull = 0.0
	drawn = 0.0
	e.motion.velocity = Vector2.ZERO

func lower():
	aiming = false
	pull = 0.0
	drawn = 0.0

# way: from the traveller toward the cursor over the ground. far: how far off
# it is from them on the screen, in heights of the screen, so that zoom changes
# nothing. Where the button went down never matters, only where the cursor is.
func point(e,way: Vector2,far: float):
	if not aiming:
		return
	pull = clampf((far-SLACK)/(FULL-SLACK),0,1)
	if not way.is_zero_approx():
		e.player.facing = (way if toward else -way).normalized()

# How far a shot is asked to go. The bow is drawn toward that, so a long shot
# takes longer than a short one, and asking for more takes more drawing.
func asked() -> float:
	return lerpf(NEAREST,FARTHEST,pull) if pull>0 else 0.0

# Metres of it a second. Aim quickens it (training.gd apply).
static func pace(player) -> float:
	return FARTHEST*(1.0+player.quick)/DRAW

func reach() -> float:
	return minf(asked(),drawn)

# Whether letting go now would send an arrow. Back at the traveller, the
# cursor takes the pull off the string and nothing flies.
func ready(e) -> bool:
	return nocked() and arrows>0 and e.player.balance>=e.player.swing_cost

func nocked() -> bool:
	return aiming and bow and reach()>=NEAREST

func release(e):
	if not aiming:
		return
	if ready(e):
		arrows -= 1
		loosed += 1
		e.player.balance -= e.player.swing_cost
		var shot := trace(e.motion,e.motion.point,e.player.facing,reach())
		shot.id = loosed
		shot.gone = 0.0
		flights.append(shot)
	elif nocked() and arrows<=0:
		e.log_event("You are out of arrows. Press Q twice for more.")
	elif nocked():
		e.log_event("Too winded to draw. Let your Balance recover.")
	lower()

func advance(e,dt: float):
	stance = STANCE if aiming else maxf(0,stance-dt)
	if aiming:
		drawn = minf(asked(),drawn+pace(e.player)*dt)
	if bow:
		e.player.exhausted = aiming and arrows>0 and e.player.balance<e.player.swing_cost
	for shot in flights.duplicate():
		var from: float = shot.gone
		shot.gone = minf(shot.reach,from+SPEED*dt)
		var met = first_met(e,shot,from,shot.gone)
		if met:
			flights.erase(shot)
			e.pierce(met)
		elif shot.gone>=shot.reach:
			flights.erase(shot)
			if shot.end!=WATER:
				shot.left = LIES
				spent.append(shot)
	for shot in spent.duplicate():
		shot.left -= dt
		if shot.left<=0:
			spent.erase(shot)

# ------------------------------------------------------------ its way

# Where an arrow sent that way would go, before any creature is in it. reach
# is where it really stops, short of far when something solid stands there.
static func trace(motion,from: Vector2,way: Vector2,far: float) -> Dictionary:
	var shot := {"from":from,"way":way,"far":far,"reach":far,"end":EARTH,
		"high":motion.height_at(from)+HAND,"low":motion.height_at(from+way*far)}
	var d := STEP
	while d<far:
		var p := from+way*d
		if solid(motion,p) or motion.height_at(p)>height(shot,d)+.05:
			shot.reach = d
			shot.end = SOLID
			return shot
		d += STEP
	if solid(motion,from+way*far):
		shot.end = SOLID
	elif motion.storey==0 and motion.map.kind_at(from+way*far)==Ground.WATER:
		shot.end = WATER
	return shot

# How high it is that far along: up a little and down again.
static func height(shot: Dictionary,d: float) -> float:
	var t: float = d/shot.far
	return lerpf(shot.high,shot.low,t)+4.0*ARCH*shot.far*t*(1.0-t)

static func place(shot: Dictionary,d: float) -> Vector3:
	var p: Vector2 = shot.from+shot.way*d
	return Vector3(p.x,height(shot,d),-p.y)

# Walls, trees and whatever else stands there stop an arrow. Water does not,
# and neither do the residents, who are never in danger. The map's circles
# and lines are drawn out by a traveller's own breadth (world/map.gd BODY).
static func solid(motion,p: Vector2) -> bool:
	motion.ensure_at(p)
	var plan = motion.map.building_at(p)
	if plan:
		if not plan.clear(p,motion.storey):
			return true
	elif motion.storey!=0:
		return true
	for wall: Rect2 in motion.walls:
		if wall.has_point(p):
			return true
	var cell: Vector2i = motion.cell_at(p)
	for things in [motion.props,motion.made]:
		for o: Vector3 in things.get(cell,[]):
			if p.distance_to(Vector2(o.x,o.y))<o.z-Map.BODY:
				return true
	for s: AABB in motion.lines.get(cell,[]):
		if s.size.z!=Map.PROP:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y))
		if p.distance_to(q)<maxf(.1,s.position.z-Map.BODY):
			return true
	return false

# The creature it would come to first between here and there on its way.
static func first_met(e,shot: Dictionary,from: float,to: float):
	if e.motion.storey!=0:
		return null
	var best := INF
	var found = null
	for s in e.roster.list:
		if s.health<=0 or s.asleep or (s.pose and Wild.out_of_reach(s)):
			continue
		var there: Vector2 = s.point-shot.from
		var d := clampf(there.dot(shot.way),from,to)
		if d<best and there.distance_to(shot.way*d)<=maxf(SMALLEST,s.definition.radius)+WIDTH:
			best = d
			found = s
	return found

# What the line on the ground shows: where it would go if let go of now.
func sight(e) -> Dictionary:
	var shot := trace(e.motion,e.motion.point,e.player.facing,maxf(STEP,reach()))
	shot.met = first_met(e,shot,0.0,shot.reach)
	return shot

# And where it would go once drawn as far as the cursor asks.
func hoped(e) -> Dictionary:
	return trace(e.motion,e.motion.point,e.player.facing,maxf(STEP,asked()))
