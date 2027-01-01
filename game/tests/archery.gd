extends SceneTree

# Turning on the spot and the bow (0.56, 0.57): archery.gd, what an arrow does
# to creatures (encounter.gd pierce, provoke), the straw in the Fighters' Yard,
# the loan (services.gd), the mouse and keys, and the same bow online: what the
# server believes (world.gd heed), and what a client foresees and is shown.

const Encounter = preload("res://encounter.gd")
const Archery = preload("res://archery.gd")
const Motion = preload("res://motion.gd")
const Wild = preload("res://wild.gd")
const Shun = preload("res://shun.gd")
const Training = preload("res://training.gd")
const World = preload("res://world.gd")
const Services = preload("res://services.gd")
const Protocol = preload("res://protocol.gd")
const Prediction = preload("res://prediction.gd")
const SPOT := Vector2(1490.5,3927.0)    # open ground beside Linnet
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
	straw()
	lending()
	online()
	unfair()
	foreseen()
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
	fight.archery.force = Archery.PROPER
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
	fight.only([])               # nobody to come and see what the noise is (0.77)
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
	check(s.health==whole and is_equal_approx(s.pierced,.5),"one arrow is half a blow")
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
	s.pierced = .5
	shoot(s.point)
	tick(40)
	check(s.health==0 and fell.size()==1 and fell[0][0]==s.definition.id,"a creature felled by an arrow counts")
	# The practice bow: twenty arrows to a blow, and it is noticed all the same.
	s = reset()
	fight.archery.force = Archery.new().force
	check(fight.archery.force==Archery.BLUNT and Archery.BLUNT<=.05,"the bow that is lent is blunt")
	var blows := 0
	for i in 19:
		blows += fight.pierce(s,Archery.BLUNT)
	check(blows==0 and s.health==whole and s.alert,"nineteen blunt arrows take nothing off it, and it comes for you")
	check("blunt" in " ".join(fight.events) or "blunt" in fight.events[-1],"the log says they are blunt")
	blows += fight.pierce(s,Archery.BLUNT)
	check(blows==1 and s.health==whole-1,"the twentieth makes one blow")
	# Far beyond the archer's hand, most arrows glance off, and it still comes.
	s = reset()
	fight.player.hand = 0.0
	s.definition = s.definition.duplicate()
	s.definition.lesson = 60.0
	for i in 40:
		fight.pierce(s,Archery.PROPER)
	check(s.definition.health-s.health<8 and s.alert,"most arrows glance off a creature far beyond you, and it comes all the same")
	# Behind the traveller, or past the end of the shot, nothing is struck.
	s = reset("ReedSouth",12)
	s.definition = s.definition.duplicate()
	s.definition.aggro_radius = 0.0       # it would notice from there (0.77)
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
		fight.pierce(s,Archery.PROPER)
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
		if k.habit==Shun.HABIT:
			# Folded up it is a stone, and an arrow skips off it. One that is up and
			# about doesn't stay to be shot (shun.gd).
			var stone := [s.mood,s.alert,s.fright]
			fight.pierce(s,Archery.PROPER)
			check(stone==[s.mood,s.alert,s.fright],"a stone gives nothing away")
			s.mood = Shun.GATHER
		var was := [s.mood,s.alert,s.fright]
		fight.pierce(s,Archery.PROPER)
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
	check(plain.archery==null,"an encounter of its own has no bow")

# ------------------------------------------------------------ the yard

func in_yard(at:=SPOT):
	fight = Encounter.new(world)
	fight.only([])
	fight.archery = Archery.new()
	fight.archery.take_up(true)
	world.storey = 0
	world.velocity = Vector2.ZERO
	world.point = at

