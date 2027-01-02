extends "res://voyage/manners.gd"

# How an emote looks (emotes.gd). Like everybody's manners it is laid over the painted
# clips by traveler.gd, before the cloth is worked out, so that a cape comes along. There
# are no clips for it: where the hands, the feet and the head should be is said here, in
# lengths of this body's own arms and legs, and the joints follow from that. So each is
# written once, for every body there is, and goes over whatever the legs are doing.
#
# In the figure's own space ahead is -z and right is +x. A place for a hand, and the way
# its fingers and thumb point, are for the right one. The left mirrors them.

const Emotes = preload("res://emotes.gd")
const Painted = preload("res://painted.gd")
const IN := .22              # seconds to begin one, and to be through with it
const OUT := .34
const QUICK := .14           # when something else comes between
const DOWN := .9             # to sit down, and to get up
const BEAT := .45            # of a dance, and it goes round in sixteen
const ROUND := 16

# How high the hips of each body are when it sits on the ground, in metres, so that its
# seat just touches it (tests/emotes.gd measures them).
const SEATS := {"human_m":.042,"human_f":.044,"elf_m":.025,"elf_f":.022,"dwarf_m":.045,"dwarf_f":.041,
	"halfling_m":.034,"halfling_f":.020,"zo_m":.067,"zo_f":.096,"thoom_m":.029,"thoom_f":.076,
	"fen_m":.016,"fen_f":.060,"cloaked":.070,"gamemaster":.066}
var height := -1.0           # of it, for whoever measures
# How far the nose of each body is ahead of the joint of its head, in metres, with any of
# its faces. It doesn't go by size: the Dwarf woman's is the farthest, and her arms are short.
# tests/emotes.gd measures these too.
const NOSES := {"human_m":.137,"human_f":.212,"elf_m":.200,"elf_f":.155,"dwarf_m":.137,"dwarf_f":.228,
	"halfling_m":.108,"halfling_f":.150,"zo_m":.133,"zo_f":.182,"thoom_m":.130,"thoom_f":.165,
	"fen_m":.192,"fen_f":.190,"cloaked":.14,"gamemaster":.14}
const BROW := .15            # and how far the brow is above it, on all of them

# A place to reach for is counted from the shoulder or the middle between both, in arms, or
# from the brow, in hands, because those have to cover a face. It leans with the back or the
# head, as do the ways the fingers point. Or it is a place in the figure's own space.
enum {SHOULDER,MIDDLE,BROWS,THERE}

class Arm:
	var used := false
	var from := SHOULDER
	var to := Vector3.ZERO      # out, up and ahead, in arms of .515 (traveler.gd hold_out) or in hands
	var sags := Vector3(.5,-1,.2)
	var fingers := Vector3(0,-1,0)
	var thumb := Vector3(0,0,-1)
	var curl := 0.0             # 0 an open hand, 1 a fist
	var index := -1.0           # the first finger, if it does something else
	var keeps := Vector3.ZERO   # it may stay round what it holds, which points this way

	func reach(where: int,place: Vector3,points: Vector3,thumb_: Vector3,fist:=0.0) -> Arm:
		used = true
		from = where
		to = place
		fingers = points
		thumb = thumb_
		curl = fist
		return self

class Pose:
	var bend := 0.0             # forward from the hips, radians
	var chest := Vector3.ZERO   # forward, round to the left, over to the right
	var head := Vector3.ZERO    # the same
	var hips := Vector3.ZERO    # where they go, in metres for a tall figure
	var turn := 0.0             # hips round to the left
	var spin := 0.0             # everything, round to the left
	var feet := [Vector3.ZERO,Vector3.ZERO]    # where the left and right go, likewise, outward first
	var tread := [0.0,0.0]      # and how far their toes are up
	var sits := false
	var shoulders := 0.0        # up, in metres
	var main := Arm.new()       # the better hand, the right but with a torch in it
	var other := Arm.new()
	var alone := Arm.new()      # what the better hand does instead, with a torch in the other

