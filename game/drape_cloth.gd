# Loose cloth with weight, for the painted travellers. A garment hangs from a
# small net of points: columns round the body, rows down the fall. The top row
# rides the collar, or the crown for a raised hood. Every other point is pulled down, held at its length from
# the point above, kept off the arms and body, and carried by its own momentum.
# Each point drives one extra bone. Looks only: nothing in play reads it.
extends RefCounted

const STIFF := 46.0      # pull back to the cut of the garment, per second squared
const DAMP := 7.5
const AIR := 2.1         # how hard moving air pushes the cloth back
const HEFT := 0.55       # share of a start, stop or turn the cloth feels
const GRAVITY := 9.8
const STEP := 1.0/90.0
const LIMBS := [["ArmR","ElbowR"],["ElbowR","HandR"],["ArmL","ElbowL"],["ElbowL","HandL"],
	["ThighR","ShinR"],["ShinR","BootR"],["ThighL","ShinL"],["ShinL","BootL"]]

var rig: Skeleton3D
var piece: MeshInstance3D
var rows := 0
var cols := 0
var count := 0
var closed := false
var rest := PackedVector3Array()
var arm := PackedFloat32Array()
var head := PackedFloat32Array()
var side := PackedInt32Array()
var pinned := PackedByteArray()
var core := Vector3.INF
var worn := false     # A raised hood: held by the crown and the collar, so it sways less.
var rides := []       # A short cape: every bone each point already followed, and how much.
var size := 1.0
var drop := PackedFloat32Array()
var across := PackedFloat32Array()
var bones := PackedInt32Array()
var at := PackedVector3Array()
var rate := PackedVector3Array()
var goal := PackedVector3Array()
var aim: Array[Quaternion] = []
var limbs := []
var room := []
var follow := {}
var cut_to_fit := false   # A tailored cloak over the shirt body: kept off the sleeves and hips.
var behind := PackedFloat32Array()  # How firmly each point of a long fall stays behind the hips.
var _waist := Vector3.ZERO
var settled := false
var last_velocity := Vector3.ZERO
var last_yaw := 0.0

