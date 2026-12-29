# The world workshop (0.38b, the west region from 0.38c): committed bakes
# match their tiles, the content
# check names mistakes in plain words, props and painted ground block
# movement, saved positions survive a removed tile, dens and residents work,
# regions come from markers, the client streams tiles, and two travellers
# either side of a tile edge behave exactly as they do inside one tile.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/workshop.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Sharing = preload("res://server/sharing.gd")
const Protocol = preload("res://protocol.gd")
const Map = preload("res://world/map.gd")
const Bake = preload("res://world/bake.gd")
const Ground = preload("res://world/ground.gd")
const Stream = preload("res://world/stream.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60

var failures := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	committed()
	imports()
	mistakes()
	blocking()
	heights()
	removed_tile()
	dens_and_residents()
	regions()
	edge()
	identities()
	await streaming()
	await scenes()
	print("Workshop failures %d" % failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ committed data

func committed():
	var map = Map.shared()
	check(map.tile_keys.size()==1302,"the frontier (0.48), the hive (0.49), the deep forest and the Upper Lakes (%d tiles)" % map.tile_keys.size())
	check(map.lazy and map.tiles.size()<map.tile_keys.size(),"on-demand chunking boots without loading every chunk (%d/%d)" % [map.tiles.size(),map.tile_keys.size()])
	var stale: Array[String] = Bake.stale()
	for line in stale:
		printerr("  ",line)
	check(stale.is_empty(),"committed bakes match their tiles")
	var problems: Array[String] = map.check()
	for line in problems:
		printerr("  ",line)
	check(problems.is_empty(),"region tiles pass the content check")
	check(Bake.strays().is_empty(),"no misnamed tile scenes")
	check(map.digest.length()==64 and Protocol.map_digest()==map.digest,"handshake digest")
	var manifest: Dictionary = Bake.read_manifest()
	for path in Bake.prop_files():
		var e: Dictionary = manifest.get(path,{})
		check(not e.is_empty(),"props.json lists "+path)
		if e.is_empty():
			continue
		check(str(e.get("source","")).length()>0 and str(e.get("licence","")).length()>0,"provenance for "+path)
		# A stand has nothing in it until a tile says what grows there.
		check(e.get("walk_through",false) or not Bake.circles_from_entry(e).is_empty() or path.ends_with("/stand.tscn"),"footprint for "+path)
	# Same files, same bytes: Pebblewick green (7_20) and West Pier (6_20).
	for key in [Vector2i(7,20),Vector2i(6,20)]:
		var near: Array[Vector2i] = []
		for dx in [-1,0,1]:
			for dy in [-1,0,1]:
				near.append(key+Vector2i(dx,dy))
		var a: Dictionary = Bake.bake(key,manifest,Bake.sources(near,[] as Array[String]))
		var b: Dictionary = Bake.bake(key,manifest,Bake.sources(near,[] as Array[String]))
		check(a.text==b.text,"bakes are repeatable")
		check(a.text==FileAccess.get_file_as_string(Bake.baked_path(key)),"committed bake of %s is byte-identical" % Map.tile_name(key))

# ------------------------------------------------------------ plain-language mistakes

func marker(kind: String,name: String,at: Vector2,values:={}) -> Node3D:
	var node: Node3D = load("res://world/markers/%s.tscn" % kind).instantiate()
	node.name = name
	node.position = Vector3(at.x,0,-at.y)
	for k in values:
		node.set(k,values[k])
	return node

func fixture(key: Vector2i,nodes: Array,sources:={}) -> Dictionary:
	var root := Node3D.new()
	for n in nodes:
		root.add_child(n)
	var result: Dictionary = Bake.describe(key,root,sources,Bake.read_manifest())
	root.free()
	return result

func mentions(lines: Array,parts: Array) -> bool:
	for line in lines:
		if parts.all(func(p): return p in line):
			return true
	return false

# F5 straight after a pull: files Godot has not imported yet are named, and a
# finished checkout is left alone.
func imports():
	var Boot = load("res://boot.gd")
	check(Boot.waiting().is_empty(),"everything here is imported")
	var folder := "user://imports/art/"
	DirAccess.make_dir_recursive_absolute(folder)
	for name in ["done.glb","new.glb"]:
		FileAccess.open(folder+name,FileAccess.WRITE).store_string("model")
		var record := ConfigFile.new()
		record.set_value("deps","dest_files",[folder+name+".scn"])
		record.save(folder+name+".import")
	FileAccess.open(folder+"done.glb.scn",FileAccess.WRITE).store_string("imported")
	# Its source has gone, so nothing asks for it.
	DirAccess.copy_absolute(folder+"new.glb.import",folder+"gone.glb.import")
	check(Boot.waiting("user://imports")==["user://imports/art/new.glb"],"only the file still to import is named")

func mistakes():
	var key := Vector2i(20,20)
	var here := "world/tiles/20_20.tscn"
	var region := marker("region","Square",Vector2(30,30),{"region":"square"})
	var result := fixture(key,[
		marker("den","Burrow",Vector2(10,10),{"creature":"bristelback","count":2}),
		marker("resident","Keeper",Vector2(20,10),{"resident":"nobody"}),
		marker("region","Lane",Vector2(40,10),{"region":"town_squar"}),
		region,
		marker("arrival","Gate",Vector2(5,5)),
		marker("arrival","Door",Vector2(6,5)),
		marker("den","Lost",Vector2(200,10)),
	])
	check(mentions(result.problems,[here,'den marker "Lost"',"outside the tile"]),"marker outside the tile")
	var map = Map.new()
	map.add(key,result.data)
	var found: Array[String] = map.check()
	check(mentions(found,[here,'den "Burrow"',"bristelback","data/creatures.json",'Did you mean "bristleback"']),"unknown creature with suggestion")
	check(mentions(found,[here,'resident marker "Keeper"','"nobody"',"data/residents.json"]),"unknown resident")
	check(mentions(found,[here,'region marker "Lane"','"town_squar"',"data/names.json",'Did you mean "town_square"']) or mentions(found,[here,'region marker "Lane"','"town_squar"',"data/names.json"]),"unknown region")
	check(mentions(found,["2 arrival markers",'"Gate"','"Door"',"Keep one"]),"two arrivals")
	check(not mentions(found,['"Square"']),"a correct marker is not reported")
	# The font: one only, on open ground, with the arrival beside it.
	var fonts := fixture(key,[marker("font","Well",Vector2(10,10)),marker("font","Spring",Vector2(40,40)),
		marker("arrival","Step",Vector2(20,10)),marker("region","Yard",Vector2(30,30),{"region":"square"})])
	var welled = Map.new()
	welled.add(key,fonts.data)
	var said: Array[String] = welled.check()
	check(mentions(said,["font markers",'"Well"','"Spring"',"one font"]),"two fonts in one settlement")
	check(mentions(said,[here,'arrival marker "Step"',"10.0 m from the font","within 2.5 m"]),"arrival far from the font")
	var lone = Map.new()
	lone.add(key,fixture(key,[marker("font","Well",Vector2(10,10)),marker("region","Yard",Vector2(30,30),{"region":"square"})]).data)
	check(mentions(lone.check(),["font marker",'"Well"',"no arrival marker"]),"font without an arrival")
	var wet_font := fixture(key,[marker("font","Well",Vector2(10,10)),marker("arrival","Step",Vector2(11,10)),marker("region","Mere",Vector2(30,30),{"region":"square"})],{key:flood()})
	var sunk = Map.new()
	sunk.add(key,wet_font.data)
	check(mentions(sunk.check(),[here,'font marker "Well"',"water or cliff"]),"font on water")
	check(sunk.tiled() and sunk.font_point()==Map.origin(key)+Vector2(10,10) and sunk.start_point()==Map.origin(key)+Vector2(11,10),"a font makes the tiles the world")
	# Count outside 1..12.
	var many := fixture(key,[marker("den","Crowd",Vector2(10,10),{"creature":"rat","count":12})])
	many.data.dens[0].count = 30
	var crowded = Map.new()
	crowded.add(key,many.data)
	check(mentions(crowded.check(),[here,'den "Crowd"',"1 to 12"]),"den count")
	# No region marker anywhere.
	var bare = Map.new()
	bare.add(key,fixture(key,[]).data)
	check(mentions(bare.check(),["no tile has a region marker"]),"missing region marker")
	# A den standing in painted water.
	var wet: Array = load("res://world/tile.gd").source_blank()
	for i in wet[0].size():
		wet[0][i] = Ground.WATER
	var flooded := fixture(key,[marker("den","Pond",Vector2(10,10),{"creature":"rat"}),marker("region","Mere",Vector2(30,30),{"region":"square"})],{key:wet})
	var soaked = Map.new()
	soaked.add(key,flooded.data)
	check(mentions(soaked.check(),[here,'den "Pond"',"water or cliff"]),"den on water")
	# The same resident placed twice.
	var twice = Map.new()
	twice.add(key,fixture(key,[marker("resident","Here",Vector2(10,10),{"resident":"warden"})]).data)
	twice.add(Vector2i(21,20),fixture(Vector2i(21,20),[marker("resident","There",Vector2(10,10),{"resident":"warden"})]).data)
	check(mentions(twice.check(),["world/tiles/21_20.tscn",'"There"',"warden","already placed",'"Here"']),"resident placed twice")
	# A prop dragged past the edge, and a prop dropped in with no other step.
	var boulder: Node3D = load("res://props/rocks/boulder.tscn").instantiate()
	boulder.name = "Boulder"
	boulder.position = Vector3(12,0,-20)
	var stray: Node3D = load("res://props/rocks/shale_round.tscn").instantiate()
	stray.name = "Pebble"
	stray.position = Vector3(196,0,-20)
	var dropped := fixture(key,[boulder,stray])
	check(mentions(dropped.problems,[here,'prop "Pebble"',"outside the tile"]),"prop outside the tile")
	var corner := Map.origin(key)
	var circles: Array = dropped.data.circles
	check(circles.size()==1 and Vector2(circles[0][0],circles[0][1]).distance_to(corner+Vector2(12,20))<.3 and circles[0][2]>1.5,"a dropped prop blocks by itself")
	# Walk-through props leave no circle.
	var fern: Node3D = load("res://props/rocks/boulder.tscn").instantiate()
	fern.walk_through = true
	check(fixture(key,[fern]).data.circles.is_empty(),"walk-through prop")
	# A loose Footprint is an invisible blocker.
	var post: Node3D = load("res://world/markers/footprint.tscn").instantiate()
	post.position = Vector3(5,0,-5)
	post.radius = .5
	var posted: Array = fixture(key,[post]).data.circles
	check(posted.size()==1 and is_equal_approx(posted[0][2],.5+Map.BODY),"standalone footprint")
	# Pictures of the wrong size.
	var folder := "user://fixture-tiles/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	Image.create(100,100,false,Image.FORMAT_RGB8).save_png(folder+"20_20_ground.png")
	var picture: Array[String] = []
	Bake.source(key,picture,folder)
	check(mentions(picture,["world/tiles/20_20_ground.png","100 × 100","192 × 192","blank_ground.png"]),"wrong picture size")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder+"20_20_ground.png"))
	# A damaged bake.
	var broken = Map.new()
	broken.add(Vector2i(22,20),{"format":Map.FORMAT,"ground":["g"]})
	check(mentions(broken.check(),["world/baked/22_20.json","damaged","F5"]),"damaged bake")