var stays := 0                  # what they go on with (Emotes.SIT, Emotes.DANCE), or 0
var now := 0                    # the one they are doing, or 0
var part := 0.0                 # how far they have come into what they go on with
var _stayed := 0                # which that was, while they get up again
var _since := 0.0
var _amount := 0.0
var _was := 0                   # and the one before, which is still going
var _was_since := 0.0
var _was_amount := 0.0
var _shrugged := false
var _laid := [0.0,0.0]          # the left hand and the right
var _stood := 0.0               # seconds since they were told to stand still for it
const STILL := .5               # and how long that may take: word of it may come before their last step

# What they go on with from now. settled: they have been at it all along.
func stay(n: int,settled:=false):
	if not Emotes.stays(n):
		stays = 0
		return
	if n!=stays:
		stays = n
		_stood = 0.0
	if settled:
		part = 1.0
	if settled or part<=0:
		_stayed = n

func begin(n: int):
	if not Emotes.known(n) or Emotes.stays(n):
		return
	if now:
		_was = now
		_was_since = _since
		_was_amount = _amount
	now = n
	_since = 0.0
	if Emotes.stands(n):
		_stood = 0.0
	_amount = 0.0

# At once, or nearly: a blow, a wound, a step.
func leave(gestures:=true):
	stays = 0
	if gestures and now:
		_was = now
		_was_since = _since
		_was_amount = _amount
		now = 0

func done() -> bool:
	return stays==0 and part<=0 and now==0 and _was==0 and _laid==[0.0,0.0]

# The same for all dancers on one screen, so that they keep time with each other. Pictures
# and tests say what it is.
static var clock := -1.0
static func beat() -> float:
	return (clock if clock>=0 else Time.get_ticks_msec()*.001)/BEAT

func act(actor,dt: float):
	var s: Skeleton3D = actor.skeleton
	var afoot := minf(actor.speed/.9,1.0)
	# Nobody walks on sitting, and a bow is over with the first step.
	var goes := afoot>.25
	_stood += dt
	if goes and _stood>STILL or actor.fallen>0:
		leave(actor.fallen>0 or Emotes.stands(now))
	# From one to another they come to their feet in between.
	part = move_toward(part,1.0 if stays and stays==_stayed and not goes else 0.0,dt/.25 if goes else dt/(DOWN if _stayed==Emotes.SIT else .3))
	if part<=0 and stays:
		_stayed = stays
	if now and not (goes and Emotes.stands(now)):
		_since += dt
		var left := Emotes.lasts(now)-_since
		_amount = smoothstep(0.0,IN,_since)*smoothstep(0.0,OUT,left)
		if left<=0:
			now = 0
	if _was:
		_was_since += dt
		_was_amount = move_toward(_was_amount,0.0,dt/QUICK)
		if _was_amount<=0:
			_was = 0
	# At a work, in the water of a Kettle or in a canoe the rest of them is spoken for.
	var legs: float = 0.0 if actor.acting else 1.0-afoot
	var layers := []
	if part>0 and not actor.acting:
		layers.append([_sit() if _stayed==Emotes.SIT else _dance(beat()),smoothstep(0.0,1.0,part),1.0])
	if _was:
		layers.append([pose(_was,_was_since),_was_amount,legs])
	if now:
		layers.append([pose(now,_since),_amount,legs])
	hands_free(actor,dt)
	for layer in layers:
		lay(actor,s,layer[0],layer[1],layer[2] if part<=0 else 0.0 if layer!=layers[0] else 1.0)
	if _shrugged and not layers.any(func(layer): return layer[0].shoulders>0):
		_shrugged = false
		for side in ["L","R"]:
			var bone := s.find_bone("Arm"+side)
			s.set_bone_pose_position(bone,s.get_bone_rest(bone).origin)

# ------------------------------------------------------------ what each of them is

static func wave_(t: float,hertz: float) -> float:
	return sin(TAU*hertz*t)

