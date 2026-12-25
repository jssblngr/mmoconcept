extends SceneTree
# What is on every head that can wear something on it, for wear_heads.py: the corners of the face, the hair and the beard
# as they are at rest in the clothes a traveller wears, drawn in as under a hood. godot --headless -s ../tools/looks/wear_heads.gd -- <folder>
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Hair = preload("res://hair.gd")
const Beard = preload("res://beard.gd")
const BODIES := ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f","zo_m","zo_f"]

func _init():
	go.call_deferred()

func go():
	var out: String = OS.get_cmdline_user_args()[0]
	for body in BODIES:
		var s := Traveler.new()
		s.set_body(body)
		s.geared = true
		root.add_child(s)
		s.dress("","","","slate","hide",false,false,"")
		var done := {}
		for face in range(1,6):
			for style in Hair.styles(body):
				var guise: Array = Guise.plain(body)
				guise[Guise.FACE] = face
				guise[Guise.HAIR] = style
				guise[Guise.BEARD] = 0
				keep(s,guise,["Face"] if style==0 else [],"%s/%s_%d" % [out,body,face],done)
				keep(s,guise,["Hair","FaceHair"],"%s/%s_%d_%d" % [out,body,face,style],done)
			for beard in Beard.styles(body):
				var guise: Array = Guise.plain(body)
				guise[Guise.FACE] = face
				guise[Guise.BEARD] = beard
				keep(s,guise,["Beard"],"%s/%s_%d_%d" % [out,body,face,beard],done)
		root.remove_child(s)
		s.free()
	quit()

func keep(s,guise: Array,names: Array,path: String,done: Dictionary):
	if names.is_empty():
		return
	s.set_guise(guise)
	Guise.Face.tuck(s.skeleton,true)
	for name in names:
		var piece: MeshInstance3D = s.skeleton.get_node_or_null(name)
		if piece==null:
			continue
		var arrays := piece.mesh.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size()/at.size()
		var shapes := piece.mesh.surface_get_blend_shape_arrays(0)
		var move := []
		for i in piece.skin.get_bind_count():
			var bone: int = s.skeleton.find_bone(piece.skin.get_bind_name(i)) if piece.skin.get_bind_name(i) else piece.skin.get_bind_bone(i)
			move.append(s.skeleton.get_bone_global_rest(bone)*piece.skin.get_bind_pose(i))
		var there := PackedVector3Array()
		there.resize(at.size())
		for i in at.size():
			var p := at[i]
			for k in shapes.size():
				var much := piece.get_blend_shape_value(k)
				if much!=0.0:
					var to: Vector3 = shapes[k][Mesh.ARRAY_VERTEX][i]
					p += (to-at[i] if piece.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else to)*much
			var q := Vector3.ZERO
			for n in each:
				q += move[bones[i*each+n]]*p*weights[i*each+n]
			there[i] = q
		var f := FileAccess.open("%s_%s.bin" % [path,name],FileAccess.WRITE)
		f.store_32(there.size())
		f.store_buffer(there.to_byte_array())
		f.store_buffer((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
		f.close()
