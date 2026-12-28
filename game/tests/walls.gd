# Walking along walls (0.39, part 0). Walls, fences, railings, piers and
# straight shores block with rows of circles in the bakes; the game
# joins each straight row into one capsule (world/map.gd, straight runs), so
# pushing into one at any angle short of head-on slides along it. Before
# 0.39 a row of circles caught a traveller in the dips between circles
# within about 20 degrees of head-on.
#
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/walls.gd
extends SceneTree

const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Encounter = preload("res://encounter.gd")
const Bake = preload("res://world/bake.gd")
const DT := 1.0/60
var failures := 0
var map

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

# The map comes piece by piece since 0.42, each with its own runs (map.gd collide), and
# until somebody is near there are none. So take in the country about Pebblewick first.
const REACH := 3
var around: Array[Vector2i] = []
var runs: Array[AABB] = []
var circles: Array[Vector3] = []
var loose: Array[Vector3] = []

func gather():
	map = Map.shared()
	var home: Vector2i = map.key_at(map.start_point())
	for dy in range(-REACH,REACH+1):
		for dx in range(-REACH,REACH+1):
			if map.ensure_chunk(home+Vector2i(dx,dy)):
				around.append(home+Vector2i(dx,dy))
	# A shore on an edge goes by what lies beyond, so only when all are here.
	for key in around:
		var tile = map.tiles[key]
		map.collide(tile,map.tiles)
		runs.append_array(tile.segments)
		circles.append_array(tile.prop_circles)
		circles.append_array(tile.shore_circles)
		loose.append_array(tile.loose)

func walker() -> Motion:
	var motion := Motion.new()
	motion.index_map()
	for key in around:
		motion.index_chunk(key)
	return motion

func _initialize():
	gather()
	var motion := walker()
	check_data()
	var picked := pick(motion)
	check(picked.size()>=3,"long straight blockers of every kind found (%s)" % str(picked.map(func(e): return "%s %.0f m" % [e.kind,e.length])))
	for entry in picked:
		check_slide(motion,entry)
	check_control(picked)
	check_corner(motion)
	check_junctions(motion)
	check_creature(motion)
	check_server_and_client()
	check_scripts()
	print("Wall failures ",failures)
	quit(1 if failures else 0)

func ends(s: AABB) -> Array:
	return [Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y),s.position.z]

func check_data():
	check("groups" in Map.gameplay({}),"the circle groups are part of the tile check")
	# Trees and rocks stand alone. The rest is walls and shores.
	check(runs.size()>1000 and loose.size()<circles.size()/2,"most circles join straight runs (%d runs, %d loose of %d)" % [runs.size(),loose.size(),circles.size()])
	for key in around:
		var total := 0
		for g in map.tiles[key].prop_groups:
			total += g
		check(total==map.tiles[key].prop_circles.size(),"every prop circle belongs to its prop's group")
	# A run covers every circle it replaces.
	# Every circle that is not loose lies on a run of its own radius, which
	# therefore covers it. Each is within 3 cm of the line as a run is made
	# (map.gd straight), and two runs that are joined into one add a little.
	var probe := walker()
	var alone := {}
	for c in loose:
		alone[c] = true
	var off := 0
	for i in range(0,circles.size(),5):
		var c: Vector3 = circles[i]
		if alone.has(c):
			continue
		var on := false
		for s in probe.lines.get(probe.cell_at(Vector2(c.x,c.y)),[]):
			var e := ends(s)
			if absf(c.z-e[2])<=.011 and Geometry2D.get_closest_point_to_segment(Vector2(c.x,c.y),e[0],e[1]).distance_to(Vector2(c.x,c.y))<.05:
				on = true
				break
		if not on:
			off += 1
	check(off==0,"every joined circle lies on its run (%d do not)" % off)

# The longest runs of each kind with open ground on one side for six metres.
func pick(motion: Motion) -> Array:
	var kinds := {0.99:"shore",0.76:"wall",0.38:"rail"}
	var best := {}
	for s in runs:
		var e := ends(s)
		var r: float = snappedf(e[2],.01)
		if not kinds.has(r):
			continue
		var length: float = e[0].distance_to(e[1])
		if length<6:
			continue
		var dir: Vector2 = e[0].direction_to(e[1])
		var mid: Vector2 = (e[0]+e[1])*.5
		for side in [1,-1]:
			var normal: Vector2 = dir.orthogonal()*side
			var open := true
			for k in range(-12,13):
				for out in [r+.05,r+.6,r+1.2]:
					if not motion.clear_spot(mid+dir*k*.25+normal*out):
						open = false
			if open and (not best.has(r) or best[r].length<length):
				best[r] = {"kind":kinds[r],"a":e[0],"b":e[1],"r":r,"normal":normal,"length":length,"mid":mid,"dir":dir}
	return best.values()

