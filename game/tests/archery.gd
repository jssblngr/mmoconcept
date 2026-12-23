extends SceneTree

# Turning on the spot and the solo bow (0.56 trial): archery.gd, what an arrow
# does to creatures (encounter.gd pierce, provoke), and the mouse and keys.

const Encounter = preload("res://encounter.gd")
const Archery = preload("res://archery.gd")
const Motion = preload("res://motion.gd")
const Wild = preload("res://wild.gd")
const Training = preload("res://training.gd")
const DT := 1.0/60
# The game with a cursor the test can move: a headless one stays in the corner.
class Pointed extends "res://coast.gd":
	var at := Vector2.ZERO
	func cursor() -> Vector2:
		return at

var world = Motion.new()
var fight
var failures := 0
var checks := 0

func check(ok,label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	aiming()
	shots()
	obstacles()
	wounds()
	answers()
	limits()
	quiet_without_one()
	await scene()
	print("Archery checks %d, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func tick(n:=1,heading:=Vector2.ZERO,active:=false):
	for i in n:
		fight.step(heading,active,DT)

# A traveller with a bow some way west of one creature of a named den, on open
# grass, and nobody else about.
func reset(den:="ReedSouth",away:=6.0):
	fight = Encounter.new(world)
	fight.rng.seed = 123
	fight.archery = Archery.new()
	fight.archery.take_up(true)
	var s = fight.at_den(den)
	fight.only([s])
	world.storey = 0
	world.velocity = Vector2.ZERO
	world.point = s.home+clear_way(s.home,away)*away
	fight.player.hand = 99.0       # nothing is beyond this archer
	return s

# A direction with nothing to stop an arrow or a walker.
func clear_way(from: Vector2,far: float) -> Vector2:
	for i in 32:
		var way := Vector2.LEFT.rotated(i*TAU/32)
		var open := true
		for k in range(1,ceili(far*2)+1):
			if not world.clear_spot(from+way*k*.5,0):
				open = false
				break
		if open:
			return way
	check(false,"open ground about %s" % from)
	return Vector2.LEFT

# Pull straight back from a target, for so long, and let go.
func shoot(at: Vector2,seconds:=1.6,far:=1.0):
	fight.archery.begin(fight)
	fight.archery.point(fight,at.direction_to(world.point),far)
	for i in roundi(seconds/DT):
		fight.archery.point(fight,at.direction_to(world.point),far)
		tick()
	fight.archery.release(fight)

func aiming():
	reset("ReedSouth",20)
	world.velocity = Vector2.RIGHT*6.5
	fight.player.facing = Vector2.RIGHT
	fight.archery.begin(fight)
	fight.archery.point(fight,Vector2.RIGHT,.24)
	var from: Vector2 = world.point
	tick(1,Vector2.RIGHT,true)
	check(world.velocity==Vector2.ZERO and world.point==from,"a runner stops dead")
	check(fight.player.facing.is_equal_approx(Vector2.LEFT),"and turns away from the cursor")
	tick(30,Vector2.RIGHT,true)
	check(world.point==from,"feet stay planted while aiming, though steering is on")
	fight.archery.toward = true
	fight.archery.point(fight,Vector2.RIGHT,.24)
	check(fight.player.facing.is_equal_approx(Vector2.RIGHT),"the trial's switch turns toward the cursor")
	fight.archery.toward = false
	fight.archery.lower()
	tick(30,Vector2.RIGHT,true)
	check(world.point.distance_to(from)>1.0 and fight.player.facing.is_equal_approx(Vector2.RIGHT),"let go, and the runner runs on")
	# With no bow it is only a turn.
	fight.archery.take_up(false)
	fight.archery.begin(fight)
	fight.archery.point(fight,Vector2.UP,.3)
	tick(120)
	check(not fight.archery.ready(fight),"empty hands never have a shot")
	fight.archery.release(fight)
	check(fight.archery.flights.is_empty() and fight.player.facing.is_equal_approx(Vector2.DOWN) and fight.player.balance==fight.player.capacity,"without a bow it only turns you round")

func shots():
	var s = reset("ReedSouth",20)
	var way := Vector2.RIGHT
	fight.archery.begin(fight)
	fight.archery.point(fight,way,1.0)
	tick(10)
	fight.archery.release(fight)
	check(fight.archery.flights.is_empty() and fight.archery.arrows==Archery.QUIVER and fight.player.balance==fight.player.capacity,"let go too soon and the arrow stays on the string")
	shoot(world.point+way,1.6,.02)
	check(fight.archery.arrows==Archery.QUIVER,"the cursor back on the traveller takes the shot back")
	# What the line shows is where it goes.
	fight.archery.begin(fight)
	fight.archery.point(fight,way,.2)
	tick(100)
	var shown: Dictionary = fight.archery.sight(fight)
	fight.archery.release(fight)
	check(fight.archery.arrows==Archery.QUIVER-1 and fight.archery.flights.size()==1,"one arrow, one shot")
	check(is_equal_approx(fight.player.balance,fight.player.capacity-fight.player.swing_cost),"a shot costs what a swing does")
	tick(60)
	check(fight.archery.flights.is_empty() and fight.archery.spent.size()==1 and is_equal_approx(fight.archery.spent[0].reach,shown.reach),"it comes down where the line said")
	tick(roundi(Archery.LIES/DT)+2)
	check(fight.archery.spent.is_empty(),"and is gone in a while")
	drawing(way)
	# Winded, and out of arrows.
	fight.player.balance = 0.0
	shoot(world.point+way,.6)
	check(fight.archery.arrows==Archery.QUIVER-1,"too winded to shoot, the arrow is kept")
	fight.player.balance = fight.player.capacity
	fight.archery.arrows = 0
	shoot(world.point+way)
	check(fight.archery.flights.is_empty() and fight.player.balance==fight.player.capacity and "out of arrows" in fight.events[-1],"with no arrows it aims, and says why nothing flies")
	# No sword while the bow is out.
	s = reset("ReedSouth",1.3)
	tick(120,world.point.direction_to(s.point),true)
	check(s.health==s.definition.health,"no swinging a sword that is put away")

# How far, by where the cursor is and how long the bow has been drawn.
func drawing(way: Vector2):
	var bow = fight.archery
	fight.player.quick = 0.0
	bow.begin(fight)
	bow.point(fight,way,.5)
	check(bow.asked()==Archery.FARTHEST and bow.reach()==0,"far off at once asks for all of it, before any drawing")
	var grew := true
	var last := 0.0
	var ticks := 0
	while bow.reach()<Archery.FARTHEST and ticks<600:
		bow.point(fight,way,.5)
		tick()
		grew = grew and bow.reach()>last
		last = bow.reach()
		ticks += 1
	check(grew and absf(ticks*DT-Archery.DRAW)<.05,"and it grows all the way there (%.2f s)" % (ticks*DT))
	tick(300)
	check(bow.reach()==Archery.FARTHEST,"however long it is held, no further than the bow sends it")
	# Nearer is less, whatever was drawn before, and drawn sooner.
	bow.point(fight,way,.2)
	tick()
	var near: float = bow.reach()
	check(near<6.5 and near>Archery.NEAREST and near==bow.asked(),"the cursor nearer is a shorter shot (%.1f m)" % near)
	bow.lower()
	bow.begin(fight)
	bow.point(fight,way,.2)
	check(bow.asked()==near,"the same place asks for the same shot every time")
	tick(ceili(Archery.DRAW*near/Archery.FARTHEST/DT)+1)
	check(bow.reach()==near,"and is drawn sooner")
	# A little drawn and then a lot asked for: the rest has still to be drawn.
	bow.point(fight,way,.5)
	tick()
	check(bow.reach()<near+.2,"flicking the cursor away does not draw the bow")
	bow.point(fight,way,.01)
	tick()
	check(bow.reach()==0 and not bow.ready(fight),"back on the traveller, there is no shot")
	bow.lower()
	# Training draws it sooner and sends it no further.
	var least := INF
	for ranks in [0,10,50,100,1000]:
		var p = preload("res://player.gd").new()
		Training.apply(p,"Fighter",{"Aim":Training.threshold(ranks)})
		var seconds: float = Archery.FARTHEST/Archery.pace(p)
		check(seconds<least and seconds>Archery.DRAW/2,"%d ranks of Aim draw it in %.2f s" % [ranks,seconds])
		least = seconds

func obstacles():
	reset("ReedSouth",20)
	# Something solid put on the line stops it there (motion.gd made).
	var way := clear_way(world.point,9)
	var post: Vector2 = world.point+way*5
	var cells := []
	for x in range(-1,2):
		for y in range(-1,2):
			var cell: Vector2i = world.cell_at(post)+Vector2i(x,y)
			if not world.made.has(cell):
				world.made[cell] = []
				cells.append(cell)
			world.made[cell].append(Vector3(post.x,post.y,.8))
	var shot := Archery.trace(world,world.point,way,9.0)
	check(shot.end==Archery.SOLID and absf(shot.reach-4.5)<.35,"a tree on the way stops it (%.2f)" % shot.reach)
	for cell in cells:
		world.made.erase(cell)
	shot = Archery.trace(world,world.point,way,9.0)
	check(shot.end==Archery.EARTH and shot.reach==9.0,"open ground does not")
	check(is_equal_approx(Archery.height(shot,0),shot.high) and is_equal_approx(Archery.height(shot,9),shot.low) and Archery.height(shot,3.5)>shot.high,"it climbs, then comes down to the ground")

func wounds():
	var s = reset()
	var whole: int = s.health
	check(fight.archery.first_met(fight,Archery.trace(world,world.point,world.point.direction_to(s.point),9.0),0,9)==s,"the line knows what stands in it")
	s.alert = false
	shoot(s.point)
	tick(40)
	check(s.health==whole and s.pierced==1,"one arrow is half a blow")
	shoot(s.point)
	tick(40)
	check(s.health==whole-1 and s.pierced==0,"two are a whole one")
	# A lucky one is worth two, no more.
	s = reset()
	fight.player.bonus_hit = 1.0
	shoot(s.point)
	tick(40)
	check(s.health==whole-1 and s.pierced==0,"a double blow does what a swing does")
	# Felled from afar: the same end as by the sword.
	s = reset()
	var fell := []
	fight.defeated.connect(func(kind,at): fell.append([kind.id,at]))
	s.health = 1
	s.pierced = 1
	shoot(s.point)
	tick(40)
	check(s.health==0 and fell.size()==1 and fell[0][0]==s.definition.id,"a creature felled by an arrow counts")
	# Far beyond the archer's hand, most arrows glance off, and it still comes.
	s = reset()
	fight.player.hand = 0.0
	s.definition = s.definition.duplicate()
	s.definition.lesson = 60.0
	for i in 40:
		fight.pierce(s)
	check(s.definition.health-s.health<8 and s.alert,"most arrows glance off a creature far beyond you, and it comes all the same")
	# Behind the traveller, or past the end of the shot, nothing is struck.
	s = reset("ReedSouth",12)
	shoot(s.point)
	tick(40)
	check(s.health==whole and s.pierced==0,"out of range is out of range")

func answers():
	# From further off than it notices, or from beyond its usual limits.
	for den in ["ReedSouth","ReedPond"]:
		var s = reset(den,8.9)
		s.definition = s.definition.duplicate()
		s.definition.aggro_radius = 2.0
		s.definition.give_up_distance = 4.0
		s.definition.leash = 5.0
		var before: float = s.point.distance_to(world.point)
		fight.pierce(s)
		tick(90)
		check(s.alert and s.point.distance_to(world.point)<before-1,"%s comes for whoever shot it" % den)
		world.point = world.free_spot(s.home+Vector2(0,60))
		tick(2)
		check(not s.alert and s.returning,"but not for ever")
		s.point = s.home
		tick(2)
		check(s.stretch==0 and s.pierced==0 and s.health==s.definition.health,"home again, it is whole and forgets")
	# Every kind that can be hit, from as far as a bow reaches, does something.
	fight = Encounter.new(world)
	var seen := {}
	var quiet := []
	var everyone: Array = fight.actors.duplicate()
	for s in everyone:
		var k: Dictionary = s.definition
		if seen.has(k.id):
			continue
		fight.settle(s)
		s.hatched = true
		world.point = s.point+Vector2(8.9,0)
		s.mood = Wild.CALM
		s.health = 50              # it lives
		seen[k.id] = true
		var was := [s.mood,s.alert,s.fright]
		fight.pierce(s)
		if was==[s.mood,s.alert,s.fright]:
			quiet.append(k.id)
		elif k.bites and k.habit in ["territorial","pack","ambusher","roamer","sentinel","swarm","guardian","stalker","lunger"] and not s.alert:
			quiet.append(k.id+" (not after you)")
	check(quiet.is_empty(),"everything struck answers: %s" % str(quiet))
	check(seen.size()>40,"every sort of creature was struck (%d)" % seen.size())

# What the creator asked for: the reach stays modest, and what lives in the
# open notices a traveller from about as far as a bow can hit it.
func limits():
	for id in Encounter.FORMS:
		var k: Dictionary = Encounter.FORMS[id]
		if k.bites and k.habit in ["pack","roamer"] or id in ["bristleback","pale_bristleback","black_bristleback","vicious_rat"]:
			check(k.aggro_radius>=7.5,"%s notices from %.1f m" % [id,k.aggro_radius])
		if k.bites and not Wild.handles(k.habit) and k.habit!="skittish":
			check(k.give_up_distance>k.aggro_radius and k.leash>=k.aggro_radius,"%s follows further than it notices" % id)
	var trained := Archery.new()
	trained.aiming = true
	trained.pull = 1.0
	trained.drawn = 99.0
	check(trained.reach()==Archery.FARTHEST and Archery.FARTHEST<=9.0,"nobody shoots further than nine metres")

func quiet_without_one():
	var plain := Encounter.new(world)
	check(plain.archery==null,"no encounter has a bow until solo play gives it one")
	var server = preload("res://world.gd").new(Motion.new())
	server.join("Mara",2)
	check(server.people.Mara.fight.archery==null,"the server gives nobody one")

# ------------------------------------------------------------ the scene

func scene():
	var game := Pointed.new()         # as coast.tscn puts it together
	var ears: Node = load("res://audio/soundscape.gd").new()
	ears.name = "Soundscape"
	game.add_child(ears)
	root.add_child(game)
	await process_frame
	var bow = game.fight.archery
	check(bow!=null and not bow.bow,"solo play starts with the sword")
	game.set_physics_process(false)
	game.following = true
	press(game,MOUSE_BUTTON_RIGHT,true)
	check(bow.aiming and game.following,"the right button aims and steering stays on")
	press(game,MOUSE_BUTTON_RIGHT,false)
	check(not bow.aiming and game.following,"letting go runs on")
	key(game,KEY_SPACE,true)
	check(bow.aiming,"Space does the same")
	key(game,KEY_SPACE,false)
	check(not bow.aiming,"and lets go")
	press(game,MOUSE_BUTTON_RIGHT,true)
	key(game,KEY_ESCAPE,true)
	check(not bow.aiming and not game.system.visible,"Esc lowers the bow and opens nothing")
	key(game,KEY_Q,true)
	check(bow.bow and game.hero.bow!=null and not "Sword" in game.hero.wearing,"Q puts a bow in hand in place of the sword")
	for i in 70:
		game._physics_process(DT)
	press(game,MOUSE_BUTTON_RIGHT,true)
	for i in 100:
		bow.pull = 1.0
		game.fight.step(Vector2.ZERO,false,DT)
		game.present(Vector2.ZERO,DT)
	check(game.sights.lines.get_surface_count()==1,"a line shows the shot")
	bow.pull = 1.0
	press(game,MOUSE_BUTTON_RIGHT,false)
	check(bow.arrows==Archery.QUIVER-1,"letting go looses an arrow")
	game.present(Vector2.ZERO,DT)
	check(game.sights.arrows.size()==1,"and it is seen")
	var kept := str(game.book.view())+str(game.book.worn)+str(game.book.bag)
	check(kept.length()>100 and not "arrow" in kept and not "bow" in kept,"it is nothing the traveller owns, so nothing of it is saved")
	# The whole of it, as in a chase: running with the cursor ahead, the button
	# held, and the arrow goes behind.
	game.fight.only([])
	game.fight.player.balance = game.fight.player.capacity
	bow.flights.clear()
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	game.at = size*.5+Vector2(size.y*.3,0)
	game.following = true
	for i in 40:
		game._physics_process(DT)
	var ahead: Vector2 = game.motion.velocity.normalized()
	check(game.motion.velocity.length()>5.0 and ahead.dot(game.screen_heading(game.at-size*.5,size.y).normalized())>.99,"running with the cursor ahead (%.1f m/s)" % game.motion.velocity.length())
	press(game,MOUSE_BUTTON_RIGHT,true)
	var stood: Vector2 = game.motion.point
	for i in 80:
		game._physics_process(DT)
	check(game.motion.point==stood and game.fight.player.facing.dot(ahead)<-.99,"stopped dead and turned right round")
	press(game,MOUSE_BUTTON_RIGHT,false)
	check(bow.flights.size()==1 and bow.flights[0].way.dot(ahead)<-.99 and bow.flights[0].far>5.0,"and the arrow goes back the way they came")
	for i in 40:
		game._physics_process(DT)
	check((game.motion.point-stood).dot(ahead)>2.0,"then runs on without another click")
	game.following = false
	measured(game,size)
	# On other figures too: a painted one, a concept one, and back.
	for look in ["fen_m",1,""]:
		if look is int:
			game.hero.preview_fern(look)
		elif look:
			game.hero.preview_painted(look)
		else:
			game.hero.preview_fern(0)
		press(game,MOUSE_BUTTON_RIGHT,true)
		for i in 20:
			game.fight.step(Vector2.ZERO,false,DT)
			game.present(Vector2.ZERO,DT)
		var left: Vector3 = game.hero.bow.global_position-game.hero.global_position
		check(game.hero.bow!=null and left.length()<2.2 and left.y>.7 and not "Sword" in game.hero.wearing,"figure %s holds the bow up (%s)" % [str(look),left])
		game.stop()
		if look is String and look:
			game.hero.set_body("human")
	key(game,KEY_R,true)
	check(game.fight.archery==bow and bow.bow and bow.arrows==Archery.QUIVER and bow.flights.is_empty(),"a restart fills the quiver")
	key(game,KEY_Q,true)
	check(not bow.bow and game.hero.bow==null and "Sword" in game.hero.wearing,"Q again, and the sword is back")
	game.queue_free()
	await process_frame

# The pull is from the traveller to the cursor, wherever they are on screen
# and wherever the button went down.
func measured(game,size: Vector2):
	var bow = game.fight.archery
	for lift in [0.0,1.0]:
		for far in [.15,.45]:
			for start in [.1,.45]:
				game.stop()
				game.vista.lift = lift
				game.place_camera(game.hero.position)
				var body: Vector2 = game.camera.unproject_position(game.hero.position+Vector3.UP*.85)
				game.at = body+Vector2(size.y*start,0)
				press(game,MOUSE_BUTTON_RIGHT,true)
				game._physics_process(DT)
				if start!=far:
					game.at = body+Vector2(size.y*far,0)
					game._physics_process(DT)
				check(absf(bow.asked()-clampf(remap(far,Archery.SLACK,Archery.FULL,Archery.NEAREST,Archery.FARTHEST),0,Archery.FARTHEST))<.1,"lift %.0f, the cursor %.2f off after a click at %.2f asks for %.1f m" % [lift,far,start,bow.asked()])
	# And a lifted view comes level for an archer, and stays while they stand.
	for i in 240:
		game.vista.update(game.motion.point,DT)
	check(game.vista.lift<.05 and not game.vista.resting(),"the view levels out for an aim (%.2f)" % game.vista.lift)
	game.stop()
	game.vista.lift = 0.0

func press(game,button: int,down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = Vector2(400,200)
	game._unhandled_input(event)

func key(game,code: int,down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	game._unhandled_input(event)
