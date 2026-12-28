extends "res://voyage/manners.gd"

# Somebody sitting in a canoe and paddling: legs, back and both arms, laid over the
# painted clips before the cloth is worked out (traveler.gd acting), for every body
# there is. Only a picture: glide.gd says when the blade is in the water, and where.
#
# In the figure's own space ahead is -z and right is +x, with the floor of the canoe at
# its feet. Everything an arm has to reach is in lengths of that arm.

const Painted = preload("res://painted.gd")
const Glide = preload("res://canoe/glide.gd")
const WOOD := Color("a87c4c")
const DOWN := .55            # seconds to sit down, and to get up
const ARM := .515            # what traveler.gd hold_out counts in

var sat := true
var glide: Glide             # what to do with the paddle
var water := .05             # how high the lake stands over the floor
var gunwale := .31           # and the side of the canoe
var half := .36              # half its width
var duck := 0.0              # 1 bent right down, under a bridge
var paddle: Node3D
var blade := Vector3.ZERO    # the tip of it, in the world
var _part := 0.0
var _side := 1.0             # where the paddle is now, 1 right to -1 left
var _on := 1                 # which side it works on
var _strokes := 0            # how many it has done there
var _last := 0.0
var _busy := 0.0             # 0 the paddle across the knees, 1 at work
var _held := 0.0             # and still in the water, to stop
var _long := 1.4
var _for := ""               # whose length it is

func begin(actor):
	holds = "paddle"         # so that the left hand doesn't hang (traveler.gd)
	actor.acting = self
	paddle = Node3D.new()
	paddle.name = "Paddle"
	actor.add_child(paddle)
	paddle.add_child(MeshInstance3D.new())

func rise():
	sat = false

func done() -> bool:
	return not sat and _part<=0

func leave(actor):
	if is_instance_valid(paddle):
		paddle.queue_free()
	paddle = null
	if actor.acting==self:
		actor.acting = null

func act(actor,dt: float):
	time += dt
	_part = move_toward(_part,1.0 if sat else 0.0,dt/DOWN)
	var x := smoothstep(0.0,1.0,_part)
	var tall: float = actor.stature()
	var s: Skeleton3D = actor.skeleton
	var phase: float = glide.stroke
	_busy = move_toward(_busy,1.0 if glide.paddling or glide.holding or phase>0 else 0.0,dt*(3.5 if glide.paddling else 1.4))
	_held = move_toward(_held,1.0 if glide.holding and phase<=0 else 0.0,dt*3.0)
	var at_work := smoothstep(0.0,1.0,_busy)*x*(1.0-duck)
	sit(s,x,tall)
	# The shoulders go with the stroke, and the head keeps looking ahead.
	var over := change(phase,dt)
	var twist := lerpf(-.26,.30,reach(phase))*over*at_work
	var bend := (.10+.13*reach(phase)*at_work+1.05*duck)*x
	swing(s,s.find_bone("Chest"),Quaternion(Vector3.UP,twist)*Quaternion(Vector3.RIGHT,-bend))
	swing(s,s.find_bone("Head"),Quaternion(Vector3.UP,-twist*.8)*Quaternion(Vector3.RIGHT,minf(bend*.7,.35)))
	if not is_instance_valid(paddle):
		return
	paddle.visible = x>.35
	if x<=.02:
		return
	var here: Transform3D = actor.global_transform.affine_inverse()*s.global_transform
	var left := here*s.get_bone_global_pose(s.find_bone("ArmL")).origin
	var right := here*s.get_bone_global_pose(s.find_bone("ArmR")).origin
	var middle := (left+right)*.5
	var arm := s.get_bone_rest(s.find_bone("ElbowR")).origin.length()+s.get_bone_rest(s.find_bone("HandR")).origin.length()
	if _for!=actor.body:
		_for = actor.body
		cut(middle,arm)
	var way := pose(phase,over,middle,arm,at_work)
	var top: Vector3 = way[0]
	var along: Vector3 = way[1]
	var apart := arm*lerpf(.80,.56,1.0-over*over)
	# The hands change places as the paddle comes over.
	var low := smoothstep(-1.0,1.0,over)
	var resting := 1.0-at_work
	var r := lerpf(apart*low,apart*1.02,resting)
	var l := lerpf(apart*(1.0-low),apart*.06,resting)
	paddle.position = top
	paddle.basis = Basis(Quaternion(Vector3.DOWN,along))
	blade = actor.global_transform*(top+along*_long)
	grasp(actor,here,"R",top+along*r,-along,x)
	grasp(actor,here,"L",top+along*l,-along,x)
	Painted.left_fist(actor)

