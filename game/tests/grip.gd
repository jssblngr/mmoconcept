# Keeping to whoever one presses on (0.117, grip.gd): a creature, a friend under one's hand,
# and the cursor on somebody close by. That whoever runs by or steers away is free, and that
# the server and a client's own steps come to the same.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/grip.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Prediction = preload("res://prediction.gd")
const Protocol = preload("res://protocol.gd")
const Places = preload("res://tests/places.gd")
const Care = preload("res://care.gd")
const Grip = preload("res://grip.gd")
const DT := 1.0/60
class Pointed extends "res://coast.gd":
	var hand := Vector2.INF
	func cursor() -> Vector2:
		return hand if hand.is_finite() else get_viewport().get_visible_rect().size*.5

var failures := 0
var ground := Motion.new()

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	creature()
	friend()
	between()
	foreseen()
	sought()
	await pointed()
	print("Grip checks, failures = ",failures)
	quit(failures)

# ------------------------------------------------------------ a creature

var fight
var foe
func stand(from: Vector2):
	fight = Encounter.new(ground)
	fight.rng.seed = 5
	foe = fight.at_den("ReedSouth")
	foe.point = Places.OPEN
	foe.home = foe.point
	fight.only([foe])
	fight.invincible = true
	ground.point = foe.point+from
	ground.velocity = Vector2.ZERO

# Steers one way for so long. How much of it they were at the creature.
func lean(way: Vector2,ticks: int) -> float:
	var at_it := 0
	for i in ticks:
		foe.health = 5
		fight.step(way,true,DT)
		at_it += int(fight.engaged==foe)
	return at_it/float(ticks)

func creature():
	for degrees in [0,20,-20,35,-35]:
		stand(Vector2.LEFT*1.26)
		lean(Vector2.RIGHT,20)
		var held := lean(Vector2.RIGHT.rotated(deg_to_rad(degrees)),240)
		check(held>.99,"%d degrees to the side keeps them at it (%.2f)" % [degrees,held])
	for degrees in [75,-75,120]:
		stand(Vector2.LEFT*1.26)
		lean(Vector2.RIGHT,20)
		lean(Vector2.RIGHT.rotated(deg_to_rad(degrees)),30)
		check(fight.engaged==null and ground.point.distance_to(foe.point)>1.6,"%d degrees leads away (%.2f m)" % [degrees,ground.point.distance_to(foe.point)])
	stand(Vector2.LEFT*1.26)
	lean(Vector2.RIGHT,20)
	lean(Vector2.ZERO,10)
	check(fight.engaged==null and ground.velocity.is_zero_approx(),"the middle stops them")
	# At a run, past its side and not into it.
	for side in [-1.0,1.0]:
		stand(Vector2(-4,1.3*side))
		ground.velocity = Vector2.RIGHT*6.5
		foe.alert = false
		foe.cooldown = 99
		var slowest := INF
		for i in 70:
			foe.point = Places.OPEN
			fight.step(Vector2.RIGHT,true,DT)
			slowest = minf(slowest,ground.velocity.x)
		check(ground.point.x>foe.point.x+2.5 and slowest>5.5,"running by isn't caught (%.1f m on, %.1f m/s)" % [ground.point.x-foe.point.x,slowest])

# ------------------------------------------------------------ a friend

var w
var healer
var hurt
func pair():
	w = World.new(Motion.new())
	w.join("June",2)
	w.join("May",3)
	healer = w.people.June
	hurt = w.people.May
	healer.book.profession = "Healer"
	healer.book.apply_training()
	healer.book.stone = true
	healer.fight.motion.point = Places.OPEN
	hurt.fight.motion.point = Places.OPEN+Vector2(.82,0)
	hurt.fight.player.health = 30

func press(way: Vector2,ticks: int,active:=true) -> int:
	var flowed := 0
	for i in ticks:
		w.steer(healer,healer.sequence+1,way,active)
		w.step()
		flowed += int(healer.fight.care.last_amount>0)
	return flowed

