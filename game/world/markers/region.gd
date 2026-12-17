@tool
extends "res://world/marker.gd"

## Names the area around it for rescue messages ("You sense Mara lies in
## ..."). Every point on a tile takes the name of the nearest region marker.
## The words are in data/names.json under regions.

@export var region := "":
	set(value):
		region = value
		show_marker()

func _init():
	tint = Color("e0c14f")

func _validate_property(property: Dictionary):
	if property.name=="region":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ids("names","regions")

func caption() -> String:
	var words = entry("names","regions",region)
	return "Region · %s" % (words if words else region+" (unknown)")
