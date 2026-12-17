@tool
extends "res://world/marker.gd"

## Where F9 (solo) brings you into the workshop tiles. Keep one in the world.

func _init():
	tint = Color("7be07b")

func caption() -> String:
	return "Arrival · F9"
