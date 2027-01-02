extends SceneTree

# What stands on one tile and reaches over its edge stops whoever walks on the next,
# whether anybody has been on that tile or not (motion.gd OVER). For a traveller and the
# residents in the solo game, for any walker all over the map, and laid out ahead
# (world/ahead.gd) and not in the middle of a step.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/edges.gd
# With a display the tiles are read on another core, as players have it:
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a godot --audio-driver Dummy \
#   --rendering-driver opengl3 -s tests/edges.gd

const Map = preload("res://world/map.gd")
const Motion = preload("res://motion.gd")
const Ground = preload("res://world/ground.gd")
const Ahead = preload("res://world/ahead.gd")
const DT := 1.0/60
const HAIR := .002
# The Overdue at Sinners Refuge stands across an edge, and its west wall is the next tile's.
const HERE := Vector2i(31,50)
const NEXT := Vector2i(32,50)

# The game with a cursor the test can move: a headless one stays in the corner.
class Pointed extends "res://coast.gd":
	var at := Vector2.ZERO
	func cursor() -> Vector2:
		return at

var failures := 0
var checks := 0
var game
var size: Vector2
var knows := Motion.new()      # has every tile about a place, whoever has been there
var _known := Vector2i(-1,-1)

func check(ok,label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	RenderingServer.render_loop_enabled = false    # nothing here is looked at
	run.call_deferred()

func run():
	all_over()
	game = Pointed.new()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.fight.only([])
	size = game.get_viewport().get_visible_rect().size
	traveler()
	residents()
	await ahead()
	await arriving()
	meanwhile()
	damaged()
	game.queue_free()
	await process_frame
	print("Edges: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

# How far inside something a place is, when all about it is known.
func deep(p: Vector2) -> float:
	var key: Vector2i = knows.map.key_at(p)
	if key!=_known:
		_known = key
		know(knows,key)
	var out := 0.0
	for o: Vector3 in knows.circles.get(knows.cell_at(p),[]):
		out = maxf(out,o.z-p.distance_to(Vector2(o.x,o.y)))
	for s: AABB in knows.lines.get(knows.cell_at(p),[]):
		out = maxf(out,s.position.z-p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y))))
	return out

func know(m: Motion,key: Vector2i):
	for y in [-1,0,1]:
		for x in [-1,0,1]:
			m.index_chunk(key+Vector2i(x,y))

# ------------------------------------------------------------ the whole map

