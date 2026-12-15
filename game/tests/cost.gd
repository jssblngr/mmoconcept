# Run headless. Includes simulation and pose submission, excludes drawing.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var samples := []
	for i in 640:
		var start := Time.get_ticks_usec()
		scene.fight.step(Vector2.ZERO,true,1.0/60)
		scene.present(Vector2.ZERO,1.0/60)
		if i>=40:
			samples.append(Time.get_ticks_usec()-start)
	samples.sort()
	print("Models ",scene.creatures.size()," median us ",samples[300]," p95 us ",samples[570])
	quit()
