# Faces a traveller may choose (guise.gd FACE). 0 is the painted one. Any other is
# a head, neck and open collar of its own, hung on the same two bones, with the
# painted head left off the body. Every face of a body has the same bald skull, so
# any hairstyle (hair.gd) cut for that body fits all of them, and a face names the
# one it comes with. The first three men have hair of their own instead. Made by
# tools/looks/face_build.sh; docs/looks.md and docs/art/looks/faces say how.
extends RefCounted

const Tone = preload("res://tone.gd")
const Hair = preload("res://hair.gd")
const Ornament = preload("res://ornament.gd")
const Beard = preload("res://beard.gd")
const FOLDER := "res://art/painted/"
const FACES := "res://art/painted/faces/"
const PIECES := ["Face","FaceHair","Hair","Beard","Back","Mend","Ornament"]
static var _known := {}
static var _bodies := {}
static var _paints := {}

# How each face is coloured as made: skin, hair (its brows) and eyes, the hands to
# go with it, and the hair it comes with: a style and its tint, or locks of its own.
static func known(body: String,face: int) -> Dictionary:
	return facts("%s_%d" % [body,face])

static func facts(name: String) -> Dictionary:
	var body := name.get_slice("_",0)+"_"+name.get_slice("_",1)
	if not _known.has(body):
		_known[body] = load(FACES+body+".json").data if ResourceLoader.exists(FACES+body+".json") else {}
	return _known[body].get(name.get_slice("_",2),{})

static func colour(parts: Array) -> Vector3:
	return Vector3(parts[0],parts[1],parts[2])

# What is on the skeleton now, if it is not the painted head.
static func worn(skeleton: Skeleton3D) -> int:
	return skeleton.get_meta("face",0)

# Everything that is drawn as part of the person.
static func parts(skeleton: Skeleton3D) -> Array:
	return (["Outfit"]+PIECES).map(func(n): return skeleton.get_node_or_null(n)).filter(func(n): return n!=null)

# Puts a face on a painted figure, or gives it back its own. inks are the colours
# chosen for skin, hair and eyes, or null for as made. style is the hair chosen,
# or 0 for the hair the face comes with. beard is the same, and chin its colour, or
# null for the hair's.
static func wear(skeleton: Skeleton3D,body: String,face: int,inks: Array,style := 0,beard := 0,chin = null):
	swap(skeleton,body,face)
	if face==0:
		return
	var name := "%s_%d" % [body,face]
	beard = Beard.worn(body,face,beard)
	var dye: Color = tint(body,face,inks[1] if chin==null else chin)
	# A new neck (NECKS) has a picture of its own, without the shadow of a deep collar.
	var neck := "_neck" if skeleton.has_meta("gear") and NECKS.has(body) else ""
	skeleton.get_node("Face").material_override = paint(name,neck,inks,beard,dye if inks[1]!=null or chin!=null or beard>0 else null)
	groom(skeleton,body,face,inks[1],style)
	# Of the hair's own colour, it has to look like the hair that is beside it.
	var hair := Hair.fitting(body,style) if Hair.fitting(body,style) else int(known(body,face).get("style",0))
	Beard.wear(skeleton,body,face,beard,dye,Beard.depth(hair) if dye==tint(body,face,inks[1]) else Beard.depth(-1))

# The colour of the hair they have on: the one chosen, or the face's own.
static func tint(body: String,face: int,ink) -> Color:
	if ink!=null:
		return Color(ink.x,ink.y,ink.z)
	var was := known(body,face)
	return Color(was.tint) if was.has("tint") else Color(was.locks[0],was.locks[1],was.locks[2])

