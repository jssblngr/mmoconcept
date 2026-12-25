# A tile made ready while the game goes on (world/tile_maker.gd) is the same as
# one made in one go, whenever it is hurried, and nothing is left of one that is
# given up.
# Without a display everything is made on the main thread (stream.gd, apart), so
# only a run with one tries the work on other threads, which is what players have.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tiles.gd
# With a display the trees, the corn and the caves are held against each other too:
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a godot --audio-driver Dummy \
#   --rendering-driver opengl3 -s tests/tiles.gd
extends SceneTree

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Stream = preload("res://world/stream.gd")
const Maker = preload("res://world/tile_maker.gd")
const Stand = preload("res://world/pieces/stand.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Vista = preload("res://vista.gd")

class Fake extends Node:
	var motion = preload("res://motion.gd").new()
	var net = null
	var vista = null

# A fort, the way into the hive, the cave of the Wickless, fields, a harbour, a town, and down in the hive.
const PLACES := {"fort":Vector2i(28,21),"hive mouth":Vector2i(9,25),"cave":Vector2i(7,21),"town":Vector2i(7,20),"lighthouse":Vector2i(5,22)}

var failures := 0
var drawn := DisplayServer.get_name()!="headless"
var map
var fake := Fake.new()
var stream: Node3D
var seen_meshes := {}
var rock := []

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
	map = Map.shared()
	root.add_child(fake)
	open()
	var places := PLACES.duplicate()
	places["fields"] = field()
	places["harbour"] = harbour()
	places["hive"] = under()
	for name_ in places:
		await same(name_,places[name_])
	await interrupted(places["fort"])
	await interrupted(places["hive mouth"])
	await company(places["town"])
	await broken()
	await on_the_way()
	await doorway()
	edges(places["town"])
	stream.queue_free()
	fake.queue_free()
	await process_frame
	await process_frame
	print("Tile failures ",failures)
	quit(1 if failures else 0)

func open():
	stream = Stream.new()
	stream.coast = fake
	fake.motion.point = Vector2(-4000,-4000)
	root.add_child(stream)
	stream.set_process(false)

# The first tile with corn on it, and the first below ground that has a way in.
func field() -> Vector2i:
	const Harvest = preload("res://world/harvest.gd")
	for key in map.tile_keys:
		if Harvest.fields(key):
			var tile = map.ensure_chunk(key)
			if Harvest.sow(key,tile.posts,tile.kinds):
				return key
	return Vector2i(7,20)

func harbour() -> Vector2i:
	for key in map.tile_keys:
		if not Ground.deep(key) and map.ensure_chunk(key).data.has("decks"):
			return key
	return Vector2i(7,20)

func under() -> Vector2i:
	for seam in map.seams:
		if seam.shift!=Vector2.ZERO and Ground.under(seam.at):
			return Map.key_at(seam.at)
	return Vector2i(7,20)

func forget(key: Vector2i):
	map.tiles.clear()
	Stand._parts.clear()
	Cave._shapes.clear()

# In one go, as tile.gd makes it by itself.
func whole(key: Vector2i) -> Array:
	forget(key)
	stream.place(key,load(Map.scene_path(key)))
	var tile: Node3D = stream.shown[key]
	await dug(tile)
	var out := account(tile,key)
	stream.shown.erase(key)
	tile.free()
	return out

func begin(key: Vector2i) -> Maker:
	forget(key)
	if stream.apart:
		ResourceLoader.load_threaded_request(Map.scene_path(key))
	return Maker.new(stream,key,Map.scene_path(key))

func finished(maker: Maker) -> Array:
	await dug(maker.tile)
	var out := account(maker.tile,maker.key)
	maker.tile.free()
	return out

func dug(tile: Node3D):
	var ground = tile.get_node_or_null("Ground")
	while ground and ground.is_processing():
		await process_frame

func account(tile: Node3D,key: Vector2i) -> Array:
	rock = []
	var nodes := told(tile)
	return [nodes,chunk(key),rock]

# Every node of it, what it is, where it is and what it draws.
func told(node: Node,out:=PackedStringArray(),depth:=0) -> PackedStringArray:
	var line := "%d %s %s" % [depth,node.get_class(),"" if String(node.name).begins_with("@") else String(node.name).rstrip("0123456789") if String(node.name).begins_with("_") else String(node.name)]
	if node is Node3D:
		line += " %s %s" % [node.transform,node.visible]
	if node is GeometryInstance3D:
		line += " %.1f %.1f %d %.1f %s" % [node.visibility_range_begin,node.visibility_range_end,node.cast_shadow,node.extra_cull_margin,look(node.material_override)]
	if node is MeshInstance3D and node.name in ["_Hill","_Room"]:
		# Rock is laid on the ground, in the tile's own metres or in the world's.
		if node.mesh:
			rock.append(node.mesh.surface_get_arrays(0))
	elif node is MeshInstance3D:
		line += " "+shape(node.mesh)
	if node is MultiMeshInstance3D:
		line += " %d %s %s" % [node.multimesh.instance_count,node.multimesh.buffer.to_byte_array().hex_encode().md5_text(),shape(node.multimesh.mesh)]
	out.append(line)
	for child in node.get_children():
		told(child,out,depth+1)
	return out

func shape(mesh: Mesh) -> String:
	if mesh==null:
		return "none"
	var id := mesh.get_instance_id()
	if not seen_meshes.has(id):
		var text := ""
		for i in mesh.get_surface_count():
			text += str(hash(mesh.surface_get_arrays(i)))+look(mesh.surface_get_material(i))+" "
		# Kept, or another may be given its number.
		seen_meshes[id] = [mesh,text]
	return seen_meshes[id][1]

func look(mat: Material) -> String:
	if not mat is ShaderMaterial:
		return str(mat!=null)
	var text: String = mat.shader.resource_path
	for name_ in ["kinds","lanes"]:
		var picture = mat.get_shader_parameter(name_)
		if picture is Texture2D:
			text += " "+picture.get_image().get_data().hex_encode().md5_text()
	return text

func chunk(key: Vector2i) -> Array:
	var t = map.tiles[key]
	return [t.kinds,t.open,t.posts,t.segments,t.loose,t.loose_props,t.shore_circles,t.buildings.size()]

func matches(got: Array,wanted: Array,what: String):
	var at := -1
	for i in maxi(got[0].size(),wanted[0].size()):
		if i>=got[0].size() or i>=wanted[0].size() or got[0][i]!=wanted[0][i]:
			at = i
			break
	check(at<0,"%s: the same to look at (%s, not %s)" % [what,got[0][at] if at>=0 and at<got[0].size() else "",wanted[0][at] if at>=0 and at<wanted[0].size() else ""])
	check(got[1]==wanted[1],what+": the same to walk on")
	check(got[2].size()==wanted[2].size(),what+": as many hills")
	for i in got[2].size():
		check(got[2][i][Mesh.ARRAY_COLOR]==wanted[2][i][Mesh.ARRAY_COLOR] and got[2][i][Mesh.ARRAY_VERTEX].size()==wanted[2][i][Mesh.ARRAY_VERTEX].size(),what+": the same rock")
		var off := 0.0
		for v in mini(got[2][i][Mesh.ARRAY_VERTEX].size(),wanted[2][i][Mesh.ARRAY_VERTEX].size()):
			off = maxf(off,got[2][i][Mesh.ARRAY_VERTEX][v].distance_to(wanted[2][i][Mesh.ARRAY_VERTEX][v]))
		check(off<.001,"%s: to the millimetre (%.5f)" % [what,off])

# ------------------------------------------------------------ the same thing

func same(name_: String,key: Vector2i):
	var wanted := await whole(key)
	var maker := begin(key)
	var turns := 0
	var hidden := true
	while not maker.work(Time.get_ticks_usec()+Stream.SPARE):
		turns += 1
		if maker.tile and maker.tile.is_inside_tree() and maker.tile.visible:
			hidden = false
		await process_frame
	check(hidden,name_+": out of sight until it is whole")
	check(maker.tile.visible and maker.tile.waiting.is_empty(),name_+": and then in sight")
	var pieces: int = maker.tile.get_node("Props").get_child_count() if maker.tile.has_node("Props") else 0
	matches(await finished(maker),wanted,name_)
	print("%s %s: %d nodes, %d pieces, %d frames" % [name_,key,wanted[0].size(),pieces,turns])

# Hurried after every step, and given up after every step.
func interrupted(key: Vector2i):
	var wanted := await whole(key)
	var steps := 1
	while steps<400:
		var maker := begin(key)
		if stopped(maker,steps):
			await finished(maker)
			break
		maker.hurry()
		matches(await finished(maker),wanted,"%s hurried at step %d" % [key,steps])
		await process_frame
		var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		maker = begin(key)
		stopped(maker,steps)
		maker.drop()
		await process_frame
		await process_frame
		check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==before and stream.get_child_count()==0,"%s given up at step %d: nothing is left of it" % [key,steps])
		steps += 1 if steps<14 else 23
	check(steps>14,"it takes a good many steps (%d)" % steps)