var index: Motion
func inside_any(p: Vector2) -> float:
	if not index:
		index = walker()
	var worst := 0.0
	for s in index.lines.get(index.cell_at(p),[]):
		var e := ends(s)
		worst = maxf(worst,e[2]-Geometry2D.get_closest_point_to_segment(p,e[0],e[1]).distance_to(p))
	for c in index.near(p):
		worst = maxf(worst,c.z-p.distance_to(Vector2(c.x,c.y)))
	return worst

# Push into the run at angles from 5 to 85 degrees off head-on, sliding
# both ways. Full speed, 20 steps (a third of a second).
func check_slide(motion: Motion,e: Dictionary):
	for angle in [5,10,15,20,30,45,60,75,85]:
		for way in [1,-1]:
			var heading: Vector2 = (-e.normal).rotated(deg_to_rad(angle)*way)
			# Which way along the run that heading goes.
			var along: Vector2 = e.dir*signf(heading.dot(e.dir))
			motion.point = e.mid+e.normal*(e.r+.02)
			motion.velocity = heading*motion.max_speed
			var start: Vector2 = motion.point
			var deepest := 0.0
			# What part of the speed they have goes along it. That speed is less where the
			# ground beyond is higher, as behind a railing.
			var expected := 0.0
			for i in 20:
				motion.step(heading,true,DT)
				expected += motion.velocity.dot(along)*DT
				deepest = maxf(deepest,e.r-motion.point.distance_to(Geometry2D.get_closest_point_to_segment(motion.point,e.a,e.b)))
			var moved: float = (motion.point-start).dot(along)
			check(moved>=expected*.8,"%s: slides at %d° (%s), %.2f of %.2f m" % [e.kind,angle,"one way" if way>0 else "the other way",moved,expected])
			check(deepest<.002,"%s: never inside at %d°" % [e.kind,angle])
	# Head-on stops dead and stays outside.
	motion.point = e.mid+e.normal*(e.r+.02)
	motion.velocity = -e.normal*motion.max_speed
	for i in 30:
		motion.step(-e.normal,true,DT)
	check(absf((motion.point-e.mid).dot(e.dir))<.01 and (motion.point-e.mid).dot(e.normal)>e.r-.002,"%s: head-on stops at the wall" % e.kind)

# The same pushes against the circles alone, as before 0.39, catch at low
# angles: this suite would notice the old behaviour coming back.
func check_control(picked: Array):
	var old := Motion.new()
	var caught := 0
	for e in picked:
		if e.kind!="shore":
			continue
		var row := circles.filter(func(c): return Vector2(c.x,c.y).distance_to(e.mid)<6)
		for offset in [0.0,.31,.47,.62]:
			var heading: Vector2 = (-e.normal).rotated(deg_to_rad(8)*signf(e.normal.cross(e.dir)))
			var start: Vector2 = e.mid+e.dir*offset+e.normal*(e.r+.02)
			var at := start
			for i in 40:
				at = old.resolve_circles(at+heading*old.max_speed*DT,row)
			if absf((at-start).dot(e.dir))<.15:
				caught += 1
	check(caught>0,"control: the old rows of circles catch at 8° (%d of 4)" % caught)

# Along a side into its outer corner: round the corner without a stop.
func check_corner(motion: Motion):
	var found := false
	for s in runs:
		var e := ends(s)
		if e[0].distance_to(e[1])<5:
			continue
		var dir: Vector2 = e[0].direction_to(e[1])
		for side in [1,-1]:
			var normal: Vector2 = dir.orthogonal()*side
			var corner: Vector2 = e[1]+normal*(e[2]+.02)
			var clear := true
			for k in range(0,16):
				if not motion.clear_spot(corner-dir*k*.4+normal*.3) or not motion.clear_spot(corner+dir*(1+k*.25)+normal*.3):
					clear = false
			if not clear:
				continue
			var heading: Vector2 = (dir-normal*.18).normalized()
			motion.point = corner-dir*3
			motion.velocity = heading*motion.max_speed
			for i in 50:
				motion.step(heading,true,DT)
			check((motion.point-e[1]).dot(dir)>1.5,"round a corner without a stop (%.2f m past)" % (motion.point-e[1]).dot(dir))
			check(inside_any(motion.point)<.002,"outside after the corner")
			found = true
			break
		if found:
			break
	check(found,"a free corner to test")

