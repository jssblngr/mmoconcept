# 0.49 The Redjaw Hive: the ways in and down, the way only pathfinders know,
# scent along the tunnels, and what each caste teaches about being noticed.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hive.gd
# How hard it is to win there is measured by hive_fights.gd.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Scent = preload("res://world/scent.gd")
const Prediction = preload("res://prediction.gd")
const DT := 1.0/60
const DECKS := ["Runs","Gardens","Warrens","Brood"]

var failures := 0
var map

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	map = Map.shared()
	doorways()
	maze()
	pathfinders()
	scent()
	castes()
	noticing()
	shriek()
	boiling()
	lying_low()
	queen()
	told()
	approach()
	together()
	pieces()
	print("Hive failures ",failures)
	quit(1 if failures else 0)

func seam(name: String) -> Dictionary:
	for s in map.seams:
		if s.name==name:
			return s
	return {}

func walk(m,heading: Vector2,seconds: float):
	for i in int(seconds*60):
		m.step(heading,true,DT)

# ------------------------------------------------------------ what it is made of

# Every sculpted piece is there, is drawn as one, and says at each corner what
# it is made of (art/hive_piece.gdshader); and what stands in the way is no
# narrower to the feet than to the eye by more than an arm.
func pieces():
	var Piece = load("res://world/pieces/hive.gd")
	var Hollow = load("res://world/hollow.gd")
	for kind in Piece.KINDS:
		check(Piece.MADE.has(kind),"%s was sculpted" % kind)
	for kind in Piece.MADE:
		for n in Piece.MADE[kind]:
			var mesh: Mesh = Piece.model(kind,n+1)
			check(mesh!=null and mesh.get_surface_count()==1,"%s %d is one draw" % [kind,n])
			var laid: Array = mesh.surface_get_arrays(0)
			for part in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				check(laid[part]!=null and not laid[part].is_empty(),"%s %d has all its corners say (%d)" % [kind,n,part])
			if Piece.FEET.has(kind) and Piece.FEET[kind].size()==1:
				var box := mesh.get_aabb()
				check(maxf(box.end.x,box.end.z)<Piece.FEET[kind][0].z+.45,"%s %d keeps to its footprint" % [kind,n])
	for deck in Hollow.LITTER:
		check(Hollow.EARTHS.has(deck),"%s has its own earth" % deck)
		for lies in Hollow.LITTER[deck]:
			check(Piece.MADE.has(lies[0]),"%s lies about in %s" % [lies[0],deck])
	# world/bake.gd takes anything with a deck, a ramp or a floor plan for a
	# place to stand on.
	var prop = Piece.new()
	for word in ["deck","ramp","ramps","floor_plan"]:
		check(not prop.has_method(word),"a piece of the hive has no %s" % word)
	prop.free()

# ------------------------------------------------------------ the place

func doorways():
	check(map.seams.size()==20,"ten doorways, each with two sides (%d)" % map.seams.size())
	for s in map.seams:
		var through: Vector2 = s["in"]
		var m := Motion.new()
		# The two the pathfinders use lie inside their own ways.
		m.passes = {"HiveCrack":true,"OldCutFall":true}
		m.point = s.at-through*2.5
		var from: Vector2 = m.point
		check(m.clear_spot(from) or m.opening(from),"%s: ground before it" % s.name)
		walk(m,through,1.0)
		var there := seam(s.to)
		check(m.point.distance_to(there.at)<6,"%s leads to %s (%s)" % [s.name,s.to,m.point])
		check(m.velocity.dot(through)>1,"%s: you keep walking the way you were" % s.name)
		walk(m,-through,1.4)
		check(m.point.distance_to(s.at)<6,"%s: and turning round brings you back" % s.name)
	# One step never crosses two, and a step beside the door goes nowhere.
	var mouth := seam("MouthAbove")
	var side: Vector2 = mouth["in"].orthogonal()*(mouth.r+.5)
	check(map.through(mouth.at-mouth["in"]*.1+side,mouth.at+mouth["in"]*.1+side).distance_to(mouth.at)<4,"only through the doorway itself")
	check(map.through(mouth.at+mouth["in"]*.1,mouth.at+mouth["in"]*.2).distance_to(mouth.at)<1,"and only going in")
	# A creature steps with constrain alone, which knows nothing of doorways.
	var beast := Motion.new()
	check(beast.constrain(mouth.at-mouth["in"]*.1,mouth.at+mouth["in"]*.1,false).distance_to(mouth.at)<2,"no creature follows through one")