func flood() -> Array:
	var wet: Array = load("res://world/tile.gd").source_blank()
	for i in wet[0].size():
		wet[0][i] = Ground.WATER
	return wet

# ------------------------------------------------------------ blocking

func walk(m: Motion,from: Vector2,heading: Vector2,seconds: float,watch:=Callable()) -> Vector2:
	var f := Encounter.new(m)
	f.motion.point = from
	f.motion.velocity = Vector2.ZERO
	for i in int(seconds*60):
		f.step(heading,true,DT)
		if watch.is_valid():
			watch.call(f.motion.point)
	return f.motion.point

func tile_motion() -> Motion:
	var m := Motion.new()
	m.index_map()
	return m

func blocking():
	var m := tile_motion()
	var map = m.map
	check(map.covers(Motion.START) and not map.covers(Vector2(-10,-10)) and not map.covers(Vector2(6800,600)),"tile coverage")
	# Every prop and resident circle on Pebblewick's green tile holds the traveller off.
	var valley: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Map.BAKED+"7_20.json"))
	var tested := 0
	for c in valley.circles:
		var centre := Vector2(c[0],c[1])
		var r: float = c[2]
		if r<.8:
			continue
		var start := centre+Vector2(0,-(r+2.5))
		if not m.clear_spot(start):
			continue
		var closest := [INF]
		walk(m,start,Vector2(0,1),2.5,func(p): closest[0] = minf(closest[0],p.distance_to(centre)))
		check(closest[0]>=r-.02,"prop circle at %s holds (closest %.2f, radius %.2f)" % [centre,closest[0],r])
		tested += 1
	check(tested>=8,"tested enough props (%d)" % tested)
	# Coastal creek water (10_19): walk into it from the west and east.
	var pond := Vector2(2039,3720)
	check(map.blocked(pond) and map.kind_at(pond)==Ground.WATER,"creek is painted water")
	for side in [Vector2(-1,0),Vector2(1,0)]:
		var start: Vector2 = pond+side*25.0
		var wet := [false]
		walk(m,start,-side,4.0,func(p): wet[0] = wet[0] or map.blocked(p))
		check(not wet[0],"water blocks from %s" % side)
	# A cliff with open ground nine metres west of it (the mountains' foot).
	var ridge := Vector2.INF
	for n in range(3000,4600,8):
		for x in range(5560,5960,2):
			var p := Vector2(x,n)
			if map.kind_at(p)==Ground.CLIFF and m.clear_spot(p+Vector2(-9,0)) and range(1,9).all(func(d): return not map.blocked(p+Vector2(-d,0))):
				ridge = p
				break
		if ridge.is_finite():
			break
	check(ridge.is_finite() and map.kind_at(ridge)==Ground.CLIFF,"ridge is painted cliff")
	var climbed := [false]
	walk(m,ridge+Vector2(-9,0),Vector2(1,0),4.0,func(p): climbed[0] = climbed[0] or map.blocked(p))
	check(not climbed[0],"cliff blocks")
	# The outer edge of the tile world holds like a wall. The west region is
	# closed by sea, cliff and forest before its edge, so test a lone open
	# tile of grass.
	var lone := Motion.new()
	lone.map = Map.new()
	lone.map.add(Vector2i(20,20),fixture(Vector2i(20,20),[]).data)
	var corner := Map.origin(Vector2i(20,20))
	var south := walk(lone,corner+Vector2(28,3),Vector2(0,-1),3.0)
	check(south.y>=corner.y and lone.map.covers(south),"south edge holds (%s)" % south)
	var east := walk(lone,corner+Vector2(188,30),Vector2(1,0),3.0)
	check(east.x<corner.x+192 and lone.map.covers(east),"east edge holds (%s)" % east)
	# Crossing between two tiles is free: north over the 192 m seam east of Pebblewick.
	var across := walk(m,Vector2(1650,4026),Vector2(0,1),2.0)
	check(across.y>4034,"walks across a tile edge (%s)" % across)
	# Nothing but the tiles: no obstacle list of its own. Since 0.39 straight
	# rows of circles are pushed against as runs (map.segments), the rest as
	# circles (map.loose).
	check(m.obstacles.is_empty() and m.fallback.size()==map.loose.size() and not m.lines.is_empty(),"a plain motion holds only tile circles and runs")

