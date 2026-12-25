extends Node3D

# Woods and houses far away (0.62). Client only, and only to look at.
#
# The world's tiles are drawn within about 120 m, 270 from high ground, and
# beyond them the land is bare paint (vista.gd). From most hills that is
# enough. From the lighthouse one looks straight into Pebblewick, and from the
# pier straight up at the lighthouse. So for whoever stands at such a place
# this reads the tiles further off, in the background and nearest first, and
# stands their trees and houses there in their simplest form: no floors, no
# small things, nothing to walk into. It is thrown away on leaving.
#
# It reads the very scenes the world is built from, so nothing here can be out
# of date.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Stand = preload("res://world/pieces/stand.gd")
const REACH := 1500.0        # metres
const NEAR := 40.0           # beyond what the tiles themselves reach
const THIN := [700.0,1050.0] # from here on every second tree, and every third
const AT_ONCE := 3           # tiles read at a time
const LINGER := 25.0         # seconds it is kept after leaving
const MOVED := 90.0
const HOUSES := ["/buildings/","/grey/pier","/village/tent_","/village/fountain","/village/archery_range","/village/market_stall","/coastal/rowboat"]
const NOT := ["/buildings/lighthouse"]
# Bushes and dead wood are nothing at this distance.
const SMALL := ["trees/sapling_a","trees/snag_a","trees/snag_b","trees/fir","trees/pine"]

var coast
var centre := Vector2.INF
var active := false
var waiting: Array = []      # tiles still to read, nearest last
var asked := {}              # and those being read
var lands := {}              # Vector2i -> what stands on that tile
var spots := PackedVector3Array()      # where lamps are, for the glints
var glints: MultiMeshInstance3D
# Whether they are read on another thread: not without a screen (world/stream.gd).
var apart := DisplayServer.get_name()!="headless"
var _left := 0.0
var _told := -1

func build(owner_):
	coast = owner_
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	glints = MultiMeshInstance3D.new()
	glints.name = "Glints"
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE
	glints.multimesh = MultiMesh.new()
	glints.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	glints.multimesh.mesh = dot
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/glint.gdshader")
	look.render_priority = 2
	glints.material_override = look
	glints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glints.custom_aabb = AABB(Vector3(-2e4,-2e3,-2e4),Vector3(4e4,4e3,4e4))
	add_child(glints)
	if coast.stream:
		coast.stream.coverage_changed.connect(sort_out)

# wanted: whether the traveller stands where the far country shows.
func advance(p: Vector2,wanted: bool,dt: float):
	if wanted:
		_left = 0.0
		if not active or p.distance_to(centre)>MOVED:
			begin(p)
	elif active:
		_left += dt
		if _left>LINGER and asked.is_empty():
			clear()
	collect()
	if active:
		var look: ShaderMaterial = glints.material_override
		look.set_shader_parameter("dark",coast.lamps.dark if coast.lamps else 0.0)
		glints.visible = spots.size()>0 and coast.lamps!=null and coast.lamps.dark>.02

func begin(p: Vector2):
	active = true
	centre = p
	waiting.clear()
	var map = coast.stream.map
	var span := ceili(REACH/Map.TILE)
	var here := Map.key_at(p)
	var found := []
	for dy in range(-span,span+1):
		for dx in range(-span,span+1):
			var key := here+Vector2i(dx,dy)
			var far: float = coast.stream.reach(p,key)
			if far<REACH and map.has_chunk(key) and not Ground.deep(key):
				if far>coast.stream.LOAD+coast.vista.REACH+NEAR and not lands.has(key) and not asked.has(key):
					found.append([far,key])
	found.sort_custom(func(a,b): return a[0]>b[0])
	waiting = found.map(func(f): return f[1])
	for key in lands.keys():
		if coast.stream.reach(p,key)>REACH:
			lands[key].queue_free()
			lands.erase(key)

func collect():
	for key in asked.keys():
		var path: String = asked[key]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		asked.erase(key)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			lay(key,ResourceLoader.load_threaded_get(path))
		return      # one a frame
	while active and waiting and asked.size()<AT_ONCE:
		var key: Vector2i = waiting.pop_back()
		var path := Map.scene_path(key)
		if not apart:
			lay(key,load(path))
			return
		if ResourceLoader.load_threaded_request(path)==OK:
			asked[key] = path