func friend():
	pair()
	check(press(Vector2.RIGHT.rotated(deg_to_rad(45)),60)==0,"a hand isn't laid on somebody they don't steer at")
	pair()
	press(Vector2.RIGHT,30)
	for degrees in [25,-45,50]:
		check(press(Vector2.RIGHT.rotated(deg_to_rad(degrees)),90)==90,"%d degrees to the side goes on mending" % degrees)
	check(press(Vector2.RIGHT.rotated(deg_to_rad(80)),3)==0,"and 80 doesn't")
	press(Vector2.RIGHT.rotated(deg_to_rad(80)),30)
	check(healer.fight.care.target==0 and healer.fight.motion.point.distance_to(hurt.fight.motion.point)>1.3,"they can leave")
	# Somebody who fights is never still. Two metres a second, one way and the other.
	pair()
	press(Vector2.RIGHT*.3,30)
	var flowed := 0
	var furthest := 0.0
	for i in 480:
		hurt.fight.player.health = 30
		hurt.fight.motion.point += Vector2.from_angle(i/60*1.9)*2.0*DT
		flowed += press(Vector2.RIGHT*.3 if healer.fight.motion.point.x<hurt.fight.motion.point.x-.3 else healer.fight.motion.point.direction_to(hurt.fight.motion.point)*.3,1)
		furthest = maxf(furthest,healer.fight.motion.point.distance_to(hurt.fight.motion.point))
	check(flowed>430 and furthest<Care.REACH+Care.KEEPS+.1,"they keep up with somebody who moves about (%d of 480, %.2f m at most)" % [flowed,furthest])
	# A slip, and a longer one.
	for slip in [[.25,0],[.6,20]]:
		pair()
		press(Vector2.RIGHT,40)
		var there: Vector2 = hurt.fight.motion.point
		hurt.fight.motion.point += Vector2(0,2.5)
		check(press(Vector2.RIGHT,roundi(slip[0]*60))==0,"nobody is mended from further off than that")
		healer.fight.motion.point = there-Vector2(.82,0)
		hurt.fight.motion.point = there
		check(absi(30-press(Vector2.RIGHT,30)-slip[1])<=3,"%.2f seconds apart" % slip[0])
	# The cursor across the middle for a moment.
	pair()
	press(Vector2.RIGHT,40)
	check(press(Vector2.ZERO,8)==0 and press(Vector2.RIGHT,20)==20,"the middle stops it, and it goes on from there")
	press(Vector2.ZERO,30)
	check(healer.fight.care.target==0,"and ends it")
	# Letting go is letting go.
	press(Vector2.RIGHT,40)
	press(Vector2.RIGHT,1,false)
	check(healer.fight.care.target==0 and not healer.fight.care.at.is_finite(),"a click ends it at once")
	# When they are well the hand stays, and the next wound takes as long as the first.
	pair()
	hurt.fight.player.health = 99.5
	press(Vector2.RIGHT,60)
	check(hurt.fight.player.health==100 and healer.fight.care.target!=0,"the hand stays on whoever is well")
	press(Vector2.RIGHT.rotated(.8),60)
	check(healer.fight.motion.point.distance_to(Places.OPEN)<.1,"and they keep their place")
	hurt.fight.player.health = 50
	check(press(Vector2.RIGHT,22)==0 and press(Vector2.RIGHT,10)>=8,"the next wound begins afresh")
	# A game master who goes unseen is felt by nobody.
	hurt.fight.player.health = 100
	press(Vector2.RIGHT,5)
	var on_them: bool = healer.fight.care.target==hurt.fight.get_instance_id()
	w.hide(hurt)
	press(Vector2.RIGHT,1)
	check(on_them and healer.fight.care.target==0 and not healer.fight.care.at.is_finite(),"no hand stays on somebody unseen")
	w.show(hurt)
	hurt.fight.motion.point = Places.OPEN+Vector2(.82,0)
	healer.fight.motion.point = Places.OPEN
	# Another, when they are clearly meant.
	w.join("Rook",4)
	var other = w.people.Rook
	other.fight.player.health = 30
	hurt.fight.player.health = 30
	healer.fight.motion.velocity = Vector2.ZERO
	other.fight.motion.point = healer.fight.motion.point+Vector2.from_angle(1.15)*.85
	press(Vector2.from_angle(.35),30)
	check(healer.fight.care.target==hurt.fight.get_instance_id(),"half way is still the first")
	press(Vector2.from_angle(1.15),40)
	check(healer.fight.care.target==other.fight.get_instance_id(),"and the other, when steered at")
	w.leave("Rook")
	press(Vector2.from_angle(1.15),1)
	check(healer.fight.care.target==0 and not healer.fight.care.at.is_finite(),"nobody holds on to somebody who has gone")

# A creature stands between a healer and somebody hurt: they get round it, where somebody
# who only fights is held to it.
func between():
	for needed in [true,false]:
		pair()
		var beast = w.habitat.at_den("ReedSouth")
		beast.point = Places.OPEN+Vector2(1.3,0)
		beast.home = beast.point
		beast.alert = false
		hurt.fight.motion.point = beast.point+Vector2(1.1,1.1)
		if not needed:
			hurt.fight.player.health = 100
		var flowed := 0
		for i in 150:
			beast.health = 5
			beast.cooldown = 99
			beast.point = beast.home
			healer.fight.player.health = 100
			flowed += press(healer.fight.motion.point.direction_to(hurt.fight.motion.point),1)
		if needed:
			check(flowed>60,"round a creature to somebody hurt (%d)" % flowed)
		else:
			check(healer.fight.engaged==beast,"and otherwise they stay and fight")

# ------------------------------------------------------------ the client

