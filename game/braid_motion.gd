# Offsets follow the skinned resting curves. Each strand starts at the
# animated scalp and transfers motion down to the tie and loose hair.
extends RefCounted

const NAMES := [
	[&"left_ear",&"left_collar",&"left_tie",&"left_tip"],
	[&"right_ear",&"right_collar",&"right_tie",&"right_tip"],
	[&"nape",&"back_collar",&"back_plait",&"back_tie",&"back_tip"]
]
const FRONT := [1.745,1.622,1.483,1.386,1.315]
const BACK := [1.665,1.565,1.453,1.33,1.219,1.043]
# Travel, stiffness, damping and inertial response at each support.
const FRONT_FIT := [Vector4(.008,530,32,.27),Vector4(.009,410,27,.32),
	Vector4(.039,205,16,.61),Vector4(.068,148,11,.82)]
const BACK_FIT := [Vector4(.012,440,29,.32),Vector4(.021,315,22,.39),
	Vector4(.048,215,16,.55),Vector4(.084,146,13,.72),Vector4(.131,103,10,.84)]

var strands := [Strand.new(0),Strand.new(1),Strand.new(2)]
var tracking := false
var heading := 0.
var chest: int
var head: int

func _init(rig: Skeleton3D):
	chest = rig.find_bone("Chest")
	head = rig.find_bone("Head")

# The plaits have vertex colours and unused UVs. Cache a continuous
# coordinate along each strand, keeping the scalp fixed at coordinate 0.
static func mark(piece: Array, rear: bool, train: bool):
	var points: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = piece[Mesh.ARRAY_TEX_UV]
	var kind: PackedVector2Array = piece[Mesh.ARRAY_TEX_UV2]
	var levels := BACK if rear else FRONT
	for i in points.size():
		var p := points[i]
		if rear and (p.y>=BACK[0] or p.z<.04):
			continue
		var section := 0
		while section<levels.size()-2 and p.y<levels[section+1]:
			section+=1
		var t := clampf(inverse_lerp(levels[section],levels[section+1],p.y),0.,1.)
		var blend := float(p.x>0)
		if rear:
			blend = smoothstep(.04,.205,p.z)*smoothstep(1.46,.87,p.y) if train else 0.
		uv[i] = Vector2(section+t,blend)
		kind[i].x = -2. if rear else -1.
	piece[Mesh.ARRAY_TEX_UV]=uv
	piece[Mesh.ARRAY_TEX_UV2]=kind

func reset(outfit: MeshInstance3D):
	tracking=false
	for strand in strands:
		strand.reset(outfit)

func advance(outfit: MeshInstance3D, rig: Skeleton3D, travel: Vector2, yaw: float, dt: float):
	if dt<=0. or dt>.16 or travel.length_squared()>100.*dt*dt:
		reset(outfit)
		return
	if dt<.0001:
		return
	var torso := rig.get_bone_global_pose(chest)
	var skull := rig.get_bone_global_pose(head)
	var lean := clampf(-torso.basis.y.z-.09,0.,.32)
	var turn := clampf(angle_difference(heading,yaw)/dt,-5.,5.)
	heading=yaw
	var motion := Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt
	for strand in strands:
		strand.advance(outfit,skull,torso,motion,turn,lean,dt,tracking)
	tracking=true

class Strand:
	var id: int
	var offsets: Array[Vector3] = []
	var rates: Array[Vector3] = []
	var anchor := Vector3.ZERO
	var velocity := Vector3.ZERO

	func _init(index: int):
		id=index
		offsets.resize(NAMES[id].size())
		rates.resize(offsets.size())

	func reset(outfit: MeshInstance3D):
		offsets.fill(Vector3.ZERO)
		rates.fill(Vector3.ZERO)
		for param in NAMES[id]:
			outfit.set_instance_shader_parameter(param,Vector3.ZERO)

	func advance(outfit: MeshInstance3D, skull: Transform3D, torso: Transform3D,
			motion: Vector3, turn: float, lean: float, dt: float, tracking: bool):
		var rear := id==2
		var side := 0. if rear else (-1. if id==0 else 1.)
		var outward := 1. if rear else -1.
		var root := skull*Vector3(side*.073,.04,outward*.062)
		var support := torso*Vector3(side*.14,.12,outward*.16)
		var point := root.lerp(support,.55)
		var speed := motion+Vector3(point.z,0,-point.x)*turn
		if not tracking:
			anchor=point
			velocity=motion
			return
		speed+=(point-anchor)/dt
		anchor=point
		var accel := ((speed-velocity)/dt).limit_length(18.)
		velocity=speed
		var force := Vector3(-accel.x+side*absf(accel.y)*.10,0.,-accel.z)
		force.z+=outward*(absf(accel.y)*.34+(motion.length()*.46 if rear else lean*21.))
		var fit := BACK_FIT if rear else FRONT_FIT
		var levels := BACK if rear else FRONT
		var steps := ceili(dt*120.)
		var h := dt/steps
		for step in steps:
			var parent := Vector3.ZERO
			for i in offsets.size():
				var profile: Vector4 = fit[i]
				var pos := offsets[i]
				var rate := rates[i]
				var pull := force*profile.w+(parent-pos)*profile.y-rate*profile.z
				if i+1<offsets.size():
					pull+=(offsets[i+1]-pos)*28.
				rate+=pull*h
				pos+=rate*h
				# The resting surface supports the braid from below.
				if pos.z*outward<0.:
					pos.z=0.
					rate.z=0.
				if pos.length_squared()>profile.x*profile.x:
					pos=pos.limit_length(profile.x)
					rate=rate.slide(pos.normalized())
				if motion==Vector3.ZERO and pos.length_squared()<1e-8 and rate.length_squared()<1e-6:
					pos=Vector3.ZERO
					rate=Vector3.ZERO
				offsets[i]=pos
				rates[i]=rate
				parent=pos
		# Shorten the vertical projection as the links swing out.
		var lift := 0.
		var previous := Vector3.ZERO
		for i in offsets.size():
			var length: float = levels[i]-levels[i+1]
			lift+=previous.distance_squared_to(offsets[i])/(2.*length)
			outfit.set_instance_shader_parameter(NAMES[id][i],offsets[i]+Vector3.UP*lift)
			previous=offsets[i]