static func pose(n: int,t: float) -> Pose:
	var p := Pose.new()
	match Emotes.ALL[n-1].id:
		"wave":
			var w := wave_(t-.18,1.9)
			p.main.reach(SHOULDER,Vector3(.20+.13*w,.43,-.10),Vector3(.10+.55*w,1,-.05),Vector3(-1,.10+.5*w,0))
			p.main.sags = Vector3(1,-.3,-.1)
			p.chest = Vector3(-.03,0,-.05-.03*w)
			p.head = Vector3(-.06,0,.10+.03*w)
		"nod":
			# Down, and down again less far.
			var w := .5-.5*cos(TAU*minf(t,1.44)/.48)
			var far := lerpf(.62,.34,clampf(t/1.4,0,1))
			p.head = Vector3(w*far,0,0)
			p.chest = Vector3(w*far*.28,0,0)
		"no":
			var w := wave_(t-.05,1.9)
			p.head = Vector3(.10,.62*w,0)
			p.chest = Vector3(.02,-.10*w,0)
			p.main.reach(SHOULDER,Vector3(.13+.10*w,-.08,-.34),Vector3(.38*w,1,-.30),Vector3(-1,.3*w,0))
			p.main.sags = Vector3(.8,-1,0)
		"laugh":
			# Back with the head up, then doubled over, and up again.
			var over := smoothstep(.55,1.15,t)*(1.0-smoothstep(1.75,2.35,t))
			var ha := wave_(t,5.0)
			p.chest = Vector3(lerpf(-.20,.34,over)+.045*ha,.05*wave_(t,1.1),0)
			p.bend = .12*over
			p.head = Vector3(lerpf(-.42,.16,over)+.07*ha,0,.05*wave_(t,1.1))
			p.shoulders = .012+.012*ha
			p.main.reach(MIDDLE,Vector3(.10,-.29,-.20),Vector3(-1,-.12,-.16),Vector3(.1,1,-.1))
			p.main.sags = Vector3(1,-.7,.3)
			p.other.reach(MIDDLE,Vector3(.13,-.40,-.17),Vector3(-1,-.15,-.20),Vector3(.1,1,-.1))
			p.other.sags = Vector3(1,-.7,.3)
		"cheer":
			# Twice up off the ground.
			var hop := fposmod(t-.12,.72)/.72
			var up := maxf(0.0,sin(PI*clampf(hop/.62,0,1)))*(1.0 if t>.12 and t<1.56 else 0.0)
			var dip := maxf(0.0,sin(PI*clampf((hop-.62)/.38,0,1)))*(1.0 if t>.12 and t<1.56 else 0.0)
			p.hips = Vector3(0,.13*up-.06*dip,0)
			p.feet = [Vector3(.03,.11*up,0),Vector3(.03,.11*up,0)]
			p.tread = [-.4*up,-.4*up]
			p.chest = Vector3(-.10+.08*dip,0,0)
			p.head = Vector3(-.26,0,0)
			for arm: Arm in [p.main,p.other]:
				arm.reach(SHOULDER,Vector3(.17,.38+.10*up,-.07),Vector3(.12,1,-.02),Vector3(-1,.1,-.2),1.0)
				arm.sags = Vector3(1,-.2,-.2)
				arm.keeps = Vector3(.10,1,-.10)
		"bow":
			var low := smoothstep(.10,.75,t)*(1.0-smoothstep(1.45,2.1,t))
			p.bend = .62*low
			p.chest = Vector3(.30*low,0,0)
			p.head = Vector3(.22*low,0,0)
			p.hips = Vector3(0,-.03,.13)*low
			p.main.reach(MIDDLE,Vector3(.09,-.20,-.19),Vector3(-1,.12,-.16),Vector3(0,1,-.1))
			p.main.sags = Vector3(1,-.6,.3)
			p.other.reach(SHOULDER,Vector3(.36,-.28,.16),Vector3(.9,-.45,.25),Vector3(0,-.1,-1))
			p.other.sags = Vector3(.3,-1,.6)
		"shrug":
			p.shoulders = .045
			p.head = Vector3(-.05,0,.24)
			p.chest = Vector3(-.05,0,0)
			for arm: Arm in [p.main,p.other]:
				arm.reach(SHOULDER,Vector3(.30,-.15,-.22),Vector3(.75,.18,-.62),Vector3(.62,.05,.78))
				arm.sags = Vector3(-.1,-1,.35)
		"point":
			var jab := .03*maxf(0.0,wave_(t-.1,1.1))
			p.main.reach(SHOULDER,Vector3(-.05,.07,-.47-jab),Vector3(-.05,.10,-1),Vector3(-.7,.7,0),1.0)
			p.main.index = 0.0
			p.main.sags = Vector3(.8,-1,0)
			p.chest = Vector3(.05,.16,0)
			p.head = Vector3(-.03,-.10,0)
		"weep":
			var bout := .45+.55*smoothstep(-.3,.8,sin(t*3.1))
			var sob := wave_(t,4.2)*bout
			p.chest = Vector3(.30+.022*sob,.03*wave_(t,.45),0)
			p.bend = .08
			p.head = Vector3(.34+.035*sob,0,.05*wave_(t,.45))
			p.shoulders = .020+.012*sob
			for arm: Arm in [p.main,p.other]:
				arm.reach(BROWS,Vector3(.060,-.19,-.045),Vector3(-.20,1,.16),Vector3(1,.20,0),.15)
				arm.sags = Vector3(.45,-1,-.1)
		"clap":
			var open := absf(wave_(t,1.9))
			p.chest = Vector3(-.03,0,.03*wave_(t,.95))
			p.head = Vector3(-.08,0,.05*wave_(t,.95))
			for arm: Arm in [p.main,p.other]:
				arm.reach(MIDDLE,Vector3(.030+.20*open,-.07,-.37),Vector3(-.20+.55*open,.62,-.75),Vector3(.05,.9,.55))
				arm.sags = Vector3(.9,-1,.1)
			# With only one of them it is patted on the chest.
			p.alone.reach(MIDDLE,Vector3(.10,-.12,-.18-.13*open),Vector3(-1,.25,-.18),Vector3(0,1,-.1))
			p.alone.sags = Vector3(1,-.6,.2)
	return p

