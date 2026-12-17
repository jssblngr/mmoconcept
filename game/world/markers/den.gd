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
## Leave empty for the kind's usual mix of variants. Write one variant id
## (from the kind's variants in data/creatures.json) to raise only that one,
## or a mix such as "bristleback: 4, black_bristleback: 1".
@export var variant := "":
	set(value):
		variant = value
		show_marker()

func _init():
	tint = Color("d9503a")

func _validate_property(property: Dictionary):
	if property.name=="creature":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ids("creatures","creatures")
	elif property.name=="variant":
		property.hint = PROPERTY_HINT_PLACEHOLDER_TEXT
		property.hint_string = "usual mix"

func caption() -> String:
	var kind = entry("creatures","creatures",creature)
	var name = null
	if kind is Dictionary and kind.get("variants") is Dictionary and not kind.variants.is_empty():
		var first: String = variant.split(",")[0].split(":")[0].strip_edges() if variant.strip_edges() else kind.variants.keys()[0]
		name = entry("names","creatures",first)
	var mix := "" if variant.strip_edges()=="" else " (%s)" % variant.strip_edges()
	return "Den · %s × %d%s" % [name if name else creature+" (unknown)",count,mix]
