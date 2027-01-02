extends Node3D

# Client only. Shows the workshop tiles near the traveller and frees distant
# ones. At maximum zoom on a 16:9 window the farthest visible ground is about
# 44 m from the traveller on flat ground; standing 4.45 m above the lowest
# ground with an ultra-wide 21:9 window it is about 63 m (tests/workshop.gd
# works this out from the camera). So a tile starts loading in the
# background at 120 m, is placed by 80 m at the latest (loading at once if
# the background load is late) and is freed past 180 m. In between it is made
# ready by tile_maker.gd, one tile at a time (0.63). The server never loads
# tile scenes; it reads world/baked only.

const Reading = preload("res://reading.gd")
const Map = preload("res://world/map.gd")
const Maker = preload("res://world/tile_maker.gd")
const Ahead = preload("res://world/ahead.gd")
const LOAD := 120.0
const MUST := 80.0
const FREE := 180.0
const SEAM := 60.0      # how near a seam its far side must be there
const SEEN := 46.0      # and how much of it
const SOON := 140.0     # and how near it is begun on, in the background (0.63)
# What putting up a tile may take of a frame, in microseconds. The last piece
# begun runs over, and most take under a thousand.
const SPARE := 2500

signal coverage_changed

var coast
var map
var shown := {}      # Vector2i -> tile node
var asked := {}      # Vector2i -> scene path being loaded in the background
var loads := 0       # tiles placed so far, for tests
var maker: Maker     # the tile being made ready, if one is
var ahead := Ahead.new(self)    # and the ground laid out for walking, further off
# Extra reach in metres while the camera is lifted on high ground
# (vista.gd): tiles further off are loaded in the background and kept, so
# their houses and trees stand in the wider view. Tiles that must be there
# at once (MUST) are unchanged.
var far := 0.0
# Rock over the traveller's head, by the cave it belongs to: 0 to 1
# (world/pieces/cave.gd). daylight.gd and lamps.gd go by the most of them.
var roofs := {}
# The house the viewer is inside of, or in the doorway of (world/pieces/
# walk_in.gd), if it is one that hides the street.
var house: Node3D
# Whether tiles are read and made ready on other threads. Without a screen they
# aren't: Godot's stand-in for the renderer breaks when two threads make meshes
# at once. The real one doesn't.
var apart := DisplayServer.get_name()!="headless"
var _clock := 0.0

func _ready():
	map = Map.shared()
	if not map.has_any_chunks():
		return
	preload("res://world/ground.gd").prime()
	# What lies beyond the built tiles (so an outer edge never shows sky)
	# is drawn by vista.gd: the sea and the hills outside the region.

func focus() -> Vector2:
	var p: Vector2 = coast.motion.point
	if coast.net and coast.net.get("prediction"):
		p += coast.net.prediction.offset
	return p

# Who is in a house, and has it opened for them: not a light going by.
func steps_in() -> Vector2:
	return Vector2(-1e5,0) if away() else focus()

func away() -> bool:
	return coast.get("drift")!=null and coast.drift.out()

func focus_storey() -> int:
	return coast.motion.storey

# How far indoors the viewer is, 0 to 1.
func housed() -> float:
	return house.amount if is_instance_valid(house) else 0.0

# Whether whoever stands there is out in the street that cannot be seen. They
# go once the dark has covered them, and come back before it lifts.
func hides(p: Vector2) -> bool:
	return housed()>.98 and not house.shows(p)

static func reach(p: Vector2,key: Vector2i) -> float:
	var area := Rect2(Map.origin(key),Vector2.ONE*Map.TILE)
	return p.distance_to(p.clamp(area.position,area.end))

# What tiles have cost in this frame, for whoever else has work that can wait
# (neighbors.gd). A maker that only waits for the other core costs next to nothing.
const BUSY := 500        # microseconds
var _spent := 0
var _spent_in := -1
func busy() -> bool:
	return _spent>BUSY and _spent_in==Engine.get_process_frames()

