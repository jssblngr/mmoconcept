extends RefCounted

# No two alike (0.77). Every creature that hunts draws a temper when it comes into the
# world, and another when it comes back: how far off it notices, how far it follows, and
# for most of them a way of going about it. Tempers and how often each kind has them are
# in data/creatures.json. The ways ("move") are here. This works for the habits
# territorial, pack and roamer (encounter.gd hunt). Those in wild.gd use a temper's
# numbers, and what charges uses "cut" to run at where somebody will be.
#
# A temper is never told to anybody in words or numbers. Each has something to see
# instead: one lies flat, one slinks along beside you, one runs where you are going.
# Nothing here draws from the combat or spawn dice.

const Pose = preload("res://pose.gd")
const Wild = preload("res://wild.gd")

# What it is about, in Creature.mood. Far from wild.gd's own.
enum {IDLE,SKULK=21,SPRING,BREAK}

const CLOSE := 3.6           # nearer than this it fights at chase_speed, whoever it is
const FLIGHT := 3.2          # unless they are running from it, this fast
const STRIDE := .9          # seconds a bite costs it when it bites somebody who runs
const TIRED := .74           # out of breath it goes at this share of its run
const BREATH := 1.4          # and needs this many times as long to get it back
const BURST := 1.2           # what has lain in wait comes out so much faster
const TROT := 6.1            # one that tracks goes on at this for ever: slower than you
const BESIDE := 12.5         # how far off one that skulks keeps
const PATIENCE := 9.0        # and how long, give or take
const HOWL := 44.0           # how far a call for the others carries
const SPRINGS := .75         # seconds away after a bite
const TURNS := .4            # with this share of its hits left one that flees runs
const GONE := 4.2            # for so long

static var _made := {}

# One form's numbers with a temper's worked in, made once and shared.
static func of(form: Dictionary,name: String) -> Dictionary:
	if name=="steady" or not form.get("nature",{}).has(name):
		return form
	var key: String = form.id+" "+name
	if _made.has(key):
		return _made[key]
	var t: Dictionary = form.nature[name]
	var out := form.duplicate()
	for pair in [["notice",["aggro_radius","watch_radius","warn_radius"]],["follow",["give_up_distance","leash"]],
			["wait",["wake_delay","warn_for"]],["run",["run_speed"]],["wind",["wind"]]]:
		for setting in pair[1]:
			if out.has(setting):
				out[setting] *= t[pair[0]]
	for setting in ["aggro_radius","watch_radius","warn_radius","give_up_distance"]:
		if out.has(setting):
			out[setting] = minf(out[setting],48.0)
	# It has to mind whoever it can notice, wherever it is on its rounds.
	if out.has("wake_leash"):
		out.wake_leash = maxf(out.wake_leash,out.aggro_radius+out.get("patrol_reach",0.0)+2.0)
	out["move"] = t.move
	out["temper"] = name
	_made[key] = out
	return out

# A pack that hunts as one has one mind (stalker). Everybody else has their own.
static func give(s):
	var form: Dictionary = s.definition
	if not form.get("nature"):
		return
	var who: int = s.shared_mind if form.habit=="stalker" else s.id
	var dice := RandomNumberGenerator.new()
	dice.seed = ("%d:%d:temper" % [who,s.moved if form.habit=="stalker" else s.generation+s.moved*31]).hash()
	var total := 0.0
	for name in form.nature:
		total += form.nature[name].often
	var roll := dice.randf()*total
	for name in form.nature:
		roll -= form.nature[name].often
		if roll<0:
			s.definition = of(form,name)
			return

static func is_after(s) -> bool:
	return s.mood==SKULK

static func calm(s):
	s.mood = IDLE
	s.since = 0.0
	s.pose = Pose.EASY

# It has noticed somebody. True if it goes for them now.
static func meet(e,s) -> bool:
	var k: Dictionary = s.definition
	s.since = 0.0
	s.winded = 0.0
	match k.get("move",""):
		"skulk":
			if not s.hurt():
				s.mood = SKULK
				s.nerve = 0
				e.log_event("Something is keeping pace with you.")
				return false
		"lurk":
			e.log_event("A %s was lying in wait." % k.name)
			return true
		"call":
			howl(e,s)
			return true
	e.log_event("A %s stirs." % k.name)
	return true

# Everything that hunts and hears it comes to look, whatever kind it is.
static func howl(e,s):
	var k: Dictionary = s.definition
	s.pose = Pose.CALL
	e.cries.append([s.point,HOWL,"The %s calls, and is heard." % k.name])
	for m in e.roster.list:
		if m==s or m.wild or m.nest or m.alert or m.returning or m.just_spawned or m.health<=0 or not m.definition.has("run_speed"):
			continue
		if m.point.distance_to(s.point)<=HOWL and e.motion.point.distance_to(m.home)<=m.definition.leash+FURTHER:
			m.alert = true
			m.mood = IDLE
			m.quarry = s.quarry
			m.stretch = maxf(m.stretch,FURTHER)
			m.cooldown = m.definition.wake_delay
			m.winded = 0.0
			m.trail.clear()
const FURTHER := 18.0

