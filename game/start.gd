extends Node

# The first thing that runs (0.115). Lays what has been fetched since over the game as
# it was installed, and goes on to boot.gd. A newer version is a small pack in the
# player's own folder (client/updates.gd fetches it). What was installed never changes.
#
# Nothing of the game may be loaded before that, so nothing is preloaded here.
#
# It is always the INSTALLED start.gd that runs, never a newer one. So leave it alone if
# you can: a release in which this file, start.tscn or project.godot differ can't be
# fetched as an update, and everybody downloads the whole game again
# (tools/packaging/update.py sees to that).

const PLACE := "user://updates/"
const NOW := PLACE+"now.json"          # which packs to lay, in order
const TRYING := PLACE+"trying.txt"     # how often that has been begun without getting to the gate
const TRIES := 3                       # after so many, the game starts as it was installed

func _ready():
	if allowed():
		if not lay():
			again(get_tree())
			return
	get_tree().change_scene_to_file.call_deferred("res://boot.tscn")

# Only the game somebody has downloaded to play. A server is its host's to update, and
# a source checkout is Git's.
static func allowed() -> bool:
	var args := OS.get_cmdline_user_args()
	return not (OS.has_feature("server_package") or OS.has_feature("mobile") or OS.has_feature("web")
		or "server" in args or "admin" in args or FileAccess.file_exists("res://project.godot"))

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version",""))

# As it was installed, whatever has been laid over it since.
static func installed() -> String:
	return Engine.get_meta("installed",version())

# False if it stopped half way. Then it has to start over, without them.
static func lay() -> bool:
	Engine.set_meta("installed",version())
	var packs := chosen()
	if packs.is_empty():
		return true
	var to: String = packs[-1].version
	var tried := tries(to)
	if tried>=TRIES:
		return true
	note(to,tried+1)
	for pack in packs:
		if not ProjectSettings.load_resource_pack(PLACE+pack.version+".pck",true):
			note(to,TRIES)
			return false
	ProjectSettings.set_setting("application/config/version",to)
	return true

# The packs to lay, each beginning where the one before it ends. None at all if they
# don't lead from what is installed to where they should, or one of them isn't whole.
static func chosen() -> Array:
	var now = read(NOW)
	var packs := []
	var at := installed()
	if not now is Dictionary or not now.get("packs") is Array:
		return packs
	for pack in now.packs:
		if not pack is Dictionary or not pack.get("version") is String or not proper(pack.version) or not here(pack):
			return []
		if pack.get("from")==at:
			at = pack.version
			packs.append(pack)
	return packs if at==now.get("version") else []

static func here(pack: Dictionary) -> bool:
	var file := FileAccess.open(PLACE+pack.version+".pck",FileAccess.READ)
	return file!=null and file.get_length()==int(pack.get("size",-1))

# Three numbers and nothing else, since it becomes part of a file's name and address.
static func proper(text: String) -> bool:
	return RegEx.create_from_string("^\\d{1,4}\\.\\d{1,4}\\.\\d{1,4}\\z").search(text)!=null

static func read(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null

static func tries(to: String) -> int:
	var words := FileAccess.get_file_as_string(TRYING).split(" ") if FileAccess.file_exists(TRYING) else PackedStringArray()
	return int(words[1]) if words.size()==2 and words[0]==to else 0

static func note(to: String,times: int):
	var file := FileAccess.open(TRYING,FileAccess.WRITE)
	if file:
		file.store_string("%s %d" % [to,times])

# Closes the game and opens it again, as it was opened.
static func again(tree: SceneTree):
	var args := OS.get_cmdline_args()
	if DisplayServer.get_name()=="headless" and not "--headless" in args:
		args.append("--headless")     # Godot keeps that one to itself
	if OS.get_cmdline_user_args():
		args.append("--")
		args.append_array(OS.get_cmdline_user_args())
	OS.set_restart_on_exit(true,args)
	tree.quit()