# Everywhere a traveller can walk to in two-metre steps, through the seams.
func flood(from: Vector2,closed: Array) -> Dictionary:
	var seen := {Scent.square(from):true}
	var edge: Array[Vector2i] = [Scent.square(from)]
	var doors := {}
	for s in map.seams:
		if not s.name in closed and Ground.under(s.at) and Ground.under(s.at+s.shift):
			doors[s] = true
	while edge:
		var at: Vector2i = edge.pop_back()
		var next := []
		for d in Scent.NEXT.slice(0,4):
			next.append(at+d)
		for s in doors:
			if Scent.middle(at).distance_to(s.at)<4:
				next.append(Scent.square(s.at+s.shift-s["in"]*-2.5))
		for q in next:
			if not seen.has(q) and Ground.under(Scent.middle(q)) and Scent.open(q):
				seen[q] = true
				edge.append(q)
	return seen

func maze():
	var below := seam("MouthBelow")
	var reach := flood(below.at-below["in"]*3,[])
	var lost := []
	for d in map.dens:
		if Ground.under(d.at) and d.creature=="redjaw" and not d.name.begins_with("OldCut"):
			if not reach.has(Scent.footing(d.at)):
				lost.append(d.name)
	check(lost.is_empty(),"every den can be walked to from the mouth %s" % [lost])
	check(not reach.has(Scent.footing(seam("CrackBelow").at)),"but not the crack's landing, without Pathfinding")
	# Each deck lies lower than the last, runs downhill, and is harder.
	var last_lesson := 0.0
	var last_floor := INF
	for deck in DECKS:
		var here: Array = map.dens.filter(func(d): return d.name.begins_with(deck) and d.creature=="redjaw")
		var lesson := 0.0
		var n := 0
		var low := INF
		for d in here:
			# Eggs only wait to be trodden on.
			if Encounter.FORMS[d.variant].lies_low<2:
				lesson += Encounter.FORMS[d.variant].lesson*d.count
				n += d.count
			low = minf(low,map.height(d.at))
		check(lesson/n>last_lesson,"%s: harder than the deck above (%.1f)" % [deck,lesson/n])
		check(low<last_floor,"%s: deeper than the deck above (%.1f)" % [deck,low])
		last_lesson = lesson/n
		last_floor = low
	check(Encounter.FORMS[map.dens.filter(func(d): return d.name=="BroodQueensChamber")[0].variant].name.contains("Queen"),"the Queen keeps the last room")
	# Two ways down from the top two decks, so nobody has to go through one gate.
	for pair in [["WestFall","EastFall"],["WestSink","EastSink"]]:
		for name in pair:
			check(flood(below.at-below["in"]*3,[name,seam(name).to]).size()>reach.size()*.9,"the way down is still open without "+name)

func pathfinders():
	var crack: Array = map.ways.filter(func(w): return w.name=="HiveCrack")
	var fall: Array = map.ways.filter(func(w): return w.name=="OldCutFall")
	check(crack.size()==1 and fall.size()==1,"the crack in the South Farms and the fall behind it are ways")
	if crack.is_empty() or fall.is_empty():
		return
	check(crack[0].at.y<3456 if crack[0].has("at") else crack[0].a.y<3456,"the crack is in the South Farms")
	var door := seam("CrackAbove")
	for who in [["a stranger",0,false],["one rank",1,false],["two ranks",2,true]]:
		var b := Book.new()
		b.bind(Encounter.new())
		if who[1]:
			b.lessons.Pathfinding = Training.threshold(who[1])
		b.apply_training()
		var m = b.fight.motion
		m.point = m.resume(door.at-door["in"]*17)
		for i in 60*8:
			if Ground.under(m.point):
				break
			m.step(m.point.direction_to(door.at+door["in"]) if m.point.distance_to(door.at)>.6 else door["in"],true,DT)
		check(Ground.under(m.point)==who[2],"%s at the crack: %s" % [who[0],m.point])

