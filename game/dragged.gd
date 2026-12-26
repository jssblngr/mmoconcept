extends RefCounted

# What lives among the stones (shun.gd) wants what is warm. Whoever has fallen in their
# wood, by night and with nobody standing near, is taken hold of and pulled east at a
# slow walk. On the server, or in solo play. This is the one place that moves a body.
#
# What keeps it fair:
#   nobody is taken within WAITS seconds, or with somebody on their feet within NEAR
#   it lets go when somebody comes within LETS_GO, or when any light falls on either
#   never further than FAR in all, nor LEASH from the stones it came from
#   every step is ground that can be walked, along ground that could: a friend can follow
#   it takes nothing. To be home by the font at any moment is as it always was.
# They may be a small light meanwhile (wisp.gd). Then the body is dragged alone.

const Shun = preload("res://shun.gd")
const Pose = preload("res://pose.gd")
const Ground = preload("res://world/ground.gd")
const Walks = preload("res://walks.gd")

const WAITS := 9.0           # seconds somebody lies there first
const AGAIN := 12.0          # and after one has let go
const NEAR := 15.0           # metres: nobody on their feet so close when it comes
const LETS_GO := 10.0
const REACH := 34.0          # how far one comes for them
const FAR := 60.0            # metres, all together
const LEASH := 95.0
const PACE := .85            # metres a second
const HEAVES := 3.6          # how fast one follows another
const ROPE := 1.15           # from the body to whatever pulls it
const HEARD := 26.0
const EAST := Vector2(1,0)
const TURNS := [0.0,.4,-.4,.8,-.8,1.25,-1.25]     # how far off east it goes round things
const HELD := "Something has you by the ankle."
const DRAGGED := "Something heavy is dragged through the needles."
const DROPPED := "It lets go."

# One for each who lies there (encounter.gd hold), gone when they are up.
class Hold:
	var by                    # the creature, or null
	var held := false
	var gone := 0.0           # metres so far
	var done := false
	var wait := WAITS
	var way := EAST
	var turn := 0
	var look := 0.0
	var since := 0.0
	var trunk := false        # it is still coming down

# One step. body: where they lie. standing: whoever is on their feet about there.
# Comes to where they lie now.
static func advance(e,body: Vector2,standing: Array,dt: float) -> Vector2:
	var sight: Shun.Sight = e.roster.sight
	if e.hold==null:
		if not sight.night:
			return body
		e.hold = Hold.new()
	var h: Hold = e.hold
	disperse(e,body,standing,dt)
	if h.by and (h.by.health<=0 or h.by.mood!=Shun.HAUL):
		lost(h)
	if h.by==null:
		h.wait -= dt
		if h.wait<=0 and not h.done:
			h.wait = .5
			if sight.night and nobody(standing,body,NEAR) and Shun.lit(e.motion,sight,body)<=0 and way_on(e,h,null,body)!=Vector2.ZERO:
				come(e,h,body)
		return body
	var s = h.by
	if not sight.night or not nobody(standing,body,LETS_GO) or not nobody(standing,s.point,LETS_GO) or Shun.lit(e.motion,sight,body)>0 or Shun.lit(e.motion,sight,s.point)>0:
		let_go(e,h)
		return body
	s.hauled = sight.clock
	s.asleep = false
	s.alert = false
	s.cooldown = maxf(s.cooldown,.5)
	h.since += dt
	if h.trunk:
		s.pose = Pose.CLIMB
		if h.since>=Shun.DROP:
			h.trunk = false
			h.since = 0.0
		return body
	if not h.held:
		s.pose = Pose.STALK
		var off: float = s.point.distance_to(body)
		if off>ROPE and not Shun.go(e,s,body+body.direction_to(s.point)*(ROPE-.2),1.7,dt):
			if h.since>25:
				let_go(e,h)
			return body
		h.held = true
		h.since = 0.0
		h.look = 0.0
		e.log_event(HELD)
		e.cries.append([body,HEARD,DRAGGED])
		return body
	s.pose = Pose.HAUL
	return pull(e,h,s,body,dt)

static func pull(e,h: Hold,s,body: Vector2,dt: float) -> Vector2:
	h.look -= dt
	if h.look<=0:
		h.look = .4
		h.way = way_on(e,h,s,s.point)
	if h.way==Vector2.ZERO:
		h.done = true
		let_go(e,h)
		return body
	# It goes in heaves.
	var step: float = PACE*(1.0+.75*sin(h.since*HEAVES))*dt
	var next: Vector2 = s.point+h.way*step
	if may(e,s,next):
		s.point = next
	else:
		h.look = 0.0
	s.facing = Vector2.from_angle(lerp_angle(s.facing.angle(),h.way.angle(),minf(1,dt*4)))
	var off: float = body.distance_to(s.point)
	if off<=ROPE:
		return body
	var lies: Vector2 = body.move_toward(s.point+s.point.direction_to(body)*ROPE,1.8*dt)
	if not may(e,s,lies):
		# Caught on something. It can't be pulled through, so there it stays.
		if off>ROPE+.6:
			h.done = true
			let_go(e,h)
		return body
	h.gone += body.distance_to(lies)
	e.player.facing = body.direction_to(s.point)
	if h.gone>=FAR:
		h.done = true
		let_go(e,h)
	return lies

