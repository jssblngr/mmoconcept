# Visual spring in traveller space. X is lateral sway, Y twist, Z trailing lift.
# Only the loose cloth responds. A rig supplies the shoulder and stride motion.
extends RefCounted

var swing := Vector3.ZERO
var rate := Vector3.ZERO
var previous := Vector3.ZERO

func reset():
	swing = Vector3.ZERO
	rate = Vector3.ZERO
	previous = Vector3.ZERO

func advance(velocity: Vector3, yaw_rate: float, dt: float):
	# A correction or a paused frame is not a physical impulse.
	if dt<=0 or dt>.16 or velocity.length_squared()>100:
		reset()
		return
	if velocity==Vector3.ZERO and yaw_rate==0 and previous==Vector3.ZERO and swing==Vector3.ZERO:
		return
	var accel := ((velocity-previous)/dt).limit_length(14.0)
	previous = velocity
	var turn := clampf(yaw_rate,-5,5)
	var pull := Vector3(clampf(-.021*velocity.x-.002*accel.x-.012*turn,-.097,.097),
		.029*turn,clampf(.042*maxf(0,-velocity.z)+.004*accel.z+.018*absf(turn),0,.245))
	# Integrate a damped spring in short steps even on slow frames.
	var steps := ceili(dt*90)
	var h := dt/steps
	for i in steps:
		rate += ((pull-swing)*83.-rate*12.)*h
		swing += rate*h
	if velocity==Vector3.ZERO and pull==Vector3.ZERO and swing.length_squared()<1e-9 and rate.length_squared()<1e-7:
		reset()
