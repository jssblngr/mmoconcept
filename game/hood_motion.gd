# Fit once in bind space. Pin the skull and hem, let the loose left and right
# folds move on child joints without writing the animation's Head or Chest.
extends RefCounted

const PARENTS := [&"Head", &"Chest"]
const FOLDS := [&"HoodHeadL",&"HoodChestL",&"HoodHeadR",&"HoodChestR"]
var joints := PackedInt32Array()
var offset := [Vector3.ZERO,Vector3.ZERO]
var rate := [Vector3.ZERO,Vector3.ZERO]
var last_velocity := Vector3.ZERO
var last_anchor := Vector3.ZERO
var last_yaw := 0.0
var active := false

static func top(points: PackedVector3Array) -> float:
	var highest := -INF
	for p in points:
		highest = maxf(highest,p.y)
	return highest

# Fold the outer ear back on a hood-only copy. Leave the hair-down
# mesh and the cached skin shared by all other outfits untouched.
static func tucked_ears(face: Array) -> PackedVector3Array:
	var points: PackedVector3Array = face[Mesh.ARRAY_VERTEX].duplicate()
	for i in points.size():
		var p := points[i]
		if p.y<1.57 or absf(p.x)<=.080:
			continue
		var length := absf(p.x)-.080
		p.x = signf(p.x)*(.080+.016*(1.-exp(-length*45.)))
		p.z += .16*length
		points[i] = p
	return points

