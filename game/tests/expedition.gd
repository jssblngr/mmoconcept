# Two travellers cross the country together on a real server's world, as they
# would have to on foot: out by the East Road, round the head of the Wend, up to
# Iri beyond the hive and home by the North Road. They fight what comes at them,
# the Healer mends the Fighter on the way, and what they wear, carry and learned
# is there afterwards. Then the Healer runs out to somebody who has fallen.
# Today's Penobay Reach since 28 December; the same journey every time.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/expedition.gd [-- a number for other chances]
extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Book = preload("res://wardrobe.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Earth = preload("res://earth.gd")

# On the East Road, past the pool where the Wend rises.
const FAR_BANK := Vector2(2240,3905)
# This is about the country and the two together, not the balance of a fight
# (tests/combat.gd, party.gd, melee.gd): beyond this far from the font nothing
# that bites is about. What lives nearer is as wild as ever, and they go and
# find the first bristleback at the farm's edge.
const WILD := 400.0
const TRAINED := {"Fighter":{"Endurance":7,"Poise":7,"Aim":7,"Force":7},"Healer":{"Endurance":5,"Spirit":7,"Kindling":7}}
var failures := 0
var world
var fighter
var healer
var aid := 0.0
var detours := 0
var fought := 0
var number := 351

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

# One of the roads (tests/roads.json), as far as the points nearest two places.
func road(name: String,from: Vector2,to: Vector2) -> Array[Vector2]:
	var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/roads.json"))[name].map(func(p): return Vector2(p[0],p[1]))
	var nearest := func(p: Vector2) -> int:
		var best := 0
		for k in line.size():
			if line[k].distance_to(p)<line[best].distance_to(p):
				best = k
		return best
	var a: int = nearest.call(from)
	var b: int = nearest.call(to)
	var out: Array[Vector2] = []
	for k in range(a,b+(1 if b>=a else -1),1 if b>=a else -1):
		out.append(line[k])
	return out

# The Fighter walks from point to point, the Healer following; regroup first
# rests both, while the Healer mends and Spirit recovers. Whoever bites is fought where they stand,
# and the Healer mends by pressing up against the Fighter.
func march(line: Array[Vector2],regroup := false) -> bool:
	if regroup:
		fighter.halt()
		for i in 1380:
			world.steer(healer,world.tick+1,healer.fight.motion.point.direction_to(fighter.fight.motion.point),fighter.fight.player.health<fighter.fight.player.vitality)
			world.step()
			aid += healer.fight.care.last_amount
		healer.halt()
	check(not line.is_empty(),"there is a way to walk")
	var start: int = world.tick
	var m = fighter.fight.motion
	for n in line.size():
		var goal: Vector2 = line[n]
		# Turning points are passed within 1.5 m; the destination itself is
		# reached within .21 m.
		var near := .21 if n==line.size()-1 else 1.5
		var allowance := maxi(1800,int(m.point.distance_to(goal)/6.5*60*2.5))
		var mark: Vector2 = m.point
		var aside := 0
		for i in allowance:
			var here: Vector2 = m.point
			if goal.distance_to(here)<near:
				break
			var aim := goal
			var foe := nearest_foe(here)
			if foe!=Vector2.INF:
				aim = foe
				fought += 1
			var heading := here.direction_to(aim)
			# Somebody or something stands in the way: round them, as anybody would.
			if i%60==59:
				if foe==Vector2.INF and aside==0 and here.distance_to(mark)<1.0:
					aside = 45
					detours += 1
				mark = here
			if aside>0:
				aside -= 1
				heading = heading.rotated(-PI*.45 if (detours/2)%2 else PI*.45)
			# Swap if a fight leaves the Healer directly in the way.
			var partner: Vector2 = healer.fight.motion.point
			if world.tick-fighter.pulled>=120 and here.distance_to(partner)<.95 and here.direction_to(partner).dot(heading)>.25:
				world.pull(fighter)
				here = m.point
			world.steer(fighter,world.tick+1,heading,true)
			world.steer(healer,world.tick+1,healer.fight.motion.point.direction_to(here),here.distance_to(healer.fight.motion.point)>1.2 or fighter.fight.player.health<fighter.fight.player.vitality)
			world.step()
			aid += healer.fight.care.last_amount
			if fighter.fight.player.health<=0 or healer.fight.player.health<=0:
				check(false,"both live: Fighter %.0f, Healer %.0f at %s" % [fighter.fight.player.health,healer.fight.player.health,m.point])
				return false
		if goal.distance_to(m.point)>near+.01:
			check(false,"heading for %s stopped at %s with %.0f health, the Healer at %s" % [goal,m.point,fighter.fight.player.health,healer.fight.motion.point])
			for s in fighter.fight.spiders:
				if s.alert:
					print("  after them: ",s.definition.id," at ",s.point," with ",s.health)
			return false
	print("Walked to %s in %.0f s, health %.0f and %.0f, mended %.0f, %d detours" % [m.point.snappedf(.1),(world.tick-start)/60.0,fighter.fight.player.health,healer.fight.player.health,aid,detours])
	return true

func nearest_foe(here: Vector2) -> Vector2:
	var best := Vector2.INF
	for s in fighter.fight.spiders:
		if s.alert and s.health>0 and s.definition.bites and s.point.distance_to(here)<minf(5.0,best.distance_to(here)):
			best = s.point
	return best

# The index of the obstacles gives the same collisions as trying every circle
# and straight run about Pebblewick one after another (since 0.39 straight rows
# are pushed against as runs, and come first).
func collisions(m):
	var map = m.map
	var plain = Motion.new()
	var loose: Array[Vector3] = []
	var runs := []
	var circles := []
	var home := Map.key_at(m.START)
	for y in range(-1,2):
		for x in range(-1,2):
			var tile = map.ensure_chunk(home+Vector2i(x,y))
			if not tile:
				continue
			m.index_chunk(tile.key)
			loose.append_array(tile.loose)
			runs.append_array(tile.segments)
			circles.append_array(tile.prop_circles)
			circles.append_array(tile.shore_circles)
	plain.walls = m.walls
	plain.bodies = m.bodies      # whoever stands about, in the school for one
	# It has looked everything over and forgotten it again, so that it has no index of its own.
	# Until 0.125 it had, and pushed twice: two walls that meet came out different.
	for y in range(-1,2):
		for x in range(-1,2):
			plain.index_chunk(home+Vector2i(x,y))
	for index in [plain.lines,plain.circles,plain.props]:
		index.clear()
	var tested := 0
	var apart := 0.0
	for k in range(0,circles.size(),3):
		var o: Vector3 = circles[k]
		var p := Vector2(o.x,o.y)+Vector2.RIGHT*o.z
		if p.distance_to(m.START)>150 or map.building_at(p)!=null or map.blocked(p):
			continue
		tested += 1
		var to := p-Vector2.RIGHT*.1
		var by_hand: Vector2 = plain.find_way(p,plain.resolve_circles(plain.resolve_lines(to,runs,p),loose))
		apart = maxf(apart,m.constrain(p,to).distance_to(by_hand))
	# (Between two obstacles it depends a little on which is tried first.)
	print("Obstacles: %d tried, at most %.3f m apart" % [tested,apart])
	check(tested>200 and apart<.1,"the index finds what stands in the way (%d tried, at most %.3f m apart)" % [tested,apart])

# The Wend is solid away from its ford: walking at it from ten metres out stops
# on the bank. And somebody who left the game on a bridge or a bank comes back
# to that very place.
func river(scene,m):
	for y in [3700.0,3600.0,3400.0]:
		var edge := Vector2(1990,y)
		while not m.map.blocked(edge) and edge.x<2140:
			edge.x += .25
		m.ensure_at(edge)
		check(m.map.kind_at(edge)==Ground.WATER and not m.clear_spot(edge+Vector2(3,0)),"the Wend is there at %.0f" % y)
		m.point = edge-Vector2(10,0)
		m.velocity = Vector2.ZERO
		for i in 150:
			m.step(Vector2.RIGHT,true,world.DT)
		check(not m.map.blocked(m.point) and absf(m.point.x-edge.x)<6,"its bank is solid (%s, the water from %.2f)" % [m.point,edge.x])
	m.velocity = Vector2.ZERO
	for p in [Vector2(3090,5176),Vector2(4645,3856),FAR_BANK]:
		m.ensure_at(p)
		check(m.clear_spot(p) and m.resume(p)==p,"safe to come back to %s" % p)
	for one in [[Vector2(3090,5176),"Saint Jonn's Bridge"],[Vector2(4645,3856),"Chum's Toll"],[m.START,"Pebblewick"]]:
		m.point = one[0]
		m.ensure_at(m.point)
		check(scene.bearing().contains(one[1]),"the way of saying where one is: %s" % scene.bearing())
	scene.survey(true)
	scene.present(Vector2.ZERO,world.DT)
	check(not scene.hud.visible and not scene.dock.visible,"survey")
	scene.survey(false)
	check(scene.hud.visible and scene.dock.visible,"restore HUD")

# Closed before anybody reads it. A file left to close by itself can still be empty by then.
func write(path: String,record: Dictionary):
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(record))
	f.close()