# So many steps into it. True if that was the end of it.
func stopped(maker: Maker,steps: int) -> bool:
	for i in steps:
		var was := far_on(maker)
		while far_on(maker)==was:
			if maker.work(0):
				return true
			OS.delay_usec(300)
	return false

func far_on(maker: Maker) -> Array:
	return [maker._todo.size(),maker._wanted.size(),maker.tile.waiting.size() if maker.tile else 0,Stand._parts.size(),maker._task]

# A neighbour read meanwhile changes what blocks along the edge between them.
func company(key: Vector2i):
	var beside := key+Vector2i.RIGHT
	forget(key)
	map.ensure_chunk(beside)
	map.ensure_chunk(key)
	var wanted := chunk(key)
	var maker := begin(key)
	map.ensure_chunk(beside)
	maker.hurry()
	check(chunk(key)==wanted,"a neighbour that came meanwhile is reckoned with")
	maker.tile.free()
	# And if somebody walked there first, theirs is the one that counts.
	maker = begin(key)
	var theirs = map.ensure_chunk(key)
	maker.hurry()
	check(map.tiles[key]==theirs,"the ground that was read first is the ground there is")
	maker.tile.free()
	await process_frame

func broken():
	var folder := "user://baked/"
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder+"3_4.json",FileAccess.WRITE)
	file.store_string("{\"ground\": [")
	file.close()
	var said: Array[String] = []
	check(Map.read_chunk(folder,Vector2i(3,4),said)==null and said.size()==1 and "3_4.json could not be read" in said[0],"a damaged file is told of (%s)" % [said])
	said.clear()
	check(Map.read_chunk(folder,Vector2i(5,5),said)==null and said.is_empty(),"one that is not there is not")

