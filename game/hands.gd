# What the sculpted hands leave out, made once per body from its own pieces
# when they load (character.gd). Every body's skeleton is mirrored about x=0,
# and its sword says where its fist closes.
extends RefCounted

# Fists: the hands with the left one closed like the right.
# Hands: with wrists that reach up into a short sleeve.
static func mend(found: Dictionary, skin: Skin, rig: Skeleton3D):
	if not found.has("Hands"):
		return
	var bind := {}
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		bind[rig.get_bone_name(bone) if bone>=0 else String(skin.get_bind_name(i))] = i
	if found.has("Tunic") and found.has("Linen"):
		for side in ["L","R"]:
			found.Hands = sleeve(found.Hands,[found.Tunic,found.Linen],skin,bind["Elbow"+side],bind["Hand"+side])
	if found.has("Sword"):
		found.Fists = both_closed(found.Hands,bind)
		found["@grip"] = hold(found.Sword,skin,bind.HandR)

# The middle of the sword's handle in the right hand's space.
static func hold(sword: Array,skin: Skin,hand: int) -> Vector3:
	var to: Transform3D = skin.get_bind_pose(hand)
	var box := AABB()
	for p in sword[Mesh.ARRAY_VERTEX]:
		var q: Vector3 = to*p
		if q.z>0:
			box = box.expand(q) if box.size else AABB(q,Vector3.ONE*1e-5)
	return Vector3(box.get_center().x,box.get_center().y,0)