# How fast it goes just now. Close to, as fast as it always did, so that a fight is a
# fight. Further off it runs, for as long as its breath lasts.
# From somebody who runs, though, it doesn't slow down.
static func speed(e,s,distance: float,dt: float) -> float:
	var k: Dictionary = s.definition
	var run: float = k.get("run_speed",0.0)
	var fleeing: bool = e.motion.velocity.dot(s.point.direction_to(e.motion.point))>FLIGHT
	if run<=k.chase_speed or distance<CLOSE and not fleeing:
		s.winded = maxf(0.0,s.winded-dt)
		return k.chase_speed
	if distance<CLOSE and s.cooldown>k.bite_interval-STRIDE:
		return k.chase_speed         # it has just bitten, and has to catch up again
	if k.get("move","")=="track" and s.winded>=k.wind:
		return maxf(k.chase_speed,minf(TROT,run))
	s.winded += dt
	if s.winded<k.wind:
		return run*(BURST if k.get("move","")=="lurk" and s.since<2.2 else 1.0)
	if s.winded>k.wind*(1.0+BREATH):
		s.winded = 0.0
	return maxf(k.chase_speed,run*TIRED)

# Where it runs to. Most run at you. One that cuts you off runs to where you will be.
static func goal(e,s,distance: float) -> Vector2:
	var there: Vector2 = e.motion.point
	if s.definition.get("move","")!="cut" or distance<CLOSE:
		return there
	return Wild.ahead_of(s.point,there,e.motion.velocity,maxf(s.definition.run_speed,1.0))

# While it isn't after anybody. True if that is all there is to do this tick.
static func idle(e,s,dt: float,distance: float) -> bool:
	var k: Dictionary = s.definition
	if s.mood==SKULK:
		skulk(e,s,dt,distance)
		return true
	if k.get("move","")=="lurk" and not s.returning and not s.hurt():
		# Flat on the ground where it lives, and it doesn't walk about.
		s.pose = Pose.HIDE
		return true
	s.pose = Pose.EASY
	return false

# Out of reach beside you, until you stop, bleed, turn on it or have your hands full.
static func skulk(e,s,dt: float,distance: float):
	var k: Dictionary = s.definition
	var there: Vector2 = e.motion.point
	var pace: float = e.motion.velocity.length()
	if distance>k.give_up_distance or there.distance_to(s.home)>k.leash:
		calm(s)
		s.returning = true
		return
	s.pose = Pose.STALK
	var side := 1.0 if s.id%2 else -1.0
	var way: Vector2 = e.motion.velocity.normalized() if pace>1.0 else there.direction_to(s.point).rotated(-side*1.2)
	# A little behind, off to one side.
	var post: Vector2 = there+way.rotated(side*1.9)*BESIDE
	if not e.motion.clear_spot(post,0):
		post = there+there.direction_to(s.point)*BESIDE
	var far: float = s.point.distance_to(post)
	if far>.6:
		e.move_creature(s,post,minf(far*2.0,k.run_speed)*dt)
	s.facing = s.point.direction_to(there)
	s.nerve = s.nerve+1 if pace<1.6 else 0          # ticks they have stood about
	var busy: bool = e.engaged!=null and e.engaged!=s
	var weak: bool = e.player.health<e.player.vitality*.6
	var bored: bool = s.since>PATIENCE*(.6+fposmod(s.id*.6180339,1.0))
	if s.since>1.6 and (busy or weak or bored or s.nerve>80 or distance<BESIDE*.5) or s.hurt():
		calm(s)
		s.alert = true
		s.winded = 0.0
		s.cooldown = k.wake_delay
		s.trail.clear()
		e.log_event("The %s has waited long enough." % k.name)

# While it is after somebody: whether it does something other than come at them.
static func apart(e,s,dt: float,distance: float) -> bool:
	var k: Dictionary = s.definition
	match s.mood:
		SPRING:
			s.pose = Pose.EASY
			e.move_creature(s,s.aim,k.run_speed*.9*dt)
			if s.since>SPRINGS or s.point.distance_to(s.aim)<.4:
				calm(s)
			s.cooldown = maxf(s.cooldown,.12)
			return true
		BREAK:
			s.pose = Pose.EASY
			s.cooldown = maxf(s.cooldown,.4)
			Wild.go(e,s,s.aim,k.run_speed,dt)
			if s.since>GONE:
				calm(s)
				s.winded = 0.0
				e.log_event("The %s has found its courage again." % k.name)
			return true
	s.pose = Pose.CALL if k.get("move","")=="call" and s.since<.9 and distance>CLOSE else Pose.EASY
	if s.pose==Pose.CALL:
		return true
	match k.get("move",""):
		"dart":
			# The bite has just landed, or missed.
			if s.lunge>.2:
				s.mood = SPRING
				s.since = 0.0
				var out: Vector2 = e.motion.point.direction_to(s.point).rotated((.5+.7*Wild.roll(s))*(1 if s.leg%2 else -1))
				s.aim = s.point+out*4.2
		"flee":
			if s.nerve==0 and s.health<=ceili(k.health*TURNS) and s.health<k.health:
				s.nerve = 1
				s.mood = BREAK
				s.since = 0.0
				s.aim = Wild.way_out(e,s,e.motion.point.direction_to(s.point),24.0,k.leash)
				e.log_event("The %s turns tail." % k.name)
	return false
