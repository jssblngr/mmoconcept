extends RefCounted

# What a lucid does (lucid.gd): walk with whoever dreams them, fight what fights
# them, and mend. It steers them as a player would, with a way and a press, and has
# no other means. It knows nothing that a player standing there wouldn't.
#
# They never begin a fight. They join one when something is after whoever they are
# with, or once that one has struck it.
#
# Whoever dreams them can tell them otherwise (order): "free" is all of this, "close"
# is right behind and no blow struck, and "wait" is to stay where they are and only see
# to what reaches them there. And for a short while that one can steer them (led).

const Care = preload("res://care.gd")
const Scent = preload("res://world/scent.gd")
const Ground = preload("res://world/ground.gd")
const DT := 1.0/60
const LEASH := 14.0          # how far from their friend they will fight
const COMPANY := 12.0        # and how far off anybody else is still one of them
const CLOSE := 2.3           # they stand still again this near,
const FAR := 4.0             # and follow from here on
const CRUMB := 1.0           # between two places of the way they follow
const CRUMBS := 40
const LEAP := 5.0            # further than this in one tick nobody walks
const BEHIND := 8.0          # this far behind for so long, and they are simply there again,
const LATE := 5.0
const APART := 2.5           # or on another floor
const LOOKS := 10            # ticks between two looks round for something to do
const MENDS := .9            # they mend whoever has less of their Health than this
# Out of Spirit they go on with their own Health for somebody below this, as long as
# they have this much themselves: in a fight, and after it.
const FOR := [.45,.6]
const WHILE := [.35,.6]

const HOLD := 2.4            # who waits sees to nothing further from their place than this
const NIGH := 5.0            # and who stays close to nobody further from their friend
const HEEL := [1.4,2.2]      # CLOSE and FAR for whoever stays close
const PATH := 120            # crumbs, while they have yet to walk the way
const HOMEWARD := 15.0       # seconds they may take over it, as long as they get on

var order := "free"
var post := Vector2.INF      # where they wait
var led := 0.0               # seconds they are still steered by their friend
var was := 0.0               # the Health that one had a tick ago
var homeward := 0.0          # seconds left to come back on foot from where they were sent
var nearest := INF           # how near they have come meanwhile
var gets_on := false         # they have passed another place of the way

var trail := []              # where their friend has walked: [place, storey]
var target = null            # the creature they are at
var patient := ""            # whom they mend
var walking := false
var lost := false            # their friend is suddenly somewhere else
var late := 0.0
var apart := 0.0
var before := Vector2.INF
var held := 0
var aside := 0
var side := 1

func forget():
	trail.clear()
	lost = false
	late = 0.0
	apart = 0.0
	homeward = 0.0
	held = 0
	aside = 0
	before = Vector2.INF

func think(world,l,g):
	var m = l.fight.motion
	l.received = world.tick
	m.passes = g.fight.motion.passes      # barred ways open for them as for their friend
	tread(g)
	if led>0:
		follow_hand(world,l,g)
		return
	if order=="wait" and (lost or m.point.distance_to(g.fight.motion.point)>world.lucids.DATA.waits):
		order = "free"
		world.lucids.stirred[g.who] = true
		g.fight.log_event(world.lucids.line("behind",l.dream.who))
	if order!="wait" and strayed(l,g):
		world.untended(l)
		world.lucids.appear(l,g)
	if (world.tick+l.number)%LOOKS==0:
		look(world,l,g)
	if target and (target.health<=0 or not target.alert and not target.efforts.has(g.who)):
		target = null
	var way := Vector2.ZERO
	if l.fight.care.equipped(l.book):
		way = mend(world,l,g)
	elif target:
		way = fight(l,g)
	var p = l.fight.player
	var rests: bool = p.health<p.vitality and not target and g.safe()
	if way==Vector2.ZERO and not patient and (not target or l.book.has_ember()):
		way = idle(l,g,rests)
	l.direction = way.limit_length()
	l.active = way!=Vector2.ZERO
	l.tending = rests and not l.active and l.safe()

