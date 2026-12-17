@tool
extends "res://world/marker.gd"

## Where travellers appear: a fresh traveller, one who returns to the font
## and newcomers online (in a short row beside it). Keep one in the world,
## within 2.5 m of the font marker.

func _init():
	tint = Color("7be07b")

func caption() -> String:
	return "Arrival · travellers appear here"