# ------------------------------------------------------------ heights

func heights():
	var map = Map.shared()
	var worst := 0.0
	var size := 19*64
	# Every tile of the region, three metres apart along each edge.
	for seam in range(Map.TILE,56*Map.TILE,Map.TILE):
		for t in range(0,56*Map.TILE,3):
			for p in [[Vector2(seam-.001,t),Vector2(seam,t)],[Vector2(t,seam-.001),Vector2(t,seam)]]:
				# Bridges and piers stand above the water: not ground.
				if map.covers(p[0]) and map.covers(p[1]) and map.kind_at(p[0])!=Ground.DECK and map.kind_at(p[1])!=Ground.DECK:
					worst = maxf(worst,absf(map.height(p[0])-map.height(p[1])))
	check(worst<.01,"ground height is continuous across tile edges (worst step %.4f m)" % worst)
	var lowest := INF
	var highest := -INF
	for x in range(0,size,4):
		for n in range(0,size,4):
			var h: float = map.height(Vector2(x,n))
			lowest = minf(lowest,h)
			highest = maxf(highest,h)
	check(lowest>=-Ground.WATER_DIP-.01 and highest<=Ground.HIGHEST+Ground.RELIEF_HIGHEST+Ground.CLIFF_RISE+.01,"heights in range %.2f..%.2f" % [lowest,highest])

