# Fixed input samples for visual review. Disk writes excluded from frame timing.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	print("Obstacles ", scene.motion.obstacles.size(), " ", str(scene.motion.obstacles).sha256_text())
	for i in 6:
		await RenderingServer.frame_post_draw
	var elapsed := 0
	var frames := []
	for i in 36:
		scene.zoom = 11 if i < 12 else (18 if i < 24 else 22)
		if i % 12 == 0:
			scene.motion.point = Vector2(50.45,25)
			scene.motion.velocity = Vector2.ZERO
		var start := Time.get_ticks_usec()
		for tick in 9:
			var p: Vector2 = scene.motion.point
			scene.fight.step(Vector2(0,1), true, 1.0/60)
			scene.present(scene.motion.point-p, 1.0/60)
		await RenderingServer.frame_post_draw
		elapsed += Time.get_ticks_usec()-start
		frames.append(root.get_texture().get_image())
	print("Mean sampled frame ms ", elapsed/36000.0)
	for i in frames.size():
		if frames[i].save_png("user://walk%02d.png" % i) != OK:
			quit(1)
			return
	# Continue out of the last pass into the first contact. Separate from timing.
	scene.zoom = 18
	scene.fight.rng.seed = 123
	for i in 16:
		for tick in 4:
			var p: Vector2 = scene.motion.point
			var heading := p.direction_to(scene.fight.at_den("ReedSouth").point)
			scene.fight.step(heading,true,1.0/60)
			scene.present(scene.motion.point-p,1.0/60)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("user://fight%02d.png" % i) != OK:
			quit(1)
			return
	quit()
