extends RefCounted

# How the thing in the Blackspruce holds itself: a cracked stone on arms that
# were never meant for it. It crawls on four of them, no two alike. One is far
# too long and pulls the rest along, one is too short and makes it limp, one is
# dead and drags behind, and one grows out of its back and only feels about.
# beast.gd owns the bones and calls move() once a picture, however many steps that took. The model is made by
# tools/fauna/grafted.py.

const Pose = preload("res://pose.gd")
# Limbs as the model lists them.
enum {LEFT,LONG,HIND,SHORT,FEELER,DEAD}
const LATE := [.0,.56,.34,.82]        # when in a stride each hand comes down
const HOLDS := [1.0,1.22,.92,.66]     # how long it stays there, beside the others
const HIGH := [.20,.42,.18,.30]       # how high it is carried, in leg lengths
# Drawn in under the stone: where each hand lies, and how small it has shrunk.
const TUCKED := [Vector3(-.21,-.02,-.03),Vector3(.23,-.02,.10),Vector3(-.15,-.02,.30),Vector3(.21,-.02,.02),Vector3(-.05,.30,.05),Vector3(.12,-.02,.27)]
const SHRUNK := .36
const STONES := 9
const DOWN := .155        # the middle of the stone above the ground when it lies there
# Down a trunk. Whoever sends one places it this far out from the bark.
const TOP := 6.0          # metres up
const DESCENT := 4.6      # seconds from there to the needles
const OUT := .55
const GIRTH := .27        # the trunk under its hands
const LINGER := 9.0       # seconds the pieces lie about

var b                     # the beast.gd it is the body of
var since := 0.0          # seconds in this pose
var pose := -1
var aloft := 0.0          # 1 on the trunk, 0 on the ground
var up := 0.0             # metres
var nod := Vector2.ZERO   # the head hangs and swings: pitch and roll, degrees
var swing := Vector2.ZERO
var jerk := 0.0
var thread: MeshInstance3D
var hair: ShaderMaterial
var slack := 0.0
var shown := Vector2(-1,-1)
var felt := Vector2.INF
var lean := 0.0
# What the pale head catches of the nearest flame, though the stone is dark
# already, and which way that flame is. When whoever holds the camera turns to
# look at it, it ducks behind its stone and the light on it goes out.
const REACH := 14.0
var caught := 0.0
var flame := Vector3.UP
var blue := 0.0          # and of the Moon's light on somebody: from that it doesn't duck
var shy := 0.0
static var fires := []          # [where, how strong], what burns near the traveller here
static var blues := []          # [where, how far it reaches, how strong], the Moon's light on people
static var watcher := Vector2.INF
static var gaze := Vector2(0,1)
var tow := 0.0          # 1 while its long arm has hold of something behind it (dragged.gd)
var side := INF          # how far the ground tips it over

static var _hair: ShaderMaterial
static var _strand: ArrayMesh

func _init(beast):
	b = beast
	thread = MeshInstance3D.new()
	if not _hair:
		_hair = ShaderMaterial.new()
		_hair.shader = preload("res://art/thread.gdshader")
		_strand = strand()
	thread.mesh = _strand
	hair = _hair.duplicate()       # its own, to say how slack it is (hair.gd give)
	thread.material_override = hair
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thread.custom_aabb = AABB(Vector3(-17,-3,-17),Vector3(34,8,34))
	b.add_child(thread)

func let_go():
	thread.free()

func reset():
	pose = -1
	since = 0
	aloft = 0
	up = 0
	nod = Vector2.ZERO
	swing = Vector2.ZERO
	slack = 0
	caught = 0
	blue = 0
	shy = 0
	felt = Vector2.INF
	side = INF

# Once a frame, before they are shown (coast.gd).
static func look_round(slots: Array,me: Vector2,facing: Vector2,moonlit:=[]):
	blues = moonlit
	fires.clear()
	for slot in slots:
		if slot.lamp.visible and slot.place!=null and slot.place.fire:
			fires.append([slot.lamp.global_position,clampf(slot.level,0,1)])
	watcher = me
	gaze = facing

