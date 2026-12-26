extends RefCounted
# Files read on another thread, for whoever can wait for them: ask(path), then is_read(path)
# once a frame, then take(path), as often as it was asked for.
#
# This stands between the game and Godot's ResourceLoader because of Metal, which Macs draw
# by. There Godot gets ready how a material is drawn on background threads, and only so
# many may do such work at once (project.godot: low_priority_thread_ratio). Reading files
# is work of the same sort. When the last material of a kind is thrown away, Godot shuts
# the list of kinds and waits for that kind to be ready. If every thread allowed is reading
# a file, and wants the list, nothing ever moves again: the game stands still for good
# (BaseMaterial3D::~BaseMaterial3D, 4.7.2). So on a Mac only a few files are read
# at once, and there is always a thread left for the rest.

const Tone = preload("res://tone.gd")
const FEW := 2                       # as many as Godot itself allowed on a Mac with eight cores

static var _files := {}              # path: {"owed":how often, "state":one of these, "got":what was in it}
enum {WAITS,READS,DONE}
static var _waiting := []            # in the order they were asked for
static var _reading := []
static var _frame := -1

static func most() -> int:
	return FEW if Tone.sums() else 1000

static func ask(path: String) -> Error:
	if not _files.has(path):
		if not ResourceLoader.exists(path):
			return ERR_FILE_NOT_FOUND
		_files[path] = {"owed":0,"state":WAITS,"got":null}
		_waiting.append(path)
	_files[path].owed += 1
	_begin()
	return OK

static func is_read(path: String) -> bool:
	_look()
	return not _files.has(path) or _files[path].state==DONE

# What is in it, null if it cannot be read. Waits for it, if it has to.
static func take(path: String) -> Resource:
	if not _files.has(path):
		return load(path)
	var file: Dictionary = _files[path]
	if file.state==WAITS:
		_waiting.erase(path)
		file.got = load(path)
	elif file.state==READS:
		_finish(path)
	file.state = DONE
	file.owed -= 1
	if file.owed<=0:
		_files.erase(path)
	_begin()
	return file.got

# Once a frame is enough, and Godot waits for a file it is asked about twice in one.
static func _look():
	if _frame==Engine.get_process_frames():
		return
	_frame = Engine.get_process_frames()
	for path in _reading.duplicate():
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_finish(path)
	_begin()

static func _finish(path: String):
	_reading.erase(path)
	_files[path].got = ResourceLoader.load_threaded_get(path)
	_files[path].state = DONE

static func _begin():
	while _waiting and _reading.size()<most():
		var path: String = _waiting.pop_front()
		if ResourceLoader.load_threaded_request(path)==OK:
			_files[path].state = READS
			_reading.append(path)
		else:
			_files[path].state = DONE

# Before the game closes. Godot's background threads stop only when nothing is waiting for
# them, and one that looks while something is may go to sleep and never tell (4.7.2). What
# is asked for last is done last, so when this has been done nothing waits.
static func close():
	for path in _files.keys():
		while _files.has(path):
			take(path)
	if Tone.sums():
		WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func(): pass,false,"last"))
