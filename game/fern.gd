# Solo character trial. Load the painted maps only when the trial is requested.
extends RefCounted

const Character = preload("res://character.gd")
static var parts := {}
static var paint: ShaderMaterial
static var skin: Skin
const CONTACTS := "res://art/character/fern_contacts.json"
const PROFILES := "res://art/character/fern_grips.json"
static var rotations := {}
static var items := {}
static var contacts := {}
static var fits := {}

# The bake samples the skinned hand from 12 to 100 percent curl. Pick the
# last continuous safe interval per digit, including any raised band.
static func solve(profile: Dictionary, samples: Dictionary) -> Dictionary:
	var limits := {}
	var reveal := .12
	for part in samples:
		var rows: Array = samples[part]
		var last := -1
		var first := -1
		for i in range(rows.size()-1,-1,-1):
			var clear: bool = rows[i][0]>=profile.radius_mm+profile.margin_mm
			if profile.has("wire_mm"):
				clear = clear and rows[i][1]>=profile.wire_mm+profile.margin_mm
			if clear:
				if last<0:
					last = i
				first = i
			elif last>=0:
				break
		if last<0 or (part=="Hand" and last!=rows.size()-1):
			return {}
		limits[part] = (last+12)*.01
		reveal = maxf(reveal,(first+12)*.01)
	return {"limits":limits,"reveal":reveal}

static func can_show(item: String, amount: float) -> bool:
	return not fits[item].is_empty() and amount+0.00001>=fits[item].reveal

static var joints := []

static func bind_fingers(target: Skeleton3D):
	prepare()
	if target.find_bone("Thumb1L")>=0:
		return
	for joint in joints:
		var index := target.add_bone(joint[0])
		target.set_bone_parent(index,target.find_bone(joint[1]))
		target.set_bone_rest(index,joint[2])
		target.reset_bone_pose(index)

static func curl(target: Skeleton3D, item: String, amount: float):
	var side: String = items[item].side
	var limits: Dictionary = fits[item].get("limits",{})
	for joint in joints:
		var name: String = joint[0]
		if name.ends_with(side):
			var q: Quaternion = rotations[name]
			var curl_limit: float = limits.get(name.left(-2),.12)
			target.set_bone_pose_rotation(target.find_bone(name),Quaternion.IDENTITY.slerp(q,minf(amount,curl_limit)))


static func prepare():
	if paint:
		return
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))
	items = profile.items
	contacts = JSON.parse_string(FileAccess.get_file_as_string(CONTACTS))
	for item in items:
		fits[item] = solve(items[item],contacts[item])
		if fits[item].is_empty():
			push_warning("No safe grip for "+item)
	for key in profile.rotations:
		var q: Array = profile.rotations[key]
		rotations[key] = Quaternion(q[0],q[1],q[2],q[3]).normalized()
	var model = load("res://art/character/fern.glb").instantiate()
	var rig: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	skin = rig.get_node("Hands").skin
	for i in rig.get_bone_count():
		var name := rig.get_bone_name(i)
		if rotations.has(name):
			joints.append([name,rig.get_bone_name(rig.get_bone_parent(i)),rig.get_bone_rest(i)])
	for child in rig.get_children():
		if child is MeshInstance3D:
			parts[String(child.name)] = child.mesh.surface_get_arrays(0)
	model.free()
	paint = ShaderMaterial.new()
	paint.shader = load("res://art/fern.gdshader")
	paint.set_shader_parameter("cloth",load("res://art/character/fern_cloth.png"))
	paint.set_shader_parameter("face",load("res://art/character/fern_face.png"))

# All variants share the finger rotations. Longer or wider arms also
# need their own inverse binds and local offsets for the six arm bones.
static var variants := {}

static func variant(style: String) -> Dictionary:
	prepare()
	if variants.has(style):
		return variants[style]
	var result := {"parts":parts,"material":paint,"skin":skin,"arms":{}}
	if style!="Fern":
		var path := "res://art/character/"+style.to_lower()
		var model = load(path+".glb").instantiate()
		var rig: Skeleton3D = model.get_node("Traveler/Skeleton3D")
		var library := {}
		for child in rig.get_children():
			if child is MeshInstance3D:
				library[String(child.name)] = child.mesh.surface_get_arrays(0)
		var material := paint.duplicate()
		material.set_shader_parameter("cloth",load(path+"_cloth.png"))
		if style=="Tide":
			for piece in ["Sword","Cowl"]:
				library[piece] = parts[piece]
			material.set_shader_parameter("face",load(path+"_face.png"))
		else:
			result.skin = rig.get_node("Hands").skin
			for bone in ["ArmL","ArmR","ElbowL","ElbowR","HandL","HandR"]:
				result.arms[bone] = rig.get_bone_rest(rig.find_bone(bone)).origin
		result.parts = library
		result.material = material
		model.free()
	variants[style] = result
	return result

