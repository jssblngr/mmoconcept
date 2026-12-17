@tool
extends Node3D

## A solid circle. Inside a prop it replaces the automatic footprint, so you
## can make a fallen log half solid or a hedge with a gap. On its own in a
## tile it is an invisible post that blocks movement.

@export_range(0.05,20.0,0.05,"suffix:m") var radius := 0.5:
	set(value):
		radius = value
		draw()

func _ready():
	draw()

func draw():
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var old := get_node_or_null("_Ring")
	if old:
		old.free()
	var ring := rings([Vector3(0,0,radius)],Color("ffb03d"))
	ring.name = "_Ring"
	add_child(ring)
	var parent := get_parent()
	if parent and parent.has_method("outline"):
		parent.outline()

# Thin rings at ankle height, drawn over everything so they show in the
# editor even under a model. Not saved with the scene.
static func rings(circles: Array,color: Color) -> MeshInstance3D:
	if circles.is_empty():
		return null
	var mesh := ImmediateMesh.new()
	for c in circles:
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for k in 41:
			var a := TAU*k/40
			mesh.surface_add_vertex(Vector3(c.x+cos(a)*c.z,.06,c.y+sin(a)*c.z))
		mesh.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = true
	mat.render_priority = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
