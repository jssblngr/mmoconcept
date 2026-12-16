# One skinned mesh per character, merged from named pieces and dyed by palette.
# tools/characters.py builds the pieces. Each vertex carries its colour slot
# and a shade in UV2, so skin, hair and every dye are separate colours.
extends RefCounted

const SLOTS := {"fixed":0,"skin":1,"hair":2,"eyes":3,"shirt":4,"shirt_trim":5,"pants":6,
	"boots":7,"mantle":8,"mantle_trim":9,"metal":10,"leather":11,"dark":12,"accent":13}
const BODIES := {"human":preload("res://art/character/human.glb"),"elf":preload("res://art/character/elf.glb")}
const SKINS := {"human":preload("res://art/character/human_skin.png"),"elf":preload("res://art/character/elf_skin.png")}
# Defaults for any slot a palette leaves out.
const BASE := {"fixed":"ffffff","skin":"c98a68","hair":"3b2a20","eyes":"ffffff","shirt":"8e7652",
	"shirt_trim":"6b5a40","pants":"332723","boots":"30241e","mantle":"5a4a3c","mantle_trim":"b08a4a",
	"metal":"c99a4e","leather":"4a3322","dark":"2a1e19","accent":"e05328"}
static var parts := {}
static var meshes := {}
static var materials := {}

static func pieces(body: String) -> Dictionary:
	if not parts.has(body):
		var scene: Node = BODIES[body].instantiate()
		var found := {}
		for child in scene.get_node("Traveler/Skeleton3D").get_children():
			if child is MeshInstance3D:
				found[String(child.name)] = child.mesh.surface_get_arrays(0)
				found["@skin"] = child.skin
		parts[body] = found
		scene.free()
	return parts[body]

static func has_piece(body: String, piece: String) -> bool:
	return pieces(body).has(piece)

static func skin(body: String) -> Skin:
	return pieces(body)["@skin"]

static func material(body: String) -> StandardMaterial3D:
	if not materials.has(body):
		var m := StandardMaterial3D.new()
		m.resource_name = "Character"
		m.albedo_texture = SKINS[body]
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = .86
		# Hair curtains, cloaks and hems are open sheets.
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[body] = m
	return materials[body]

# Pieces must exist for this body. Palette maps slot names to colours.
static func build(body: String, names: Array, palette: Dictionary) -> ArrayMesh:
	var key := [body,names,palette]
	if meshes.has(key):
		return meshes[key]
	var colors := []
	for slot in SLOTS:
		colors.append(Color(palette.get(slot,BASE[slot])))
	var vertex := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var color := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	var source := pieces(body)
	for name in names:
		var a: Array = source[name]
		var base := vertex.size()
		var shade: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		vertex.append_array(a[Mesh.ARRAY_VERTEX])
		normal.append_array(a[Mesh.ARRAY_NORMAL])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		bones.append_array(a[Mesh.ARRAY_BONES])
		weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		for s in shade:
			var c: Color = colors[clampi(int(s.x),0,colors.size()-1)]
			color.append(Color(c.r*s.y,c.g*s.y,c.b*s.y))
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(base+i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertex
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = color
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material(body))
	# Bound retained meshes across a long session of outfit changes.
	if meshes.size()>=32:
		meshes.erase(meshes.keys()[0])
	meshes[key] = mesh
	return mesh
