extends RefCounted

# Times are seconds. Balance is spent once per commitment, including misses.
const Motion = preload("res://motion.gd")
const Player = preload("res://player.gd")
const BRISTLEBACK := {
	"health": 5, "wake_delay": .6, "bite_interval": 1.45,
	"chase_speed": 2.45, "return_speed": 3.0, "aggro_radius": 3.1,
	"leash": 11.0, "give_up_distance": 7.0, "wake_leash": 10.0,
	"damage": 16.0, "guard_reduction": 7.0,
}
const CONTACT := 1.25
const HOMES := [Vector2(53.6,36),Vector2(46.4,45)]
const NORTH := Vector2(0,1)

class Creature:
	var home: Vector2
	var point: Vector2
	var definition: Dictionary
	var health: int
	var alert := false
	var cooldown: float
	var lunge := 0.0
	var flash := 0.0
	var facing := Vector2(0,-1)
	func _init(kind: Dictionary, start: Vector2):
		definition = kind
		health = kind.health
		cooldown = kind.wake_delay
		home = start
		point = home

var spiders: Array[Creature] = []
var rng := RandomNumberGenerator.new()
var player := Player.new()
var motion: Motion
var engaged: Creature
var events: Array[String] = []
var message_time := 0.0

func _init(map_motion: Motion = Motion.new()):
	motion = map_motion
	for home in HOMES:
		spiders.append(Creature.new(BRISTLEBACK,home))

func log_event(message: String):
	events.append(message)
	if events.size()>3:
		events.pop_front()
	message_time = 4

func advance_spider(s: Creature, dt: float):
	var kind := s.definition
	s.flash = maxf(0,s.flash-dt)
	s.lunge = maxf(0,s.lunge-dt)
	var distance := s.point.distance_to(motion.point)
	if s.alert and (motion.point.distance_to(s.home)>kind.leash or distance>kind.give_up_distance):
		s.alert = false
		log_event("The spider retreats.")
	elif not s.alert and distance<kind.aggro_radius and motion.point.distance_to(s.home)<kind.wake_leash:
		s.alert = true
		s.cooldown = kind.wake_delay
		log_event("A bristleback stirs.")
	var goal: Vector2 = motion.point if s.alert else s.home
	if s.alert:
		s.cooldown = maxf(0,s.cooldown-dt)
		s.facing = s.point.direction_to(goal)
	if not s.alert or distance>CONTACT:
		var step: float = minf(kind.chase_speed*dt,maxf(0,distance-CONTACT)) if s.alert else kind.return_speed*dt
		var next := s.point.move_toward(goal,step)
		for other in spiders:
			if other != s and other.health>0 and next.distance_to(other.point)<1.4:
				next = other.point + other.point.direction_to(next)*1.4
		s.point = motion.constrain(s.point,next)
	if not s.alert and s.point.distance_to(s.home)<.1:
		s.health = kind.health

func bite(s: Creature, direction: Vector2):
	s.cooldown = s.definition.bite_interval
	s.lunge = .28
	var guard := player.balance/Player.MAX_BALANCE
	var exposure := (1-player.facing.dot(direction))*.5
	if rng.randf()<.06+.24*guard*(1-exposure):
		log_event("You evade the bite.")
		return
	player.health = maxf(0, player.health-(s.definition.damage-s.definition.guard_reduction*guard)*(1+.4*exposure))
	player.flash = .2
	log_event("You fall." if player.health<=0 else "The bristleback bites you.")

# Absorb sideways drift only while actively pressing into the same opponent.
# Keep the original speed for a natural coast after releasing the toggle.
func _move(heading: Vector2, active: bool, dt: float):
	if active and engaged and engaged.health>0 and not heading.is_zero_approx():
		var axis: Vector2 = motion.point.direction_to(engaged.point)
		var alignment := axis.dot(heading.normalized())
		if alignment>.8 and motion.point.distance_to(engaged.point)<=CONTACT+.14:
			var grip := smoothstep(.8,.965,alignment)
			heading = heading.lerp(axis*heading.length(),grip)
			motion.velocity -= motion.velocity.slide(axis)*grip
	motion.step(heading,active,dt)

func step(heading: Vector2, active: bool, dt: float):
	if player.health<=0:
		return
	_move(heading,active,dt)
	player.flash = maxf(0,player.flash-dt)
	message_time -= dt
	player.cooldown = maxf(0,player.cooldown-dt)
	player.balance = minf(Player.MAX_BALANCE,player.balance+Player.REGEN*dt)
	# Releasing the toggle preserves momentum. Active braking cancels intent.
	var intent: Vector2 = heading if active else motion.velocity
	if not intent.is_zero_approx():
		player.facing = intent.normalized()
	var best := .55
	var target: Creature
	for s in spiders:
		if s.health<=0:
			continue
		advance_spider(s,dt)
		var direction: Vector2 = s.point-motion.point
		if direction.length()<CONTACT:
			motion.point = motion.constrain(motion.point,s.point-direction.normalized()*CONTACT)
		var score := player.facing.dot(direction.normalized())
		if s == engaged:
			score += .09
		if direction.length()<=CONTACT+.14 and score>best and not intent.is_zero_approx():
			target = s
			best = score
	engaged = target
	player.exhausted = target!=null and player.balance<Player.COST
	if target and player.cooldown<=0 and not player.exhausted:
		player.swing_direction = motion.point.direction_to(target.point)
		player.balance -= Player.COST
		player.cooldown = Player.INTERVAL
		if rng.randf()<Player.MISS_CHANCE:
			log_event("Your swing misses.")
		else:
			target.health -= 1
			target.flash = .16
			if target.health==0:
				engaged = null
			log_event("You strike the bristleback." if target.health else "The bristleback falls.")
	for s in spiders:
		if s.health>0 and s.alert and s.cooldown<=0 and s.point.distance_to(motion.point)<CONTACT+.12:
			bite(s,motion.point.direction_to(s.point))
			if player.health<=0:
				motion.velocity = Vector2.ZERO
				return