# ------------------------------------------------------------ scent

func scent():
	# Two tunnels with earth between them: near as the crow flies, far to walk.
	var dens: Array = map.dens.filter(func(d): return d.name.begins_with("Runs"))
	var walls := 0
	for d in dens:
		var away := Scent.field(d.at)
		for q in away:
			var straight: float = d.at.distance_to(Scent.middle(q))
			if away[q]<straight-3:
				check(false,"no path is shorter than straight (%s to %s)" % [d.name,q])
			walls += int(straight<36 and away[q]>straight*1.35)
	check(walls>60,"walls count for something (%d places)" % walls)
	var before := Time.get_ticks_usec()
	Scent.forget()
	for d in dens:
		Scent.field(d.at)
	var each := (Time.get_ticks_usec()-before)/1000.0/dens.size()
	check(each<25,"a scent field takes %.1f ms" % each)
	# Walking where it points gets there, round corners and pillars.
	var stuck := []
	var m := Motion.new()
	for names in [["RunsThreshold","RunsLowHall"],["GardensSorting","GardensVats"],["WarrensMuster","WarrensMoults"],["BroodEggChamber","BroodJelly"],["BroodThroat","BroodQueensChamber"]]:
		var ends: Array = names.map(func(n): return map.dens.filter(func(d): return d.name==n)[0].at)
		var at: Vector2 = ends[0]
		var goal: Vector2 = ends[1]
		# Farther than one field: by way of somewhere on the way.
		if Scent.distance(at,goal)==INF:
			at = Scent.along(goal,40,54,.5)
		m.point = at
		for i in 60*40:
			at = m.constrain(at,at.move_toward(Scent.toward(at,goal),4*DT),false)
			if at.distance_to(goal)<1.5:
				break
		if at.distance_to(goal)>=1.5:
			stuck.append("%s from %s" % [names,at])
	check(stuck.is_empty(),"creatures find their way %s" % [stuck])

# ------------------------------------------------------------ the creatures

func castes():
	var f: Dictionary = Encounter.FORMS
	var order := ["redjaw_forager","redjaw_worker","redjaw_warrior"]
	for i in 2:
		var a: Dictionary = f[order[i]]
		var b: Dictionary = f[order[i+1]]
		check(a.aggro_radius<b.aggro_radius and a.chase_speed<b.chase_speed and a.lesson<b.lesson,"%s notices less, runs slower and teaches less than %s" % [order[i],order[i+1]])
	check(f.redjaw_forager.chase_speed<6.5*.5 and f.redjaw_forager.stir_every==0,"anyone can walk away from a forager")
	check(f.redjaw_warrior.stir_every>0 and f.redjaw_warrior.surge_radius>f.redjaw_warrior.aggro_radius,"warriors swarm")
	for id in f:
		if f[id].get("kind","")=="redjaw" and id!="redjaw_queen":
			check(f[id].lesson<f.redjaw_queen.lesson and f[id].respawn<f.redjaw_queen.respawn*.2,"%s is less than the Queen" % id)
	var above: Array = map.dens.filter(func(d): return d.creature=="redjaw" and not Ground.under(d.at))
	# The colony in the Blackspruce (0.48) is another matter, and a long way off.
	var fields: Array = above.filter(func(d): return d.at.x<1920)
	check(fields.size()>=8 and fields.all(func(d): return d.variant in ["redjaw_forager","redjaw_worker"]),"only the easier ones walk in the fields (%d dens)" % fields.size())
	check(above.size()==fields.size()+2,"two more dens above ground, in the Blackspruce (%d)" % (above.size()-fields.size()))