# On the ground with the knees up, and a hand on each.
func _sit() -> Pose:
	var p := Pose.new()
	p.sits = true
	p.chest = Vector3(.17+.012*sin(time*1.3),0,0)
	p.head = Vector3(-.10,.10*sin(time*.31),0)
	return p

# A round of sixteen beats. Eight with the hands on the hips, a heel put out on each, left
# and right. Four swaying with both arms up. Then once round on the spot, and a stamp.
static func _dance(at: float) -> Pose:
	var p := Pose.new()
	var b := fposmod(at,ROUND)
	var on := fposmod(b,1.0)
	var bounce := .5-.5*cos(TAU*on)          # 1 between the beats
	var heels := 1.0-smoothstep(7.5,8.0,b)+smoothstep(15.5,16.0,b)
	var sway := smoothstep(7.5,8.0,b)*(1.0-smoothstep(11.5,12.0,b))
	var round_ := smoothstep(11.5,12.0,b)*(1.0-smoothstep(15.5,16.0,b))
	var foot := int(b)%2
	var side := -1.0 if foot==0 else 1.0
	var out := sin(PI*on)
	var slow := sin(PI*b)                    # over to one side and the other, in two beats
	p.hips = Vector3(-.045*side*out*heels+.11*slow*sway,-.055+.05*bounce-.02*round_,0)
	p.feet[foot] = Vector3(.10,.045,-.27)*out*heels+Vector3(.02,.09,.05)*out*(sway+round_)
	p.tread[foot] = .55*out*heels-.35*out*(sway+round_)
	p.turn = .16*side*out*heels-.14*slow*sway
	p.chest = Vector3(-.04,-.22*side*out*heels+.10*slow*sway,-.06*side*out*heels-.20*slow*sway)
	p.head = Vector3(-.06+.06*bounce,.12*side*out*heels,.10*side*out*heels+.14*slow*sway)
	p.spin = -TAU*smoothstep(12.1,14.9,b)
	for arm: Arm in [p.main,p.other]:
		var one := 1.0 if arm==p.main else -1.0
		# On the hips, up over the head, and out on both sides.
		arm.reach(SHOULDER,
			Vector3(.10,-.34,.00)*heels+Vector3(.16+.12*slow*one,.43,-.06)*sway+Vector3(.47,.12+.05*bounce,-.08)*round_,
			(Vector3(-.75,-.55,-.35)*heels+Vector3(-.10+.45*slow*one,1,0)*sway+Vector3(1,.45,-.15)*round_).normalized(),
			(Vector3(-.15,.35,1)*heels+Vector3(-1,.2,-.2)*sway+Vector3(-.2,.5,-1)*round_).normalized(),.12)
		arm.sags = Vector3(1,-.25,.35)*heels+Vector3(1,-.2,-.1)*sway+Vector3(.3,-1,.2)*round_
	return p

