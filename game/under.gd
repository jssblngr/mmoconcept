# The plain body under the clothes (0.67, docs/clothing.md): bare skin and linen underwear,
# shown wherever the shirt, the trousers or the boots are off. It hangs on the figure's own
# bones inside its clothes, and is brought in only when something is off. The triangles of
# a garment that is off are left out of the figure (<body>_gear_parts.png). Made by
# tools/looks/under.py.
extends RefCounted

const Face = preload("res://face.gd")
const FOLDER := "res://art/painted/under/"
const BAREFOOT := ["halfling_m","halfling_f","thoom_m","thoom_f"]   # On feet of the figure's own, whatever they own.
const PARTS := 60          # one garment's step in the picture of parts
static var _cut := {}
static var _seams := {}

static func made(body: String) -> bool:
	return ResourceLoader.exists(FOLDER+body+".glb")

# gear is Painted.dye()'s: shirt, trousers, boots and whether there is a cloak. paint is the skin's.
static func wear(skeleton: Skeleton3D,body: String,face: int,gear: Array,paint: Callable):
	var off := 0
	for i in 3:
		if gear and gear[i]=="":
			off |= 1<<i
	if not made(body):
		off = 0
	if body in BAREFOOT:
		off &= ~4
	# The figure's trousers have no cloth where a tunic or a boot always hid them. With either off,
	# a pair of the body's own is worn instead. Their feet are part of those trousers' figure.
	var hose: bool = off and gear[1]!=""
	var gone := off|2 if off else 0
	if skeleton.get_meta("bare",0)!=gone:
		skeleton.set_meta("bare",gone)
		dress(skeleton,body,gone)
	if off:
		skeleton.get_node("Under").mesh = shown(body,face,skeleton.get_meta("under"),off,hose)
	var head: MeshInstance3D = skeleton.get_node_or_null("Face")
	if head and made(body) and (off&1 or head.has_meta("whole")):
		if not head.has_meta("whole"):
			head.set_meta("whole",head.mesh)
		head.mesh = shortened(body,face,head.get_meta("whole")) if off&1 else head.get_meta("whole")
	var under: MeshInstance3D = skeleton.get_node_or_null("Under")
	if under:
		under.material_override = paint.call()

static func dress(skeleton: Skeleton3D,body: String,off: int):
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	var whole := Face.headless(body+"_gear",skeleton.get_meta("painted_mesh"))
	outfit.mesh = without(body,whole,off) if off else whole
	if off==0:
		Face.drop(skeleton,"Under")
	elif not skeleton.has_node("Under"):
		Face.hang(skeleton,FOLDER+body,"Under")
		skeleton.set_meta("under",skeleton.get_node("Under").mesh)

# Only as much of the body as can be seen: what a garment covers would only poke through it.
# A corner's second UV has the garments that hide it, in eighths, and what it is, in quarters:
# skin, shorts or trousers.
static func shown(body: String,face: int,whole: ArrayMesh,off: int,hose: bool) -> ArrayMesh:
	var key := [body,"under",face if off&1 else 0,off,hose]
	var had := kept(key)
	if had:
		return had
	var arrays := whole.surface_get_arrays(0)
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	var feet := 4 if body in BAREFOOT else 0
	for i in range(0,index.size(),3):
		var flag := flags[index[i]]
		var hides := roundi(flag.x*8.0)
		var sort := roundi(flag.y*4.0)
		if hides&(off|feet|(2 if hose and sort==2 else 0)) and sort!=(1 if hose else 2):
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	arrays[Mesh.ARRAY_INDEX] = left
	var out := rebuilt(whole,arrays)
	if off&1 and face>0:
		out = closed(body,face,out)
	_cut[key] = weakref(out)
	return out

static func kept(key: Array) -> ArrayMesh:
	var was: WeakRef = _cut.get(key)
	return was.get_ref() if was else null

# Where the neck ends, all round: x, z and wide are its middle and size, level and slope the line
# it is cut along, and faces how far it is let out in each direction to close on each face.
static func seam(body: String) -> Dictionary:
	if not _seams.has(body):
		_seams[body] = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+body+".json"))
	return _seams[body]