# Ground somebody could walk up on and kneel by, in the dark, and off the roads.
static func may(e,s,p: Vector2) -> bool:
	var m = e.motion
	if not m.map.covers(p) or not m.clear_spot(p,0) or m.map.kind_at(p) in [Ground.WATER,Ground.EARTH,Ground.COBBLES]:
		return false
	if s and p.distance_to(s.den)>LEASH or Shun.lit(m,e.roster.sight,p)>0:
		return false
	for o: Vector3 in Walks.UNFOUND:
		if p.distance_to(Vector2(o.x,o.y))<o.z:
			return false
	return true

# East, or as near to it as there is room for the next few metres. ZERO: nowhere.
static func way_on(e,h: Hold,s,from: Vector2) -> Vector2:
	for i in TURNS.size():
		# The side it went round last time first, so that it doesn't dither.
		var by: float = TURNS[i]*(-1 if h.turn<0 else 1)
		var way := EAST.rotated(by)
		var free := true
		var last := from
		for k in 8:
			var p: Vector2 = from+way*.4*(k+1)
			if not may(e,s,p) or e.motion.constrain(last,p,false).distance_to(p)>.02:
				free = false
				break
			last = p
		if free:
			if i:
				h.turn = signi(int(signf(by)))
			return way
	return Vector2.ZERO

static func nobody(standing: Array,p: Vector2,far: float) -> bool:
	return standing.all(func(q): return q.distance_to(p)>far)

# Every one of them in the world, once.
static func all(e) -> Array:
	var sight: Shun.Sight = e.roster.sight
	if sight.all_of!=e.actors.size():
		sight.all_of = e.actors.size()
		sight.stones = range(e.actors.size()).filter(func(i): return Shun.is_one(e.actors[i]))
	# By place: they know this sight themselves, and would never be let go of.
	return sight.stones.map(func(i): return e.actors[i])

static func come(e,h: Hold,body: Vector2):
	var best := REACH
	var s = null
	for m in all(e):
		if m.decoy or m.health<=0 or m.mood==Shun.HAUL or m.den.distance_to(body)>LEASH-20:
			continue
		var d: float = m.point.distance_to(body)
		if d<best:
			best = d
			s = m
	if s==null:
		return
	h.trunk = false
	if s.unseen:
		# Out of the nearest pine.
		var near := INF
		var post := Vector2.INF
		for tree in Shun.pines(body,20.0):
			var p := Shun.foot(tree,body)
			var d := p.distance_to(body)
			if d>2.5 and d<near and e.motion.clear_spot(p,0) and Shun.lit(e.motion,e.roster.sight,p)<=0:
				near = d
				post = p
		if post==Vector2.INF:
			return
		s.point = post
		s.facing = Shun.nearest_trunk(post).direction_to(post)
		s.unseen = false
		s.pose = Pose.CLIMB
		h.trunk = true
		e.cries.append([post,21.0,Shun.PATTER])
	s.post = Vector2.INF
	s.quarry = ""
	s.alert = false
	s.hauled = e.roster.sight.clock
	Shun.turn_to(s,Shun.HAUL)
	h.by = s
	h.held = false
	h.since = 0.0

static func let_go(e,h: Hold):
	if h.held:
		e.log_event(DROPPED)
	Shun.turn_to(h.by,Shun.BACK)
	lost(h)

static func lost(h: Hold):
	h.by = null
	h.held = false
	h.wait = AGAIN

# With nobody left on their feet, nobody's step moves the others (world.gd advance).
# They go up again, and don't stand about like posts.
static func disperse(e,body: Vector2,standing: Array,dt: float):
	if not nobody(standing,body,60.0):
		return
	var now: float = e.roster.sight.clock
	for m in all(e):
		if m.health>0 and not m.decoy and not m.unseen and m.mood!=Shun.HAUL and m.moved_at!=now and m.point.distance_to(body)<60.0 and (m.mood!=Shun.STONE or e.roster.sight.night):
			m.moved_at = now
			m.wear(dt)
			Shun.advance(e,m,dt)
			m.asleep = false

# On their feet, or home: whatever had them lets go (world.gd, coast.gd).
static func over(e):
	if e.hold:
		if e.hold.by and e.hold.by.mood==Shun.HAUL:
			Shun.turn_to(e.hold.by,Shun.BACK)
		e.hold = null
