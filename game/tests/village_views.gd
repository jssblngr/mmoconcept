extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 15
	print("Obstacles ",scene.motion.obstacles.size()," ",str(scene.motion.obstacles).sha256_text())
	var stops := {"home":[50,22,18],"common":[31,20.7,19],"inn":[30.65,24,11],"loom":[22,21,11],"lane":[39,20,11],"bell":[31,17,13],"host":[29.55,24.15,11],"market":[40,22,11]}
	for place in stops:
		var p = stops[place]
		scene.motion.point = Vector2(p[0],p[1])
		scene.zoom = p[2]
		scene.present(Vector2.ZERO,.016)
		if place=="loom": scene.converse("loom")
		if place=="lane": scene.talk.hide()
		if place=="host": scene.converse("host")
		if place=="market": scene.converse("factor")
		scene.update_actions(0)
		for i in (12 if place=="home" else 4):
			await RenderingServer.frame_post_draw
		print(place," draws / primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		root.get_texture().get_image().save_png("user://"+place+".png")
	quit()