# The head itself: the painted one off and a new one on, or back.
static func swap(skeleton: Skeleton3D,body: String,face: int):
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	if worn(skeleton)!=face:
		# Held until the next face is on, or mend() must cut the cloth out again.
		var _cloth := parts(skeleton).filter(func(p): return p.name in ["Back","Mend"]).map(func(p): return p.mesh)
		for n in PIECES:
			drop(skeleton,n)
		if not skeleton.has_meta("painted_mesh"):
			skeleton.set_meta("painted_mesh",outfit.mesh)
		var whole: ArrayMesh = skeleton.get_meta("painted_mesh")
		var tucks := range(outfit.get_blend_shape_count()).map(func(i): return outfit.get_blend_shape_value(i))
		var paint := outfit.get_surface_override_material(0)
		# In the clothes they wear the figure is another one, with no cloak of its own to mend.
		var geared := skeleton.has_meta("gear")
		outfit.mesh = headless(body+("_gear" if geared else ""),whole) if face else whole
		outfit.set_surface_override_material(0,paint)
		for i in tucks.size():
			outfit.set_blend_shape_value(i,tucks[i])
		skeleton.set_meta("face",face)
		if face:
			hang(skeleton,"%s%s_%d" % [FACES,body,face],"Face")
			if geared:
				broaden(skeleton,"%s_%d" % [body,face],body)
				set_foot(skeleton,"%s_%d" % [body,face],body)
				unfold(skeleton,"%s_%d" % [body,face],body)
			else:
				mend(skeleton,body)
			# A sheet under a rip that a painted plait left in the cloak: of the figure's own cloth, in its colours.
			if not geared and ResourceLoader.exists(FACES+body+"_mend.glb"):
				hang(skeleton,FACES+body+"_mend","Mend")
				skeleton.get_node("Mend").set_surface_override_material(0,paint)
			tuck(skeleton,skeleton.get_meta("hooded",false))

# The same for a Thoom or a Fen, whose colours are the whole figure's business
# (guise.gd hide()): hide is the head's paint, or null for as made. style is the crown
# worn, or 0 for a bare head.
static func beast(skeleton: Skeleton3D,body: String,face: int,hide: Material,style: int,crest: Color):
	swap(skeleton,body,face)
	skeleton.get_node("Face").material_override = hide if hide else plain("%s_%d" % [body,face])
	style = Hair.fitting(body,style)
	if style==0 or style==Hair.NO_CREST:
		drop(skeleton,"Hair")
	else:
		top(skeleton,body,face,style,crest)

# Under a raised hood the hair draws in and the ears lie flat, so that nothing pokes through it.
# Whatever else is ever put on a head has to call this too, a hat or a helm: hair then stands
# no more than CLEAR (tests/hair.gd) off the skull and what is worn in it is put away. True for
# as long as anything is on, so a hood let down over a helm must not say false.
static func tuck(skeleton: Skeleton3D,away: bool):
	skeleton.set_meta("hooded",away)
	Hair.tuck(skeleton,away)
	Beard.tuck(skeleton,away)
	Ornament.tuck(skeleton,away)
	var head: MeshInstance3D = skeleton.get_node_or_null("Face")
	if head and head.get_blend_shape_count()>0:
		head.set_blend_shape_value(0,1.0 if away else 0.0)
	hat(skeleton)

# The hair that the first three men came with has no shape to draw in to, so nothing of it is seen under a hat.
static func hat(skeleton: Skeleton3D):
	var own: MeshInstance3D = skeleton.get_node_or_null("FaceHair")
	if own:
		own.visible = not load("res://worn.gd").covers(skeleton.get_meta("worn",{}))

static func drop(skeleton: Skeleton3D,name: String):
	var old := skeleton.get_node_or_null(name)
	if old:
		old.mesh = null
		skeleton.remove_child(old)
		old.free()

# Its hair: the style chosen or the one it comes with, in the colour chosen or its own.
static func groom(skeleton: Skeleton3D,body: String,face: int,ink,style: int):
	var was := known(body,face)
	style = Hair.fitting(body,style)
	if style==0:
		style = int(was.get("style",0))
	if style==0:
		drop(skeleton,"Hair")
		if not skeleton.has_node("FaceHair"):
			hang(skeleton,"%s%s_%d_hair" % [FACES,body,face],"FaceHair")
			hat(skeleton)
		skeleton.get_node("FaceHair").material_override = strands("%s_%d" % [body,face],ink)
		return
	drop(skeleton,"FaceHair")
	top(skeleton,body,face,style,tint(body,face,ink))