# ------------------------------------------------------------ removed tile

func removed_tile():
	var path := "user://workshop-saves/"
	var w = World.new(tile_motion(),path)
	w.join("Hollis",2)
	var g = w.people.Hollis
	g.fight.motion.point = Places.OPEN
	w.checkpoint(g)
	var again = World.new(tile_motion(),path)
	again.join("Hollis",3)
	check(again.people.Hollis.fight.motion.point.distance_to(Places.OPEN)<.01,"a saved workshop position loads")
	# The same save on a build without that tile.
	var cut := Map.key_at(Places.OPEN)
	var less = Map.new()
	for key in Map.baked_files(Map.BAKED):
		if key!=cut:
			less.add(key,JSON.parse_string(FileAccess.get_file_as_string(Bake.baked_path(key))))
	less.shores()
	var bare := Motion.new()
	bare.map = less
	bare.obstacles = []
	bare.index_map()
	bare.map = less
	var gone = World.new(bare,path)
	gone.join("Hollis",4)
	var p: Vector2 = gone.people.Hollis.fight.motion.point
	check(not less.covers(Places.OPEN) and p.distance_to(Motion.START)<.01 and bare.clear_spot(p),"a save on a removed tile falls back to a safe spawn (%s)" % p)
	check(bare.resume(Vector2(300,9600))==Motion.START,"resume far outside goes to the start")

