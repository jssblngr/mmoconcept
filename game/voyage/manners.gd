extends RefCounted

# What people aboard do with themselves (0.58): turn their heads to whoever
# they are talking to, bend to see under a hood, and eat and drink. Laid over
# the painted clips by traveler.gd (acting), before the cloth is worked out, so
# a hood or a cape follows. Only a picture.

const Forge = preload("res://world/pieces/forge.gd")
const TURN := 1.05          # how far a head goes round
const NOD := .42

var gaze = null             # Vector3 in the world they are looking at, or null
var lean := 0.0             # radians forward from the hips
var holds := ""             # "", "mug" or "bread", in the left hand
var every := 7.0            # seconds from one mouthful to the next
var time := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _lean := 0.0
var _hand: BoneAttachment3D

# Turn bone b by q, given in the figure's own space, about its joint.
static func swing(s: Skeleton3D,b: int,q: Quaternion):
	var parent := s.get_bone_parent(b)
	var frame := s.get_bone_global_pose(parent).basis.orthonormalized() if parent>=0 else Basis.IDENTITY
	var now := s.get_bone_global_pose(b).basis.orthonormalized()
	s.set_bone_pose_rotation(b,(frame.inverse()*Basis(q)*now).get_rotation_quaternion())

func act(actor,dt: float):
	time += dt
	var s: Skeleton3D = actor.skeleton
	var head := s.find_bone("Head")
	var yaw := 0.0
	var pitch := 0.0
	if gaze!=null:
		var eye: Vector3 = actor.global_transform*(actor.model.transform*(s.get_bone_global_pose(head).origin))
		var to: Vector3 = actor.global_basis.inverse()*(gaze-eye)
		if to.length()>.05:
			yaw = clampf(atan2(-to.x,-to.z),-TURN,TURN)
			pitch = clampf(atan2(to.y,Vector2(to.x,to.z).length()),-NOD,NOD)
	var ease := 1.0-exp(-dt*5.0) if dt>0 else 1.0
	_yaw = lerp_angle(_yaw,yaw,ease)
	_pitch = lerpf(_pitch,pitch,ease)
	_lean = lerpf(_lean,lean,1.0-exp(-dt*3.5) if dt>0 else 1.0)
	if _lean>.002:
		swing(s,s.find_bone("Chest"),Quaternion(Vector3.RIGHT,-_lean))
	swing(s,head,Quaternion(Vector3.UP,_yaw)*Quaternion(Vector3.RIGHT,_pitch+_lean*.7))
	if holds:
		var turn := fposmod(time,every)
		mouthful(s,head,smoothstep(0.0,.55,turn)*(1.0-smoothstep(1.35,1.95,turn)))

# The left hand comes up to the mouth and goes down again.
func mouthful(s: Skeleton3D,head: int,amount: float):
	if amount<=.001:
		return
	var arm := s.find_bone("ArmL")
	var elbow := s.find_bone("ElbowL")
	var hand := s.find_bone("HandL")
	var face := s.get_bone_global_pose(head)
	var mouth: Vector3 = face.origin+Vector3(-.02,.045,-.17)
	swing(s,arm,Quaternion(Vector3.RIGHT,.42*amount))
	var from := s.get_bone_global_pose(elbow).origin
	var now := (s.get_bone_global_pose(hand).origin-from).normalized()
	var goal := (mouth-from).normalized()
	if now.dot(goal)<.9999:
		swing(s,elbow,Quaternion.IDENTITY.slerp(Quaternion(now,goal),amount*.92))
	if holds=="mug":
		swing(s,hand,Quaternion(Vector3.RIGHT,.5*amount))

# Put what they hold into the left hand, at the middle of the palm.
func give(actor,what: String,size: float):
	holds = what
	if _hand:
		_hand.queue_free()
		_hand = null
	if not what:
		return
	_hand = BoneAttachment3D.new()
	actor.skeleton.add_child(_hand)
	_hand.bone_name = "HandL"
	var f := Forge.new(5)
	if what=="mug":
		f.stick(Vector3(0,-.055,0),Vector3(0,.055,0),.042,.039,Color("8a6844"),9)
		f.stick(Vector3(0,.055,0),Vector3(0,.066,0),.039,.028,Color("ded3b4"),9)
		f.stick(Vector3(0,-.030,0),Vector3(0,-.022,0),.0445,.0445,Color("3a3431"),9)
		f.stick(Vector3(0,.030,0),Vector3(0,.038,0),.0425,.0425,Color("3a3431"),9)
	else:
		f.stick(Vector3(-.05,0,0),Vector3(-.015,.004,0),.020,.036,Color("b07a3c"),8)
		f.stick(Vector3(-.015,.004,0),Vector3(.030,.004,0),.036,.033,Color("b98444"),8)
		f.stick(Vector3(.030,.004,0),Vector3(.032,.004,0),.030,.029,Color("e2cfa0"),8)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .8
	var item := MeshInstance3D.new()
	item.mesh = f.finish(look)
	_hand.add_child(item)
	item.position = Vector3(0,-.085,-.030)*size
	item.scale = Vector3.ONE*lerpf(1.0,size,.6)
