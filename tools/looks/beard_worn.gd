extends SceneTree
# Every beard on what is worn, as the game has them, standing and with the head bent, for beard_worn.py:
# godot --headless -s ../tools/looks/beard_worn.gd -- <folder> <bodies, by commas> [beards, by commas] [what is worn, by commas: cut+shirt]
# Of each piece it keeps how it was made and what its bones do to it, and beard_worn.py puts the two together.
const Traveler = preload("res://traveler.gd")
const Beard = preload("res://beard.gd")
const Manners = preload("res://voyage/manners.gd")
const Man = preload("res://player.gd")
const WORN := ["+","+flax","+fine_shirt","+quilted_coat","+leather_chest","+mail_chest","+plate_chest","+requited_chest",
	"sun_tabard+flax","sun_tabard+fine_shirt","sun_tabard+quilted_coat","sun_tabard+leather_chest","sun_tabard+mail_chest","sun_tabard+plate_chest","sun_tabard+requited_chest","sun_tabard+",
	"fern+flax","fern+mail_chest","fern+plate_chest","ember+flax","ember+mail_chest","ember+plate_chest",
	"dusk+flax","dusk+mail_chest","dusk+plate_chest","nells_coat+flax","nells_coat+mail_chest","nells_coat+plate_chest"]
const AWAY := ["Hair","FaceHair","Ornament","Torch","Beard"]

func _init():
	go.call_deferred()

func packed(list) -> String:
	return Marshalls.raw_to_base64(list.to_byte_array()) if list!=null and list.size() else ""

func made(piece: MeshInstance3D) -> Dictionary:
	var a := piece.mesh.surface_get_arrays(0)
	var out := {"at":packed(a[Mesh.ARRAY_VERTEX]),"way":packed(a[Mesh.ARRAY_NORMAL]),"tris":packed(a[Mesh.ARRAY_INDEX]),"bones":packed(a[Mesh.ARRAY_BONES]),
		"weights":packed(a[Mesh.ARRAY_WEIGHTS]),"uv2":packed(a[Mesh.ARRAY_TEX_UV2]),"colour":packed(a[Mesh.ARRAY_COLOR]),"shapes":{},"whole":piece.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED}
	if piece.name=="Beard":
		var shapes := piece.mesh.surface_get_blend_shape_arrays(0)
		for i in shapes.size():
			out.shapes[String(piece.mesh.get_blend_shape_name(i))] = packed(shapes[i][Mesh.ARRAY_VERTEX])
	return out

func hangs(piece: MeshInstance3D,rig: Skeleton3D) -> Dictionary:
	var moves := PackedFloat32Array()
	for i in piece.skin.get_bind_count():
		var b := piece.skin.get_bind_bone(i)
		if b<0:
			b = rig.find_bone(piece.skin.get_bind_name(i))
		var t := rig.get_bone_global_pose(b)*piece.skin.get_bind_pose(i)
		for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
			moves.append_array([v.x,v.y,v.z])
	var out := {"moves":packed(moves),"deep":0.0,"tuck":0.0,"shapes":{}}
	var paint := piece.material_override as ShaderMaterial
	if paint and String(piece.name).begins_with("Worn"):
		out.deep = paint.get_shader_parameter("deep") if paint.get_shader_parameter("deep")!=null else 0.0
		out.tuck = paint.get_shader_parameter("tuck") if paint.get_shader_parameter("tuck")!=null else 0.0
	if piece.name=="Beard":
		for i in piece.get_blend_shape_count():
			out.shapes[String(piece.mesh.get_blend_shape_name(i))] = piece.get_blend_shape_value(i)
	return out

func go():
	var args := OS.get_cmdline_user_args()
	var only := Array(args[2].split(",",false)).map(func(n): return int(n)) if args.size()>2 else []
	var worn := Array(args[3].split(",",false)) if args.size()>3 else WORN
	for body in args[1].split(","):
		var out := {"made":{},"seen":[]}
		var known := {}
		for on in worn:
			for bent in [false,true]:
				var s := Traveler.new()
				s.set_body(body)
				s.geared = on!="painted"
				root.add_child(s)
				if on=="painted":
					s.dress("","","flax")
				else:
					s.dress(on.get_slice("+",0),"",on.get_slice("+",1),"slate","hide")
				s.arm("")
				s.set_guise([1,0,0,0,8,0,0,0,0,0])
				var man := Man.new()
				if bent:
					s.acting = Manners.new()
					s.acting.gaze = Vector3(0,-2.0,-3.0)
				for i in 70:
					s.pose(Vector2.ZERO,1.0/60,man,false)
				var seen := {"on":on,"bent":bent,"nod":Beard.bent(s.skeleton),"cloth":[],"beards":{}}
				for piece: MeshInstance3D in s.skeleton.find_children("*","MeshInstance3D",true,false):
					if String(piece.name) in AWAY or not piece.is_visible_in_tree() or piece.skin==null or piece.mesh==null or piece.mesh.get_surface_count()==0:
						continue
					var id := piece.mesh.get_instance_id()
					if not known.has(piece.mesh):
						known[piece.mesh] = str(known.size())
						out.made[known[piece.mesh]] = made(piece)
					seen.cloth.append(hangs(piece,s.skeleton).merged({"name":String(piece.name),"made":known[piece.mesh]}))
				for style in Beard.styles(body):
					if not Beard.grown(style) or only and style not in only:
						continue
					s.set_guise([1,0,0,0,style,0,0,0,0,0])
					s.pose(Vector2.ZERO,0.0,man,false)
					if bent:
						for i in 70:
							s.pose(Vector2.ZERO,1.0/60,man,false)
					else:
						for i in 20:
							s.pose(Vector2.ZERO,1.0/60,man,false)
					var beard: MeshInstance3D = s.skeleton.get_node("Beard")
					var key := "beard%d" % style
					if not out.made.has(key):
						out.made[key] = made(beard)
					seen.beards[str(style)] = hangs(beard,s.skeleton)
				out.seen.append(seen)
				s.free()
		var f := FileAccess.open(args[0]+"/"+body+".json",FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
		print(body," ",out.seen.size()," ways, ",out.made.size()," pieces")
	quit()
