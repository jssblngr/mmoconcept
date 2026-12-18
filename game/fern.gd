# Solo human trial. Load the painted maps only when the trial is requested.
extends RefCounted

const Character = preload("res://character.gd")
static var parts := {}
static var paint: ShaderMaterial
static var skin: Skin
# Local rotations from the open MakeHuman bind pose to each item's grip.
const GRIP := {
	"Thumb1L": Quaternion(0.0900827,-0.1920709,-0.6558431,0.7244747),
	"Thumb2L": Quaternion(0.4435671,-0.1166542,0.3025016,0.8355433),
	"Thumb3L": Quaternion(0.2534521,-0.1522461,0.3465096,0.8902326),
	"Index1L": Quaternion(0.1631078,-0.1379123,0.2787167,0.9363189),
	"Index2L": Quaternion(0.1700808,-0.1239176,0.3126301,0.9262717),
	"Index3L": Quaternion(0.1120762,-0.0783669,0.2096484,0.9681659),
	"Middle1L": Quaternion(0.1524614,-0.0532667,0.3441823,0.9249091),
	"Middle2L": Quaternion(0.1694532,-0.0770641,0.3627883,0.9130889),
	"Middle3L": Quaternion(0.1099256,-0.0414203,0.2448234,0.9624252),
	"Ring1L": Quaternion(0.1417787,0.00774,0.3834084,0.912599),
	"Ring2L": Quaternion(0.1633654,-0.0234979,0.4059343,0.8988754),
	"Ring3L": Quaternion(0.1022621,0.0034472,0.2741829,0.9562188),
	"Little1L": Quaternion(0.1339719,0.0529001,0.4127126,0.8994006),
	"Little2L": Quaternion(0.1533358,0.0323194,0.4411477,0.8836471),
	"Little3L": Quaternion(0.1003291,0.0276562,0.2958462,0.9495495),
	"Thumb1R": Quaternion(0.2431391,-0.0262983,0.458715,0.8542672),
	"Thumb2R": Quaternion(0.1562788,0.1744508,-0.3050282,0.9230936),
	"Thumb3R": Quaternion(0.0167507,0.4700801,-0.538344,0.6992354),
	"Index1R": Quaternion(-0.0822299,0.3917678,-0.3337107,0.8534596),
	"Index2R": Quaternion(0.1649195,-0.0636034,-0.6505877,0.7385742),
	"Index3R": Quaternion(0.0092663,0.1826487,-0.3567217,0.916135),
	"Middle1R": Quaternion(-0.0222285,0.1498811,-0.5659279,0.8104117),
	"Middle2R": Quaternion(0.1214522,-0.0389887,-0.460608,0.8783903),
	"Middle3R": Quaternion(0.0117167,0.0775765,-0.4180633,0.9050237),
	"Ring1R": Quaternion(-0.0620043,0.0556452,-0.612783,0.7858473),
	"Ring2R": Quaternion(0.0745586,0.0199924,-0.3011694,0.950441),
	"Ring3R": Quaternion(0.0459875,-0.0463932,-0.3828055,0.9215164),
	"Little1R": Quaternion(-0.0481217,-0.0393568,-0.6084793,0.791131),
	"Little2R": Quaternion(0.094124,0.0952275,-0.1356482,0.9816681),
	"Little3R": Quaternion(0.0840691,-0.096917,-0.3337292,0.9338975),
}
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

static func curl(target: Skeleton3D, side: String, amount: float):
	for joint in joints:
		var name: String = joint[0]
		if name.ends_with(side):
			var q: Quaternion = GRIP[name]
			target.set_bone_pose_rotation(target.find_bone(name),Quaternion.IDENTITY.slerp(q,amount))


static func prepare():
	if paint:
		return
	var model = load("res://art/character/fern.glb").instantiate()
	var rig: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	skin = rig.get_node("Hands").skin
	for i in rig.get_bone_count():
		var name := rig.get_bone_name(i)
		if GRIP.has(name):
			joints.append([name,rig.get_bone_name(rig.get_bone_parent(i)),rig.get_bone_rest(i)])
	for child in rig.get_children():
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
		if piece in ["Hair","Fern","Hood","Sword"]:
			pieces.append(piece)
		elif piece in ["Circlet","Beard","Ember","Dusk","Tide"]:
			extra.append(piece)
	if "Hood" in pieces and "Fern" not in pieces:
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
	var merged: Array = parts.Face.duplicate(true)
	for piece in pieces.slice(1):
		var a: Array = parts[piece]
		var offset: int = merged[Mesh.ARRAY_VERTEX].size()
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,
				Mesh.ARRAY_COLOR,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			if piece in ["Hood","Cowl"] and slot==Mesh.ARRAY_COLOR:
				var wool := Color(palette.mantle).srgb_to_linear()
				if "Fern" in pieces:
					wool = Color("434932").srgb_to_linear()
				var braid := Color(palette.mantle_trim).srgb_to_linear()
				for c in a[slot]:
					merged[slot].append((wool if c.r==c.g else braid)*c.r)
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
	mesh.surface_set_material(0,paint)
	if extra:
		var accessories := Character.build("human",extra,palette)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,accessories.surface_get_arrays(0))
		mesh.surface_set_material(1,accessories.surface_get_material(0))
	return mesh
