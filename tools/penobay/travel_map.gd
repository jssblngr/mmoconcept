extends SceneTree

# The parts of the travel map only the game can do. Run by travel_map.sh.
#   dump DIR            the ground, and everything a traveller can't walk through
#   shoot DIR N OF      the world from straight above, one pixel to the metre
#   far DIR             the distant land past the built tiles
#   walk DIR            runs each route in DIR/routes.json with the game's own feet

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Motion = preload("res://motion.gd")
const SPAN := 2             # tiles along each side of a picture
const FRAME := Rect2(160,760,7360,9992)
var dir := ""

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	dir = args[1]
	match args[0]:
		"dump": dump()
		"walk": walk()
		"far": await photograph(-1,0)
		"shoot": await photograph(int(args[2]),int(args[3]))
	quit()

func save(file: String,bytes: PackedByteArray):
	var f := FileAccess.open(dir+"/"+file,FileAccess.WRITE)
	f.store_buffer(bytes)

func dump():
	var map = Map.shared()
	for key in map.tile_keys:
		map.ensure_chunk(key)
	var kinds := PackedByteArray()
	var circles := PackedFloat32Array()
	var runs := PackedFloat32Array()
	var keys := []
	for key in map.tiles:
		var tile = map.tiles[key]
		# Again, now that every neighbour is there: a shore looks across the edge.
		Map.collide(tile,map.tiles)
		kinds.append_array(tile.kinds)
		for c in tile.loose:
			circles.append_array([c.x,c.y,c.z])
		for s in tile.segments:
			runs.append_array([s.position.x,s.position.y,s.size.x,s.size.y,s.position.z])
		keys.append([key.x,key.y])
	save("kinds.bin",kinds)
	save("circles.bin",circles.to_byte_array())
	save("runs.bin",runs.to_byte_array())
	save("tiles.json",JSON.stringify({"tiles":keys,"start":[map.start_point().x,map.start_point().y],"version":ProjectSettings.get_setting("application/config/version")}).to_utf8_buffer())

# Holds a heading toward a waypoint a little way ahead, as a player would.
func walk():
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir+"/routes.json"))
	var out := {}
	for name in routes:
		var way: Array = routes[name].points.map(func(p): return Vector2(p[0],p[1]))
		var m := Motion.new()
		m.index_map()
		m.point = way[0]
		if routes[name].toll:
			for gate in m.map.gates:
				m.passes["gate "+gate.gate] = true
		var at := 0
		var ahead := 4
		var ticks := 0
		var stuck := 0
		while m.point.distance_to(way[-1])>1.0 and stuck<600:
			var before := at
			while at<way.size()-1 and m.point.distance_to(way[at])<1.2:
				at += 1
			stuck = 0 if at>before else stuck+1
			# Round a tight corner, one waypoint at a time. Caught on it, a few steps back first.
			ahead = 5 if at>before else ahead if stuck<=40 else -6 if stuck%160>120 else 0
			m.step(m.point.direction_to(way[clampi(at+ahead,0,way.size()-1)]),true,1.0/60)
			ticks += 1
		var arrived: bool = m.point.distance_to(way[-1])<=1.0
		out[name] = {"minutes":ticks/3600.0,"arrived":arrived}
		print("%-22s %5.1f min  %s" % [name,ticks/3600.0,"arrived" if arrived else "STOPPED at %s" % m.point])
	save("walked.json",JSON.stringify(out).to_utf8_buffer())

func photograph(shard: int,shards: int):
	var far := shard<0
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(FRAME.size/4) if far else Vector2i.ONE*int(SPAN*Map.TILE)
	root.msaa_3d = Viewport.MSAA_4X
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.survey(true)
	scene.set_process(false)
	scene.set_physics_process(false)
	var stream = scene.stream
	stream.set_process(false)
	for child in scene.get_children():
		if child is Control or child is CanvasLayer or (child is Node3D and not child in [stream,scene.vista,scene.light.sun]):
			child.visible = false
	clear(stream)
	scene.light.show_hour(preload("res://clock.gd").CALM)
	var camera := Camera3D.new()
	camera.environment = scene.light.env.duplicate()
	camera.environment.fog_enabled = false
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees.x = -90
	camera.far = 900
	scene.add_child(camera)
	camera.make_current()
	if far:
		scene.vista.sync_ground()
		await take(camera,FRAME,"far.png")
		return
	scene.vista.hide()
	scene.light.sun.directional_shadow_max_distance = 620
	var blocks := {}
	for key in Map.shared().tile_keys:
		if not Ground.deep(key) and key.x/SPAN*SPAN*Map.TILE<FRAME.end.x:
			blocks[Vector2i(key.x/SPAN,key.y/SPAN)] = true
	var list := blocks.keys()
	list.sort()
	for n in range(shard,list.size(),shards):
		var corner: Vector2i = list[n]*SPAN
		for dy in SPAN:
			for dx in SPAN:
				var key := corner+Vector2i(dx,dy)
				if Map.shared().has_chunk(key):
					stream.place(key,load(Map.scene_path(key)))
		# Nothing is left out for being far from this camera, except the
		# close-up trees: from here their simpler twins stand in for them.
		for g in stream.find_children("*","GeometryInstance3D",true,false):
			if g.visibility_range_end>90:
				g.visibility_range_end = 0
		await take(camera,Rect2(Map.origin(corner),Vector2.ONE*SPAN*Map.TILE),"block_%d_%d.png" % [corner.x,corner.y])
		clear(stream)

func clear(stream):
	for key in stream.shown:
		stream.shown[key].free()
		Map.shared().evict_chunk(key)
	stream.shown.clear()

func take(camera: Camera3D,area: Rect2,file: String):
	var middle := area.get_center()
	camera.size = area.size.y
	camera.position = Vector3(middle.x,500,-middle.y)
	for i in 2:
		await process_frame
	root.get_texture().get_image().save_png(dir+"/"+file)
