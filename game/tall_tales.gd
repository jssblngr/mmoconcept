extends RefCounted

# What the loggers tell of, and it's all true (docs/upper-lakes.md). Habits "hillwalker",
# "torchmoth", "ashamed" and "bailiff" in data/creatures.json; wild.gd passes them on to
# here, as it does shun.gd's. Everything here runs on the server, or in solo play, for
# creatures that are awake. A client is told where one is and its pose, as of any other.
#
# e is the encounter of the traveller it minds, or the habitat's own when it minds nobody.
# What one of these has to remember beyond what every wild thing does is in s.tale.

const Pose = preload("res://pose.gd")
const Wild = preload("res://wild.gd")
const HABITS := ["hillwalker","torchmoth","ashamed","bailiff"]
# Creature.mood. ROUND is what lie_down leaves everybody in.
enum {ROUND,LOOK=80,WARN,WIND,CHARGE,STAND,HURRY,TOTTER,DOWN,
	COMES,SITS,LEAVES,
	PICKS}

static func is_one(s) -> bool:
	return s.definition.habit in HABITS

static func heeds(s,p: Vector2,pace: float) -> bool:
	var k: Dictionary = s.definition
	var d: float = p.distance_to(s.point)
	if k.habit=="torchmoth":
		return s.sight!=null and flame(s,s.sight)!=Vector2.INF and flame(s,s.sight).distance_to(p)<.1
	if k.habit=="bailiff":
		return in_the_way(s,p) if s.mood==ROUND and s.health>=s.felt else d<k.give_up_distance
	if k.habit=="hillwalker" and s.mood==ROUND and s.health>=s.felt:
		# Whoever is in front of it before whoever is nearer behind.
		var a: float = s.facing.angle_to(s.point.direction_to(p))
		if a<RIGHT or a>LEFT:
			return false
	return d<k.watch_radius*(Wild.loud(pace) if s.mood==ROUND else 1.0)

static func keeps(s,p: Vector2) -> bool:
	var k: Dictionary = s.definition
	if k.habit=="torchmoth":
		return heeds(s,p,0.0)
	if k.habit=="ashamed":
		return p.distance_to(s.point)<=k.watch_radius
	return p.distance_to(s.point)<=k.give_up_distance and p.distance_to(s.home)<=k.leash

static func out_of_reach(s) -> bool:
	return s.definition.habit=="ashamed"

# How much more a blow or an arrow does to it just now than to anything else, 1 being the
# usual. Whatever lies open is hit by any hand (encounter.gd miss_chance).
static func open(s) -> float:
	return s.definition.get("opens",1.0) if s.mood in [DOWN,PICKS] and is_one(s) else 1.0

static func provoke(e,s):
	match s.definition.habit:
		"hillwalker":
			if s.mood in [ROUND,LOOK]:
				s.alert = true
				choose(e,s)
		"bailiff":
			if s.mood in [ROUND,WARN]:
				rouse(e,s)

static func advance(e,s,dt: float):
	s.since += dt
	match s.definition.habit:
		"hillwalker": hillwalker(e,s,dt)
		"torchmoth": torchmoth(e,s,dt)
		"ashamed": ashamed(e,s,dt)
		"bailiff": bailiff(e,s,dt)

static func distance(e,s) -> float:
	return s.point.distance_to(e.motion.point) if e.motion.storey==0 and e.player.health>0 else INF

# ------------------------------------------------------------ the slantback

# It has gone round the same hill the same way for so long that the legs on that side are
# short. So it only ever goes one way round, with the hill on its left. Ahead of it, and
# above it, it is as bad as a bear. It cannot turn to whoever is behind it or below: when
# it tries, it leans, it totters, and over it goes, and lies there with its feet in the
# air. Nothing says so. Once up again it knows better for a while, and goes all the way
# round the hill to have you in front of it.
const RIGHT := -.75          # radians it can turn from its way downhill
const LEFT := 1.9            # and up
const STEEP := .07           # rise per metre from which the ground says where down is
const SHORT_OF := .8         # part of its charging speed at which it hurries round

static func downhill(e,s) -> Vector2:
	var rise: Vector2 = e.motion.slope_at(s.point)
	if rise.length()>=STEEP:
		return -rise.normalized()
	var out: Vector2 = s.den.direction_to(s.point)
	return out if out else Vector2.RIGHT

