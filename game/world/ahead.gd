extends RefCounted

# Client only. Lays out the ground for walking before anybody gets there: the nine
# tiles round the traveller, as the server does round every traveller (world.gd
# wake_chunks). motion.gd never misses what reaches over from the next tile, whether
# this has been there or not. But what isn't laid out by then is read and sorted in
# the middle of a step, and that can take as long as a whole frame.
#
# Reading a tile, working out what blocks on it and sorting that by cell is done on
# another processor core, one tile at a time, the nearest first. Taking it in is the
# main thread's to do, and next to nothing. What a tile blocks along its edges goes by
# which others are there, so this and tile_maker.gd never read at the same time.
#
# Without a screen all of it is done on the main thread (stream.gd, apart).

const Map = preload("res://world/map.gd")

var stream: Node3D
var _task := -1
var _job := {}          # what the other core reads and writes: nobody else touches it meanwhile
var _lost := {}         # tiles that can't be read, so that they are only tried once

func _init(stream_: Node3D):
	stream = stream_

func busy() -> bool:
	return _task>=0

# Once a frame.
func look(p: Vector2):
	if busy():
		if WorkerThreadPool.is_task_completed(_task):
			settle()
			take_in()
		return
	# Aboard ship the traveller walks on a map of its own (voyage/plan.gd).
	if stream.coast.motion.map!=stream.map or (stream.maker and stream.maker.reads()):
		return
	var key = wanting(p)
	if key!=null:
		send(key,stream.map.tiles.get(key))

# The nearest that is not laid out yet, or null.
func wanting(p: Vector2) -> Variant:
	var map = stream.map
	var found = null
	var near := INF
	for there: Vector2 in stream.round_about(p):
		var middle: Vector2i = map.key_at(there)
		for y in [-1,0,1]:
			for x in [-1,0,1]:
				var key := middle+Vector2i(x,y)
				if stream.coast.motion.indexed_chunks.has(key) or _lost.has(key) or not map.has_chunk(key):
					continue
				var d: float = stream.reach(there,key)
				if d<near:
					near = d
					found = key
	return found

func send(key: Vector2i,tile: Map.Tile,fresh:=false):
	_job = {"key":key,"folder":stream.map.folder,"tile":tile,"fresh":fresh or tile==null,"around":stream.map.about(key)}
	if stream.apart:
		_task = WorkerThreadPool.add_task(survey.bind(_job),true,"ahead")
	else:
		survey(_job)
		take_in()

static func survey(job: Dictionary):
	if job.tile==null:
		job.tile = Map.read_chunk(job.folder,job.key,[] as Array[String])
		if job.tile==null:
			return
	if job.fresh:
		Map.collide(job.tile,job.around)
	job.cells = Map.by_cell(job.tile)

func take_in():
	var job := _job
	_job = {}
	var map = stream.map
	if job.tile==null:
		_lost[job.key] = true     # whoever goes there finds out, and says so (map.gd)
		return
	if job.fresh:
		if map.tiles.has(job.key):
			return                # somebody was quicker. It is looked at again in a moment
		if map.about(job.key)!=job.around:
			send(job.key,job.tile,true)    # others have come meanwhile
			return
		map.adopt(job.tile,job.around)
	if job.tile.cells.is_empty():
		job.tile.cells = job.cells
	if stream.coast.motion.map==map:
		stream.coast.motion.index_chunk(job.key)

# Wait for it, so that quitting does not leave it half done.
func settle():
	if busy():
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
