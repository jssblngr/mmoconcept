extends RefCounted

# Makes the disk finish writing. An operating system says a file is written while
# it still only remembers it, for half a minute or so. A power cut in that time
# leaves the file blank, however carefully it was put in place. Godot has no way to
# ask for more, so a small shell stands by and asks for us, whenever it is told to:
# `sync`, for the disk the world's data is on.
#
# It is started once, before anything else, and not anew each time: starting a
# program copies the tables of all the memory a server has. It ends by itself when
# the server is gone. Not on Windows, which has no such command: there everything
# is as it was.
#
# Whoever asks waits, a millisecond on an idle disk and up to seconds on a busy
# one, so never the world's thread (server/scribe.gd).
const ASK := "trap '' INT HUP TERM; while read -r go; do if sync -f \"$0\" 2>/dev/null || sync; then echo done; else echo failed; fi; done"

var _pipe: FileAccess
var pid := 0

# Whether the disk can be asked at all.
func start(directory: String) -> bool:
	if OS.get_name()=="Windows":
		return false
	var made := OS.execute_with_pipe("sh",["-c",ASK,ProjectSettings.globalize_path(directory)])
	if made.is_empty():
		return false
	_pipe = made.stdio
	pid = made.pid
	return settle()

# When this returns true, everything written before it was called is on the disk.
func settle() -> bool:
	if not _pipe or not OS.is_process_running(pid):
		_pipe = null
		return false
	_pipe.store_line("go")
	_pipe.flush()
	return _pipe.get_line()=="done"

func close():
	if _pipe:
		_pipe.close()
	_pipe = null
