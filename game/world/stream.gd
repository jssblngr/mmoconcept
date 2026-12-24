extends Node3D

# Client only. Shows the workshop tiles near the traveller and frees distant
# ones. At maximum zoom on a 16:9 window the farthest visible ground is about
# 44 m from the traveller on flat ground; standing 4.45 m above the lowest
# ground with an ultra-wide 21:9 window it is about 63 m (tests/workshop.gd
# works this out from the camera). So a tile starts loading in the
# background at 120 m, is placed by 80 m at the latest (loading at once if
# the background load is late) and is freed past 180 m. The server never
# loads tile scenes; it reads world/baked only.

const Map = preload("res://world/map.gd")
const LOAD := 120.0
const MUST := 80.0
const FREE := 180.0
const SEAM := 60.0      # how near a seam its far side is made ready
const SEEN := 46.0      # and how far from its far side

signal coverage_changed

var coast
var map
var shown := {}      # Vector2i -> tile node
var asked := {}      # Vector2i -> scene path being loaded in the background
var loads := 0       # tiles placed so far, for tests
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
var _clock := 0.0

func _ready():
	map = Map.shared()
	if not map.has_any_chunks():
		return
	# What lies beyond the built tiles (so an outer edge never shows sky)
	# is drawn by vista.gd: the sea and the hills outside the region.

func focus() -> Vector2:
	var p: Vector2 = coast.motion.point
	if coast.net and coast.net.get("prediction"):
		p += coast.net.prediction.offset
	return p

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

func _process(dt: float):
	if not map or not map.has_any_chunks():
		return
	_clock += dt
	update(focus(),_clock<.25)
	if _clock>=.25:
		_clock = 0

# quick: only check tiles that must appear now. Only tiles shown or within
# loading reach are looked at, however large the world.
func update(p: Vector2,quick:=false):
	var previous_loads := loads
	var keys := shown.keys()
	var previous_size := keys.size()
	var worked := false
	# What lies beyond a seam close by must be there before it is crossed (0.49).
	var places: Array = [p]+map.beyond_seams(p,SEAM)
	var span := ceili((LOAD+far)/Map.TILE)
	for there in places:
		var here := Map.key_at(there)
		for dy in range(-span,span+1):
			for dx in range(-span,span+1):
				var k := here+Vector2i(dx,dy)
				if map.has_chunk(k) and not k in keys:
					keys.append(k)
	for key in keys:
		var d := INF
		for there in places:
			# Through a seam it is only wanted a little way, and in good time.
			d = minf(d,reach(there,key)+(0.0 if there==p else MUST-SEEN))
		if shown.has(key):
			if d>FREE+far and not quick:
				shown[key].queue_free()
				shown.erase(key)
			continue
		if d>LOAD+far:
			continue
		var path := Map.scene_path(key)
		if not asked.has(key):
			if d<MUST:
				place(key,load(path))
				continue
			if quick:
				continue
			ResourceLoader.load_threaded_request(path)
			asked[key] = path
			continue
		var status := ResourceLoader.load_threaded_get_status(path)
		if d<MUST or status==ResourceLoader.THREAD_LOAD_LOADED and not worked:
			# With time in hand, one thing a frame (0.61): the ground is read, and
			# the next frame the tile is placed. Crossing a corner used to put two
			# or three in at once, and the picture stood still for it.
			if d>=MUST:
				worked = true
				if not map.tiles.has(key) and map.ensure_chunk(key):
					continue
			asked.erase(key)
			place(key,ResourceLoader.load_threaded_get(path))
		elif status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			asked.erase(key)
			push_error("Could not load workshop tile "+path)

	if loads!=previous_loads or shown.size()!=previous_size:
		coverage_changed.emit()

# Collect background loads still running, so quitting (or leaving play)
# does not abandon them half done.
func _exit_tree():
	for key in asked:
		ResourceLoader.load_threaded_get(asked[key])
	asked.clear()

func place(key: Vector2i,scene):
	if not scene is PackedScene:
		push_error("Workshop tile %s is missing from this build." % Map.scene_path(key))
		return
	var tile: Node3D = scene.instantiate()
	# Scenery does not move: draw it where it is, without interpolation.
	tile.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var corner := Map.origin(key)
	tile.position = Vector3(corner.x,0,-corner.y)
	add_child(tile)
	shown[key] = tile
	loads += 1