# ------------------------------------------------------------ dens and residents

func dens_and_residents():
	var e := Encounter.new(tile_motion())
	e.populate()
	# The old map's creatures are gone: every creature comes from a den marker.
	check(e.actors.all(func(s): return s.tile),"every creature comes from a den marker")
	var map = e.motion.map
	var expected := 0
	for d in map.dens:
		expected += d.count
	var placed: Array = e.actors
	# Sleepers take their places when somebody comes near. Wake them all.
	e.settle_all()
	# The Reach has enough dens for every country (0.48), and the hive (0.49),
	# and more between the settlements (0.77).
	check(placed.size()==expected and expected>=8000 and expected<=12000,"den markers add %d creatures" % placed.size())
	for s in placed:
		check(s.tile and s.health==s.definition.health,"tile creature alive")
		check(s.point.distance_to(s.habitat)<=s.definition.spread+.01 and not map.blocked(s.point),"tile creature near its den")
	# Every creature of a kind that can bite can threaten and be helped against.
	check(e.spiders.size()==placed.filter(func(s): return Encounter.KINDS[s.definition.kind].bites).size() and e.spiders.size()>0,"the den bristleback hunts like the others")
	# Rats forage, bristlebacks wake and chase.
	var rat = e.at_den("MaltYardRats")
	var before: Vector2 = rat.point
	for i in 240:
		e.advance_creature(rat,DT)
	check(rat.point!=before and rat.point.distance_to(rat.den)<2,"a tile rat forages")
	# The warden stands at her marker and talks.
	var warden: Dictionary = Residents.PEOPLE.get("warden",{})
	check(not warden.is_empty() and warden.place.distance_to(map.residents.warden.at)<.001,"warden placed by marker")
	var w = World.new(tile_motion(),"user://workshop-talk/")
	w.join("Tamsin",2)
	var g = w.people.Tamsin
	g.fight.motion.point = warden.place+Vector2(0,-1.6)
	w.action(g,1,"meet","warden","")
	check(g.speaker=="warden","talk to the warden")
	w.action(g,2,"answer","warden","What is this place?")
	check(g.speaker=="warden","the warden answers")
	check(w.habitat.motion.bodies.any(func(b): return Vector2(b.x,b.y)==warden.place),"the warden is solid on the server")