func run():
	if OS.get_cmdline_user_args():
		number = int(OS.get_cmdline_user_args()[0])
	seed(number)
	var land = Map.shared()
	var dens: int = land.dens.size()
	land.dens = land.dens.filter(func(d): return d.at.distance_to(Motion.START)<WILD or not Encounter.KINDS[d.creature].bites)
	check(land.dens.size()>500 and land.dens.size()<dens,"the rest of the land still has its creatures (%d dens of %d)" % [land.dens.size(),dens])
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var map = scene.motion
	collisions(map)
	# Nothing here is left to chance: every die is loaded, and the clock stands
	# still at its calm afternoon.
	seed(number)
	world = World.new(map,"user://expedition")
	for dice in [world.habitat.rng,world.habitat.spawn_rng,world.folk.rng,world.coach.rng,world.draw.dice,world.named.dice,world.weather.new_stars.chance]:
		dice.seed = number
	for life in world.folk.lives.values():
		life.quiet = 20.0
	world.habitat.populate()
	for role in ["Fighter","Healer"]:
		check(world.join(role,world.people.size()+2)=="","joins")
		var g = world.people[role]
		g.fight.rng.seed = number+g.peer
		g.fight.spawn_rng.seed = number+g.peer
		g.book.rolls.seed = number+g.peer
		g.book.learn(g.fight.FORMS.rat)
		for skill in TRAINED[role]:
			g.book.lessons[skill] = Book.Training.threshold(TRAINED[role][skill])
			g.book.practice += g.book.lessons[skill]
		if role=="Healer":
			g.book.visits.append(Book.RAW_STONE)
		g.book.reviewing = role
		check(g.book.choose(role) and g.book.profession==role,"becomes a "+role)
		g.fight.player.health = g.fight.player.vitality
	fighter = world.people.Fighter
	healer = world.people.Healer
	var b = fighter.book
	b.glints = 35
	check(not b.trade("loom","fern") and not b.change("white",false) and not b.change("hood",false),"restricted")
	check(healer.book.worn.Shirt=="white" and healer.book.bag.has("flax"),"a Healer is given white, and keeps their own shirt")
	for id in ["rust","oat","surf"]:
		check(b.trade("quay",id) and b.change(id,false),"separate slot "+id)
	check(b.glints==0,"ten, ten and fifteen")
	for id in ["rust","oat","surf"]:
		check(b.change(id,true) and b.change(id,false),"stow and wear "+id)
	river(scene,map)
	var people: Dictionary = scene.Residents.PEOPLE
	fighter.fight.motion.point = map.START+Vector2(3,-1)
	healer.fight.motion.point = map.START+Vector2(3,0)
	# They set out with a wound, so that there is something to mend whatever
	# luck the Fighter has.
	fighter.fight.player.health = 60
	for g in [fighter,healer]:
		g.fight.motion.ensure_at(g.fight.motion.point)
	# Out past the first bristleback's den at the farm's edge, round the head of
	# the Wend, a rest on its far bank, then north to Iri.
	var m = fighter.fight.motion
	var beast: Vector2 = map.resume(Places.first_beast(world.habitat).home+Vector2(-3.6,0))
	var out := road("EastRoad",Vector2(1498,3952),beast)
	out.append(beast)
	var iri: Vector2 = people.ash.place+Vector2(-1,0)
	var on := road("EastRoad",beast,FAR_BANK)
	if not march(out) or not march(on) or not march(Places.route(m,FAR_BANK,iri),true):
		quit(1)
		return
	check(fought>0 and aid>8,"they fought and the Healer mended (%d, %.0f)" % [fought,aid])
	check(healer.fight.motion.point.distance_to(m.point)<3,"and they are still together")
	check(detours<12,"few detours (%d)" % detours)
	world.action(fighter,1,"meet","ash","")
	world.action(fighter,2,"answer","ash","What makes that red?")
	check("root" in b.visits,"learned")
	world.leave("Fighter")
	world.join("Fighter",4)
	fighter = world.people.Fighter
	b = fighter.book
	check("root" in b.visits and b.worn.Boots=="surf" and fighter.fight.motion.point.distance_to(iri)<1,"return to frame")
	fighter.fight.rng.seed = number+9
	# Home by the North Road, down through the farms to Vey's door.
	var home := road("NorthRoad",iri,Vector2(1440,3972))
	home.append_array(Places.route(fighter.fight.motion,home[-1],people.loom.place+Vector2(0,1.55)))
	if not march(home):
		quit(1)
		return
	world.action(fighter,3,"meet","loom","")
	for i in [4,5]:
		world.action(fighter,i,"answer","loom","root")
	check("pattern" in b.visits and b.glints==Book.ERRAND_PAY,"paid for the secret, and only once (%d)" % b.glints)
	check(not b.bag.has("ember") and not b.trade("loom","fern"),"no mantle with it, and none for sale")
	# One from before 0.115.1, which whoever has it keeps.
	b.add("ember")
	check(b.change("ember",false) and b.change("hood",false),"an old one is still worn")
	var frame = bytes_to_var(var_to_bytes(world.snapshot()))
	check(frame[1].Fighter.slice(21,25)==["rust","oat","surf",true] and frame[1].Fighter[25]=="human_m","authoritative clothing")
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
	# As such a record was: hands, necks, gloves and all but two lessons came later.
	legacy.version = 4.0
	Places.before_hands(legacy)
	legacy.lessons = {"Endurance":0.0,"Poise":0.0}
	legacy.focus = ""
	legacy.state.spirit = minf(legacy.state.spirit,100)
	legacy.state.x = 179
	legacy.state.n = -11
	write("user://bridge.json",legacy)
	var migrant = Book.new()
	migrant.bind(preload("res://encounter.gd").new())
	migrant.fight.motion.share_map(map)
	# Version 4 positions belonged to a map long gone: the traveller wakes at
	# the font, once.
	check(migrant.restore("user://bridge.json") and migrant.fight.motion.point.distance_to(map.START)<1.5 and migrant.worn.Boots=="surf" and migrant.bag.get("ember",0)+int(migrant.worn.Mantle=="ember")==1,"a version 4 traveller wakes at the font in their own clothes (%s)" % migrant.fight.motion.point)
	migrant.fight.motion.point = FAR_BANK
	check(migrant.save() and migrant.restore("user://bridge.json") and migrant.fight.motion.point==FAR_BANK,"and only once")
	legacy.version = 3.0
	legacy.erase("hood")
	legacy.worn = {"Mantle":"ember","Head":"crown"}
	legacy.bag = {"fern":1.0,"silk":2.0}
	legacy.profession = "Healer"
	legacy.stone = true
	write("user://old.json",legacy)
	check(saved.restore("user://old.json") and saved.worn.Shirt=="white" and saved.worn.Mantle=="ember" and saved.worn.Head=="crown" and saved.bag.fern==1 and saved.bag.silk==2,"legacy Healer")
	var invalid = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	invalid.bag.white = 1.0
	check(not saved.archive.valid(invalid,Book.ITEMS,Book.LESSONS),"white shirt ownership")
	check(b.change("ember",true) and not b.hood,"remove lowers hood")
	rescue()
	print("Expedition failures ",failures)
	quit(1 if failures else 0)

func rescue():
	fighter.halt()
	healer.halt()
	var patient = fighter.fight
	# Fallen out on the East Road, two hundred metres from the font.
	patient.motion.point = Vector2(1640,3943)
	patient.motion.ensure_at(patient.motion.point)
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
	# Too deep to be helped: the ground nearest to them gives them back.
	world.action(fighter,6,"return","","")
	check(patient.motion.point.distance_to(m.START)<60 and patient.motion.clear_spot(patient.motion.point) and patient.player.health==Earth.DATA.health,"and comes to in Pebblewick after a deep fall (%s, %.0f health)" % [patient.motion.point,patient.player.health])
