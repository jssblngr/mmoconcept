extends Node3D

# Client only. Shows the workshop tiles near the traveller and frees distant
# ones. At maximum zoom on a 16:9 window the farthest visible ground is about
# 44 m from the traveller on flat ground; standing 4.45 m above the lowest
# ground with an ultra-wide 21:9 window it is about 63 m (tests/workshop.gd
# works this out from the camera). So a tile starts loading in the
# background at 104 m, is placed by 72 m at the latest (loading at once if
# the background load is late) and is freed past 136 m. The server never
# loads tile scenes; it reads world/baked only.

const Map = preload("res://world/map.gd")
const LOAD := 104.0
const MUST := 72.0
const FREE := 136.0

var coast
var map
var shown := {}      # Vector2i -> tile node
var asked := {}      # Vector2i -> scene path being loaded in the background
var loads := 0       # tiles placed so far, for tests
var _clock := 0.0

func _ready():
	map = Map.shared()
	if map.tiles.is_empty():
		return
	# Plain ground beyond the built tiles, so an outer edge never shows sky.
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = map.extent.size+Vector2.ONE*320
	floor_.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3d5a2a")
	mat.roughness = 1.0
	floor_.material_override = mat
	floor_.position = Vector3(map.extent.get_center().x,-.8,-map.extent.get_center().y)
	floor_.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(floor_)

func focus() -> Vector2:
	var p: Vector2 = coast.motion.point
	if coast.net and coast.net.get("prediction"):
		p += coast.net.prediction.offset
	return p

static func reach(p: Vector2,key: Vector2i) -> float:
	var area := Rect2(Map.origin(key),Vector2.ONE*Map.TILE)
	return p.distance_to(p.clamp(area.position,area.end))

func _process(dt: float):
	if not map or map.tiles.is_empty():
		return
	_clock += dt
	update(focus(),_clock<.25)
	if _clock>=.25:
		_clock = 0

# quick: only check tiles that must appear now. Only tiles shown or within
# loading reach are looked at, however large the world.
func update(p: Vector2,quick:=false):
	var keys := shown.keys()
	var here := Map.key_at(p)
	var span := ceili(LOAD/Map.TILE)
	for dy in range(-span,span+1):
		for dx in range(-span,span+1):
			var k := here+Vector2i(dx,dy)
			if map.tiles.has(k) and not shown.has(k):
				keys.append(k)
	for key in keys:
		var d := reach(p,key)
		if shown.has(key):
			if d>FREE and not quick:
				shown[key].queue_free()
				shown.erase(key)
			continue
		if d>LOAD:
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
		if status==ResourceLoader.THREAD_LOAD_LOADED or d<MUST:
			asked.erase(key)
			place(key,ResourceLoader.load_threaded_get(path))
		elif status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			asked.erase(key)
			push_error("Could not load workshop tile "+path)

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