# One of the shared hairstyles or crowns, moved to sit on this face's skull.
static func top(skeleton: Skeleton3D,body: String,face: int,style: int,tint: Color):
	var hair: MeshInstance3D = skeleton.get_node_or_null("Hair")
	if hair==null or hair.get_meta("style")!=style:
		drop(skeleton,"Hair")
		hair = Hair.piece(body,style,tint)
		hair.set_meta("style",style)
		hair.layers = skeleton.get_node("Outfit").layers
		hair.skin = fitted(hair.skin,known(body,face).get("hang",[]))
		seat(skeleton,hair)
		skeleton.add_child(hair)
		Hair.tuck(skeleton,skeleton.get_meta("hooded",false))
	hair.get_surface_override_material(0).set_shader_parameter("tint",Tone.ink(tint))

# Hair is cut to the painted heads, which look a little aside and are not quite even.
# A new face looks straight ahead and has two sides alike, so what hangs on its head
# is moved to match: three rows of four, worked out by face_build.py.
static func fitted(skin: Skin,move: Array) -> Skin:
	if move.is_empty():
		return skin
	var to := Transform3D(Vector3(move[0],move[4],move[8]),Vector3(move[1],move[5],move[9]),
		Vector3(move[2],move[6],move[10]),Vector3(move[3],move[7],move[11]))
	var out: Skin = skin.duplicate()
	for i in out.get_bind_count():
		if out.get_bind_name(i)=="Head":
			out.set_bind_pose(i,out.get_bind_pose(i)*to)
	return out

# Long hair and beards lie on the painted cloak and move with its cloth. In the clothes they
# wear there is no such cloak, so there it lies on the shoulders.
static func seat(skeleton: Skeleton3D,piece: MeshInstance3D):
	if not skeleton.has_meta("gear"):
		return
	var skin: Skin = piece.skin.duplicate()
	for i in skin.get_bind_count():
		if skeleton.find_bone(skin.get_bind_name(i))<0:
			skin.set_bind_name(i,"Chest")
			skin.set_bind_pose(i,skeleton.get_bone_global_rest(skeleton.find_bone("Chest")).affine_inverse())
	piece.skin = skin

# The Halfling woman's neck was made to vanish in the thick collar of the painted cloak. Over a
# shirt it was a thin bent pipe with her head floating on it. In the clothes they wear it is thrown
# away for a new one: a straight round tube, shaped like the Halfling man's but slimmer, and her
# head sits on her shoulders as his does. from and to: heights where it meets the skull and the
# shirt, and join where it stops following the chest. top and collar: how far it reaches there to the front, the back and the sides, about the
# middle (x, z). low: how much lower the head sits.
# tools/looks/gear_mend.py has the same numbers and the same sum, to cut the shirt.
const NECKS := {"halfling_f": {"from": .940, "join": .862, "to": .788, "top": Vector3(.045,.061,.050), "collar": Vector3(.034,.068,.064), "x": .006, "z": .0, "low": .036}}

static func broaden(skeleton: Skeleton3D,name: String,body: String):
	if not NECKS.has(body):
		return
	var head: MeshInstance3D = skeleton.get_node("Face")
	var was: WeakRef = _bodies.get(name+"_broad")
	var broad: ArrayMesh = was.get_ref() if was else null
	if broad==null:
		broad = let_out(head.mesh,head.skin,NECKS[body])
		_bodies[name+"_broad"] = weakref(broad)
	head.mesh = broad

# The painted Alder man holds his head well forward, and in the clothes he wears it sits this much further back over his
# chest. The foot of his neck stayed behind: the neck was bent, and came out in front. Here the foot goes back with the head.
# tools/looks/gear_mend.py has the same numbers.
const FOOT := {"elf_m": Vector3(0,0,.0293)}

static func set_foot(skeleton: Skeleton3D,name: String,body: String):
	if not FOOT.has(body):
		return
	var head: MeshInstance3D = skeleton.get_node("Face")
	var was: WeakRef = _bodies.get(name+"_foot")
	var set: ArrayMesh = was.get_ref() if was else null
	if set==null:
		set = footed(head.mesh,head.skin,FOOT[body])
		_bodies[name+"_foot"] = weakref(set)
	head.mesh = set