func catch_light(dt: float,fold: float):
	var here: Vector3 = b.position+Vector3(0,.35,0)
	var best := 0.0
	for fire in fires:
		var far: float = here.distance_to(fire[0])
		var part: float = fire[1]*(1-smoothstep(3.0,REACH,far))
		if part>best:
			best = part
			flame = here.direction_to(fire[0])
	var at: Vector2 = b.last
	var seen: bool = watcher!=Vector2.INF and at.distance_to(watcher)>2.2 and gaze.dot(watcher.direction_to(at))>.86
	# Down at once, and up again slowly.
	shy = move_toward(shy,1.0 if seen and b.moving<.9 else 0.0,dt*(2.6 if seen else .5))
	var cold := 0.0
	for light in blues:
		var far: float = here.distance_to(light[0])
		cold = maxf(cold,light[2]*(1-smoothstep(light[1],light[1]+4.0,far)))
		if cold>best and far>.1:
			flame = here.direction_to(light[0])
	blue = lerpf(blue,cold*(1-best)*(1-smoothstep(0,.5,fold)),b.share(4,dt))
	caught = lerpf(caught,best*(1-.85*shy)*(1-smoothstep(0,.5,fold)),b.share(6,dt))

# A strip whose shape the shader makes: UV.x is how far along, UV.y which side.
static func strand() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var tris := PackedInt32Array()
	const N := 20
	for i in N+1:
		for side in [-1.0,1.0]:
			v.append(Vector3(i*.001,side*.001,0))
			uv.append(Vector2(float(i)/N,side))
		if i<N:
			tris.append_array([i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

static func chance(i: int,k: int) -> float:
	return fposmod(sin(i*12.9898+k*78.233)*43758.5453,1.0)

# How high up the trunk it is, so many seconds after it let itself be seen. It
# comes in pulls, and stops between them.
static func height(t: float) -> float:
	var part := clampf(t/DESCENT,0,1)
	return TOP*(1-part-sin(part*TAU*3)/(TAU*3)*.85)

# The ground under its hands to either side; beast.gd sees to before and behind.
func lie(land,dt: float):
	var here: Vector2 = b.last
	if here.distance_squared_to(felt)>.02:
		felt = here
		var across: Vector2 = Vector2(cos(b.rotation.y),sin(b.rotation.y))*.5
		lean = clampf(atan2(land.at(here.x+across.x,here.y+across.y).y-land.at(here.x-across.x,here.y-across.y).y,1.0),-.5,.5)*.85
		if side==INF:
			side = lean
	side = lerpf(side,lean,b.share(8,dt))

func move(s,land,dt: float,travel: float):
	var rig = b.rig
	var leg: float = rig.leg
	var now: PackedFloat32Array = b.now
	var asked: int = b.pose_
	if asked!=pose:
		pose = asked
		since = 0
	since += dt
	lie(land,dt)
	if s.health<=0:
		fall_apart(s,dt)
		return
	var fold: float = smoothstep(0,1,now[b.SINK])
	var low: float = now[b.SPLAY]
	catch_light(dt,fold)
	var warn: float = now[b.REAR]
	var sway: float = now[b.SWAY]
	# On the trunk, head down, until its hands reach the ground.
	var was := up
	if pose==Pose.CLIMB:
		up = height(since)
		aloft = smoothstep(.10,.95,up)
	elif pose==Pose.MOUNT:
		up = TOP*smoothstep(-.12,1.0,since/2.4)
		aloft = maxf(aloft,smoothstep(0,.35,since))
	else:
		up = move_toward(up,0,dt*5)
		aloft = minf(aloft,smoothstep(0,.8,up))
	if up>0:
		b.position += Vector3(sin(b.rotation.y),0,cos(b.rotation.y))*OUT*aloft+Vector3.UP*up
		b.rotation.x = lerpf(b.rotation.x,-PI/2,aloft)
		var gone := absf(was-up)
		if was>0 and gone<1:
			b.walk(gone/b.size)
			travel += gone
			b.moving = move_toward(b.moving,1.0 if gone>.0008 else 0.0,dt*12)
		elif was<=0:
			b.reset_physics_interpolation()      # it is suddenly up there
	tow = move_toward(tow,1.0 if pose==Pose.HAUL else 0.0,dt*2.2)
	b.rotation.z = side*(1-aloft)
	b.shade.visible = aloft<.3
	b.shade.scale = Vector3.ONE*(1-.25*fold)
	var go: float = smoothstep(0,1,b.moving)*(1-fold)
	var beat: float = b.stride*TAU
	var lunge: float = b.lunging
	var struck: float = b.struck
	# The long arm takes hold and the stone is hauled after it; then it drops
	# over the short one.
	var haul := sin(beat-1.1)
	var limp := pow(maxf(0,sin(beat-5.0)),2)*go
	var still: float = 1-go
	var away := Vector3(.018*sin(beat)*go+.05*sway*sin(b.clock*3.1),-.075*limp+.020*haul*go-.13*low-(rig.at[0].y-DOWN)*fold+.05*warn+.07*lunge,-.055*haul*go-.20*lunge+.13*struck+.05*warn)
	if aloft>0:
		away.y -= .31*aloft
	var tip_up: float = now[b.PITCH]*(1-fold)+13*warn-5*haul*go-14*lunge+9*struck+2*low
	var roll: float = lerpf(-3.5,(chance(int(b.seed_*50),1)-.5)*16,fold)+8*limp+2.5*sin(beat+.8)*go+9*sway*sin(b.clock*2.6)
	var twist := 4.5*sin(beat-.5)*go+18*lunge+10*warn
	b.seat(away,b.tilt(tip_up,twist*(1-fold),roll))
	b.hold("husk",Basis())
	hang(now,dt,tip_up,roll,fold,haul*go,lunge)
	for i in rig.limbs.size():
		limb(i,now,go,fold,low,warn,lunge,sway,still)
	string(s,dt,fold,travel)

# The head has nothing to hold it. It hangs plumb whichever way the stone tips,
# late, and swings on after the stone has stopped.
func hang(now: PackedFloat32Array,dt: float,tip_up: float,roll: float,fold: float,pull: float,lunge: float):
	var plumb: float = -tip_up-rad_to_deg(b.rotation.x)
	var look: float = now[b.NECK]
	var goal := Vector2(plumb+lerpf(look,-48.0,shy*(1-now[b.REAR]))+2.0*b.wave(.7),-roll+6*b.wave(.43))
	var kick := (pull-jerk)*26
	jerk = pull
	var left := minf(dt,.1)
	while left>0:
		var part := minf(left,1/60.0)
		swing += ((goal-nod)*70-swing*4.2)*part
		nod += swing*part
		left -= part
	swing.x += kick
	nod = nod.clamp(goal-Vector2(75,60),goal+Vector2(75,60))
	var neck: int = b.rig.bones.neck
	var at: Vector3 = b.rig.place[neck]
	b.skeleton.set_bone_pose_position(neck,at.lerp(Vector3(0,.09,.02),fold))
	b.skeleton.set_bone_pose_scale(neck,Vector3.ONE*lerpf(1,.45,fold))
	b.hold("neck",b.tilt(nod.x*.3-10*lunge,0,nod.y*.3))
	b.hold("head",b.tilt(nod.x*.7,now[b.HEAD]+7*b.wave(.31)*(1-fold),nod.y*.7))

# Where a hand is in its stride: ahead, and how high.
func step(i: int,leg: float) -> Vector2:
	var p := fposmod(b.stride+LATE[i],1.0)
	var duty: float = minf(.86,b.duty*HOLDS[i])
	var half: float = b.span*duty*.5
	if p<duty:
		return Vector2(half-(p/duty)*2*half,0)
	var w := (p-duty)/(1-duty)
	# It hangs in the air, and then it is down.
	var e := w*w*w*(w*(w*6-15)+10)
	return Vector2(-half+e*2*half,HIGH[i]*leg*pow(sin(PI*pow(w,.8)),.8))

func limb(i: int,now: PackedFloat32Array,go: float,fold: float,low: float,warn: float,lunge: float,sway: float,still: float):
	var l = b.rig.limbs[i]
	var leg: float = b.rig.leg
	var frame: Basis = b.basis_of[l.up]
	var hip: Vector3 = b.spot_of[l.up]+frame*b.rig.place[l.a]
	var tip: Vector3 = l.tip
	var foot := Basis()
	var grown := lerpf(1,SHRUNK,fold)
	if i==FEELER:
		# Slow, and always a little toward whoever is ahead.
		var out: Vector3 = frame*(tip-b.rig.at[l.up]+Vector3(.12*b.wave(.9)+.06*b.wave(2.3,1),.10*b.wave(1.3,2)+.05*go*sin(b.stride*TAU*2),-.10*b.wave(.6,1)-.12*warn-.45*lunge))
		tip = b.spot_of[l.up]+out
		foot = frame*b.tilt(14*b.wave(1.7)+30*lunge,20*b.wave(1.1,1))
	elif i==DEAD:
		# It follows, and swings wide when the rest turns.
		tip += Vector3(-.35*b.bank*go+.02*sin(b.stride*TAU+1),0,.04*sin(b.stride*TAU+2)*go)
		foot = b.tilt(0,20*b.bank)
		if aloft>0:
			var loose: Vector3 = hip+Vector3(.10+.05*b.wave(1.4),.02,-.62)
			tip = tip.lerp(loose,aloft)
			foot = foot.slerp(b.tilt(0,170),aloft)
	else:
		var f := step(i,leg)*go
		tip += Vector3(l.side*(.10*low+.03*sway*b.wave(3.3,i)),f.y,-f.x-.05*low)
		if i==LONG and go<.5 and fold<.1:
			# Standing, its fingers can't leave the ground alone.
			tip.y += .05*b.twitch(.3,5.3)
		foot = b.tilt(-f.y*95)
		if aloft>0:
			# Round the trunk.
			var a := clampf(tip.x/GIRTH*.72,-1.9,1.9)
			tip = tip.lerp(Vector3(sin(a)*GIRTH,tip.y*.6+(cos(a)-1)*GIRTH,tip.z),aloft)
			foot = foot.slerp(b.tilt(0,0,-rad_to_deg(a)),aloft)
		if i==LONG and tow>0:
			# Behind it, low, stretched out to an ankle.
			tip = tip.lerp(Vector3(.10+.03*sin(b.stride*TAU),.13,1.02/b.size),smoothstep(0,1,tow))
			foot = foot.slerp(b.tilt(-150,10),tow)
		if i==LONG and maxf(warn,lunge)>0:
			# Up and back, and then over the top.
			var raised := Vector3(.42+.03*b.wave(6.0),1.42+.03*b.wave(7.0,1),-.10)
			tip = tip.lerp(raised,warn)
			foot = foot.slerp(b.tilt(70),warn)
			if lunge>0:
				var t := clampf(1-b.swinging/.28,0,1)
				var arc := Vector3(.42,1.42,-.10).lerp(Vector3(.10,.55,-1.25),smoothstep(.15,.6,t))
				arc.y += .15*sin(PI*smoothstep(.15,.6,t))
				tip = tip.lerp(arc,minf(1,lunge*2.2))
				foot = foot.slerp(b.tilt(lerpf(80,-20,smoothstep(.1,.6,t))),minf(1,lunge*2.2))
	if fold>0:
		var in_: Vector3 = TUCKED[i]
		if i==FEELER:
			in_ = b.spot_of[0]+b.basis_of[0]*Vector3(-.10,.15,.02)
		tip = tip.lerp(in_+Vector3(0,.12*sin(PI*fold)*float(i<FEELER),0),fold)
	b.reach(l,tip,foot,grown)

# ------------------------------------------------------------------ the end

# What held it lets go. The stones drop and roll, the roots lie down flat, and
# after a while the ground has them.
func fall_apart(s,dt: float):
	var t: float = s.dead_time-(.12 if b.cut_down else 0.0)
	var t0 := maxf(0,t)
	var skeleton: Skeleton3D = b.skeleton
	var rig = b.rig
	var gone := smoothstep(LINGER-2.2,LINGER-.2,t0)
	var drop := 1-pow(1-clampf(t0/.42,0,1),2)
	aloft = move_toward(aloft,0,dt*6)
	if aloft>0:
		b.rotation.x = lerpf(b.slope,-PI/2,aloft)
	b.rotation.z = side
	b.shade.scale = Vector3.ONE*(1+.3*drop)*(1-gone)
	b.shade.visible = gone<.95
	var sunk := Vector3(0,-.16*gone,0)
	b.seat(Vector3(0,-(rig.at[0].y-.07)*drop*drop,.06*drop)+sunk,b.tilt(4*drop,8*drop,5*drop))
	var husk: int = rig.bones.husk
	b.hold("husk",b.tilt(0,25*drop))
	skeleton.set_bone_pose_scale(husk,Vector3(1+.12*drop,1-.74*drop,1+.10*drop))
	skeleton.set_bone_pose_scale(rig.bones.core,Vector3.ONE*(1-.8*drop))
	for i in STONES:
		var bone: int = rig.bones["stone%d" % i]
		var from: Vector3 = rig.at[bone]
		var out := Vector3(from.x,0,from.z-rig.at[0].z)
		var wide := .28+.42*chance(i,2)
		var to := from+out.normalized()*wide*(.6 if out.length()<.08 else 1.0)+Vector3(chance(i,3)-.5,0,chance(i,4)-.5)*.22
		tumble(bone,from,to,.062,t0-.03*(i%4),i)
	# The head goes last, and rolls furthest.
	var neck: int = rig.bones.neck
	var head: int = rig.bones.head
	var from: Vector3 = rig.at[head]+Vector3(0,-.13,0)
	var time := maxf(0,t0-.10)
	var fallen := minf(1,time*time*4.9/maxf(.01,from.y-.09))
	var rolled := 1-pow(1-clampf(time/1.5,0,1),3)
	var middle := Vector3(from.x-.30*rolled,lerpf(from.y,.074,fallen)+.05*bounce(time,.26,.22),from.z-.52*rolled)+sunk*1.3
	var turn_: Basis = b.tilt(0,35*rolled)*b.tilt(-250*rolled,0,0)*b.tilt(0,0,82*fallen)
	var inside: Basis = b.basis_of[0].transposed()
	skeleton.set_bone_pose_scale(neck,Vector3.ONE)
	skeleton.set_bone_pose_position(neck,inside*(middle+turn_*Vector3(0,.13,0)-b.spot_of[0]))
	skeleton.set_bone_pose_rotation(neck,(inside*turn_).get_rotation_quaternion())
	# The head turns about its own bone; the neck comes along behind it.
	skeleton.set_bone_pose_position(head,Vector3.ZERO)
	skeleton.set_bone_pose_rotation(head,Quaternion())
	for i in rig.limbs.size():
		var l = rig.limbs[i]
		var frame: Basis = b.basis_of[0]
		var hip: Vector3 = b.spot_of[0]+frame*rig.place[l.a]
		var way: Vector3 = l.tip-rig.at[l.a]
		way = Vector3(way.x,0,way.z).normalized().rotated(Vector3.UP,(chance(i,7)-.5)*.9)
		var flat: Vector3 = hip+way*(l.one+l.two)*(.80+.12*chance(i,8))
		flat.y = .015
		b.reach(l,l.tip.lerp(flat,drop)+sunk,b.tilt(-25*drop*(1 if i%2 else -1),0),1.0)
	slack = minf(1,t0/1.1)
	caught *= pow(.9,dt*60)
	blue *= pow(.9,dt*60)
	tell(1-smoothstep(3.0,5.0,t0))

func bounce(t: float,at: float,long: float) -> float:
	return sin(PI*(t-at)/long) if t>at and t<at+long else 0.0

func tumble(bone: int,from: Vector3,to: Vector3,rest: float,t: float,i: int):
	t = maxf(0,t)
	var tf := sqrt(maxf(.02,from.y-rest)/4.9)
	var part := 1-pow(1-clampf(t/(tf*2.1),0,1),2)
	var at := from.lerp(to,part)
	at.y = maxf(rest,from.y-4.9*t*t)+.045*bounce(t,tf,.17)
	at.y -= .16*smoothstep(LINGER-2.2,LINGER-.2,t)
	var axis := Vector3(chance(i,5)-.5,(chance(i,6)-.5)*.5,chance(i,9)-.5).normalized()
	var turned := Basis(axis,(1.0+1.8*chance(i,10))*part)
	var inside: Basis = b.basis_of[0].transposed()
	b.skeleton.set_bone_pose_position(bone,inside*(at-b.spot_of[0]))
	b.skeleton.set_bone_pose_rotation(bone,(inside*turned).get_rotation_quaternion())

# Whole again, after another one's end.
func mend():
	var skeleton: Skeleton3D = b.skeleton
	for i in b.rig.parent.size():
		skeleton.set_bone_pose_position(i,b.rig.place[i])
		skeleton.set_bone_pose_rotation(i,Quaternion())
		skeleton.set_bone_pose_scale(i,Vector3.ONE)

# ------------------------------------------------------------------ the thread

# It runs away east from its back, wherever it goes. A folded one shows none:
# that would give it away.
func string(_s,dt: float,fold: float,_travel: float):
	slack = move_toward(slack,0,dt*2)
	tell(1-smoothstep(.05,.5,fold))

func tell(seen: float):
	thread.visible = seen>.01
	if not thread.visible:
		return
	thread.position = b.spot_of[0]+b.basis_of[0]*Vector3(.03,.17,.12)*(1-slack*.7)
	var now := Vector2(snappedf(slack,.01),snappedf(seen,.02))
	if now!=shown:
		shown = now
		hair.set_shader_parameter("state",now)
