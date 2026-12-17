extends Node3D
# Each surface in textures.json on a 4 m square, under the game's daylight
# (daylight.gd) and seen from the play camera: 34° pitch, 25° field of view,
# zoom = metres of height in view, as in coast.gd. Open swatches.tscn and press
# F6; mouse wheel zooms between 11 and 22, arrow keys move.
# Capture from the command line (needs a display, e.g. xvfb-run):
#   godot --path game --resolution 1280x720 res://art/textures/swatches.tscn -- capture=/tmp/swatches
# writes overview.png at zoom 18 and close-<id>.png at zoom 11 for each square.

const SQUARE := 4.0
const GAP := 1.4
const COLUMNS := 5
const PITCH := 34.0
var zoom := 18.0
var focus := Vector3.ZERO
var camera := Camera3D.new()
var centres := {}

func _ready():
	add_child(camera)
	camera.fov = 25.0
	camera.rotation_degrees = Vector3(-PITCH,0,0)
	preload("res://daylight.gd").build(self,camera)
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("1b2622")
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://art/textures/textures.json"))
	var surfaces: Array = data.textures
	var rows := ceili(surfaces.size()/float(COLUMNS))
	var span := Vector2(COLUMNS,rows)*(SQUARE+GAP)-Vector2(GAP,GAP)
	var under := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = span+Vector2(6,6)
	under.mesh = floor_mesh
	under.position.y = -.01
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("27302a")
	under.material_override = dark
	add_child(under)
	for i in surfaces.size():
		var entry = surfaces[i]
		var cell := Vector2(i%COLUMNS,i/COLUMNS)
		var centre := Vector3(-span.x/2+SQUARE/2+cell.x*(SQUARE+GAP),0,-span.y/2+SQUARE/2+cell.y*(SQUARE+GAP))
		centres[entry.id] = centre
		add_child(swatch(entry,centre))
		var label := Label3D.new()
		label.text = entry.id
		label.pixel_size = .008
		label.font_size = 48
		label.outline_size = 10
		label.modulate = Color("fff1cc")
		label.rotation_degrees = Vector3(-90,0,0)
		label.position = centre+Vector3(0,.02,SQUARE/2+.5)
		add_child(label)
	# A 1.8 m post for scale on the first square.
	var post := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.25,1.8,.25)
	post.mesh = box
	post.position = centres.values()[0]+Vector3(-1.4,.9,-1.4)
	add_child(post)
	place()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture="):
			capture(arg.trim_prefix("capture="))

func swatch(entry, centre: Vector3) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(SQUARE,SQUARE)
	var material := StandardMaterial3D.new()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.albedo_texture = load(entry.paths.color)
	material.normal_enabled = true
	material.normal_texture = load(entry.paths.normal)
	if entry.paths.has("roughness"):
		material.roughness_texture = load(entry.paths.roughness)
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness = 1.0 if entry.paths.has("roughness") else .92
	var repeat: float = SQUARE/entry.tile_m
	material.uv1_scale = Vector3(repeat,repeat,1)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = centre
	return node

func place():
	camera.position = focus+Vector3.UP*.85+camera.basis.z*(zoom*.5/tan(deg_to_rad(camera.fov*.5)))

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			zoom -= 1
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom += 1
	if event is InputEventKey and event.pressed:
		var step := {KEY_LEFT:Vector3.LEFT,KEY_RIGHT:Vector3.RIGHT,KEY_UP:Vector3.FORWARD,KEY_DOWN:Vector3.BACK}
		if step.has(event.keycode):
			focus += step[event.keycode]*2
	zoom = clampf(zoom,11,22)
	place()

func shot(path: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func capture(folder: String):
	DirAccess.make_dir_recursive_absolute(folder)
	zoom = 18
	focus = Vector3(0,0,1)
	place()
	await shot(folder+"/overview.png")
	zoom = 11
	for id in centres:
		focus = centres[id]
		place()
		await shot(folder+"/close-"+id+".png")
	print("saved ",folder)
	get_tree().quit()
