extends RefCounted

# Turning on the spot, and a bow (0.56). Hold the right button, or Space, and
# the traveller stops where they stand and turns away from the cursor, as if
# pulling a string back toward it. With a bow in hand a curved line shows
# where the arrow will go. Letting go looses it.
#
# One of these belongs to a traveller's encounter (encounter.gd archery). It
# is told only a direction, how far back the string is pulled and when to let
# go. Online (0.57) the server has the one that counts, and a client sends it
# those three things (shared.gd). The client's own only foresees, so that
# aiming answers at once: it wounds nothing and spends nothing (foreseen).
#
# The one bow there is so far is lent, for practice, by the fletcher in the
# Fighters' Yard (services.gd). The loan is a mark on the traveller. The bow
# is not an item, and neither what is in hand nor in the quiver is saved. It
# never holds its encounter: two things holding each other are never let go of.

const Training = preload("res://training.gd")
const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Wild = preload("res://wild.gd")
const Content = preload("res://content.gd")
const LOAN := "training_bow"  # the fletcher's mark on a traveller (services.gd)

# Prototype tuning (docs/decisions.md). Training draws the bow sooner and
# makes an arrow surer and heavier. It never sends one further.
const NEAREST := 2.5         # metres, the shortest shot
const FARTHEST := 9.0        # some creatures notice from twice as far now (0.77)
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
const BLUNT := .05           # of a blow, from an arrow of the training bow
const PROPER := .5           # and from a bow nobody can have yet
const LATELY := .75          # seconds a shot is told of, to whoever sees it
enum {EARTH,SOLID,WATER,BUTT}     # what stops it
# A training target (world/markers/target.gd): how far to either side of its
# middle an arrow still finds straw, how high that middle is, and how much too
# short a shot may be and still reach it, as with a creature.
const FACE := .5
const HEART := 1.12
const SHORT := .4

var bow := false             # in hand, in place of the sword
var arrows := QUIVER
var force := BLUNT           # what an arrow does, as part of a blow
var foreseen := false        # a client's own: the server decides
var let_go := 0              # times the string was let go, for the server
var aiming := false
var pull := 0.0              # how far off the cursor is, 0 to 1
var drawn := 0.0             # metres the bow would send an arrow by now
var stance := 0.0
var loosed := 0              # shots so far, for whoever draws or sounds them
var latest := {}             # the last shot, while there is still word of it
var flights: Array[Dictionary] = []
var spent: Array[Dictionary] = []
# What could be heard, for whoever plays sounds: ["loose" or "thud", place].
var noises := []

# ------------------------------------------------------------ the bow

func take_up(up: bool):
	if bow!=up:
		bow = up
		lower()

func fill():
	arrows = QUIVER

# What the weapon in hand uses up, for the counter by the satchel (dock.gd): its picture and
# how many are left. Whatever is thrown one day says its own here.
func spare() -> Array:
	return ["arrow",arrows] if bow else []

# Whoever held it has fallen, and with them whatever was in the air.
func drop():
	lower()
	flights.clear()

# How far back the string is, for whoever draws it: below 0 when at rest.
func shown() -> float:
	return reach()/FARTHEST if aiming else -1.0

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
	aim(e,way,roundi(clampf((far-SLACK)/(FULL-SLACK),0,1)*255)/255.0)

# The same, once the cursor is only a part of the whole pull. That is what a
# client sends, in one byte.
func aim(e,way: Vector2,part: float):
	if not aiming:
		return
	pull = clampf(part,0,1)
	if not way.is_zero_approx():
		e.player.facing = -way.normalized()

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
	return nocked() and arrows>0 and e.player.balance>=e.player.shot_cost

func nocked() -> bool:
	return aiming and bow and reach()>=NEAREST

func release(e):
	if not aiming:
		return
	let_go += 1
	if ready(e):
		loosed += 1
		launch(trace(e.motion,e.motion.point,e.player.facing,reach()),loosed)
		if not foreseen:
			arrows -= 1
			e.player.balance -= e.player.shot_cost
	elif foreseen:
		pass                     # the server says why
	elif nocked() and arrows<=0:
		e.log_event(Content.hint("no_arrows"))
	elif nocked():
		e.log_event("Too winded to draw. Let your Balance recover.")
	lower()

# id: this shot's own, whoever loosed it. The view knows its arrow by it.
func launch(shot: Dictionary,id):
	shot.id = id
	shot.gone = 0.0
	flights.append(shot)
	latest = {"number":loosed,"from":shot.from,"way":shot.way,"far":shot.asked,"left":LATELY}
	noise("loose",shot.from)

