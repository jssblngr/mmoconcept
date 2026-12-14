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

func reset():
	fight = Encounter.new()
	fight.rng.seed = 123
	world.point = fight.spiders[0].home - Vector2.RIGHT*Encounter.CONTACT
	world.velocity = Vector2.ZERO

func tick(heading:=Vector2.ZERO, active:=false):
	fight.move(world,heading,active,DT)
	fight.step(world,heading,active,DT)

func _initialize():
	reset()
	for i in 100:
		tick()
	check(fight.balance==100 and fight.spiders[0].health==5,"no idle swings")
	reset()
	tick(Vector2.RIGHT,true)
	check(fight.balance==69,"initial swing")
	for i in 50:
		tick(Vector2.RIGHT,true)
	check(fight.balance>78,"fixed interval")
	tick(Vector2.RIGHT,true)
	check(fight.balance<50,"second swing under contact pressure")
	var waited := false
	for i in 600:
		tick(Vector2.RIGHT,true)
		waited = waited or fight.exhausted
		if fight.spiders[0].health<=0:
			break
	check(waited and fight.spiders[0].health<=0 and fight.health>0,"exhaustion and recovery")
	check(fight.balance>=0,"no debt")
	reset()
	world.velocity = Vector2.RIGHT*4
	tick()
	check(fight.balance<100,"coast attacks")
	for heading in [Vector2.ZERO,Vector2.LEFT]:
		reset()
		world.velocity = Vector2.RIGHT*4
		tick(heading,true)
		check(fight.balance==100,"brake or steer away")
	reset()
	world.velocity = Vector2.RIGHT*2
	fight.cooldown = .5
	for i in 60:
		tick()
	check(fight.balance==100,"no delayed swing after coast")
	reset()
	fight.balance = 30.7
	tick(Vector2.RIGHT,true)
	check(fight.exhausted and fight.cooldown==0,"insufficient balance")
	tick(Vector2.RIGHT,true)
	check(fight.cooldown>0,"resume once affordable")
	reset()
	tick(Vector2.RIGHT,true)
	var start: Vector2 = world.point
	for i in 60:
		tick(Vector2.RIGHT.rotated(.18),true)
	check(world.point.distance_to(start)<.02 and fight.balance<55,"small drift holds contact")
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
		if fight.spiders[0].health==5:
			saw_miss = fight.balance==69
			break
	check(saw_miss,"miss still costs balance")
	reset()
	for i in 240:
		tick(Vector2.LEFT,true)
	check(not fight.spiders[0].alert,"pursuit ends")
	for i in 240:
		tick()
	check(fight.spiders[0].point.distance_to(fight.spiders[0].home)<.1,"returns home")
	reset()
	for i in 1800:
		tick()
	check(fight.health==0,"fall without retaliation")
	reset()
	world.point = Vector2(50,22)
	for i in 460:
		tick(Encounter.NORTH,true)
	check(world.point.y>65 and fight.health==100 and fight.balance==100,"safe central road")
	print("Combat checks, failures = ", failures)
	quit(failures)
