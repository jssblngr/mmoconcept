# Frame pacing: run with a fixed frame rate that differs from the 60 Hz
# simulation, as on a Mac drawing 70-80 frames a second, and check that the
# camera and the character move evenly every frame instead of pausing.
# Then check the server against bursty input, as a 75 FPS client sends it:
# walking straight must never need a correction.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 75 -s tests/smooth.gd
extends SceneTree

const World = preload("res://world.gd")
const Prediction = preload("res://prediction.gd")

var failures := 0
var scene
var steps: Array[float] = []
var drift: Array[float] = []
var last := Vector3.INF
const Probe = preload("res://tests/smooth_probe.gd")

func check(ok: bool, description: String):
	if not ok:
		failures += 1
		printerr("FAIL ", description)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	run.call_deferred()

func sample():
	var eye: Vector3 = scene.camera.global_position
	var body: Vector3 = scene.hero.get_global_transform_interpolated().origin
	if last!=Vector3.INF:
		steps.append(eye.distance_to(last))
		drift.append((eye-body).length())
	last = eye

func run():
	await physics_frame
	check(physics_interpolation,"client smooths between simulation steps")
	# Open ground with a clear path toward the headless cursor (upper left).
	scene.motion.point = Vector2(100,10)
	scene.following = true
	for i in 20:
		await process_frame
	# Sample what is about to be drawn, after every other _process has run.
	var probe := Node.new()
	probe.process_priority = 1000
	probe.set_script(Probe)
	probe.set_meta("sample",sample)
	root.add_child(probe)
	for i in 150:
		await process_frame
	probe.queue_free()
	var fps := Engine.get_frames_per_second()
	var sorted := steps.duplicate()
	sorted.sort()
	var low: float = sorted[sorted.size()/20]
	var high: float = sorted[sorted.size()*19/20]
	var mean := 0.0
	for s in steps:
		mean += s/steps.size()
	var held := steps.filter(func(s): return s<mean*.25).size()
	print("frames %d  mean step %.4f m  5th %.4f  95th %.4f  held frames %d  eye-body spread %.5f m  fps %.0f" % [steps.size(),mean,low,high,held,drift.max()-drift.min(),fps])
	check(mean>.02,"character kept walking during the sample")
	check(held==0,"no frame repeats the previous camera position")
	check(low>mean*.6 and high<mean*1.4,"camera steps are even from frame to frame")
	check(drift.max()-drift.min()<.002,"camera stays locked to the drawn character")
	bursts()
	print("smooth failures: ",failures)
	quit(failures)

# Inputs leave the client one per tick but arrive one or two ticks late, so
# some server ticks receive two and others none.
func bursts():
	scene.set_physics_process(false)
	var world = World.new(scene.motion)
	world.join("Mara",2)
	var a = world.people.Mara
	var prediction = Prediction.new()
	prediction.accept(scene.fight,world.snapshot(),"Mara")
	var lag := [1,1,2,1,2,2,1,1,2,1]
	var sent := []
	var worst := 0.0
	var corrections := 0
	var start: Vector2 = scene.fight.motion.point
	for t in 180:
		var heading := Vector2.RIGHT if t<120 else Vector2(1,1).normalized()
		prediction.predict(scene.fight,heading,true)
		sent.append([t+lag[t%lag.size()],prediction.sequence,heading])
		while sent and sent[0][0]<=t:
			var input = sent.pop_front()
			world.steer(a,input[1],input[2],true)
		world.step()
		if t%3==2:
			prediction.accept(scene.fight,world.snapshot(),"Mara")
			if t<120:
				worst = maxf(worst,prediction.correction)
			if prediction.correction>.01:
				corrections += 1
	print("bursty input: straight worst correction %.4f m, corrections over 1 cm %d, walked %.1f m" % [worst,corrections,start.distance_to(scene.fight.motion.point)])
	check(start.distance_to(scene.fight.motion.point)>8,"walked during the burst check")
	check(worst<.005,"straight walking needs no correction under bursty input")
	check(a.simulated>=prediction.sequence-2 and a.simulated<=prediction.sequence,"server acknowledges the inputs it used")
