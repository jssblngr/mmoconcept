extends RefCounted

# Times are seconds. Balance is spent once per commitment, including misses.
const Motion = preload("res://motion.gd")
const Player = preload("res://player.gd")
signal defeated(kind: Dictionary, position: Vector2)

const Content = preload("res://content.gd")
const Legacy = preload("res://legacy.gd")
const Map = preload("res://world/map.gd")
# Creature definitions live in data/creatures.json, names in data/names.json,
# dens on the workshop tiles. While the old map is the world its dens come
# first, from creatures.json, in a fixed order (town dens, rat nests, east
# dens).
static var CREATURES: Dictionary = Content.data("creatures")
static var RAT: Dictionary = CREATURES.rat.kind
static var NESTS: Array = CREATURES.rat.dens
static var BRISTLEBACK: Dictionary = CREATURES.bristleback.kind
const CONTACT := 1.25
static var HOMES: Array = CREATURES.bristleback.dens
static var EAST_DENS: Array = CREATURES.bristleback.east_dens
const NORTH := Vector2(0,1)
# How far a creature from a wild den roams on patrol.
const WILD_REACH := 5.4
# Rats (and the old town's two bristleback dens) keep closer to home.
const YARD_REACH := 2.75

class Creature:
	var home: Vector2
	var point: Vector2
	var definition: Dictionary
	var health: int
	var dead_time := 0.0
	var clock := 0.0
	var habitat: Vector2
	var den: Vector2
	var returning := false
	var patrol_goal: Vector2
	var pause := 0.0
	var leg := 0
	var quarry := ""
	var contributors := {}
	var bites := {}
	var alert := false
	# Client only. Outside the server's interest radius for this viewer.
	var hidden := false
	# Placed by a den marker on a workshop tile (world/map.gd), not by
	# creatures.json. The old town's spawn rules don't apply to it.
	var tile := false
	# From a wild den (every tile den, and the old map's eastern dens): roams
	# WILD_REACH on patrol and does not shuffle aside while standing still.
	var wild := false
	# The same number on every client and the server for as long as its den
	# exists: from the tile, the den marker's name and its place in the den,
	# so a den added in one tile does not renumber the rest. Snapshots
	# address creatures by it. Never 0.
	var id := 0
	var cooldown: float
	var lunge := 0.0
	var flash := 0.0
	var facing := Vector2(0,-1)
	func _init(kind: Dictionary, start: Vector2):
		definition = kind
		health = kind.health
		cooldown = kind.get("wake_delay",0.0)
		home = start
		habitat = start
		den = start
		point = home
		reset_patrol()

	func reset_patrol():
		patrol_goal = home
		pause = 1.4+fposmod(home.x*.71+home.y*.17,2.2)

	# One fixed-width block per actor in roster order, without Variant
	# headers per field. Only presentation timers lose double precision.
	const WIDTH := 9

	func pack_into(data: PackedFloat32Array, offset: int):
		data[offset] = point.x
		data[offset+1] = point.y
		data[offset+2] = facing.x
		data[offset+3] = facing.y
		data[offset+4] = health
		data[offset+5] = float(alert)
		data[offset+6] = flash
		data[offset+7] = lunge
		data[offset+8] = dead_time

	func read_from(data: PackedFloat32Array, offset: int):
		point = Vector2(data[offset],data[offset+1])
		facing = Vector2(data[offset+2],data[offset+3])
		health = int(data[offset+4])
		alert = data[offset+5]!=0
		flash = data[offset+6]
		lunge = data[offset+7]
		dead_time = data[offset+8]

var spiders: Array[Creature] = []
var actors: Array[Creature] = []
var spawn_rng := RandomNumberGenerator.new()
var rng := RandomNumberGenerator.new()
var care = preload("res://care.gd").new()
var player := Player.new()
var motion: Motion
var engaged: Creature
var events: Array[String] = []
var message_time := 0.0

