extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 12
	print("Obstacles ",scene.motion.obstacles.size()," ",str(scene.motion.obstacles).sha256_text())
	scene.book.rolls.seed = 23
	var stops := {"start":[50,22,18],"yard":[56,22,11],"pack":[54,22,11],"den":[52,36,11],"span":[50,55,18],"grove":[50,74,18],"west":[16,73,18]}
	for place in stops:
		var p = stops[place]
		scene.motion.point = Vector2(p[0],p[1])
		scene.zoom = p[2]
		if place=="pack":
			scene.reward(scene.Encounter.FORMS.rat,scene.motion.point)
			scene.collect()
			scene.book.add("tide")
			scene.book.change("tide",false)
			scene.equip()
			scene.open_bag()
			print("Panel ",scene.panel.position," Action ",scene.action.position)
		if place=="den":
			scene.open_bag()
			scene.reward(scene.Encounter.FORMS.bristleback,scene.motion.point)
			scene.collect()
			scene.book.add("crown")
			scene.book.change("crown",false)
			scene.equip()
			scene.fight.message_time=0
		scene.present(Vector2.ZERO,.016)
		for i in (12 if place=="start" else 4):
			await RenderingServer.frame_post_draw
		print(place," draws / primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		root.get_texture().get_image().save_png("user://"+place+".png")
	quit()
