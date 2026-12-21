# Software renders of Stage 1 Penobay Reach at play zoom (1280x720) under Xvfb.
# Usage: xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 -s tests/penobay_views.gd
extends SceneTree

const SHOTS := [
	["pebblewick_green",  Vector2(1438.5, 3934.5), 20.0],
	["pebblewick_pier",   Vector2(1312.0, 3928.0), 18.0],
	["pebblewick_camp",   Vector2(1473.0, 3894.0), 20.0],
	["pebblewick_yard",   Vector2(1490.0, 3928.0), 20.0],
	["pebblewick_lane",   Vector2(1469.0, 3964.0), 21.0],
	["north_farms",       Vector2(1660.0, 4935.0), 20.0],
	["moonpool_basin",    Vector2(1440.0, 5998.0), 22.0],
	["smugglers_rest",    Vector2(912.0,  2038.0), 20.0],
	["east_frontier",     Vector2(2390.0, 3902.0), 20.0],
	["pebblewick_plan",   Vector2(1410.0, 3936.0), 138.0],
]

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var out_dir := ProjectSettings.globalize_path("res://../docs/art/penobay/")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for _i in 3:
		await process_frame
	for shot in SHOTS:
		var name_: String = shot[0]
		var at: Vector2 = shot[1]
		var zoom: float = shot[2]
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		if name_ == "pebblewick_plan":
			# North-up inspection view for comparison with the painted map.
			var plan := Camera3D.new()
			scene.add_child(plan)
			plan.projection = Camera3D.PROJECTION_ORTHOGONAL
			plan.size = zoom
			plan.position = Vector3(at.x, 94, -at.y + 44)
			plan.rotation_degrees.x = -64
			plan.make_current()
			scene.survey(true)
			scene.vista.hide()
			await process_frame
			scene.stream.update(at,false)
			for mesh in scene.stream.find_children("*", "MeshInstance3D", true, false):
				mesh.visibility_range_end = 0
		else:
			scene.zoom = zoom
		for _f in 3:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var path := out_dir + name_ + ".jpg"
		img.save_jpg(path, 0.88)
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("Rendered %-18s at %s  draw_calls=%d  prims=%d" % [name_, at, dc, prims])
	quit(0)
