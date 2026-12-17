# Scripted production snapshots in one process for repeatable visual review.
extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	net.set_physics_process(false)
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	var a = world.people.Mara
	var b = world.people.Thorn
	a.fight.rng.seed = 123
	b.fight.rng.seed = 456
	b.book.add("fern")
	b.book.change("fern",false)
	a.fight.motion.point = Vector2(31,20.7)
	b.fight.motion.point = Vector2(33,21.3)
	a.fight.player.facing = Vector2.RIGHT
	b.fight.player.facing = Vector2.LEFT
	scene.zoom = 11
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://gate.png")
	var spider = world.habitat.at_den("ReedSouth")
	for frame in 102:
		if frame==2:
			net.hear("Mara","Walk with me to the arch?")
		if frame==9:
			net.hear("Thorn","Aye. Watch the bristles!")
		if frame==40:
			spider.point = Vector2(53.6,36)
			spider.home = spider.point
			a.fight.motion.point = spider.point+Vector2(-3,-2)
			b.fight.motion.point = spider.point+Vector2(2,-3)
			net.lobby.linger = 0
			net.lobby.redraw()
		if frame==94:
			a.fight.motion.point = Vector2(31,20.7)
			b.fight.motion.point = Vector2(33,21.3)
			scene.zoom = 16
			for who in ["Willow","Heron","Salt","Birch","Wren","Gale","Lark","Pip"]:
				world.join(who,world.people.size()+3)
				var g = world.people[who]
				g.fight.motion.point = g.fight.motion.resume(Vector2(28+(g.peer%4)*2,18+floori(g.peer/4.)*1.9))
				g.book.worn.Mantle = ["tide","fern","dusk",""][g.peer%4]
		for i in 6:
			for g in [a,b]:
				var heading := Vector2.ZERO
				if frame>=21 and frame<39:
					heading = Vector2.RIGHT*.62
				elif frame>=40 and spider.health>0 and frame<94:
					heading = g.fight.motion.point.direction_to(spider.point)
				world.steer(g,world.tick+1,heading,true)
			world.step()
			if world.tick%3==0:
				net.snapshot(world.snapshot())
			var display: Vector2 = scene.motion.point+net.prediction.offset
			for other in net.others.values():
				other.animate(scene,1./60)
			scene.present(display-net.previous,1./60)
			net.previous = display
		await RenderingServer.frame_post_draw
		if frame in [15,33,58,101]:
			print(frame," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," hp ",spider.health)
		if root.get_texture().get_image().save_png("user://common%03d.png"%frame)!=OK:
			quit(1)
			return
	quit()
