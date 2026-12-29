extends RefCounted

# How wild things live (0.48): the habits herd, flock, wary, prowler,
# guardian, stalker, lunger and lure from data/creatures.json. The
# older habits stay in encounter.gd. Everything here runs on the server (or
# in solo play) for creatures that are awake; clients see only where a
# creature is and its pose. e is the encounter of the traveller it attends to
# (or the habitat's own when there is none), as in encounter.gd.
#
# Nothing here draws from the combat or spawn dice: a creature's choices come
# from its own number and how many it has made, so seeded replays without wild
# creatures are unchanged.

const Pose = preload("res://pose.gd")
const Ground = preload("res://world/ground.gd")

# What a creature is about just now. pose is what it looks like; mood is why.
enum {CALM,LOOK,BOLT,AIR,HIDDEN,CREEP,POUNCE,EAT,WARN,WIND,CHARGE,DAZED,SHADOW,RING,ROUT}

const Shun = preload("res://shun.gd")
const LakeLife = preload("res://lake_life.gd")   # caribou, loon, beaver, otter and camp jay
const Tales = preload("res://tall_tales.gd")
const HABITS := ["herd","flock","wary","prowler","guardian","stalker","lunger","lure","shunner"]
# Where nothing can reach it: in the air, down its hole or under the water.
const GONE := ["wary","lure","diver","builder","romp"]
const CALLING := 30.0        # how far one kind's alarm makes others look up
const FULL := 5.5            # a traveller at this speed makes all the noise there is
const HUSH := .45            # one standing still makes this share of it

static func handles(habit: String) -> bool:
	return habit in HABITS or LakeLife.handles(habit) or habit in Tales.HABITS

static func out_of_reach(s) -> bool:
	return s.unseen or Tales.is_one(s) and Tales.out_of_reach(s) or s.pose in [Pose.CLIMB,Pose.MOUNT] or s.pose==Pose.FLY or (s.pose==Pose.HIDE and s.definition.habit in GONE)

# ------------------------------------------------------------ noticing

# Soft steps carry less far. pace is the traveller's speed.
static func loud(pace: float) -> float:
	return lerpf(HUSH,1.0,clampf(pace/FULL,0,1))

static func by_night(hour: float) -> bool:
	return hour<5.2 or hour>=20.8

static func heeds(s,p: Vector2,pace: float) -> bool:
	var k: Dictionary = s.definition
	if k.habit==Shun.HABIT:
		return Shun.heeds(s,p,s.sight)
	if LakeLife.handles(k.habit):
		return LakeLife.heeds(s,p,pace)
	if Tales.is_one(s):
		return Tales.heeds(s,p,pace)
	var d: float = p.distance_to(s.point)
	# Once it has noticed you, going quiet does not make it forget.
	var ear: float = loud(pace) if s.mood==CALM else 1.0
	match k.habit:
		"lunger": return d<k.aggro_radius*ear or (s.alert and d<k.give_up_distance)
		"guardian": return d<maxf(k.warn_radius,k.watch_radius*ear)
	return d<k.watch_radius*ear

static func keeps(s,p: Vector2) -> bool:
	var k: Dictionary = s.definition
	if k.habit==Shun.HABIT:
		return Shun.keeps(s,p)
	if Tales.is_one(s):
		return Tales.keeps(s,p)
	var far: float = k.get("give_up_distance",k.get("watch_radius",10.0)*1.3)
	return p.distance_to(s.point)<=far and p.distance_to(s.home)<=k.get("leash",1e9)

# ------------------------------------------------------------ small things

static func turn_to(s,mood: int):
	s.mood = mood
	s.since = 0.0

# A number from 0 to 1 that is the same on every run for the same creature
# and choice.
static func roll(s) -> float:
	s.leg += 1
	return fposmod(sin(float(s.id%9973)*12.9898+s.leg*78.233)*43758.5453,1.0)

static func mates(e,s) -> Array:
	var out := []
	for i in s.mates:
		if e.actors[i].health>0:
			out.append(e.actors[i])
	return out

# The place at that bearing and distance if the way there is open, else the
# nearest bearing to it that is, else where it stands.
static func way_out(e,s,dir: Vector2,far: float,leash: float) -> Vector2:
	for attempt in 9:
		var swing: float = ceilf(attempt/2.0)*.42*(1 if attempt%2 else -1)
		var goal: Vector2 = s.point+dir.rotated(swing)*far*(1.0-.06*attempt)
		if goal.distance_to(s.den)<=leash and open(e,s.point,goal):
			return goal
	# Hemmed in: straight home, or as far as it can get.
	return s.den if s.point.distance_to(s.den)>6 else s.point+dir*3

static func open(e,a: Vector2,b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/2.0))
	for i in range(1,steps+1):
		if not e.motion.clear_spot(a.lerp(b,float(i)/steps),0):
			return false
	return true

# Where somebody will be by the time it could reach them, going on as they are.
static func ahead_of(from: Vector2,there: Vector2,velocity: Vector2,pace: float) -> Vector2:
	var t := 0.0
	for i in 3:
		t = minf(2.6,from.distance_to(there+velocity*t)/pace)
	return there+velocity*t

