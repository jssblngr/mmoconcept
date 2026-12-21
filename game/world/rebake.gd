extends SceneTree

# Bake every workshop tile without opening the game, from the game folder:
#   godot --headless -s world/rebake.gd
# The game does this by itself on F5 from the editor; this is for scripts.

func _initialize():
	run.call_deferred()

func run():
	var problems: Array[String] = preload("res://world/bake.gd").refresh(true)
	problems.append_array(preload("res://world/map.gd").shared().check())
	for line in problems:
		printerr(line)
	print("Baked %d tiles · problems %d" % [preload("res://world/map.gd").shared().tile_keys.size(),problems.size()])
	quit(1 if problems else 0)
