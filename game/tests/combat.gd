extends SceneTree

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const DT := 1.0/60
var world = Motion.new()
var fight
var failures := 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

# Fixtures by den name (0.39): ReedSouth and ReedPond hold one plain
# bristleback each, HighNorth a pale one; the malt yard granary rats.
func reset():
	fight = Encounter.new(world)
	fight.rng.seed = 123
	world.point = fight.at_den("ReedSouth").home - Vector2.RIGHT*Encounter.CONTACT
	world.velocity = Vector2.ZERO

func tick(heading:=Vector2.ZERO, active:=false):
	fight.step(heading,active,DT)

# Open grass three and a half metres west of the first bristleback's den,
# as the old road was from its den.
func roadside() -> Vector2:
	return fight.at_den("ReedSouth").home+Vector2(-3.6,0)

func check_neighbors():
	reset()
	world.point = roadside()
	for i in 2:
		var spider = fight.at_den(["ReedSouth","ReedPond"][i])
		spider.home = world.point + Vector2(1.04,.75 if i==0 else -.75)
		spider.point = spider.home
	tick(Vector2.RIGHT.rotated(-.12),true)
	check(fight.engaged==fight.at_den("ReedPond"),"better aligned second target")
	check(fight.at_den("ReedPond").health==4 and fight.at_den("ReedSouth").health==5,"only selected target struck")
	tick(Vector2.RIGHT.rotated(.03),true)
	check(fight.engaged==fight.at_den("ReedPond"),"small aim change retains second target")
	tick(Vector2.RIGHT.rotated(.35),true)
	check(fight.engaged==fight.at_den("ReedSouth"),"deliberate turn switches target")

func check_independence():
	var first := Encounter.new()
	var second := Encounter.new()
	first.rng.seed = 123
	second.rng.seed = 123
	first.motion.point = first.at_den("ReedSouth").home - Vector2.RIGHT*Encounter.CONTACT
	first.step(Vector2.RIGHT,true,DT)
	check(first.player.balance==69 and second.player.balance==100,"independent Balance")
	check(first.at_den("ReedSouth").health==4 and second.at_den("ReedSouth").health==5,"independent creature health")
	check(second.motion.point==Motion.START and second.events.is_empty(),"independent motion and events")
	second.motion.point = second.at_den("ReedSouth").home - Vector2.RIGHT*Encounter.CONTACT
	second.step(Vector2.RIGHT,true,DT)
	check(first.rng.state==second.rng.state and first.events==second.events,"independent seeded rolls")

func check_wildlife():
	reset()
	var rat = fight.at_den("MaltYardRats",2)
	var start: Vector2 = rat.den
	world.point = start
	var rolls: int = fight.rng.state
	for i in 600:
		tick()
		check(not rat.alert and rat.lunge==0,"no rat aggression")
	check(rat.point!=start and world.point==start,"forage without pushing player")
	check(fight.player.health==100 and fight.rng.state==rolls and fight.events.is_empty(),"quiet rat yard")
	reset()
	var spider = fight.at_den("ReedSouth")
	world.point = spider.home + Vector2.LEFT*(spider.definition.aggro_radius+.1)
	tick()
	check(not spider.alert,"outside a spider's notice")
	world.point = spider.home + Vector2.LEFT*(spider.definition.aggro_radius-.1)
	tick()
	check(spider.alert and spider.point!=spider.home,"spider pursues from just inside it")
	reset()
	world.point = roadside()
	for i in 180:
		tick()
	check(fight.at_den("ReedSouth").alert and fight.player.health<100,"lingering on road invites bites")