# With nothing to see to.
func idle(l,g,rests: bool) -> Vector2:
	var at: Vector2 = l.fight.motion.point
	if order=="wait":
		return heading(l,post) if at.distance_to(post)>.5 else Vector2.ZERO
	if rests:
		# While their friend stands at a font, they see to their own wounds in it.
		return Vector2.ZERO if l.safe() else heading(l,l.fight.motion.map.near_font(at))
	return follow(l,g)

# ------------------------------------------------------------ being told

func tell(l,what: String):
	order = what
	post = l.fight.motion.point
	target = null
	patient = ""
	walking = false
	late = 0.0
	apart = 0.0
	homeward = HOMEWARD
	nearest = INF

# No blow of theirs falls.
func holds_back() -> bool:
	return order=="close" and led<=0

func lead(g,time: float):
	led = time
	was = g.fight.player.health
	target = null
	patient = ""

# They walk by themselves again, from where they are.
func release(world,l,g,why:=""):
	if led<=0:
		return
	led = 0.0
	l.dream.again = world.tick+int(world.lucids.DATA.lead_rest*60)
	l.fight.care.release()
	tell(l,order)
	world.lucids.stirred[g.who] = true
	if why:
		g.fight.log_event(world.lucids.line(why,l.dream.who))

# They go where their friend steers them, who stands with closed eyes meanwhile. A blow
# opens those, and so does whatever that one does with their own hands (world.gd action).
func follow_hand(world,l,g):
	led = maxf(0.001,led-DT)
	var p = g.fight.player
	var hurt: bool = p.health<was
	was = p.health
	if hurt or p.health<=0 or g.light:
		return release(world,l,g,"start")
	if led<=.001 or not world.lucids.in_reach(l,g) or world.making.busy(g.who):
		return release(world,l,g,"opens")
	retrace(l)
	var way := Vector2.ZERO
	if g.leads and world.tick-g.received<=20:
		way = g.leads[0]
	# Along the edge of how far they can go, and not beyond it.
	var from: Vector2 = g.fight.motion.point
	var out: Vector2 = from.direction_to(l.fight.motion.point)
	if l.fight.motion.point.distance_to(from)>world.lucids.DATA.reach-.5 and way.dot(out)>0:
		way -= out*way.dot(out)
	l.direction = way.limit_length()
	l.active = g.leads and g.leads[1] and way!=Vector2.ZERO
	l.tending = false

# The way back to their friend's footsteps, without its loops.
func retrace(l):
	var at: Vector2 = l.fight.motion.point
	var storey: int = l.fight.motion.storey
	if trail and trail[0][0].distance_squared_to(at)<CRUMB*CRUMB:
		return
	for i in range(trail.size()-1,-1,-1):
		if trail[i][1]==storey and trail[i][0].distance_squared_to(at)<1.7:
			trail = trail.slice(i)
			return
	trail.push_front([at,storey])
	if trail.size()>PATH:
		trail.pop_front()

# ------------------------------------------------------------ walking

# Where their friend walks, so that they come round every corner they did.
func tread(g):
	var at: Vector2 = g.fight.motion.point
	if trail and trail[-1][0].distance_squared_to(at)>LEAP*LEAP:
		# Through a doorway of the hive, where one comes out somewhere else (map.gd
		# seams), they go by a place just past it. Anything else can't be walked.
		var from: Vector2 = trail[-1][0]
		var doors: Array = g.fight.motion.map.seams.filter(func(s): return s.at.distance_to(from)<4 and (s.at+s.shift).distance_to(at)<4)
		if doors:
			trail.append([doors[0].at+doors[0]["in"]*1.2,g.fight.motion.storey])
		else:
			trail.clear()
			lost = true
	if trail.is_empty() or trail[-1][0].distance_squared_to(at)>=CRUMB*CRUMB:
		trail.append([at,g.fight.motion.storey])
		if trail.size()>(PATH if order=="wait" or led>0 else CRUMBS):
			trail.pop_front()