# ------------------------------------------------------------ laying it on

# What they carry goes away from a hand that is needed, and comes back after. Never a
# torch: it gives light to others. And what a hand may keep, it keeps.
func hands_free(actor,dt: float):
	var wanting := []
	if stays and not actor.acting:
		wanting.append(_sit() if stays==Emotes.SIT else _dance(beat()))
	if now and Emotes.lasts(now)-_since>OUT*.6:
		wanting.append(pose(now,_since))
	for i in 2:
		var side: String = "LR"[i]
		var needed: bool = not burns(actor,side) and wanting.any(func(p): return p.sits or hand_of(actor,p,side).used and hand_of(actor,p,side).keeps==Vector3.ZERO)
		var next := move_toward(_laid[i],1.0 if needed else 0.0,dt/.16)
		if next!=_laid[i]:
			_laid[i] = next
			actor.lay_by(side,next)

static func burns(actor,side: String) -> bool:
	return actor.torch_hand==("Left" if side=="L" else "Right")

# The better hand is the right, unless there is a torch in it.
static func hand_of(actor,p: Pose,side: String) -> Arm:
	if (side=="R")==(actor.torch_hand=="Right"):
		return p.other
	return p.alone if p.alone.used and actor.torch_hand else p.main

# legs: how much of it is for the lower half of them, which may be walking.
func lay(actor,s: Skeleton3D,p: Pose,amount: float,legs: float):
	if amount<=.001:
		return
	var tall: float = actor.stature()
	# With a torch in the right hand everything is the other way round.
	var mirrored := -1.0 if actor.torch_hand=="Right" else 1.0
	var below := amount*legs
	if p.sits:
		seat(s,actor,amount,tall)
	elif below>.001:
		stand(s,p,below,tall,mirrored)
	var back := turned(p.chest*Vector3(1,mirrored,mirrored)*amount)
	var nods := turned(p.head*Vector3(1,mirrored,mirrored)*amount)
	swing(s,s.find_bone("Chest"),back)
	swing(s,s.find_bone("Head"),nods)
	var lean := Basis(Quaternion(Vector3.RIGHT,-p.bend*below)*back)
	if p.shoulders>0:
		_shrugged = true
		for side in ["L","R"]:
			var bone := s.find_bone("Arm"+side)
			var chest := s.get_bone_global_pose(s.get_bone_parent(bone)).basis
			s.set_bone_pose_position(bone,s.get_bone_rest(bone).origin+chest.inverse()*Vector3.UP*p.shoulders*tall*amount)
	for side in ["L","R"]:
		if burns(actor,side):
			# Held off, and upright, by whoever bends over.
			actor.hold_out(side,Vector3(.30,.06,-.26),Vector3(.10,1,-.15),amount*clampf((p.bend*below+p.chest.x)*2.5,0,1))
			continue
		if p.sits:
			reach_out(actor,s,side,on_knee(s,side,tall),Basis.IDENTITY,amount)
		elif hand_of(actor,p,side).used:
			var a := hand_of(actor,p,side)
			reach_out(actor,s,side,a,lean*Basis(nods) if a.from==BROWS else lean,amount)
	if p.spin and below>.001:
		swing(s,s.find_bone("Hips"),Quaternion(Vector3.UP,p.spin*mirrored))

static func turned(by: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP,by.y)*Quaternion(Vector3.FORWARD,by.z)*Quaternion(Vector3.RIGHT,-by.x)

# The hips go where they are to, and the feet stay on the ground or take their step.
func stand(s: Skeleton3D,p: Pose,amount: float,tall: float,mirrored: float):
	if p.hips==Vector3.ZERO and p.bend==0 and p.turn==0 and p.feet==[Vector3.ZERO,Vector3.ZERO]:
		return
	var ankles := []
	for side in ["L","R"]:
		var boot := s.get_bone_global_pose(s.find_bone("Boot"+side))
		var i := ankles.size()
		var step: Vector3 = p.feet[i if mirrored>0 else 1-i]
		ankles.append([boot.origin+Vector3(-step.x if i==0 else step.x,step.y,step.z)*tall*amount,boot.basis,p.tread[i if mirrored>0 else 1-i]])
	var hips := s.find_bone("Hips")
	s.set_bone_pose_position(hips,s.get_bone_pose_position(hips)+Vector3(p.hips.x*mirrored,p.hips.y,p.hips.z)*tall*amount)
	swing(s,hips,Quaternion(Vector3.UP,p.turn*mirrored*amount)*Quaternion(Vector3.RIGHT,-p.bend*amount))
	for i in 2:
		leg(s,"LR"[i],ankles[i][0],Vector3(-.12 if i==0 else .12,.1,-1),Basis(Vector3.RIGHT,ankles[i][2]*amount)*ankles[i][1],1.0)

