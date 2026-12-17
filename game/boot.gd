extends Node

# Main scene. Opens the host's admin tool without building the world, or the
# world itself for play, serving and tests. Release export templates cannot
# choose a scene from the command line, so this choice happens here.
# The world does not start while a file in data/ has a mistake.

const Content = preload("res://content.gd")

func _ready():
	# Deferred: baking briefly adds props to the tree, which is busy in _ready.
	start.call_deferred()

func start():
	var admin := "admin" in OS.get_cmdline_user_args()
	# The host's admin tool still opens, so backups and accounts stay reachable.
	var problems: Array[String] = []
	if not admin:
		# From the editor (or a source checkout), bake workshop tiles that
		# changed. Exported games and servers use the baked files as shipped
		# (an export has project.binary instead of project.godot).
		if OS.has_feature("editor") and FileAccess.file_exists("res://project.godot"):
			problems = preload("res://world/bake.gd").refresh()
		problems.append_array(Content.check())
	if problems:
		refuse(problems)
		return
	get_tree().change_scene_to_file.call_deferred("res://server/admin.tscn" if admin else "res://coast.tscn")

func refuse(problems: Array[String]):
	var headline := "A data file or workshop tile needs fixing before the world can start:"
	if DisplayServer.get_name()=="headless":
		printerr(headline)
		for line in problems:
			printerr("  "+line)
		get_tree().quit(1)
		return
	for line in problems:
		push_error(line)
	var page := ColorRect.new()
	page.color = Color("13211e")
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	var text := Label.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,32)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size",17)
	text.add_theme_color_override("font_color",Color("f3e7c9"))
	text.text = headline+"\n\n"+"\n\n".join(problems)+"\n\nFix it and press F5 again. Data files are in the game's data folder (any text editor); tiles are in world/tiles (open them in Godot)."
	page.add_child(text)
