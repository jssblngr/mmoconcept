# 0.40 renders for review: the lagoon in each state at play zoom, and two
# hidden teachers' places. Needs a display (Xvfb works); writes PNGs to
# user://. Not a pass/fail suite.
# godot -s tests/lagoon_views.gd   (with XDG_DATA_HOME set to a scratch dir)
extends SceneTree

const Residents = preload("res://residents.gd")

var scene

func _initialize():
	run.call_deferred()

func settle(frames:=24):
	for i in frames:
		var p: Vector2 = scene.motion.point
		scene.fight.step(Vector2.ZERO,false,1.0/60)
		scene.tide(Vector2.ZERO,1.0/60)
		scene.present(scene.motion.point-p,1.0/60)
		await RenderingServer.frame_post_draw

func shot(name: String):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("user://%s.png" % name)!=OK:
		quit(1)

func stand(at: Vector2):
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.sync_view()

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.zoom = 18
	await settle(6)
	var l = scene.lagoon
	var way: Dictionary = scene.motion.map.ways.filter(func(w): return w.site=="lagoon")[0]
	var centre: Vector2 = way.a.lerp(way.b,.35)
	# 1 At rest, from the shore end of the causeway.
	stand(centre)
	await settle(40)
	await shot("lagoon1_rest")
	# 2 One stone pressed (the helper stands on the west stone).
	scene.helper_at = l.stones[0]
	stand(l.stones[0]+Vector2(2.5,-2))
	await settle(60)
	await shot("lagoon2_one_stone")
	# 3 Both pressed: the hero on the east stone; the water stirs.
	stand(l.stones[1])
	await settle(50)
	await shot("lagoon3_both_stirring")
	# 4 Open: the stepping stones rise.
	await settle(150)
	stand(centre)
	await settle(30)
	await shot("lagoon4_open")
	# 5 Set: a Healer's touch on the spring lights it.
	scene.lagoon.set_left = 60
	stand(l.spring+Vector2(0,-2.2))
	await settle(60)
	await shot("lagoon5_spring_set")
	# 6 On the islet with the tidekeeper.
	stand(Residents.PEOPLE.tidekeeper.place+Vector2(0,-2.5))
	await settle(40)
	await shot("lagoon6_islet")
	# Two hidden teachers' places.
	scene.helper_at = Vector2.INF
	for id in ["raiser","pathfinder","unweaver"]:
		stand(Residents.PEOPLE[id].place+Vector2(0,-3))
		await settle(60)
		await shot("hidden_"+id)
	quit()
