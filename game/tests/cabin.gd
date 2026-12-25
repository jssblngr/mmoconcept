# SPOILERS (docs/teachers.md). The house on the hill: whom its keeper answers about
# it, that nobody gets in or stuck, that there is a way all round it, that it hides
# the pool from no view, and that its pipe smokes round noon and at no other time.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/cabin.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Moonlight = preload("res://moonlight.gd")
const Residents = preload("res://residents.gd")
const Places = preload("res://tests/places.gd")
const Lamps = preload("res://lamps.gd")
const HOUSE := Vector2(1437.2,6130.6)
const BOAT := Vector2(1439.93,6130.35)

var failures := 0
var w
var request := 0
var pool: Vector2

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
	var m := Motion.new()
	m.index_map()
	w = World.new(m,"user://cabin")
	pool = w.pool.centre
	w.clock.running = false
	w.clock.hour = 12.0
	questions()
	walls()
	views()
	hours()
	await solo()
	print("Cabin failures ",failures)
	quit(1 if failures else 0)

func act(g,verb: String,id:="",key:="") -> Dictionary:
	request += 1
	return w.action(g,request,verb,id,key)

func questions():
	check(w.join("Moss",2)=="","join")
	var g = w.people.Moss
	g.fight.motion.point = pool+Vector2(-1.75,-2)
	g.halt()
	var asked: Dictionary = Moonlight.DATA.asked
	check(asked.keys()==["house","boat"],"two questions")
	var met: Dictionary = act(g,"meet","moonwright")
	check(met.offers.is_empty(),"a stranger is offered neither")
	var plain: Dictionary = act(g,"answer","moonwright","nonsense")
	for key in asked:
		check(act(g,"answer","moonwright",key)==plain,"nor told anything who asks all the same (%s)" % key)
		check(not Residents.PEOPLE.moonwright.topics.values().any(func(t): return t.contains(asked[key].says)),"nor is it among what anybody may ask")
	Moonlight.give(g.book,w.clock.day)
	act(g,"bye")
	met = act(g,"meet","moonwright")
	for key in asked:
		check([key,asked[key].ask] in met.offers,"whoever has been in the pool may ask: "+asked[key].ask)
		check(act(g,"answer","moonwright",key).message==asked[key].says,"and is told: "+asked[key].says)
	# Pip never lets on where he learned to build, or whose the name was.
	for key in asked:
		for word in ["sinner","refuge","longreach","moon’s","board","north","cast out"]:
			check(not word in (asked[key].ask+asked[key].says).to_lower(),"no answer gives more away (%s)" % word)
	act(g,"bye")
	g.fight.motion.point = Residents.PEOPLE.tidekeeper.place+Vector2(0,-1.4)
	met = act(g,"meet","tidekeeper")
	check(not met.offers.any(func(o): return asked.has(o[0])) and act(g,"answer","tidekeeper","house").get("message","")!=asked.house.says,"and nobody else is asked about it")
	w.leave("Moss")
	w.people.erase("Moss")

# From every side straight at it, for four seconds each.
func walls():
	check(w.join("Fern",2)=="","join")
	var g = w.people.Fern
	var m = g.fight.motion
	var inside := 0
	var stuck := 0
	for i in 32:
		var from := HOUSE+Vector2.from_angle(i*TAU/32)*6.0
		if not m.clear_spot(from):
			continue
		m.point = from
		m.velocity = Vector2.ZERO
		for k in 240:
			w.steer(g,g.sequence+1,m.point.direction_to(HOUSE),true)
			w.step()
		var off: Vector2 = m.point-HOUSE
		inside += int(absf(off.x)<1.7 and absf(off.y)<2.3)
		# And away again.
		for k in 90:
			w.steer(g,g.sequence+1,from.direction_to(m.point)*-1.0,true)
			w.step()
		stuck += int(m.point.distance_to(HOUSE)<4.5)
	check(inside==0,"nobody walks into it (%d)" % inside)
	check(stuck==0,"nor sticks to it (%d)" % stuck)
	w.leave("Fern")
	w.people.erase("Fern")
	var h = w.habitat.motion
	h.ensure_at(HOUSE)
	check(not h.clear_spot(BOAT) and not h.clear_spot(BOAT+Vector2(0,1.9)) and not h.clear_spot(BOAT-Vector2(0,1.9)),"nor over the boat")
	var round_ := [Vector2(-3.6,-3.6),Vector2(4.6,-3.8),Vector2(4.6,4.2),Vector2(-3.6,4.2)].map(func(p): return HOUSE+p)
	for i in 4:
		check(h.clear_spot(round_[i]) and Places.open_line(h,round_[i],round_[(i+1)%4]),"there is a way all round it (%d)" % i)
	check(not Places.route(h,Vector2(1440,6042),pool+Vector2(0,-2.5),30.0).is_empty(),"and up the hill to the pool as before")
	check(h.clear_spot(Residents.PEOPLE.moonwright.place+Vector2(-1.4,0)),"with room beside the keeper")