func strayed(l,g) -> bool:
	var m = l.fight.motion
	var off: float = m.point.distance_to(g.fight.motion.point)
	late = late+DT if off>BEHIND and not target else 0.0
	apart = apart+DT if not m.shares_space(g.fight.motion) else 0.0
	if late<=0 and apart<=0:
		homeward = 0.0
	elif homeward>0:
		# Called back from somewhere, they walk, however far it is. Only if they get no
		# further, or it takes them too long, are they simply there.
		homeward -= DT
		if gets_on or off<nearest-.3:
			nearest = minf(nearest,off)
			late = 0.0
			apart = 0.0
	gets_on = false
	return lost or late>LATE or apart>APART

func follow(l,g) -> Vector2:
	var m = l.fight.motion
	var at: Vector2 = m.point
	var to: Vector2 = g.fight.motion.point
	var off := at.distance_to(to)
	if off<2.0 and l.fight.player.health<l.fight.player.vitality and g.fight.care.equipped(g.book):
		return Vector2.ZERO      # to be mended
	if off<.9:
		# In their way. Whoever dreams them walks through them, but they needn't be asked.
		var past: Vector2 = to.direction_to(at) if off>.05 else g.fight.player.facing.orthogonal()
		return past*.6
	var stops: float = HEEL[0] if order=="close" else CLOSE
	var starts: float = HEEL[1] if order=="close" else FAR
	walking = off>starts or walking and off>stops
	if not walking:
		held = 0
		return Vector2.ZERO
	# The latest place of theirs that is at hand, and from there on the next.
	for i in range(trail.size()-1,-1,-1):
		if trail[i][0].distance_squared_to(at)<1.7 and trail[i][1]==m.storey:
			trail = trail.slice(i+1)
			gets_on = true
			break
	var goal := to
	if trail and (off>starts+1 or m.storey!=g.fight.motion.storey):
		goal = trail[0][0]
	return heading(l,goal)*clampf(off/stops-.4,.35,1.0)

# Which way to walk for somewhere. Under the ground they know the tunnels. If
# something holds them up they try to one side of it, and then the other.
func heading(l,goal: Vector2) -> Vector2:
	var at: Vector2 = l.fight.motion.point
	var off := at.distance_to(goal)
	var way := at.direction_to(Scent.toward(at,goal) if off>3 and Ground.under(at) and Ground.under(goal) else goal)
	held = held+1 if before.distance_to(at)<.01 and off>1.2 and not l.fight.engaged else maxi(0,held-1)
	before = at
	if held>25:
		held = 0
		aside = 25+hash(l.who)%20
		side = -side
	if aside>0:
		aside -= 1
		way = way.rotated(PI/2*side)
	return way

# ------------------------------------------------------------ what there is to do

func look(world,l,g):
	var here: Vector2 = g.fight.motion.point
	var at: Vector2 = l.fight.motion.point
	var best := INF
	target = null
	if order!="close" and g.fight.motion.storey==0 and l.fight.motion.storey==0:
		var some: Array = world.alarmed.duplicate()
		if g.fight.engaged and g.fight.engaged not in some:
			some.append(g.fight.engaged)
		for s in some:
			if s.health<=0 or s.point.distance_to(here)>LEASH and order!="wait":
				continue
			if order=="wait" and (s.quarry!=l.who or s.point.distance_to(post)>HOLD):
				continue
			if not s.efforts.has(g.who) and s.quarry!=g.who and s.quarry!=l.who and not (s.quarry in world.lucids.out and world.people[s.quarry].dream.of==g.who):
				continue
			# First what their friend is at, or the two would never get anything done.
			var far: float = s.point.distance_to(at)-(6.0 if s==g.fight.engaged else 0.0)
			if far<best:
				best = far
				target = s
	if not l.fight.care.equipped(l.book):
		return
	var worst := MENDS
	var choice := ""
	var kept := 1.0
	var span: float = HOLD if order=="wait" else NIGH if order=="close" else COMPANY
	if order=="wait":
		here = post
	for other in world.round_about(here):
		if other==l or not other.peer and not other.dream or other.fight.motion.point.distance_to(here)>span or not other.fight.motion.shares_space(l.fight.motion):
			continue
		var p = other.fight.player
		var part: float = p.health/p.vitality
		if part<=0 and p.fall!=1:
			continue
		if other.who==patient:
			kept = part
		if part<worst:
			worst = part
			choice = other.who
	# They stay with whoever they have begun with until that one is well, or until
	# somebody is much worse off: a hand has to rest a moment before it mends.
	if patient and kept<.97 and kept>0 and worst>kept-.25 and worst>0:
		return
	patient = choice