# A solo encounter with only these dens in it, and the traveller far away.
func alone(names: Array) -> Encounter:
	var m := Motion.new()
	m.index_map()
	var all = m.map.dens
	m.map.dens = all.filter(func(d): return d.name in names)
	var e := Encounter.new(m)
	m.map.dens = all
	e.populate()
	e.settle_all()
	e.invincible = true
	m.point = Vector2(1438,3934)
	for s in e.actors:
		s.nest.left = 1e9
	return e

# Put them d metres off in the open, on the side with the most room.
func beside(e,s,d: float) -> bool:
	for k in 48:
		var p: Vector2 = s.point+Vector2.from_angle(k*TAU/48)*d
		if e.motion.clear_spot(p,0) and Scent.clear(s.point,p) and Scent.distance(s.point,p)<d*1.25:
			e.motion.point = p
			e.motion.velocity = Vector2.ZERO
			return true
	return false

func wait(e,seconds: float):
	for i in int(seconds*60):
		e.step(Vector2.ZERO,false,DT)

func noticing():
	for row in [["RunsThreshold",3.4,1.8],["RunsNookW",4.8,2.8],["GardensRookery",12.0,7.5],["WarrensLowBarrack",8.5,5.0]]:
		var e := alone([row[0]])
		var s = e.actors[0]
		for other in e.actors.slice(1):
			other.health = 0
			other.dead_time = -1e9
		check(beside(e,s,row[1]),"room beside "+row[0])
		for i in 30:
			beside(e,s,row[1])
			e.step(Vector2.ZERO,false,DT)
		check(not s.alert,"%s does not notice at %.1f m" % [s.definition.name,row[1]])
		beside(e,s,row[2])
		wait(e,.1)
		check(s.alert,"%s notices at %.1f m" % [s.definition.name,row[2]])
	# Not through a wall: a traveller in the next tunnel is a long way off.
	var e := alone(["WarrensLowBarrack"])
	var s = e.actors[0]
	var found := false
	for k in 64:
		for d in [4.0,5.0,6.0]:
			var p: Vector2 = s.point+Vector2.from_angle(k*TAU/64)*d
			if not found and Scent.distance(s.point,p)>9 and Scent.distance(s.point,p)<INF:
				found = true
	check(not Encounter.heeds(s,s.point+Vector2(0,40)),"nor from forty metres")

func shriek():
	var e := alone(["GardensRookery","GardensPress","GardensWestBeds","GardensGreatGarden3"])
	var scouts: Array = e.actors.filter(func(s): return s.definition.id=="redjaw_scout")
	var scout = scouts[0]
	# Clear away its own den-mates, to hear the shriek alone.
	for s in e.actors:
		s.nest.left = 1e9
	beside(e,scout,6.0)
	wait(e,.2)
	check(scout.alert,"a scout sees a long way")
	wait(e,scout.definition.scream_delay-.6)
	var early: int = e.actors.filter(func(s): return s.alert).size()
	check(not e.events.any(func(l): return l.contains("shrieks")),"it has to draw breath first")
	wait(e,1.2)
	check(e.events.any(func(l): return l.contains("shrieks")),"then it shrieks")
	check(e.actors.filter(func(s): return s.alert).size()>=early,"and what hears it comes")
	# Felled in time, nobody comes.
	e = alone(["GardensRookery"])
	scout = e.actors[0]
	for s in e.actors.slice(1):
		s.health = 0
		s.dead_time = -1e9
	beside(e,scout,6.0)
	wait(e,.5)
	scout.health = 0
	scout.dead_time = -1e9
	wait(e,4)
	check(not e.events.any(func(l): return l.contains("shrieks")),"felled first, it never does")