# Walk toward a goal. True once there, or once it can get no further.
static func go(e,s,goal: Vector2,speed: float,dt: float) -> bool:
	if s.point.distance_to(goal)<.35:
		return true
	var before: Vector2 = s.point
	var was: bool = s.alert
	s.alert = false               # face the way it goes
	e.move_creature(s,goal,speed*dt)
	s.alert = was
	if before.distance_to(s.point)<speed*dt*.25:
		s.stuck += dt
		# Round whatever is in the way, first one side and then the other.
		var side: Vector2 = s.point.direction_to(goal).orthogonal()*(1 if s.leg%2 else -1)
		e.move_creature(s,s.point+side*2,speed*dt)
		if s.stuck>1.6:
			s.stuck = 0
			s.leg += 1
			return true
	else:
		s.stuck = maxf(0,s.stuck-dt)
	return false

# Other kinds near enough to hear look round toward the trouble.
static func alarm(e,s,from: Vector2):
	for m in e.roster.list:
		if m==s or m.health<=0 or m.definition.get("kind")==s.definition.kind or not handles(m.definition.habit):
			continue
		if m.mood==CALM and m.definition.habit in ["herd","flock","wary","prowler"]+LakeLife.HABITS and m.point.distance_to(s.point)<CALLING:
			turn_to(m,LOOK)
			m.aim = from
			m.facing = m.point.direction_to(from)

# What frightens it most: the traveller, or a hunter after it.
static func threat(e,s,near: float) -> Variant:
	if s.chaser>=0:
		var hunter = e.actors[s.chaser]
		if hunter.health>0 and hunter.point.distance_to(s.point)<18:
			return hunter.point
		s.chaser = -1
	# Twice a second it looks about for whatever eats it.
	if fposmod(s.clock,.5)<.017:
		for m in e.roster.list:
			if m.health>0 and s.definition.kind in m.definition.get("hunts",[]) and m.point.distance_to(s.point)<(4.0 if m.pose==Pose.STALK else 10.0) and m.mood not in [ROUT,EAT]:
				s.chaser = m.place
				return m.point
	if distance(e,s)<near*loud(e.motion.velocity.length()):
		return e.motion.point
	return null

static func distance(e,s) -> float:
	return s.point.distance_to(e.motion.point) if e.motion.storey==0 else INF

# Back to health and forgetting old grudges, once it is home and quiet.
static func mend(s):
	s.health = s.definition.health
	s.pierced = 0.0
	s.contributors.clear()
	s.bites.clear()
	s.nerve = 0

# An arrow has struck it (encounter.gd provoke), perhaps from beyond where it
# looks up. No warning now from what fights, and what runs is gone.
static func provoke(e,s):
	if Tales.is_one(s):
		Tales.provoke(e,s)
		return
	var k: Dictionary = s.definition
	var from: Vector2 = e.motion.point
	if LakeLife.handles(k.habit):
		LakeLife.provoke(e,s)
		return
	match k.habit:
		Shun.HABIT: Shun.shot(e,s)
		"herd": startle(e,s,from)
		"flock": flush(e,s,from)
		"wary": bolt(e,s,from)
		"prowler": slip_away(e,s,from)
		"guardian","lunger":
			s.nerve = 9
			if s.mood not in [WIND,CHARGE,DAZED]:
				turn_to(s,WIND)
				s.alert = true
				s.cooldown = k.wake_delay
				e.log_event("The %s comes for you." % k.name)
		"stalker":
			if s.mood not in [RING,ROUT]:
				var pack := mates(e,s)
				for m in pack:
					if m.mood in [CREEP,POUNCE,EAT]:
						turn_to(m,LOOK)
				close_in(e,s,pack)

# ------------------------------------------------------------ the day

static func advance(e,s,dt: float):
	if s.definition.habit==Shun.HABIT:
		Shun.advance(e,s,dt)
		return
	if LakeLife.handles(s.definition.habit):
		LakeLife.advance(e,s,dt)
		return
	if Tales.is_one(s):
		Tales.advance(e,s,dt)
		return
	s.since += dt
	var k: Dictionary = s.definition
	if not s.settled_shore and (k.habit=="lure" or k.get("shore",0.0)>0):
		s.settled_shore = true
		s.shore = s.den+drifting(s.den)*k.drifts*.8 if k.get("drifts",0.0)>0 else water_near(e,s)
	match k.habit:
		"herd": herd(e,s,dt)
		"flock": flock(e,s,dt)
		"wary": wary(e,s,dt)
		"prowler": prowler(e,s,dt)
		"guardian": guardian(e,s,dt)
		"stalker": stalker(e,s,dt)
		"lunger": lunger(e,s,dt)
		"lure": lure(e,s,dt)

# The nearest open water, or its den if there is none by.
static func water_near(e,s) -> Vector2:
	for r in range(2,44,3):
		for i in 16:
			var p: Vector2 = s.den+Vector2.from_angle(i*TAU/16+r)*r
			if e.motion.map.kind_at(p)==Ground.WATER:
				return p+s.den.direction_to(p)*2.5
	return s.den

# Wander and feed about home: a few steps, then a good while with its head
# down. sentry: whose turn it is to keep its head up.
static func graze(e,s,dt: float,feeding: int):
	var k: Dictionary = s.definition
	if resting(e,s):
		s.pose = Pose.REST
		return
	if s.pause>0:
		s.pause -= dt
		s.pose = Pose.WATCH if sentry(e,s) else feeding
		return
	s.pose = Pose.EASY
	if s.patrol_goal==s.home or go(e,s,s.patrol_goal,k.patrol_speed,dt):
		s.pause = 3.0+roll(s)*7.0
		# Mostly near where it is, and never out of its own ground.
		var goal: Vector2 = s.point+Vector2.from_angle(roll(s)*TAU)*(1.5+roll(s)*4.5)
		var middle: Vector2 = company(e,s)
		goal = goal.lerp(middle,.25)
		goal = s.den+(goal-s.den).limit_length(k.patrol_reach)
		s.patrol_goal = goal if e.motion.clear_spot(goal,0) and open(e,s.point,goal) else s.point

