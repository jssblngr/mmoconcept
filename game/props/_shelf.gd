@tool
extends Node3D
# Prop shelf: every workshop prop in props/props.json, laid out in labelled
# rows by folder under the game's late-afternoon light, with a traveller for
# scale. Open props/_shelf.tscn in the editor, or open it and press F6.
# Viewer only: no tile or game scene refers to it, and its name starts with
# "_" so the workshop does not list it as a prop. See docs/props.md.
#
# Running (F6): WASD or arrows pan, mouse wheel zooms, Q/E turn the view,
# Tab switches between the play camera (34 degrees, 25-degree lens) and a low
# side view, F shows or hides footprints, Home returns to the start.
# Footprints are the ones the bake uses: orange blocks, blue is Walk Through.

const MANIFEST := "res://props/props.json"
const ORDER := ["buildings", "coastal", "village", "rocks", "wood", "plants", "goods", "trees", "ruins", "walls", "grey"]
const GAP := 1.0
const ROW_GAP := 2.6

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

# Plan extent of a prop (x and z, from its meshes) and its height.
static func extent(prop: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in prop.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("_") or not m.mesh:
			continue
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n and n != prop:
			if n is Node3D:
				t = n.transform * t
			n = n.get_parent()
		var b: AABB = t * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func build():
	for child in get_children():
		child.free()
	footprints.clear()
	rows.clear()
	add_ground()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var by_folder := {}
	for entry in manifest.props:
		by_folder.get_or_add(String(entry.id).get_slice("/", 0), []).append(entry)
	var folders: Array = ORDER.filter(func(c): return by_folder.has(c))
	for c in by_folder:
		if not folders.has(c):
			folders.append(c)
	var z := 0.0
	for folder in folders:
		var placed := []
		var depth := 1.0
		var height := 0.0
		for entry in by_folder[folder]:
			var prop: Node3D = load("res://" + entry.path).instantiate()
			add_child(prop)
			var box := extent(prop)
			placed.append([entry, prop, box])
			depth = maxf(depth, box.size.z)
			height = maxf(height, box.size.y)
		# From the play camera's 34 degrees a prop h metres tall hides about
		# 1.5 h of ground behind it, so tall rows stand further forward.
		var row_z := z + maxf(depth * .5, height * 1.5)
		rows[folder] = row_z
		label(folder.capitalize(), Vector3(-2.2, 0, row_z), 96, Color("fff1ce"))
		var x := 0.0
		for item in placed:
			var entry: Dictionary = item[0]
			var prop: Node3D = item[1]
			var box: AABB = item[2]
			# Leave room for the caption under small props.
			var width: float = maxf(box.size.x, 1.5)
			var spot := Vector3(x + width * .5 - box.get_center().x, 0, row_z - box.get_center().z)
			prop.position = spot
			for circle in entry.footprint:
				disc(spot + Vector3(circle.x, 0, circle.z), circle.r, entry.walk_through)
			label("%s\n%.1f m · %d tris" % [String(entry.id).get_slice("/", 1).replace("_", " "),
				maxf(box.size.y, maxf(box.size.x, box.size.z)), entry.triangles],
				Vector3(x + width * .5, 0, row_z + depth * .5 + .45), 40, Color("f3ead6"))
			x += width + GAP
		z += depth + ROW_GAP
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
	plane.size = Vector2(600, 600)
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
