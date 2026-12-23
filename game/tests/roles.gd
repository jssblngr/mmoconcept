# Stage production snapshots with a server-owned wound and continuous care.
extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "client" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func capture(label):
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://"+label+".png")

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var net = scene.net
	net.set_physics_process(false)
	preload("res://training.gd").CHAMPION.ranks = 0  # teachers.gd tests this
	var world = net.World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	var a = world.people.Mara
	var b = world.people.Thorn
	a.book.visits.append(a.book.RAW_STONE)
	# Beside Sella in the west region (0.38c), then out on the open green.
	var sella: Vector2 = preload("res://residents.gd").PEOPLE.care.place+Vector2(1.45,-.7)
	var varn: Vector2 = preload("res://residents.gd").PEOPLE.hollow.place+Vector2(-1.25,0)
	var open: Vector2 = preload("res://tests/places.gd").OPEN
	for g in [a,b]:
		g.book.learn(g.fight.FORMS.rat)
		# Sella makes Healers and Varn Fighters (0.48).
		var who := "care" if g==a else "hollow"
		g.fight.motion.point = sella if g==a else varn
		world.action(g,1,"meet",who,"")
		world.action(g,2,"answer",who,"Healer" if g==a else "Fighter")
	b.fight.motion.point = sella+Vector2(1.8,1)
	net.update_record(a.book.record(),[],{},"")
	net.snapshot(world.snapshot())
	scene.present(Vector2.ZERO,1./60)
	scene.talk.begin("care",scene.book)
	scene.apply_answer(world.action(a,3,"answer","care","Healer"))
	scene.present(Vector2.ZERO,1./60)
	await capture("choice")
	net.online = false
	scene.talk.hide()
	net.online = true
	b.fight.motion.point = varn
	world.action(b,3,"answer","hollow","pledge Fighter")
	world.action(a,4,"answer","care","pledge Healer")
	b.book.add("fern")
	b.book.change("fern",false)
	a.fight.motion.point = open
	b.fight.motion.point = open+Vector2(1.9,.4)
	b.fight.player.facing = Vector2.LEFT
	net.update_record(a.book.record(),[],{},"")
	for i in 150:
		if i==24:
			b.fight.player.health = 51
			a.fight.player.health = 72
		if i==95:
			world.action(a,5,"mend","","on")
		world.steer(a,i+1,a.fight.motion.point.direction_to(b.fight.motion.point),i>=24)
		world.step()
		net.snapshot(world.snapshot())
		net.prediction.offset = Vector2.ZERO
		for other in net.others.values():
			other.animate(scene,1./60)
		var here: Vector2 = scene.motion.point+net.prediction.offset
		scene.present(here-net.previous,1./60)
		net.previous = here
		if i==90:
			await capture("contact")
			if not scene.hero.halo.visible or not net.others.Thorn.halo.visible or scene.fight.care.self_active:
				quit(1)
				return
		if i==23:
			await capture("roles")
			if net.others.Thorn.bar.visible:
				quit(1)
				return
	net.update_record({},a.fight.events,{},"")
	scene.present(Vector2.ZERO,1./60)
	await capture("mend")
	if not net.others.Thorn.bar.visible or net.others.Thorn.filled<=0 or not scene.fight.care.self_active:
		quit(1)
		return
	for i in 30:
		world.steer(a,151+i,Vector2.ZERO,false)
		world.step()
		net.snapshot(world.snapshot())
		net.others.Thorn.animate(scene,1./60)
		scene.present(Vector2.ZERO,1./60)
	await capture("self")
	if not scene.hero.halo.visible or net.others.Thorn.halo.visible:
		quit(1)
		return
	# Turn together into a real bite and swing out on the east field.
	scene.zoom = 11
	scene.age = 40
	var foe = world.habitat.at_den("FarmEdge")
	foe.home = Vector2(750,680)
	foe.point = foe.home
	b.fight.motion.point = foe.point+Vector2.LEFT*1.25
	a.fight.motion.point = b.fight.motion.point+Vector2.LEFT*.81
	b.book.hood = true
	b.fight.rng.seed = 123
	for i in 73:
		world.steer(a,181+i,Vector2.RIGHT,true)
		world.steer(b,i+1,Vector2.RIGHT,true)
		world.step()
		net.snapshot(world.snapshot())
		net.prediction.offset = Vector2.ZERO
		net.others.Thorn.animate(scene,1./60)
		scene.present(Vector2.ZERO,1./60)
	await capture("field")
	# No ENet peer in this in-process snapshot fixture.
	net.online = false
	scene.open_bag()
	scene.present(Vector2.ZERO,1./60)
	await capture("portrait")
	print("Renders ",OS.get_user_data_dir())
	quit()