# Hang a garment on a figure. Call before its animation tree is built, because
# the net adds bones to the skeleton. Without a shape the figure's own cape
# already hangs on bones of these names, and the net only moves them.
func _init(skeleton: Skeleton3D, shape: Mesh, bind: Skin, net: Dictionary, label: String):
	rig = skeleton
	cols = int(net.cols)
	rows = int(net.rows)
	count = cols*rows
	closed = net.get("closed",false)
	for p in net.rest:
		rest.append(Vector3(p[0],p[1],p[2]))
	arm = PackedFloat32Array(net.arm)
	head = PackedFloat32Array(net.get("head",[]))
	if head.is_empty():
		head.resize(count)
	for s in net.side:
		side.append(0 if s=="R" else 1)
	for i in count:
		pinned.append(int(net.pin[i]) if net.has("pin") else int(i%rows==0))
	if net.has("core"):
		core = Vector3(net.core[0],net.core[1],net.core[2])
		worn = true
	var strand := int(net.get("strand",cols))
	at = rest.duplicate()
	goal = rest.duplicate()
	rate.resize(count)
	aim.resize(count)
	for i in count:
		var name := label+"%d_%d"%[i/rows,i%rows]
		var bone := rig.find_bone(name) if shape==null else rig.add_bone(name)
		rig.set_bone_rest(bone,Transform3D(Basis.IDENTITY,rest[i]))
		rig.reset_bone_pose(bone)
		bones.append(bone)
		drop.append(rest[i].distance_to(rest[i-1]) if i%rows else 0.0)
		var beside := i+rows
		if beside>=count:
			beside = i%rows if closed else -1
		elif (i/rows)%strand==strand-1:
			beside = -1  # A hood has a left and a right half.
		across.append(rest[i].distance_to(rest[beside]) if beside>=0 else -1.0)
	cut_to_fit = shape!=null and label in ["Cloak","Fall"]
	for name in ["Chest","Head","ArmR","ArmL","Hips"]:
		follow[name] = [rig.find_bone(name),rig.get_bone_global_rest(rig.find_bone(name)).affine_inverse()]
	_waist = rig.get_bone_global_rest(follow.Chest[0]).origin
	size = net.get("scale",1.)
	if label=="Fall":
		var seat := rig.get_bone_global_rest(follow.Hips[0]).origin.y
		for p in rest:
			behind.append(smoothstep(_waist.y+.06*size,seat,p.y))
	for shares in net.get("rides",[]):
		var held := []
		for share in shares:
			var bone := rig.find_bone(share[0])
			held.append([bone,rig.get_bone_global_rest(bone).affine_inverse(),float(share[1])])
		rides.append(held)
	for i in LIMBS.size():
		if net.radius.get(LIMBS[i][0],0.)<=0.:
			continue
		var from := rig.get_bone_global_rest(rig.find_bone(LIMBS[i][0])).origin
		var to := rig.get_bone_global_rest(rig.find_bone(LIMBS[i][1])).origin
		var thick: float = net.radius[LIMBS[i][0]]
		limbs.append([rig.find_bone(LIMBS[i][0]),rig.find_bone(LIMBS[i][1])])
		# Where the painted cut already sits closer than the sleeve, keep its fit.
		var gaps := PackedFloat32Array()
		for p in rest:
			gaps.append(minf(thick+.022,p.distance_to(Geometry3D.get_closest_point_to_segment(p,from,to))))
		room.append(gaps)
	if shape==null:
		return
	# Bind by name, so the garment follows this figure's own collar.
	var skin := Skin.new()
	for i in bind.get_bind_count():
		var name := String(bind.get_bind_name(i))
		var bone := rig.find_bone(name)
		if bone<0:
			bone = rig.find_bone(label+name.substr(1))
		skin.add_bind(bone,rig.get_bone_global_rest(bone).affine_inverse())
	piece = MeshInstance3D.new()
	piece.mesh = shape
	piece.skin = skin
	rig.add_child(piece)
	piece.skeleton = NodePath("..")

func reset():
	settled = false

# Somebody too far off for it to show: the cloth goes where the chest goes, in one piece.
# It falls into its folds again as soon as advance() is asked.
func carry():
	settled = false
	var chest := _ride("Chest")
	var turn := chest.basis.get_rotation_quaternion()
	for i in count:
		rig.set_bone_pose_position(bones[i],chest*rest[i])
		rig.set_bone_pose_rotation(bones[i],turn)

