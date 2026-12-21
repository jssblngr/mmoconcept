# Software renders of Stage 1 Penobay Reach at play zoom (1280x720) under Xvfb.
# Usage: xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 -s tests/penobay_views.gd
extends SceneTree

const Map = preload("res://world/map.gd")

const SHOTS := [
	["pebblewick_green",  Vector2(1438.5, 3934.5), 20.0],
	["pebblewick_pier",   Vector2(1322.0, 3928.0), 18.0],
	["pebblewick_camp",   Vector2(1480.0, 3908.0), 20.0],
	["north_farms",       Vector2(1660.0, 4935.0), 20.0],
	["moonpool_basin",    Vector2(1468.0, 6048.0), 24.0],
	["smugglers_rest",    Vector2(912.0,  2038.0), 20.0],
	["east_frontier",     Vector2(2390.0, 3902.0), 20.0],
]

func _initialize():
	run.call_deferred()

func run():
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
		scene.zoom = zoom
		if scene.stream:
			scene.stream.update(at,false)
		for _f in 3:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var path := out_dir + name_ + ".jpg"
		img.save_jpg(path, 0.88)
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("Rendered %-18s at %s  draw_calls=%d  prims=%d" % [name_, at, dc, prims])
	quit(0)
