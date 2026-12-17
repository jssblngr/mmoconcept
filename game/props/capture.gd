# Prop shelf captures for docs/props.md. Needs a display (on Linux: xvfb-run).
#   godot --path game --audio-driver Dummy --resolution 1800x1200 -s res://props/capture.gd -- <folder> [sheet] [world] [shelf]
# sheet: a contact sheet of every prop seen from the play camera's angle.
# world: props placed beside the traveller in the real Clearing at play zoom.
# shelf: the viewer scene from the play camera.
extends SceneTree

const TILE := Vector2i(300, 250)
const COLUMNS := 8

var folder := ""

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	folder = args[0] if args.size() else ProjectSettings.globalize_path("user://props")
	DirAccess.make_dir_recursive_absolute(folder)
	var wanted := args.slice(1)
	if wanted.is_empty():
		wanted = ["sheet", "world", "shelf"]
	if "sheet" in wanted:
		await sheet()
	if "world" in wanted:
		await world()
	if "shelf" in wanted:
		await shelf()
	quit()

func frames(n := 3):
	for i in n:
		await RenderingServer.frame_post_draw

func manifest() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://props/props.json")).props

func stage(parent: Node, size: Vector2i) -> Array:
	var view := SubViewport.new()
	view.size = size
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	parent.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.fov = 25.0
	var sun: DirectionalLight3D = preload("res://daylight.gd").build(view, camera)
	if OS.get_environment("PROPS_NOSHADOW"):
		sun.shadow_enabled = false
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("4d4a3e")
	mat.roughness = 1.0
	plane.material = mat
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	view.add_child(ground)
	return [view, camera]

# One framed render per prop at the play camera's 34-degree pitch, then a grid.
func sheet():
	var props := manifest()
	var only := OS.get_environment("PROPS_ONLY")
	if only:
		props = props.filter(func(e): return e.id in only.split(","))
	var rows := int(ceil(props.size() / float(COLUMNS)))
	var out := Image.create(TILE.x * COLUMNS, TILE.y * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color("1f211c"))
	var parts := stage(root, TILE * 2)
	var view: SubViewport = parts[0]
	var camera: Camera3D = parts[1]
	var labels := []
	for i in props.size():
		var entry: Dictionary = props[i]
		var prop: Node3D = load(entry.path).instantiate()
		view.add_child(prop)
		var extent := maxf(entry.size[1] * 1.25, maxf(entry.size[0], entry.size[2]) * .95)
		extent = maxf(extent, .5)
		camera.rotation_degrees = Vector3(-34, 30, 0)
		camera.position = Vector3(0, entry.size[1] * .42, 0) + camera.basis.z * (extent * .62 / tan(deg_to_rad(12.5)))
		await frames(4)
		var img := view.get_texture().get_image()
		img.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, TILE), Vector2i(i % COLUMNS * TILE.x, i / COLUMNS * TILE.y))
		labels.append("%s · %.1f m · %d tris" % [entry.id.replace("_", " "), maxf(entry.size[1], maxf(entry.size[0], entry.size[2])), entry.triangles])
		prop.free()
	view.free()
	# Captions are drawn by the 2D renderer over the finished grid, off screen.
	var board := SubViewport.new()
	board.size = out.get_size()
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	var canvas := TextureRect.new()
	canvas.texture = ImageTexture.create_from_image(out)
	board.add_child(canvas)
	for i in labels.size():
		var l := Label.new()
		l.text = labels[i]
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color("fff1ce"))
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color("20241f"))
		l.position = Vector2(i % COLUMNS * TILE.x + 8, i / COLUMNS * TILE.y + TILE.y - 26)
		canvas.add_child(l)
	await frames(4)
	board.get_texture().get_image().save_png(folder.path_join("contact-sheet.png"))
	print("sheet ", props.size(), " props")
	board.free()

func find(props: Array, id: String) -> Dictionary:
	for entry in props:
		if entry.id == id:
			return entry
	return {}

