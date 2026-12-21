# Visual spring in traveller space. X is lateral sway, Y twist, Z trailing lift.
# Only the loose cloth responds. A rig supplies the shoulder and stride motion.
extends RefCounted

var swing := Vector3.ZERO
var rate := Vector3.ZERO
var previous := Vector3.ZERO

func reset():
	tracking = false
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

# The clasp and neckline stay on the rig. The outer shoulder folds have
# shorter travel than the back panel. Bake the masks once per garment.
static func mask(p: Vector3) -> float:
	var outer := smoothstep(.125,.285,absf(p.x))
	var shoulder := outer*smoothstep(1.53,1.29,p.y)*smoothstep(.92,1.12,p.y)
	var back := smoothstep(.04,.205,p.z)*smoothstep(1.46,.87,p.y)
	if maxf(shoulder,back)<.01:
		return 1.
	if back>shoulder:
		return .66+.30*back
	return (.33 if p.x>0 else 0.)+.30*shoulder

static func mark(piece: Array):
	var colors: PackedColorArray = piece[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
	for i in points.size():
		colors[i].a = mask(points[i])
	piece[Mesh.ARRAY_COLOR]=colors

var folds := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var speeds := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var last_arm := Vector2.ZERO
var tracking := false
const PARAMS := [&"cloth_left",&"cloth_right",&"cloth_back"]

func apply(outfit: MeshInstance3D, rig: Skeleton3D, dt: float, amount: float):
	var arms := Vector2(rig.get_bone_pose_rotation(rig.find_bone("ArmR")).x,
		rig.get_bone_pose_rotation(rig.find_bone("ArmL")).x)
	var valid := dt>0 and dt<=.16 and tracking
	var change := (arms-last_arm)/dt if valid else Vector2.ZERO
	last_arm=arms
	tracking=true
	var steps := maxi(1,ceili(dt*100.)) if valid else 1
	var h := dt/steps
	for i in 3:
		var target := Vector3.ZERO
		if i==2:
			target = Vector3(swing.x*.30,swing.z*.09,swing.z*.19)*amount
		else:
			var side := -1. if i==0 else 1.
			var trail := clampf(change[i]*.0025,-.013,.013)
			target = Vector3(swing.x*.08,absf(trail)*.46+swing.z*.026,trail+swing.z*.04+side*swing.y*.054)
		var pos: Vector3 = folds[i]
		var speed: Vector3 = speeds[i]
		var stiffness := 125. if i==2 else 330.
		var damping := 18. if i==2 else 28.
		for step in steps:
			speed+=((target-pos)*stiffness-speed*damping)*h
			pos+=speed*h
		if not valid or (target==Vector3.ZERO and pos.length_squared()<1e-9 and speed.length_squared()<1e-7):
			pos=Vector3.ZERO
			speed=Vector3.ZERO
		if folds[i]!=pos:
			outfit.set_instance_shader_parameter(PARAMS[i],pos)
		folds[i]=pos
		speeds[i]=speed
