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
	var open: Array = a.fight.motion.map.ways.filter(func(way): return way.rank<=1 and not way.site).map(func(way): return way.name)
	var told: Array = view.ways.duplicate()
	open.sort()
	told.sort()
	check("WendFord" in told and "Causeway" not in told and told==open and b.book.view().ways.is_empty(),"the view names known ways only (%s of %s)" % [told,open])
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
	walked()
	print("Way failures ",failures)
	quit(1 if failures else 0)

# 0.40.1: the same walks on a motion that knows the whole map, as solo play,
# the server and every client have it (index_map: props, shore circles and
# the straight runs of shore). Before 0.40.1 the runs of shore along each
# bank stopped a pathfinder a few metres in, though the motions above, which
# hold no runs, crossed. Every step is steered; nothing is placed mid-way.
func walked():
	var indexed := Motion.new()
	indexed.index_map()
	check(not indexed.lines.is_empty() and not indexed.circles.is_empty(),"an indexed motion holds runs and circles")
	var ford := way("WendFord")
	var tide := way("LowTide")
	var both := {"WendFord":true,"LowTide":true}
	for w in [ford,tide]:
		var m := Motion.new()
		m.share_map(indexed)
		m.passes = both
		m.point = w.a
		check(walk(m,w.b,14).distance_to(w.b)<.5,"%s: a pathfinder walks the whole way, step by step (stopped %.1f m short)" % [w.name,m.point.distance_to(w.b)])
		check(walk(m,w.a,14).distance_to(w.a)<.5,"%s: and all the way back (stopped %.1f m short)" % [w.name,m.point.distance_to(w.a)])
		# Without the way the bank still holds, on the same indexed motion.
		var plain := Motion.new()
		plain.share_map(indexed)
		plain.point = w.a
		var stop: Vector2 = walk(plain,w.b,8)
		check((stop-w.a).dot(w.a.direction_to(w.b))<w.a.distance_to(w.b)*.5 and not Map.shared().blocked(stop),"%s: without Pathfinding the bank holds (%.1f m out)" % [w.name,stop.distance_to(w.a)])
		# Slightly off the line: the side of the way slides, it does not stop
		# you dead (open water lies beyond it, with no shore to slide along).
		for turn in [25.0,-40.0]:
			m.point = w.a.lerp(w.b,.25)
			m.velocity = Vector2.ZERO
			var heading: Vector2 = w.a.direction_to(w.b).rotated(deg_to_rad(turn))
			var frozen := 0
			var wet := 0.0
			for i in 360:
				var before: Vector2 = m.point
				m.step(heading,true,1.0/60)
				if m.point==before:
					frozen += 1
				if Map.shared().blocked(m.point):
					wet = maxf(wet,m.point.distance_to(Geometry2D.get_closest_point_to_segment(m.point,w.a,w.b))-w.r)
				if (m.point-w.a).dot(w.a.direction_to(w.b))>w.a.distance_to(w.b):
					break
			check(frozen==0,"%s: steering %+.0f° off the line slides along its side (%d frames stuck)" % [w.name,turn,frozen])
			check((m.point-w.a).dot(w.a.direction_to(w.b))>w.a.distance_to(w.b)-.5,"%s: and reaches the far end (%.1f of %.1f m)" % [w.name,(m.point-w.a).dot(w.a.direction_to(w.b)),w.a.distance_to(w.b)])
			check(wet<=0.0,"%s: never in the water beside the way (%.3f m out)" % [w.name,wet])
	# Real props still stand in a way: a rock set down across it, or a row
	# of a prop's circles (a wall), stops a pathfinder; the same row as a
	# ground edge (a run of shore) does not.
	var mid: Vector2 = ford.a.lerp(ford.b,.5)
	var rock := Motion.new()
	rock.obstacles = [Vector3(mid.x,mid.y,1.6)]
	rock.index_map()
	rock.passes = both
	rock.point = ford.a
	var after_rock: Vector2 = walk(rock,ford.b,8)
	check(after_rock.x<mid.x and after_rock.distance_to(mid)>=1.6-.002,"a rock across a way still stops you (%.2f m from it)" % after_rock.distance_to(mid))
	# (Map.PROP and Map.EDGE: a prop's row, a run of shore.)
	for kind in [0.0,1.0]:
		var walled := Motion.new()
		walled.index_map()
		walled.passes = both
		walled.index_line(AABB(Vector3(mid.x,mid.y-4,.6),Vector3(mid.x,mid.y+4,kind)))
		walled.point = ford.a
		var end: Vector2 = walk(walled,ford.b,8)
		if kind==0.0:
			check(end.x<mid.x-.59,"a wall across a way still stops you (%.2f m short of it)" % (mid.x-end.x))
		else:
			check(end.distance_to(ford.b)<.5,"a run of shore across a way does not (%.1f m short)" % end.distance_to(ford.b))
	# Creatures never take a way, on the indexed map either.
	var p: Vector2 = ford.a
	var beast := Motion.new()
	beast.share_map(indexed)
	beast.passes = both
	for i in 600:
		p = beast.constrain(p,p+Vector2(.06,0),false)
	check(p.x<ford.a.x+10,"a creature cannot take the ford on the indexed map")
	# On the server, a traveller steered across each way and back, and their
	# own client predicting every step: the same positions, bit for bit.
	var server_map := Motion.new()
	server_map.share_map(indexed)
	var w = World.new(server_map,"user://ways-walked/")
	w.join("Tarn",2)
	var g = w.people.Tarn
	g.book.lessons.Pathfinding = Training.threshold(2)
	g.book.apply_training()
	var client := Book.new()
	client.bind(Encounter.new(Motion.new()))
	client.fight.motion.share_map(indexed)
	client.restore_view(Protocol.read_message(Protocol.message(Protocol.S_RECORD,[g.book.view(),[],{},""]))[0])
	check(client.fight.motion.passes.has("WendFord") and client.fight.motion.passes.has("LowTide"),"the client is told both ways")
	var prediction = load("res://prediction.gd").new()
	var seq := 0
	for x in [ford,tide]:
		g.fight.motion.point = x.a
		g.fight.motion.velocity = Vector2.ZERO
		client.fight.motion.point = g.fight.motion.point
		client.fight.motion.velocity = Vector2.ZERO
		var same := true
		for target in [x.b,x.a]:
			for i in 900:
				if g.fight.motion.point.distance_to(target)<.3:
					break
				var heading: Vector2 = g.fight.motion.point.direction_to(target)
				seq += 1
				w.steer(g,seq,heading,true)
				w.step()
				prediction.move(client.fight,heading,true)
				same = same and client.fight.motion.point==g.fight.motion.point
			check(g.fight.motion.point.distance_to(target)<.3,"%s on the server: steered to the %s end (%.1f m short)" % [x.name,"far" if target==x.b else "near",g.fight.motion.point.distance_to(target)])
		check(same,"%s: the client predicts every step exactly" % x.name)