# ------------------------------------------------------------ creature ids

# Creatures are addressed by ids from their tile and den, so a den added in
# one tile leaves every other creature's id alone, and a snapshot read with
# a roster in another order still reaches the right creature.
func identities():
	var e := Encounter.new(tile_motion())
	var seen := {}
	for s in e.actors:
		check(s.id>0 and not seen.has(s.id),"creature id %d is set and unique" % s.id)
		seen[s.id] = true
	var tiles: Array = e.actors.filter(func(s): return s.tile)
	var before := tiles.map(func(s): return s.id)
	var saved = Map._shared
	var grown = Map.load_from(Map.BAKED)
	var extra := fixture(Vector2i(20,20),[marker("den","Newcomers",Vector2(10,10),{"creature":"rat","count":3})])
	grown.add(Vector2i(20,20),extra.data)
	var lower := fixture(Vector2i(-2,-2),[marker("den","Early",Vector2(10,10),{"creature":"rat","count":2})])
	grown.add(Vector2i(-2,-2),lower.data)
	Map._shared = grown
	# Indexed like the first, so a den home beside a prop is placed alike.
	var more := Encounter.new(tile_motion())
	Map._shared = saved
	var after := {}
	for s in more.actors:
		after[s.id] = s.habitat
	check(more.actors.size()==e.actors.size()+5,"five more creatures")
	for s in tiles:
		check(after.get(s.id)==s.habitat,"id %d still names the same den" % s.id)
	var w = World.new(tile_motion(),"user://workshop-ids/")
	w.join("Ness",2)
	var frame: Array = w.snapshot()
	var mixed: Array = w.habitat.actors.duplicate()
	mixed.reverse()
	var wire: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(frame,w.habitat.actors),mixed)
	var n: int = mixed.size()
	var ok := true
	for i in n:
		var j := n-1-i
		var width: int = Encounter.Creature.WIDTH
		for k in width:
			ok = ok and wire[2][j*width+k]==frame[2][i*width+k]
	check(ok and wire[5].size()==n,"snapshot reaches each creature by id in any roster order")

# ------------------------------------------------------------ regions

func regions():
	var words: Dictionary = preload("res://content.gd").names().regions
	check(Sharing.region(Motion.START)==words.square,"pebblewick region")
	check(Sharing.region(Places.OPEN)==words.square,"open meadow region")
	check(Sharing.region(Vector2(1486,6048))==words.moonpool and Sharing.region(Vector2(912,2038))==words.smugglers,"nearest marker names distant regions")
	# Wherever a traveller can stand, the region has a name (the old map's
	# hand-drawn areas are gone).
	var m := tile_motion()
	var unnamed := 0
	for x in range(1200,2400,24):
		for n in range(2000,6100,48):
			if m.clear_spot(Vector2(x,n)) and Sharing.region(Vector2(x,n))=="":
				unnamed += 1
	check(unnamed==0,"every walkable point has a region (%d unnamed)" % unnamed)

# ------------------------------------------------------------ the edge test

class Run:
	var june := []
	var may := []
	var hears := []
	var health := []
	var beast := []

# The open meadow east of Pebblewick: the edge test moved so the pair straddles
# the 192 m tile seam at north 4032 (21 * 192).
const SHIFT := Vector2(1040,3456)

