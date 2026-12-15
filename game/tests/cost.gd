# Run headless. Includes simulation and pose submission, excludes drawing.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	for p in [Vector2(50,22),Vector2(31,21),Vector2(50,74),Vector2(21,-72),Vector2(35,scene.motion.SOUTH-26),Vector2(179,scene.motion.SOUTH-11),Vector2(217,scene.motion.SOUTH-32)]:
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
