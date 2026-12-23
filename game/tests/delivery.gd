# Apply delayed rows to the real remote skin at constant running speed.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.motion.point = Vector2(31,21)
	var row := [Vector2(22,21),Vector2.RIGHT*6,Vector2.RIGHT,100,100,0,Vector2.RIGHT,0,false,"fern",""]
	# The rest of a row as it is now (protocol.gd get_row), all of it plain.
	row.append_array([0,-1,false,0.0,"",false,0.0,false,0.0,0.0,"","","",false,"human_m",0,"",""])
	for ms in [0,50,100,150,225]:
		var actor = preload("res://companion.gd").new()
		scene.add_child(actor)
		actor.setup("Thorn",row)
		var rng := RandomNumberGenerator.new()
		rng.seed = 44
		var last := -1
		var stalls := 0
		var peak := 0.0
		var queued := []
		for t in 180:
			if t%3==0 and (not ms or rng.randf()>.03):
				var delay := maxi(0,roundi(ms*.03+rng.randf_range(-1.2,1.2))) if ms else 0
				queued.append([t+delay,t])
			for packet in queued.duplicate():
				if packet[0]<=t:
					if packet[1]>last:
						last = packet[1]
						var sample := row.duplicate()
						sample[0].x += last*.1
						actor.receive(sample,last)
					queued.erase(packet)
			if last>=0:
				var before: Vector2 = actor.point
				actor.animate(scene,1./60)
				if t>=30:
					var distance := before.distance_to(actor.point)
					stalls += int(distance<.001)
					peak = maxf(distance,peak)
		print("Remote ",ms," stalls ",stalls," peak step ",peak)
		actor.free()
	var replicas := []
	for count in [1,4,9,19,49,99]:
		while replicas.size()<count:
			var actor = preload("res://companion.gd").new()
			scene.add_child(actor)
			actor.setup("Thorn",row)
			replicas.append(actor)
		var costs := []
		for t in 45:
			var sample := row.duplicate()
			sample[0].x += t*.1
			var start := Time.get_ticks_usec()
			for actor in replicas:
				if t%3==0:
					actor.receive(sample,t+count*60)
				actor.animate(scene,1./60)
			if t>4:
				costs.append(Time.get_ticks_usec()-start)
		costs.sort()
		print("Skins ",count," median us ",costs[20]," p95 ",costs[38])
	quit()
