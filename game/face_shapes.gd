# Face shapes for the painted travellers. A shape nudges the points of the head
# once, when it is chosen, and the figure then draws that mesh like any other.
# Every change fades out above the eyes, so hair, hoods, crowns and gaze stay put.
extends RefCounted

# Where each face is, in hundredths of body scale from the Head joint, seen from
# the front: middle, eyes, tip of the nose (up, forward), mouth, chin. Then the
# heights between which a change fades out, and for a muzzle the way it points.
const FACES := {
	"human_m": {"mid": -.3, "eyes": 11.7, "nose": Vector2(9,14), "mouth": 6., "chin": 1., "fade": Vector2(10.5,15)},
	"human_f": {"mid": -.3, "eyes": 12.4, "nose": Vector2(9.6,22.5), "mouth": 6.5, "chin": 1.5, "fade": Vector2(11,15.5)},
	"elf_m": {"mid": 0., "eyes": 12.3, "nose": Vector2(9,19), "mouth": 6.3, "chin": 2., "fade": Vector2(11,15.5)},
	"elf_f": {"mid": 0., "eyes": 12.4, "nose": Vector2(9,16), "mouth": 6., "chin": 1.7, "fade": Vector2(11,15.5)},
	"dwarf_m": {"mid": 0., "eyes": 14.8, "nose": Vector2(11,20), "mouth": 7., "chin": 1., "fade": Vector2(13.3,19)},
	"dwarf_f": {"mid": -.3, "eyes": 14.4, "nose": Vector2(10.3,30), "mouth": 6.8, "chin": 1.5, "fade": Vector2(13,18.5)},
	"halfling_m": {"mid": -.6, "eyes": 14.8, "nose": Vector2(11,20), "mouth": 6., "chin": 1., "fade": Vector2(13.3,19)},
	"halfling_f": {"mid": -.5, "eyes": 18.4, "nose": Vector2(14.5,25), "mouth": 11., "chin": 5., "fade": Vector2(17,22)},
	"zo_m": {"mid": 0., "eyes": 11.6, "nose": Vector2(8,12), "mouth": 6., "chin": .8, "fade": Vector2(10.3,15)},
	"zo_f": {"mid": 0., "eyes": 11.2, "nose": Vector2(8,17), "mouth": 5., "chin": .3, "fade": Vector2(10,14.5)},
	"thoom_m": {"mid": -8., "eyes": 24., "nose": Vector2(9,35), "mouth": 4., "chin": 0., "fade": Vector2(11,18), "muzzle": Vector2(-.3,.95)},
	"thoom_f": {"mid": -7., "eyes": 18.6, "nose": Vector2(9,24), "mouth": 5., "chin": 1.5, "fade": Vector2(9,14), "muzzle": Vector2(-.3,.95)},
	"fen_m": {"mid": .5, "eyes": 6.1, "nose": Vector2(1.8,15), "mouth": -.5, "chin": -3., "fade": Vector2(2.2,5.2), "muzzle": Vector2(0,1)},
	"fen_f": {"mid": 0., "eyes": 11.8, "nose": Vector2(7.5,16), "mouth": 5., "chin": 2.5, "fade": Vector2(10,14), "muzzle": Vector2(0,1)},
}
# How much each shape changes. Their names are listed in looks.gd as well. Widths are shares; the rest are hundredths of
# body scale on a face the size of a human one.
const PEOPLE := {
	"Slim": {"jaw": -.12, "cheeks": -.08, "drop": .5, "nostrils": -.12},
	"Broad": {"jaw": .14, "cheeks": .10, "drop": -.3, "nostrils": .22},
	"Round": {"jaw": .02, "cheeks": .16, "drop": -1.3, "nose": -.5},
	"Sharp": {"jaw": -.05, "point": .17, "drop": .9, "nose": .8},
	"Strong": {"jaw": .13, "cheeks": -.04, "drop": 1.0, "chin": 1.1, "nose": .5, "nostrils": .1},
}
const MUZZLES := {
	"Slim": {"jaw": -.13, "cheeks": -.13},
	"Broad": {"jaw": .15, "cheeks": .15, "nostrils": .12},
	"Long": {"reach": .16, "cheeks": -.04},
	"Short": {"reach": -.16, "cheeks": .04},
	"Strong": {"jaw": .13, "drop": 1.0, "chin": .6},
}
# Meshes in use, so the traveler and its mirror share one.
static var made := {}

static func choices(id: String) -> Dictionary:
	return {} if not FACES.has(id) else MUZZLES if FACES[id].has("muzzle") else PEOPLE

# "" is the face they were painted with.
static func wear(body: MeshInstance3D, skeleton: Skeleton3D, id: String, geared: bool, shape: String):
	if not body.has_meta("painted_face"):
		if not choices(id).has(shape):
			return
		body.set_meta("painted_face",body.mesh)
	var painted: ArrayMesh = body.get_meta("painted_face")
	if not choices(id).has(shape):
		body.mesh = painted
		return
	var key := "%s %s %s" % [id,geared,shape]
	var mesh: ArrayMesh = made[key].get_ref() if made.has(key) else null
	if mesh==null:
		mesh = reshape(painted,body.skin,skeleton,id,choices(id)[shape])
		made[key] = weakref(mesh)
	body.mesh = mesh