# ------------------------------------------------------------ on a walk

func on_the_way():
	forget(Vector2i.ZERO)
	var calls := [0]
	var told_of := func(): calls[0] += 1
	stream.coverage_changed.connect(told_of)
	var from := Map.origin(PLACES.town)+Vector2(96,96)
	var to := from+Vector2(700,0)
	fake.motion.point = from
	stream.update(from)
	var p := from
	var most := 0
	var halves := 0
	var late := 0
	var frame := 0
	while p.distance_to(to)>.1:
		p = p.move_toward(to,.4)       # 24 m a second, four times a run
		fake.motion.point = p
		var before: int = calls[0]
		var loads: int = stream.loads
		var keys: Array = stream.shown.keys()
		stream.update(p,frame%15!=0)
		frame += 1
		most = maxi(most,stream.loads-loads)
		if (stream.shown.keys()!=keys)!=(calls[0]>before):
			late += 1
		for tile in stream.get_children():
			if tile.is_queued_for_deletion():
				continue
			var counted: bool = stream.shown.values().has(tile)
			if counted!=tile.visible:
				halves += 1
		for key in map.tile_keys:
			if Stream.reach(p,key)<Stream.MUST and not stream.shown.has(key):
				late += 1
		await process_frame
	check(halves==0,"what is not whole is never seen (%d)" % halves)
	check(late==0,"every tile is there in time, and whoever draws round it is told (%d)" % late)
	check(most<=1,"no two in one frame (%d)" % most)
	# Away at once, with one half made.
	var far := Vector2(-4000,-4000)
	fake.motion.point = far
	stream.update(far)
	check(stream.shown.is_empty() and stream.maker==null,"nothing is made for somebody who has gone")
	await process_frame
	await process_frame
	check(stream.get_child_count()==0,"nor stays")
	stream.coverage_changed.disconnect(told_of)
	# Somebody else (the picture tools) puts down the very tile that is half made.
	fake.motion.point = from
	stream.update(from)
	while stream.maker==null or stream.maker.tile==null:
		stream.update(from)
		await process_frame
	var key: Vector2i = stream.maker.key
	stream.place(key,load(Map.scene_path(key)))
	check(stream.maker==null and stream.shown.has(key) and stream.shown[key].visible,"put down by another hand, it is finished")
	check(stream.get_child_count()==stream.shown.size(),"and is there once")
	fake.motion.point = far
	stream.update(far)
	await process_frame
	# Leaving the game with one half made.
	fake.motion.point = from
	stream.update(from)
	while stream.maker==null or stream.maker.tile==null:
		stream.update(from)
		await process_frame
	stream.queue_free()
	await process_frame
	await process_frame
	open()

# Down in the hive the far side of a doorway is begun on before it must be there.
func doorway():
	for seam in map.seams:
		if seam.shift==Vector2.ZERO or Ground.under(seam.at):
			continue
		var way: Vector2 = seam.at+Vector2(0,-Stream.SOON+4)
		var beyond := Map.key_at(seam.at+seam.shift)
		var at_once: int = stream.loads
		fake.motion.point = way
		stream.update(way)
		check(not stream.shown.has(beyond),"%s: not all at once" % seam.name)
		var p := way
		while p.distance_to(seam.at)>Stream.SEAM+1:
			p = p.move_toward(seam.at,.1)
			fake.motion.point = p
			stream.update(p)
			await process_frame
		check(stream.shown.has(beyond),"%s: there before it must be" % seam.name)
		break

# The strips that meet the distant land, against the plain reckoning.
func edges(key: Vector2i):
	var tile = map.ensure_chunk(key)
	var area := Ground.relief_extent()
	var rims := Vista.rims(tile.posts,key,area)
	check(rims.size()==4,"four sides")
	var corner := Map.origin(key)
	for side in rims:
		check(rims[side][0].size()==2*Ground.POSTS and rims[side][1].size()==2*Ground.POSTS,"two places for each post")
		for i in Ground.POSTS:
			var low: Vector3 = rims[side][0][2*i]
			var high: Vector3 = rims[side][0][2*i+1]
			var h := Ground.height(tile.posts,low.x-corner.x,-low.z-corner.y)
			if low.y>high.y or not is_equal_approx(minf(absf(h-low.y),absf(h-high.y)),0.0):
				check(false,"a strip touches the ground (%s %d)" % [side,i])
				return