func scenario(offset: Vector2,label: String) -> Run:
	offset += SHIFT
	var out := Run.new()
	var w = World.new(tile_motion(),"user://workshop-edge-%s/" % label)
	w.join("June",2)
	w.join("May",3)
	var a = w.people.June
	var b = w.people.May
	a.fight.rng.seed = 7
	b.fight.rng.seed = 8
	var q = b.fight.player
	# June stands just south of the line, May just north, touching.
	a.fight.motion.point = offset+Vector2(610,575.5)
	b.fight.motion.point = offset+Vector2(610,576.32)
	a.fight.player.facing = Vector2(0,1)
	q.health = 70
	a.book.profession = "Healer"
	w.action(a,1,"stone","","on")
	var record := func():
		out.june.append(a.fight.motion.point-offset)
		out.may.append(b.fight.motion.point-offset)
		out.hears.append(a.fight.motion.point.distance_to(b.fight.motion.point)<=16)
		out.health.append(q.health)
	# Healing by pressing into her across the line.
	for i in 150:
		w.steer(a,a.sequence+1,Vector2(0,1),true)
		w.steer(b,b.sequence+1,Vector2.ZERO,false)
		w.step()
		record.call()
	w.action(a,2,"stone","","off")
	# Then both walk: June north-east, May north then away south.
	for i in 150:
		w.steer(a,a.sequence+1,Vector2(.6,.8),true)
		w.steer(b,b.sequence+1,Vector2(0,1) if i<60 else Vector2(0,-1),true)
		w.step()
		record.call()
	# A bristleback with its den just south of the line wakes, chases June
	# over the line, bites, then gives up and goes home over it again.
	var s = w.habitat.at_den("HighNorth")
	check(s.tile,"%s: the den bristleback" % label)
	s.home = offset+Vector2(616,572)
	s.den = s.home
	s.habitat = s.home
	s.point = offset+Vector2(616,573)
	s.health = s.definition.health
	s.returning = false
	s.alert = false
	s.quarry = ""
	b.fight.motion.point = offset+Vector2(600,590)
	a.fight.motion.point = offset+Vector2(616,578)
	a.fight.motion.velocity = Vector2.ZERO
	a.fight.player.health = a.fight.player.vitality
	for i in 300:
		var walking := i>=120 and i<160
		w.steer(a,a.sequence+1,Vector2(0,1) if walking else Vector2.ZERO,walking)
		w.steer(b,b.sequence+1,Vector2.ZERO,false)
		w.step()
		record.call()
		out.beast.append([s.point-offset,s.alert,a.fight.player.health])
	return out

func largest(x: Array,y: Array) -> float:
	var worst := 0.0
	for i in x.size():
		worst = maxf(worst,(x[i] as Vector2).distance_to(y[i]))
	return worst

func edge():
	var m := tile_motion()
	# Both runs must be on open, unobstructed ground for the comparison to mean anything.
	for offset in [SHIFT,SHIFT+Vector2(0,-20)]:
		for x in range(590,632):
			for n in range(552,600):
				var p: Vector2 = offset+Vector2(x,n)
				check(not m.map.blocked(p) and m.map.covers(p),"open ground at %s" % p)
		for c in m.map.circles:
			check(not Rect2(offset+Vector2(596,550),Vector2(30,50)).has_point(Vector2(c.x,c.y)),"no prop near the edge test at %s" % Vector2(c.x,c.y))
	var line := scenario(Vector2.ZERO,"line")
	var inside := scenario(Vector2(0,-20),"inside")
	check(Map.key_at(SHIFT+Vector2(610,575.5))!=Map.key_at(SHIFT+Vector2(610,576.32)),"the pair straddles a tile edge")
	check(Map.key_at(SHIFT+Vector2(610,555.5))==Map.key_at(SHIFT+Vector2(610,556.32)),"the reference pair shares a tile")
	var steering := maxf(largest(line.june,inside.june),largest(line.may,inside.may))
	check(steering<1e-3,"steering matches across the edge (largest difference %.6f m)" % steering)
	check(line.hears==inside.hears and line.hears.has(true) and line.hears.has(false),"speech range matches across the edge")
	check(line.health==inside.health and line.health[149]>70,"healing contact matches across the edge (%.2f)" % line.health[149])
	var chase := 0.0
	var same_state := true
	for i in line.beast.size():
		chase = maxf(chase,(line.beast[i][0] as Vector2).distance_to(inside.beast[i][0]))
		same_state = same_state and line.beast[i][1]==inside.beast[i][1] and line.beast[i][2]==inside.beast[i][2]
	check(chase<1e-3 and same_state,"pursuit matches across the edge (largest difference %.6f m)" % chase)
	# The creature crosses the line without a jump and comes back.
	var crossed := 0
	var biggest := 0.0
	var speed: float = Encounter.FORMS.bristleback.run_speed
	for i in range(1,line.beast.size()):
		var p: Vector2 = line.beast[i][0]
		var before: Vector2 = line.beast[i-1][0]
		biggest = maxf(biggest,p.distance_to(before))
		if (before.y<576)!=(p.y<576):
			crossed += 1
	check(line.beast.any(func(b): return b[1]),"the bristleback gives chase")
	check(crossed>=1,"the bristleback crosses the tile edge (%d crossings)" % crossed)
	check(biggest<=maxf(speed,Encounter.FORMS.bristleback.return_speed)*DT+.01,"no jump at the edge (largest step %.3f m)" % biggest)
	print("Edge: steering %.6f m, pursuit %.6f m, %d crossings, largest step %.3f m, healed to %.1f" % [steering,chase,crossed,biggest,line.health[149]])