func straw():
	in_yard()
	var butts: Array = world.map.targets
	check(butts.size()==4,"four targets stand in the yard (%d)" % butts.size())
	var far := []
	for t in butts:
		far.append(t.at.distance_to(SPOT))
		# What the line promises is what the arrow does, for each of them.
		var way: Vector2 = SPOT.direction_to(t.at)
		var full := Archery.trace(world,SPOT,way,Archery.FARTHEST)
		check(full.end==Archery.BUTT and full.butt==t and absf(full.reach-t.at.distance_to(SPOT))<.01,"%s can be hit from the spot (%.1f m)" % [t.name,t.at.distance_to(SPOT)])
		var short := Archery.trace(world,SPOT,way,maxf(1,t.at.distance_to(SPOT)-Archery.SHORT-.1))
		check(short.end!=Archery.BUTT,"%s is not hit by a shot that falls short" % t.name)
		var side: Vector2 = way.orthogonal()*(Archery.FACE+.1)
		var wide := Archery.trace(world,SPOT,SPOT.direction_to(t.at+side),Archery.FARTHEST)
		check(wide.end!=Archery.BUTT or wide.butt!=t,"nor by one that goes wide of it")
		check(not world.clear_spot(t.at,0),"%s is in the way of walkers" % t.name)
		fight.archery.arrows = 5
		fight.player.balance = fight.player.capacity
		fight.events.clear()
		var before: int = fight.archery.spent.size()
		shoot(t.at,1.7)
		tick(40)
		check(fight.archery.spent.size()==before+1 and fight.archery.spent[-1].end==Archery.BUTT and "Dead centre." in fight.events,"an arrow sent at %s goes into it and says so" % t.name)
	far.sort()
	check(far[0]<4.5 and far[3]>8.5 and far[3]<Archery.FARTHEST and far[1]-far[0]>1 and far[2]-far[1]>1 and far[3]-far[2]>1,"near, far and between, all within reach (%s)" % str(far))
	# Off to one side counts for less.
	check(Archery.verdict({"off":0.0})!=Archery.verdict({"off":.25}) and Archery.verdict({"off":.25})!=Archery.verdict({"off":.45}),"and it says how near the middle")
	# Something alive in front of the straw is struck first.
	in_yard()
	var beast = fight.actors[0]
	fight.only([beast])
	var t: Dictionary = butts[0]
	beast.health = beast.definition.health
	beast.asleep = false
	beast.point = SPOT.lerp(t.at,.5)
	check(fight.archery.first_met(fight,Archery.trace(world,SPOT,SPOT.direction_to(t.at),9.0),0,9)==beast,"a creature in front of the straw is met first")

# ------------------------------------------------------------ the loan

func lending():
	in_yard()
	var book = preload("res://wardrobe.gd").new()
	book.bind(fight)
	fight.archery.take_up(false)
	check(not book.take_tool("practice_bow") and not fight.archery.bow,"no loan, no bow")
	var place: Vector2 = Services.Residents.PEOPLE[Services.ARCHER].place
	check(place.distance_to(SPOT)<2.65 and Services.Residents.nearest(SPOT)==Services.ARCHER,"Linnet can be spoken to from the spot")
	Services.greet(book,Services.ARCHER)
	check(not book.owns(Archery.LOAN) and not fight.archery.bow,"a greeting lends nothing")
	for path in ["Traveller","Fighter","Healer"]:
		book.profession = path
		book.bag.erase(Archery.LOAN)
		fight.archery.take_up(false)
		fight.archery.arrows = 0
		book.stone = path=="Healer"
		var said: Dictionary = Services.answer(book,Services.ARCHER,Services.BOW_TOPIC,true)
		check(fight.archery.bow and fight.archery.arrows==Archery.QUIVER and book.bag.has(Archery.LOAN) and said.message,"a %s is lent a bow and a full quiver" % path)
		check(not book.stone,"in both hands")
	fight.archery.arrows = 3
	Services.greet(book,Services.ARCHER)
	check(fight.archery.arrows==Archery.QUIVER,"saying hello fills the quiver")
	fight.events.clear()
	Services.greet(book,Services.ARCHER)
	check(fight.events.is_empty(),"a full one is not remarked on")
	Services.answer(book,Services.ARCHER,Services.BOW_TOPIC,true)
	check(book.bag.get(Archery.LOAN,0)==1,"it is lent once")
	# One pair of hands.
	book.add(book.TORCH)
	check(book.hold(book.TORCH,"Left") and not fight.archery.bow,"a torch puts the bow away")
	check(book.take_tool("practice_bow") and book.holding(book.TORCH)=="" and book.bag.get(book.TORCH,0)>0,"and the bow the torch")
	check(book.show_stone(true) and not fight.archery.bow,"a moonstone puts the bow away")
	check(book.take_tool("practice_bow") and not book.stone,"and the bow the moonstone")
	check(not book.take_tool("practice_bow") and book.put_by() and not book.put_by(),"asking for what is so changes nothing")
	var saved := JSON.stringify(book.public_record())
	check(Archery.LOAN in saved and not "arrows" in saved,"only the bow is remembered")

# ------------------------------------------------------------ online