# A client 100 ms away. way: how they steer, by where they and the other are. each: what
# happens besides, every step. What it is put right by at most.
func played(way: Callable,each: Callable,ticks: int) -> float:
	var client = Encounter.new(Motion.new(),false)
	client.actors = w.habitat.actors
	var prediction = Prediction.new()
	prediction.accept(client,sent_to(),"June")
	var inputs := []
	var frames := []
	var most := 0.0
	for t in ticks:
		each.call(t)
		var heading: Vector2 = way.call(client.motion.point)
		prediction.predict(client,heading,true)
		inputs.append([t+3,prediction.sequence,heading])
		while inputs and inputs[0][0]<=t:
			var input: Array = inputs.pop_front()
			w.steer(healer,input[1],input[2],true)
		w.step()
		if t%3==2:
			frames.append([t+3,sent_to()])
		while frames and frames[0][0]<=t:
			prediction.accept(client,frames.pop_front()[1],"June")
			most = maxf(most,prediction.correction)
	return most

func sent_to() -> Array:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(healer),w.habitat.actors),Encounter.index_of_ids(w.habitat.actors))

func foreseen():
	# On a friend, lightly and somewhat to one side, as with the cursor near them. They
	# walk off.
	pair()
	var way := func(_here): return Vector2.RIGHT.rotated(.5)*.3
	var most := played(way,func(t):
		hurt.fight.player.health = 30
		if t>120:
			hurt.fight.motion.point += Vector2(2*DT,0),360)
	check(healer.fight.care.target!=0 and healer.fight.motion.point.distance_to(Places.OPEN)>6,"they go along (%.1f m)" % healer.fight.motion.point.distance_to(Places.OPEN))
	check(most<.2,"a client foresees being held to a friend (%.3f m)" % most)
	print("beside a friend who walks off, put right by %.3f m at most" % most)

func sought():
	pair()
	var client = Encounter.new(Motion.new(),false)
	client.actors = w.habitat.actors
	var prediction = Prediction.new()
	for health in [30.0,100.0]:
		hurt.fight.player.health = health
		w.step()
		prediction.accept(client,w.snapshot(healer),"June")
		prediction.predict(client,Vector2.RIGHT,true)
		check(client.care.seeks==(health<100),"a client knows when somebody near needs them (%d)" % health)
	hurt.fight.player.health = 30
	w.step()
	prediction.accept(client,w.snapshot(healer),"June")
	prediction.predict(client,Vector2.RIGHT,false)
	check(not client.care.seeks,"not while they stand")
	healer.book.stone = false
	w.step()
	prediction.accept(client,w.snapshot(healer),"June")
	prediction.predict(client,Vector2.RIGHT,true)
	check(not client.care.seeks,"nor without an ember")

# ------------------------------------------------------------ the cursor

func pointed():
	check(Grip.press(Vector2.ZERO,Vector2(.5,0),Vector2(.85,0)).is_equal_approx(Vector2(Grip.FIRM,0)),"on them is on them")
	check(Grip.press(Vector2.ZERO,Vector2(.3,0),Vector2(.85,0))==Vector2.ZERO,"and on oneself is still the middle")
	check(Grip.press(Vector2(0,.6),Vector2(0,3),Vector2(.85,0))==Vector2(0,.6),"and elsewhere is elsewhere")
	check(Grip.press(Vector2(.9,0),Vector2(4,0),Vector2(.85,0))==Vector2(.9,0),"and a run is a run")
	var scene := Pointed.new()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	await process_frame
	scene.clock.running = false
	scene.arrive(Places.OPEN)
	scene.fight.only([])
	scene.book.profession = "Healer"
	scene.book.apply_training()
	scene.book.stone = true
	check(scene.fight.care.equipped(scene.book),"an ember in hand")
	for way: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
		scene.arrive(Places.OPEN)
		scene.fight.care.release()
		scene.fight.player.spirit = 100
		scene.hurt_helper()
		scene.fight.player.spirit = 100
		scene.helper_at = scene.motion.point+way*.84
		scene.helper_hurt.motion.point = scene.helper_at
		scene.following = true
		var flowed := 0
		for i in 60:
			scene._process(DT)
			scene.place_camera(scene.hero.position)
			# The cursor right on them, as anybody would.
			scene.hand = scene.camera.unproject_position(scene.hero.position+Vector3(scene.helper_at.x-scene.motion.point.x,.85,scene.motion.point.y-scene.helper_at.y))
			scene._physics_process(DT)
			flowed += int(scene.fight.care.last_amount>0)
		check(flowed>30,"pointing at a friend %s mends them (%d of 60)" % [way,flowed])
	scene.hand = Vector2.INF
	for i in 40:
		scene._process(DT)
		scene.place_camera(scene.hero.position)
		scene._physics_process(DT)
	check(scene.fight.care.target==0 and scene.motion.velocity.length()<.1,"and the cursor on oneself stops (%s, %.2f m/s)" % [scene.fight.care.target,scene.motion.velocity.length()])
	scene.queue_free()
	await process_frame
