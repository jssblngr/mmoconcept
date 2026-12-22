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

var _outline_due := false
var _drawing := false

func _ready():
	paint()
	if Engine.is_editor_hint():
		outline()
		if not child_order_changed.is_connected(children_changed):
			child_order_changed.connect(children_changed)
	else:
		apply_lod()
		if "/trees/" in scene_file_path:
			preload("res://world/foliage.gd").dress(self)

# Decoupled client LOD (0.42): cull small clutter closer than buildings/trees
# so 192 m authoring tiles keep draw calls low on the M1 Air.
func apply_lod():
	var path := scene_file_path
	var far := 130.0
	if "/rocks/crags" in path:
		return
	if "/plants/" in path or "/goods/" in path:
		far = 75.0
	elif "/buildings/" in path or "/trees/" in path or "/coastal/" in path:
		far = 260.0
	elif "/rocks/rock_face" in path or "/rocks/shore_rocks" in path or "/rocks/coast_rock" in path or "/rocks/standing_stone" in path or "/rocks/burrow_mound" in path:
		far = 220.0
	elif "/village/archery_range" in path or "/village/fountain" in path or "/village/well" in path or "/village/tent_" in path:
		far = 200.0
	for m in find_children("*","MeshInstance3D",true,false):
		if not String(m.name).begins_with("_"):
			m.visibility_range_end = far
			m.visibility_range_end_margin = 10.0

# A Footprint added or removed: redraw once, after the change settles
# (redrawing adds a child itself, which must not start another redraw).
func children_changed():
	if _drawing or _outline_due:
		return
	_outline_due = true
	(func():
		_outline_due = false
		outline()).call_deferred()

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
	# Our own redraw changes the children; that needs no further redraw.
	_drawing = true
	var old := get_node_or_null("_Outline")
	if old:
		remove_child(old)
		old.free()
	if not walk_through and not own_circles():
		var rings := Footprint.rings(automatic(),Color("ff4a3d"))
		if rings:
			rings.name = "_Outline"
			add_child(rings)
	_drawing = false