func seat(s: Skeleton3D,actor,amount: float,tall: float):
	var hips := s.find_bone("Hips")
	var was := s.get_bone_pose_position(hips)
	var low: float = height if height>=0 else SEATS.get(actor.painted,.05*tall)
	var ankles := []
	for side in ["L","R"]:
		ankles.append(s.get_bone_global_pose(s.find_bone("Boot"+side)))
	s.set_bone_pose_position(hips,was.lerp(Vector3(was.x,low,.12*tall),amount))
	swing(s,hips,Quaternion(Vector3.RIGHT,.10*amount))
	for i in 2:
		var side := "LR"[i]
		var out := -1.0 if i==0 else 1.0
		var thigh := s.get_bone_global_pose(s.find_bone("Thigh"+side)).origin
		var long := legs_of(s,side)
		var rest := s.get_bone_global_rest(s.find_bone("Boot"+side))
		var there := Vector3(thigh.x+out*.055*tall,rest.origin.y,thigh.z-(long.x+long.y)*.66)
		leg(s,side,ankles[i].origin.lerp(there,amount),Vector3(out*.22,1,-.35).lerp(Vector3(0,.1,-1),1.0-amount),Basis(Quaternion(ankles[i].basis.orthonormalized()).slerp(Quaternion(rest.basis.orthonormalized()),amount)),1.0)

static func legs_of(s: Skeleton3D,side: String) -> Vector2:
	return Vector2(s.get_bone_rest(s.find_bone("Shin"+side)).origin.length(),s.get_bone_rest(s.find_bone("Boot"+side)).origin.length())

# One leg, from where its thigh is now to an ankle there, with the knee to that side and
# the boot turned so.
static func leg(s: Skeleton3D,side: String,ankle: Vector3,knee: Vector3,boot: Basis,amount: float):
	var thigh := s.find_bone("Thigh"+side)
	var shin := s.find_bone("Shin"+side)
	var foot := s.find_bone("Boot"+side)
	bones(s,thigh,shin,foot,ankle,knee,amount)
	var above := s.get_bone_global_pose(shin).basis.get_rotation_quaternion()
	s.set_bone_pose_rotation(foot,s.get_bone_pose_rotation(foot).slerp(above.inverse()*boot.get_rotation_quaternion(),amount))

# Two bones in a row, so that the end of the second comes to a place, or as near as they
# reach, with the joint between them toward a side.
static func bones(s: Skeleton3D,first: int,second: int,last: int,to: Vector3,bends: Vector3,amount: float):
	var a := s.get_bone_global_pose(first)
	var b := s.get_bone_global_pose(second)
	var c := s.get_bone_global_pose(last).origin
	var one := a.origin.distance_to(b.origin)
	var two := b.origin.distance_to(c)
	var way := to-a.origin
	var far := clampf(way.length(),absf(one-two)+.01,(one+two)*.995)
	var along := way.normalized()
	var aside := (bends-along*bends.dot(along)).normalized()
	var cosine := clampf((one*one+far*far-two*two)/(2.0*one*far),-1,1)
	var joint := a.origin+(along*cosine+aside*sqrt(1.0-cosine*cosine))*one
	var end := a.origin+along*far
	var turn := Quaternion((b.origin-a.origin).normalized(),(joint-a.origin).normalized())
	var upper := turn*a.basis.get_rotation_quaternion()
	var lower := Quaternion((turn*(c-b.origin)).normalized(),(end-joint).normalized())*turn*b.basis.get_rotation_quaternion()
	var root := s.get_bone_global_pose(s.get_bone_parent(first)).basis.get_rotation_quaternion()
	s.set_bone_pose_rotation(first,s.get_bone_pose_rotation(first).slerp((root.inverse()*upper).normalized(),amount))
	s.set_bone_pose_rotation(second,s.get_bone_pose_rotation(second).slerp((upper.inverse()*lower).normalized(),amount))

