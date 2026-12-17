# Run headless. Includes simulation and pose submission, excludes drawing.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	# The font, Vey's door, the malt yard's street (rats), the granary farm
	# (rats), Tollboard Bridge, Iri's forest clearing and the Gloamholt nests.
	# Before 0.38c: the old town's well, Vey, the north road, the headland,
	# Gullcross, its bridge and the eastern dens.
	for p in [scene.motion.START,Vector2(226,604),Vector2(394,602),Vector2(305,880),Vector2(932,608),Vector2(1003,642),Vector2(994,836)]:
		scene.motion.point = p
		measure(scene)
	quit()

func measure(scene):
	var samples := []
	for i in 640:
		var start := Time.get_ticks_usec()
		scene.fight.step(Vector2.ZERO,true,1.0/60)
		scene.present(Vector2.ZERO,1.0/60)
		if i>=40:
			samples.append(Time.get_ticks_usec()-start)
	samples.sort()
	var nearby := 0
	for model in scene.creatures+scene.neighbors.actors.values():
		if model.visible:
			nearby += 1
	print(scene.motion.point," nearby models ",nearby," median us ",samples[300]," p95 us ",samples[570])
