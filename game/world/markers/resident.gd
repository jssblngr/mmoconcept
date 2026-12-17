@tool
extends "res://world/marker.gd"

## A resident from data/residents.json stands here and can be talked to.
## This replaces the "place" written for them in that file.

@export var resident := "":
	set(value):
		resident = value
		show_marker()

func _init():
	tint = Color("4fa3e0")

func _validate_property(property: Dictionary):
	if property.name=="resident":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ids("residents","residents")

func caption() -> String:
	var person = entry("residents","residents",resident)
	return "Resident · %s" % (person.get("title","") if person is Dictionary else resident+" (unknown)")