func advance(travel: Vector2, yaw: float, dt: float):
	if not rides.is_empty():
		sway(travel,yaw,dt)
		return
	var chest := _ride("Chest")
	var skull := _ride("Head")
	var sleeves := [_ride("ArmR"),_ride("ArmL")]
	for i in count:
		var base: Vector3 = chest*rest[i]
		var turn := chest.basis.get_rotation_quaternion()
		if arm[i]>.001:
			var sleeve: Transform3D = sleeves[side[i/rows]]
			base = base.lerp(sleeve*rest[i],arm[i])
			turn = turn.slerp(sleeve.basis.get_rotation_quaternion(),arm[i])
		if head[i]>.001:
			base = base.lerp(skull*rest[i],head[i])
			turn = turn.slerp(skull.basis.get_rotation_quaternion(),head[i])
		goal[i] = base
		aim[i] = turn
	var segments := []
	for limb in limbs:
		segments.append([rig.get_bone_global_pose(limb[0]).origin,rig.get_bone_global_pose(limb[1]).origin])
	# A paused frame, a correction or a new pose is not a tug on the cloth.
	var fresh := not settled or dt<=0. or dt>.16 or travel.length()>dt*12.
	var velocity := Vector3.ZERO
	var pull := Vector3.ZERO
	var spin := 0.0
	if not fresh:
		velocity = last_velocity.lerp(Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt,1.-exp(-dt*22.))
		pull = ((velocity-last_velocity)/dt).limit_length(16.)
		spin = clampf(angle_difference(last_yaw,yaw)/dt,-7.,7.)
	last_velocity = velocity
	last_yaw = yaw
	if fresh:
		at = goal.duplicate()
		rate.fill(Vector3.ZERO)
	settled = true
	var steps := 10 if fresh else clampi(ceili(dt/STEP),1,8)
	var h := STEP if fresh else dt/steps
	# The cut already hangs plumb on an upright chest. Leaning turns gravity.
	var wind := (-velocity*AIR-pull*HEFT)*(.4 if worn else 1.)
	var grip := STIFF*(2.2 if worn else 1.)
	var middle := chest*_waist
	var hips := _ride("Hips")
	var from_hips := hips.affine_inverse()
	var middle_of_head := skull*core if core.is_finite() else Vector3.ZERO
	var still := exp(-DAMP*h)
	for step in steps:
		for i in count:
			if pinned[i]:
				at[i] = goal[i]
				continue
			var loose := float(i%rows)/(rows-1)
			var force := (goal[i]-at[i])*grip*(2.4-1.4*loose)+wind*loose
			force += (Vector3.DOWN-aim[i]*Vector3.DOWN)*GRAVITY*(.35 if worn else 1.)
			if spin and not worn:
				var arm_out := at[i]-middle
				force += (Vector3(-arm_out.z,0,arm_out.x)*spin*4.5+Vector3(arm_out.x,0,arm_out.z)*spin*spin*.35)*loose
			rate[i] = (rate[i]+force*h)*still
			var was := at[i]
			var p := was+rate[i]*h
			# Off the sleeves.
			for k in segments.size():
				var near: Vector3 = Geometry3D.get_closest_point_to_segment(p,segments[k][0],segments[k][1])
				var gap := p-near
				var need: float = room[k][i]
				if gap.length_squared()<need*need and gap.length_squared()>1e-8:
					p = near+gap.normalized()*need
			if core.is_finite():
				# Cloth rests on the head and never sinks into it.
				var out := p-middle_of_head
				var least := rest[i].distance_to(core)*.955
				if out.length_squared()<least*least:
					p = middle_of_head+out.normalized()*least
			if not behind.is_empty() and behind[i]>0.:
				# A leaning back must not leave the hem of the shirt outside.
				var seat := from_hips*p
				seat.z += maxf(rest[i].z-seat.z,0.)*behind[i]
				p = hips*seat
			p.y = maxf(p.y,.012)
			# Woven cloth hardly stretches: hold the fall, then the neighbours.
			var up := at[i-1]
			var fall := p.distance_to(up)
			p = up+(p-up).normalized()*(clampf(fall,drop[i]*.88,drop[i]*1.04) if worn else drop[i])
			if worn:
				# The brim is held at the brow. Slack grows toward the collar.
				p = goal[i]+(p-goal[i]).limit_length(.006+.075*(1.-head[i]))
			at[i] = p
			rate[i] = (p-was)/h
		for i in count:
			var width := across[i]
			if width<0. or pinned[i]:
				continue
			var j := i+rows if i+rows<count else i%rows
			var gap := at[j]-at[i]
			var size := gap.length()
			var slack := size-width*1.03 if size>width*1.03 else minf(0.,size-width*.72)
			if slack:
				var shift := gap*(slack*.4/maxf(size,1e-4))
				at[i] += shift
				if not pinned[j]:
					at[j] -= shift
	for i in count:
		var turn := aim[i]
		if i%rows:
			var cut := turn*(rest[i]-rest[i-1])
			var hang := at[i]-at[i-1]
			if cut.length_squared()>1e-8 and hang.length_squared()>1e-8:
				var swing := Quaternion(cut.normalized(),hang.normalized())
				turn = (Quaternion.IDENTITY.slerp(swing,.5) if worn else swing)*turn
		rig.set_bone_pose_position(bones[i],at[i])
		rig.set_bone_pose_rotation(bones[i],turn)