func party(names: Array):
	var server = World.new(Motion.new(),"user://archery-%d/" % randi())
	for i in names.size():
		check(server.join(names[i],i+2)=="",names[i]+" joins")
		var g = server.people[names[i]]
		g.fight.motion.point = SPOT+Vector2(i*1.2,-i*.6)
		g.fight.motion.storey = 0
	return server

# One tick with this input from them, through the bytes a client would send.
func say(server,g,heading: Vector2,active:=false,aiming:=false,pull:=0.0,let_go:=0,lost:=false):
	var input := Protocol.read_steer(Protocol.steer_bytes(g.sequence+1 if not lost else g.sequence+2,heading,active,aiming,pull,let_go))
	server.steer(g,input[0],input[1],input[2],input[3])

func online():
	var server = party(["Mara","Oren"])
	var g = server.people.Mara
	var o = server.people.Oren
	var f = g.fight
	check(f.archery!=null and not f.archery.bow and not f.archery.foreseen,"the server keeps everybody's bow, and nobody starts with one")
	server.step()
	server.action(g,1,"tool","practice_bow","on")
	check(not f.archery.bow and "Linnet" in " ".join(f.events),"no loan, and it says who lends them")
	# The right button without a bow turns them round and no more.
	say(server,g,Vector2.UP,false,true,1.0,0)
	server.step()
	check(f.player.facing.is_equal_approx(Vector2.DOWN) and f.archery.aiming,"without a bow it turns them")
	say(server,g,Vector2.ZERO,false,false,0.0,1)
	server.step()
	check(f.archery.flights.is_empty() and not f.archery.aiming,"and nothing flies")
	server.action(g,2,"meet",Services.ARCHER,"")
	var said: Dictionary = server.action(g,3,"answer",Services.ARCHER,Services.BOW_TOPIC)
	check(said.has("message") and f.archery.bow and f.archery.arrows==Archery.QUIVER,"Linnet lends one online")
	server.action(g,4,"tool","practice_bow","off")
	check(not f.archery.bow,"put away")
	server.action(g,5,"tool","practice_bow","on")
	check(f.archery.bow,"and taken up")
	# At the farthest straw, and who sees what of it.
	var t: Dictionary = server.habitat.motion.map.targets.filter(func(b): return b.at.distance_to(SPOT)>8.5)[0]
	var way: Vector2 = t.at.direction_to(f.motion.point)
	f.events.clear()
	var seen := false
	for i in 100:
		say(server,g,way,false,true,1.0,1)
		server.step()
		if i==40:
			var row: Array = told(server,o).Mara
			seen = row[29] and row[30]>.2 and row[30]<.6 and row[31]==1 and row[32].is_empty()
	check(seen,"others see the bow being drawn, and not how many arrows there are")
	check(server.tick-g.idle_tick<=2 and server.tick-o.idle_tick>90,"whoever only stands and shoots is not idle")
	say(server,g,Vector2.ZERO,false,false,0.0,2)
	server.step()
	check(f.archery.flights.size()==1 and f.archery.arrows==Archery.QUIVER-1 and f.player.balance<f.player.capacity,"letting go shoots, once, and is paid for")
	var own: Array = told(server,g).Mara
	var theirs: Array = told(server,o).Mara
	check(own[31]==Archery.QUIVER-1 and own[32].is_empty(),"the archer is told how many are left")
	check(theirs[32].size()==4 and theirs[32][1].is_equal_approx(f.motion.point),"the others where it left from")
	var again := Archery.trace(world,theirs[32][1],theirs[32][2],theirs[32][3])
	check(again.end==Archery.BUTT and again.butt.name==t.name,"and work out for themselves that it goes into the straw")
	for i in 50:
		say(server,g,Vector2.ZERO,false,false,0.0,2)
		server.step()
	check("Dead centre." in f.events and f.archery.arrows==Archery.QUIVER-1,"the server says where it went")
	check(told(server,o).Mara[32].is_empty(),"and in a moment no more is said of it")
	# The packet that told of letting go is lost: the next one still tells.
	for i in 70:
		say(server,g,way,false,true,1.0,2)
		server.step()
	server.step()
	say(server,g,Vector2.ZERO,false,false,0.0,3,true)
	server.step()
	check(f.archery.arrows==Archery.QUIVER-2,"a lost packet loses no shot")
	# Lowered, not let go.
	for i in 70:
		say(server,g,way,false,true,1.0,3)
		server.step()
	say(server,g,Vector2.ZERO,false,false,0.0,3)
	server.step()
	check(f.archery.arrows==Archery.QUIVER-2 and not f.archery.aiming,"a bow that is lowered keeps its arrow")
	# Gone quiet while aiming.
	for i in 30:
		say(server,g,way,false,true,1.0,3)
		server.step()
	for i in 40:
		server.step()
	check(not f.archery.aiming,"a link gone quiet lowers the bow")
	g.fight.player.health = 0
	server.step()
	check(f.archery.flights.is_empty() and not f.archery.aiming,"whoever falls lets go of it all")

