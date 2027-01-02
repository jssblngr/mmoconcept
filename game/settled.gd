extends "res://voyage/manners.gd"

# Somebody on a bench, in a chair or in bed (0.125). Which spots those are is in
# data/routines.json, the last word of each. Laid over the painted clips like everything
# else in manners.gd. Only a picture: whoever lies in bed still stands at the foot of it as
# far as the server knows, so that nothing has to be able to walk onto a bed.

const Sitting = preload("res://sitting.gd")
const KINDS := ["bench","chair","bed"]
const SEAT := {"bench":.43,"chair":.53}   # how high the hips are, m
const BED := .50
const BACK := 1.50           # from the foot of the bed to where the hips lie
const DOWN := 1.1            # seconds to sit, and to get up
const INTO := 2.2            # and to lie down
var kind := "bench"
var sat := true
var _part := 0.0

static func begin(actor,what: String,already: bool):
	var it = actor.acting
	if not (it is Object and it.get_script()==load("res://settled.gd")):
		it = load("res://settled.gd").new()
		actor.acting = it
	elif it.kind!=what:
		it._part = 0.0
	it.kind = what
	it.sat = true
	if already:
		it._part = 1.0

func rise():
	sat = false

func act(actor,dt: float):
	_part = move_toward(_part,1.0 if sat else 0.0,dt/(INTO if kind=="bed" else DOWN))
	if not sat and _part<=0:
		actor.shade.position.z = 0.0
		actor.acting = null
		return
	var x := smoothstep(0.0,1.0,_part)
	actor.shade.position.z = BACK*x if kind=="bed" else 0.0
	var s: Skeleton3D = actor.skeleton
	var hips := s.find_bone("Hips")
	var stands: Vector3 = s.get_bone_rest(hips).origin
	if kind=="bed":
		lie(s,hips,stands,x)
		gaze = null
		lean = 0.0
		super(actor,dt)
		return
	# A short leg hangs, a long one is put away under the seat.
	var high: float = SEAT[kind]
	var hangs := clampf(high/maxf(stands.y,.1),.35,1.2)
	s.set_bone_pose_position(hips,Vector3(stands.x,lerpf(stands.y,maxf(high,.1),x),stands.z+.05*x))
	for side in ["L","R"]:
		var apart := .13 if side=="L" else -.10
		swing(s,s.find_bone("Thigh"+side),Quaternion(Vector3.UP,apart*x)*Quaternion(Vector3.RIGHT,lerpf(1.95,1.42,smoothstep(.45,.85,hangs))*x))
		swing(s,s.find_bone("Shin"+side),Quaternion(Vector3.RIGHT,-lerpf(1.75,1.30,smoothstep(.45,.85,hangs))*x+(.05*sin(time*1.3+(1.6 if side=="L" else 0.0)) if hangs>.8 else 0.0)*x))
	lean = .10*x
	super(actor,dt)

# On their back, with the head where the pillow is. First they sit on the edge of it.
func lie(s: Skeleton3D,hips: int,stands: Vector3,x: float):
	var down := smoothstep(.35,1.0,x)
	s.set_bone_pose_position(hips,Vector3(stands.x,lerpf(stands.y,BED,smoothstep(0.0,.45,x)),stands.z+BACK*x))
	swing(s,hips,Quaternion(Vector3.RIGHT,PI*.5*down))
	var bend := smoothstep(0.0,.4,x)*(1.0-down)
	for side in ["L","R"]:
		swing(s,s.find_bone("Thigh"+side),Quaternion(Vector3.RIGHT,1.4*bend))
		swing(s,s.find_bone("Shin"+side),Quaternion(Vector3.RIGHT,-1.3*bend))
	# A breath, and the head a little to one side.
	swing(s,s.find_bone("Chest"),Quaternion(Vector3.RIGHT,.022*sin(time*1.1)*down))
	swing(s,s.find_bone("Head"),Quaternion(Vector3.BACK if down<.5 else Vector3.UP,.22*down))