static func resting(e,s) -> bool:
	return s.definition.get("diurnal",false) and by_night(e.roster.hour) and s.since>4

static func sentry(e,s) -> bool:
	if s.mates.size()<2:
		return fposmod(e.roster.clock+s.id%17,9.0)<2.4
	return s.mates[int(e.roster.clock/6.0)%s.mates.size()]==s.place

static func company(e,s) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for m in mates(e,s):
		sum += m.point
		n += 1
	return sum/n if n else s.den

# ------------------------------------------------------------ deer

static func herd(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	match s.mood:
		CALM,LOOK:
			var from = threat(e,s,k.flee_radius)
			if k.bites and s.hurt() and d<3.5 and s.nerve<1:
				s.nerve = 1
				turn_to(s,WIND)
				s.alert = true
				e.log_event("The %s lowers its head." % k.name)
				return
			if from!=null:
				startle(e,s,from)
				return
			if d<k.watch_radius*loud(e.motion.velocity.length()):
				if s.mood==CALM:
					turn_to(s,LOOK)
				s.aim = e.motion.point
				s.facing = s.point.direction_to(s.aim)
				s.pose = Pose.WATCH
				# Uneasy after a while: a few steps the other way.
				if fposmod(s.since,7.0)>5.2:
					s.pose = Pose.EASY
					go(e,s,s.point-s.facing*4,k.patrol_speed,dt)
				return
			if s.mood==LOOK:
				s.pose = Pose.WATCH
				if s.since>3.5:
					turn_to(s,CALM)
				return
			# Quiet again: drift back toward its own ground.
			if s.point.distance_to(s.den)>k.patrol_reach and s.since>24:
				s.pose = Pose.EASY
				go(e,s,s.den,k.return_speed,dt)
				return
			if s.since>30 and s.hurt():
				mend(s)
			graze(e,s,dt,Pose.FEED)
		BOLT:
			s.pose = Pose.EASY
			if s.since<0:
				s.pose = Pose.WATCH
				return
			var there := go(e,s,s.aim,k.flee_speed,dt)
			if s.since>12 or there:
				s.home = s.point
				s.patrol_goal = s.point
				if threat(e,s,k.flee_radius)!=null:
					startle(e,s,threat(e,s,k.flee_radius))
				else:
					s.chaser = -1
					turn_to(s,LOOK)
					s.facing = s.point.direction_to(s.fled)
		_:
			charging(e,s,dt)

# One bolts, and the rest are with it a moment later.
static func startle(e,s,from: Vector2):
	var k: Dictionary = s.definition
	var dir := from.direction_to(s.point)
	if dir.is_zero_approx():
		dir = s.facing
	var goal := way_out(e,s,dir,k.flee_distance*(.8+.35*roll(s)),k.flee_leash)
	for m in mates(e,s):
		if m!=s and (m.mood==BOLT or m.point.distance_to(s.point)>32):
			continue
		var apart: Vector2 = (m.point-s.point).limit_length(5)
		m.aim = goal+apart if m!=s and e.motion.clear_spot(goal+apart,0) else goal
		m.fled = from
		m.stuck = 0
		m.alert = false
		turn_to(m,BOLT)
		if m!=s:
			m.since = -.08-roll(m)*.4
	alarm(e,s,from)

# ------------------------------------------------------------ birds

static func flock(e,s,dt: float):
	var k: Dictionary = s.definition
	match s.mood:
		AIR:
			s.pose = Pose.FLY
			if s.since<0:
				s.pose = Pose.WATCH
				return
			var span: float = maxf(.6,s.fled.distance_to(s.aim)/k.flee_speed)
			var t := clampf(s.since/span,0,1)
			# A curve, not a line, eased at both ends.
			var bow: Vector2 = s.fled.direction_to(s.aim).orthogonal()*sin(t*PI)*(5.0 if s.id%2 else -5.0)
			var next: Vector2 = s.fled.lerp(s.aim,smoothstep(-.06,1.06,t))+bow
			if next.distance_to(s.point)>.01:
				s.facing = s.point.direction_to(next)
			s.point = next
			if t>=1:
				s.point = s.aim
				s.home = s.point
				s.patrol_goal = s.point
				s.pause = 1.5+roll(s)*2
				turn_to(s,CALM)
				s.pose = Pose.WATCH
		_:
			var from = threat(e,s,k.flee_radius)
			if from!=null:
				flush(e,s,from)
				return
			var d := distance(e,s)
			if d<k.watch_radius*loud(e.motion.velocity.length()) or (s.mood==LOOK and s.since<3):
				s.pose = Pose.WATCH
				if d<k.watch_radius:
					s.facing = s.point.direction_to(e.motion.point)
					# Shorebirds and waders walk off before they fly.
					if k.shore>0:
						s.pose = Pose.EASY
						go(e,s,s.point-s.facing*2,k.patrol_speed,dt)
				return
			if s.mood==LOOK:
				turn_to(s,CALM)
			# Home again when nobody has troubled it for a while.
			if s.point.distance_to(s.den)>k.patrol_reach*2.5 and s.since>45 and s.place==s.mates[0]:
				flush(e,s,s.point+s.den.direction_to(s.point)*4)
				return
			if k.shape=="piper" and s.shore!=s.den and not by_night(e.roster.hour):
				wave_edge(e,s,dt)
			else:
				graze(e,s,dt,Pose.FEED)

# The little waders run down after each wave and back before the next, all of
# them together.
static func wave_edge(e,s,dt: float):
	var k: Dictionary = s.definition
	var down: Vector2 = s.home.direction_to(s.shore)
	var beat := sin(e.roster.clock*1.15+s.den.x*.02)
	var goal: Vector2 = s.home+down*beat*1.7+down.orthogonal()*sin(e.roster.clock*.21+s.id%7)*1.6
	if not e.motion.clear_spot(goal,0) or s.point.distance_to(goal)<.12:
		s.pose = Pose.FEED
		return
	s.pose = Pose.EASY if absf(cos(e.roster.clock*1.15+s.den.x*.02))>.45 else Pose.FEED
	if s.pose==Pose.EASY:
		go(e,s,goal,k.patrol_speed,dt)

static func flush(e,s,from: Vector2):
	var k: Dictionary = s.definition
	var dir := from.direction_to(s.point)
	if dir.is_zero_approx():
		dir = Vector2.from_angle(roll(s)*TAU)
	var goal := Vector2.INF
	for attempt in 14:
		var way := dir.rotated((roll(s)-.5)*(1.2+attempt*.3))
		var p: Vector2 = s.point+way*k.flee_distance*(.65+.45*roll(s))
		if p.distance_to(s.den)>k.flee_leash:
			p = s.den+(p-s.den).limit_length(k.flee_leash*.6)
		if e.motion.clear_spot(p,0) and p.distance_to(from)>k.flee_radius*1.5 and (k.shore<=0 or by_water(e,p)):
			goal = p
			break
	if not goal.is_finite():
		goal = s.den if s.den.distance_to(from)>4 else s.point+dir*6
		if not e.motion.clear_spot(goal,0):
			goal = s.point
	for m in mates(e,s):
		if m.mood==AIR or m.point.distance_to(s.point)>22:
			continue
		var spot: Vector2 = goal+Vector2.from_angle(roll(m)*TAU)*(1+roll(m)*2.6)
		m.aim = spot if m!=s and e.motion.clear_spot(spot,0) else goal
		m.fled = m.point
		m.chaser = -1
		turn_to(m,AIR)
		m.since = 0.0 if m==s else -roll(m)*.55
	alarm(e,s,from)

static func by_water(e,p: Vector2) -> bool:
	for i in 8:
		if e.motion.map.kind_at(p+Vector2.from_angle(i*TAU/8)*6)==Ground.WATER:
			return true
	return false

# ------------------------------------------------------------ marmots, seals

static func wary(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var refuge: Vector2 = s.shore if k.shore>0 else s.den
	match s.mood:
		HIDDEN:
			s.pose = Pose.HIDE
			if s.since>k.hide_for*(.7+.6*fposmod(s.id*.137,1.0)):
				if d<k.flee_radius*1.15:
					s.since = k.hide_for*.4
				else:
					turn_to(s,LOOK)
					s.aim = e.motion.point
					s.home = s.den
					s.patrol_goal = s.den
		BOLT:
			s.pose = Pose.EASY
			if s.since<0:
				s.pose = Pose.WATCH
				return
			var last: bool = s.point.distance_to(refuge)<3.4 and k.shore>0
			if last:
				# The last of the way is into the water itself.
				s.facing = s.point.direction_to(refuge)
				s.point = s.point.move_toward(refuge,k.flee_speed*dt)
			else:
				go(e,s,refuge,k.flee_speed,dt)
			# Cut off from it, with nowhere to go, a seal can bite.
			if k.bites and d<k.hold_off+.35:
				s.alert = true
				s.cooldown = maxf(0,s.cooldown-dt)
			if s.point.distance_to(refuge)<(.5 if k.shore>0 else 1.1) or s.since>14:
				s.alert = false
				turn_to(s,HIDDEN)
		_:
			if s.pose==Pose.HIDE:
				# Out again: onto the beach, or up at the mouth of the burrow.
				s.pose = Pose.WATCH
			if s.point.distance_to(s.den)>k.patrol_reach+1:
				s.pose = Pose.EASY
				if k.shore>0 and not e.motion.clear_spot(s.point,0):
					s.facing = s.point.direction_to(s.den)
					s.point = s.point.move_toward(s.den,k.return_speed*dt)
				else:
					go(e,s,s.den+Vector2.from_angle(s.id%63*.1)*minf(1.5,k.patrol_reach),k.return_speed,dt)
				if d>k.flee_radius:
					return
			var from = threat(e,s,k.flee_radius)
			if from!=null:
				bolt(e,s,from)
				return
			if d<k.watch_radius*loud(e.motion.velocity.length()):
				s.facing = s.point.direction_to(e.motion.point)
				if s.mood!=LOOK:
					turn_to(s,LOOK)
					# The one on watch whistles, and the whole moor looks round.
					if sentry(e,s) or s.mates.size()<2:
						alarm(e,s,e.motion.point)
				s.pose = Pose.CALL if sentry(e,s) and fposmod(s.since,3.2)<.9 else Pose.WATCH
				return
			if s.mood==LOOK:
				s.pose = Pose.WATCH
				if s.since>4:
					turn_to(s,CALM)
				return
			if s.since>20 and s.hurt():
				mend(s)
			graze(e,s,dt,Pose.REST if k.shore>0 else Pose.FEED)

static func bolt(e,s,from: Vector2):
	for m in mates(e,s):
		if m.mood not in [BOLT,HIDDEN]:
			turn_to(m,BOLT)
			m.since = -roll(m)*.5 if m!=s else 0.0
	alarm(e,s,from)

# ------------------------------------------------------------ foxes

# The nearest awake creature it hunts, that it could catch.
static func prey(e,s,radius: float):
	var best := radius
	var found = null
	for m in e.roster.list:
		if m.health>0 and m.definition.get("kind","") in s.definition.get("hunts",[]) and not out_of_reach(m) and m.mood!=AIR:
			var d: float = m.point.distance_to(s.point)
			if d<best and m.point.distance_to(s.den)<radius*1.6:
				best = d
				found = m
	return found

static func take(e,s,m):
	# It simply falls: no traveller had a hand in it, so nobody is paid.
	m.contributors.clear()
	m.health = 0
	m.dead_time = 0
	m.flash = .16
	s.lunge = .28
	s.facing = s.point.direction_to(m.point)
	turn_to(s,EAT)

static func prowler(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var pace: float = e.motion.velocity.length()
	if s.mood in [CALM,LOOK,CREEP,EAT] and threat(e,s,k.flee_radius)!=null:
		slip_away(e,s,threat(e,s,k.flee_radius))
	match s.mood:
		BOLT:
			s.pose = Pose.EASY
			if go(e,s,s.aim,k.flee_speed,dt) or s.since>7:
				turn_to(s,LOOK)
				s.aim = s.fled
		CREEP,POUNCE:
			var m = e.actors[s.quarry_place] if s.quarry_place>=0 else null
			if not m or m.health<=0 or out_of_reach(m) or m.point.distance_to(s.den)>k.hunt_radius*2:
				turn_to(s,CALM)
				return
			var gap: float = s.point.distance_to(m.point)
			if s.mood==CREEP:
				s.pose = Pose.STALK
				go(e,s,m.point,k.patrol_speed*.75,dt)
				# Hares hear it coming sooner or later.
				if gap<4.6 or s.since>16:
					turn_to(s,POUNCE)
					m.chaser = s.place
			else:
				s.pose = Pose.CHARGE
				go(e,s,m.point,k.chase_speed,dt)
				if gap<.75:
					take(e,s,m)
				elif s.since>3.4:
					m.chaser = -1
					turn_to(s,LOOK)
					s.aim = m.point
		EAT:
			s.pose = Pose.FEED
			if s.since>11:
				turn_to(s,CALM)
		_:
			# Curious: it looks, and if you walk on it comes along behind.
			if d<k.watch_radius*maxf(.7,loud(pace)):
				s.facing = s.point.direction_to(e.motion.point)
				s.pose = Pose.WATCH
				if s.mood!=LOOK:
					turn_to(s,LOOK)
				if s.since>2 and s.since<34 and d>(k.flee_radius+k.watch_radius)*.5:
					s.pose = Pose.EASY
					go(e,s,e.motion.point,k.patrol_speed*1.9,dt)
				return
			if s.mood==LOOK:
				s.pose = Pose.WATCH
				if s.since>3:
					turn_to(s,CALM)
				return
			if s.since>20 and s.hurt():
				mend(s)
			if s.since>6 and int(s.clock*2)!=int((s.clock-dt)*2):
				var m = prey(e,s,k.hunt_radius)
				if m:
					s.quarry_place = m.place
					turn_to(s,CREEP)
					return
			roam_about(e,s,dt)

static func slip_away(e,s,from: Vector2):
	s.aim = way_out(e,s,from.direction_to(s.point),26,s.definition.flee_leash)
	s.fled = from
	s.quarry_place = -1
	turn_to(s,BOLT)
	alarm(e,s,from)

# A trot round its ground, from one far corner to another.
static func roam_about(e,s,dt: float):
	var k: Dictionary = s.definition
	if s.pause>0:
		s.pause -= dt
		s.pose = Pose.WATCH if fposmod(s.clock,5.0)<2.2 else Pose.FEED
		return
	s.pose = Pose.EASY
	if s.patrol_goal==s.home or go(e,s,s.patrol_goal,k.patrol_speed,dt):
		s.pause = 1.2+roll(s)*3.5
		for attempt in 5:
			var goal: Vector2 = s.den+Vector2.from_angle(roll(s)*TAU)*k.patrol_reach*sqrt(roll(s))
			if open(e,s.point,goal):
				s.patrol_goal = goal
				return
		s.patrol_goal = s.den

# ------------------------------------------------------------ boar, bear, moose

static func guardian(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var pace: float = e.motion.velocity.length()
	var struck: bool = s.health<s.felt and d<k.give_up_distance
	s.felt = s.health
	match s.mood:
		WARN:
			s.pose = Pose.WARN
			s.alert = true
			s.facing = s.point.direction_to(e.motion.point)
			if d>k.warn_radius*1.25:
				s.alert = false
				turn_to(s,LOOK)
				e.log_event("The %s lets you go." % k.name)
			elif struck or d<k.aggro_radius or s.since>k.warn_for:
				if struck:
					s.nerve = 9
				turn_to(s,WIND)
		WIND,CHARGE,DAZED:
			charging(e,s,dt)
		LOOK:
			s.pose = Pose.WATCH
			s.facing = s.point.direction_to(e.motion.point if d<k.watch_radius*1.3 else s.aim)
			if d<k.warn_radius or struck:
				turn_to(s,WARN)
				s.alert = true
				s.cooldown = 1.0
				e.log_event("The %s warns you off." % k.name)
			elif d>k.watch_radius*1.2 and s.since>4:
				turn_to(s,CALM)
		_:
			# However quietly you stand there, this is too near.
			if d<maxf(k.warn_radius,k.watch_radius*loud(pace)) or struck:
				turn_to(s,LOOK)
				return
			if s.point.distance_to(s.den)>k.patrol_reach*1.6:
				s.pose = Pose.EASY
				go(e,s,s.den,k.return_speed,dt)
				return
			if s.since>16 and s.hurt():
				mend(s)
				s.felt = s.health
			graze(e,s,dt,Pose.FEED)

# The charge: it gathers itself, then goes in a straight line it cannot turn.
# What it meets on the way is hit hard; if nothing, it stands dazed.
static func charging(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var speed: float = k.get("charge_speed",8.0)
	match s.mood:
		WIND:
			s.pose = Pose.WARN
			s.alert = true
			s.facing = s.point.direction_to(e.motion.point)
			s.cooldown = maxf(s.cooldown,.2)
			if s.since>k.get("warn_for",.5) if k.habit=="lunger" else s.since>k.wake_delay:
				var reach: float = k.get("charge_reach",7.0)
				if k.get("move","")=="cut":
					# This one doesn't run at you but at where you will be.
					s.facing = s.point.direction_to(ahead_of(s.point,e.motion.point,e.motion.velocity,speed))
				s.aim = s.point+s.facing*minf(reach,d+4.5)
				s.fled = s.point
				turn_to(s,CHARGE)
				s.cooldown = 0
		CHARGE:
			s.pose = Pose.CHARGE
			s.alert = true
			s.facing = s.fled.direction_to(s.aim)
			var before: Vector2 = s.point
			var bluff: bool = s.nerve<k.get("bluffs",0.0)
			if bluff:
				s.cooldown = maxf(s.cooldown,.2)
				if d<k.hold_off+2.6:
					s.nerve += 1
					turn_to(s,WARN)
					e.log_event("The %s pulls up short. It will not do that every time." % k.name)
					return
			if s.lunge>.2:
				# It met you. Past, and round for another.
				turn_to(s,DAZED)
				s.since = k.get("daze",1.0)*.45
				s.cooldown = k.bite_interval
				return
			e.move_creature(s,s.aim,speed*dt)
			var blocked: bool = before.distance_to(s.point)<speed*dt*.3 and d>k.hold_off+.2
			if s.point.distance_to(s.aim)<.4 or s.since>2.6 or blocked:
				turn_to(s,DAZED)
				if bluff:
					s.nerve += 1
				if blocked:
					s.since = -k.get("daze",1.0)*.7
					if k.habit!="lunger":
						e.log_event("The %s runs into something harder than itself." % k.name)
		DAZED:
			s.pose = Pose.DAZED
			s.alert = true
			s.cooldown = maxf(s.cooldown,.2)
			if s.since>k.get("daze",.9):
				match k.habit:
					"herd":
						s.alert = false
						startle(e,s,e.motion.point)
					"lunger":
						turn_to(s,WIND if d<k.give_up_distance*.75 and e.motion.point.distance_to(s.home)<k.leash else CALM)
					_:
						if not keeps(s,e.motion.point):
							s.alert = false
							turn_to(s,CALM)
							e.log_event("The %s has made its point." % k.name)
						elif s.hurt() or d<k.warn_radius:
							s.facing = s.point.direction_to(e.motion.point)
							turn_to(s,WIND)
						else:
							turn_to(s,WARN)

# ------------------------------------------------------------ toads

static func lunger(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	if s.mood in [WIND,CHARGE,DAZED]:
		charging(e,s,dt)
		return
	if d<k.aggro_radius*loud(e.motion.velocity.length()) or (s.hurt() and d<k.give_up_distance*.75):
		turn_to(s,WIND)
		s.alert = true
		s.cooldown = k.wake_delay
		e.log_event("Something crouches in the mud.")
		return
	s.alert = false
	if s.point.distance_to(s.home)>.5:
		# Back in short hops.
		s.pose = Pose.EASY
		if fposmod(s.clock,1.3)<.5:
			go(e,s,s.home,k.return_speed*2.4,dt)
		return
	s.pose = Pose.HIDE
	if s.since>10 and s.hurt():
		mend(s)
	# At night they sit up and sing to each other.
	if by_night(e.roster.hour) and fposmod(e.roster.clock+s.id%11,8.0)<1.6:
		s.pose = Pose.CALL

# ------------------------------------------------------------ wolves

static func stalker(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	var pace: float = e.motion.velocity.length()
	var pack := mates(e,s)
	var order := pack.find(s)
	if s.mood in [CALM,LOOK,SHADOW,RING] and (pack.size()<ceilf(s.mates.size()*k.courage) or (pack.size()==1 and s.mates.size()>1)):
		for m in pack:
			m.alert = false
			turn_to(m,ROUT)
			m.aim = way_out(e,m,e.motion.point.direction_to(m.point),k.patrol_reach,k.leash)
		if d<k.give_up_distance:
			e.log_event("The pack loses heart.")
	match s.mood:
		ROUT:
			s.pose = Pose.EASY
			s.alert = false
			if s.point.distance_to(s.aim)>1:
				go(e,s,s.aim,k.chase_speed*1.12,dt)
			elif d<k.watch_radius*.7:
				s.aim = way_out(e,s,e.motion.point.direction_to(s.point),k.patrol_reach,k.leash)
			else:
				s.pose = Pose.WATCH
			# The fallen are back in time, and so is their courage.
			if pack.size()>=s.mates.size():
				turn_to(s,CALM)
				mend(s)
		SHADOW:
			s.alert = false
			s.pose = Pose.STALK
			if d>k.give_up_distance or e.motion.point.distance_to(s.home)>k.leash:
				turn_to(s,CALM)
				return
			# Its own place on a wide ring that slowly turns, always out of reach.
			var ring: float = k.circle_radius*2.3
			go(e,s,station(e,s,order,pack.size(),ring),k.chase_speed*(.95 if d>ring*1.4 else .55),dt)
			if s.point.distance_to(e.motion.point)<ring*1.3:
				s.facing = s.facing.slerp(s.point.direction_to(e.motion.point),.2) if s.facing.length()>.5 else Vector2.DOWN
			var hurt: bool = e.player.health<e.player.vitality*.5
			var gathered: int = pack.filter(func(m): return m.point.distance_to(e.motion.point)<ring*1.7).size()
			# They try you when they are all there, or you run, stumble or bleed.
			if s.hurt() or d<k.aggro_radius*.6 or (gathered>=mini(3,pack.size()) and (s.since>9 or (s.since>3 and (hurt or pace>4.5)))):
				close_in(e,s,pack)
		RING:
			s.alert = true
			if not keeps(s,e.motion.point):
				s.alert = false
				turn_to(s,CALM)
				e.log_event("The %s breaks off." % k.name)
				return
			s.cooldown = maxf(0,s.cooldown-dt)
			# One goes in at a time, or two from opposite sides in a big pack.
			var turn := int(e.roster.clock/2.1)%pack.size()
			var in_now: bool = order==turn or (pack.size()>=4 and order==(turn+pack.size()/2)%pack.size())
			if in_now and s.cooldown<=.05:
				s.pose = Pose.CHARGE
				s.facing = s.point.direction_to(e.motion.point)
				if d>k.hold_off:
					e.move_creature(s,e.motion.point,minf(k.chase_speed*1.08*dt,d-k.hold_off))
			else:
				s.pose = Pose.STALK
				var post := station(e,s,order,pack.size(),k.circle_radius)
				if s.point.distance_to(post)>.4:
					e.move_creature(s,post,k.chase_speed*(.9 if s.point.distance_to(post)>2.5 else .5)*dt)
				s.facing = s.point.direction_to(e.motion.point)
				# Out of turn, it only snaps if you come to it.
				if d>k.hold_off+.1:
					s.cooldown = maxf(s.cooldown,.04)
		CREEP,POUNCE,EAT:
			chase_deer(e,s,dt,d)
		_:
			if d<k.watch_radius*loud(pace) or (s.hurt() and d<k.give_up_distance):
				for m in pack:
					if m.mood in [CALM,LOOK,CREEP,POUNCE,EAT] and m.point.distance_to(s.point)<k.call_radius:
						turn_to(m,SHADOW)
						m.home = m.den
				e.log_event("Something is keeping pace with you.")
				return
			if s.since>18 and s.hurt():
				mend(s)
			# A howl goes round at night.
			if by_night(e.roster.hour):
				var beat := fposmod(e.roster.clock+s.mates[0]%31,46.0)-order*1.1
				if beat>0 and beat<3.2:
					s.pose = Pose.CALL
					return
			if order==0:
				if s.since>8 and int(s.clock)!=int(s.clock-dt) and int(s.clock)%5==0:
					var m = prey(e,s,k.hunt_radius)
					if m:
						for w in pack:
							if w.point.distance_to(s.point)<k.call_radius:
								w.quarry_place = m.place
								turn_to(w,CREEP)
						return
				roam_about(e,s,dt)
			else:
				# In file behind the leader.
				var lead = pack[0]
				var post: Vector2 = lead.point-lead.facing*(1.6*order)+lead.facing.orthogonal()*(.9 if order%2 else -.9)
				if s.point.distance_to(post)>1.4 and e.motion.clear_spot(post,0):
					s.pose = Pose.EASY
					go(e,s,post,k.patrol_speed*(1.8 if s.point.distance_to(post)>6 else 1.1),dt)
				else:
					s.pose = Pose.WATCH if fposmod(s.clock+order,6.0)<3 else Pose.REST

static func station(e,s,order: int,many: int,ring: float) -> Vector2:
	var turn: float = e.roster.clock*.16*(1 if s.mates[0]%2 else -1)
	var p: Vector2 = e.motion.point+Vector2.from_angle(turn+TAU*order/maxi(1,many))*ring
	return p if e.motion.clear_spot(p,0) else e.motion.point+e.motion.point.direction_to(s.point)*ring

static func close_in(e,s,pack: Array):
	for m in pack:
		if m.mood in [SHADOW,CALM,LOOK] and m.point.distance_to(s.point)<m.definition.call_radius:
			turn_to(m,RING)
			m.alert = true
			m.cooldown = m.definition.wake_delay+roll(m)*.6
			m.quarry = s.quarry
	e.log_event("The pack closes in.")

static func chase_deer(e,s,dt: float,d: float):
	var k: Dictionary = s.definition
	if d<k.watch_radius*.8:
		turn_to(s,CALM)
		return
	if s.mood==EAT:
		s.pose = Pose.FEED
		if s.since>16:
			turn_to(s,CALM)
		return
	var m = e.actors[s.quarry_place] if s.quarry_place>=0 else null
	if not m or m.point.distance_to(s.den)>k.leash or s.since>18:
		turn_to(s,CALM)
		return
	if m.health<=0:
		# A mate brought it down: come and share.
		s.pose = Pose.EASY
		if go(e,s,m.point,k.patrol_speed*1.5,dt) or s.point.distance_to(m.point)<1.6:
			turn_to(s,EAT)
		return
	var gap: float = s.point.distance_to(m.point)
	if s.mood==CREEP:
		s.pose = Pose.STALK
		go(e,s,m.point,k.patrol_speed,dt)
		if gap<12:
			turn_to(s,POUNCE)
			m.chaser = s.place
	else:
		s.pose = Pose.CHARGE
		m.chaser = s.place
		go(e,s,m.point,k.chase_speed*1.12,dt)
		if gap<1.2:
			take(e,s,m)
		elif s.since>9:
			m.chaser = -1
			turn_to(s,CALM)

# ------------------------------------------------------------ wisps

static func lure(e,s,dt: float):
	var k: Dictionary = s.definition
	var d := distance(e,s)
	s.alert = false
	if not by_night(e.roster.hour):
		s.pose = Pose.HIDE
		s.point = s.point.move_toward(s.den,k.return_speed*dt)
		return
	s.pose = Pose.EASY
	var bob := Vector2(sin(s.clock*.7+s.id%9),cos(s.clock*.53+s.id%5))*.6
	if d>=k.watch_radius or e.motion.point.distance_to(s.den)>k.leash:
		if k.get("drifts",0.0)>0:
			drift(e,s,k,bob,dt)
			return
		s.point = s.point.move_toward(s.den+bob*3,k.patrol_speed*dt)
		return
	# Come at it and it runs, as fast as anybody can. It never attacks.
	if d<k.flee_radius or s.fright>0:
		s.pose = Pose.EASY
		var to := flee(s,e.motion.point,k)
		s.facing = s.point.direction_to(to)
		s.point = s.point.move_toward(to,k.flee_speed*dt)
		return
	# Ahead of you on the line to bad ground, waiting when you do.
	var bad: Vector2 = s.shore
	var ahead: Vector2 = e.motion.point+e.motion.point.direction_to(bad)*k.lead_radius
	if e.motion.point.distance_to(bad)<k.lead_radius:
		ahead = bad
	var goal := ahead+bob
	# Round them, never across: they stand between it and where it is going.
	var mine: float = e.motion.point.direction_to(s.point).angle()
	var turn := angle_difference(mine,e.motion.point.direction_to(goal).angle())
	if d<k.lead_radius+2 and absf(turn)>.6:
		goal = e.motion.point+Vector2.from_angle(mine+signf(turn)*.5)*k.lead_radius
	s.facing = s.point.direction_to(e.motion.point)
	s.pose = Pose.CALL if s.point.distance_to(goal)<1.4 else Pose.EASY
	s.point = s.point.move_toward(goal,minf(k.flee_speed,s.point.distance_to(goal)*4)*dt)

# SPOILERS. Those deep in the Blackspruce all go one way, slowly, and go out, and another
# comes after. Something is reeling them in: from anywhere it is eastward, and by the ridges
# to the broadest of the passes (tools/penobay/deep.py).
const REELED := Vector2(7383,4232)
const REEL := 1.1            # metres a second
const OUT := 5.0             # seconds between one going out and the next
static func drifting(from: Vector2) -> Vector2:
	return from.direction_to(REELED) if from.distance_to(REELED)<330.0 and from.y>4020 else Vector2.RIGHT

static func drift(e,s,k: Dictionary,bob: Vector2,dt: float):
	var way := drifting(s.den)
	var takes: float = k.drifts/REEL
	var at := fposmod(e.roster.clock+s.id*17.3,takes+OUT)
	var goal: Vector2 = s.den+way*(at*REEL-k.drifts*.35)+way.orthogonal()*((s.id%7-3)*1.6+1.6*sin(at*.19+s.id))+bob
	if at>takes or s.point.distance_to(goal)>k.drifts*.5:
		s.pose = Pose.HIDE
		s.point = goal if at<=takes else s.den-way*k.drifts*.35
		return
	s.facing = way
	s.point = s.point.move_toward(goal,3.0*dt)

# Straight away from them while there is room, and along the edge of its ground
# or past them when there is none.
static func flee(s,from: Vector2,k: Dictionary) -> Vector2:
	var away: Vector2 = from.direction_to(s.point)
	if away.is_zero_approx():
		away = Vector2.from_angle(s.id%7)
	var best := -INF
	var to: Vector2 = s.point
	for i in 16:
		var way := away.rotated(i*TAU/16)
		var spot: Vector2 = s.point+way*3.0
		var over := maxf(0,spot.distance_to(s.den)-k.leash*.8)
		var score := spot.distance_to(from)-over*2.0
		if score>best:
			best = score
			to = spot
	return to

# Whether this one hums, always the same ones, for whoever draws near
# (soundscape.gd). Only while it is out.
static func hums(s) -> bool:
	return s.health>0 and s.pose!=Pose.HIDE and s.definition.get("hums",0.0)>fposmod(s.id*.6180339,1.0)
