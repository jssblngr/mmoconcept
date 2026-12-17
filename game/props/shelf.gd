@tool
extends Node3D
# Prop shelf: every prop in props.json laid out in labelled rows under the
# game's late-afternoon light. Open shelf.tscn in the editor, or press F6.
# Viewer only. No game scene refers to this file. See docs/props.md.
#
# Running (F6): WASD or arrows pan, mouse wheel zooms, Q/E turn the view,
# Tab switches between the play camera (34 degrees, 25-degree lens) and a low
# side view, F shows or hides footprints, Home returns to the start.

const MANIFEST := "res://props/props.json"
const ORDER := ["rocks", "wood", "plants", "coast", "dock"]
const GAP := 1.0
const ROW_GAP := 2.6
# Existing game art for comparison, shown on its own row.
const REFERENCE := ["res://art/shale0.glb", "res://art/shale1.glb", "res://art/fir.glb", "res://art/wall.glb"]

@export var show_footprints := true:
	set(value):
		show_footprints = value
		for node in footprints:
			if is_instance_valid(node):
				node.visible = value

var footprints: Array[Node3D] = []
var camera := Camera3D.new()
var focus := Vector3(8, 0, 4)
var zoom := 14.0
var yaw := 0.0
var play_view := true
var rows := {}

func _ready():
	build()

func build():
	for child in get_children():
		child.free()
	footprints.clear()
	rows.clear()
	add_ground()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var by_category := {}
	for entry in manifest.props:
		by_category.get_or_add(entry.get("group", entry.category), []).append(entry)
	var categories: Array = ORDER.filter(func(c): return by_category.has(c))
	for c in by_category:
		if not categories.has(c):
			categories.append(c)
	var z := 0.0
	for category in categories:
		var depth := 0.0
		for entry in by_category[category]:
			depth = maxf(depth, entry.size[2])
		var row_z := z + depth * .5
		rows[category] = row_z
		label(category.capitalize(), Vector3(-2.2, 0, row_z), 96, Color("fff1ce"))
		var x := 0.0
		for entry in by_category[category]:
			# Leave room for the caption under small props.
			var width: float = maxf(entry.size[0], 1.5)
			var spot := Vector3(x + width * .5, 0, row_z)
			var prop: Node3D = load(entry.path).instantiate()
			prop.position = spot
			add_child(prop)
			for circle in entry.footprint:
				disc(spot + Vector3(circle.x, 0, circle.z), circle.r, entry.walk_through)
			label("%s\n%.1f m · %d tris" % [entry.label, maxf(entry.size[1], maxf(entry.size[0], entry.size[2])), entry.triangles],
				spot + Vector3(0, 0, depth * .5 + .45), 40, Color("f3ead6"))
			x += width + GAP
		z += depth + ROW_GAP
	# Reference row: the game's own rocks, fir and wall, at the same light.
	var x := 0.0
	rows["reference"] = z + 1.5
	label("Game art", Vector3(-2.2, 0, z + 1.5), 96, Color("fff1ce"))
	for path in REFERENCE:
		var piece: Node3D = load(path).instantiate()
		piece.position = Vector3(x + 1.5, 0, z + 1.5)
		add_child(piece)
		# The game draws these with its own shaders; vertex colour is close enough here.
		var tint := StandardMaterial3D.new()
		tint.vertex_color_use_as_albedo = true
		tint.vertex_color_is_srgb = false
		tint.roughness = .96
		for mesh in piece.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = tint
		label(path.get_file().get_basename(), piece.position + Vector3(0, 0, 2.2), 40, Color("f3ead6"))
		x += 4.5
	add_child(camera)
	camera.fov = 25.0
	var sun: DirectionalLight3D = preload("res://daylight.gd").build(self, camera)
	sun.directional_shadow_max_distance = 120
	if Engine.is_editor_hint():
		var world := WorldEnvironment.new()
		world.environment = camera.environment
		add_child(world)
	else:
		var traveler: Node3D = preload("res://traveler.gd").new()
		add_child(traveler)
		traveler.dress("", "", "flax", "slate", "hide")
		traveler.position = Vector3(-.4, 0, rows.get("rocks", 0.0) + 1.6)
		traveler.rotation.y = PI
		focus = traveler.position
		place_camera()

func add_ground():
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("4d4a3e")
	mat.roughness = 1.0
	plane.material = mat
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.position = Vector3(60, 0, 20)
	add_child(ground)

func label(text: String, at: Vector3, size: int, color: Color):
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = .007
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color("20241fd0")
	l.rotation_degrees.x = -90
	l.position = at + Vector3.UP * .03
	add_child(l)

func disc(at: Vector3, radius: float, walk_through: bool):
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = .01
	mesh.radial_segments = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.35, .7, 1, .28) if walk_through else Color(1, .45, .25, .3)
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at + Vector3.UP * .012
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = show_footprints
	add_child(node)
	footprints.append(node)

func place_camera():
	var pitch := 34.0 if play_view else 12.0
	camera.fov = 25.0 if play_view else 35.0
	camera.rotation_degrees = Vector3(-pitch, yaw, 0)
	camera.position = focus + Vector3.UP * .85 + camera.basis.z * (zoom * .5 / tan(deg_to_rad(camera.fov * .5)))

func _process(dt: float):
	if Engine.is_editor_hint():
		return
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	for key in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(key[0]):
			move += key[1]
	if move != Vector2.ZERO:
		var turn := Basis(Vector3.UP, deg_to_rad(yaw))
		focus += turn * Vector3(move.x, 0, move.y).normalized() * dt * zoom * .9
		place_camera()

func _unhandled_input(event: InputEvent):
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(3.0, zoom / 1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(80.0, zoom * 1.15)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: yaw += 45
			KEY_E: yaw -= 45
			KEY_TAB: play_view = not play_view
			KEY_F: show_footprints = not show_footprints
			KEY_HOME:
				zoom = 14.0
				yaw = 0.0
				focus = Vector3(-.4, 0, rows.get("rocks", 0.0) + 1.6)
	place_camera()
