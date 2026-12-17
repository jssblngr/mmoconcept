# Run with a graphical display, after project import. Saves to user://.
# The Poly Haven workshop props (0.40.1) beside the workshop's existing rocks
# and trees in the real west region, at play zoom 18 and at the closest, 11.
# The props are added to a running copy of the world only: no tile changes.
# Add -- shelf for the shelf viewer (props/_shelf.tscn) from the play camera.
#   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/props_views.gd
extends SceneTree

# Open grass on the Highsward, north of the East Road.
const SPOT := Vector2(744.0,700.0)
# [prop, metres east, metres north, turn in degrees]
const LAYOUT := [
	# The workshop's own (0.38b-0.38c), at the back.
	["rocks/boulder",-8.0,7.0,0],["trees/pine",-3.5,9.0,0],["rocks/shale_round",1.5,7.5,40],
	["trees/fir",6.5,9.5,0],["walls/drystone",11.0,6.5,0],
	# The Poly Haven props.
	["rocks/mossy_rock_a",-10.0,2.5,20],["rocks/rock_face_b",-5.5,3.5,0],["rocks/pitted_boulder",-1.5,3.5,0],
	["rocks/mossy_rock_e",-7.5,-1.5,0],["wood/stump_a",2.5,2.5,0],["wood/log_fallen",7.0,3.0,15],
	["wood/branches",4.5,-0.5,60],["plants/fern_a",-3.5,-1.5,0],["plants/fern_c",-2.2,-2.8,40],
	["plants/shrub_a",0.5,-3.0,0],["plants/grass_clump_a",2.0,-1.0,0],["plants/dandelions",-0.8,-1.6,0],
	["goods/barrel_a",5.5,-3.0,0],["goods/wine_barrel",6.4,-3.6,0],["goods/crate_b",8.0,-2.6,70],
	["goods/bucket_b",4.8,-4.2,0],["goods/chest",9.8,-1.0,-20],["goods/lantern",7.2,-1.6,0],
]

func _initialize():
	capture.call_deferred()

func settle(scene,frames := 20):
	scene.sync_view()
	for i in frames:
		await RenderingServer.frame_post_draw

func capture():
	if "shelf" in OS.get_cmdline_user_args():
		await shelf()
		quit()
		return
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await settle(scene,12)
	scene.set_physics_process(false)
	scene.motion.point = scene.motion.resume(SPOT)
	scene.stream.update(scene.motion.point)
	var placed := 0
	for item in LAYOUT:
		var p: Vector2 = scene.motion.point+Vector2(item[1],item[2])
		var prop: Node3D = load("res://props/%s.tscn" % item[0]).instantiate()
		scene.add_child(prop)
		prop.position = scene.land.at(p.x,p.y)
		prop.rotation_degrees.y = item[3]
		placed += 1
	print("Placed %d props around %s" % [placed,scene.motion.point])
	for zoom in [18.0,11.0]:
		scene.zoom = zoom
		await settle(scene,30)
		await RenderingServer.frame_post_draw
		var path := "user://props-zoom%d.png" % zoom
		root.get_texture().get_image().save_png(path)
		print("draw calls %d, primitives %d -> %s" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),ProjectSettings.globalize_path(path)])
	quit()

func shelf():
	var scene: Node3D = load("res://props/_shelf.tscn").instantiate()
	root.add_child(scene)
	for i in 6:
		await RenderingServer.frame_post_draw
	scene.zoom = 24.0
	scene.focus = Vector3(12,0,scene.rows.get("wood",0.0)+2.0)
	scene.place_camera()
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://props-shelf.png")
	print("shelf -> ",ProjectSettings.globalize_path("user://props-shelf.png"))
	scene.free()
