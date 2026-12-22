# Software renders of Stage 1 Penobay Reach at play zoom (1280x720) under Xvfb.
# Usage: xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 -s tests/penobay_views.gd
extends SceneTree

const Map = preload("res://world/map.gd")

const SHOTS := [
	["pebblewick_green",  Vector2(1438.5, 3934.5), 20.0],
	["pebblewick_pier",   Vector2(1312.0, 3928.0), 18.0],
	["pebblewick_camp",   Vector2(1473.0, 3894.0), 20.0],
	["pebblewick_yard",   Vector2(1490.0, 3928.0), 20.0],
	["pebblewick_lane",   Vector2(1469.0, 3964.0), 21.0],
	["mayor_lane",        Vector2(1424,3971), 18.0],
	["mayor_hall",        Vector2(1424,3978), 18.0],
	["mayor_stairs",      Vector2(1419.3,3981), 18.0],
	["mayor_study",       Vector2(1424,3982), 18.0, 1],
	["mayor_cellar",      Vector2(1424,3982), 18.0, -1],
	["mayor_well",        Vector2(1428.7,3983), 18.0, -1],
	["tavern_porch",      Vector2(1471.15,3967.38), 18.0],
	["tavern_room",       Vector2(1474,3978), 18.0],
	["grain_sheds",      Vector2(1521,3994), 18.0],
	["growing_pool",     Vector2(1445,6122), 18.0],
	["north_farms",       Vector2(1514.0, 4362.0), 21.0],
	["south_farms",       Vector2(1517.0, 3441.0), 22.0],
	["north_fields",     Vector2(1494.0, 4334.0), 21.0],
	["south_fields",     Vector2(1560.0, 3320.0), 22.0],
	["north_hive",        Vector2(1654.0, 4944.0), 20.0],
	["south_crack",       Vector2(1840.0, 2944.0), 20.0],
	["wendford",          Vector2(2017.0, 3720.0), 22.0],
	["aroo_bank",         Vector2(1805.0, 5593.0), 22.0],
	["stone_circle",      Vector2(1460.0, 5260.0), 22.0],
	["ebbrock",           Vector2(838.0, 2034.0), 22.0],
	["moonpool_basin",    Vector2(1440.0, 5998.0), 22.0],
	["smugglers_rest",    Vector2(916.0,  2037.0), 20.0],
	["east_frontier",     Vector2(2390.0, 3902.0), 20.0],
	["coast_hill",        Vector2(1039.5, 4213.4), 18.0],
	["pebblewick_plan",   Vector2(1410.0, 3936.0), 138.0],
	["north_plan",        Vector2(1550, 4375), 175.0],
	["south_plan",        Vector2(1580, 3440), 175.0],
	["aroo_plan",         Vector2(1815, 5670), 287.0],
	["cove_plan",         Vector2(848, 2040), 166.0],
	["basin_plan",        Vector2(1434, 6074), 216.0],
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
		if OS.get_cmdline_user_args() and not name_ in OS.get_cmdline_user_args():
			continue
		var at: Vector2 = shot[1]
		var zoom: float = shot[2]
		scene.motion.storey = shot[3] if shot.size()>3 else 0
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		if name_.ends_with("_plan"):
			# North-up inspection view for comparison with the painted map.
			var plan := Camera3D.new()
			scene.add_child(plan)
			plan.projection = Camera3D.PROJECTION_ORTHOGONAL
			plan.size = zoom
			plan.position = Vector3(at.x, zoom*1.35, -at.y + zoom*.658)
			plan.rotation_degrees.x = -64
			plan.make_current()
			scene.survey(true)
			scene.vista.hide()
			await process_frame
			# Keep the survey footprint resident even beyond the play camera.
			scene.stream.set_process(false)
			scene.stream.update(at,false)
			var area := Rect2(at-Vector2(zoom*.9,zoom*.6),Vector2(zoom*1.8,zoom*1.2))
			for key in scene.motion.map.tile_keys:
				if not area.intersects(Rect2(Map.origin(key),Vector2.ONE*Map.TILE)):
					continue
				if not scene.stream.shown.has(key):
					var tile_path := Map.scene_path(key)
					var tile = ResourceLoader.load_threaded_get(tile_path) if scene.stream.asked.erase(key) else load(tile_path)
					scene.stream.place(key,tile)
			for mesh in scene.stream.find_children("*", "GeometryInstance3D", true, false):
				mesh.visibility_range_end = 0
		else:
			scene.zoom = zoom
			# Settle the lift at this location before capturing the view.
			scene.vista.update(at,10.0)
		if name_.begins_with("tavern_") or name_.begins_with("mayor_"):
			await create_timer(.3).timeout
		for _f in 3:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var path := out_dir + name_ + ".jpg"
		img.save_jpg(path, 0.93 if name_.ends_with("_plan") else 0.88)
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("Rendered %-18s at %s  draw_calls=%d  prims=%d" % [name_, at, dc, prims])
	quit(0)
