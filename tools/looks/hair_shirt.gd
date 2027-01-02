extends SceneTree
# Every hairstyle as it lies on a figure in the clothes they wear, standing still, for hair_shirt.py:
# godot --headless -s ../tools/looks/hair_shirt.gd -- <folder> [bodies]
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Hair = preload("res://hair.gd")
const SHIRTS := ["flax","fine_shirt"]
const FAR := ["Elbow","Hand","Roll","Thumb","Index","Middle","Ring","Little","Thigh","Shin","Boot"]

func _init():
	go.call_deferred()

# Where each corner is, where it was made (own: an import puts them in another order), and what its bones do to a small step there (turn) or how much an arm or a leg carries it (limb).
func placed(piece: MeshInstance3D,rig: Skeleton3D,turns: bool) -> Dictionary:
	var a := piece.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var own := at.duplicate()
	var even := piece.find_blend_shape_by_name("Even")
	if even>=0:
		var to: PackedVector3Array = piece.mesh.surface_get_blend_shape_arrays(0)[even][Mesh.ARRAY_VERTEX]
		for i in at.size():
			at[i] = to[i] if piece.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else at[i]+to[i]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := bones.size()/at.size()
	var moves := []
	var far := []
	for i in piece.skin.get_bind_count():
		var b := piece.skin.get_bind_bone(i)
		if b<0:
			b = rig.find_bone(piece.skin.get_bind_name(i))
		moves.append(rig.get_bone_global_pose(b)*piece.skin.get_bind_pose(i))
		far.append(FAR.any(func(name): return rig.get_bone_name(b).begins_with(name)))
	var out := {"at":[],"own":[],"turn":[],"limb":[],"tris":Array(a[Mesh.ARRAY_INDEX])}
	for i in at.size():
		var all := Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO)
		var limb := 0.0
		for k in n:
			var s := w[i*n+k]
			if s>0.0:
				var t: Transform3D = moves[bones[i*n+k]]
				all = Transform3D(Basis(all.basis.x+t.basis.x*s,all.basis.y+t.basis.y*s,all.basis.z+t.basis.z*s),all.origin+t.origin*s)
				limb += s*float(far[bones[i*n+k]])
		var p := all*at[i]
		out.at.append_array([p.x,p.y,p.z])
		if turns:
			out.own.append_array([own[i].x,own[i].y,own[i].z])
			for c in [all.basis.x,all.basis.y,all.basis.z]:
				out.turn.append_array([c.x,c.y,c.z])
		else:
			out.limb.append(limb)
	return out

func go():
	var args := OS.get_cmdline_user_args()
	var man = load("res://player.gd").new()
	for body in args.slice(1):
		var s := Traveler.new()
		s.set_body(body)
		s.geared = true
		root.add_child(s)
		var out := {"solid":[],"hair":{}}
		for shirt in SHIRTS:
			s.set_guise(Guise.plain(body))
			s.dress("","",shirt,"slate","")
			s.pose(Vector2.ZERO,1.0/60,man)
			for piece in ["WornShirt"] if out.solid else ["WornShirt","Face","Under"]:
				out.solid.append(placed(s.skeleton.get_node(piece),s.skeleton,false))
		for style in Hair.styles(body):
			if style==0 or Hair.STYLES[style].length=="short":
				continue
			var g: Array = Guise.plain(body)
			g[Guise.HAIR] = style
			s.set_guise(g)
			s.dress("","","flax","slate","")
			s.pose(Vector2.ZERO,1.0/60,man)
			var hair: MeshInstance3D = s.skeleton.get_node("Hair")
			out.hair[str(style)] = placed(hair,s.skeleton,true)
			for i in hair.skin.get_bind_count():
				if hair.skin.get_bind_name(i)=="Head":
					var t: Transform3D = s.skeleton.get_bone_global_pose(s.skeleton.find_bone("Head"))*hair.skin.get_bind_pose(i)
					out.hair[str(style)].head = [t.basis.x,t.basis.y,t.basis.z,t.origin].reduce(func(all,v): return all+[v.x,v.y,v.z],[])
		var f := FileAccess.open(args[0]+"/"+body+".json",FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
		s.free()
	quit()
