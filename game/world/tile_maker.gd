extends RefCounted

# Makes one tile of the world ready while the game goes on (0.63). What is only
# reckoning is done on another processor core: reading the ground, what blocks,
# the shape of the land and the water, where every tree and sheaf goes, the
# inside of a cave. Putting things in the world is the main thread's to do, so
# that is spread over frames. The tile stays out of sight until it is whole.
#
# stream.gd keeps one of these at a time, and hurries it if the traveller gets
# there first. What comes out is what tile.gd makes by itself in one go
# (tests/tiles.gd holds the two against each other).
#
# Without a screen all of it is done on the main thread, in the same order
# (stream.gd, apart).

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Harvest = preload("res://world/harvest.gd")
const Stand = preload("res://world/pieces/stand.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Vista = preload("res://vista.gd")

enum { WAIT, MORE, DONE }       # what a step says of itself

var stream: Node3D
var map
var key: Vector2i
var path: String
var tile: Node3D                # the scene, once it is unpacked
var failed := false
var hurried := false
var _todo: Array[Callable] = []
var _task := -1
var _job := {}                  # what the other core reads and writes: nobody else touches it meanwhile
var _wanted: Array[String] = [] # models being loaded for it
var _held := []                 # and those that are, so that they stay
var _stands := []
var _caves := []

func _init(stream_: Node3D,key_: Vector2i,path_: String):
	stream = stream_
	map = stream.map
	key = key_
	path = path_
	_job = {"key":key,"folder":map.folder,"tile":map.tiles.get(key),"around":map.about(key),
		"rims":stream.coast.vista.extent() if stream.coast.get("vista") else Rect2(),
		"fields":Harvest.fields(key),"drawn":DisplayServer.get_name()!="headless"}
	send(survey)
	_todo = [take_in,unpack,fetch,learn,plan,stand,lay,dress,finish]

# Goes on with it until the clock says so (microseconds, as Time.get_ticks_usec).
# True once it is all there, or cannot be.
func work(until: int) -> bool:
	while _todo:
		var said: int = _todo[0].call()
		if said==WAIT:
			return false
		if said==DONE and _todo:
			_todo.pop_front()
		if Time.get_ticks_usec()>=until:
			break
	return _todo.is_empty()

# The rest of it at once.
func hurry():
	hurried = true
	while _todo:
		if _todo[0].call()==DONE and _todo:
			_todo.pop_front()

# It is not wanted after all.
func drop():
	settle()
	_todo.clear()
	if stream.apart:
		for model in _wanted:
			ResourceLoader.load_threaded_get(model)
	_wanted.clear()
	if tile:
		for piece in tile.waiting:
			piece.free()
		tile.waiting.clear()
		if tile.is_inside_tree():
			tile.queue_free()
		else:
			tile.free()
		tile = null

# ------------------------------------------------------------ on another core

# True puts it with the work that any thread may take. The other sort shares a
# third of them with everything the engine loads, and would wait its turn.
func send(what: Callable):
	if not stream.apart:
		what.call(_job)
		return
	_task = WorkerThreadPool.add_task(what.bind(_job),true,"tile")

# Whether the other core is through. In a hurry, waits until it is.
func settled() -> bool:
	if _task<0:
		return true
	if not hurried and not WorkerThreadPool.is_task_completed(_task):
		return false
	settle()
	return true

func settle():
	if _task>=0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

# The ground, from the file it was baked to. If that cannot be read nothing
# comes of it, and the main thread finds out for itself and says so.
static func survey(job: Dictionary):
	var said: Array[String] = []
	var tile: Map.Tile = job.tile
	if tile==null:
		tile = Map.read_chunk(job.folder,job.key,said)
		if tile==null:
			return
		Map.collide(tile,job.around)
		job.tile = tile
	if Ground.deep(job.key):
		return
	if job.rims.size.x>0:
		job.edges = Vista.rims(tile.posts,job.key,job.rims)
	job.land = Ground.survey(tile.posts,tile.kinds,job.key)
	if job.fields:
		job.beds = Harvest.sow(job.key,tile.posts,tile.kinds)

# Where every tree goes, and the rock of the caves.
static func set_out(job: Dictionary):
	for wood in job.woods:
		wood.laid = Stand.lay(wood.kinds,wood.things,wood.shapes)
	for rock in job.rocks:
		rock.cut = Cave.quarry(rock)

# ------------------------------------------------------------ on this one, in order

func take_in() -> int:
	if not settled():
		return WAIT
	if _job.tile:
		_job.tile = map.adopt(_job.tile,_job.around)
		if _job.has("edges"):
			_job.tile.rims = _job.edges
	else:
		_job.tile = map.ensure_chunk(key)
	return DONE

func unpack() -> int:
	if stream.apart and not hurried and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return WAIT
	var scene = ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) and stream.apart else load(path)
	if not scene is PackedScene:
		push_error("Could not load workshop tile "+path)
		failed = true
		_todo.clear()
		return DONE
	tile = scene.instantiate()
	tile.made = true
	var props := tile.get_node_or_null("Props")
	if props:
		tile.waiting.assign(props.get_children())
		for piece in tile.waiting:
			props.remove_child(piece)
	for piece in tile.waiting:
		if piece is Stand:
			_stands.append(piece)
		elif piece is Cave:
			_caves.append(piece)
		if piece.has_method("wants"):
			for model in piece.wants():
				if not model in _wanted:
					_wanted.append(model)
					if stream.apart:
						ResourceLoader.load_threaded_request(model)
	return DONE