func _initialize():
	check_wildlife()
	check_neighbors()
	check_independence()
	reset()
	for i in 100:
		tick()
	check(fight.player.balance==100 and fight.at_den("ReedSouth").health==5,"no idle swings")
	reset()
	tick(Vector2.RIGHT,true)
	check(fight.player.balance==69,"initial swing")
	for i in 50:
		tick(Vector2.RIGHT,true)
	check(fight.player.balance>78,"fixed interval")
	tick(Vector2.RIGHT,true)
	check(fight.player.balance<50,"second swing under contact pressure")
	var waited := false
	for i in 600:
		tick(Vector2.RIGHT,true)
		waited = waited or fight.player.exhausted
		if fight.at_den("ReedSouth").health<=0:
			break
	check(waited and fight.at_den("ReedSouth").health<=0 and fight.player.health>0,"exhaustion and recovery")
	check(fight.player.balance>=0,"no debt")
	reset()
	world.velocity = Vector2.RIGHT*4
	tick()
	check(fight.player.balance<100,"coast attacks")
	for heading in [Vector2.ZERO,Vector2.LEFT]:
		reset()
		world.velocity = Vector2.RIGHT*4
		tick(heading,true)
		check(fight.player.balance==100,"brake or steer away")
	reset()
	world.velocity = Vector2.RIGHT*2
	fight.player.cooldown = .5
	for i in 60:
		tick()
	check(fight.player.balance==100,"no delayed swing after coast")
	reset()
	fight.player.balance = 30.7
	tick(Vector2.RIGHT,true)
	check(fight.player.exhausted and fight.player.cooldown==0,"insufficient balance")
	tick(Vector2.RIGHT,true)
	check(fight.player.cooldown>0,"resume once affordable")
	reset()
	tick(Vector2.RIGHT,true)
	var start: Vector2 = world.point
	for i in 60:
		tick(Vector2.RIGHT.rotated(.18),true)
	check(world.point.distance_to(start)<.02 and fight.player.balance<55,"small drift holds contact")
	tick(Vector2.UP,true)
	check(fight.engaged==null,"sideways steering releases grip")
	reset()
	tick(Vector2.RIGHT,true)
	tick(Vector2.ZERO,true)
	check(fight.engaged==null,"braking releases grip")
	reset()
	tick(Vector2.RIGHT,true)
	tick(Vector2.LEFT,true)
	check(fight.engaged==null,"retreat releases grip")
	var saw_miss := false
	for i in 100:
		reset()
		fight.rng.seed = i
		tick(Vector2.RIGHT,true)
		if fight.at_den("ReedSouth").health==5:
			saw_miss = fight.player.balance==69
			break
	check(saw_miss,"miss still costs balance")
	reset()
	# It runs after you now, as fast as you, until it is out of breath (0.77).
	for i in 900:
		tick(Vector2.LEFT,true)
	check(not fight.at_den("ReedSouth").alert,"pursuit ends")
	var spider = fight.at_den("ReedSouth")
	# Near enough that it stays up, far enough that it lets them be.
	world.point = spider.home+Vector2.LEFT*40
	world.velocity = Vector2.ZERO
	var returned := false
	var resumed := false
	for i in 2400:
		tick()
		var radius: float = spider.point.distance_to(spider.home)
		if radius<.1:
			returned = true
		if returned and radius>1.5:
			resumed = true
	check(returned and resumed,"returns home and resumes patrol")
	var wild = fight.at_den("HighNorth")
	var farthest := 0.0
	var rolls = fight.rng.state
	for i in 1200:
		fight.advance_creature(wild,DT)
		farthest = maxf(farthest,wild.point.distance_to(wild.home))
	check(farthest>3 and farthest<=wild.definition.patrol_reach+.1 and rolls==fight.rng.state,"bounded roaming without combat rolls")
	reset()
	for i in 1800:
		tick()
	check(fight.player.health==0,"fall without retaliation")
	# Over Tollboard Bridge on the East Road, as once over the old road bridge.
	reset()
	var bridge := Vector2(910,608)
	world.point = bridge
	for i in 460:
		tick(Vector2.RIGHT,true)
	check(world.point.x>bridge.x+43 and fight.player.health==100 and fight.player.balance==100,"full speed road crossing")
	print("Combat checks, failures = ", failures)
	quit(failures)