func on_knee(s: Skeleton3D,side: String,tall: float) -> Arm:
	var knee := s.get_bone_global_pose(s.find_bone("Shin"+side)).origin
	var out := Arm.new().reach(THERE,knee+Vector3(0,.075,.045)*tall,Vector3(-.10,-.45,-1),Vector3(-1,.1,.1),.22)
	out.sags = Vector3(.9,-1,.2)
	return out

func reach_out(actor,s: Skeleton3D,side: String,a: Arm,lean: Basis,amount: float):
	var hand := s.find_bone("Hand"+side)
	var elbow := s.find_bone("Elbow"+side)
	var arm := s.find_bone("Arm"+side)
	var out := Vector3(-1 if side=="L" else 1,1,1)
	var long := s.get_bone_rest(elbow).origin.length()+s.get_bone_rest(hand).origin.length()
	var shoulder := s.get_bone_global_pose(arm).origin
	var from := shoulder
	match a.from:
		MIDDLE: from = (s.get_bone_global_pose(s.find_bone("ArmL")).origin+s.get_bone_global_pose(s.find_bone("ArmR")).origin)*.5
		BROWS: from = s.get_bone_global_pose(s.find_bone("Head")).origin+lean*Vector3(0,BROW,-NOSES[actor.body])
	var by: float = Painted.of(actor.body).hand if a.from==BROWS else long/.515
	var to := a.to if a.from==THERE else from+lean*(a.to*out*by)
	bones(s,arm,elbow,hand,to,lean*(a.sags*out),amount)
	if a.keeps!=Vector3.ZERO and actor.grips(side)>.5:
		# The fist stays shut round it, and the wrist goes so that it points that way.
		var up := (a.keeps*out).normalized()
		var back := (s.get_bone_global_pose(elbow).origin-s.get_bone_global_pose(hand).origin).normalized()
		back = (back-up*back.dot(up)).normalized()
		var made := Basis(back.cross(-up),back,-up).orthonormalized().get_rotation_quaternion()
		var below := s.get_bone_global_pose(elbow).basis.get_rotation_quaternion()
		actor.turn_bone(hand,below.inverse()*made,amount)
		return
	palm(actor,s,side,a,lean,amount)

# How the hand is turned and how far it is shut. The twist is shared with the two bones of
# the forearm, as in painted.gd easy().
func palm(actor,s: Skeleton3D,side: String,a: Arm,lean: Basis,amount: float):
	var hand := s.find_bone("Hand"+side)
	var out := Vector3(-1 if side=="L" else 1,1,1)
	var at := func(bone: String): return s.get_bone_rest(s.find_bone(bone+side)).origin
	var made := Painted.square(at.call("Middle1"),at.call("Index1")-at.call("Little1"))
	var above := s.get_bone_global_pose(s.get_bone_parent(hand)).basis.get_rotation_quaternion()
	var turn := (above.inverse()*(lean*Painted.square(a.fingers*out,a.thumb*out)*made.inverse()).get_rotation_quaternion()).normalized()
	var along: Vector3 = at.call("Hand").normalized()
	var bent := turn*s.get_bone_rest(hand).basis.get_rotation_quaternion().inverse()
	var twist := wrapf(2.0*atan2(Vector3(bent.x,bent.y,bent.z).dot(along),bent.w),-PI,PI)
	actor.turn_bone(hand,turn,amount)
	for roll in [["Roll1",.33],["Roll2",.67]]:
		var bone := s.find_bone(roll[0]+side)
		if bone>=0:
			actor.turn_bone(bone,Quaternion(along,twist*roll[1]),amount)
	var both := Painted.easy(actor,side)
	for part_ in both[1]:
		var bone := s.find_bone(part_[0]+side)
		if bone<0:
			continue
		var shut := a.index if a.index>=0 and part_[0].begins_with("Index") else a.curl
		actor.turn_bone(bone,s.get_bone_rest(bone).basis.get_rotation_quaternion().slerp(part_[1],shut),amount)