static func prepare(fit: Dictionary, dwarf := false, seam := 0.0, style := ""):
	if not fit.parts.has("Hood") or not fit.parts.has("Face"):
		return
	var hood: Array = fit.parts.Hood.duplicate(true)
	var points: PackedVector3Array = hood[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = hood[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = hood[Mesh.ARRAY_WEIGHTS]
	var skin: Skin = fit.skin.duplicate()
	var base := skin.get_bind_count()
	var parents := PackedInt32Array()
	for parent in PARENTS:
		for i in base:
			if skin.get_bind_name(i)==parent:
				parents.append(i)
				break
	if parents.size()!=2 or bones.size()!=points.size()*4:
		return
	for i in FOLDS.size():
		skin.add_named_bind(FOLDS[i],skin.get_bind_pose(parents[i%2]))
	var peak := top(points)
	var scalp := top(fit.parts.Face[Mesh.ARRAY_VERTEX])
	var scale := clampf(scalp/1.72,.5,1.4) if not dwarf else 1.
	var drop := peak-scalp-.006*scale-seam
	for i in points.size():
		var p := points[i]
		var depth := (peak-p.y)/scale
		var cap := 1.-smoothstep(.045,.205,depth)
		if dwarf:
			# Narrow the oversized donor hood, ease the rolled edge out
			# over the shoulders and draw the lip back from the face.
			var neck := smoothstep(.15,.28,depth)
			p.x *= lerpf(.825,1.04,neck)
			p.z *= lerpf(.76,1.02,neck)
			var side := smoothstep(.048,.21,absf(p.x))
			p.y -= drop*cap + (.021+.016*side)*(1.-cap)*smoothstep(.48,.29,depth)
			p.y += .022*smoothstep(.04,.16,-p.z)*(1.-side)*cap
			p.z += .012*smoothstep(.09,.19,-p.z)*smoothstep(.19,.28,depth)*(1.-side)
			p.z -= .021*smoothstep(.10,.185,-p.z)*neck*side
			p.z -= .039*smoothstep(.12,.255,p.z)*neck
		else:
			p.y -= drop * cap
		var guard := 0.
		if style in ["Thoom","Ripple"]:
			guard = smoothstep(.065,.165,absf(p.x))*smoothstep(.03,.11,depth)*(1.-smoothstep(.205,.31,depth))
			p.z += .083*guard*(1.-smoothstep(-.045,.09,p.z))
			p.y += .023*guard*smoothstep(.2,.09,depth)
		elif style in ["Stars","Rust","elf"]:
			# The cloth rises over the folded tips. Keep this patch on the
			# skull so the shoulder springs cannot pull it through an ear.
			var center := Vector2(1.657,.005) if style=="elf" else Vector2(1.718,.042)
			var radius := ((Vector2(p.y,p.z)-center)/Vector2(.080,.101)).length()
			var side := smoothstep(.045,.088,absf(p.x))
			guard = side*(1.-smoothstep(1.,1.48,radius))
			p.x += signf(p.x)*.024*side*(1.-smoothstep(.08,1.18,radius))
		points[i] = p
		var head := 0.
		for j in 4:
			if bones[i*4+j]==parents[0]:
				head+=weights[i*4+j]
		head=lerpf(clampf(head,0.,1.),1.,maxf(cap,guard))
		var free := smoothstep(.085,.18,depth)*(1.-smoothstep(.28,.40,depth))
		free *= smoothstep(.0,.105,absf(p.x))*(1.-guard)
		var index := base+(2 if p.x>0 else 0)
		bones[4*i]=parents[0]
		bones[4*i+1]=parents[1]
		bones[4*i+2]=index
		bones[4*i+3]=index+1
		weights[4*i]=head*(1.-free)
		weights[4*i+1]=(1.-head)*(1.-free)
		weights[4*i+2]=head*free
		weights[4*i+3]=(1.-head)*free
	hood[Mesh.ARRAY_VERTEX]=points
	hood[Mesh.ARRAY_BONES]=bones
	hood[Mesh.ARRAY_WEIGHTS]=weights
	fit.parts = fit.parts.duplicate()
	fit.parts.Hood=hood
	if style in ["Stars","Rust","elf"]:
		fit.tucked = tucked_ears(fit.parts.Face)
	fit.hood_skin=skin

func _init(rig: Skeleton3D):
	for i in FOLDS.size():
		var index := rig.find_bone(FOLDS[i])
		if index<0:
			index=rig.add_bone(FOLDS[i])
			rig.set_bone_parent(index,rig.find_bone(PARENTS[i%2]))
			rig.set_bone_rest(index,Transform3D.IDENTITY)
		rig.reset_bone_pose(index)
		joints.append(index)

func advance(rig: Skeleton3D,travel: Vector2,yaw: float,dt: float):
	var anchor := rig.get_bone_global_pose(rig.get_bone_parent(joints[0])).origin
	var reset := not active or dt<=0. or dt>.16 or travel.length()>dt*10.
	var velocity := Vector3.ZERO
	var acceleration := Vector3.ZERO
	var turn := 0.
	if not reset:
		velocity = (Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)+anchor-last_anchor)/dt
		acceleration=((velocity-last_velocity)/dt).limit_length(18.)
		turn=clampf(angle_difference(last_yaw,yaw)/dt,-5.,5.)
	last_anchor=anchor
	last_velocity=velocity
	last_yaw=yaw
	active=true
	var steps := 1 if reset else maxi(1,ceili(dt*120.))
	var h := dt/steps
	for side in 2:
		var pos: Vector3 = offset[side]
		var speed: Vector3 = rate[side]
		if reset:
			pos=Vector3.DOWN*.012
			speed=Vector3.ZERO
		else:
			# Damped spring with gravity, air drag and opposite yaw
			# impulses. Limit travel to the clearance above the collar.
			var force := Vector3(0,-9.81,turn*(1. if side else -1.))-.58*acceleration-velocity*1.7
			for step in steps:
				speed+=(force-800.*pos-39.*speed)*h
				pos=(pos+speed*h).limit_length(.026)
				pos.y=clampf(pos.y,-.021,.002)
		offset[side]=pos
		rate[side]=speed
		for j in 2:
			var idx := joints[2*side+j]
			var parent := rig.get_bone_global_pose(rig.get_bone_parent(idx))
			rig.set_bone_pose_position(idx,parent.basis.inverse()*pos)
