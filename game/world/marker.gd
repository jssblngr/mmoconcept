@tool
extends Node3D

# Shared look of the workshop markers: a coloured post and a label, shown in
# the editor only. In play markers are invisible; the bake reads them.

var tint := Color.WHITE

func _ready():
	if not Engine.is_editor_hint():
		visible = false
		return
	show_marker()

func caption() -> String:
	return ""

func show_marker():
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	var old := get_node_or_null("_Look")
	if old:
		old.free()
	var look := Node3D.new()
	look.name = "_Look"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	var post := MeshInstance3D.new()
	post.mesh = CylinderMesh.new()
	post.mesh.top_radius = .12
	post.mesh.bottom_radius = .12
	post.mesh.height = 2.2
	post.position.y = 1.1
	post.material_override = mat
	look.add_child(post)
	var disc := MeshInstance3D.new()
	disc.mesh = CylinderMesh.new()
	disc.mesh.top_radius = .8
	disc.mesh.bottom_radius = .8
	disc.mesh.height = .05
	disc.position.y = .03
	disc.material_override = mat
	look.add_child(disc)
	var text := Label3D.new()
	text.text = caption()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.fixed_size = true
	text.pixel_size = .0015
	text.font_size = 22
	text.outline_size = 8
	text.modulate = tint.lightened(.5)
	text.no_depth_test = true
	text.position.y = 2.6
	look.add_child(text)
	add_child(look)

# Ids from a data file, for the Inspector's drop-down lists.
static func ids(file: String,group: String) -> String:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string("res://data/%s.json" % file))!=OK or not parser.data is Dictionary:
		return ""
	var entries = parser.data.get(group)
	return ",".join(entries.keys()) if entries is Dictionary else ""

static func entry(file: String,group: String,id: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string("res://data/%s.json" % file))!=OK or not parser.data is Dictionary:
		return null
	var entries = parser.data.get(group)
	return entries.get(id) if entries is Dictionary else null