func sit(s: Skeleton3D,x: float,tall: float):
	var hips := s.find_bone("Hips")
	var stands: Vector3 = s.get_bone_rest(hips).origin
	s.set_bone_pose_position(hips,Vector3(stands.x,lerpf(stands.y,.15+.09*tall,x),stands.z))
	for side in ["L","R"]:
		var apart := -.05 if side=="L" else .05
		swing(s,s.find_bone("Thigh"+side),Quaternion(Vector3.UP,apart*x)*Quaternion(Vector3.RIGHT,1.86*x))
		swing(s,s.find_bone("Shin"+side),Quaternion(Vector3.RIGHT,-.80*x))
		var boot := s.find_bone("Boot"+side)
		if boot>=0:
			swing(s,boot,Quaternion(Vector3.RIGHT,-.55*x))

# A long cloak lies in the boat and not through its side. The net it hangs from
# (drape_cloth.gd) has been worked out by now, and knows nothing of a canoe.
const HEM := .07             # metres it keeps from the bark
func tuck(actor,seat: float,length: float):
	if _part<=0:
		return
	var s: Skeleton3D = actor.skeleton
	var here: Transform3D = actor.global_transform.affine_inverse()*s.global_transform
	var back := here.affine_inverse()
	var x := smoothstep(0.0,1.0,_part)
	for cloth in [actor.cape_cloth,actor.mantle_cloth]+actor.cloak_cloth:
		if not cloth:
			continue
		for i in cloth.count:
			var p: Vector3 = here*cloth.at[i]
			# Over the side it may hang out, but only from above.
			var under := smoothstep(gunwale+.24,gunwale+.06,p.y)*x
			if under<=0:
				continue
			var along := minf(absf(p.z+seat)/(length*.5),1.0)
			var wide := maxf(half*pow(1.0-pow(along,1.7),.85)-HEM,.03)
			var to := Vector3(clampf(p.x,-wide,wide),p.y,p.z)
			# The bottom is round (world/pieces/canoe.gd skin).
			var up := asin(clampf(to.x/(wide+HEM),-1,1))/(PI*.5)
			to.y = maxf(to.y,.02+gunwale*pow(absf(up),lerpf(2.5,1.3,along))+.10*smoothstep(.7,1.0,along))
			if to==p:
				continue
			p = back*p.lerp(to,under)
			cloth.at[i] = p
			s.set_bone_pose_position(cloth.bones[i],p)

# How far ahead the blade is, 1 where it goes in and 0 where it comes out.
static func reach(phase: float) -> float:
	if phase<Glide.IN:
		return 1.0
	if phase<Glide.OUT:
		return 1.0-smoothstep(Glide.IN,Glide.OUT,phase)
	return smoothstep(Glide.OUT+.04,1.0,phase)

# Which side it is on, 1 right to -1 left, and between them as it comes over the bow.
# A few strokes on one side and then on the other, as anybody does it: every stroke
# would be a blur of hands. In a turn it is the outer side. The boat goes by glide.gd,
# whose strokes these are, and minds nothing of this.
const EACH := 3              # strokes on a side
const OVER := .95            # seconds to bring it across
func change(phase: float,dt: float) -> float:
	if phase>=Glide.OUT and _last<Glide.OUT:
		_strokes += 1
		var turning: bool = glide.next_side==glide.side
		var to: int = glide.side if turning else -_on if _strokes>=EACH else _on
		if absf(glide.spin)>.25:
			to = 1 if glide.spin>0 else -1
		if to!=_on:
			_on = to
			_strokes = 0
	_last = phase
	_side = move_toward(_side,float(_on),dt*2.0/OVER)
	return sin(_side*PI*.5)

# Whether the blade is where it can pull.
func across() -> bool:
	return absf(_side)<.92

# The places the paddle goes through in one stroke: when, the hand at its top, and where
# the blade points. Right side; the left is the same mirrored.
func keys(middle: Vector3,arm: float) -> Array:
	var y := middle.y
	var z := middle.z
	var out := half+.13
	return [
		[0.0,Vector3(.10*arm,y-.02*arm,z-.62*arm),Vector3(out,water+.10,z-1.75*arm)],
		[Glide.IN,Vector3(.14*arm,y-.04*arm,z-.66*arm),Vector3(out,water-.14,z-1.60*arm)],
		[.33,Vector3(.30*arm,y-.12*arm,z-.66*arm),Vector3(out,water-.36,z-.80*arm)],
		[Glide.OUT,Vector3(.24*arm,y-.34*arm,z-.74*arm),Vector3(out+.03,water-.10,z+.10*arm)],
		[.68,Vector3(.08*arm,y-.46*arm,z-.72*arm),Vector3(out+.22,water+.24,z-.20*arm)],
		[.85,Vector3(.02*arm,y-.36*arm,z-.62*arm),Vector3(out+.16,water+.32,z-1.30*arm)]]