# How much of each place follows the chest.
static func held(arrays: Array,skin: Skin) -> PackedFloat32Array:
	var chest := range(skin.get_bind_count()).filter(func(i): return skin.get_bind_name(i)=="Chest")
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var out := PackedFloat32Array()
	out.resize(arrays[Mesh.ARRAY_VERTEX].size())
	var n := bones.size()/out.size()
	for i in bones.size():
		if bones[i] in chest:
			out[i/n] += weights[i]
	return out

static func footed(whole: ArrayMesh,skin: Skin,by: Vector3) -> ArrayMesh:
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var much := held(arrays,skin)
	var moved := {}
	for i in at.size():
		if much[i]>0.0:
			moved[i] = by*much[i]
			at[i] += moved[i]
	arrays[Mesh.ARRAY_VERTEX] = at
	return again(whole,arrays,moved)

static func let_out(whole: ArrayMesh,skin: Skin,by: Dictionary) -> ArrayMesh:
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var all := held(arrays,skin)
	var moved := {}
	for i in at.size():
		var held := all[i]
		var p := at[i]
		# All that follows the chest is neck, and the nape and the sides below the ears, but
		# nothing of the jaw.
		var neck := maxf(held,smoothstep(by.from+.012,by.from-.022,p.y)*smoothstep(by.z-.030,by.z+.004,p.z))
		if neck<.001:
			continue
		var much := smoothstep(by.from,by.to,p.y)
		var wide: Vector3 = by.top.lerp(by.collar,much)
		# What hangs on below, to close the collar, is drawn in under the shirt.
		wide *= 1.0-.45*smoothstep(by.to,by.to-.030,p.y)
		var way := Vector2(p.x-by.x,p.z-by.z).normalized()
		var deep := wide.x if way.y<0.0 else wide.y
		var round := 1.0/sqrt(way.x*way.x/(wide.z*wide.z)+way.y*way.y/(deep*deep))
		# Under the skull it only fills the hollow.
		round = lerpf(maxf(round,Vector2(p.x-by.x,p.z-by.z).length()),round,held)
		# The head sits lower by itself. What follows the chest closes up to it.
		at[i] = p.lerp(Vector3(by.x+way.x*round,p.y,by.z+way.y*round),neck)+Vector3.DOWN*by.low*held*smoothstep(by.to,by.join,p.y)
		normals[i] = normals[i].lerp(Vector3(way.x/(wide.z*wide.z),0,way.y/(deep*deep)).normalized(),neck).normalized()
		moved[i] = at[i]-p
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = normals
	return again(whole,arrays,moved)