static func bump(from: float, width: float) -> float:
	return exp(-from*from/(width*width))

# How far one point of the face moves. In and out: across, up and forward from
# the Head joint, in hundredths of body scale.
static func nudge(p: Vector3, face: Dictionary, by: Dictionary) -> Vector3:
	var size: float = (face.eyes-face.chin)/11.
	var tip: Vector2 = face.nose
	var ahead := (p.z-tip.y)/size
	var front := smoothstep(-15.,-8.,ahead)
	var under: float = (1.-smoothstep(face.fade.x,face.fade.y,p.y))*smoothstep(face.chin-6.*size,face.chin-1.5*size,p.y)
	if front*under<=0.:
		return Vector3.ZERO
	var side: float = p.x-face.mid
	var jaw := bump((p.y-lerpf(face.chin,face.mouth,.45))/size,3.6)
	var cheeks := bump((p.y-tip.x-.3*size)/size,2.8)
	var chin := bump((p.y-face.chin)/size,2.6)
	var nose := bump(Vector3(side,p.y-tip.x,p.z-tip.y).length()/size,2.6)
	var fore := smoothstep(-10.,-4.,ahead)
	var out := Vector3.ZERO
	out.x = side*(by.get("jaw",0.)*jaw+by.get("cheeks",0.)*cheeks-by.get("point",0.)*chin+by.get("nostrils",0.)*nose)
	out.y = -by.get("drop",0.)*size*(1.-smoothstep(face.chin,face.mouth,p.y))*fore
	out.z = size*(by.get("chin",0.)*chin*fore*bump(side/size,4.5)+by.get("nose",0.)*nose)
	if by.has("reach"):
		var way: Vector2 = face.muzzle
		var along: float = by.reach*maxf(0.,ahead+9.)*size*fore
		out += Vector3(way.x,0,way.y)*along
	return out*front*under

static func reshape(painted: ArrayMesh, skin: Skin, skeleton: Skeleton3D, id: String, by: Dictionary) -> ArrayMesh:
	var head := -1
	for i in skin.get_bind_count():
		if skin.get_bind_name(i)=="Head" or skin.get_bind_bone(i)==skeleton.find_bone("Head"):
			head = i
	var joint: Vector3 = skin.get_bind_pose(head).affine_inverse().origin
	var face: Dictionary = FACES[id]
	var arrays := painted.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size()/points.size()
	var unit: float = painted.get_aabb().size.y/180.
	var moved := {}
	for i in points.size():
		var share := 0.
		for k in each:
			if bones[i*each+k]==head:
				share += weights[i*each+k]
		if share<=0.:
			continue
		var p := (points[i]-joint)/unit*Vector3(-1,1,-1)
		var step := nudge(p,face,by)*share
		if step.length_squared()<.0001:
			continue
		# The normal leans the way the surface around it was stretched.
		var n := normals[i]*Vector3(-1,1,-1)
		var a := n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
		var b := n.cross(a)
		var da := a+(nudge(p+a*.4,face,by)*share-step)/.4
		var db := b+(nudge(p+b*.4,face,by)*share-step)/.4
		normals[i] = (da.cross(db)*signf(a.cross(b).dot(n))).normalized()*Vector3(-1,1,-1)
		var shift := step*unit*Vector3(-1,1,-1)
		points[i] += shift
		moved[i] = shift
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = painted.blend_shape_mode
	var tucks := []
	for i in painted.get_blend_shape_count():
		mesh.add_blend_shape(painted.get_blend_shape_name(i))
	for tuck in painted.surface_get_blend_shape_arrays(0):
		# A raised hood draws the hair in. That pose keeps the new face as well.
		var held: PackedVector3Array = tuck[Mesh.ARRAY_VERTEX]
		var relative := painted.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE
		for i in moved:
			if not relative:
				held[i] += moved[i]
		tuck[Mesh.ARRAY_VERTEX] = held
		tucks.append(tuck)
	var far := {}
	for lod in RenderingServer.mesh_get_surface(painted.get_rid(),0).get("lods",[]):
		var data: PackedByteArray = lod.index_data
		var order := PackedInt32Array()
		if points.size()<=65536:
			order.resize(data.size()/2)
			for i in order.size():
				order[i] = data.decode_u16(i*2)
		else:
			order = data.to_int32_array()
		far[lod.edge_length] = order
	mesh.add_surface_from_arrays(painted.surface_get_primitive_type(0),arrays,tucks,far)
	mesh.surface_set_material(0,painted.surface_get_material(0))
	mesh.custom_aabb = painted.custom_aabb
	return mesh
