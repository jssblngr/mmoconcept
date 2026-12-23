extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var actor = preload("res://traveler.gd").new()
	root.add_child(actor)
	for body in preload("res://wardrobe.gd").BODIES:
		if "--"+body in OS.get_cmdline_user_args():
			actor.set_body(body)
	for cut in ["fern","dusk"]:
		if "--"+cut in OS.get_cmdline_user_args():
			actor.dress(cut,"crown")
	if "--tide" in OS.get_cmdline_user_args():
		actor.dress("tide","crown")
	# Inspect the imported clips independently of runtime blending.
	actor.tree.active = false
	var player = actor.player

	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0,1.32,4.7)
	camera.look_at(Vector3(0,.91,0))
	camera.fov = 25
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("364749")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("adc8ee")
	env.ambient_light_energy = .61
	camera.environment = env
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-41,-42,0)
	sun.light_color = Color("ffe4b5")
	sun.light_energy = .9
	player.play("Idle")
	player.pause()
	var rear := "--rear" in OS.get_cmdline_user_args()
	var portrait := "--portrait" in OS.get_cmdline_user_args()
	if portrait:
		camera.position = Vector3(0,1.65,1.5)
		camera.look_at(Vector3(0,1.62,0))
		camera.fov = 15
	var prefix := "portrait" if portrait else "turn"
	for i in (0 if rear else 8):
		actor.rotation.y = PI + TAU*i/8
		player.seek(.4,true)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://%s%d.png"%[prefix,i])
	if portrait:
		quit()
		return
	for clip in ["Idle","Walk","Run","Swing","Hit","Fall"]:
		player.play(clip)
		player.pause()
		actor.rotation.y = 1.95 if clip != "Swing" else 2.65
		camera.position = Vector3(0,1.6,6.85) if clip == "Fall" else Vector3(0,1.5,5.75)
		camera.look_at(Vector3(0,.83,0))
		if rear:
			actor.rotation.y = 0
			camera.position = Vector3(0,3.1,2.7)
			camera.look_at(Vector3(0,1.15,0))
			camera.fov = 19
		for i in 32:
			player.seek(player.current_animation_length*i/31,true)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://%s%s%02d.png"%["rear" if rear else "",clip,i])
	quit()
