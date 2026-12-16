extends Node

# Main scene. Opens the host's admin tool without building the world, or the
# world itself for play, serving and tests. Release export templates cannot
# choose a scene from the command line, so this choice happens here.

func _ready():
	var admin := "admin" in OS.get_cmdline_user_args()
	get_tree().change_scene_to_file.call_deferred("res://server/admin.tscn" if admin else "res://coast.tscn")