func noise(what: String,at: Vector2):
	noises.append([what,at])
	if noises.size()>8:
		noises.pop_front()       # nobody is listening

# Whether nothing of it is going on, and a moment more would change nothing.
func idle() -> bool:
	return not bow and not aiming and stance<=0 and latest.is_empty() and flights.is_empty() and spent.is_empty()

# A moment of the bow and of every arrow in the air. who and tick are for the
# server's notes on who struck what. Returns [creature, whole blows] for each
# that lost any health.
func advance(e,dt: float,who:="",tick:=0) -> Array:
	var struck := []
	stance = STANCE if aiming else maxf(0,stance-dt)
	if aiming:
		drawn = minf(asked(),drawn+pace(e.player)*dt)
	if bow:
		e.player.exhausted = aiming and arrows>0 and e.player.balance<e.player.shot_cost
	if latest:
		latest.left -= dt
		if latest.left<=0:
			latest = {}
	for shot in flights.duplicate():
		var from: float = shot.gone
		shot.gone = minf(shot.reach,from+SPEED*dt)
		var met = first_met(e,shot,from,shot.gone)
		# What is elusive lets it by, and it flies on (encounter.gd dodges).
		# Whoever only foresees it leaves that to the server.
		while met and met.definition.get("elusive",0.0)>0 and (foreseen or e.dodges(met)):
			shot.past = shot.get("past",[])+[met]
			met = first_met(e,shot,from,shot.gone)
		if met:
			flights.erase(shot)
			if not foreseen:
				var dealt: int = e.pierce(met,force,who,tick)
				if dealt:
					struck.append([met,dealt])
		elif shot.gone>=shot.reach:
			flights.erase(shot)
			if shot.end==BUTT:
				noise("thud",shot.butt.at)
				if not foreseen:
					e.log_event(verdict(shot))
			if shot.end!=WATER:
				shot.left = LIES
				spent.append(shot)
	for shot in spent.duplicate():
		shot.left -= dt
		if shot.left<=0:
			spent.erase(shot)
	return struck

# How near the middle of a target it came, side to side. Up and down is not
# the archer's doing.
static func verdict(shot: Dictionary) -> String:
	return "Dead centre." if shot.off<.12 else "A good hit." if shot.off<.32 else "The edge of the straw. It still counts."

# ------------------------------------------------------------ its way

# Where an arrow sent that way would go, before any creature is in it. reach
# is where it really stops, short of far when something solid stands there.
static func trace(motion,from: Vector2,way: Vector2,far: float) -> Dictionary:
	var shot := {"from":from,"way":way,"asked":far,"far":far,"reach":far,"end":EARTH,
		"high":motion.height_at(from)+HAND,"low":motion.height_at(from+way*far)}
	# A training target in the way: it comes down into the straw.
	var butt := first_butt(motion,shot)
	if butt:
		far = butt.along
		shot.butt = butt.target
		shot.off = butt.off
		shot.end = BUTT
		shot.far = far
		shot.reach = far
		shot.low = motion.height_at(butt.target.at)+HEART
	var d := STEP
	while d<far-(.35 if butt else 0.0):
		var p := from+way*d
		if solid(motion,p) or motion.height_at(p)>height(shot,d)+.05:
			shot.reach = d
			shot.end = SOLID
			return shot
		d += STEP
	if butt:
		pass
	elif solid(motion,from+way*far):
		shot.end = SOLID
	elif motion.storey==0 and motion.map.kind_at(from+way*far)==Ground.WATER:
		shot.end = WATER
	return shot

# The first training target it would reach: {target, along, off to the side}.
static func first_butt(motion,shot: Dictionary) -> Dictionary:
	var found := {}
	if motion.storey!=0:
		return found
	for target in motion.map.targets:
		var there: Vector2 = target.at-shot.from
		var along: float = there.dot(shot.way)
		var off: float = absf(there.cross(shot.way))
		if off<=FACE and along>STEP and along<=shot.far+SHORT and (found.is_empty() or along<found.along):
			found = {"target":target,"along":along,"off":off}
	return found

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
		if s.health<=0 or s.asleep or (s.pose and Wild.out_of_reach(s)) or s in shot.get("past",[]):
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
	if shot.met and shot.met.definition.get("elusive",0.0)>0:
		shot.met = null          # as with a light that is somebody (wisp.gd)
	return shot

# And where it would go once drawn as far as the cursor asks.
func hoped(e) -> Dictionary:
	return trace(e.motion,e.motion.point,e.player.facing,maxf(STEP,asked()))