static func closed(body: String,face: int,whole: ArrayMesh) -> ArrayMesh:
	var by := seam(body)
	var out_by: Array = by.faces[face-1]
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in at.size():
		var way := Vector2(at[i].x-by.x,at[i].z-by.z)
		var far := way.length()
		if at[i].y<by.level-.12*by.size or far>by.wide*2.6 or far<.001:
			continue
		way /= far
		var below: float = at[i].y-by.level-by.slope*way.y
		var let := round_it(out_by,way)
		at[i] += Vector3(way.x,0,way.y)*let*smoothstep(-.07*by.size,0.0,below)*smoothstep(by.wide*2.6,by.wide*1.6,far)
	arrays[Mesh.ARRAY_VERTEX] = at
	return rebuilt(whole,arrays)

# One of the lists above, read in a direction.
static func round_it(list: Array,way: Vector2) -> float:
	var turn := fposmod(rad_to_deg(atan2(-way.x,-way.y))/15.0+12.0,24.0)
	return lerpf(list[int(turn)%24],list[(int(turn)+1)%24],turn-floorf(turn))

# A face without what its neck has below the line, which was made to vanish in a collar.
static func shortened(body: String,face: int,whole: ArrayMesh) -> ArrayMesh:
	var key := [body,"face",face]
	var had := kept(key)
	if had:
		return had
	var by := seam(body)
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	var line := PackedFloat32Array()
	for p in at:
		line.append(by.level+by.slope*Vector2(p.x-by.x,p.z-by.z).normalized().y-.005*by.size)
	for i in range(0,index.size(),3):
		if range(i,i+3).any(func(k): return at[index[k]].y>line[index[k]]):
			left.append_array(index.slice(i,i+3))
	# What hangs across it is drawn up to it.
	for i in at.size():
		at[i].y = maxf(at[i].y,line[i])
		# Behind, some flare out to lie in a wide collar.
		var way := Vector2(at[i].x-by.x,at[i].z-by.z)
		var far := way.length()
		if far>.001 and way.y>-.35*far and at[i].y<line[i]+.06*by.size:
			var most := round_it(by.reach[face-1],way/far)
			if far>most:
				way *= lerpf(most/far,1.0,smoothstep(line[i]+.03*by.size,line[i]+.06*by.size,at[i].y))
				at[i] = Vector3(by.x+way.x,at[i].y,by.z+way.y)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_INDEX] = left
	var out := rebuilt(whole,arrays)
	_cut[key] = weakref(out)
	return out

static func rebuilt(whole: ArrayMesh,arrays: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.blend_shape_mode = whole.blend_shape_mode
	for i in whole.get_blend_shape_count():
		out.add_blend_shape(whole.get_blend_shape_name(i))
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,whole.surface_get_blend_shape_arrays(0),{},
		whole.surface_get_format(0)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
	out.surface_set_material(0,whole.surface_get_material(0))
	return out

# The clothed figure without some of its garments, shared by everybody who has the same off.
static func without(body: String,whole: ArrayMesh,off: int) -> ArrayMesh:
	return part(body+"_gear_parts",body,whole,off,func(mark): return mark==0 or not off&(1<<(roundi(mark/float(PARTS))-1)))

static func part(marks: String,name: String,whole: ArrayMesh,off: int,stays: Callable) -> ArrayMesh:
	var key := [name,off]
	var had := kept(key)
	if had:
		return had
	var picture: Image = load("res://art/painted/"+marks+".png")
	var from := picture.get_data()
	var wide := picture.get_width()
	var answer := range(256).map(stays)
	var arrays := whole.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	for i in range(0,index.size(),3):
		var at := (uv[index[i]]+uv[index[i+1]]+uv[index[i+2]])/3.0*wide
		if answer[from[clampi(int(at.y),0,wide-1)*wide+clampi(int(at.x),0,wide-1)]]:
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	arrays[Mesh.ARRAY_INDEX] = left
	var out := rebuilt(whole,arrays)
	_cut[key] = weakref(out)
	return out