# Props placed in the real Clearing around the traveller at play zoom.
const VIGNETTES := {
	"world-forest": {"at": Vector2(150, -40), "zoom": 15.0, "props": [
		["mossy_rock_a", -5.5, -2.6, 30], ["mossy_rock_d", -3.2, 2.6, 200], ["mossy_rock_e", 4.6, 2.8, 80],
		["stump_a", 3.2, -2.4, 0], ["log_fallen", -1.2, 3.6, 15], ["fern_a", -2.4, -1.0, 0], ["fern_b", -4.0, 0.6, 90],
		["fern_c", 2.0, -1.0, 40], ["grass_clump_a", 1.4, 1.2, 0], ["grass_clump_b", -1.4, -2.6, 0],
		["fir_sapling_a", 6.0, -1.0, 0], ["pine_sapling", 5.2, 0.6, 60], ["fir_sapling_b", 7.0, 1.4, 20],
		["shrub_a", -7.0, 1.0, 0], ["dandelions", 0.8, -1.8, 0], ["celandine", -0.6, 1.8, 0],
		["nettles", 3.6, 1.0, 0], ["seed_spikes", -3.0, -2.4, 0], ["branches", 1.0, 3.0, 70]]},
	"world-rocks": {"at": Vector2(150, -40), "zoom": 22.0, "props": [
		["rock_face_a", -6.0, -4.0, 0], ["rock_face_b", -2.0, -4.6, 20], ["boulder", 3.0, -3.0, 0],
		["mossy_rock_b", 6.5, -1.5, 0], ["mossy_rock_c", -6.5, 2.0, 0], ["mossy_slab", 2.5, 3.0, 0],
		["root_plate", 0.0, 5.5, 0], ["stump_b", -2.8, 2.2, 0], ["log_thin", 6.0, 3.6, 120],
		["pine_roots", -1.0, -1.8, 0], ["roots_spread", 4.0, 0.6, 0], ["shrub_b", 8.0, 0.5, 0],
		["periwinkle", -3.5, 0.0, 0]]},
	"world-coast": {"at": Vector2(14, 8), "zoom": 22.0, "props": [
		["coast_rock", -3.5, -4.0, 0], ["shore_rocks_a", -6.0, 4.0, 90], ["shore_rocks_b", 5.0, -6.0, 0],
		["sand_rocks", 4.0, 3.5, 0], ["shore_rockbed", -9.0, -9.0, 0]]},
	"world-plants": {"at": Vector2(150, -40), "zoom": 9.0, "props": [
		["fern_a", -2.2, -0.6, 0], ["fern_b", 2.4, -0.4, 90], ["fern_c", -1.0, 1.4, 40],
		["grass_clump_a", 1.2, 1.2, 0], ["grass_clump_b", -2.8, 1.4, 0], ["shrub_a", 3.6, 1.6, 0],
		["shrub_b", -3.8, -1.2, 0], ["seed_spikes", 0.9, -1.4, 0], ["nettles", -0.8, -1.6, 0],
		["dandelions", 2.2, 0.6, 0], ["celandine", -1.6, 0.4, 0], ["branches", 0.3, 2.2, 70]]},
	"world-dock": {"at": Vector2(31, 20.7), "zoom": 14.0, "props": [
		["barrel_a", -2.4, 1.2, 0], ["barrel_b", -1.6, 1.6, 40], ["wine_barrel", -2.0, 2.3, 0],
		["crate_a", 2.0, 1.6, 10], ["crate_b", 2.6, 2.4, 80], ["bucket_a", 1.2, 2.2, 0], ["bucket_b", -0.8, 2.6, 0],
		["basket_lidded", 3.4, 1.2, 0], ["basket_tray", 1.6, 3.0, 20], ["lantern", 2.1, 1.6, 0], ["chest", -3.4, 0.0, 70]]},
}

# Southern places sit on a separate strip of the map, as in tests/light_views.gd.
func south(p: Vector2, anchor: Vector2) -> Vector2:
	return p + Vector2(0, -144.0 if anchor.y < 0 else 0.0)

func world():
	var props := manifest()
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 80
	scene.fight.player.facing = Vector2(.5, -.866)
	await frames(8)
	for shot in VIGNETTES:
		var spec: Dictionary = VIGNETTES[shot]
		var added := []
		for item in spec.props:
			var entry := find(props, item[0])
			if entry.is_empty():
				continue
			var prop: Node3D = load(entry.path).instantiate()
			scene.add_child(prop)
			var p: Vector2 = south(spec.at + Vector2(item[1], item[2]), spec.at)
			prop.position = scene.land.at(p.x, p.y)
			prop.rotation_degrees.y = item[3]
			added.append(prop)
		scene.zoom = spec.zoom
		scene.motion.point = south(spec.at, spec.at)
		scene.present(Vector2.ZERO, 0)
		for i in 4:
			scene.present(Vector2.ZERO, 1. / 60)
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(shot + ".png"))
		print(shot)
		for prop in added:
			prop.free()
	scene.free()
	await frames(2)

func shelf():
	var scene: Node3D = load("res://props/shelf.tscn").instantiate()
	root.add_child(scene)
	await frames(6)
	scene.zoom = 16.0
	scene.focus = Vector3(9, 0, scene.rows.get("wood", 0.0) + 1)
	scene.place_camera()
	await frames(4)
	root.get_texture().get_image().save_png(folder.path_join("shelf.png"))
	scene.free()
