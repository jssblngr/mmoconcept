# Apply delayed rows to the real remote skin at constant running speed.
extends SceneTree

const Shared = preload("res://shared.gd")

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
	# What a crowd costs a client each step, in a town square: first everybody shown as
	# well as can be, then as a player sees them (shared.gd look_about).
	var made := []
	for crowded in [false,true]:
		var replicas := []
		for count in [1,4,9,19,49,99]:
			while replicas.size()<count:
				var actor = preload("res://companion.gd").new()
				var from := Time.get_ticks_usec()
				scene.add_child(actor)
				actor.setup("Thorn",row)
				made.append(Time.get_ticks_usec()-from)
				replicas.append(actor)
			var costs := []
			for t in 60:
				var start := Time.get_ticks_usec()
				if crowded and t%Shared.LOOK==0:
					Shared.look_about(replicas,scene.motion.point)
				for i in replicas.size():
					if t%3==0:
						var sample := row.duplicate()
						# Every other one walks about.
						sample[0] = Vector2(23+i%10*1.6,17+i/10*1.6)+(Vector2.from_angle(t*.1+i)*1.2 if i%2 else Vector2.ZERO)
						replicas[i].receive(sample,t+count*60)
					replicas[i].animate(scene,1./60)
				if t>14:
					costs.append(Time.get_ticks_usec()-start)
			costs.sort()
			print("%s %d median us %d p95 %d" % ["Crowd" if crowded else "Skins",count,costs[22],costs[42]])
		for actor in replicas:
			actor.free()
	made.sort()
	print("Making one: median us %d, worst %d" % [made[made.size()/2],made[-1]])
	quit()
