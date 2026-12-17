@tool
extends "res://world/marker.gd"

## A concealed way (0.40): a strip only travellers who know enough
## Pathfinding can walk, even over water or rock. Everyone else, and every
## creature, is stopped at its edge as the ground there would stop them.
## It runs along the marker's red (east) arrow, length metres long and
## width metres wide. Both ends should lie on ground anyone can stand on.
## The server decides who passes (training.gd passes).

## Empty: a Pathfinding way. Otherwise the shared discovery (world/site.gd)
## that opens it for everyone while it is open. Its west end (the start of
## the arrow) is then the shore end: anyone on it may always walk back that
## way, so nobody is ever trapped when it closes.
@export var site := "":
	set(value):
		site = value
		show_marker()
@export_range(1,20) var rank := 1:
	set(value):
		rank = value
		show_marker()
@export_range(1.0,80.0) var length := 20.0:
	set(value):
		length = value
		show_marker()
@export_range(1.0,6.0) var width := 2.4:
	set(value):
		width = value
		show_marker()

func _init():
	tint = Color("b36be0")

func caption() -> String:
	if site:
		return "Shared way · %s · %d m" % [site,roundi(length)]
	return "Concealed way · Pathfinding %d · %d m" % [rank,roundi(length)]

func show_marker():
	super()
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var look := get_node_or_null("_Look")
	if not look:
		return
	var strip := MeshInstance3D.new()
	strip.mesh = BoxMesh.new()
	strip.mesh.size = Vector3(length,.08,width)
	strip.position.y = .1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(tint,.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	strip.material_override = mat
	look.add_child(strip)
