extends SceneTree

# 0.44: fire that burns and lights, the cliffs at the three viewpoints, and
# Vey's cottage. How they look still needs eyes; this keeps what the look
# depends on, and what a walker can and cannot do there.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hearths.gd
const Map = preload("res://world/map.gd")
const Motion = preload("res://motion.gd")
const CAMPFIRE := Vector2(1474,3894)
const TORCH := Vector2(1445.5,3893)
const AWAY := Vector2(1033,1994)
# Where to stand, the box of coast round it, and somewhere in sight that a
# traveller will want to walk to: two headlands and the smugglers' fire.
const VIEWS := [
	[Vector2(1030,4313),Rect2(910,4200,170,300),Vector2(980,4462)],
	[Vector2(907,5157),Rect2(805,5070,160,240),Vector2(850,5272)],
	[Vector2(1033,1994),Rect2(890,1860,270,330),Vector2(914,2045)]]
const CAMERA_DOWN := 34.0
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	await fires(scene)
	cliffs()
	cottage()
	scene.queue_free()
	await process_frame
	print("Hearths failures ",failures)
	quit(1 if failures else 0)

func go(scene,p: Vector2):
	scene.motion.point = p
	scene.motion.ensure_at(p)
	for i in 400:
		scene.stream.update(p,true)
		await process_frame
		if scene.stream.shown.has(Map.key_at(p)) and i>20:
			break
	scene.lamps.gather()

# Let some seconds of one hour pass over the lamps.
func burn(scene,p: Vector2,hour: float,seconds:=4.0) -> int:
	var most := 0
	var at := Vector3(p.x,scene.motion.map.height(p),-p.y)
	for i in int(seconds*30):
		scene.lamps.advance(hour,at,1/30.0)
		most = maxi(most,scene.lamps.slots.filter(func(s): return s.lamp.shadow_enabled).size())
	return most

func fires(scene):
	var lamps = scene.lamps
	check(lamps!=null,"a client has lamps")
	await go(scene,CAMPFIRE)
	burn(scene,CAMPFIRE,12.0)
	var night: Array = lamps.fires.filter(func(f): return f.lit>0)
	var day: Array = lamps.fires.filter(func(f): return f.lit==0)
	check(night.size()>=10,"torches about the village (%d)" % night.size())
	check(day.size()>=1,"and a campfire")
	check(night.all(func(f): return not f.node.visible),"no torch burns at noon")
	check(day.all(func(f): return f.node.visible),"the campfire burns all day")
	check(lamps.slots.all(func(s): return not s.lamp.shadow_enabled),"nothing throws lamp shadows by day")
	var most := burn(scene,CAMPFIRE,22.0)
	check(night.all(func(f): return f.node.visible),"every torch burns at night")
	check(most==1 and lamps.caster!=null,"one fire throws shadows, never two (%d)" % most)
	var lit: Array = lamps.slots.filter(func(s): return s.lamp.visible)
	check(lit.size()>=4 and lit.size()<=lamps.POOL,"some lamps lit, no more than the pool (%d)" % lit.size())
	check(lit.any(func(s): return s.place.fire),"fires among them")
	# Dusk: lit one after another, not all together.
	var counts := {}
	for i in 60:
		var hour := 18.5+i*.05
		lamps.advance(hour,Vector3(CAMPFIRE.x,2,-CAMPFIRE.y),.1)
		counts[night.filter(func(f): return f.node.visible).size()] = true
	check(counts.size()>=4,"lit one by one at dusk (%s)" % [counts.keys()])
	# The light moves: a still lamp would throw still shadows.
	burn(scene,TORCH,22.0)
	var fire: Array = lamps.slots.filter(func(s): return s.lamp.visible and s.place.fire)
	check(fire.size()>0,"a torch lights the lane")
	if fire:
		var spots := {}
		var levels := {}
		for i in 20:
			burn(scene,TORCH,22.0,.1)
			spots[fire[0].lamp.global_position.snappedf(.001)] = true
			levels[snappedf(fire[0].lamp.light_energy,.01)] = true
		check(spots.size()>10 and levels.size()>5,"its light sways and flickers (%d places, %d strengths)" % [spots.size(),levels.size()])
	# A long jump: the old places go with their tiles.
	await go(scene,AWAY)
	burn(scene,AWAY,22.0,2.0)
	check(lamps.slots.all(func(s): return s.place==null or s.place.at.distance_to(Vector3(AWAY.x,0,-AWAY.y))<120.0),"no lamp stays behind after a jump")