# Points of a piece that follow one forearm.
static func along(piece: Array,elbow: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var points: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = piece[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = piece[Mesh.ARRAY_WEIGHTS]
	var n := bones.size()/points.size()
	for i in points.size():
		for k in n:
			if bones[i*n+k]==elbow and weights[i*n+k]>.6:
				out.append(points[i])
				break
	return out

# A rounded forearm from the wrist up into a sleeve that stops short of it.
# The sculpted one was thinned to a wedge and ends below the cloth.
static func sleeve(hands: Array,shirts: Array,skin: Skin,elbow: int,hand: int) -> Array:
	var top := skin.get_bind_pose(elbow).affine_inverse().origin
	var wrist := skin.get_bind_pose(hand).affine_inverse().origin
	var axis := (wrist-top).normalized()
	var long := top.distance_to(wrist)
	var stub := along(hands,elbow)
	var start := INF
	for p in stub:
		start = minf(start,(p-top).dot(axis))
	# The shorter sleeve decides how much arm has to show.
	var hem := INF
	var cuff := []
	for shirt in shirts:
		var cloth := along(shirt,elbow)
		var last := -INF
		for p in cloth:
			last = maxf(last,(p-top).dot(axis))
		if last<hem:
			hem = last
			cuff = section(cloth,top,axis,last-.05,last)
	if stub.is_empty() or cuff.is_empty() or hem>start+.015:
		return hands
	var narrow := section(points_of(hands,wrist.x),top,axis,long*.93,long*1.03)
	if narrow.is_empty():
		return hands
	var out := hands.duplicate()
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
		out[slot] = hands[slot].duplicate()
	var all: PackedVector3Array = hands[Mesh.ARRAY_VERTEX]
	var n: int = hands[Mesh.ARRAY_BONES].size()/all.size()
	# Bury the wedge in the new arm, and take the skin's colour from the wrist.
	var shades := []
	for i in all.size():
		var t := (all[i]-top).dot(axis)
		if signf(all[i].x)!=signf(wrist.x) or t>long*1.08 or absf(all[i].x)<absf(top.x)*.7:
			continue
		if t>long*.9:
			shades.append(Vector2(hands[Mesh.ARRAY_TEX_UV2][i].y,i))
		elif t<long*.87:
			var core: Vector3 = (narrow[0] as Vector3).lerp(cuff[0],inverse_lerp(long,hem,t))
			core += axis*(t-(core-top).dot(axis))
			out[Mesh.ARRAY_VERTEX][i] = core.lerp(all[i],.45)
	shades.sort()
	var nearest := int(shades[shades.size()*2/3].y)
	var across: Vector3 = narrow[1]
	var up := axis.cross(across)
	const AROUND := 10
	var from := -1
	# How far up the arm, how much of the cuff it fills, how deep in the wrist.
	for step in [[0.0,0.0],[.22,.22],[.55,.72],[1.0,1.0]]:
		var deep := lerpf(long*.985,hem-.04,step[0])
		var full := Vector2(narrow[2],narrow[3])*.93
		var wide := Vector2.ONE*minf(cuff[4]*.84,maxf(full.x,full.y)*1.3)
		var size := full.lerp(wide,step[1])
		var centre: Vector3 = (narrow[0] as Vector3).lerp(cuff[0],step[0])
		centre += axis*(deep-(centre-top).dot(axis))
		var here: int = out[Mesh.ARRAY_VERTEX].size()
		for i in AROUND:
			var way := Vector2.from_angle(TAU*i/AROUND)
			out[Mesh.ARRAY_VERTEX].append(centre+across*way.x*size.x+up*way.y*size.y)
			out[Mesh.ARRAY_NORMAL].append((across*way.x/size.x+up*way.y/size.y).normalized())
			out[Mesh.ARRAY_TEX_UV].append(hands[Mesh.ARRAY_TEX_UV][nearest])
			out[Mesh.ARRAY_TEX_UV2].append(hands[Mesh.ARRAY_TEX_UV2][nearest])
			for k in n:
				out[Mesh.ARRAY_BONES].append(elbow if k==0 else 0)
				out[Mesh.ARRAY_WEIGHTS].append(1.0 if k==0 else 0.0)
		if from>=0:
			for i in AROUND:
				var j := (i+1)%AROUND
				# Front faces run clockwise, seen from outside.
				out[Mesh.ARRAY_INDEX].append_array([from+i,from+j,here+i,from+j,here+j,here+i])
		from = here
	return out

static func points_of(piece: Array,side: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in piece[Mesh.ARRAY_VERTEX]:
		if signf(p.x)==signf(side):
			out.append(p)
	return out

# A slice across a limb: [middle, its wider way, half widths, least radius].
static func section(points: PackedVector3Array,top: Vector3,axis: Vector3,low: float,high: float) -> Array:
	var x := axis.cross(Vector3.FORWARD).normalized()
	var y := axis.cross(x)
	var flat := PackedVector2Array()
	for p in points:
		var t := (p-top).dot(axis)
		if t>=low and t<=high:
			flat.append(Vector2((p-top).dot(x),(p-top).dot(y)))
	if flat.size()<3:
		return []
	var best := [INF]
	for k in 18:
		var way := Vector2.from_angle(PI*k/18)
		var side := way.orthogonal()
		var a := Vector2(INF,-INF)
		var b := Vector2(INF,-INF)
		for q in flat:
			a = Vector2(minf(a.x,q.dot(way)),maxf(a.y,q.dot(way)))
			b = Vector2(minf(b.x,q.dot(side)),maxf(b.y,q.dot(side)))
		if (a.y-a.x)*(b.y-b.x)<best[0]:
			var middle := way*(a.x+a.y)*.5+side*(b.x+b.y)*.5
			best = [(a.y-a.x)*(b.y-b.x),middle,way,(a.y-a.x)*.5,(b.y-b.x)*.5]
	var least := INF
	for q in flat:
		least = minf(least,q.distance_to(best[1]))
	var lie: Vector2 = best[2]
	return [top+x*best[1].x+y*best[1].y,(x*lie.x+y*lie.y).normalized(),best[3],best[4],least]

static func both_closed(hands: Array,bind: Dictionary) -> Array:
	var points: PackedVector3Array = hands[Mesh.ARRAY_VERTEX]
	var n: int = hands[Mesh.ARRAY_BONES].size()/points.size()
	var other := {}
	for name in bind:
		if name.ends_with("R") and bind.has(name.left(-1)+"L"):
			other[bind[name]] = bind[name.left(-1)+"L"]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
	out[Mesh.ARRAY_BONES] = PackedInt32Array()
	out[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
	out[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var right := {}
	for flip in [false,true]:
		right.clear()
		for i in points.size():
			if points[i].x<=0:
				continue
			right[i] = out[Mesh.ARRAY_VERTEX].size()
			var over := Vector3(-1 if flip else 1,1,1)
			out[Mesh.ARRAY_VERTEX].append(points[i]*over)
			out[Mesh.ARRAY_NORMAL].append(hands[Mesh.ARRAY_NORMAL][i]*over)
			out[Mesh.ARRAY_TEX_UV].append(hands[Mesh.ARRAY_TEX_UV][i])
			out[Mesh.ARRAY_TEX_UV2].append(hands[Mesh.ARRAY_TEX_UV2][i])
			for k in n:
				var bone: int = hands[Mesh.ARRAY_BONES][i*n+k]
				out[Mesh.ARRAY_BONES].append(other.get(bone,bone) if flip else bone)
				out[Mesh.ARRAY_WEIGHTS].append(hands[Mesh.ARRAY_WEIGHTS][i*n+k])
		var index: PackedInt32Array = hands[Mesh.ARRAY_INDEX]
		for t in range(0,index.size(),3):
			if right.has(index[t]) and right.has(index[t+1]) and right.has(index[t+2]):
				out[Mesh.ARRAY_INDEX].append_array([right[index[t]],right[index[t+(2 if flip else 1)]],right[index[t+(1 if flip else 2)]]])
	return out