# The one way it goes, from where it stands.
static func way(e,s) -> Vector2:
	return downhill(e,s).orthogonal()*-1.0

# Whether it can turn to face there, without falling over.
static func faces(e,s,p: Vector2) -> bool:
	var a: float = way(e,s).angle_to(s.point.direction_to(p))
	return a>RIGHT and a<LEFT

# On round its hill, back to its own path a little at a time, and past what is in the way.
static func on_round(e,s,speed: float,dt: float):
	var from: Vector2 = s.point-s.den
	var ring: float = s.definition.round
	var angle := from.angle() if from.length()>.5 else 0.0
	for swerve in [0.0,-2.0,2.0,-4.0,4.0]:
		var r := lerpf(maxf(from.length(),1.0),ring,.25)+float(swerve)
		var goal: Vector2 = s.den+Vector2.from_angle(angle+2.2/maxf(r,2.0))*r
		if e.motion.clear_spot(goal,0) and e.motion.clear_spot(s.point.lerp(goal,.5),0):
			Wild.go(e,s,goal,speed,dt)
			return
	Wild.go(e,s,s.den+Vector2.from_angle(angle+6.0/ring)*ring,speed,dt)

# What it does about somebody, once it is roused: straight at them if it can face them,
# round the hill if it can't, and if they stand right there, it tries all the same.
static func choose(e,s):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	if faces(e,s,e.motion.point):
		Wild.turn_to(s,WIND)
		s.alert = true
	elif d<k.tempts and s.tale.get("wise",0.0)<=s.clock:
		Wild.turn_to(s,TOTTER)
		s.alert = false
		e.log_event("The %s tries to turn round." % k.name)
	else:
		Wild.turn_to(s,HURRY)

