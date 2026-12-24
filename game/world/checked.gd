extends RefCounted

# Whether anything has changed since the world was last found in order (0.64).
#
# Every start used to read all the workshop tiles and data files again and look
# for mistakes in them: most of the wait, and nearly always for nothing. Now a
# start that finds none writes down what the files were. While they are still
# the same, the next one goes straight on. The smallest change to any of them,
# or another version of the engine, and everything is looked at as before.
#
# Only what was found in order is written down, so a mistake is told of at
# every start until it is mended. A server always looks (boot.gd).

# Read whole, because a mistake in one is what is looked for. Of pictures,
# models and sounds the time they were last changed will do.
const READ := ["gd","tscn","json","cfg","gdshader","gdc","remap"]
const WHOLE := ["res://world/","res://props/","res://data/"]

# Beside what Godot imported, so that both go together. An exported game has
# no such place.
static func place() -> String:
	return "res://.godot/world-checked.txt" if FileAccess.file_exists("res://project.godot") else "user://world-checked.txt"

# What the files are, on any thread.
static func mark(whole_of:="res://") -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((JSON.stringify(Engine.get_version_info())+str(ProjectSettings.get_setting("application/config/version"))).to_utf8_buffer())
	var files: Array[String] = []
	under(whole_of,files)
	files.sort()
	for file in files:
		var whole: bool = file.get_extension() in READ or WHOLE.any(func(folder): return file.begins_with(folder))
		hashing.update((file+" "+(FileAccess.get_md5(file) if whole else str(FileAccess.get_modified_time(file)))).to_utf8_buffer())
	return hashing.finish().hex_encode()

static func under(folder: String,files: Array[String]):
	for dir in DirAccess.get_directories_at(folder):
		if not dir.begins_with("."):
			under(folder+dir+"/",files)
	for file in DirAccess.get_files_at(folder):
		files.append(folder+file)

static func same(as_marked: String) -> bool:
	return as_marked!="" and FileAccess.get_file_as_string(place()).strip_edges()==as_marked if FileAccess.file_exists(place()) else false

static func keep(as_marked: String):
	var file := FileAccess.open(place()+".new",FileAccess.WRITE)
	if not file:
		return
	file.store_string(as_marked)
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(place()+".new"),ProjectSettings.globalize_path(place()))
