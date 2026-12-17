extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
const Ground = preload("res://world/ground.gd")
const Book = preload("res://wardrobe.gd")
var failures := 0
var world
var fighter
var healer
var aid := 0.0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

# The Fighter walks a street route (tests/places.gd) to the goal, the
# Healer following; regroup first rests both until Spirit recovers.
func march(goal: Vector2,regroup := false):
	if regroup:
		fighter.halt()
		healer.halt()
		for i in 1380:
			world.step()
	var legs := Places.route(fighter.fight.motion,fighter.fight.motion.point,goal)
	check(not legs.is_empty(),"a route to %s" % goal)
	return walk_legs(legs)

func walk_legs(route: Array[Vector2]):
	var start: int = world.tick
	for n in route.size():
		var goal: Vector2 = route[n]
		# Turning points of a found route are passed within 0.6 m; the
		# destination itself within the old 0.21 m.
		var near := .21 if n==route.size()-1 else .6
		var allowance := maxi(1200,int(fighter.fight.motion.point.distance_to(goal)/6.5*60*2))
		for i in allowance:
			var here: Vector2 = fighter.fight.motion.point
			if goal.distance_to(here)<near:
				break
			var aim := goal
			for foe in fighter.fight.spiders:
				if foe.alert and foe.health>0 and foe.point.distance_to(here)<5:
					aim = foe.point
					break
			# Swap if a fight leaves the Healer directly in the way.
			var partner: Vector2 = healer.fight.motion.point
			if world.tick-fighter.pulled>=120 and here.distance_to(partner)<.95 and here.direction_to(partner).dot(here.direction_to(aim))>.25:
				world.pull(fighter)
				here = fighter.fight.motion.point
			world.steer(fighter,world.tick+1,here.direction_to(aim),true)
			world.steer(healer,world.tick+1,healer.fight.motion.point.direction_to(here),true)
			world.step()
			aid += healer.fight.care.last_amount
		if goal.distance_to(fighter.fight.motion.point)>near+.01:
			print("Partner ",healer.fight.motion.point)
			for foe in fighter.fight.spiders:
				if foe.alert: print("Pursuit ",foe.point,foe.health)
			check(false,"heading for %s stopped at %s with %s HP"%[goal,fighter.fight.motion.point,fighter.fight.player.health])
			return false
	print("Walk seconds ",(world.tick-start)/60.," HP ",fighter.fight.player.health," aid ",aid)
	return true

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var map = scene.motion
	# The cell index gives the same collisions as testing every circle and
	# straight run. The old map's own obstacles are gone; test the baked
	# circles around the town against a plain list of them in the same order.
	# Since 0.39 straight rows are pushed against as runs (map.segments) and
	# only the other circles one by one (map.loose); runs come first.
	var plain = preload("res://motion.gd").new()
	var local: Array[Vector3] = []
	for o in map.map.loose:
		if Vector2(o.x,o.y).distance_to(map.START)<170:
			local.append(o)
	var runs := []
	for s in map.map.segments:
		if Vector2(s.position.x,s.position.y).distance_to(map.START)<250 or Vector2(s.size.x,s.size.y).distance_to(map.START)<250:
			runs.append(s)
	plain.obstacles = local
	plain.walls = map.walls
	var tested := 0
	for o in map.map.circles:
		if Vector2(o.x,o.y).distance_to(map.START)>=170:
			continue
		tested += 1
		if tested%4!=1:
			continue
		var p: Vector2 = Vector2(o.x,o.y)+Vector2.RIGHT*o.z
		if p.distance_to(map.START)>150:
			continue
		var by_hand: Vector2 = plain.constrain(p,plain.resolve_lines(p-Vector2.RIGHT*.1,runs,p))
		check(map.constrain(p,p-Vector2.RIGHT*.1)==by_hand,"indexed collision")
	tested /= 4
	check(tested>200,"indexed collision sample")
	world = World.new(map)
	world.habitat.spawn_rng.seed = 351
	world.habitat.populate()
	for role in ["Fighter","Healer"]:
		world.join(role,world.people.size()+2)
		var g = world.people[role]
		g.fight.rng.seed = 123
		g.book.learn(g.fight.FORMS.rat)
		g.book.reviewing = role
		g.book.choose(role)
		g.fight.motion.point = map.START+Vector2(3,-1 if role=="Fighter" else 0)
	fighter = world.people.Fighter
	healer = world.people.Healer
	var b = fighter.book
	b.glints = 10
	check(not b.trade("loom","fern") and not b.change("white",false) and not b.change("hood",false),"restricted")
	check(healer.book.worn.Shirt=="white" and healer.book.bag.has("flax"),"recognition")
	for id in ["rust","oat","surf"]:
		check(b.trade("quay",id) and b.change(id,false),"separate slot "+id)
	for id in ["rust","oat","surf"]:
		check(b.change(id,true) and b.change(id,false),"stow and wear "+id)
	# The open water of the Wend at a latitude: [west edge, east edge].
	var water := func(y: float) -> Vector2:
		var west := 880.0
		while not map.map.blocked(Vector2(west,y)) and west<990: west += .25
		var east := west
		while map.map.blocked(Vector2(east,y)) or map.map.kind_at(Vector2(east,y))==Ground.DECK: east += .25
		return Vector2(west,east)
	var bridge: Vector2 = water.call(602.0)
	var deck := Vector2((bridge.x+bridge.y)*.5,608)
	var far_bank := Vector2(bridge.y+16,608)
	map.point = deck
	check(scene.bearing().contains("the Wend"),"bearings")
	scene.survey(true)
	scene.present(Vector2.ZERO,world.DT)
	check(not scene.hud.visible and not scene.bag_button.visible,"survey")
	scene.survey(false)
	check(scene.hud.visible and scene.bag_button.visible,"restore HUD")
	# Away from the crossings the Wend is solid: walking east at it from ten
	# metres out stops on the bank (the old map tested its channel).
	for y in [420.0,520.0,700.0]:
		var edge: Vector2 = water.call(y)
		check(not map.clear_spot(Vector2(edge.x+3,y)),"water")
		map.point = Vector2(edge.x-10,y)
		for i in 130:
			map.step(Vector2.RIGHT,true,world.DT)
		check(map.point.x<edge.x,"bank solid")
	# Tollboard Bridge's deck, Heron Steps' stones and the far bank.
	var steps_x := 900.0
	while map.map.kind_at(Vector2(steps_x,780))!=Ground.DECK and steps_x<990: steps_x += .25
	for p in [deck,Vector2(steps_x+.5,780),far_bank]:
		check(map.clear_spot(p) and map.resume(p)==p,"safe to resume")
	# Out past the first bristleback's den in Lowfold, over Tollboard Bridge,
	# a rest on the far bank, then on to Iri in the forest clearing.
	var iri: Vector2 = scene.Residents.PEOPLE.ash.place+Vector2(-1,0)
	var beast: Vector2 = map.resume(Places.first_beast(fighter.fight).home+Vector2(-3.6,0))
	if not march(beast) or not march(far_bank) or not march(iri,true):
		quit(1)
		return
	check(aid>8 and healer.fight.motion.point.distance_to(fighter.fight.motion.point)<3,"travel and heal")
	world.action(fighter,1,"meet","ash","")
	world.action(fighter,2,"answer","ash","What makes that red?")
	check("root" in b.visits,"learned")
	world.leave("Fighter")
	world.join("Fighter",4)
	fighter = world.people.Fighter
	b = fighter.book
	check("root" in b.visits and b.worn.Boots=="surf" and fighter.fight.motion.point.distance_to(iri)<1,"return to frame")
	# Allow space to turn around without pushing through a solid companion.
	healer.halt()
	for i in 22:
		world.steer(healer,world.tick+1,Vector2.DOWN,true)
		world.step()
	healer.halt()
	# Home by Heron Steps and the Highsward to Vey's door.
	if not march(Vector2(steps_x-16,780)) or not march(scene.Residents.PEOPLE.loom.place+Vector2(0,1.55)):
		quit(1)
		return
	world.action(fighter,3,"meet","loom","")
	for i in [4,5]:
		world.action(fighter,i,"answer","loom","root")
	check(b.bag.get("ember")==1 and b.change("ember",false) and b.change("hood",false),"return only once")
	check(b.trade("loom","fern"),"carrier access")
	var frame = bytes_to_var(var_to_bytes(world.snapshot()))
	check(frame[1].Fighter.slice(21,25)==["rust","oat","surf",true] and frame[1].Fighter[25]=="human","authoritative clothing")
	# The packed frame the fighter is sent (protocol.gd, 50 m around them):
	# the whole-world in-process frame grows with every den since 0.39.
	var sent: int = preload("res://protocol.gd").encode_snapshot(world.snapshot(fighter),world.habitat.actors).size()
	check(sent<=1392,"equipped pair with drops (%d bytes)" % sent)
	var prediction = preload("res://prediction.gd").new()
	check(prediction.accept(scene.fight,frame,"Fighter"),"packed snapshot")
	for i in world.habitat.actors.size():
		var source = world.habitat.actors[i]
		var copy = scene.fight.actors[i]
		check(source.point==copy.point and source.facing==copy.facing and source.alert==copy.alert and (source.health>0)==(copy.health>0) and copy.health<=1,"creature state (since 0.39 health is sent only as standing or fallen)")
		check(is_equal_approx(source.flash,copy.flash) and is_equal_approx(source.lunge,copy.lunge) and is_equal_approx(source.dead_time,copy.dead_time),"creature timers")
	b.save()
	var saved = Book.new()
	check(saved.restore(b.file) and saved.worn==b.worn and saved.hood and saved.bag==b.bag,"equipment reopened")
	var legacy = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	legacy.version = 4.0
	legacy.state.x = 179
	legacy.state.n = -11
	FileAccess.open("user://bridge.json",FileAccess.WRITE).store_string(JSON.stringify(legacy))
	var migrant = Book.new()
	migrant.bind(preload("res://encounter.gd").new())
	migrant.fight.motion.share_map(map)
	# Version 4 positions belonged to the old map: the traveller wakes at the
	# font, once (the old map moved them with its southern district).
	check(migrant.restore("user://bridge.json") and migrant.fight.motion.point==map.START,"v4 bridge moved with district")
	migrant.fight.motion.point = far_bank
	check(migrant.save() and migrant.restore("user://bridge.json") and migrant.fight.motion.point==far_bank,"bridge moved only once")
	legacy.version = 3.0
	legacy.erase("hood")
	legacy.worn = {"Mantle":"ember","Head":"crown"}
	legacy.bag = {"fern":1.0,"silk":2.0}
	legacy.profession = "Healer"
	legacy.stone = true
	FileAccess.open("user://old.json",FileAccess.WRITE).store_string(JSON.stringify(legacy))
	check(saved.restore("user://old.json") and saved.worn.Shirt=="white" and saved.worn.Mantle=="ember" and saved.worn.Head=="crown" and saved.bag.fern==1 and saved.bag.silk==2,"legacy Healer")
	var invalid = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	invalid.bag.white = 1.0
	check(not saved.archive.valid(invalid,Book.ITEMS,Book.LESSONS),"white shirt ownership")
	check(b.change("ember",true) and not b.hood,"remove lowers hood")
	rescue()
	print("Expedition failures ",failures)
	quit(failures)

func rescue():
	fighter.halt()
	healer.halt()
	var patient = fighter.fight
	# Fallen out on the East Road two hundred metres from the font, about as
	# far as the old rescue ran.
	patient.motion.point = Vector2(500,606)
	patient.player.health = 0
	patient.player.blow = 10
	var m = healer.fight.motion
	m.point = m.START+Vector2(3,0)
	var start: int = world.tick
	for goal in Places.route(m,m.point,patient.motion.point):
		for i in maxi(950,int(m.point.distance_to(goal)/6.5*60*1.5)):
			if m.point.distance_to(goal)<.21 or patient.player.health>0:
				break
			world.steer(healer,world.tick+1,m.point.direction_to(goal),true)
			world.step()
		if m.point.distance_to(goal)>1:
			check(false,"rescue stopped at %s toward %s"%[m.point,goal])
			return
	check(patient.player.health>=20,"light rescue from town")
	print("Rescue seconds ",(world.tick-start)/60.)
	patient.player.health = 0
	patient.player.blow = 16
	world.action(fighter,6,"return","","")
	check(patient.motion.point==m.START and patient.player.health==25,"deep fall home")