static func hillwalker(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var there: Vector2 = e.motion.point
	var struck: bool = s.health<s.felt and d<k.give_up_distance
	s.felt = s.health
	match s.mood:
		WARN:
			s.pose = Pose.WARN
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if struck or not faces(e,s,there):
				if struck or d<k.aggro_radius:
					choose(e,s)
				else:
					calm_down(s)
				return
			s.facing = s.point.direction_to(there)
			if d>k.warn_radius*1.25:
				calm_down(s)
				e.log_event("The %s goes on round its hill." % k.name)
			elif d<k.aggro_radius or s.since>k.warn_for:
				Wild.turn_to(s,WIND)
		WIND:
			s.pose = Pose.WARN
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if not faces(e,s,there):
				choose(e,s)
				return
			s.facing = s.point.direction_to(there)
			if s.since>k.wake_delay:
				s.aim = s.point+s.facing*minf(k.charge_reach,d+4.5)
				s.fled = s.point
				s.cooldown = 0
				Wild.turn_to(s,CHARGE)
		CHARGE:
			s.pose = Pose.CHARGE
			s.alert = true
			s.facing = s.fled.direction_to(s.aim)
			if s.lunge>.2:
				Wild.turn_to(s,STAND)
				s.since = k.daze*.45
				s.cooldown = k.bite_interval
				return
			var before: Vector2 = s.point
			e.move_creature(s,s.aim,k.charge_speed*dt)
			var blocked: bool = before.distance_to(s.point)<k.charge_speed*dt*.3 and d>k.hold_off+.2
			if s.point.distance_to(s.aim)<.4 or s.since>2.6 or blocked:
				Wild.turn_to(s,STAND)
		STAND:
			# It pulls up, blowing.
			s.pose = Pose.WATCH
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if s.since>k.daze:
				if keeps(s,there) and d<INF:
					choose(e,s)
				else:
					calm_down(s)
					e.log_event("The %s goes on round its hill." % k.name)
		HURRY:
			s.pose = Pose.EASY
			s.alert = false
			if not keeps(s,there) or d==INF or s.since>25:
				calm_down(s)
				return
			on_round(e,s,k.charge_speed*SHORT_OF,dt)
			# Far enough off for a run at them, or they have let it come close.
			if faces(e,s,there) and d<k.charge_reach*.8:
				Wild.turn_to(s,WIND)
			elif d<k.tempts and s.tale.get("wise",0.0)<=s.clock and (struck or s.since>.5):
				choose(e,s)
		TOTTER:
			s.pose = Pose.DAZED
			s.alert = false
			if faces(e,s,there) or d>k.tempts*1.35:
				choose(e,s)
				return
			# As far round as it goes, and a little further.
			var to: float = way(e,s).angle_to(s.point.direction_to(there))
			var edge := RIGHT if to<0 else LEFT
			s.facing = way(e,s).rotated(edge*minf(1.0,s.since/k.totters)*1.2)
			if s.since>k.totters:
				Wild.turn_to(s,DOWN)
				e.log_event("Over goes the %s." % k.name)
		DOWN:
			s.pose = Pose.REST
			s.alert = false
			s.facing = way(e,s)      # rolled over along the hill, not down it
			if s.since>k.lies_for:
				s.tale.wise = s.clock+k.wise_for
				if keeps(s,there) and d<INF:
					choose(e,s)
				else:
					calm_down(s)
		_:
			s.alert = false
			if struck:
				s.alert = true
				choose(e,s)
				return
			# It minds only what is in front of it. Whoever comes near from below makes it try.
			if d<k.watch_radius*Wild.loud(e.motion.velocity.length()):
				if faces(e,s,there):
					if d<k.warn_radius:
						Wild.turn_to(s,WARN)
						s.cooldown = 1.0
						e.log_event("The %s lowers its horns." % k.name)
						return
					s.pose = Pose.WATCH
					s.facing = s.facing.slerp(s.point.direction_to(there),.1) if s.facing.dot(s.point.direction_to(there))>-.9 else s.facing
					if d<k.warn_radius*1.4:
						return
			if s.since>16 and s.hurt():
				Wild.mend(s)
				s.felt = s.health
			s.pose = Pose.EASY
			on_round(e,s,k.patrol_speed,dt)

static func calm_down(s):
	s.alert = false
	Wild.turn_to(s,ROUND)

# ------------------------------------------------------------ the candle moth

# How much a torch has left is kept where its owner's record is (torch.gd), and whoever
# keeps it asks here how fast it goes. So its light sinks, and everything that minds the
# light minds it less, by the one number.
const THIRST := 4            # more than so many at one torch make it no worse
const AT_THE_FLAME := 1.9    # how near they are to it when they drink

# The nearest torch it can see, or INF.
static func flame(s,sight) -> Vector2:
	var k: Dictionary = s.definition
	var near := INF
	var found := Vector2.INF
	for f in sight.fires:
		if f[2]:
			continue             # an ember is no use to them
		var d: float = f[0].distance_to(s.point)
		if d<near and d<k.watch_radius*f[3] and f[0].distance_to(s.den)<k.leash:
			near = d
			found = f[0]
	return found

# How fast a torch held here burns down, 1 being the usual.
static func thirst(roster,p: Vector2) -> float:
	var many := 0
	var each := 0.0
	for s in roster.list:
		if s.health>0 and s.definition.habit=="torchmoth" and s.pose==Pose.FEED and s.point.distance_to(p)<AT_THE_FLAME:
			many += 1
			each = s.definition.drinks
			if many>=THIRST:
				break
	return 1.0+many*each

# The bark it sleeps on: the nearest trunk to where it lives, on a side of its own.
static func bark(e,s) -> Array:
	if not s.tale.has("bark"):
		var trunk := Vector3(s.den.x,s.den.y,0)
		var near := INF
		for t: Vector3 in e.Shun.pines(s.den,14.0)+Array(e.motion.near(s.den)):
			var d := Vector2(t.x,t.y).distance_to(s.den)
			if t.z>.1 and t.z<.8 and d<near:
				near = d
				trunk = t
		var side := Vector2.from_angle(TAU*fposmod(s.id*.6180339,1.0))
		s.tale.bark = [Vector2(trunk.x,trunk.y)+side*trunk.z*.55,-side]
	return s.tale.bark

static func torchmoth(e,s,dt: float):
	var k: Dictionary = s.definition
	s.alert = false
	var home: Array = bark(e,s)
	if not Wild.by_night(e.roster.hour):
		var there: bool = s.point.distance_to(home[0])<.05
		s.pose = Pose.REST if there else Pose.EASY
		s.facing = home[1] if there else s.point.direction_to(home[0])
		s.point = s.point.move_toward(home[0],k.return_speed*dt)
		return
	var lit: Vector2 = flame(s,e.roster.sight)
	var goal: Vector2
	if lit==Vector2.INF:
		goal = home[0]+Vector2(sin(s.clock*.43+s.id%9),cos(s.clock*.31+s.id%5))*3.2-home[1]
	else:
		# About whoever holds it, mostly at their back and shoulders, each at its own place.
		var back := 0.0
		for p in e.roster.sight.people:
			if p[0].distance_to(lit)<.1:
				back = (-p[1]).angle()
		var own: float = fposmod(s.id*.6180339,1.0)-.5
		goal = lit+Vector2.from_angle(back+own*3.6+.35*sin(s.clock*.5+s.id%7))*(k.settles+.12*sin(s.clock*.9+s.id%5))
	var far: float = s.point.distance_to(goal)
	if far>.05:
		# Never quite straight.
		var weave: Vector2 = Vector2.ZERO if far<1.0 else s.point.direction_to(goal).orthogonal()*sin(s.clock*3.7+s.id%6)*.9
		s.point = s.point.move_toward(goal+weave,minf(k.patrol_speed,far*3)*dt)
	if lit!=Vector2.INF and s.point.distance_to(lit)<k.settles+.6:
		if s.pose!=Pose.FEED and e.motion.point.distance_to(lit)<.1 and s.clock-s.tale.get("told",-100.0)>90:
			s.tale.told = s.clock
			if thirst(e.roster,lit)==1.0:
				e.log_event("Something pale settles by your torch.")
		s.pose = Pose.FEED
		s.facing = s.point.direction_to(lit)
	else:
		s.pose = Pose.EASY
		if far>.05:
			s.facing = s.point.direction_to(goal)

# ------------------------------------------------------------ the sorry

# It is ashamed of how it looks. Nothing in the game says what to do about it, and nobody
# is ever funny about it. It can't be struck, it teaches nothing and it leaves nothing.
# What there is to have is that it stops.
#
# s.tale: night, which one it is for it. gone, that it has gone to pieces, and quiet, that
# it has sat by somebody, both until another. shame, from 0 to 1. trust, for how long
# everybody has looked away. stood, where people stood a moment ago.
const LOOKING := .15         # how squarely somebody faces it, from which that is a look
const STILL := .12           # metres in a STEP that still count as standing
const STEP := .5
const CLOSE := 3.4           # a look from so near is nearly the end of it
const USED_TO := 25.0        # seconds by somebody until it can bear one, for a little
const FAR_ENOUGH := 3.2      # they have moved on so far that it gets up again

static func ashamed(e,s,dt: float):
	var k: Dictionary = s.definition
	var t: Dictionary = s.tale
	var sight = e.roster.sight
	s.alert = false
	if not t.has("night") or t.night!=sight.mornings:
		t.clear()
		t.merge({"night":sight.mornings,"gone":false,"quiet":false,"shame":0.0,"trust":0.0,"stood":[],"last":-1.0})
	if not Wild.by_night(e.roster.hour):
		# With the light it goes. If it is out with somebody it gets home first.
		if s.pose in [Pose.REST,Pose.HIDE,Pose.EASY] or s.point.distance_to(s.den)<.4:
			s.point = s.den
			s.pose = Pose.REST
			Wild.turn_to(s,ROUND)
			return
		s.pose = Pose.STALK
		Wild.go(e,s,s.den,k.return_speed,dt)
		return
	if t.gone:
		s.pose = Pose.HIDE
		return
	# Who is near, whether they look, and whether they stand still.
	var near := []
	var looked := 0.0
	var averted := true
	for p in sight.people:
		var d: float = p[0].distance_to(s.point)
		if d>k.minds:
			continue
		near.append(p)
		var looks: bool = p[1].dot(p[0].direction_to(s.point))>LOOKING
		if looks or not t.stood.any(func(q): return q.distance_to(p[0])<STILL):
			averted = false
		if looks and d<k.bears:
			looked = maxf(looked,2.2 if d<CLOSE else .38)
	if e.roster.clock-t.last>=STEP or e.roster.clock<t.last:
		t.last = e.roster.clock
		t.stood = sight.people.filter(func(p): return p[0].distance_to(s.point)<k.minds+4).map(func(p): return p[0])
	if looked>0:
		var used: bool = s.mood==SITS and s.since>USED_TO
		t.shame += looked*(.14 if used else 1.0)*dt
		if t.shame>=1:
			t.gone = true
			s.pose = Pose.HIDE
			Wild.turn_to(s,ROUND)
			return
	else:
		t.shame = maxf(0,t.shame-.12*dt)
	t.trust = t.trust+dt if averted and near else maxf(0,t.trust-4*dt)
	var by = null
	for p in near:
		if by==null or p[0].distance_to(s.point)<by[0].distance_to(s.point):
			by = p
	match s.mood:
		COMES:
			if by==null:
				Wild.turn_to(s,LEAVES)
				return
			if not averted:
				# It stands where it is, and hopes.
				s.pose = Pose.WATCH
				if t.trust<=0:
					Wild.turn_to(s,LEAVES)
				return
			var seat: Vector2 = by[0]-by[1]*k.settles
			var far: float = s.point.distance_to(seat)
			# A few steps, and a stop to see whether it's still all right.
			if fposmod(s.since,3.4)>2.5 and far>1.0:
				s.pose = Pose.WATCH
				return
			s.pose = Pose.STALK
			if Wild.go(e,s,seat,k.patrol_speed*(.6 if far<2 else 1.0),dt) or far<.35:
				if s.point.distance_to(by[0])<k.settles+1.2:
					t.quiet = true
					Wild.turn_to(s,SITS)
				elif s.since>40:
					Wild.turn_to(s,LEAVES)
		SITS:
			# Beside somebody, facing the way they face. If they look, it hides its face.
			s.pose = Pose.WATCH if looked>0 else Pose.FEED
			if by!=null and s.point.distance_to(by[0])<FAR_ENOUGH:
				t.alone = 0.0
				if looked<=0:
					s.facing = s.facing.slerp(by[1],minf(1,dt*1.5)) if s.facing.dot(by[1])>-.95 else by[1]
			elif by!=null and t.trust>3.0:
				Wild.turn_to(s,COMES)
			else:
				t.alone = t.get("alone",0.0)+dt
				if t.alone>30:
					Wild.turn_to(s,LEAVES)
		LEAVES:
			s.pose = Pose.STALK
			if Wild.go(e,s,s.den,k.return_speed,dt):
				Wild.turn_to(s,ROUND)
		_:
			if s.point.distance_to(s.den)>1.5 and not t.quiet:
				Wild.turn_to(s,LEAVES)
				return
			# Once somebody has sat with it, it doesn't weep again that night.
			s.pose = Pose.WATCH if looked>0 else Pose.FEED if t.quiet else Pose.CALL
			if t.trust>k.waits:
				Wild.turn_to(s,COMES)

# ------------------------------------------------------------ the Bailiff

# One road, up and back, all day, whether anybody is there or not. s.tale.t is how far on
# it is, in seconds of walking and standing, and where that is follows from the road alone.
static func road(s) -> PackedVector2Array:
	return preload("res://named.gd").CREATURES.get(s.definition.id,{}).get("road",PackedVector2Array())

static func waits(s) -> float:
	return preload("res://named.gd").CREATURES.get(s.definition.id,{}).get("waits",0.0)

# So far on: [where, which way, whether it stands at an end].
static func on_the_road(s,t: float) -> Array:
	var way_ := road(s)
	if way_.size()<2:
		return [s.den,s.facing,true]
	var long := 0.0
	for i in way_.size()-1:
		long += way_[i].distance_to(way_[i+1])
	var takes: float = long/s.definition.patrol_speed
	var rest := waits(s)
	var at := fposmod(t,2*(takes+rest))
	var back := at>=takes+rest
	if back:
		at -= takes+rest
	var stands := at>=takes
	var left: float = minf(at,takes)*s.definition.patrol_speed
	if back:
		left = long-left
	for i in way_.size()-1:
		var leg: float = way_[i].distance_to(way_[i+1])
		if left<=leg or i==way_.size()-2:
			var dir := way_[i].direction_to(way_[i+1])
			return [way_[i]+dir*minf(left,leg),-dir if back else dir,stands]
		left -= leg
	return [way_[0],Vector2.UP,true]

# Its day goes on by so much. When it is dark it stays at the end it has come to.
static func goes_on(s,hour: float,dt: float):
	var t: float = s.tale.get("t",0.0)
	if not (Wild.by_night(hour) and on_the_road(s,t)[2]):
		t += dt
	s.tale.t = t

# Where nobody is, it is moved along once a second (encounter.gd waken).
static func abroad(e):
	var now: float = e.roster.clock
	for i in e.roster.walkers:
		var s = e.actors[i]
		var since: float = now-s.tale.get("abroad",now)
		if since>=0 and since<1.0 and s.tale.has("abroad"):
			continue
		s.tale.abroad = now
		if s.bedded and s.health>0 and since>0:
			goes_on(s,e.roster.hour,since)
			s.point = on_the_road(s,s.tale.t)[0]

static func in_the_way(s,p: Vector2) -> bool:
	var there: Vector2 = p-s.point
	var on: float = there.dot(s.facing)
	return on>0 and on<s.definition.warn_radius and absf(there.cross(s.facing))<s.definition.aside

static func rouse(e,s):
	s.home = s.point
	s.alert = true
	s.cooldown = s.definition.wake_delay
	Wild.turn_to(s,Wild.WIND)
	e.log_event("The %s puts its head down." % s.definition.name)

static func bailiff(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var there: Vector2 = e.motion.point
	var lost: int = maxi(0,s.felt-s.health)
	s.felt = s.health
	var t: Dictionary = s.tale
	if lost>0:
		t.blows = t.get("blows",[]).filter(func(b): return s.clock-b[0]<k.within)
		t.blows.append([s.clock,lost])
		if s.mood!=PICKS and t.get("again",0.0)<=s.clock and t.blows.reduce(func(sum,b): return sum+b[1],0)>=k.sheds:
			# Struck so hard that something comes off. It can't leave that lying there.
			t.again = s.clock+k.picks_for+k.again
			t.blows = []
			s.alert = true
			Wild.turn_to(s,PICKS)
			e.log_event("Somebody’s washing comes off its antlers. The %s stops to pick it up." % k.name)
	match s.mood:
		PICKS:
			s.pose = Pose.FEED
			s.alert = true
			s.cooldown = maxf(s.cooldown,.3)
			if s.since>k.picks_for:
				if keeps(s,there) and d<INF:
					Wild.turn_to(s,Wild.WIND)
				else:
					calm_down(s)
		Wild.WIND,Wild.CHARGE,Wild.DAZED:
			Wild.charging(e,s,dt)
			if s.mood==Wild.WARN:
				Wild.turn_to(s,WARN)
		WARN:
			s.pose = Pose.WARN
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if lost>0:
				rouse(e,s)
			elif not in_the_way(s,there) or d==INF:
				# They have stood aside. That was all it wanted.
				calm_down(s)
			elif s.since>k.warn_for:
				rouse(e,s)
		_:
			s.alert = false
			if lost>0 and d<k.give_up_distance:
				rouse(e,s)
				return
			if d<INF and in_the_way(s,there):
				Wild.turn_to(s,WARN)
				s.alert = true
				e.log_event("The %s would like to come past." % k.name)
				return
			if s.since>25 and s.hurt():
				Wild.mend(s)
				s.felt = s.health
			var now := on_the_road(s,t.get("t",0.0))
			var off: float = s.point.distance_to(now[0])
			if off<4.0:
				goes_on(s,e.roster.hour,dt)
			if off>.4:
				s.pose = Pose.EASY
				if Wild.go(e,s,now[0],k.patrol_speed if off<1.5 else k.return_speed,dt) and off>4:
					# It can't get back to it that way: on from the nearest it can.
					t.t = t.get("t",0.0)+1.0
			else:
				s.facing = s.facing.slerp(now[1],minf(1,dt*2)) if s.facing.dot(now[1])>-.95 else s.facing.rotated(dt*2)
				s.pose = Pose.REST if Wild.by_night(e.roster.hour) and now[2] else Pose.WATCH if now[2] else Pose.EASY
