# Reproduce with --resolution 768x432. Six fixed simulation ticks per movie frame.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.age = 15
	scene.zoom = 11
	scene.fight.rng.seed = 123
	scene.book.rolls.seed = 23
	var target := 2
	for frame in 104:
		if frame==60:
			scene.interact()
			scene.open_bag()
			print("Panel ",scene.panel.position," Action ",scene.action.position)
		if frame==65:
			scene.book.add("tide")
			scene.book.change("tide",false)
			scene.equip()
		if frame==74:
			scene.open_bag()
			for tick in 600:
				scene.fight.step(Vector2.ZERO,true,1.0/60)
			scene.motion.point = Vector2(50,36)
			scene.fight.message_time=0
			target = 0
		for i in 6:
			var p: Vector2 = scene.motion.point
			var heading := Vector2.ZERO
			if target<7:
				var enemy = scene.fight.actors[target]
				heading = p.direction_to(enemy.point)
			scene.fight.step(heading,true,1.0/60)
			if target>0 and target<7 and scene.fight.actors[target].health==0:
				target += 1
			scene.present(scene.motion.point-p,1.0/60)
		if frame==59:
			print("Next target ",target," health ",scene.fight.player.health)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("user://hunt%03d.png"%frame)!=OK:
			quit(1)
			return
	quit()