# ------------------------------------------------------------ fighting

func fight(l,g) -> Vector2:
	var at: Vector2 = l.fight.motion.point
	var goal: Vector2 = target.point
	var off := at.distance_to(goal)
	if off>1.6:
		# A little to the side of their friend, so that neither stands behind the other.
		var line: Vector2 = g.fight.motion.point.direction_to(goal)
		goal += line.orthogonal()*(1.3 if line.cross(g.fight.motion.point.direction_to(at))<=0 else -1.3)
	elif target.definition.get("sweep",0.0)>0 and target.quarry!=l.who and target.alert:
		# Round behind whatever strikes at everybody before it.
		var out: Vector2 = target.point.direction_to(at)
		if target.facing.dot(out)>=-.1:
			return (out.orthogonal()*(1.0 if target.facing.cross(out)<0 else -1.0)-out*.15).normalized()
	return heading(l,goal)

# ------------------------------------------------------------ mending

func mend(world,l,g) -> Vector2:
	var f = l.fight
	var p = f.player
	var other = world.people.get(patient)
	var part := 1.0
	if other:
		part = other.fight.player.health/other.fight.player.vitality
		if part>=.999 or part<=0 and other.fight.player.fall!=1 or not other.fight.motion.shares_space(f.motion):
			patient = ""
			other = null
	var peace := int(target==null)
	if p.health<p.vitality*(.8 if peace else .5) and p.spirit>12 and not f.care.self_active and (not other or part>.6):
		f.care.self_care(l.book,true)
	if other:
		var fallen := part<=0
		var own: bool = p.health>p.vitality*WHILE[peace] and (fallen or part<FOR[peace])
		var enough: bool = p.spirit>(Care.raise_cost(Care.depth(other.fight.player))+1 if fallen else 1.0 if peace or p.quiet>0 else minf(6.0,p.spirit_max*.1))
		# The choice to give of themselves, as a player makes it: let go once the
		# hand has, and press again (care.gd).
		if own and not enough and f.care.refused and not f.care.chosen and not f.care.free:
			return Vector2.ZERO
		if enough or own:
			var to: Vector2 = other.fight.motion.point
			var at: Vector2 = f.motion.point
			if at.distance_to(to)<=Care.REACH+p.reach-.04:
				return at.direction_to(to) if at.distance_to(to)>.05 else g.fight.player.facing
			return heading(l,place_by(world,l,to))
		patient = ""
	if not target or order=="wait":
		return Vector2.ZERO
	# Behind whoever they are with, and out of reach.
	var stand: Vector2 = g.fight.motion.point-g.fight.motion.point.direction_to(target.point)*2.5
	return heading(l,stand) if f.motion.point.distance_to(stand)>.8 else Vector2.ZERO

# The nearest place at somebody's side where nobody and nothing stands.
func place_by(world,l,to: Vector2) -> Vector2:
	var m = l.fight.motion
	if m.point.distance_to(to)>6:
		return to
	var best := to
	var nearest := INF
	for k in 12:
		var spot := to+Vector2.from_angle(k*TAU/12)*.85
		var off := spot.distance_to(m.point)
		if off>=nearest or not m.clear_spot(spot):
			continue
		if world.elbows.at(to).any(func(o): return o!=l and o.at.distance_to(spot)<.8 and o.at.distance_to(to)>.05):
			continue
		if world.alarmed.any(func(s): return s.health>0 and s.point.distance_to(spot)<.9):
			continue
		best = spot
		nearest = off
	return best