func _init(map_motion: Motion = Motion.new()):
	motion = map_motion
	var map = Map.shared()
	if not map.tiled():
		for home in HOMES:
			spiders.append(Creature.new(BRISTLEBACK,home))
		actors.append_array(spiders)
		for nest in NESTS:
			var rat := Creature.new(RAT,nest)
			rat.clock = nest.x*2.7
			actors.append(rat)
		# Append so all existing actor IDs, including the five rats, stay stable.
		for den in EAST_DENS:
			var spider := Creature.new(BRISTLEBACK,den)
			spider.wild = true
			actors.append(spider)
			spiders.append(spider)
		for i in actors.size():
			actors[i].id = i+1
	# Then the den markers on workshop tiles, in tile order. Identical on
	# every client and the server because they read the same baked files.
	var used := {}
	for den in map.dens:
		if not CREATURES.has(den.creature) or not den.at.is_finite():
			continue
		var kind: Dictionary = CREATURES[den.creature].kind
		var count := clampi(den.count,1,12)
		for i in count:
			var creature := Creature.new(kind,den_home(den,kind,i,count))
			creature.tile = true
			# Rats keep to their yard and shuffle aside like the old town's;
			# everything else roams like the old eastern dens.
			creature.wild = kind!=RAT
			creature.id = stable_id("%s/%s/%d" % [Map.tile_name(den.tile),den.name,i],used)
			if kind==RAT:
				creature.clock = den.at.x*2.7+i
			actors.append(creature)
			if kind!=RAT:
				spiders.append(creature)

# Several creatures from one den don't share one spot: they live on a small
# ring around the marker (rats about 1.8 m out, bristlebacks about 3.8 m),
# as the old rat yard's five nests did. A ring spot on blocked ground falls
# back to the marker itself.
func den_home(den: Dictionary,kind: Dictionary,i: int,count: int) -> Vector2:
	if count==1:
		return den.at
	var turn: float = (str(den.name).hash() & 1023)/1024.0
	var p: Vector2 = den.at+Vector2.from_angle((turn+float(i)/count)*TAU)*kind.spread*1.6
	return p if motion.clear_spot(p) else den.at

# A positive 31-bit number from a den's name. Two dens hashing alike (very
# rare) are told apart in roster order, which every peer shares.
static func stable_id(text: String,used: Dictionary) -> int:
	var id := text.hash() & 0x7FFFFFFF
	while id==0 or used.has(id) or id<=64:
		id = (id*31+7) & 0x7FFFFFFF
	used[id] = true
	return id

# Creature id -> place in actors, for reading snapshots.
static func index_of_ids(list: Array) -> Dictionary:
	var out := {}
	for i in list.size():
		out[list[i].id] = i
	return out

# Sample around the original habitat, never the last kill or the player.
func spawn_point(s: Creature) -> Vector2:
	for attempt in 32:
		var distance: float = sqrt(spawn_rng.randf())*s.definition.spread
		var p := s.habitat+Vector2.from_angle(spawn_rng.randf()*TAU)*distance
		if s.tile:
			pass
		elif s.definition==RAT:
			# Leave room for short foraging runs inside the ruined walls.
			if not Legacy.YARD.has_point(p):
				continue
		elif Legacy.on_road(p):
			continue
		if not motion.clear_spot(p):
			continue
		var occupied := false
		for other in actors:
			if other!=s and other.health>0 and p.distance_to(other.point)<s.definition.radius+other.definition.radius+.25:
				occupied = true
				break
		if not occupied:
			return p
	# A crowded habitat must still repopulate on time.
	return motion.resume(s.habitat)

func place_creature(s: Creature):
	s.bites.clear()
	s.contributors.clear()
	s.quarry = ""
	s.den = spawn_point(s)
	s.home = s.den
	s.reset_patrol()
	s.returning = false
	s.point = s.den
	s.health = s.definition.health
	s.alert = false
	s.cooldown = s.definition.get("wake_delay",0.0)
	s.dead_time = 0
	s.flash = 0
	s.lunge = 0

func populate():
	# Only placements from this population should affect separation.
	for s in actors:
		s.health = 0
	for s in actors:
		place_creature(s)

