extends Node

# Whether there is anything on the line today (refuge.gd at the top says when there isn't).

var wait := 0.0

func _process(dt: float):
	wait -= dt
	if wait>0:
		return
	wait = 4.0
	var up: Node = get_parent()
	while up and not up.has_method("focus"):
		up = up.get_parent()
	var coast = up.get("coast") if up else null
	if coast and coast.get("clock"):
		get_parent().visible = not preload("res://refuge.gd").been(coast.clock.day)