# Their view, by way of the bytes.
func told(server,viewer) -> Dictionary:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(server.snapshot(viewer),server.habitat.actors),server.habitat.actors)[1]

func unfair():
	check(Protocol.read_steer(PackedByteArray([1,0,0,0,0,0,0,0,0,0,0,0,0,1])).is_empty(),"the old steering packet is refused")
	var odd := Protocol.steer_bytes(1,Vector2.ZERO,false)
	for flags in [6,7,8,255]:
		odd[13] = flags
		check(Protocol.read_steer(odd).is_empty(),"unknown flags are refused, and aiming while leading: %d" % flags)
	var server = party(["Mara","Oren"])
	var g = server.people.Mara
	var o = server.people.Oren
	var f = g.fight
	server.step()
	# Asking for the bow somewhere else, or as somebody who was lent none.
	f.motion.point = SPOT+Vector2(-40,0)
	server.action(g,1,"meet",Services.ARCHER,"")
	server.action(g,2,"answer",Services.ARCHER,Services.BOW_TOPIC)
	check(not g.book.owns(Archery.LOAN) and not f.archery.bow,"nobody is lent a bow from across town")
	g.book.add(Archery.LOAN)
	server.action(g,3,"tool","practice_bow","on")
	f.archery.arrows = 0
	server.action(g,4,"meet",Services.ARCHER,"")
	check(f.archery.arrows==0,"nor given arrows")
	f.motion.point = SPOT
	f.archery.fill()
	# Letting go every tick, claiming the longest pull each time.
	for i in 60:
		say(server,g,Vector2.UP,false,true,1.0,i%256)
		server.step()
	check(f.archery.arrows==Archery.QUIVER,"hammering the button draws nothing")
	# Claiming to run while aiming.
	var stood: Vector2 = f.motion.point
	for i in 60:
		say(server,g,Vector2.UP,true,true,1.0,59)
		server.step()
	check(f.motion.point==stood and f.archery.reach()<Archery.FARTHEST*.8,"nobody runs while aiming, nor draws sooner by saying so")
	# A creature after somebody else is not drawn off them by a blunt arrow.
	var s = server.habitat.at_den("ReedSouth")
	server.habitat.settle(s)
	server.habitat.get_up(s)
	s.point = s.home
	s.alert = true
	s.quarry = "Oren"
	o.fight.motion.point = s.home+Vector2(3,0)
	f.motion.point = s.home+Vector2(-6,0)
	f.player.hand = 99.0
	f.pierce(s,Archery.BLUNT,"Mara",server.tick)
	check(s.quarry=="Oren","an arrow does not draw a creature off somebody it is after")
	# At rest, it comes for the archer, noticed or not.
	s.alert = false
	s.quarry = ""
	o.fight.motion.point = s.home+Vector2(40,0)
	s.definition = s.definition.duplicate()
	s.definition.aggro_radius = 2.0
	s.definition.give_up_distance = 4.0
	f.motion.point = s.home+clear_way(s.home,9)*8.9
	f.pierce(s,Archery.BLUNT,"Mara",server.tick)
	var before: float = s.point.distance_to(f.motion.point)
	for i in 60:
		server.step()
	check(s.quarry=="Mara" and s.alert and s.point.distance_to(f.motion.point)<before-1,"at rest, it comes for whoever shot it")
	# What a kill teaches reaches as far as the bow does.
	s = server.habitat.at_den("ReedSouth",1) if server.habitat.den("ReedSouth").size()>1 else s
	server.habitat.settle(s)
	server.habitat.get_up(s)
	s.definition = s.definition.duplicate()
	s.point = s.home
	f.motion.point = s.home+clear_way(s.home,9)*8.9
	f.player.health = f.player.vitality
	f.player.balance = f.player.capacity
	f.archery.force = 1.0
	f.archery.take_up(true)
	s.health = 1
	var knew: int = g.book.practice
	f.archery.launch(Archery.trace(f.motion,f.motion.point,f.motion.point.direction_to(s.point),9.0),900)
	for i in 40:
		server.step()
	check(s.health==0 and g.book.practice>knew,"a creature felled from nine metres teaches its archer")

