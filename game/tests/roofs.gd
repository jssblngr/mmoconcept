extends SceneTree

# 0.59.1: nothing falls or lies under a roof (world/roofs.gd). The rule is the
# same for the server and every client, so most of this needs no picture. How
# it looks still needs eyes (tests/weather_views.gd, tests/indoors_views.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/roofs.gd
const Map = preload("res://world/map.gd")
const Motion = preload("res://motion.gd")
const Weather = preload("res://weather.gd")
const Clock = preload("res://clock.gd")
const Roofs = preload("res://world/roofs.gd")
const CEDAR := Vector2(3847.5,6751)
const ROSTOCK := Vector2(5498,4207)
const PEBBLEWICK := Vector2(1474,3978)
const TENT := Vector2(4637.9,6175.8)
const GRID := .25
const ROOM := 1.7            # metres overhead that somebody can stand in
var failures := 0
var map
var motion

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	map = Map.shared()
	motion = Motion.new()
	motion.map = map
	places()
	boxes()
	walking()
	torches()
	paths()
	listed()
	await drawn()
	print("Roof failures ",failures)
	quit(1 if failures else 0)

func storm(snow: float):
	var clock := Clock.new()
	clock.start(["hour=12","season=winter"])
	motion.weather = Weather.new()
	motion.weather.start(clock,["snow=%d" % snow,"weather=storm"])
	motion.weather.follow(clock)

func at(p: Vector2):
	motion.map.ensure_chunk(Map.key_at(p))
	motion.point = p
	motion.storey = 0

func places():
	for tavern in [CEDAR,ROSTOCK,PEBBLEWICK]:
		check(map.roofed(tavern),"a roof over the tavern at %s" % tavern)
		check(not map.roofed(tavern+Vector2(0,-9.5)),"and none over its street")
	check(map.roofed(TENT) and not map.roofed(TENT+Vector2(0,3.5)),"over a tent, not before it")
	check(map.roofed(Vector2(3073,5191)),"over the gazebo")
	check(map.roofed(Vector2(4884,3960)),"over the floor of the lumber mill")
	check(map.roofed(Vector2(3878,6735)),"over a market stall")
	for room in [Vector2(3.5,4.6),Vector2(-8.2,-7.6),Vector2(-2.5,4.5)]:
		check(map.roofed(Vector2(1400+room.x,4112-room.y)),"over the Wickless at %s" % room)
	check(not map.roofed(Vector2(1409,4112-20)),"not before its mouth")

# A box turns and grows with what it belongs to.
func boxes():
	var t := Transform3D(Basis(Vector3.UP,deg_to_rad(30)).scaled(Vector3.ONE*2),Vector3(10,3,-20))
	var made := Roofs.placed([[1,0,.5,2,1.5]],t,Vector2(100,200))
	for spot in [[Vector3(1,0,0),true],[Vector3(1.45,0,1.95),true],[Vector3(.55,0,-1.95),true],[Vector3(1.6,0,0),false],[Vector3(.4,0,0),false],[Vector3(1,0,2.1),false]]:
		var p: Vector3 = t*spot[0]
		check(Roofs.over(made,Vector2(100+p.x,200-p.z))==spot[1],"%s is %s" % [spot[0],"in" if spot[1] else "out"])
	check(absf(made[0][6]-6.0)<.01,"dry below its top")
	var most := 0
	for key in map.tile_keys:
		var tile = map.ensure_chunk(key)
		if tile and tile.data.has("roofs"):
			most = maxi(most,tile.data.roofs.size())
	check(most>4 and most<=Roofs.MOST,"no tile has more than the shaders hold (%d)" % most)

func walking():
	storm(30)
	at(CEDAR)
	check(motion.snowed(CEDAR)==Vector2.ZERO and motion.underfoot(CEDAR)==Vector2.ZERO,"no snow to wade through in the tavern")
	var street := CEDAR+Vector2(0,-9.5)
	check(motion.snowed(street).x>5,"but some in its trodden street (%.1f cm)" % motion.snowed(street).x)
	check(motion.snowed(TENT)==Vector2.ZERO and motion.snowed(TENT+Vector2(0,3.5)).x>5,"none in a tent")

func torches():
	storm(0)
	for place in [CEDAR,ROSTOCK,PEBBLEWICK,TENT,Vector2(1451,3944),Vector2(1400+3.5,4112-4.6)]:
		at(place)
		check(not motion.open_sky() and motion.rain()==0.0,"no rain on a torch at %s" % place)
	at(PEBBLEWICK+Vector2(0,-9.5))
	check(motion.open_sky() and motion.rain()>.5,"but in the street (%.2f)" % motion.rain())

