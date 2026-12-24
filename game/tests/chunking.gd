# 0.42 Penobay Reach Stage 1: on-demand server chunking, eviction, travel-time
# geography, and v10 -> v11 (Tallowquay -> Pebblewick) save migration.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/chunking.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Protocol = preload("res://protocol.gd")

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
	lazy_boot()
	server_chunk_lifecycle()
	geography_and_travel_times()
	pebblewick_roads()
	migration_v10_to_v11()
	print("Chunking failures %d" % failures)
	quit(1 if failures else 0)

func lazy_boot():
	Map.reread()
	var map = Map.shared()
	check(map.lazy,"Map.shared() boots in lazy index-first mode")
	check(map.tile_keys.size()==951,"951 authored tiles, 17 of them underground, indexed (%d)" % map.tile_keys.size())
	check(map.tiles.is_empty(),"zero tile bodies loaded before first query (%d)" % map.tiles.size())
	check(map.digest.length()==64 and Protocol.map_digest()==map.digest,"digest matches index")
	check(Protocol.PROTOCOL==57,"protocol 57")
	check(Protocol.version()=="0.65.0","version 0.65.0")
	check(Protocol.version()=="0.64.0","version 0.64.0")

func server_chunk_lifecycle():
	Map.reread()
	var m := Motion.new()
	m.index_map()
	var w = World.new(m,"user://chunking-world/")
	check(w.join("Rory",2)=="","Rory joins at Pebblewick")
	var home_key: Vector2i = m.map.key_at(m.map.start_point())
	check(home_key==Vector2i(7,20),"Pebblewick font is in tile 7_20 (%s)" % home_key)
	check(m.indexed_chunks.has(home_key),"home chunk 7_20 is indexed")
	check(m.indexed_chunks.size()<40,"only home + den chunks indexed at join (%d/951)" % m.indexed_chunks.size())

	# Move Rory north to Moonpool Basin (7_31) and step 30 ticks to wake it.
	var g = w.people.Rory
	var moon_pos := Vector2(1440,5994)
	var moon_key := Vector2i(7,31)
	g.fight.motion.point = moon_pos
	for _i in 35:
		w.step()
	check(m.indexed_chunks.has(moon_key),"Moonpool chunk 7_31 woken on demand")
	check(w.active_chunks.has(moon_key),"Moonpool chunk tracked in active_chunks")

	# Advance past CHUNK_TTL (1800 ticks = 30 s) so distant Pebblewick chunks evict.
	w.tick += World.CHUNK_TTL + 60
	w.sync_chunks()
	check(not m.indexed_chunks.has(home_key),"idle Pebblewick chunk 7_20 evicted from Motion")
	check(not m.map.tiles.has(home_key),"idle Pebblewick chunk 7_20 evicted from Map")
	check(m.indexed_chunks.has(moon_key),"active Moonpool chunk 7_31 stays loaded")

	# Return Rory to Pebblewick and confirm chunk reloads cleanly.
	g.fight.motion.point = m.map.start_point()
	w.sync_chunks()
	check(m.indexed_chunks.has(home_key) and m.map.tiles.has(home_key),"Pebblewick chunk 7_20 reloads on return")
	w.leave("Rory")

# Check the baked surface and collision along the routes a player sees.
func pebblewick_roads():
	var m := Motion.new()
	m.index_map()
	for i in 180:
		var point: Vector2 = m.map.font_point() + Vector2.RIGHT.rotated(i * TAU / 180) * 20
		check(m.map.kind_at(point) == Ground.EARTH and m.clear_spot(point), "green circuit %s" % point)
	for route in [
		[Vector2(1441,3956), Vector2(1443,3963), Vector2(1440,3972)],
		[Vector2(1444,3916), Vector2(1445,3909), Vector2(1440,3900)],
		[Vector2(1457,3947), Vector2(1467,3953), Vector2(1483,3955), Vector2(1498,3952), Vector2(1523,3949)],
		[Vector2(1460,3934), Vector2(1472,3930), Vector2(1482,3928)],
		[Vector2(1420,3935), Vector2(1396,3933), Vector2(1370,3928), Vector2(1333,3928)],
		[Vector2(1454,3922), Vector2(1464,3911), Vector2(1472,3897)],
	]:
		for i in range(1, route.size()):
			var start: Vector2 = route[i-1]
			var steps := ceili(start.distance_to(route[i]) * 2)
			for j in steps + 1:
				var point := start.lerp(route[i], float(j)/steps)
				check(m.map.kind_at(point) == Ground.EARTH and m.clear_spot(point), "open lane %s" % point)