# A short cape keeps the cut and lift it was painted and posed with, sleeves and
# all. Its weight shows as sway round that: it trails, swings wide and settles.
func sway(travel: Vector2, yaw: float, dt: float):
	var held := {}
	for i in count:
		var spot := Vector3.ZERO
		var turn := Quaternion(0,0,0,0)
		var first := Quaternion.IDENTITY
		for k in rides[i].size():
			var share: Array = rides[i][k]
			if not held.has(share[0]):
				var pose: Transform3D = rig.get_bone_global_pose(share[0])*share[1]
				held[share[0]] = [pose,pose.basis.get_rotation_quaternion()]
			var now: Array = held[share[0]]
			spot += (now[0]*rest[i])*share[2]
			if k==0:
				first = now[1]
			turn += now[1]*(share[2]*(1. if first.dot(now[1])>=0. else -1.))
		goal[i] = spot
		aim[i] = turn.normalized()
	var fresh := not settled or dt<=0. or dt>.16 or travel.length()>dt*12.
	var velocity := Vector3.ZERO
	var pull := Vector3.ZERO
	var spin := 0.0
	if not fresh:
		velocity = last_velocity.lerp(Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt,1.-exp(-dt*22.))
		pull = ((velocity-last_velocity)/dt).limit_length(16.)
		spin = clampf(angle_difference(last_yaw,yaw)/dt,-7.,7.)
	last_velocity = velocity
	last_yaw = yaw
	settled = true
	var middle := _ride("Chest")*_waist
	var steps := 1 if fresh else clampi(ceili(dt/STEP),1,8)
	var h := dt/steps
	var still := exp(-DAMP*h)
	var wind := -velocity*AIR-pull*HEFT
	# Here at[] is how far each point has drifted from its painted place.
	if fresh:
		at.fill(Vector3.ZERO)
		rate.fill(Vector3.ZERO)
	else:
		for step in steps:
			for i in count:
				var loose := float(i%rows)/(rows-1)
				if loose==0.:
					continue
				var out := goal[i]-middle
				out.y = 0.
				var force := -at[i]*STIFF+wind*loose
				force += (Vector3(-out.z,0,out.x)*spin*4.5+out*spin*spin*.35)*loose
				rate[i] = (rate[i]+force*h)*still
				var p := at[i]+rate[i]*h
				# Never into the body, and it lifts as it swings out.
				out = out.normalized()
				var inward := minf(p.dot(out)+.012*size*loose,0.)
				p -= out*inward
				p = p.limit_length(.17*size*loose)
				rate[i] = (p-at[i])/h
				at[i] = p
			for i in count:
				# Neighbours share their drift, so folds stay whole.
				var j := i+rows
				if j<count:
					var gap := (at[j]-at[i])*.12
					at[i] += gap
					at[j] -= gap
	var spots := PackedVector3Array()
	for i in count:
		spots.append(goal[i]+at[i])
	if cut_to_fit:
		for k in limbs.size():
			var from := rig.get_bone_global_pose(limbs[k][0]).origin
			var to := rig.get_bone_global_pose(limbs[k][1]).origin
			for i in count:
				if i%rows==0 or room[k][i]<=0.:
					continue
				var near: Vector3 = Geometry3D.get_closest_point_to_segment(spots[i],from,to)
				var gap := spots[i]-near
				if gap.length()<room[k][i] and gap.length_squared()>1e-8:
					spots[i] = near+gap.normalized()*room[k][i]
	for i in count:
		var turn := aim[i]
		if i%rows:
			var cut := goal[i]-goal[i-1]
			var hang := spots[i]-spots[i-1]
			if cut.length_squared()>1e-8 and hang.length_squared()>1e-8:
				turn = Quaternion(cut.normalized(),hang.normalized())*turn
		rig.set_bone_pose_position(bones[i],spots[i])
		rig.set_bone_pose_rotation(bones[i],turn)

func _ride(name: String) -> Transform3D:
	return rig.get_bone_global_pose(follow[name][0])*follow[name][1]
