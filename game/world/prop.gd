@tool
extends Node3D

## A piece of scenery you can drop into a tile. It blocks movement by itself:
## its footprint is taken from the base of the model (red rings in the
## editor). Add Footprint circles (world/markers/footprint.tscn) as children
## to draw the footprint yourself, or tick Walk Through for things you can
## walk through, like grass or ivy.

const Shape = preload("res://world/shape.gd")
const Footprint = preload("res://world/footprint.gd")

## Travellers and creatures walk through it.
@export var walk_through := false:
	set(value):
		walk_through = value
		outline()
## Optional. Replaces the model's own surface, for example props/stone.tres.
@export var surface: Material:
	set(value):
		surface = value
		paint()

func _ready():
	paint()
	if Engine.is_editor_hint():
		outline()
		if not child_order_changed.is_connected(outline):
			child_order_changed.connect(outline)

func paint():
	if not surface or not is_inside_tree():
		return
	for m in find_children("*","MeshInstance3D",true,false):
		if not String(m.name).begins_with("_"):
			m.material_override = surface

# Footprint children win. Otherwise the shape of the model's base.
func own_circles() -> Array:
	var drawn := []
	for f in find_children("*","Node3D",true,false):
		if f.get_script()==Footprint:
			var t := Shape.relative(f,self)
			var s := maxf(absf(t.basis.get_scale().x),absf(t.basis.get_scale().z))
			drawn.append(Vector3(t.origin.x,t.origin.z,f.radius*s))
	return drawn

func circles() -> Array:
	var drawn := own_circles()
	if drawn:
		return drawn
	return automatic()

func automatic() -> Array:
	return Shape.cached(scene_file_path,self)

# Editor only: red rings for the automatic footprint. Footprint children
# draw their own.
func outline():
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var old := get_node_or_null("_Outline")
	if old:
		old.free()
	if walk_through or own_circles():
		return
	var rings := Footprint.rings(automatic(),Color("ff4a3d"))
	if rings:
		rings.name = "_Outline"
		add_child(rings)
