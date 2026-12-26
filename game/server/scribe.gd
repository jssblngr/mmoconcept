extends RefCounted

# Puts travellers on disk, on a thread of its own (server/host.gd). Nine tenths of
# a save is waiting for the disk, and the world used to wait with it.
#
# The world hands over a traveller's whole record as it stands, so what is
# written is always one moment and never half of two. Of each traveller only the
# newest waits, so a slow disk means fewer saves and never a longer and longer
# queue. Whoever reads a file, or writes one directly, has it settled first
# (archive.gd): nobody ever reads something older than what was handed over.
#
# Every few seconds it has the disk finish what it was given (server/disk.gd).
const Archive = preload("res://archive.gd")

var lock := Mutex.new()
var bell := Semaphore.new()
var thread := Thread.new()
var waiting := {}            # path -> [the record as bytes, its archive, whose it is]
var busy := ""               # the path being written just now,
var _doing := []             # and what of
var closing := false
var troubled := false        # whether a save has failed since anybody asked
var _failed := []
var disk                     # asks the disk to finish (server/disk.gd), if it can be asked
var _asked := 0              # ms, when it last was
var written := 0
var usec := 0

const EVERY := 5000          # ms: about as much play as a power cut can cost, and never a traveller

func start(with_disk=null):
	disk = with_disk
	Archive.minding = disk!=null
	thread.start(work,Thread.PRIORITY_LOW)

# Now and then, so that the last thing written does not wait for the next.
func nudge():
	if disk and Archive.anything_unsure():
		bell.post()

# Between two saves. Those that come meanwhile wait, only the newest of each.
func confirm(now:=false):
	if not disk or not Archive.anything_unsure() or not now and not Archive.hurry and Time.get_ticks_msec()-_asked<EVERY:
		return
	var up_to: int = Archive.written_so_far()
	if disk.settle():
		Archive.sure(up_to)
	else:
		# Nobody to ask any more. As it was before there was: the copy before the last.
		disk = null
		Archive.minding = false
		Archive.sure(up_to)
		push_error("The disk can no longer be asked to finish writing. A power cut may cost the newest saves.")
	_asked = Time.get_ticks_msec()

func put(path: String,who: String,record: Dictionary,archive):
	var bytes := var_to_bytes(record)
	lock.lock()
	var known := waiting.has(path)
	waiting[path] = [bytes,archive,who]
	lock.unlock()
	if not known:
		bell.post()

func work():
	while true:
		bell.wait()
		lock.lock()
		if waiting.is_empty():
			var over := closing
			lock.unlock()
			if over:
				return
			confirm()
			continue
		var path := ""
		for first in waiting:
			path = first
			break
		var job: Array = waiting[path]
		waiting.erase(path)
		busy = path
		_doing = job
		lock.unlock()
		write(path,job)
		lock.lock()
		busy = ""
		_doing = []
		lock.unlock()
		confirm()

# Everything handed over that is not in its file yet: path as the disk knows it ->
# record. Only by whoever holds the lock (server/bundle.gd).
func unwritten() -> Dictionary:
	var out := {}
	if busy:
		out[ProjectSettings.globalize_path(busy)] = _doing[0]
	for path in waiting:
		out[ProjectSettings.globalize_path(path)] = waiting[path][0]
	return out

func write(path: String,job: Array):
	var began := Time.get_ticks_usec()
	var ok: bool = job[1].put(path,bytes_to_var(job[0]))
	lock.lock()
	written += 1
	usec += Time.get_ticks_usec()-began
	if not ok:
		_failed.append(job[2])
		troubled = true
	lock.unlock()

# Not before this file is as it was last handed over. Any thread but its own.
func settle(path: String):
	while true:
		lock.lock()
		if busy==path:
			lock.unlock()
			OS.delay_usec(100)
			continue
		var job = waiting.get(path)
		waiting.erase(path)
		lock.unlock()
		if job:
			write(path,job)
		return

func flush():
	lock.lock()
	var paths := waiting.keys()
	if busy:
		paths.append(busy)
	lock.unlock()
	for path in paths:
		settle(path)

# Whose save has failed since this was last asked.
func failures() -> Array:
	lock.lock()
	var out := _failed
	_failed = []
	troubled = false
	lock.unlock()
	return out

func backlog() -> int:
	lock.lock()
	var out := waiting.size()
	lock.unlock()
	return out

# Everything handed over is on disk when this returns. Or thrown away, when
# somebody else has taken the world over (vault.gd owns_lock).
func close(keep:=true):
	if not thread.is_started():
		return
	if keep:
		flush()
	else:
		lock.lock()
		waiting.clear()
		lock.unlock()
	closing = true
	bell.post()
	thread.wait_to_finish()
	if keep:
		confirm(true)
	if disk:
		disk.close()
		disk = null
	Archive.minding = false
