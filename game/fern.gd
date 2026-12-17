# Solo human trial. Load the painted maps only when the trial is requested.
extends RefCounted

const Character = preload("res://character.gd")
static var parts := {}
static var paint: ShaderMaterial

static func prepare():
	if paint:
		return
	var model = load("res://art/character/fern.glb").instantiate()
	for child in model.get_node("Traveler/Skeleton3D").get_children():
		if child is MeshInstance3D:
			parts[String(child.name)] = child.mesh.surface_get_arrays(0)
	model.free()
	paint = ShaderMaterial.new()
	paint.shader = load("res://art/fern.gdshader")
	paint.set_shader_parameter("cloth",load("res://art/character/fern_cloth.png"))
	paint.set_shader_parameter("face",load("res://art/character/fern_face.png"))

static func build(names: Array, palette: Dictionary, shirt: String, pants: String, boots: String, concept: bool) -> ArrayMesh:
	prepare()
	var pieces := ["Face","Hands","Belt","Tunic","Breeches","Boots"]
	var extra := []
	for piece in names:
		if piece in ["Hair","Fern"]:
			pieces.append(piece)
		elif piece in ["Sword","Hood","Circlet","Beard","Ember","Dusk","Tide"]:
			extra.append(piece)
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
	var merged: Array = parts.Face.duplicate(true)
	for piece in pieces.slice(1):
		var a: Array = parts[piece]
		var offset: int = merged[Mesh.ARRAY_VERTEX].size()
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,
				Mesh.ARRAY_COLOR,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			if slot==Mesh.ARRAY_TEX_UV2 and dyes.has(piece):
				for uv in a[slot]:
					merged[slot].append(uv+Vector2(0,2*dyes[piece]))
			else:
				merged[slot].append_array(a[slot])
		for index in a[Mesh.ARRAY_INDEX]:
			merged[Mesh.ARRAY_INDEX].append(offset+index)
	merged[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged)
	mesh.surface_set_material(0,paint)
	if extra:
		var accessories := Character.build("human",extra,palette)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,accessories.surface_get_arrays(0))
		mesh.surface_set_material(1,accessories.surface_get_material(0))
	return mesh
