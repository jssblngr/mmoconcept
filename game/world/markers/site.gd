@tool
extends "res://world/marker.gd"

## A part of a shared discovery (0.40): something the world can respond to.
## site names the discovery (code gives each its rules: world/site.gd);
## part says what this marker is to it. The lagoon pool uses "stone"
## (stand on it to press it), "spring" (the third stone) and "centre"
## (where the water and its stepping stones are drawn).

@export var site := "lagoon":
	set(value):
		site = value
		show_marker()
@export_enum("stone","spring","centre") var part := "stone":
	set(value):
		part = value
		show_marker()

func _init():
	tint = Color("3fc7b4")

func caption() -> String:
	return "Discovery · %s · %s" % [site,part]
