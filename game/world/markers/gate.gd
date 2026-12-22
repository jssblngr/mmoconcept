@tool
extends "res://world/marker.gd"

## A guarded gate (0.46): a line across a road that only some travellers may
## cross. It guards what lies along the marker's red (east) arrow. The bar
## runs across the arrow, width metres from end to end: make both ends reach
## water, a wall or a cliff, or people will walk round it. Anyone may always
## come back out. Who may pass, the toll and the words are in data/gates.json.

@export var gate := "":
	set(value):
		gate = value
		show_marker()
@export_range(2.0,40.0) var width := 8.0:
	set(value):
		width = value
		show_marker()

func _init():
	tint = Color("e0564b")

func _validate_property(property: Dictionary):
	if property.name=="gate":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ids("gates","gates")

func caption() -> String:
	return "Guarded gate · %s" % gate

func show_marker():
	super()
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var look := get_node_or_null("_Look")
	if not look:
		return
	var bar := MeshInstance3D.new()
	bar.mesh = BoxMesh.new()
	bar.mesh.size = Vector3(.2,.2,width)
	bar.position.y = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	bar.material_override = mat
	look.add_child(bar)
