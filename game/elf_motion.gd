# Solo Elves and Dwarves share Fern’s hand rig. Item-specific curls take precedence.
extends RefCounted
const DIGITS = {"Thumb":1.,"Index":.64,"Middle":.71,"Ring":.75,"Little":.79}
const Fern = preload("res://fern.gd")
var arms := []
var cut := ""
var joints := PackedInt32Array()
var lag := Vector3.ZERO
var speed := Vector3.ZERO

func _init(rig: Skeleton3D, skin: Skin):
	# The two extra joints are children of Cape. Copy the pivots from
	# the imported skin once, including when returning from a body swap.
	for i in skin.get_bind_count():
		var name := skin.get_bind_name(i)
		if name not in [&"PanelL",&"PanelR"]:
			continue
		var bone := rig.find_bone(name)
		if bone<0:
			bone = rig.add_bone(name)
			var cape := rig.find_bone("Cape")
			rig.set_bone_parent(bone,cape)
			rig.set_bone_rest(bone,rig.get_bone_global_rest(cape).affine_inverse()*skin.get_bind_pose(i).affine_inverse())
		rig.reset_bone_pose(bone)
		joints.append(bone)

	for side in ["R","L"]:
		var digits := []
		var mirror := 1. if side=="R" else -1.
		var parent := Quaternion.IDENTITY
		var wrist := rig.get_bone_global_rest(rig.find_bone("Hand"+side)).origin
		var thumb := rig.get_bone_global_rest(rig.find_bone("Thumb1"+side)).origin-wrist
		var aims := [Vector3(-.004*mirror,-.053,-.055),Vector3(-.032*mirror,-.074,-.062),Vector3(-.051*mirror,-.091,-.042)]
		for digit in DIGITS:
			for joint in range(1,4):
				var key := str(digit,joint)
				var q: Quaternion = Fern.rotations[key+"R"]
				if side=="L":
					q = Quaternion(q.x,-q.y,-q.z,q.w)
				var curl: float = DIGITS[digit]
				if digit=="Thumb":
					var direction := rig.get_bone_rest(rig.find_bone("Thumb"+str(joint+1)+side)).origin if joint<3 else rig.get_bone_rest(rig.find_bone(key+side)).origin
					var goal: Vector3 = (aims[joint-1]-thumb).normalized()
					q = Quaternion(direction.normalized(),parent.inverse()*goal)
					parent = parent*q
					thumb += goal*direction.length()

				digits.append([rig.find_bone(key+side),q,curl])
		arms.append([side,rig.find_bone("Elbow"+side),rig.find_bone("Hand"+side),digits])

func apply(actor, moving: float, run: float, layer: float):
	var rig: Skeleton3D = actor.skeleton
	for arm in arms:
		var side: String = arm[0]
		var right := side=="R"
		var held: bool = not actor.blade_stowed if right else actor.stone_hand!=null and actor.stone_hand.visible
		held = held or actor.torch_hand==("Right" if right else "Left")
		if held or actor.finger_motion.has(side):
			continue
		var sign_x := 1. if right else -1.
		var elbow := rig.get_bone_pose_rotation(arm[1])
		var wrist := rig.get_bone_pose_rotation(arm[2])
		var reach := clampf((elbow.get_euler().x-.97)/.32,0.,1.)
		var lift := run*(.33-.17*reach)
		var bent := elbow*Quaternion.from_euler(Vector3(lift,sign_x*.11*run,-sign_x*.095*run))
		var neutral := Quaternion.from_euler(Vector3(-.18+.06*run,sign_x*.075*run,-sign_x*.05))
		rig.set_bone_pose_rotation(arm[1],elbow.slerp(bent,layer))
		rig.set_bone_pose_rotation(arm[2],wrist.slerp(neutral,layer))
		for joint in arm[3]:
			var curl: float = lerpf(.12,joint[2],(.22+.23*moving+.55*run)*layer)
			rig.set_bone_pose_rotation(joint[0],Quaternion.IDENTITY.slerp(joint[1],curl))


func set_cut(next: String):
	if next!=cut:
		cut=next
		lag=Vector3.ZERO
		speed=Vector3.ZERO

# Let the lower panels bend under gravity. Delay their response to stride
# and yaw around the hip, without delaying the anchored upper cloth.
func follow(actor,dt:float):
	var rig: Skeleton3D = actor.skeleton
	var angle := rig.get_bone_global_pose(actor.cape_bone).basis.get_euler()
	var lift := clampf(-angle.x,0.,.96)
	var target := Vector3(lift,angle.y,angle.z)
	var blend := clampf(actor.cape_amount,0.,1.)*(1.-smoothstep(.0,.12,actor.fallen))
	if dt<=0. or dt>.16 or blend==0.:
		lag = target
		speed = Vector3.ZERO
	else:
		var steps := ceili(dt*90.)
		var h := dt/steps
		for i in steps:
			speed += ((target-lag)*134.-speed*17.)*h
			lag += speed*h
	var bend := clampf(.245*lift+.37*(lift-lag.x),-.10,.285)
	var twist := clampf(.43*angle_difference(angle.y,lag.y),-.14,.14)
	var sway := clampf(.50*(lag.z-angle.z),-.085,.085)
	for i in joints.size():
		var side := -1. if i==0 else 1.
		var bias := side*clampf(.36*twist+.012*lift,-.045,.045) if cut=="Stars" else 0.
		var correction := Vector3(bend+bias,twist,sway)
		rig.set_bone_pose_rotation(joints[i],Quaternion.from_euler(correction*blend))
