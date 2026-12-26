# The native part of a big battle (native/src/lib.rs), for servers that have it.
#
# It does sums the scripts can do as well, some thirty times faster: who is in whose way,
# and who is near whom. Without it everything happens just the same and more slowly, so
# solo play, players' own games and a server run from source need nothing from here.
extends RefCounted

# What lib.rs has to say it is. Raise both whenever they have to change together.
const EDITION := 1
const FILE := "melee.gdextension"

# Beside a packaged server, or where tools/native.sh puts it.
static func places() -> Array:
	if not OS.has_feature("editor"):
		return [OS.get_executable_path().get_base_dir().path_join("native").path_join(FILE)]
	return [ProjectSettings.globalize_path("res://").path_join("../native/built").simplify_path().path_join(FILE)]

# A fresh one, or null and why not. Nothing is said when nobody has built it.
static func find() -> Array:
	if not ClassDB.class_exists("Melee"):
		var path := ""
		for p in places():
			if FileAccess.file_exists(p):
				path = p
		if not path:
			return [null,""]
		var file := library(path)
		if not file:
			return [null,"The native part has nothing for this kind of computer."]
		# Half a file, from a copy that was broken off, would take the server down with it.
		if FileAccess.get_file_as_string(file+".sha256").get_slice(" ",0).strip_edges()!=FileAccess.get_sha256(file):
			return [null,"The native part is damaged, or its .sha256 file is missing."]
		if GDExtensionManager.load_extension(path)!=GDExtensionManager.LOAD_STATUS_OK or not ClassDB.class_exists("Melee"):
			return [null,"The native part can’t be loaded."]
	var melee = ClassDB.instantiate("Melee")
	if melee==null or not melee.has_method("edition") or melee.edition()!=EDITION:
		return [null,"The native part is from another version of the game."]
	return [melee,""]

# The file for this computer, if it is there: Godot complains loudly about one that is not.
static func library(path: String) -> String:
	var list := ConfigFile.new()
	if list.load(path)!=OK or not list.has_section("libraries"):
		return ""
	for key in list.get_section_keys("libraries"):
		if Array(key.split(".")).all(func(part): return OS.has_feature(part)):
			var file := path.get_base_dir().path_join(list.get_value("libraries",key))
			return file if FileAccess.file_exists(file) else ""
	return ""