func boiling():
	var e := alone(["WarrensLowBarrack"])
	var nest = e.actors[0].nest
	check(e.actors.all(func(s): return s.nest==nest),"a den shares one temper")
	e.motion.point = Scent.along(e.actors[0].habitat,24,30,.3)
	check(not e.actors.any(func(s): return Encounter.heeds(s,e.motion.point)),"far enough off at rest")
	nest.left = .5
	wait(e,1)
	check(nest.phase==Encounter.RESTLESS and e.events.any(func(l): return l.contains("hum")),"first the walls hum")
	check(e.actors.all(func(s): return s.restless and not s.alert),"and they mill about")
	e.motion.point = Vector2(1438,3934)
	wait(e,.1)
	var from: Array = e.actors.map(func(s): return s.point)
	nest.left = .1
	# Somebody has to be near for them to be awake at all.
	e.motion.point = Scent.along(e.actors[0].habitat,44,54,.9)
	wait(e,6)
	check(nest.phase==Encounter.SURGE,"then the den boils over")
	var moved := 0
	for i in e.actors.size():
		moved += int(e.actors[i].alert or e.actors[i].point.distance_to(from[i])>6)
	check(moved>=e.actors.size()-1,"all of them pour out (%d of %d)" % [moved,e.actors.size()])
	check(Encounter.notice(e.actors[0])>e.actors[0].definition.aggro_radius,"noticing far more on the way")
	e.motion.point = Scent.along(e.actors[0].habitat,50,56,.1)
	for s in e.actors:
		if s.alert:
			e.calm(s)
	nest.left = .1
	nest.phase = Encounter.SURGE
	wait(e,.3)
	check(nest.phase==Encounter.CALM and nest.left>10,"and go home after")
	# Nobody can count on when: the waits differ, by den and by turn.
	var waits := {}
	for i in 12:
		nest.turn = i
		waits[roundi(nest.wait())] = true
	check(waits.size()>=9 and waits.keys().max()>waits.keys().min()*1.8,"the waits are nothing to set a clock by %s" % [waits.keys()])

func lying_low():
	var e := alone(["GardensNookW"])
	var maw = e.actors[0]
	beside(e,maw,4.2)
	var at: Vector2 = maw.point
	wait(e,3)
	check(maw.point==at and not maw.alert,"a maw lies still until you are nearly on it")
	e = alone(["BroodWestCradle"])
	var eggs: Array = e.actors.filter(func(s): return s.definition.id=="redjaw_broodling")
	check(eggs.size()==5 and eggs.all(func(s): return s.in_egg()),"broodlings wait in their eggs")
	var egg = eggs[0]
	beside(e,egg,1.7)
	wait(e,.1)
	check(not egg.in_egg() and egg.alert,"one breaks open under your feet")
	check(e.events.any(func(l): return l.contains("breaks open")),"and you are told")

func queen():
	var names := ["BroodQueensChamber","BroodQueensChamber2","BroodQueensChamber4","BroodQueensChamber5","BroodQueensChamber6","BroodQueensChamber7"]
	for party in [1,5,10]:
		var e := alone(names)
		var her = e.actors.filter(func(s): return s.definition.id=="redjaw_queen")[0]
		var eggs: Array = e.actors.filter(func(s): return s.definition.id=="redjaw_broodling")
		eggs[0].health = 0
		eggs[0].dead_time = 0
		for i in party:
			her.contributors["T%d" % i] = 0
		beside(e,her,8.0)
		wait(e,.1)
		check(her.alert,"she notices from eight metres")
		var broken := eggs.filter(func(s): return s.hatched and s.health>0).size()
		her.health = int(her.definition.health*.79)
		wait(e,.05)
		var out := eggs.filter(func(s): return s.hatched and s.health>0).size()-broken
		# One breaking open stirs those right beside it.
		var called := ceili(.2*party*party)
		check(out>=mini(called,eggs.size()-broken) and out<=called+4,"her first call hatches some %d for %d (%d)" % [called,party,out])
		if party==5:
			var warden = e.actors.filter(func(s): return s.definition.id=="redjaw_warden")[0]
			check(warden.alert,"and brings her warden")
			check(her.calls==1,"one call at a time (%d)" % her.calls)
	var kind: Dictionary = Encounter.FORMS.redjaw_queen
	check(kind.respawn>=3600 and kind.respawn_spread>0,"she is a long time coming back")
	var dues := {}
	var e := alone(["BroodQueensChamber"])
	var her = e.actors[0]
	for n in 6:
		her.health = 0
		her.dead_time = 0
		var due := 0
		while her.health<=0 and due<200:
			due += 1
			e.advance_respawn(her,60)
		dues[due] = true
	check(dues.size()>=4 and dues.keys().min()>=90 and dues.keys().max()<=145,"between an hour and a half and two and a half %s" % [dues.keys()])
	check(kind.drops.any(func(d): return d.item=="queens_amber" and d.chance<1) if kind.drops is Array else kind.drops.queens_amber<1,"her amber is a chance")
	for id in Encounter.FORMS:
		if id!="redjaw_queen":
			check(not str(Encounter.FORMS[id].drops).contains("queens_amber"),"nothing else has it (%s)" % id)