# The same head with some of its places moved, under a raised hood too.
static func again(whole: ArrayMesh,arrays: Array,moved: Dictionary) -> ArrayMesh:
	var shapes := whole.surface_get_blend_shape_arrays(0)
	if whole.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
		for shape in shapes:
			var to: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
			for i in moved:
				to[i] += moved[i]
			shape[Mesh.ARRAY_VERTEX] = to
	var out := ArrayMesh.new()
	out.blend_shape_mode = whole.blend_shape_mode
	for i in whole.get_blend_shape_count():
		out.add_blend_shape(whole.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes,{},whole.surface_get_format(0)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	return out

static func hang(skeleton: Skeleton3D,path: String,name: String):
	var source: Node3D = load(path+".glb").instantiate()
	var from: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var piece := MeshInstance3D.new()
	piece.name = name
	piece.mesh = from.mesh
	piece.skin = from.skin
	source.free()
	piece.layers = skeleton.get_node("Outfit").layers
	seat(skeleton,piece)
	skeleton.add_child(piece)
	piece.skeleton = NodePath("..")

# The painted body without its head and neck. <body>_cut.png has a dot for every
# triangle that goes, at the middle of its place in the body's picture, so it
# holds however the importer orders them. Shared by everybody with that body. Cut
# beforehand (tools/looks/bare.gd): in play it took longer than a frame has.
static func headless(body: String,_whole: ArrayMesh) -> ArrayMesh:
	return load(FACES+body+"_bare.res")

static func cut_head(body: String) -> ArrayMesh:
	# A head made for one person goes on somebody's body.
	var figure := body
	var heads: Dictionary = load("res://garb.gd").HEADS
	for who in heads:
		if heads[who][0]==body:
			figure = load("res://content.gd").HEADS[who]
	var source: Node3D = load(FOLDER+figure+".glb").instantiate()
	var out := cut(source.get_node("Traveler/Skeleton3D/Outfit").mesh,0,load(FACES+body+"_cut.png"),false)
	source.free()
	return out

# The Alder faces bring the inner fold of the painted cloak with them (tools/looks/face_fold.py),
# in one corner of their picture. A shirt has a collar of its own.
const FOLDED := ["elf_m","elf_f"]
const FOLD := Rect2i(43,118,20,10)     # of 128

static func unfold(skeleton: Skeleton3D,name: String,body: String):
	if body not in FOLDED:
		return
	var head: MeshInstance3D = skeleton.get_node("Face")
	var was: WeakRef = _bodies.get(name+"_unfolded")
	var bare: ArrayMesh = was.get_ref() if was else null
	if bare==null:
		var dots := Image.create_empty(128,128,false,Image.FORMAT_L8)
		dots.fill_rect(FOLD,Color.WHITE)
		bare = cut(head.mesh,0,dots,false)
		_bodies[name+"_unfolded"] = weakref(bare)
	head.mesh = bare

# A tail painted over a cloak was one piece with it. The hair session took those off
# and made the cloth beneath: only that cloth, on the cloak's own bones.
static func mend(skeleton: Skeleton3D,body: String):
	if not ResourceLoader.exists(FACES+body+"_back_bare.res"):
		return
	var cloth: ArrayMesh = load(FACES+body+"_back_bare.res")
	if cloth.surface_get_material(0)==null:
		var wool := StandardMaterial3D.new()          # as painted.gd figure() has it
		wool.albedo_texture = load(Hair.PIECES+body+"_scalp.jpg")
		wool.roughness = .85
		wool.metallic_specular = .3
		wool.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.surface_set_material(0,wool)
	var back := MeshInstance3D.new()
	back.name = "Back"
	back.mesh = cloth
	back.skin = cloth.get_meta("skin")
	back.layers = skeleton.get_node("Outfit").layers
	skeleton.add_child(back)
	back.skeleton = NodePath("..")

static func cut_back(body: String) -> ArrayMesh:
	var bald := Hair.bald(body)
	var out := cut(bald.mesh,1,load(FACES+body+"_back_cut.png"),true)
	out.set_meta("skin",bald.skin.duplicate())
	out.surface_set_material(0,null)
	return out

# One surface of a figure, with only the triangles that have a dot, or only the others.
static func cut(whole: ArrayMesh,surface: int,dots: Image,dotted: bool) -> ArrayMesh:
	var wide := dots.get_width()
	var marks := dots.get_data()
	var arrays := whole.surface_get_arrays(surface)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	for i in range(0,index.size(),3):
		var at := (uv[index[i]]+uv[index[i+1]]+uv[index[i+2]])/3.0*wide
		if (marks[clampi(int(at.y),0,wide-1)*wide+clampi(int(at.x),0,wide-1)]>=128)==dotted:
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	# And without the points that nothing is left of.
	var place := {}
	var used := PackedInt32Array()
	for i in left.size():
		if not place.has(left[i]):
			place[left[i]] = used.size()
			used.append(left[i])
		left[i] = place[left[i]]
	arrays[Mesh.ARRAY_INDEX] = null
	var shapes := whole.surface_get_blend_shape_arrays(surface)
	var points: int = uv.size()
	for list in [arrays]+shapes:
		for kind in list.size():
			if list[kind]==null:
				continue
			var each := int(list[kind].size()/points)
			var fewer = list[kind].slice(0,0)
			for i in used:
				fewer.append_array(list[kind].slice(i*each,(i+1)*each))
			list[kind] = fewer
	arrays[Mesh.ARRAY_INDEX] = left
	var out := ArrayMesh.new()
	out.blend_shape_mode = whole.blend_shape_mode
	for i in whole.get_blend_shape_count():
		out.add_blend_shape(whole.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes,{},
		whole.surface_get_format(surface)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	out.surface_set_material(0,whole.surface_get_material(surface))
	return out

static func kept(key: Array) -> Material:
	var old: WeakRef = _paints.get(key)
	return old.get_ref() if old else null

# One material for everybody with the same face in the same colours. beard is the style
# worn, or 0 for the stubble it was made with, and dye is what shows of it in the skin.
static func paint(name: String,neck: String,inks: Array,beard := 0,dye = null) -> Material:
	var key := [name,neck,beard,dye]+inks
	var m := kept(key)
	if m:
		return m
	var was: Dictionary = facts(name)
	if inks==[null,null,null] and beard==0 and not was.has("stubble"):
		return plain(name,neck)
	else:
		var dyed := ShaderMaterial.new()
		dyed.shader = load("res://art/painted_face.gdshader")
		dyed.set_shader_parameter("picture",load(FACES+name+neck+"_color.jpg"))
		dyed.set_shader_parameter("relief",load(FACES+name+"_relief.jpg"))
		dyed.set_shader_parameter("look",load(FACES+name+"_look.png"))
		for i in 3:
			var part: String = ["skin","hair","eyes"][i]
			dyed.set_shader_parameter(part+"_was",colour(was[part]))
			if inks[i]!=null:
				dyed.set_shader_parameter("own_"+part,true)
				dyed.set_shader_parameter(part,inks[i])
		if beard>0:
			var under: Color = Beard.STYLES[beard].under
			dyed.set_shader_parameter("under",Vector4(under.r,under.g,under.b,under.a))
			dyed.set_shader_parameter("undergrowth",load(Beard.PIECES+"undergrowth.png"))
			dyed.set_shader_parameter("stubble",Vector3(dye.r,dye.g,dye.b)*.8)
		elif was.has("stubble"):
			dyed.set_shader_parameter("bristly",1.0)
			dyed.set_shader_parameter("stubble",colour(was.stubble) if dye==null else Vector3(dye.r,dye.g,dye.b)*.8)
		m = dyed
	_paints[key] = weakref(m)
	return m

# A new head just as it was made.
static func plain(name: String,neck := "") -> Material:
	var was := kept([name,neck,"plain"])
	if was:
		return was
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(FACES+name+neck+"_color.jpg")
	m.normal_enabled = true
	m.normal_texture = load(FACES+name+"_relief.jpg")
	m.roughness = .85
	m.metallic_specular = 0.0          # see painted_face.gdshader
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paints[[name,neck,"plain"]] = weakref(m)
	return m

# The same, by the shader that can fade it to a neck (under.gd). Any other is that already.
static func painted(m: Material,name: String) -> ShaderMaterial:
	if m is ShaderMaterial:
		return m
	var key := [name,"painted",m.albedo_texture]
	var was := kept(key)
	if was:
		return was
	var out := ShaderMaterial.new()
	out.shader = load("res://art/painted_face.gdshader")
	out.set_shader_parameter("picture",m.albedo_texture)
	out.set_shader_parameter("relief",m.normal_texture)
	out.set_shader_parameter("look",load(FACES+name+"_look.png"))
	for part in ["skin","hair","eyes"]:
		out.set_shader_parameter(part+"_was",colour(facts(name)[part]))
	_paints[key] = weakref(out)
	return out

static func strands(name: String,ink) -> Material:
	var key := [name,"hair",ink]
	var m := kept(key)
	if m:
		return m
	var was: Dictionary = facts(name)
	var locks := ShaderMaterial.new()
	locks.shader = load("res://art/painted_locks.gdshader")
	locks.set_shader_parameter("picture",load(FACES+name+"_hair_color.png"))
	locks.set_shader_parameter("relief",load(FACES+name+"_hair_relief.jpg"))
	locks.set_shader_parameter("hair_was",colour(was.locks))
	if ink!=null:
		locks.set_shader_parameter("own_hair",true)
		locks.set_shader_parameter("hair",ink)
	_paints[key] = weakref(locks)
	return locks
