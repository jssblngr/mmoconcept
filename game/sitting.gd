extends "res://voyage/manners.gd"

# Somebody sitting on the ground with a hot cup (0.62, Tovin). Laid over the
# painted clips like everything else in manners.gd, before the cloth is worked
# out, so that a cloak comes down with them. Only a picture: folk.gd says who
# is sitting.

const SEAT := .06            # how high the hips are then, m, for a tall figure
const DOWN := 1.1            # seconds to sit, and to get up
var sat := false
var asleep := false
var idle := false            # nothing in their hands (soak.gd)
var shiver := 0.0            # 0 warm, 1 as cold as it gets
var _part := 0.0

func begin(actor):
	every = 9.0
	sat = true
	if not asleep and not idle:
		give(actor,"mug",1.0)
	actor.acting = self

# Has been here all along.
func settled():
	_part = 1.0

# Up again. Once standing, nothing is left of it.
func rise():
	sat = false

func act(actor,dt: float):
	_part = move_toward(_part,1.0 if sat else 0.0,dt/DOWN)
	if not sat and _part<=0:
		give(actor,"",1.0)
		actor.acting = null
		return
	var x := smoothstep(0.0,1.0,_part)
	var s: Skeleton3D = actor.skeleton
	var hips := s.find_bone("Hips")
	var stands: Vector3 = s.get_bone_rest(hips).origin
	s.set_bone_pose_position(hips,Vector3(stands.x,lerpf(stands.y,SEAT,x),stands.z+.10*x))
	for side in ["L","R"]:
		var apart := .16 if side=="L" else -.16
		swing(s,s.find_bone("Thigh"+side),Quaternion(Vector3.UP,apart*x)*Quaternion(Vector3.RIGHT,2.22*x))
		swing(s,s.find_bone("Shin"+side),Quaternion(Vector3.RIGHT,-1.36*x))
		var boot := s.find_bone("Boot"+side)
		if boot>=0:
			swing(s,boot,Quaternion(Vector3.RIGHT,-.80*x))
	lean = .16*x+.07*shiver
	super(actor,dt)
	if shiver>0:
		# Small and never quite even: it comes in bouts and doesn't stop between.
		var bout := .45+.55*smoothstep(-.2,.9,sin(time*.83)+.5*sin(time*2.1))
		var by := shiver*bout
		swing(s,s.find_bone("Chest"),Quaternion(Vector3.UP,.016*by*sin(time*47.0))*Quaternion(Vector3.BACK,.010*by*sin(time*61.0+1.0)))
		swing(s,s.find_bone("Head"),Quaternion(Vector3.RIGHT,.018*by*sin(time*53.0+2.0))*Quaternion(Vector3.UP,.012*by*sin(time*67.0)))
	if asleep:
		# Chin down, and a breath that lifts it a little.
		var breath := sin(time*1.15)
		gaze = null
		swing(s,s.find_bone("Head"),Quaternion(Vector3.RIGHT,-(.62+.05*breath)*x)*Quaternion(Vector3.BACK,.16*x))
		swing(s,s.find_bone("Chest"),Quaternion(Vector3.RIGHT,-(.13+.025*breath)*x))
		return
	if idle:
		return
	# The cup rests on a knee between mouthfuls.
	swing(s,s.find_bone("ElbowL"),Quaternion(Vector3.RIGHT,.75*x*(1.0-smoothstep(0.0,.55,fposmod(time,every))*(1.0-smoothstep(1.35,1.95,fposmod(time,every))))))
