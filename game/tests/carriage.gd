extends SceneTree

# Barrow's coach as it is drawn (0.70): that it rolls, turns, fills and empties, that he has
# hold of it, and what it costs. Pictures of it: tests/carriage_views.gd.
#   godot --headless --path game -s tests/carriage.gd
const Carriage = preload("res://carriage.gd")
const Haul = preload("res://haul.gd")
const Residents = preload("res://residents.gd")
const Coach = preload("res://coach.gd")
const DT := 1.0/60
var checks := 0
var failures := 0
var scene
var me: Dictionary = Residents.PEOPLE.carrier

class Flat:
	var slope := 0.0
	func at(x: float,y: float) -> Vector3:
		return Vector3(x,x*slope,-y)

func check(ok: bool,what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _initialize():
	go.call_deferred()

func go():
	parts()
	rolling()
	seated()
	await process_frame
	scene = load("res://coast.tscn").instantiate()
	scene.set_physics_process(false)
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	scene.folk.start(9.0)
	hands()
	down()
	gone()
	scene.queue_free()
	await process_frame
	print("Carriage: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func parts():
	var cart: Node = load(Carriage.CART).instantiate()
	var mesh: ArrayMesh = cart.find_children("*","MeshInstance3D",true,false)[0].mesh
	var made: Array = Carriage.apart(mesh)
	var corners: int = mesh.surface_get_array_index_len(0)
	check(made[0].surface_get_array_index_len(0)+made[1].surface_get_array_index_len(0)==corners,"nothing is lost between them")
	for i in 2:
		var kept: ArrayMesh = load([Carriage.BODY,Carriage.WHEELS][i])
		check(kept.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==made[i].surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"made from the cart as it is now, or run tools/looks/coach.gd")
	var box: AABB = made[1].get_aabb()
	check(absf(box.size.y-box.size.z)<.02 and absf(box.get_center().y)<.01 and absf(box.get_center().z)<.01 and absf(box.size.x-1.016)<.01,"the wheels go round their own middle: %s" % box)
	cart.free()
	for path in Carriage.files():
		check(ResourceLoader.exists(path),path+" is there")

func rolling():
	var coach := Carriage.new()
	root.add_child(coach)
	coach.build()
	var land := Flat.new()
	coach.hitch(Vector2.ZERO,Vector2.RIGHT,false)
	var at := Vector2.ZERO
	for i in 600:
		at.x += Haul.PLAN.pace*DT
		coach.follow(land,at,Vector2.RIGHT,true,false,DT)
	check(coach.axle.distance_to(at-Vector2(Carriage.REACH,0))<.01,"it follows him")
	check(absf(coach.rolled*Carriage.WHEEL*Carriage.SIZE-at.x)<.02,"and its wheels go as far round as it goes: %.2f of %.2f m" % [coach.rolled*Carriage.WHEEL*Carriage.SIZE,at.x])
	check(coach.global_basis.z.dot(Vector3.RIGHT)>.999 and coach.global_basis.y.y>.999 and absf(coach.global_basis.determinant()-1)<.001,"the right way up and round")
	# Round a bend the wheels cut the corner, as wheels do.
	for i in 300:
		at.y += Haul.PLAN.pace*DT
		coach.follow(land,at,Vector2(0,1),true,false,DT)
	check(coach.way.dot(Vector2(0,1))>.98,"round a corner")
	check(coach.axle.distance_to(at)-Carriage.REACH<.001,"never further from him than the shafts are long")
	# Turned round on the spot: slowly, and not through him.
	var most := 0.0
	for i in 420:
		var was: Vector2 = coach.way
		coach.follow(land,at,Vector2(0,-1),false,false,DT)
		most = maxf(most,absf(was.angle_to(coach.way)))
	check(coach.way.dot(Vector2(0,-1))>.999 and most<=Carriage.SWING*DT+.0001,"he brings it round (%.4f a step)" % most)
	# Uphill it leans back.
	land.slope = .2
	coach.hitch(Vector2.ZERO,Vector2.RIGHT,false)
	coach.follow(land,Vector2.ZERO,Vector2.RIGHT,false,false,DT)
	check(coach.global_basis.z.y>.17 and coach.global_basis.z.y<.21,"as steep as the road (%.2f)" % coach.global_basis.z.y)
	coach.free()

func seated():
	var n: int = Carriage.SEATS.size()+1
	var off: float = 100.0+Haul.PLAN.leaves/24.0
	check(Haul.aboard(0,true,off-2.0/24,n,0)==0,"two hours before he leaves nobody is on")
	var was := 0
	for i in 200:
		var now := Haul.aboard(0,true,off-1.2/24+i*1.2/24/200,n,0)
		check(now==was or now==was+1,"one at a time")
		was = now
	check(was==n,"and everybody by the time he leaves: %d" % was)
	check(Haul.aboard(900,true,off+.1,n,0)==n and Haul.aboard(900,false,off+1.1,n,0)==0,"full out, and empty home")
	check(Haul.aboard(Haul.LENGTH,true,100.99,n,0)==n and Haul.aboard(Haul.LENGTH,true,100.99,n,Haul.LETS_OFF*3)==n-3 and Haul.aboard(Haul.LENGTH,true,100.99,n,900)==0,"off again at the fort, one at a time")
	check(Haul.aboard(0,false,101.99,n,0)==0,"and nobody is on when he gets home")
	for pair in Haul.PLAN.odd:
		var on := Node3D.new()
		root.add_child(on)
		Carriage.sit(on,pair[1])
		var box: AABB = on.get_child(0).get_aabb()
		check(box.size.length()>.2 and box.position.y>=-.03,"%s can be seen: %s" % [pair[1],box.size])
		on.free()

func stand(day: float,short:={}) -> Vector2:
	scene.coach.vanish() if scene.coach.fight else null
	scene.coach.short = short
	scene.coach._look = 0
	scene.clock.day = day
	var at: Vector2 = Haul.point(short.s if short else Haul.when(day).s)
	scene.coach.step(DT,day,[at],{})
	scene.neighbors.day = day
	return at

func hands():
	var day := 100.0+9.0/24
	var at := stand(day)
	var actor = scene.neighbors.somebody("carrier")
	check(scene.neighbors.carts.keys()==["carrier"],"one coach in the world: %s" % [scene.neighbors.carts.keys()])
	for i in 240:
		day += DT/6000
		scene.coach.step(DT,day,[at],{})
		scene.neighbors.day = day
		scene.neighbors.animate(at,DT)
	var coach = scene.neighbors.carts.carrier
	check(coach.visible and me.walking,"he is on the road with it")
	var farthest := 0.0
	for i in 60:
		day += DT/6000
		scene.coach.step(DT,day,[at],{})
		scene.neighbors.animate(at,DT)
		for side in ["L","R"]:
			var rig: Skeleton3D = actor.skeleton
			var hand: Vector3 = rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Hand"+side)).origin
			farthest = maxf(farthest,hand.distance_to(coach.shaft(1.0 if side=="L" else -1.0)))
	check(farthest<.12,"with both hands on the shafts (%.2f m off at worst)" % farthest)
	check(coach.driver.gaze!=null or me.place.distance_to(at)>Haul.TURNS,"looking at whoever is there")
	var spent := Time.get_ticks_usec()
	for i in 300:
		coach.follow(scene.neighbors.ground,me.place,me.heading,true,false,DT)
	spent = Time.get_ticks_usec()-spent
	print("a step of the coach: %.0f microseconds" % (spent/300.0))
	check(spent/300.0<400.0,"which costs little")

func down():
	var day := 100.0+14.0/24
	var at := stand(day,{"since":day-1.5,"down":true,"s":1500.0,"out":true})
	for i in 30:
		scene.neighbors.animate(at,DT)
	var actor = scene.neighbors.actors.carrier
	var coach = scene.neighbors.carts.carrier
	check(actor.fallen==1.0,"he lies there")
	check(coach.driver.hold==0.0 and coach.back>Haul.ROLLS-.01,"and has let go of it")
	var rig: Skeleton3D = actor.skeleton
	var head: Vector3 = rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Head")).origin
	var front: Vector3 = coach.body.global_transform*((Vector3(0,.4,.23)-Carriage.AXLE)*Carriage.SIZE)
	check((head-front).dot(coach.global_basis.z)>.05,"not under it (%.2f m clear)" % (head-front).dot(coach.global_basis.z))
	# Up again.
	scene.coach.fight.player.health = 20
	for i in 240:
		day += DT/6000
		scene.coach.step(DT,day,[at],{})
		scene.neighbors.day = day
		scene.neighbors.animate(at,DT)
	check(actor.fallen==0.0 and coach.back==0.0 and coach.driver.hold>.95,"back on his feet, and at the shafts again (%.2f, %.2f, %.2f)" % [actor.fallen,coach.back,coach.driver.hold])

func gone():
	scene.neighbors.animate(Vector2(9000,9000),DT)
	scene.neighbors.look_round()
	check(not scene.neighbors.carts.has("carrier") and not scene.neighbors.actors.has("carrier"),"with nobody near there is no coach")