# Everything that reaches over an edge, on every tile. Walkers come at some of it from the
# next tile, one who knows that tile alone and one who knows all about it.
func all_over():
	Ground.prime()
	var map = knows.map
	var keys: Array = map.tile_keys.keys()
	keys.sort()
	var got := []
	got.resize(keys.size())
	var task := WorkerThreadPool.add_group_task(func(i): got[i] = Map.read_chunk(map.folder,keys[i],[] as Array[String]),keys.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var most := 0.0
	var over := []
	for i in keys.size():
		var area := Rect2(Map.origin(keys[i]),Vector2.ONE*Map.TILE)
		for plan in got[i].buildings:
			check(area.encloses(plan.bounds),"a house to go into stands on one tile (%s)" % keys[i])
		for o: Vector3 in got[i].prop_circles:
			var spot := Vector2(o.x,o.y)
			var by := 0.0
			for side in 2:
				by = maxf(by,maxf(area.position[side]-(spot[side]-o.z),spot[side]+o.z-area.end[side]))
			most = maxf(most,by)
			if by>.35:
				over.append([keys[i],spot])
	check(over.size()>300,"%d things reach over an edge" % over.size())
	check(most+Map.MARGIN<Motion.OVER,"none of them further than is looked (%.2f m)" % most)
	var walks := 0
	var met := 0
	for i in range(0,over.size(),7):
		var spot: Vector2 = over[i][1]
		for k in 8:
			var from := spot+Vector2.from_angle(k*TAU/8)*2.5
			var key: Vector2i = map.key_at(from)
			if key==over[i][0] or not map.has_chunk(key):
				continue
			# Each anew: who stands in a notch between two things is pushed by one after
			# the other, in the order their tiles came.
			var all := Motion.new()
			know(all,key)
			if not all.clear_spot(from,0):
				continue
			var a := walk(Motion.new(),from,spot)
			var b := walk(all,from,spot)
			walks += 1
			met += int(b[1])
			check(a[0]<=b[0]+HAIR,"%.3f m into what stands on %s, from %s toward %s" % [a[0],over[i][0],from,spot])
	check(walks>100 and met>walks/4,"%d walks, %d of them stopped or turned" % [walks,met])

# How far inside anything that led, and whether something was met.
func walk(m: Motion,from: Vector2,to: Vector2) -> Array:
	m.point = from
	m.storey = 0
	m.velocity = Vector2.ZERO
	var worst := 0.0
	for i in 45:
		if m.map.key_at(m.point)!=m.map.key_at(from):
			break
		worst = maxf(worst,deep(m.point))
		m.step(from.direction_to(to),true,DT)
	return [worst,m.point.distance_to(from+from.direction_to(to)*m.point.distance_to(from))>.01 or m.velocity.length()<m.max_speed*.5]

# ------------------------------------------------------------ the solo game

func steer(way: Vector2):
	var best := Vector2.LEFT
	for i in 256:
		var w := Vector2.from_angle(i*TAU/256)
		if game.screen_heading(w*size.y*.3,size.y).dot(way)>game.screen_heading(best*size.y*.3,size.y).dot(way):
			best = w
	game.at = size*.5+best*size.y*.3
	game.following = true

func traveler():
	var from := Vector2(6142.43,9652.81)
	var to := Vector2(6143.6,9651.64)
	game.arrive(from+Vector2(-22,7))
	game.motion.point = from
	steer(from.direction_to(to))
	var worst := 0.0
	var went: Vector2 = from
	for i in 60:
		game._physics_process(DT)
		if game.motion.map.key_at(game.motion.point)!=HERE:
			break
		went = game.motion.point
		worst = maxf(worst,deep(went))
	check(went.distance_to(from)>.5,"the traveler got under way (%s)" % went)
	check(worst<=HAIR,"a traveler by the Overdue is %.3f m inside something" % worst)
	game.stop()

# Every way between the places at the Overdue, for all who go there, looked for and walked
# by somebody who knows no more than the tile they begin on.
func residents():
	var folk = game.folk
	var motion = game.motion
	folk.home()
	var ways := 0
	var through := 0
	var known := {}
	for life in folk.lives.values():
		for part in life.hours:
			for a in part.spots:
				for b in part.spots:
					if a==b or not "overdue" in a or not "overdue" in b or known.has([life.id,a,b]):
						continue
					known[[life.id,a,b]] = true
					for key in motion.indexed_chunks.keys():
						motion.evict_chunk(key)
					motion.bodies.clear()
					var start: Vector2 = folk.at(a,life)
					var s = folk.begin(life.id,start,folk.at(b,life))
					var state := 0
					while state==0:
						state = folk.advance(s,folk.EFFORT)
					if state!=1:
						continue
					ways += 1
					folk.settle(life,start,Vector2.DOWN)
					folk.depart(life,folk.trace(s))
					var worst := 0.0
					while life.path:
						folk.walk(life,[],DT)
						worst = maxf(worst,deep(life.person.place))
					check(worst<=HAIR,"%s is %.3f m inside something from %s to %s" % [life.id,worst,a,b])
					through += int(worst>HAIR)
	check(ways>10,"%d ways about the Overdue" % ways)
	folk.home()

# Flat out over two edges, and no step has to lay out a tile by itself.
func ahead():
	game.arrive(Vector2(1491,3624))
	check(laid(game.motion.point,game.motion.OVER),"whoever arrives has all about them laid out")
	var until := Time.get_ticks_msec()+5000
	while not laid(game.motion.point,Map.TILE) and Time.get_ticks_msec()<until:
		await process_frame
	check(laid(game.motion.point,Map.TILE),"and soon the nine tiles round them")
	steer(Vector2.RIGHT)
	var late := 0
	var edges := 0
	var i := 0
	while game.motion.point.x<1745 and i<3000:
		i += 1
		var had: int = game.motion.indexed_chunks.size()
		var key: Vector2i = game.motion.map.key_at(game.motion.point)
		game._physics_process(DT)
		late += game.motion.indexed_chunks.size()-had
		if game.motion.map.key_at(game.motion.point)!=key:
			edges += 1
			if edges==1:
				# And most of the way to the next.
				game.motion.point.x += 130
		await process_frame
	check(edges==2,"over two edges on the way to %s" % game.motion.point)
	check(late==0,"%d tiles had to be laid out in the middle of a step" % late)
	game.stop()

func laid(p: Vector2,reach: float) -> bool:
	var map = game.motion.map
	var from: Vector2i = map.key_at(p-Vector2.ONE*reach)
	var to: Vector2i = map.key_at(p+Vector2.ONE*reach)
	for y in range(from.y,to.y+1):
		for x in range(from.x,to.x+1):
			if map.has_chunk(Vector2i(x,y)) and not game.motion.indexed_chunks.has(Vector2i(x,y)):
				return false
	return true

# Put down right beside an edge nobody has been near.
func arriving():
	var beside := Vector2(6142.43,9652.81)
	for key in game.motion.indexed_chunks.keys():
		game.motion.evict_chunk(key)
	game.arrive(beside)
	check(game.motion.indexed_chunks.has(NEXT),"what stands across the edge is there on arrival")
	await process_frame

# ------------------------------------------------------------ reading ahead

# As much of stream.gd and the game as ahead.gd asks for.
class Few extends Node3D:
	var map
	var maker = null
	var apart := false
	var coast := {"motion":Motion.new()}
	func round_about(p: Vector2) -> Array:
		return [p]
	func reach(p: Vector2,key: Vector2i) -> float:
		return p.distance_to((Vector2(key)+Vector2.ONE*.5)*Map.TILE)

func few(folder: String) -> Few:
	var out := Few.new()
	out.map = Map.load_from(folder,true)
	out.coast.motion.map = out.map
	return out

# A shore along an edge goes by what lies beyond it. If that comes while the tile is being
# read, the tile still comes out as if it had been read afterwards.
func meanwhile():
	var key := Vector2i(31,28)       # the most of these on any tile
	var alone := few(Map.BAKED)
	var before: int = alone.map.ensure_chunk(key).shore_circles.size()
	alone.free()
	var right := few(Map.BAKED)
	var late := few(Map.BAKED)
	for y in [-1,0,1]:
		for x in [-1,0,1]:
			if x or y:
				right.map.ensure_chunk(key+Vector2i(x,y))
	var want = right.map.ensure_chunk(key)
	var reader := Ahead.new(late)
	reader._job = {"key":key,"folder":late.map.folder,"tile":null,"fresh":true,"around":{}}
	Ahead.survey(reader._job)
	for y in [-1,0,1]:
		for x in [-1,0,1]:
			if x or y:
				late.map.ensure_chunk(key+Vector2i(x,y))
	reader.take_in()
	var got = late.map.tiles.get(key)
	check(got!=null and late.coast.motion.indexed_chunks.has(key),"it is taken in")
	check(got!=null and got.shore_circles==want.shore_circles and got.segments==want.segments and got.shore_circles.size()>before,"with the shores its neighbors give it (%d, alone %d)" % [want.shore_circles.size(),before])
	right.free()
	late.free()

# A tile that can't be read is tried once, and the others come all the same.
func damaged():
	var folder := "user://edges/"
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.copy_absolute(Map.BAKED+Map.INDEX,folder+Map.INDEX)
	var middle := Vector2i(7,20)
	for y in [-1,0,1]:
		for x in [-1,0,1]:
			var file: String = Map.tile_name(middle+Vector2i(x,y))+".json"
			DirAccess.copy_absolute(Map.BAKED+file,folder+file)
	var file := FileAccess.open(folder+Map.tile_name(middle)+".json",FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var some := few(folder)
	var reader := Ahead.new(some)
	for i in 20:
		reader.look((Vector2(middle)+Vector2.ONE*.5)*Map.TILE)
	check(some.coast.motion.indexed_chunks.size()==8 and reader._lost.size()==1,"eight of the nine (%d)" % some.coast.motion.indexed_chunks.size())
	check(some.map.problems.is_empty(),"nobody is told before somebody goes there")
	some.free()