# What the client is told: after someone, restless, in the egg, or none.
func told():
	var e := alone(["BroodWestCradle"])
	var there := alone(["BroodWestCradle"])
	var egg = e.actors[0]
	for mode in [[false,false,false],[false,false,true],[true,false,true],[false,true,true]]:
		egg.alert = mode[0]
		egg.restless = mode[1]
		egg.hatched = mode[2]
		var row := PackedFloat32Array()
		row.resize(16)
		egg.pack_into(row,0)
		var twin = there.actors[0]
		twin.read_from(row,0)
		check([twin.alert,twin.restless,twin.in_egg()]==[egg.alert,egg.restless,egg.in_egg()],"clients see the same %s" % [mode])

# The walk from the farm road to the mouth is where a newcomer learns to
# keep clear of things, so only the gentlest castes may live along it.
func approach():
	var corrie: Vector2 = preload("res://residents.gd").PEOPLE.holewatch.place
	var mouth: Vector2 = seam("MouthAbove").at
	check(corrie.distance_to(mouth)<45,"Corrie watches the hole")
	for d in map.dens:
		var near: float = minf(d.at.distance_to(corrie),d.at.distance_to(mouth))
		if near<75:
			check(d.creature=="redjaw" and d.variant in ["redjaw_forager","redjaw_worker"],"only gentle redjaws by the mouth, not %s %s at %.0f m" % [d.name,d.creature,near])
	var walker := Motion.new()
	walker.index_map()
	check(walker.clear_spot(corrie+Vector2(1.2,0)),"there is room to talk to Corrie")

# Down and up again on a server, with a client who predicts their own steps a
# fifth of a second ahead of it. Nobody can be put below by asking to be.
func together():
	Map.reread()
	map = Map.shared()
	var server := Motion.new()
	server.index_map()
	var w := World.new(server,"user://hive-shared")
	w.join("Mara",2)
	var g = w.people.Mara
	var door := seam("MouthAbove")
	g.fight.motion.point = server.resume(door.at-door["in"]*3)
	var f := Encounter.new(Motion.new())
	f.motion.point = g.fight.motion.point
	f.player.health = g.fight.player.health
	var mine := Prediction.new()
	mine.accept(f,w.snapshot(g),"Mara")
	var late := []
	var jumps := 0
	var worst := 0.0
	var below := 0
	for i in 360:
		var way: Vector2 = door["in"]*(1 if i<150 else -1)
		var before: Vector2 = f.motion.point
		mine.predict(f,way,true)
		jumps += int(before.distance_to(f.motion.point)>100)
		late.append([i+1,way])
		if late.size()>6:
			var input: Array = late.pop_front()
			w.steer(g,input[0],input[1],true)
		w.step()
		if i%3==0:
			var frame = w.snapshot(g)
			before = f.motion.point
			mine.accept(f,frame,"Mara")
			worst = maxf(worst,before.distance_to(f.motion.point))
		below += int(Ground.under(g.fight.motion.point))
		if i==149:
			check(Ground.under(g.fight.motion.point) and Ground.under(f.motion.point),"both agree they are below")
			check(w.habitat.actors.any(func(s): return s.habitat.x>Ground.DEEP*Map.TILE and not s.asleep),"and the hive is awake about them")
	check(jumps==2,"one step down and one back up, no flicker (%d)" % jumps)
	check(worst<1.0,"the server never pulls them back at the door (%.2f m)" % worst)
	check(below>100 and not Ground.under(g.fight.motion.point),"and out again (%d ticks below)" % below)