func paths():
	storm(30)
	at(CEDAR)
	check(not motion.holds_trail(CEDAR),"nobody treads a path indoors")
	check(motion.holds_trail(CEDAR+Vector2(14,4)) or motion.holds_trail(CEDAR+Vector2(-25,14)),"as they do outside")

# Whoever adds a prop with a roof is told to say where it is dry.
func listed():
	for path in preload("res://world/bake.gd").prop_files():
		var id := Roofs.id(path)
		if path.get_extension()!="tscn" or id.get_slice("/",0) in ["grey","trees","plants","rocks","hive"]:
			continue
		var node: Node = load(path).instantiate()
		root.add_child(node)
		var room := standing(node)
		if room>=1.5 and not Roofs.boxes(path,node) and not id in Roofs.OPEN:
			check(false,"%s has %.1f square metres to stand in under a roof: say where in world/roofs.gd" % [id,room])
		node.free()
	for id in Roofs.BOXES:
		check(ResourceLoader.exists("res://props/%s.tscn" % id),"%s is still a prop" % id)

# Square metres where nothing is solid and nothing hangs lower than ROOM, but
# something does hang there.
func standing(node: Node) -> float:
	var lowest := {}
	for entry in preload("res://world/shape.gd").meshes(node):
		var faces: PackedVector3Array = entry[0].get_faces()
		for i in range(0,faces.size(),3):
			var a: Vector3 = entry[1]*faces[i]
			var b: Vector3 = entry[1]*faces[i+1]
			var c: Vector3 = entry[1]*faces[i+2]
			if maxf(a.y,maxf(b.y,c.y))<.45:
				continue
			var p := Vector2(a.x,a.z)
			var u := Vector2(b.x,b.z)-p
			var v := Vector2(c.x,c.z)-p
			var area := u.cross(v)
			if absf(area)<1e-6:
				continue
			var lo := p.min(p+u).min(p+v)/GRID
			var hi := p.max(p+u).max(p+v)/GRID
			for x in range(floori(lo.x),ceili(hi.x)+1):
				for z in range(floori(lo.y),ceili(hi.y)+1):
					var q := Vector2(x+.5,z+.5)*GRID-p
					var s := q.cross(v)/area
					var t := u.cross(q)/area
					if s<0 or t<0 or s+t>1:
						continue
					var y := a.y+s*(b.y-a.y)+t*(c.y-a.y)
					if y>.45:
						lowest[Vector2i(x,z)] = minf(lowest.get(Vector2i(x,z),INF),y)
	var solid: Array = node.circles() if node.has_method("circles") else []
	var n := 0
	for cell in lowest:
		var q := (Vector2(cell)+Vector2(.5,.5))*GRID
		if lowest[cell]>=ROOM and not solid.any(func(c): return Vector2(c.x,c.y).distance_to(q)<c.z+.3):
			n += 1
	return n*GRID*GRID

# What the shaders are told is what the rule says.
func drawn():
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.motion.ensure_at(CEDAR)
	scene.motion.point = CEDAR+Vector2(0,-9.5)
	scene.stream.update(scene.motion.point,false)
	await process_frame
	var key := Map.key_at(CEDAR)
	var given: Array = map.ensure_chunk(key).data.roofs
	var tile: Node = scene.stream.shown[key]
	var ground: ShaderMaterial = tile.get_node("Ground").get_child(0).material_override
	check(ground.get_shader_parameter("roof_count")==given.size(),"the ground knows its roofs")
	check(scene.skies.coat_for(tile).get_shader_parameter("roof_count")==given.size(),"and so does the snow on things")
	for i in given.size():
		var place: Vector4 = ground.get_shader_parameter("roof_at")[i]
		check(map.roofed(Vector2(place.x,-place.y)),"each where the rule has it")
	var bare: Array = scene.stream.shown.values().filter(func(t): return t!=tile and scene.skies.coat_for(t)==scene.skies._coat)
	check(not bare.is_empty(),"and a tile without any does no more work than before")
	scene.weather.running = false
	scene.weather.cloud = 1.0
	scene.weather.fall = 1.0
	scene.skies._begun = false
	scene.skies.advance(.1)
	check(scene.skies._air.any(func(a): return a.visible and a.material_override.get_shader_parameter("roof_count")>0),"what falls knows the roofs it falls on")
	# Under a tent it goes on falling outside, but not on them.
	scene.motion.point = TENT
	scene.motion.ensure_at(TENT)
	scene.stream.update(TENT,false)
	for i in 60:
		scene.skies.advance(.1)
	check(scene.skies.open==0.0 and scene.skies.air==1.0,"a tent keeps it off and does not hide it")
	scene.queue_free()
	await process_frame
