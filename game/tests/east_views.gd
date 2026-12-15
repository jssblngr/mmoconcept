extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 80
	scene.book.practice = 10
	scene.book.reviewing = "Healer"
	scene.book.choose("Healer")
	scene.refresh()
	scene.fight.player.facing = Vector2(.5,-.866)
	for shot in [
			["road",35,7,18],["gullcross",35,-26,18],["quay",13,-26,22],
			["farm",94,-21,22],["cart",142,-45,15],["pump",174,-11,20],["willow",173,-46,19],
			["gap",219,-33,16],["madder",246,-27,11],["hood",32,21,11]]:
		scene.zoom = shot[3]
		scene.survey(shot[0]!="hood")
		scene.motion.point = Vector2(shot[1],shot[2]+(scene.motion.SOUTH if shot[2]<0 else 0))
		if shot[0]=="hood":
			for id in ["fern","surf","oat"]:
				scene.book.add(id)
				scene.book.change(id,false)
			scene.book.hood = true
			scene.panel.selected = "fern"
			scene.refresh()
			scene.open_bag()
		scene.present(Vector2.ZERO,0)
		for i in 3:
			scene.present(Vector2.ZERO,1./60)
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+shot[0]+".png")
		print(shot[0]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
