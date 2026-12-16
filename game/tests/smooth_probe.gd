# Calls the smoothness test once a frame, after the scene has placed its camera.
extends Node

func _process(_dt):
	get_meta("sample").call()
