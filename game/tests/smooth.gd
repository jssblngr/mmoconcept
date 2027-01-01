# Frame pacing: run with a fixed frame rate that differs from the 60 Hz
# simulation, as on a Mac drawing 70-80 frames a second, and check that the
# camera and the character move evenly every frame instead of pausing.
# Then check the server against bursty input, as a 75 FPS client sends it:
# walking straight must never need a correction. Nor when the server stands still for a
# moment now and then (server/beat.gd).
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
	settings()
	bursts()
	stalls(true)
	check(stalls(false)>=1,"which is seen where the server never comes back to it")
	loading()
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

# The engine's own smoothing of frame times takes the display for a whole number of
# pictures a second. Where that is not quite so, as at 59.9 or wherever fewer are drawn
# than the display could show, one picture every few seconds moves on by two.
func settings():
	check(ProjectSettings.get_setting("application/run/delta_smoothing")==false,"frames move on by the time they took")
	var launcher := FileAccess.get_file_as_string("res://../Kettlewick.command")
	check(launcher=="" or not "--max-fps" in launcher,"and nothing but the display holds them back")

# A server that stands still for 130 ms every second and a half, and a client that goes
# on. The engine takes two ticks a frame at most and lets go of the rest (host.gd).
const Beat = preload("res://server/beat.gd")
func stalls(comes_back: bool) -> int:
	var world = World.new(scene.motion)
	world.join("Mara",2)
	var a = world.people.Mara
	a.fight.motion.point = scene.motion.START
	var prediction = Prediction.new()
	prediction.accept(scene.fight,world.snapshot(),"Mara")
	prediction.correction = 0
	var beat := Beat.new()
	var jolts := 0
	var worst := 0.0
	var most := 0
	const STILL := 8
	var long := 300 if comes_back else 200
	for t in long:
		prediction.predict(scene.fight,Vector2.RIGHT if t/90%2==0 else Vector2.LEFT,true)
		var now := roundi((t+.5)*Beat.TICK)
		if comes_back:
			world.late = beat.late(now)
		world.steer(a,prediction.sequence,prediction.history.back()[1],true)
		if t%90>=90-STILL:
			continue
		for n in 2 if t%90==0 and t>0 else 1:
			beat.ran(now)
			world.step()
			tell(world,prediction)
		if comes_back and beat.again(now,1000):
			beat.ran(now)
			world.step()
			tell(world,prediction)
		most = maxi(most,a.pending.size())
		if prediction.correction>.01:
			jolts += 1
			worst = maxf(worst,prediction.correction)
			prediction.correction = 0
	print("a server that stands still now and then, %s: %d jolts, %.3f m at most, %d steps waiting at most" % ["and comes back to it" if comes_back else "and does not",jolts,worst,most])
	if comes_back:
		check(jolts==0,"nobody is put back for it (%d times)" % jolts)
		check(a.pending.size()<=3 and beat.late(roundi((long+.5)*Beat.TICK))<=Beat.LETS,"and nothing is left waiting (%d)" % a.pending.size())
		check(not beat.again(roundi(600*Beat.TICK),Beat.QUICK+1) and beat.late(roundi(6000*Beat.TICK))==Beat.MOST,"with too much to do it goes on slowly")
	return jolts

func tell(world,prediction):
	if world.tick%3==0:
		prediction.accept(scene.fight,world.snapshot(),"Mara")

# A game that is still loading sends nothing for a while and then much at once. What waits
# for it is gone again before anybody has taken a step, and no step is lost by it.
func loading():
	var world = World.new(scene.motion)
	world.join("Mara",2)
	var a = world.people.Mara
	a.fight.motion.point = scene.motion.START
	var prediction = Prediction.new()
	prediction.accept(scene.fight,world.snapshot(),"Mara")
	prediction.correction = 0
	var worst := 0.0
	var waited := 0
	var gone := -1
	for t in 150:
		for n in 0 if t<20 else 8 if t==20 else 1:
			var walks := t>=60
			prediction.predict(scene.fight,Vector2.RIGHT,walks)
			world.steer(a,prediction.sequence,Vector2.RIGHT,walks)
		world.step()
		tell(world,prediction)
		waited = maxi(waited,a.pending.size())
		if t==59:
			gone = a.pending.size()
		worst = maxf(worst,prediction.correction)
	print("loading: %d steps waiting at most, %d when they set off, put right by %.4f m at most" % [waited,gone,worst])
	check(gone<World.SPARE,"what came at once waits for nobody")
	check(worst<.005 and prediction.sequence-a.simulated<=World.SPARE,"and no step is lost by it")