# The models it needs that nobody has seen yet.
func fetch() -> int:
	if _wanted.is_empty():
		return DONE
	var model: String = _wanted[0]
	if stream.apart and not hurried and ResourceLoader.load_threaded_get_status(model)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return WAIT
	_held.append(ResourceLoader.load_threaded_get(model) if stream.apart else load(model))
	_wanted.pop_front()
	return MORE

# What each kind of tree is made of, one kind at a time.
func learn() -> int:
	if _job.drawn:
		for wood in _stands:
			for kind in wood.kinds:
				if not Stand._parts.has(kind):
					Stand.parts(kind,stream)
					return MORE
	return DONE

func plan() -> int:
	if not _job.has("woods"):
		_job.woods = []
		_job.rocks = []
		if _job.drawn:
			for wood in _stands:
				_job.woods.append({"kinds":wood.kinds,"things":wood.things,"shapes":Stand.shapes(wood.kinds)})
			if _job.tile:
				for cave in _caves:
					var order: Dictionary = cave.order(tile,_job.tile.posts)
					if order:
						_job.rocks.append(order)
		if _job.woods.is_empty() and _job.rocks.is_empty():
			return DONE
		send(set_out)
	if not settled():
		return WAIT
	for i in _job.woods.size():
		_stands[i].laid = _job.woods[i].laid
	for rock in _job.rocks:
		rock.cave.cut = rock.cut
	return DONE

# The tile itself, bare and unseen.
func stand() -> int:
	tile.visible = false
	stream.put(tile,key)
	return DONE

func lay() -> int:
	if _job.has("land"):
		tile.lay(_job.tile,_job.land,_job.get("beds",[]))
	return DONE

# Everything that stands on it, one by one. The caves first: what grows on their
# walls looks for them. They go back to their own place among the others.
func dress() -> int:
	if tile.waiting.is_empty():
		return DONE
	var props := tile.get_node("Props")
	var piece: Node = tile.waiting[0]
	var among := -1
	if _caves:
		piece = _caves.pop_front()
		among = tile.waiting.find(piece)
	tile.waiting.erase(piece)
	piece.owner = null
	props.add_child(piece)
	piece.owner = tile
	if among>=0:
		_places.append([piece,among])
	return MORE

var _places := []

func finish() -> int:
	if _places:
		var props := tile.get_node("Props")
		for place in _places:
			props.move_child(place[0],place[1])
	if _job.tile and Ground.deep(key):
		tile.dig()
	tile.visible = true
	return DONE
