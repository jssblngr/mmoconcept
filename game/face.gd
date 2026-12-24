# Faces a traveller may choose (guise.gd FACE). 0 is the painted one. Any other is
# a head, neck and open collar of its own, hung on the same two bones, with the
# painted head left off the body. Every face of a body has the same bald skull, so
# any hair cut for that body fits all of them. Made by tools/looks/face_build.sh;
# docs/looks.md and docs/art/looks/faces say how.
extends RefCounted

const FOLDER := "res://art/painted/"
const FACES := "res://art/painted/faces/"
const PIECES := ["Face","FaceHair"]
static var _known := {}
static var _bodies := {}
static var _paints := {}

# How each face is coloured as made: skin, hair, eyes, and its own hair's.
static func known(body: String,face: int) -> Dictionary:
	if _known.is_empty():
		_known = load(FACES+"faces.json").data
	return _known["%s_%d" % [body,face]]

static func colour(parts: Array) -> Vector3:
	return Vector3(parts[0],parts[1],parts[2])

# What is on the skeleton now, if it is not the painted head.
static func worn(skeleton: Skeleton3D) -> int:
	return skeleton.get_meta("face",0)

# Everything that is drawn as part of the person.
static func parts(skeleton: Skeleton3D) -> Array:
	return (["Outfit"]+PIECES).map(func(n): return skeleton.get_node_or_null(n)).filter(func(n): return n!=null)

# Puts a face on a painted figure, or gives it back its own. inks are the colours
# chosen for skin, hair and eyes, or null for as made. own_hair is false when
# another hairstyle hangs there instead.
static func wear(skeleton: Skeleton3D,body: String,face: int,inks: Array,own_hair := true):
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	if worn(skeleton)!=face:
		for n in PIECES:
			var old := skeleton.get_node_or_null(n)
			if old:
				old.mesh = null
				skeleton.remove_child(old)
				old.free()
		if not skeleton.has_meta("painted_mesh"):
			skeleton.set_meta("painted_mesh",outfit.mesh)
		var whole: ArrayMesh = skeleton.get_meta("painted_mesh")
		var tucks := range(outfit.get_blend_shape_count()).map(func(i): return outfit.get_blend_shape_value(i))
		var paint := outfit.get_surface_override_material(0)
		outfit.mesh = headless(body,whole) if face else whole
		outfit.set_surface_override_material(0,paint)
		for i in tucks.size():
			outfit.set_blend_shape_value(i,tucks[i])
		skeleton.set_meta("face",face)
		if face:
			for n in PIECES:
				hang(skeleton,"%s%s_%d%s" % [FACES,body,face,"" if n=="Face" else "_hair"],n)
	if face==0:
		return
	var name := "%s_%d" % [body,face]
	skeleton.get_node("Face").material_override = paint(name,inks)
	var locks: MeshInstance3D = skeleton.get_node("FaceHair")
	locks.visible = own_hair
	locks.material_override = strands(name,inks[1])

static func hang(skeleton: Skeleton3D,path: String,name: String):
	var source: Node3D = load(path+".glb").instantiate()
	var from: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var piece := MeshInstance3D.new()
	piece.name = name
	piece.mesh = from.mesh
	piece.skin = from.skin
	source.free()
	piece.layers = skeleton.get_node("Outfit").layers
	skeleton.add_child(piece)
	piece.skeleton = NodePath("..")

# The painted body without its head and neck. <body>_cut.png has a dot for every
# triangle that goes, at the middle of its place in the body's picture, so it
# holds however the importer orders them. Shared by everybody with that body.
static func headless(body: String,whole: ArrayMesh) -> ArrayMesh:
	var kept: WeakRef = _bodies.get(body)
	if kept and kept.get_ref():
		return kept.get_ref()
	var dots: Image = load(FACES+body+"_cut.png")
	var wide := dots.get_width()
	var marks := dots.get_data()
	var arrays := whole.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	for i in range(0,index.size(),3):
		var at := (uv[index[i]]+uv[index[i+1]]+uv[index[i+2]])/3.0*wide
		if marks[clampi(int(at.y),0,wide-1)*wide+clampi(int(at.x),0,wide-1)]<128:
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	arrays[Mesh.ARRAY_INDEX] = left
	var out := ArrayMesh.new()
	out.blend_shape_mode = whole.blend_shape_mode
	for i in whole.get_blend_shape_count():
		out.add_blend_shape(whole.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,whole.surface_get_blend_shape_arrays(0),{},
		whole.surface_get_format(0)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	out.surface_set_material(0,whole.surface_get_material(0))
	_bodies[body] = weakref(out)
	return out

static func kept(key: Array) -> Material:
	var old: WeakRef = _paints.get(key)
	return old.get_ref() if old else null

# One material for everybody with the same face in the same colours.
static func paint(name: String,inks: Array) -> Material:
	var key := [name]+inks
	var m := kept(key)
	if m:
		return m
	if inks==[null,null,null]:
		var plain := StandardMaterial3D.new()
		plain.albedo_texture = load(FACES+name+"_color.jpg")
		plain.normal_enabled = true
		plain.normal_texture = load(FACES+name+"_relief.jpg")
		plain.roughness = .85
		plain.metallic_specular = .3
		plain.cull_mode = BaseMaterial3D.CULL_DISABLED
		m = plain
	else:
		var was: Dictionary = known(name.rsplit("_",true,1)[0],int(name.rsplit("_",true,1)[1]))
		var dyed := ShaderMaterial.new()
		dyed.shader = load("res://art/painted_guise.gdshader")
		dyed.set_shader_parameter("picture",load(FACES+name+"_color.jpg"))
		dyed.set_shader_parameter("relief",load(FACES+name+"_relief.jpg"))
		dyed.set_shader_parameter("look",load(FACES+name+"_look.png"))
		for i in 3:
			var part: String = ["skin","hair","eyes"][i]
			dyed.set_shader_parameter(part+"_was",colour(was[part]))
			if inks[i]!=null:
				dyed.set_shader_parameter("own_"+part,true)
				dyed.set_shader_parameter(part,inks[i])
		m = dyed
	_paints[key] = weakref(m)
	return m

static func strands(name: String,ink) -> Material:
	var key := [name,"hair",ink]
	var m := kept(key)
	if m:
		return m
	var was: Dictionary = known(name.rsplit("_",true,1)[0],int(name.rsplit("_",true,1)[1]))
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