func geography_and_travel_times():
	var map = Map.shared()
	var font: Vector2 = map.font_point()
	check(font.distance_to(Vector2(1440,3936))<1.0,"Pebblewick font at (1440, 3936)")
	# Check key travel distances (at 6.5 m/s = 390 m/min)
	var moon_d := font.distance_to(Vector2(1440,6048))
	var smug_d := font.distance_to(Vector2(912,2038))
	var ebb_d := INF
	for region in map.regions:
		if region.region=="ebbrock":
			ebb_d = font.distance_to(region.at)
	check(moon_d>=1950.0 and moon_d<=2600.0,"Moonpool Basin straight-line %.0f m (coastal ~6.2 min)" % moon_d)
	check(smug_d>=1850.0 and smug_d<=2500.0,"Smuggler's Rest straight-line %.0f m (coastal ~5.8 min)" % smug_d)
	check(absf(ebb_d-1992.0)<1.0,"Ebbrock landing straight-line %.0f m" % ebb_d)
	# The three roadblocks of the old frontier are open roads since 0.48.
	for gate in [Vector2(2430,3900),Vector2(2320,5100),Vector2(2380,2600)]:
		var way := 0
		for dy in range(-14,15):
			if not map.blocked(gate+Vector2(0,dy)): way += 1
		check(way>=4,"the old roadblock at %s is open (%d m)" % [gate,way])
	# Settlements are a real walk apart (creator, 0.48): six and a half minutes
	# at full speed even as the crow flies, and longer by any road.
	for a in map.fonts:
		for b in map.fonts:
			check(a==b or a.at.distance_to(b.at)>6.5*60*6.5,"%s and %s are too close" % [a.at,b.at])
	# Verify relief altitude gradient (sea ~0 m < Pebblewick ~4 m < North Bluff ~37 m)
	check(map.height(Vector2(1260,3928))<0.1,"sea lies at/below 0 m")
	var peb_h: float = map.height(font)
	var bluff_h: float = map.height(Vector2(1460,5260))
	check(peb_h>2.5 and peb_h<6.0,"Pebblewick green gentle coastal rise (%.1f m)" % peb_h)
	check(bluff_h>peb_h+6.0,"North Bluff stands well above Pebblewick (%.1f m vs %.1f m)" % [bluff_h,peb_h])
	# Verify macro terrain images exist for Vista
	check(FileAccess.file_exists(Ground.MACRO_GROUND),"world/macro_ground.png present")
	check(FileAccess.file_exists(Ground.RELIEF),"world/relief.png present")

func migration_v10_to_v11():
	var path := "user://migrate-v10/"
	var w = World.new(Motion.new(),path)
	check(w.join("Maren",2)=="","Maren joins")
	var g = w.people.Maren
	g.book.glints = 24
	g.book.add("silk")
	g.book.collect("master","Fitness")
	g.book.debt = 7
	g.book.unlearned = 1
	g.book.seasoned = 4.5
	g.dirty = true
	w.checkpoint(g)
	w.leave("Maren")
	# Rewrite saved file as a 0.41 (version 10) save standing in old Tallowquay (300, 608).
	var file := ProjectSettings.globalize_path(path+"Maren.json")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path+"Maren.json"))
	check(saved.version==17.0,"new saves are archive version 17")
	saved.version = 10.0
	# Nobody had hands to hold things in then, or a torch.
	preload("res://tests/places.gd").before_hands(saved)
	saved.state.x = 300.0
	saved.state.n = 608.0
	var out := FileAccess.open(file,FileAccess.WRITE)
	out.store_string(JSON.stringify(saved))
	out.close()
	# Reload on server -> must relocate to Pebblewick's font with everything preserved.
	var again = World.new(Motion.new(),path)
	check(again.join("Maren",3)=="","v10 Tallowquay save opens cleanly")
	var m = again.people.Maren
	check(m.fight.motion.point.distance_to(Map.shared().start_point())<1.5,"v10 traveller relocates to Pebblewick font (%s)" % m.fight.motion.point)
	check(m.book.glints==24 and m.book.debt==7 and m.book.unlearned==1 and absf(m.book.seasoned-preload("res://training.gd").measure(4.5))<.01 and m.book.bag.get("silk",0)==1 and m.book.bag.get("torch",0)==1,"all v10 traveller state preserved")
	# Solo wardrobe migration check
	var fight := Encounter.new(Motion.new())
	var solo := Wardrobe.new()
	solo.bind(fight)
	solo.restore_record(saved.duplicate(true))
	check(fight.motion.point.distance_to(Map.shared().start_point())<1.5 and solo.glints==24,"solo v10 traveller relocates to Pebblewick font")
