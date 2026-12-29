@tool
extends "res://world/prop.gd"

# SPOILERS. A pine that a wind has bent flat (tools/penobay/bent_pines.gd): near by with all
# its needles and further off with a tenth of them, like any grown tree (world/foliage.gd).

func _ready():
	super()
	if not Engine.is_editor_hint():
		preload("res://world/foliage.gd").dress(self)