func advance_respawn(s: Creature,dt: float):
	s.dead_time += dt
	if s.dead_time+1e-8>=s.definition.respawn:
		place_creature(s)

func log_event(message: String):
	events.append(message)
	if events.size()>3:
		events.pop_front()
	message_time = 4

# Patrol by short out-and-back forays. Sample an open segment before
# committing, so a spider never plans to walk through a hedge or river.
# Den coordinates vary at spawn. No patrol consumes combat or spawn rolls.
func patrol(s: Creature,dt: float):
	if s.pause>0:
		s.pause -= dt
		return
	if s.point.distance_squared_to(s.patrol_goal)<.003:
		if s.patrol_goal!=s.home:
			s.patrol_goal = s.home
			s.pause = 1.15
			return
		# Wild dens (every workshop den, and the old map's eastern dens) roam wider.
		var reach := WILD_REACH if s.wild else YARD_REACH
		for attempt in 6:
			s.leg += 1
			var a := s.home.x*1.73+s.home.y*.61+s.leg*2.4
			var goal := s.home+Vector2.from_angle(a)*reach*(.86+.14*cos(a*3))
			var open := true
			for i in range(1,17):
				if not motion.clear_spot(s.home.lerp(goal,i/16.0)):
					open = false
					break
			if open:
				s.patrol_goal = goal
				break
		if s.patrol_goal==s.home:
			s.pause = 1
			return
	var before := s.point
	move_creature(s,s.patrol_goal,s.definition.patrol_speed*dt)
	if before.is_equal_approx(s.point):
		s.patrol_goal = s.home
		s.pause = .75
	elif s.patrol_goal==s.home and s.point.distance_squared_to(s.home)<.003:
		s.pause = 1.5

func advance_creature(s: Creature, dt: float):
	var kind := s.definition
	s.flash = maxf(0,s.flash-dt)
	s.lunge = maxf(0,s.lunge-dt)
	s.clock += dt
	if kind == RAT:
		# Short foraging dashes between pauses. Never consume combat rolls.
		var beat := floorf(s.clock/1.8)
		s.home = s.den + Vector2.from_angle(beat*2.4)*.72
		# Foraging has no threat state, pursuit or bite roll.
		move_creature(s,s.home,kind.return_speed*dt)
		return
	var distance := s.point.distance_to(motion.point)
	if s.alert and (motion.point.distance_to(s.home)>kind.leash or distance>kind.give_up_distance):
		s.alert = false
		s.reset_patrol()
		s.returning = true
		log_event("The %s retreats." % kind.name)
	elif not s.alert and distance<kind.aggro_radius and motion.point.distance_to(s.home)<kind.wake_leash:
		s.alert = true
		s.cooldown = kind.wake_delay
		log_event("A %s stirs." % kind.name)
	if not s.alert and kind.has("patrol_speed") and s.health==kind.health and not s.returning:
		patrol(s,dt)
		return
	var goal: Vector2 = motion.point if s.alert else s.home
	if s.alert:
		s.cooldown = maxf(0,s.cooldown-dt)
		s.facing = s.point.direction_to(goal)
	if not s.alert or distance>CONTACT:
		var step: float = minf(kind.chase_speed*dt,maxf(0,distance-CONTACT)) if s.alert else kind.return_speed*dt
		move_creature(s,goal,step)
	if not s.alert and s.point.distance_to(s.home)<.1:
		s.health = kind.health
		s.returning = false
		s.bites.clear()
		s.contributors.clear()

func move_creature(s: Creature,goal: Vector2,step: float):
	if goal==s.point and s.wild:
		return
	var next := s.point.move_toward(goal,step)
	if not s.alert and step < goal.distance_to(s.point):
		s.facing = s.point.direction_to(goal)
	for other in actors:
		var spacing: float = s.definition.radius + other.definition.radius
		if other != s and other.health>0 and next.distance_to(other.point)<spacing:
			next = other.point + other.point.direction_to(next)*spacing
	if next != s.point:
		s.point = motion.constrain(s.point,next)