# Where two runs meet at an angle (a wall turning, a wall against a house),
# pushing into the joint from every direction never gets through or inside.
func check_junctions(motion: Motion):
	var tested := 0
	var crossed := 0
	var deepest := 0.0
	for s in runs:
		if tested>=40:
			break
		var e := ends(s)
		if e[2]>1.0 or e[0].distance_to(e[1])<3:
			continue
		for t in runs:
			if t==s:
				continue
			var f := ends(t)
			var joint: Vector2
			var hit := false
			for p in [e[0],e[1]]:
				for q in [f[0],f[1]]:
					if p.distance_to(q)<.8:
						joint = p
						hit = true
			if not hit or absf(e[0].direction_to(e[1]).cross(f[0].direction_to(f[1])))<.2:
				continue
			tested += 1
			for k in 16:
				var from: Vector2 = joint+Vector2.from_angle(k*TAU/16)*(maxf(e[2],f[2])+.9)
				if not motion.clear_spot(from):
					continue
				var heading := from.direction_to(joint)
				var side_e := signf(e[0].direction_to(e[1]).cross(from-e[0]))
				var side_f := signf(f[0].direction_to(f[1]).cross(from-f[0]))
				motion.point = from
				motion.velocity = heading*motion.max_speed
				for i in 90:
					motion.step(heading.rotated(.02*sin(i*.7)),true,DT)
					deepest = maxf(deepest,inside_any(motion.point))
				# Through means both lines lie behind the traveller now, on the far side.
				if signf(e[0].direction_to(e[1]).cross(motion.point-e[0]))!=side_e and signf(f[0].direction_to(f[1]).cross(motion.point-f[0]))!=side_f and motion.point.distance_to(joint)<3:
					crossed += 1
			break
	check(tested>=10,"wall joints found (%d)" % tested)
	check(crossed==0,"no push gets through a joint (%d did)" % crossed)
	check(deepest<.05,"pushing into joints stays outside (%.3f m deep at most)" % deepest)

# A creature walking at a wall slides along it too: it moves with the same rule.
func check_creature(motion: Motion):
	var fight := Encounter.new(motion)
	var picked := pick(motion)
	var e: Dictionary = picked[0]
	var s = fight.actors[0]
	s.point = e.mid+e.normal*(e.r+.02)
	s.alert = true
	var goal: Vector2 = e.mid-e.normal*4+e.dir*3
	var start: Vector2 = s.point
	for i in 40:
		fight.move_creature(s,goal,2.4*DT)
	check((s.point-start).dot(e.dir)>.4,"a creature slides along a %s" % e.kind)
	check(inside_any(s.point)<.002,"the creature stays outside")

# The server and a client's prediction move by the same code: the same
# inputs into a wall give the same positions, bit for bit.
func check_server_and_client():
	var World = load("res://world.gd")
	var motion := walker()
	var world = World.new(motion,"user://walls-server/")
	world.join("Mara",2)
	var g = world.people.Mara
	var e: Dictionary = pick(motion)[0]
	var start: Vector2 = e.mid+e.normal*(e.r+.3)
	var heading: Vector2 = (-e.normal).rotated(deg_to_rad(12))
	g.fight.motion.point = start
	g.fight.motion.velocity = Vector2.ZERO
	var client := Encounter.new(Motion.new())
	client.motion.share_map(motion)
	client.motion.point = start
	var Prediction = load("res://prediction.gd")
	var prediction = Prediction.new()
	var same := true
	for i in 60:
		world.steer(g,i+1,heading,true)
		world.step()
		prediction.move(client,heading,true)
		if client.motion.point!=g.fight.motion.point:
			same = false
	check(same,"server and client slide along a wall identically")
	check(g.fight.motion.point.distance_to(start)>.5,"and they did slide")

func check_scripts():
	check(Bake.broken_scripts().is_empty(),"every tile, prop and marker script loads")
	var names: Array = Bake.script_files().map(func(p): return p.get_file())
	check("deck.gd" in names and "block.gd" in names and "den.gd" in names and "tile.gd" in names,"the script check covers props, markers and tiles")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://scripts"))
	var bad := FileAccess.open("user://scripts/broken.gd",FileAccess.WRITE)
	bad.store_string("extends Node3D\nfunc build():\n\tvar x := = 3\n")
	bad.close()
	var good := FileAccess.open("user://scripts/fine.gd",FileAccess.WRITE)
	good.store_string("extends Node3D\nfunc build():\n\tvar x := 3\n")
	good.close()
	var found := Bake.broken_scripts(["user://scripts/fine.gd","user://scripts/broken.gd"])
	check(found.size()==1 and "broken.gd has a mistake" in found[0] and "nothing was baked" in found[0],"a script that fails to load is a problem: %s" % str(found))