# The play camera looks down 34 degrees and north, or 30 or 45 west of it.
func views():
	var ground: float = w.habitat.motion.map.height(HOUSE)
	var box := AABB(Vector3(HOUSE.x-2.6,ground-.6,-HOUSE.y-3.0),Vector3(6.4,3.9,6.2))
	for turn in [0,30,45]:
		var back := Basis(Vector3.UP,deg_to_rad(turn))*Basis(Vector3.RIGHT,-deg_to_rad(Motion.PITCH))*Vector3.BACK
		for i in 12:
			var p: Vector2 = pool+Vector2.from_angle(i*TAU/12)*1.6
			var at := Vector3(p.x,w.habitat.motion.map.height(p),-p.y)
			check(box.intersects_segment(at,at+back*60.0)==null,"it never stands before the pool (%d, %d)" % [turn,i])

func hours():
	for h in [0.0,5.0,8.0,10.5,15.0,18.0,20.0,23.9]:
		check(Lamps.noon(h)==0.0,"no smoke at %.1f" % h)
	check(Lamps.noon(12.0)==1.0 and Lamps.noon(13.0)==1.0,"but at noon")

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.running = false
	var go := func(p: Vector2):
		scene.motion.ensure_at(p)
		scene.motion.point = p
		scene.motion.storey = 0
		scene.stream.update(p,false)
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and Rect2(Vector2(key)*192.0,Vector2(192,192)).has_point(p):
				var path: String = stream.Map.scene_path(key)
				stream.place(key,ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) else load(path))
		stream.coverage_changed.emit()
		scene.sync_view()
	scene.lamps.advance(12.0,scene.hero.position,.1)
	check(scene.lamps.noons.is_empty(),"solo: far off nobody thinks of it")
	go.call(pool+Vector2(-1.75,-2))
	check(scene.lamps.noons.size()==1,"solo: near by there is one pipe")
	var smoke = scene.lamps.noons[0]
	for one in [[12.0,true],[16.0,false],[23.0,false],[13.0,true],[7.0,false]]:
		scene.lamps.advance(one[0],scene.hero.position,.1)
		check(smoke.visible==one[1],"solo: at %d it %s" % [one[0],"smokes" if one[1] else "doesn’t"])
	var house = smoke.get_parent()
	check(house.position.distance_to(Vector3.ZERO)>1 and absf(house.global_position.x-HOUSE.x)<.1 and absf(house.global_position.z+HOUSE.y)<.1 and absf(house.global_rotation.y)<.01,"solo: it stands where it should, its door to the south (%s)" % house.global_position)
	check(house.board_gone and house.get_node("Logs").mesh.get_surface_count()==2 and house.get_node("_Grass").multimesh.instance_count>200,"solo: with a place where a board has been, and grass on it")
	check(not scene.lamps.places.any(func(p): return p.get("prop")==house),"solo: and no light of its own")
	# What the window shows.
	var rows := func(): return scene.talk.groups().map(func(group): return group[1].map(func(r): return r.key)).reduce(func(a,x): return a+x,[])
	scene.converse("moonwright")
	check(not "house" in rows.call(),"solo: a stranger sees no question")
	scene.talk.hide()
	Moonlight.give(scene.book,scene.clock.day)
	scene.converse("moonwright")
	check("house" in rows.call() and "boat" in rows.call(),"solo: somebody who has been in the pool sees both (%s)" % [rows.call()])
	for group in scene.talk.groups():
		if "house" in group[1].map(func(r): return r.key):
			check(group[0].begins_with("Ask"),"solo: among what one may ask (%s)" % group[0])
	check(scene.talk.height(scene.talk.groups())<=scene.talk.MOST,"solo: and it all fits")
	scene.queue_free()
	await process_frame
