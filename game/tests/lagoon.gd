# 0.40 the lagoon, a shared discovery: two travellers pressing both stones
# at once open the causeway; one alone never can; a Healer's touch on the
# spring sets the tide for everyone; disconnects, falls, resets, forged
# messages, late joiners and creatures. All decided by the server.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/lagoon.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Lagoon = preload("res://lagoon.gd")
const Protocol = preload("res://protocol.gd")
const Encounter = preload("res://encounter.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60

var failures := 0
var w
var way: Dictionary
var request := 0
var scene_no := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	place()
	alone()
	two()
	three()
	partial()
	disconnects()
	forged()
	late()
	creatures()
	walked()
	await solo()
	print("Lagoon failures ",failures)
	quit(1 if failures else 0)

# indexed: the server's motion knows the whole map, as on a real server
# (host.gd hands the world the scene's indexed motion): prop circles, shore
# circles and the straight runs of shore. A plain Motion.new() holds none
# of them, so ground edges are only the painted pixels.
var indexed_map: Motion
func fresh(indexed:=false) -> Array:
	scene_no += 1
	var m := Motion.new()
	if indexed:
		if not indexed_map:
			indexed_map = Motion.new()
			indexed_map.index_map()
		m.share_map(indexed_map)
	w = World.new(m,"user://lagoon-%d" % scene_no)
	var names := []
	for who in ["Aster","Briar","Cress"]:
		var name: String = who+"abcdefghijklmnop"[scene_no].to_lower()
		names.append(name)
	return names

func join(who: String,at: Vector2):
	check(w.join(who,w.people.size()+2)=="","join "+who)
	var g = w.people[who]
	g.fight.motion.point = at
	g.halt()
	return g

func hold(g,at: Vector2):
	g.fight.motion.point = at
	g.halt()

func run(seconds: float,steering:={}):
	for i in int(seconds*60):
		for g in steering:
			w.steer(g,g.sequence+1,steering[g].call(),true)
		w.step()

func open() -> bool:
	return w.lagoon.open

func shore_of(stone: Vector2) -> Vector2:
	return stone

# Where everything is.
func place():
	fresh()
	var l = w.lagoon
	check(l.present(),"the lagoon has two stones and a spring")
	var ways: Array = w.habitat.motion.map.ways.filter(func(x): return x.site==Lagoon.SITE)
	check(ways.size()==1,"one causeway belongs to the lagoon")
	way = ways[0]
	check(l.stones[0].distance_to(l.stones[1])>2*Lagoon.HOLD+20,"the stones lie far apart (%.0f m)" % l.stones[0].distance_to(l.stones[1]))
	check(l.stones[0].distance_to(l.stones[1])/6.5>Lagoon.LINGER,"too far to run between before the water returns")
	for at in l.stones+[l.spring]:
		check(w.habitat.motion.clear_spot(at),"each part stands on open ground")
	check(not w.habitat.motion.map.open_sites.has(Lagoon.SITE),"closed at first")

# One traveller, anywhere, never opens it: a long random run that jumps
# between every part, the causeway and the shore, pressing toward the
# spring as a Healer.
func alone():
	var names := fresh()
	var l = w.lagoon
	var g = join(names[0],l.stones[0])
	g.book.profession = "Healer"
	g.book.stone = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var spots: Array = l.stones+[l.spring,way.a,way.b,(way.a+way.b)*.5]
	var opened := false
	for step in 60*60*8:
		if step%45==0:
			var at: Vector2 = spots[rng.randi()%spots.size()]+Vector2(rng.randf_range(-1,1),rng.randf_range(-1,1))
			hold(g,w.habitat.motion.resume(at))
		var heading: Vector2 = Vector2.from_angle(rng.randf()*TAU) if rng.randf()<.7 else g.fight.motion.point.direction_to(l.spring)
		w.steer(g,g.sequence+1,heading,rng.randf()<.8)
		w.step()
		opened = opened or open() or l.held&3==3
	check(not opened,"one traveller alone never opens the lagoon in eight minutes of trying")
	# And cannot walk the causeway out while it is shut.
	hold(g,way.a)
	run(6,{g:func(): return way.a.direction_to(way.b)})
	# The causeway starts on the beach; they stop where the water begins.
	var stop: Vector2 = g.fight.motion.point
	check(stop.distance_to(way.b)>8 and not w.habitat.motion.map.blocked(stop),"the shut causeway does not let them out (stopped %.1f m short of the islet)" % stop.distance_to(way.b))

# Two: both stones at once open it; one holds while the other crosses; it
# closes after the last steps off, and the islet can always be left.
func two():
	var names := fresh()
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	var b = join(names[1],l.stones[1])
	run(1.0)
	check(l.held==3 and not open(),"both pressed: not yet")
	run(1.2)
	check(open() and w.habitat.motion.map.open_sites.has(Lagoon.SITE),"both pressed together for a moment opens the way")
	# B leaves the stone and crosses while A holds.
	hold(b,way.a)
	run(8,{b:func(): return b.fight.motion.point.direction_to(way.b)})
	check(b.fight.motion.point.distance_to(way.b)<1.5,"one crosses to the islet while the other holds (%.1f m short)" % b.fight.motion.point.distance_to(way.b))
	check(open(),"still open while a stone is held")
	# A steps off: the water returns.
	hold(a,l.stones[0]+Vector2(0,-6))
	run(Lagoon.LINGER+.5)
	check(not open() and not w.habitat.motion.map.open_sites.has(Lagoon.SITE),"it closes a little after the last steps off")
	run(4)
	check(l.level<.1,"the water comes back")
	# The islet is never a trap: the causeway can be walked toward shore.
	run(8,{b:func(): return b.fight.motion.point.direction_to(way.a)})
	check(b.fight.motion.point.distance_to(way.a)<1.5,"the causeway always leads back to shore (%.1f m short)" % b.fight.motion.point.distance_to(way.a))
	# Seren is there to be found.
	var seren: Vector2 = preload("res://residents.gd").PEOPLE.tidekeeper.place
	check(seren.distance_to(way.b)<8,"the tidekeeper waits beyond")

# Three: a Healer's touch on the spring while it is open sets the tide, so
# all can go with no one on the stones.
func three():
	var names := fresh()
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	var b = join(names[1],l.stones[1])
	var c = join(names[2],l.spring+Vector2(0,-1.0))
	c.book.profession = "Healer"
	c.book.stone = true
	run(2.2)
	check(open(),"open")
	run(1.0,{c:func(): return c.fight.motion.point.direction_to(l.spring)})
	check(l.set_left>0 and l.state()[3],"a Healer's touch on the spring sets the tide")
	for g in [a,b,c]:
		hold(g,way.a+Vector2(0,-3))
	run(60)
	check(open(),"a set tide stays open with nobody on the stones")
	run(Lagoon.SET_FOR-60+Lagoon.LINGER+1)
	check(not open(),"and closes in time")
	# A touch while shut only makes the spring answer.
	hold(c,l.spring+Vector2(0,-1.0))
	run(1.0,{c:func(): return c.fight.motion.point.direction_to(l.spring)})
	check(l.held==4 and not open() and l.set_left==0,"touching the spring alone lights it and nothing more")

# Each step shows: one stone sinks, both stir the water, open bares it.
func partial():
	var names := fresh()
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	run(1)
	check(l.held==1 and l.level==0,"one stone pressed: only it answers")
	var b = join(names[1],l.stones[1])
	run(1)
	check(l.level>0 and l.level<=.2 and not open(),"both pressed: the water stirs")
	run(4)
	check(open() and l.level>.9,"open: the water draws back")
	var frame: Array = w.snapshot(a)
	check(frame[6]==[3,l.level,true,false],"what a client is sent: %s" % [frame[6]])

# Disconnects and falls: only living, connected travellers hold a stone.
func disconnects():
	var names := fresh()
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	var b = join(names[1],l.stones[1])
	run(1.0)
	w.leave(b.who)
	run(2.0)
	check(not open() and l.together==0,"a traveller who drops out mid-way holds nothing")
	b = join(names[1],l.stones[1])
	run(2.2)
	check(open(),"back again, it opens")
	b.fight.player.health = 0
	w.leave(a.who)
	run(Lagoon.LINGER+.5)
	check(not open(),"a fallen traveller holds nothing either; the way closes")

# Nothing a client can send opens it: no verb, no steering trick.
func forged():
	var names := fresh()
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	for verb in ["lagoon","tide","open","site","stone","answer","meet"]:
		request += 1
		w.action(a,request,verb,"lagoon","on")
	request += 1
	w.action(a,request,"meet","tidekeeper","")
	w.steer(a,a.sequence+1,Vector2(50,50),true)
	run(3)
	check(not open() and l.together==0,"no message opens the lagoon")
	check(w.action(a,request+1,"stone","","on").is_empty() or not a.book.stone,"a non-Healer cannot take up a moonstone to touch the spring")

# A late joiner sees the lagoon as it is, through the real encoding.
func late():
	var names := fresh()
	var l = w.lagoon
	join(names[0],l.stones[0])
	join(names[1],l.stones[1])
	run(4)
	var c = join(names[2],way.a+Vector2(0,-4))
	var frame: Array = w.snapshot(c)
	var bytes := Protocol.encode_snapshot(frame,w.habitat.actors)
	var seen := Protocol.decode_snapshot(bytes,w.habitat.actors)
	check(seen.size()>=7 and seen[6][0]==3 and seen[6][2]==true and is_equal_approx(seen[6][1],l.level),"a late joiner is told the lagoon is open (%s)" % [seen[6] if seen.size()>6 else []])
	check(Protocol.decode_snapshot(Protocol.encode_snapshot(frame.slice(0,6),w.habitat.actors),w.habitat.actors)[6]==[],"a frame without the lagoon carries none")

# Creatures never take the causeway, open or not.
func creatures():
	fresh()
	var m = w.habitat.motion
	m.map.open_sites[Lagoon.SITE] = true
	var walker = Motion.new()
	# Out in the water, part way along.
	var from: Vector2 = way.a.lerp(way.b,.6)
	var to: Vector2 = way.a.lerp(way.b,.65)
	check(m.map.blocked(from) and m.map.blocked(to),"the middle of the causeway is water")
	check(walker.constrain(from,to,true)==to,"a traveller may step along the open causeway")
	check(walker.constrain(from,to,false)==from,"a creature may not")
	m.map.open_sites.erase(Lagoon.SITE)
	check(walker.constrain(from,to,true)==from,"shut: the traveller may not step out along it")
	check(walker.constrain(to,from,true)==from,"but may always step back toward shore")

# Steer g toward each point in turn, one server tick at a time; a client
# predicting the same inputs (if given) must stay with the server exactly.
# Returns how far short of the last point g stopped.
func steer_through(g,points: Array,client=null,prediction=null) -> float:
	for target in points:
		for i in 60*20:
			if g.fight.motion.point.distance_to(target)<.4:
				break
			var heading: Vector2 = g.fight.motion.point.direction_to(target)
			w.steer(g,g.sequence+1,heading,true)
			w.step()
			if client:
				prediction.move(client,heading,true)
				if client.motion.point!=g.fight.motion.point:
					check(false,"the client predicts every step on the causeway exactly (%s against %s)" % [client.motion.point,g.fight.motion.point])
					client = null
		if g.fight.motion.point.distance_to(target)>=.4:
			return g.fight.motion.point.distance_to(target)
	return 0.0

# 0.40.1: on a server whose motion knows the whole map, one traveller holds
# a stone while the other walks from the far stone round to the beach, out
# along the open causeway to the islet and back, every step steered. Before
# 0.40.1 the runs of shore stopped them 10 m out (two() above, on a plain
# motion with no runs, crossed).
func walked():
	var names := fresh(true)
	var l = w.lagoon
	var a = join(names[0],l.stones[0])
	var b = join(names[1],l.stones[1])
	run(2.2)
	check(open(),"indexed: both stones open the way")
	var client = Encounter.new(Motion.new())
	client.motion.share_map(w.habitat.motion)
	var prediction = load("res://prediction.gd").new()
	var beach: Vector2 = way.a+Vector2(0,-1.5)
	var islet: Vector2 = way.b+Vector2(0,1.5)
	var route: Array = Places.route(w.habitat.motion,b.fight.motion.point,beach)
	check(not route.is_empty() and steer_through(b,route)==0.0,"from the far stone round to the beach on foot (at %s)" % b.fight.motion.point)
	client.motion.point = b.fight.motion.point
	client.motion.velocity = b.fight.motion.velocity
	var short := steer_through(b,[islet],client,prediction)
	check(short==0.0,"indexed: out along the open causeway to the islet, step by step (%.1f m short, at %s)" % [short,b.fight.motion.point])
	check(open(),"still open while a stone is held")
	short = steer_through(b,[beach],client,prediction)
	check(short==0.0,"indexed: and back to the beach (%.1f m short, at %s)" % [short,b.fight.motion.point])
	# A little off the line: the causeway's side slides like a wall.
	steer_through(b,[way.a.lerp(way.b,.6)])
	var frozen := 0
	var heading := Vector2(0,1).rotated(deg_to_rad(-30))  # north (map y), 30° off
	for i in 180:
		var before: Vector2 = b.fight.motion.point
		w.steer(b,b.sequence+1,heading,true)
		w.step()
		if b.fight.motion.point==before:
			frozen += 1
		if b.fight.motion.point.y>way.b.y:
			break
	check(frozen==0 and b.fight.motion.point.y>way.b.y-.5,"steering 30° off the causeway slides along its side to the islet (%d ticks stuck, at %s)" % [frozen,b.fight.motion.point])
	# Out on the islet, A steps off: it closes, and the causeway still leads
	# back, now only toward shore.
	steer_through(b,[islet])
	hold(a,l.stones[0]+Vector2(0,-6))
	run(Lagoon.LINGER+4.5)
	check(not open() and l.level<.1,"indexed: it closes after the last steps off")
	var mid: Vector2 = way.a.lerp(way.b,.5)
	check(steer_through(b,[way.a.lerp(way.b,.8)])==0.0,"shut: back onto the causeway toward shore")
	var out_from: Vector2 = b.fight.motion.point
	steer_through(b,[islet+Vector2(0,1)])
	check(b.fight.motion.point.distance_to(way.a)<=out_from.distance_to(way.a)+1e-6,"shut: no step back out toward the islet (%.2f m)" % (b.fight.motion.point.distance_to(way.a)-out_from.distance_to(way.a)))
	short = steer_through(b,[mid,beach])
	check(short==0.0,"shut: the causeway leads all the way back to the beach, step by step (%.1f m short, at %s)" % [short,b.fight.motion.point])
	# Creatures never step onto it, on the indexed map either.
	w.habitat.motion.map.open_sites[Lagoon.SITE] = true
	var p: Vector2 = beach
	for i in 600:
		p = w.habitat.motion.constrain(p,p+Vector2(0,.06),false)
	check(p.y<way.a.lerp(way.b,.6).y-2 and not w.habitat.motion.map.blocked(p),"a creature cannot walk out along the open causeway (stopped at %s)" % p)
	w.habitat.motion.map.open_sites.erase(Lagoon.SITE)

# Solo play cannot open it; the development helper (F10, solo only) can
# stand on the other stone, and counts as company.
func solo():
	w.habitat.motion.map.open_sites.erase(Lagoon.SITE)
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var l = scene.lagoon
	scene.motion.point = l.stones[0]
	for i in 240:
		scene.tide(Vector2.ZERO,DT)
	check(not l.open and l.held==1,"solo, alone on a stone: nothing opens")
	scene.place_helper()
	check(scene.helper_at==l.stones[0] and scene.context().company==1,"the helper stands where left, and is company")
	scene.motion.point = l.stones[1]
	check(scene.context().company==0,"not company from across the lagoon")
	for i in 240:
		scene.tide(Vector2.ZERO,DT)
	check(l.open and scene.motion.map.open_sites.has(Lagoon.SITE),"with the helper on the other stone it opens")
	# 0.40.1: and the hero can cross it, walking from the stone round to the
	# beach, out to the islet and back, steered every frame as in play
	# (before 0.40.1 the runs of shore stopped them 10 m out, at 973.6 m).
	var beach: Vector2 = way.a+Vector2(0,-1.5)
	var islet: Vector2 = way.b+Vector2(0,1.5)
	for leg in [[Places.route(scene.motion,scene.motion.point,beach),"solo: from the stone round to the beach"],[[islet],"solo: across the open causeway to the islet with the helper"],[[beach],"solo: and back to the beach"]]:
		var target: Vector2
		for t in leg[0]:
			target = t
			for i in 60*20:
				if scene.motion.point.distance_to(target)<.4:
					break
				var heading: Vector2 = scene.motion.point.direction_to(target)
				scene.fight.step(heading,true,DT)
				scene.tide(heading,DT)
		check(scene.motion.point.distance_to(target)<.4,"%s (%.1f m short, at %s)" % [leg[1],scene.motion.point.distance_to(target),scene.motion.point])
	check(l.open,"the helper holds it open all the while")
	scene.motion.point = l.stones[0]
	scene.place_helper()
	check(not scene.helper_at.is_finite(),"F10 beside the helper sends them away")
	scene.net = Node.new()
	scene.place_helper()
	check(not scene.helper_at.is_finite(),"never online")
	scene.net.free()
	scene.net = null
	scene.queue_free()
	await process_frame
	w.habitat.motion.map.open_sites.erase(Lagoon.SITE)