func bite(s: Creature, direction: Vector2):
	s.cooldown = s.definition.bite_interval
	s.lunge = .28
	var guard := player.balance/player.capacity
	var exposure := (1-player.facing.dot(direction))*.5
	if rng.randf()<.06+.24*guard*(1-exposure)+player.dodge:
		log_event("You evade the bite.")
		return
	var damage: float = (s.definition.damage-s.definition.guard_reduction*guard)*(1+.4*exposure)
	player.health = maxf(0,player.health-damage)
	if player.health<=0:
		player.blow = damage
		player.mending = 0
		care.release()
	player.flash = .2
	log_event("You fall." if player.health<=0 else "The %s bites you." % s.definition.name)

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
		for s in actors:
			if s.health<=0:
				advance_respawn(s,dt)
		return
	var intent := prepare(heading,active,dt)
	contact(intent,dt,true)
	strike()
	retaliate()

func prepare(heading: Vector2,active: bool,dt: float) -> Vector2:
	_move(heading,active,dt)
	care.advance(player,dt)
	player.flash = maxf(0,player.flash-dt)
	message_time -= dt
	player.cooldown = maxf(0,player.cooldown-dt)
	player.balance = minf(player.capacity,player.balance+player.recovery*dt)
	return orient(heading,active)

# Prediction and the server turn from the same intent, even at a solid body.
func orient(heading: Vector2,active: bool) -> Vector2:
	# Releasing the toggle preserves momentum. Active braking cancels intent.
	var intent: Vector2 = heading if active else motion.velocity
	if not intent.is_zero_approx():
		player.facing = intent.normalized()
	return intent

func contact(intent: Vector2,dt: float,advance:=false):
	var best := .55
	var target: Creature
	for s in actors:
		if s.health<=0:
			if advance:
				advance_respawn(s,dt)
			continue
		if advance:
			advance_creature(s,dt)
		var direction: Vector2 = s.point-motion.point
		# A small rat can slip past a stationary traveler. Keep swing reach
		# independent of body clearance so pursuing a tiny target is forgiving.
		if s.definition==RAT:
			if direction.length()<.55 and intent.dot(direction)>0:
				motion.point = motion.constrain(motion.point,s.point-direction.normalized()*.55)
		elif direction.length()<CONTACT:
			motion.point = motion.constrain(motion.point,s.point-direction.normalized()*CONTACT)
		var score := player.facing.dot(direction.normalized())
		if s == engaged:
			score += .09
		if direction.length()<=CONTACT+.14 and score>best and not intent.is_zero_approx():
			target = s
			best = score
	engaged = target
	player.exhausted = target!=null and player.balance<player.swing_cost

func strike(who:="",tick:=0):
	var target := engaged
	if target and target.health>0 and player.cooldown<=0 and not player.exhausted:
		player.swing_direction = motion.point.direction_to(target.point)
		player.balance -= player.swing_cost
		player.cooldown = Player.INTERVAL
		if rng.randf()<player.miss:
			log_event("Your swing misses.")
		else:
			if who:
				target.contributors[who] = tick
				if target.definition!=RAT and target.point.distance_to(motion.point)<=CONTACT+.14:
					target.quarry = who
			var damage := 2 if player.bonus_hit>0 and rng.randf()<player.bonus_hit else 1
			target.health = maxi(0,target.health-damage)
			target.flash = .16
			if target.health==0:
				engaged = null
				log_event("The %s falls." % target.definition.name)
				defeated.emit(target.definition,target.point)
			else:
				log_event("You strike the %s." % target.definition.name)

func retaliate(who:="",tick:=0):
	for s in actors:
		if s.quarry==who and s.health>0 and s.alert and s.cooldown<=0 and s.point.distance_to(motion.point)<CONTACT+.12:
			var before := player.health
			bite(s,motion.point.direction_to(s.point))
			if who and before-player.health>=care.MIN_SUPPORT:
				# Further bites may land before the first eight Health flow back.
				if not s.bites.has(who) or tick-s.bites[who].tick>600:
					s.bites[who] = {"tick":tick,"aid":{}}
				s.bites[who].tick = tick
			if player.health<=0:
				motion.velocity = Vector2.ZERO
				return