func pose(phase: float,over: float,middle: Vector3,arm: float,at_work: float) -> Array:
	var all := keys(middle,arm)
	var n := all.size()
	var i := n-1
	while all[i][0]>phase:
		i -= 1
	var from: float = all[i][0]
	var to: float = all[i+1][0] if i+1<n else 1.0
	var before: float = all[posmod(i-1,n)][0]-(1.0 if i==0 else 0.0)
	var after: float = all[(i+2)%n][0]+(1.0 if i+2>=n else 0.0)
	var t := (phase-from)/(to-from)
	var ends := []
	for k in [1,2]:
		ends.append((all[i][k] as Vector3).cubic_interpolate_in_time(all[(i+1)%n][k],all[posmod(i-1,n)][k],all[(i+2)%n][k],t,to-from,before-from,after-from))
	var top: Vector3 = ends[0]
	var tip: Vector3 = ends[1]
	# Held still in the water beside them.
	top = top.lerp(all[2][1],_held)
	tip = tip.lerp(all[2][2],_held)
	top.x *= over
	tip.x *= over
	# Over the bow it goes low and forward, clear of the side and of the water.
	var high := smoothstep(0.0,.5,1.0-over*over)
	top = top.lerp(Vector3(top.x,middle.y-.42*arm,middle.z-.46*arm),high)
	tip = tip.lerp(Vector3(tip.x,gunwale+.44,middle.z-2.1*arm),high)
	# Across the knees when there is nothing to do.
	var knees := maxf(middle.y-.62*arm,gunwale+.09)
	var ease := 1.0-at_work
	top = top.lerp(Vector3(-.52*arm,knees,middle.z-.66*arm),ease)
	tip = tip.lerp(Vector3(half+.75,knees-.03,middle.z-.72*arm),ease)
	return [top,(tip-top).normalized()]

# As long as it has to be for the blade to stand in the water at their side.
func cut(middle: Vector3,arm: float):
	var all := keys(middle,arm)
	_long = (all[2][2]-all[2][1]).length()
	var f := Forge.new(31)
	var neck := -_long+.46
	f.stick(Vector3(-.055,.0,0),Vector3(.055,.0,0),.017,.017,WOOD.darkened(.12),8)
	f.stick(Vector3(0,.0,0),Vector3(0,neck,0),.0155,.0165,WOOD,8)
	# The blade: two flat faces, broadest below the middle.
	var rows := [[neck+.04,.014],[neck-.06,.050],[neck-.17,.078],[neck-.30,.085],[neck-.40,.070],[-_long,.030]]
	for i in rows.size()-1:
		for z in [-1,1]:
			var a := Vector3(-rows[i][1],rows[i][0],z*.004)
			var b := Vector3(rows[i][1],rows[i][0],z*.004)
			var c := Vector3(rows[i+1][1],rows[i+1][0],z*.004)
			var d := Vector3(-rows[i+1][1],rows[i+1][0],z*.004)
			f.plate(a,b,c,d,Vector3(0,0,z),WOOD.lightened(.10 if i%2 else .05))
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .7
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	paddle.get_child(0).mesh = f.finish(look)

# One hand round the shaft there, with the thumb toward the top of it.
func grasp(actor,here: Transform3D,side: String,there: Vector3,up: Vector3,amount: float):
	var s: Skeleton3D = actor.skeleton
	var shoulder := here*s.get_bone_global_pose(s.find_bone("Arm"+side)).origin
	var elbow := here*s.get_bone_global_pose(s.find_bone("Elbow"+side)).origin
	var hand := here*s.get_bone_global_pose(s.find_bone("Hand"+side)).origin
	var long := shoulder.distance_to(elbow)+elbow.distance_to(hand)
	var back := shoulder-there
	back = (back-up*back.dot(up)).normalized()
	var goal: Vector3 = there+back*.082*float(Painted.of(actor.painted).hand)
	var out := -1.0 if side=="L" else 1.0
	# Once, and then again by as much as the fist has missed it.
	for turn in 10 if amount>=1.0 else 1:
		var way := (goal-shoulder)*ARM/long
		actor.hold_out(side,Vector3(way.x*out,way.y,way.z),Vector3(up.x*out,up.y,up.z),amount,Vector3(.6,-1,.25))
		var missed: Vector3 = there-here*(s.get_bone_global_pose(s.find_bone("Hand"+side))*(actor.fist()*Vector3(out,1,1)))
		if missed.length()<.012:
			break
		goal += missed*.6
