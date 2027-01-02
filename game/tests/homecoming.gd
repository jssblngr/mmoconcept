extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 15
	scene.zoom = 13
	scene.motion.point = Vector2(49,21)
	scene.book.glints = 3
	for frame in 82:
		if frame==17:
			scene.stop()
			scene.converse("master")
		if frame==21:
			scene.respond("Fitness")
		if frame==30:
			scene.talk.hide()
		if frame==44:
			scene.stop()
			scene.motion.point = Vector2(29.55,24.15)
			scene.converse("host")
		if frame==55:
			scene.talk.hide()
			scene.motion.point = Vector2(22,21)
			scene.converse("loom")
		if frame==61:
			scene.book.add("fern")
		if frame==69:
			scene.open_bag()
		if frame==73:
			scene.book.change("fern",false)
			scene.equip()
		for tick in 6:
			var before: Vector2 = scene.motion.point
			var walk := frame<17 or (frame>=30 and frame<44)
			scene.fight.step(Vector2.LEFT if walk else Vector2.ZERO,true,1./60)
			scene.present(scene.motion.point-before,1./60)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://wick%03d.png"%frame)
	quit()
