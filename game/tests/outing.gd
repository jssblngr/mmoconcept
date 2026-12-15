extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 12
	print("Obstacles ",scene.motion.obstacles.size()," ",str(scene.motion.obstacles).sha256_text())
	var stops := {"start":[50,22,18],"yard":[56,22,11],"den":[53,36,11],"span":[50,55,18],"grove":[50,74,18],"west":[16,73,18]}
	for place in stops:
		var p = stops[place]
		scene.motion.point = Vector2(p[0],p[1])
		scene.zoom = p[2]
		scene.present(Vector2.ZERO,.016)
		for i in 3:
			await RenderingServer.frame_post_draw
		print(place," draws / primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		root.get_texture().get_image().save_png("user://"+place+".png")
	quit()