# All at once, for pictures and tests.
func finish():
	while waiting or asked:
		if asked:
			var key = asked.keys()[0]
			var path: String = asked[key]
			asked.erase(key)
			lay(key,ResourceLoader.load_threaded_get(path))
		else:
			collect()

func clear():
	active = false
	centre = Vector2.INF
	waiting.clear()
	for key in lands:
		lands[key].queue_free()
	lands.clear()
	light_up()

func _exit_tree():
	for path in asked.values():
		ResourceLoader.load_threaded_get(path)
	asked.clear()

# What one tile looks like from a long way off, read from its scene without
# making it.
func lay(key: Vector2i,scene):
	if not scene is PackedScene or not active:
		return
	var holder := Node3D.new()
	var corner := Map.origin(key)
	holder.position = Vector3(corner.x,0,-corner.y)
	add_child(holder)
	lands[key] = holder
	var away: float = coast.stream.reach(centre,key)
	var skip := 1 if away<THIN[0] else 2 if away<THIN[1] else 3
	var trees := {}
	var lit := []
	var state: SceneState = scene.get_state()
	for i in state.get_node_count():
		var from: PackedScene = state.get_node_instance(i)
		if not from:
			continue
		var path := from.resource_path
		var set_ := {}
		for k in state.get_node_property_count(i):
			set_[state.get_node_property_name(i,k)] = state.get_node_property_value(i,k)
		var at: Transform3D = set_.get(&"transform",Transform3D.IDENTITY)
		if path.ends_with("/plants/stand.tscn"):
			var kinds: PackedStringArray = set_.get(&"kinds",PackedStringArray())
			var things: PackedFloat32Array = set_.get(&"things",PackedFloat32Array())
			var tall := []
			for kind in kinds:
				tall.append(kind.begins_with("trees/") and not kind in SMALL)
			for n in range(0,things.size()-5,6):
				if tall[int(things[n])]:
					var turn := Basis(Vector3.UP,deg_to_rad(things[n+4])).scaled(Vector3.ONE*things[n+5])
					trees.get_or_add(kinds[int(things[n])],[]).append(at*Transform3D(turn,Vector3(things[n+1],things[n+2],things[n+3])))
		elif "/props/trees/" in path:
			var kind := path.trim_prefix("res://props/").trim_suffix(".tscn")
			if not kind in SMALL:
				trees.get_or_add(kind,[]).append(at)
		elif HOUSES.any(func(h): return h in path) and not NOT.any(func(h): return h in path):
			var house: Node3D = from.instantiate()
			for what in set_:
				house.set(what,set_[what])
			holder.add_child(house)
			for m in house.find_children("*","GeometryInstance3D",true,false):
				m.visibility_range_end = 0
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var kind: Dictionary = coast.lamps.KINDS.get(path,{}) if coast.lamps else {}
			for lamp in kind.get("lights",[]):
				lit.append(holder.position+at*lamp[0])
		if coast.lamps and coast.lamps.KINDS.has(path) and not "/buildings/" in path:
			for lamp in coast.lamps.KINDS[path].get("lights",[]):
				lit.append(holder.position+at*lamp[0])
	holder.set_meta("lit",lit)
	for kind in trees:
		var some := []
		for n in trees[kind].size():
			if n%skip==0:
				some.append(trees[kind][n])
		var part: Array = Stand.parts(kind,self).back()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part[0]
		many.instance_count = some.size()
		for n in some.size():
			# Those that are left stand a little broader for the rest.
			many.set_instance_transform(n,(some[n]*part[2]).scaled_local(Vector3.ONE*(1.0+.12*(skip-1))))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
	sort_out()

# Where the real tile stands, its double steps aside.
func sort_out():
	for key in lands:
		lands[key].visible = not coast.stream.shown.has(key)
	light_up()

func light_up():
	spots.clear()
	for key in lands:
		if lands[key].visible:
			spots.append_array(PackedVector3Array(lands[key].get_meta("lit")))
	var many := glints.multimesh
	if many.instance_count!=spots.size():
		many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i,Transform3D(Basis.IDENTITY,spots[i]))