func _process(dt: float):
	if not map or not map.has_any_chunks():
		return
	_clock += dt
	var began := Time.get_ticks_usec()
	update(focus(),_clock<.25)
	ahead.look(focus())
	_spent = Time.get_ticks_usec()-began
	_spent_in = Engine.get_process_frames()
	if _clock>=.25:
		_clock = 0

# Where they are, the far side of any seam close by, and where the body lies while they
# are away from it.
func round_about(p: Vector2) -> Array:
	var places: Array = [p]+map.beyond_seams(p,SOON)
	if away():
		places.append(coast.drift.light.home)
	return places

# quick: only check tiles that must appear now. Only tiles shown or within
# loading reach are looked at, however large the world.
func update(p: Vector2,quick:=false):
	var previous_loads := loads
	var keys := shown.keys()
	var previous_size := keys.size()
	# What lies beyond a seam close by must be there before it is crossed (0.49).
	var places := round_about(p)
	var must: Array = map.beyond_seams(p,SEAM)
	# So that all is there when they come back to their body.
	if away():
		must.append(coast.drift.light.home)
	var span := ceili((LOAD+far)/Map.TILE)
	for there in places:
		var here := Map.key_at(there)
		for dy in range(-span,span+1):
			for dx in range(-span,span+1):
				var k := here+Vector2i(dx,dy)
				if map.has_chunk(k) and not k in keys:
					keys.append(k)
	if maker and not maker.key in keys:
		keys.append(maker.key)
	var next = null         # the nearest that is not begun yet
	var near := INF
	for key in keys:
		var d := INF
		for there in places:
			var far_off := reach(there,key)
			# Through a seam it is only wanted a little way, and in good time.
			if there!=p:
				far_off = far_off+MUST-SEEN if there in must else MUST+far_off*(LOAD-MUST)/SEEN
			d = minf(d,far_off)
		if shown.has(key):
			if d>FREE+far and not quick:
				shown[key].queue_free()
				shown.erase(key)
			continue
		if maker and maker.key==key:
			if d<MUST:
				maker.hurry()
				settle()
			elif d>FREE+far:
				maker.drop()
				maker = null
			continue
		if d>LOAD+far:
			continue
		var path := Map.scene_path(key)
		if d<MUST:
			place(key,Reading.take(path) if asked.erase(key) and apart else load(path))
			continue
		if not asked.has(key):
			if quick:
				continue
			if apart:
				Reading.ask(path)
			asked[key] = path
		if d<near:
			near = d
			next = key
	if maker:
		if maker.work(Time.get_ticks_usec()+SPARE):
			settle()
	elif next!=null and not ahead.busy():
		maker = Maker.new(self,next,asked[next])

	if loads!=previous_loads or shown.size()!=previous_size:
		coverage_changed.emit()

# The tiles that must stand at once and do not yet, the nearest first, for
# whoever would rather put them up one by one (splash.gd).
func wanting(p: Vector2) -> Array:
	var found := []
	var here := Map.key_at(p)
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var key := here+Vector2i(dx,dy)
			if map.has_chunk(key) and not shown.has(key) and reach(p,key)<MUST:
				found.append(key)
	found.sort_custom(func(a,b): return reach(p,a)<reach(p,b))
	return found

# The tile being made ready is whole. From here on it counts as there.
func settle():
	if not maker.failed:
		shown[maker.key] = maker.tile
		loads += 1
	maker = null

# Collect background loads still running, so quitting (or leaving play)
# does not abandon them half done.
func _exit_tree():
	ahead.settle()
	if maker:
		maker.drop()
		maker = null
	if apart:
		for key in asked:
			Reading.take(asked[key])
	asked.clear()

func place(key: Vector2i,scene):
	if maker and maker.key==key:      # half made already (the picture tools)
		maker.hurry()
		settle()
		return
	if not scene is PackedScene:
		push_error("Workshop tile %s is missing from this build." % Map.scene_path(key))
		return
	var tile: Node3D = scene.instantiate()
	put(tile,key)
	shown[key] = tile
	loads += 1

func put(tile: Node3D,key: Vector2i):
	# Scenery does not move: draw it where it is, without interpolation.
	tile.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var corner := Map.origin(key)
	tile.position = Vector3(corner.x,0,-corner.y)
	add_child(tile)
