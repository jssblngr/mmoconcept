extends RefCounted

# Times are seconds. Balance is spent once per commitment, including misses.
const INTERVAL := .85
const COST := 31.0
const REGEN := 12.0
const CONTACT := 1.25
const HOMES := [Vector2(53.6,36),Vector2(46.4,45)]
const NORTH := Vector2(0,1)

class Spider:
	var home: Vector2
	var point: Vector2
	var health := 5
	var alert := false
	var cooldown := .6
	var lunge := 0.0
	var flash := 0.0
	var facing := Vector2(0,-1)
	func _init(start: Vector2):
		home = start
		point = home

var spiders: Array[Spider] = []
var rng := RandomNumberGenerator.new()
var health := 100.0
var balance := 100.0
var facing := NORTH
var cooldown := 0.0
var flash := 0.0
var exhausted := false
var engaged: Spider
var swing_direction := NORTH
var events: Array[String] = []
var message_time := 0.0

func _init():
	for home in HOMES:
		spiders.append(Spider.new(home))

func log_event(message: String):
	events.append(message)
	if events.size()>3:
		events.pop_front()
	message_time = 4

func advance_spider(s: Spider, world, dt: float):
	s.flash = maxf(0,s.flash-dt)
	s.lunge = maxf(0,s.lunge-dt)
	var distance := s.point.distance_to(world.point)
	if s.alert and (world.point.distance_to(s.home)>11 or distance>7):
		s.alert = false
		log_event("The spider retreats.")
	elif not s.alert and distance<3.1 and world.point.distance_to(s.home)<10:
		s.alert = true
		s.cooldown = .6
		log_event("A bristleback stirs.")
	var goal: Vector2 = world.point if s.alert else s.home
	if s.alert:
		s.cooldown = maxf(0,s.cooldown-dt)
		s.facing = s.point.direction_to(goal)
	if not s.alert or distance>CONTACT:
		var step := minf(2.45*dt,maxf(0,distance-CONTACT)) if s.alert else 3.0*dt
		var next := s.point.move_toward(goal,step)
		for other in spiders:
			if other != s and other.health>0 and next.distance_to(other.point)<1.4:
				next = other.point + other.point.direction_to(next)*1.4
		s.point = world.constrain(s.point,next)
	if not s.alert and s.point.distance_to(s.home)<.1:
		s.health = 5

func bite(s: Spider, direction: Vector2):
	s.cooldown = 1.45
	s.lunge = .28
	var guard := balance/100.0
	var exposure := (1-facing.dot(direction))*.5
	if rng.randf()<.06+.24*guard*(1-exposure):
		log_event("You evade the bite.")
		return
	health = maxf(0, health-(16-7*guard)*(1+.4*exposure))
	flash = .2
	log_event("You fall." if health<=0 else "The bristleback bites you.")

# Absorb sideways drift only while actively pressing into the same opponent.
# Keep the original speed for a natural coast after releasing the toggle.
func move(world, heading: Vector2, active: bool, dt: float):
	if active and engaged and engaged.health>0 and not heading.is_zero_approx():
		var axis: Vector2 = world.point.direction_to(engaged.point)
		var alignment := axis.dot(heading.normalized())
		if alignment>.8 and world.point.distance_to(engaged.point)<=CONTACT+.14:
			var grip := smoothstep(.8,.965,alignment)
			heading = heading.lerp(axis*heading.length(),grip)
			world.velocity -= world.velocity.slide(axis)*grip
	world.step(heading,active,dt)

func step(world, heading: Vector2, active: bool, dt: float):
	if health<=0:
		return
	flash = maxf(0,flash-dt)
	message_time -= dt
	cooldown = maxf(0,cooldown-dt)
	balance = minf(100,balance+REGEN*dt)
	# Releasing the toggle preserves momentum. Active braking cancels intent.
	var intent: Vector2 = heading if active else world.velocity
	if not intent.is_zero_approx():
		facing = intent.normalized()
	var best := .55
	var target: Spider
	for s in spiders:
		if s.health<=0:
			continue
		advance_spider(s,world,dt)
		var direction: Vector2 = s.point-world.point
		if direction.length()<CONTACT:
			world.point = world.constrain(world.point,s.point-direction.normalized()*CONTACT)
		var score := facing.dot(direction.normalized())
		if s == engaged:
			score += .09
		if direction.length()<=CONTACT+.14 and score>best and not intent.is_zero_approx():
			target = s
			best = score
	engaged = target
	exhausted = target!=null and balance<COST
	if target and cooldown<=0 and not exhausted:
		swing_direction = world.point.direction_to(target.point)
		balance -= COST
		cooldown = INTERVAL
		if rng.randf()<.08:
			log_event("Your swing misses.")
		else:
			target.health -= 1
			target.flash = .16
			if target.health==0:
				engaged = null
			log_event("You strike the bristleback." if target.health else "The bristleback falls.")
	for s in spiders:
		if s.health>0 and s.alert and s.cooldown<=0 and s.point.distance_to(world.point)<CONTACT+.12:
			bite(s,world.point.direction_to(s.point))
			if health<=0:
				return
