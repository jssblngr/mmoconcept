# 0.40 Pathfinding: concealed ways only some feet know. The server decides
# who passes; others are stopped as the ground there would stop them;
# creatures never follow; the owner's client predicts the same.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/ways.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Protocol = preload("res://protocol.gd")
const Map = preload("res://world/map.gd")

var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func way(name: String) -> Dictionary:
	for w in Map.shared().ways:
		if w.name==name:
			return w
	return {}

# Walk a motion toward a point for some seconds; returns where it ends.
func walk(m,to: Vector2,seconds:=8.0) -> Vector2:
	for i in int(seconds*60):
		var heading: Vector2 = m.point.direction_to(to)
		if m.point.distance_to(to)<.3:
			break
		m.step(heading,true,1.0/60)
	return m.point

func run():
	var ford := way("WendFord")
	var tide := way("LowTide")
	var causeway := way("Causeway")
	check(ford.rank==1 and tide.rank==2 and causeway.site=="lagoon","two concealed ways and the lagoon's causeway")
	check(Map.shared().blocked(ford.a.lerp(ford.b,.5)) and Map.shared().blocked(tide.a.lerp(tide.b,.5)),"both run over water")

	# Plain feet stop at the river; Pathfinding 1 crosses the ford, not the
	# low-tide path; 2 crosses both.
	var plain := Motion.new()
	plain.point = ford.a
	check(walk(plain,ford.b).x<ford.a.x+10,"without Pathfinding the river stops you")
	var one := Book.new()
	one.bind(Encounter.new())
	one.lessons.Pathfinding = Training.threshold(1)
	one.apply_training()
	check(one.fight.motion.passes.has("WendFord") and not one.fight.motion.passes.has("LowTide"),"one rank knows the ford")
	one.fight.motion.point = ford.a
	check(walk(one.fight.motion,ford.b).distance_to(ford.b)<.5,"and crosses it")
	check(walk(one.fight.motion,ford.a).distance_to(ford.a)<.5,"both ways")
	one.fight.motion.point = tide.b
	check(walk(one.fight.motion,tide.a).distance_to(tide.b)<3,"but not the low-tide path")
	var two := Book.new()
	two.bind(Encounter.new())
	two.lessons.Pathfinding = Training.threshold(2)
	two.apply_training()
	two.fight.motion.point = tide.b
	check(walk(two.fight.motion,tide.a,10).distance_to(tide.a)<.5,"two ranks walk out to the islet")
	check(walk(two.fight.motion,tide.b,10).distance_to(tide.b)<.5,"and back to the pier")
	# Off the side of a way is still water.
	two.fight.motion.point = ford.a.lerp(ford.b,.5)
	var side: Vector2 = walk(two.fight.motion,ford.a.lerp(ford.b,.5)+Vector2(0,6),2)
	check(absf(side.y-ford.a.y)<=ford.r+.05,"the way is narrow: its sides are still river")
	# The causeway is not a Pathfinding way.
	var many := Book.new()
	many.bind(Encounter.new())
	many.lessons.Pathfinding = Training.threshold(6)
	many.apply_training()
	check(not many.fight.motion.passes.has("Causeway"),"Pathfinding does not open the lagoon")

	# Creatures never follow (constrain for a creature ignores ways).
	var m := Motion.new()
	m.passes = {"WendFord":true}
	var p: Vector2 = ford.a
	for i in 600:
		p = m.constrain(p,p+Vector2(.06,0),false)
	check(p.x<ford.a.x+10,"a creature cannot take the ford")
	var habitat := Encounter.new()
	habitat.populate()
	var s = habitat.actors[0]
	s.point = ford.a+Vector2(1,0)
	habitat.motion.passes = {"WendFord":true}
	for i in 600:
		habitat.move_creature(s,ford.b,.06)
	check(s.point.x<ford.a.x+10,"even chasing someone who can")

	# The server decides per traveller; others see them cross.
	var w = World.new(Motion.new())
	w.join("Wren",2)
	w.join("Pell",3)
	var a = w.people.Wren
	var b = w.people.Pell
	a.book.lessons.Pathfinding = Training.threshold(1)
	a.book.apply_training()
	a.fight.motion.point = ford.a
	b.fight.motion.point = ford.a+Vector2(0,1.0)
	for i in 420:
		w.steer(a,i+1,Vector2.RIGHT,true)
		w.steer(b,i+1,Vector2.RIGHT,true)
		w.step()
	check(a.fight.motion.point.x>ford.b.x-3,"the pathfinder crosses on the server")
	check(b.fight.motion.point.x<ford.a.x+10,"the other is stopped")
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors),w.habitat.actors)
	check(frame[1].has("Wren") and frame[1].Wren[0].distance_to(a.fight.motion.point)<.01,"and is seen where they are")
	# Their own client is told which ways it may predict, and nothing more.
	var view: Dictionary = a.book.view()
	check(view.ways==["WendFord"] and b.book.view().ways.is_empty(),"the view names known ways only")
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(Protocol.read_message(Protocol.message(Protocol.S_RECORD,[view,[],{},""]))[0])
	check(client.fight.motion.passes.has("WendFord"),"the client predicts the crossing")
	# A save in the water resumes on dry ground, whoever opens it.
	a.fight.motion.point = ford.a.lerp(ford.b,.5)
	var resumed: Vector2 = a.fight.motion.resume(a.fight.motion.point)
	check(not Map.shared().blocked(resumed),"a save mid-ford wakes on the bank")
	# Nobody is pulled across: a swap needs clear ground between.
	a.fight.motion.point = ford.a.lerp(ford.b,.45)
	b.fight.motion.point = a.fight.motion.point+Vector2(-1.0,0)
	var before: Vector2 = b.fight.motion.point
	w.pull(a)
	check(b.fight.motion.point==before,"no pulling a companion into the river")
	print("Way failures ",failures)
	quit(1 if failures else 0)
