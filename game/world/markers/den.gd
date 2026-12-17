@tool
extends "res://world/marker.gd"

## Creatures live here. Choose which kind (from data/creatures.json) and how
## many. They roam and return here, and come back here after they fall.

@export var creature := "rat":
	set(value):
		creature = value
		show_marker()
@export_range(1,12) var count := 1:
	set(value):
		count = value
		show_marker()

func _init():
	tint = Color("d9503a")

func _validate_property(property: Dictionary):
	if property.name=="creature":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ids("creatures","creatures")

func caption() -> String:
	var name = entry("names","creatures",creature)
	return "Den · %s × %d" % [name if name else creature+" (unknown)",count]