# Every open spot that can be reached on foot from `from` inside the box.
func reach(map,from: Vector2,box: Rect2) -> Dictionary:
	var seen := {Vector2i(from.floor()):true}
	var edge := [Vector2i(from.floor())]
	while edge:
		var cell: Vector2i = edge.pop_back()
		for way in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = cell+way
			if seen.has(next) or not box.has_point(Vector2(next)) or map.blocked(Vector2(next)+Vector2(.5,.5)):
				continue
			seen[next] = true
			edge.append(next)
	return seen

func cliffs():
	var map = Map.shared()
	map.ensure_all()
	for site in VIEWS:
		var stand: Vector2 = site[0]
		check(not map.blocked(stand),"the viewpoint %s is open ground" % stand)
		# Straight on toward the view, and thirty degrees to either side.
		for turn in [0,30,60]:
			var m := Motion.new()
			m.point = stand
			m.ensure_at(stand)
			var way := Vector2(-sin(deg_to_rad(turn)),cos(deg_to_rad(turn)))
			# They may slide along the edge and walk down where it is gentle.
			var heights := []
			var fell := 0.0
			for i in 60*12:
				m.step(way,true,1/60.0)
				heights.append(map.height(m.point))
				if i>=15:
					fell = maxf(fell,heights[i-15]-heights[i])
			check(fell<2.2,"the brink at %s stops a walker going %d° west (%.1f m down in a quarter second)" % [stand,turn,fell])
		# The camera is behind and above. Nobody may stand where rock comes
		# between it and them, whichever way it is turned.
		var hidden := 0
		var worst := Vector2.ZERO
		var open := reach(map,stand,site[1])
		for cell in open:
			if (cell.x+cell.y)%3:
				continue
			var p := Vector2(cell)+Vector2(.5,.5)
			var eye: float = map.height(p)+1.2
			for turn in [0,30,45]:
				var back := Vector2(sin(deg_to_rad(turn)),-cos(deg_to_rad(turn)))
				for d in range(4,38,3):
					if map.height(p+back*d)>eye+d*tan(deg_to_rad(CAMERA_DOWN))+1.0:
						hidden += 1
						worst = p
						break
		check(open.keys().any(func(cell): return Vector2(cell).distance_to(site[2])<3.0),"from %s one can walk to %s" % [stand,site[2]])
		check(open.size()>2000,"open ground round %s (%d m²)" % [stand,open.size()])
		check(hidden==0,"nobody at %s stands behind rock (%d spots, such as %s)" % [stand,hidden,worst])

func cottage():
	var map = Map.shared()
	check(map.residents.has("loom"),"Vey is home")
	if not map.residents.has("loom"):
		return
	var vey: Vector2 = map.residents.loom.at
	var open := reach(map,Vector2(1447,3885),Rect2(1395,3850,90,80))
	var near := false
	for cell in open:
		near = near or (Vector2(cell)+Vector2(.5,.5)).distance_to(vey)<2.0
	check(near,"and can be walked up to from the lane")
	var m := Motion.new()
	m.point = Vector2(1427,3879)
	m.ensure_at(m.point)
	var nearest := INF
	for i in 60*8:
		m.step(Vector2(.2,.98).normalized(),true,1/60.0)
		nearest = minf(nearest,m.point.distance_to(Vector2(1428.5,3886)))
	check(nearest>3.0,"the cottage is solid (%.1f m from its middle)" % nearest)
