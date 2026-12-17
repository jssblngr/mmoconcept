# Fixed-step gameplay preview. Render at 15 frames per simulated second.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.fight.rng.seed = 123
	scene.following = true
	scene.zoom = 11
	for frame in 135:
		for tick in 4:
			var p: Vector2 = scene.motion.point
			var direction := Vector2.DOWN*.22
			if frame >= 24:
				direction = Vector2.DOWN
			if frame >= 56:
				direction = p.direction_to(scene.fight.at_den("ReedSouth").point)
			if frame >= 96:
				direction = Vector2.LEFT.rotated((frame-96)*.15)*.72
			if frame >= 120:
				direction = Vector2.ZERO
			scene.fight.step(direction,true,1.0/60)
			scene.present(scene.motion.point-p,1.0/60)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("user://journey%03d.png"%frame) != OK:
			quit(1)
			return
	quit()