# ------------------------------------------------------------ client streaming

class Fake:
	var motion = Motion.new()
	var net = null

func streaming():
	# The camera's farthest visible ground at maximum zoom, worst case.
	var fov := 25.0
	var zoom := 22.0
	var reach := zoom*.5/tan(deg_to_rad(fov*.5))
	var pitch := deg_to_rad(Motion.PITCH)
	var t := tan(deg_to_rad(fov*.5))
	var farthest := 0.0
	for aspect in [16.0/9,16.0/10,21.0/9]:
		var height := .85+reach*sin(pitch)+Ground.HIGHEST+Ground.WATER_DIP
		var back := reach*cos(pitch)
		for sx in [-1,1]:
			for sy in [-1,1]:
				var d := Vector3(sx*t*aspect,-sin(pitch)+cos(pitch)*sy*t,cos(pitch)+sin(pitch)*sy*t)
				if d.y>=0:
					continue
				var k := height/-d.y
				farthest = maxf(farthest,Vector2(d.x*k,d.z*k-back).length())
	check(farthest<Stream.MUST-4,"tiles are placed before they can be seen (%.1f m < %.0f m)" % [farthest,Stream.MUST])
	var fake := Fake.new()
	var stream: Node3D = Stream.new()
	stream.coast = fake
	root.add_child(stream)
	stream.set_process(false)
	var arrival: Vector2 = Map.shared().arrival()
	fake.motion.point = arrival
	stream.update(arrival)
	for key in Map.shared().tiles:
		var d := Stream.reach(arrival,key)
		if d<Stream.MUST:
			check(stream.shown.has(key),"tile %s placed at once (%.0f m)" % [key,d])
	await process_frame
	var tile: Node3D = stream.shown[Vector2i(7,20)]
	check(tile.position==Vector3(1344,0,-3840) and tile.get_node_or_null("Ground"),"Pebblewick placed at its corner with ground")
	var far := Vector2(-400,-400)
	fake.motion.point = far
	stream.update(far)
	await process_frame
	await process_frame
	check(stream.shown.is_empty(),"distant tiles freed")
	var loads: int = stream.loads
	stream.update(arrival)
	check(stream.loads>loads,"tiles come back")
	stream.queue_free()
	await process_frame

# ------------------------------------------------------------ scenes open

func scenes():
	var files: Array[String] = Bake.prop_files()
	for key in Bake.tile_keys():
		files.append(Map.scene_path(key))
	for kind in ["den","resident","region","arrival","font","footprint"]:
		files.append("res://world/markers/%s.tscn" % kind)
	files.append("res://props/_template.tscn")
	for path in files:
		var scene = load(path)
		check(scene is PackedScene and scene.can_instantiate(),"opens "+path)
		if not scene is PackedScene:
			continue
		var node: Node = scene.instantiate()
		root.add_child(node)
		await process_frame
		node.queue_free()
	await process_frame
