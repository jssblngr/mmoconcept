# Compare the playable V views in a fixed pose.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 15
	for i in 60:
		scene.fight.step(Vector2.ZERO,false,1./60)
		scene.present(Vector2.ZERO,1./60)
	var key := InputEventKey.new()
	key.keycode = KEY_V
	key.pressed = true
	for view in [["square",31,20.7,19],["arch",50,22,18],["rats",56,22,11]]:
		if "--detail" in OS.get_cmdline_user_args():
			break
		scene.motion.point = Vector2(view[1],view[2])
		scene.zoom = view[3]
		for angle in ([0,30,45] if view[0]!="rats" else [0,30]):
			while scene.VIEWS[scene.view_index]!=angle:
				scene._unhandled_input(key)
			scene.present(Vector2.ZERO,.016)
			for i in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://%s%d.png"%[view[0],angle])
	scene.camera.rotation_degrees = Vector3(-scene.motion.PITCH,0,0)
	scene.hud.hide()
	scene.bag_button.hide()
	scene.creatures[2].rotation.y = 1.2
	scene.motion.point = scene.fight.at_den("HoltSouth").point
	scene.zoom = .95
	scene.sync_view()
	scene.camera.position.y -= .76
	scene.hero.hide()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://rat-detail.png")
	quit()