static func build(names: Array, palette: Dictionary, shirt: String, pants: String, boots: String, concept: bool, mantle: String) -> ArrayMesh:
	var fit := variant(mantle)
	var library: Dictionary = fit.parts
	var tide := mantle=="Tide"
	var pieces := ["Face","Hands","Belt","Tunic","Breeches","Boots"]
	if library.has("Feet"):
		pieces.append("Feet")
	var borrowed := ""
	var extra := []
	for piece in names:
		if piece=="Hair" and not library.has("Hair"):
			continue
		if piece in ["Hair",mantle,"Hood","Sword"] or (library.has("Circlet") and piece=="Circlet"):
			pieces.append(piece)
		elif piece in ["Stars","Rust"]:
			borrowed = piece
		elif piece in ["Circlet","Beard","Fern","Ember","Dusk","Tide"]:
			extra.append(piece)
	# The raised hood includes its own shoulder folds. Swap out the folded
	# collar on the matching mantle, leaving the equipment slot untouched.
	var matching := mantle in pieces
	if "Hood" in pieces and matching and library.has("RaisedMantle"):
		pieces[pieces.find(mantle)] = "RaisedMantle"
	elif "Hood" not in pieces and not matching and tide and palette.has("mantle"):
		pieces.append("Cowl")
	# UV2.y carries surface polish plus a dye ID in increments of two.
	var dyes := {}
	if shirt=="rust":
		dyes.Tunic = 1
	elif shirt=="white":
		dyes.Tunic = 2
	elif shirt=="flax" and not concept:
		dyes.Tunic = 3
	if pants=="oat":
		dyes.Breeches = 4
	elif pants=="slate" and not concept:
		dyes.Breeches = 5
	if boots=="surf":
		dyes.Boots = 6
	elif boots=="hide" and not concept:
		dyes.Boots = 7
	var merged: Array = library.Face.duplicate(true)
	for piece in pieces.slice(1):
		var a: Array = library[piece]
		var offset: int = merged[Mesh.ARRAY_VERTEX].size()
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,
				Mesh.ARRAY_COLOR,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			if piece in ["Hood","Cowl"] and slot==Mesh.ARRAY_COLOR:
				var wool := Color(palette.mantle).srgb_to_linear()
				if matching and mantle not in ["Stars","Rust"]:
					wool = Color({"Fern":"434932","Tide":"343f43","Zo":"503923","Thoom":"293244"}[mantle]).srgb_to_linear()
				var braid := Color(palette.mantle_trim).srgb_to_linear()
				# Hood highlights are stored at half intensity to fit glTF colours.
				var scale := 2.0 if piece=="Hood" else 1.0
				for c in a[slot]:
					merged[slot].append((wool if c.r==c.g else braid)*c.r*scale)
			elif slot==Mesh.ARRAY_TEX_UV2 and dyes.has(piece):
				for uv in a[slot]:
					merged[slot].append(uv+Vector2(0,2*dyes[piece]))
			else:
				merged[slot].append_array(a[slot])
		for index in a[Mesh.ARRAY_INDEX]:
			merged[Mesh.ARRAY_INDEX].append(offset+index)
	merged[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged)
	mesh.surface_set_material(0,fit.material)
	# The two Elf cuts share a bind order. Keep the other cut's painted sheet.
	if borrowed:
		var other := variant(borrowed)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,other.parts[borrowed])
		mesh.surface_set_material(1,other.material)
	if extra:
		var accessories := Character.build("human",extra,palette)
		var arrays := accessories.surface_get_arrays(0)
		if not matching and palette.has("mantle") and not tide:
			# The painted tunics rise higher at the nape than the original
			# shirt. Ease the back of the borrowed mantle over that seam.
			var back: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var surface: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			for i in back.size():
				if roundi(surface[i].y)!=Character.KINDS.mantle:
					continue
				var p := back[i]
				var shoulder := smoothstep(1.13,1.40,p.y)*smoothstep(.25,.10,absf(p.x))
				var collar := smoothstep(.0,.078,p.z)*shoulder
				p.z += .044*collar
				p.y += .026*collar
				if mantle in ["Fern","Stars","Rust"]:
					p.y += .061*shoulder*smoothstep(-.075,.036,p.z)
				back[i] = p
			arrays[Mesh.ARRAY_VERTEX] = back
		if "Hood" in pieces and not matching:
			# Tuck standard mantle necklines under the gathered wool. Only
			# change this outfit's vertex copy, never the cached equipment.
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				var pt := points[i]
				var front := smoothstep(0.0,-.10,pt.z)
				var tuck := front*smoothstep(1.32,1.47,pt.y)*smoothstep(.155 if tide else .116,.045,absf(pt.x))
				pt.x *= 1.0-.10*tuck
				pt.z *= 1.0-(.42 if tide else .34)*tuck
				pt.y -= .009*tuck
				if not tide:
					pt.y += .019*smoothstep(1.34,1.45,pt.y)*smoothstep(.08,.14,absf(pt.x))
				points[i] = pt
			arrays[Mesh.ARRAY_VERTEX] = points
		if mantle in ["Zo","Thoom"]:
			var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in pts.size():
				var pt := pts[i]
				pt.x *= 1.31 if mantle=="Thoom" else 1.22
				pt.z *= 1.29
				pt.y += (.103 if mantle=="Zo" else -.044)*smoothstep(.8,1.4,pt.y)
				if "Hood" in pieces:
					# Leave the shoulder panels over the shirt. Only the inner
					# neckline needs to sit behind the rolled edge.
					var seam := smoothstep(.19,.095,absf(pt.x))*smoothstep(1.22,1.42,pt.y)
					pt.z *= 1.0-.19*seam
					pt.y -= .031*seam
				pts[i] = pt
			arrays[Mesh.ARRAY_VERTEX] = pts
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,accessories.surface_get_material(0))
	return mesh
