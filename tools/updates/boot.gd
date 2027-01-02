extends Node

# What stands behind start.gd in the pretend game (tools/updates.sh). It says what it is
# made of, asks for the version it was told the server runs, and writes down what follows.

const Updates = preload("res://updates_link.gd").Updates
const Words = preload("res://words.gd")

var updates
var wanted := ""
var then := ""
var asked := false
var needed := true       # whether the server turns them away without it (shared.gd)

func tell(line: String):
	var path := ProjectSettings.globalize_path("user://told.txt")
	var file := FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(line)

func _ready():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("server="): wanted = arg.trim_prefix("server=").c_unescape()
		if arg.begins_with("then="): then = arg.trim_prefix("then=")
		if arg=="fix": needed = false
	if Words.BROKEN:
		tell("fell over")
		return get_tree().quit()
	updates = Updates.new()
	add_child(updates)
	# What the packs changed: a script, a picture, a file that is gone, a scene that is new.
	var picture: Texture2D = load("res://picture.png")
	var folder := Array(DirAccess.get_files_at("res://data"))
	var scene := "a scene %d" % load("res://new.tscn").instantiate().texture.get_width() if ResourceLoader.exists("res://new.tscn") else "no scene"
	tell("is %s installed %s says %s picture %d data %s %s class %s" % [Updates.Start.version(),Updates.Start.installed(),Words.SAYS,picture.get_width(),
		",".join(folder),scene,", ".join(ProjectSettings.get_global_class_list().map(func(c): return c.class))])
	updates.arrived()
	# A server that is called the same and still turns them away is newer than what is out.
	if wanted==Updates.Start.version() and then!="unpublished":
		tell("home")
		return get_tree().quit()
	updates.changed.connect(look)
	updates.meet(wanted,needed)

func look():
	asked = asked or updates.state=="asking"
	if not updates.state and not needed and asked:
		tell("home")
		get_tree().quit()
		return
	if not updates.state or updates.state=="asking":
		return
	tell(updates.state+(": "+updates.why if updates.why else ""))
	match updates.state:
		"back":
			updates.fetch.call_deferred()
		"broken","stuck":
			if then=="again":
				then = ""
				updates.afresh.call_deferred()
			else:
				get_tree().quit()
		"whole","older","same":
			get_tree().quit()