# A client foresees its own aim, and agrees with the server all along.
func foreseen():
	var server = party(["Mara"])
	var g = server.people.Mara
	g.book.add(Archery.LOAN)
	server.step()
	server.action(g,1,"tool","practice_bow","on")
	var mine := Encounter.new(Motion.new(),true)
	mine.archery = Archery.new()
	mine.archery.foreseen = true
	var guess := Prediction.new()
	var delayed := []
	var worst := 0.0
	var turned := 0.0
	var way := Vector2.LEFT
	var flew := 0
	guess.accept(mine,through(server,g,mine),"Mara")
	check(mine.archery.bow and mine.archery.arrows==Archery.QUIVER,"the client is told it has a bow")
	for i in 420:
		var aiming: bool = i%140>30 and i%140<125
		var heading := way.rotated(.3*sin(i*.05))
		if aiming and not mine.archery.aiming:
			mine.archery.begin(mine)
		elif not aiming and mine.archery.aiming:
			mine.archery.release(mine)
			flew += mine.archery.flights.size()
		if mine.archery.aiming:
			mine.archery.point(mine,heading,.5)
		guess.predict(mine,heading,not aiming,mine.archery.aiming)
		delayed.append([guess.sequence,heading,not aiming,mine.archery.aiming,mine.archery.pull,mine.archery.let_go])
		mine.archery.advance(mine,DT)
		# Six ticks each way, and one packet in nine lost.
		if delayed.size()>6:
			var p: Array = delayed.pop_front()
			if p[0]%9!=4:
				var input := Protocol.read_steer(Protocol.steer_bytes(p[0],p[1],p[2],p[3],p[4],p[5]))
				server.steer(g,input[0],input[1],input[2],input[3])
		server.step()
		if i%3==0:
			var facing: Vector2 = mine.player.facing
			guess.accept(mine,through(server,g,mine),"Mara")
			if i>40:
				worst = maxf(worst,guess.correction)
				if mine.archery.aiming:
					turned = maxf(turned,absf(facing.angle_to(mine.player.facing)))
		if g.fight.motion.point.distance_to(SPOT)>25:
			way = -way
	check(flew==3 and g.fight.archery.loosed==3 and g.fight.archery.arrows==Archery.QUIVER-3,"three shots foreseen, three shot (%d, %d)" % [flew,g.fight.archery.loosed])
	check(mine.archery.arrows==Archery.QUIVER-3 and is_equal_approx(mine.player.balance,g.fight.player.balance) or absf(mine.player.balance-g.fight.player.balance)<3,"the client never spends an arrow of its own")
	check(worst<.35,"stopping to aim is foreseen (worst correction %.2f m)" % worst)
	check(turned<.02,"and so is turning round (%.3f)" % turned)

func through(server,g,mine) -> Array:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(server.snapshot(g),server.habitat.actors),mine.actors)

# ------------------------------------------------------------ the scene

func scene():
	var game := Pointed.new()         # as coast.tscn puts it together
	var ears: Node = load("res://audio/soundscape.gd").new()
	ears.name = "Soundscape"
	game.add_child(ears)
	root.add_child(game)
	await process_frame
	var bow = game.fight.archery
	check(bow!=null and not bow.bow and not bow.foreseen,"solo play starts with the sword")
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
	check(not bow.bow and "Linnet" in game.fight.events[-1],"Q before the loan says who lends bows")
	game.book.add(Archery.LOAN)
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
	var kept := str(game.book.worn)+str(game.book.bag)
	check(not "arrow" in kept and kept.count("bow")==1 and not "bow" in str(game.book.worn),"one bow in the satchel, no arrows, and nothing worn")
	# The straw in the yard: a ring at its feet once the shot would reach it.
	var butt: Node3D = game.get_tree().get_nodes_in_group("targets")[0] if game.get_tree().get_nodes_in_group("targets") else null
	if butt:
		check(butt.visible,"targets are drawn in play")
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
			game.hero.set_body(look)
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
			game.hero.set_body("human_m")
	game.dev.use("restart")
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
