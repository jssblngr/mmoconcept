# The plain body under the clothes (0.67, docs/clothing.md): bare skin and linen underwear,
# shown wherever the shirt, the trousers or the boots are off. It hangs on the figure's own
# bones inside its clothes, and is brought in only when something is off. The triangles of
# a garment that is off are left out of the figure (<body>_gear_parts.png). Made by
# tools/looks/under.py.
extends RefCounted

const Face = preload("res://face.gd")
const Worn = preload("res://worn.gd")
const FOLDER := "res://art/painted/under/"
const BAREFOOT := ["halfling_m","halfling_f","thoom_m","thoom_f"]   # On feet of the figure's own, whatever they own.
const NEAR := .042         # How far from the neck a head takes on its colour, on somebody of 1.80 m.
const DEEP := .09          # The most a bare body draws in under a cloak, which was cut to go over a shirt.
const BOOT := .25          # No boot is as high as this share of a figure.
const PARTS := 60          # one garment's step in the picture of parts
static var _cut := {}
static var _seams := {}
static var _middles := {}
static var _kinds := {}
# The last few that were made, so that somebody who comes back into sight is there at once.
const MANY := 96
static var _lately := []

static func made(body: String) -> bool:
	return ResourceLoader.exists(FOLDER+body+".glb")

# gear is Painted.dye()'s: shirt, trousers, boots and what kind of cloak there is. paint is the skin's.
static func wear(skeleton: Skeleton3D,body: String,face: int,gear: Array,paint: Callable):
	var off := 0
	for i in 3:
		if gear and gear[i]=="":
			off |= 1<<i
	# Whatever is a piece of its own (worn.gd) goes on over the bare body.
	var worn: Dictionary = skeleton.get_meta("worn",{})
	if not made(body):
		off = 0
	if body in BAREFOOT:
		off &= ~4
		# Wraps are made round the body's own shins. Those of the painted figure stand a little elsewhere.
		if off==0 and worn.has("Boots") and made(body):
			off = 4
	# The figure's trousers have no cloth where a tunic or a boot always hid them. With either off,
	# a pair of the body's own is worn instead. Their feet are part of those trousers' figure.
	var hose: bool = off and gear[1]!=""
	var gone := off|2 if off else 0
	# The figure's own boots come through a long skirt or a dress at a run. Only what stands out below it is drawn.
	var hem := 0.0
	if off and gear[2]!="" and body not in BAREFOOT:
		hem = Worn.low(body,worn)
		hem = hem if hem<BOOT*load("res://painted.gd").of(body).height else 0.0
	# Another face puts the whole figure back, so this is seen to every time.
	if gone or skeleton.get_meta("bare",0)!=gone:
		skeleton.set_meta("bare",gone)
		dress(skeleton,body,gone,hem)
	if off:
		skeleton.get_node("Under").mesh = shown(body,skeleton.get_meta("under"),off,hose,gear[3]>0,worn.values(),hem>0.0)
	if made(body):
		Worn.wear(skeleton,body,worn,gear)
	Face.Hair.drape(skeleton)
	Face.Beard.lie(skeleton)
	var head: MeshInstance3D = skeleton.get_node_or_null("Face")
	if head and made(body) and (off&1 or head.has_meta("whole")):
		if not head.has_meta("whole"):
			head.set_meta("whole",head.mesh)
		head.mesh = shortened(body,face,head.get_meta("whole"),seat(skeleton,head.skin)) if off&1 else head.get_meta("whole")
	var under: MeshInstance3D = skeleton.get_node_or_null("Under")
	if under:
		var skin: ShaderMaterial = paint.call()
		under.material_override = skin
		if made(body):
			skin.set_shader_parameter("deep",DEEP*seam(body).size if gear[3]>0 else 0.0)
			skin.set_shader_parameter("deep_linen",DEEP*seam(body).size if gear[3]>1 else 0.0)
			# The neck takes on the colour of this one face, up to where it meets it.
			skin.set_shader_parameter("beside",vectors(of_face(seam(body).tones,face)))
			skin.set_shader_parameter("told",1.0)
		if made(body) and seam(body).has("meets"):
			# There both are one colour.
			var meets := vectors(of_face(seam(body).meets,face))
			skin.set_shader_parameter("ends",1.0)
			skin.set_shader_parameter("meets",meets)
			if head and off&1:
				var paint_ := Face.painted(head.material_override,"%s_%d" % [body,face])
				head.material_override = paint_
				paint_.set_shader_parameter("meets",meets)
				paint_.set_shader_parameter("told",1.0)
				for part in ["skin_was","own_skin"]:
					skin.set_shader_parameter("face_"+part,paint_.get_shader_parameter(part))

# What a list holds for a face: they are numbered from 1, and the painted one (0) is shown as the first.
static func of_face(list: Array,face: int) -> Array:
	return list[clampi(face-1,0,list.size()-1)]

static func dress(skeleton: Skeleton3D,body: String,off: int,hem := 0.0):
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	var whole := Face.headless(body+"_gear",skeleton.get_meta("painted_mesh"))
	outfit.mesh = without(body,whole,off,hem) if off else whole
	if off==0:
		Face.drop(skeleton,"Under")
	elif not skeleton.has_node("Under"):
		Face.hang(skeleton,FOLDER+body,"Under")
		skeleton.set_meta("under",skeleton.get_node("Under").mesh)

# Only as much of the body as can be seen: what a garment covers would only poke through it.
# A corner's second UV has the garments that hide it, in eighths, and what it is, in eighths too:
# skin, shorts, trousers, the ends of those that go into boots, or the clean edge of a boot or of
# the tunic, which are torn where the figure's trousers lay on them.
static func shown(body: String,whole: ArrayMesh,off: int,hose: bool,cloaked: bool,worn := [],hemmed := false) -> ArrayMesh:
	var key := [body,"under",off,hose,cloaked,hemmed]+worn
	var had := kept(key)
	if had:
		return had
	var arrays := whole.surface_get_arrays(0)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var feet := 4 if body in BAREFOOT else 0
	# What there is of each kind of triangle is settled once, and not for all sixteen thousand.
	var stays := PackedByteArray()
	stays.resize(256)
	for kind in 256:
		var hides := kind&7
		var sort := kind>>3&15
		var seen := off|feet
		if sort==1:
			seen = 0 if hose else seen
		elif sort>=4:
			seen = ~off&(~4 if hemmed else ~0)
		elif sort>=2:
			# With boots on, the end of a leg goes into them.
			seen = 0 if not hose or (sort==3 and off&4) else seen|2
		# Some of the legs and of the linen show only when both of the clothes over them are off.
		var shows: bool = (seen&hides==hides) if sort==0 and hides==6 or sort==1 and hides==3 else hides&seen!=0
		# And nothing deep under a cloak.
		stays[kind] = int(shows and not (cloaked and kind>127))
	var kinds := kinds_of(body,arrays)
	var left := PackedInt32Array()
	left.resize(index.size())
	var n := 0
	# Or under something that covers it whole. Grey is what a collar covers, which isn't drawn under a cloak.
	var least := 127 if cloaked else 51
	var covers := []
	var middles: PackedInt32Array
	for id in worn:
		var marks: Image = Worn.hides(id,body)
		covers.append(marks.get_data())
		middles = middles_of(body+"_under",arrays,marks.get_width())
	for t in kinds.size():
		if not stays[kinds[t]]:
			continue
		var hidden := false
		for marks: PackedByteArray in covers:
			if marks[middles[t]]>least:
				hidden = true
				break
		if not hidden:
			left[n] = index[t*3]
			left[n+1] = index[t*3+1]
			left[n+2] = index[t*3+2]
			n += 3
	left.resize(n)
	arrays[Mesh.ARRAY_INDEX] = left if left else PackedInt32Array([0,0,0])
	return keep(key,rebuilt(whole,arrays))

# What each triangle of a bare body is, once for each body: which garments hide it, its sort, and
# in the highest bit whether it is deep under a cloak.
static func kinds_of(body: String,arrays: Array) -> PackedByteArray:
	if not _kinds.has(body):
		var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var out := PackedByteArray()
		out.resize(index.size()/3)
		for t in out.size():
			var flag := flags[index[t*3]]
			var sort := floori(flag.y*8.0+.1)
			out[t] = floori(flag.x*8.0)&7|(sort&15)<<3|(128 if flag.y*8.0-sort>.3 else 0)
		_kinds[body] = out
	return _kinds[body]

# Where in a square picture so wide the middle of each triangle is. name: whose triangles they are.
static func middles_of(name: String,arrays: Array,wide: int) -> PackedInt32Array:
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var key := [name,wide,index.size()]
	if not _middles.has(key):
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var out := PackedInt32Array()
		out.resize(index.size()/3)
		for t in out.size():
			var at := (uv[index[t*3]]+uv[index[t*3+1]]+uv[index[t*3+2]])/3.0*wide
			out[t] = clampi(int(at.y),0,wide-1)*wide+clampi(int(at.x),0,wide-1)
		_middles[key] = out
	return _middles[key]

static func kept(key: Array) -> ArrayMesh:
	var was: WeakRef = _cut.get(key)
	return lately(was.get_ref()) if was and was.get_ref() else null

static func keep(key: Array,made_: ArrayMesh) -> ArrayMesh:
	_cut[key] = weakref(made_)
	return lately(made_)

# Whatever has just been used is let go last.
static func lately(thing):
	_lately.erase(thing)
	_lately.push_back(thing)
	if _lately.size()>MANY:
		_lately.pop_front()
	return thing

# The line the neck meets a head along, every five degrees from the back round (tools/looks/under_neck.py):
# line is how high, reach how far out a face ends there from the middle of the head, x and z, hold how much of
# it hangs on the head there, and not on the chest, and normal which way the skin faces. ease: over how much height
# a head comes to it (Frosk and Minou, who have no meets: coat and hide are coloured alike on head and body). tones is every fifteen
# degrees: how each of the five faces is coloured there, beside the middle one.
static func seam(body: String) -> Dictionary:
	if not _seams.has(body):
		var by: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+body+".json"))
		by.normal = vectors(by.normal)
		_seams[body] = by
	return _seams[body]

static func vectors(list: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0,list.size(),3):
		out.append(Vector3(list[i],list[i+1],list[i+2]))
	return out

# One of the lists above, read in a direction.
static func round_it(list,way: Vector2):
	var turn := fposmod(rad_to_deg(atan2(way.x,-way.y))/5.0+36.0,72.0)
	return lerp(list[int(turn)%72],list[(int(turn)+1)%72],turn-floorf(turn))

# How far from where it was made a face stands on this skeleton: with the chest, and with the head. The faces were
# made for the painted figures, whose head bone is up to 5 cm from the clothed figures'.
static func seat(skeleton: Skeleton3D,skin: Skin) -> Array:
	return ["Chest","Head"].map(func(bone: String):
		for i in skin.get_bind_count():
			if skin.get_bind_name(i)==bone:
				return (skeleton.get_bone_global_rest(skeleton.find_bone(bone))*skin.get_bind_pose(i)).origin
		return Vector3.ZERO)

# A face without the throat it has below the line, which was made to vanish in a collar.
static func shortened(body: String,face: int,whole: ArrayMesh,seats: Array) -> ArrayMesh:
	var key := [body,"face",face]
	var had := kept(key)
	if had:
		return had
	var by := seam(body)
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var each := bones.size()/at.size()
	var left := PackedInt32Array()
	var gone := PackedByteArray()
	# Which way round from the middle a corner is (sine and cosine), and how far from the line: painted_face.gdshader.
	var near := PackedColorArray()
	# A face hangs on two bones, the chest first.
	for i in at.size():
		var held := 0.0
		for n in each:
			held += weights[i*each+n] if bones[i*each+n]==1 else 0.0
		at[i] += seats[0].lerp(seats[1],held)
		var way := Vector2(at[i].x-by.x,at[i].z-by.z)
		var far := maxf(way.length(),.001)
		way /= far
		var end: float = round_it(by.line,way)
		var above: float = at[i].y-end
		gone.append(1 if above<0.0 else 0)
		# What hangs across it is drawn up to it, so that the head ends in one clean curve on the neck.
		# Just above it a thinner throat comes out as far as the neck inside it.
		if by.has("ease"):
			# A Frosk's or a Minou's neck comes to the body's little by little, over so much of its height.
			var reach: float = round_it(by.reach,way)
			var share := smoothstep(0.0,by.ease,above)
			far = lerpf(reach,far,share)
			if share<1.0:
				at[i] = Vector3(by.x+way.x*far,maxf(at[i].y,end),by.z+way.y*far)
				normals[i] = normals[i].lerp(round_it(by.normal,way),1.0-smoothstep(0.0,by.ease*.7,above)).normalized()
		elif above<.02*by.size:
			var reach: float = round_it(by.reach,way)
			var rim := reach-maxf(above-.007*by.size,0.0)*.8
			# And a jaw comes in to it on a slope, steeper and steeper, without a ledge.
			var slope := above+maxf(above-.004*by.size,0.0)*8.0
			# A throat that spreads downward to fill a collar faces out or up. A jaw faces down, and a chin is further out.
			slope = lerpf(slope,minf(slope,maxf(above,0.0)*.6),smoothstep(-.8,-.45,normals[i].y)*(1.0-smoothstep(.020,.032,(far-reach)/by.size)))
			far = rim if gone[i] else clampf(far,rim,maxf(rim,reach+slope))
			at[i] = Vector3(by.x+way.x*far,maxf(at[i].y,end),by.z+way.y*far)
			# Lit as the neck is where they meet.
			normals[i] = normals[i].lerp(round_it(by.normal,way),1.0-smoothstep(.002*by.size,.018*by.size,above)).normalized()
		var off := maxf(at[i].y-end,0.0)+maxf(far-float(round_it(by.reach,way)),0.0)*.8
		near.append(Color(.5+.5*way.x,.5-.5*way.y,clampf(off/(NEAR*by.size),0.0,1.0)))
		if gone[i]:
			held = round_it(by.hold,way)
			for n in each:
				bones[i*each+n] = 1 if n==0 else 0
				weights[i*each+n] = held if n==0 else 1.0-held if n==1 else 0.0
		at[i] -= seats[0].lerp(seats[1],held)
	for i in range(0,index.size(),3):
		if not (gone[index[i]] and gone[index[i+1]] and gone[index[i+2]]):
			left.append_array(index.slice(i,i+3))
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = left
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_COLOR] = near
	return keep(key,rebuilt(whole,arrays))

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
# hem: how low a long skirt or a dress hangs over the boots, or 0.
static func without(body: String,whole: ArrayMesh,off: int,hem := 0.0) -> ArrayMesh:
	return part(body+"_gear_parts",body,whole,off,func(mark): return mark==0 or not off&(1<<(roundi(mark/float(PARTS))-1)),hem)

static func part(marks: String,name: String,whole: ArrayMesh,off: int,stays: Callable,hem := 0.0) -> ArrayMesh:
	var key := [name,off,hem]
	var had := kept(key)
	if had:
		return had
	var picture: Image = load("res://art/painted/"+marks+".png")
	var from := picture.get_data()
	var wide := picture.get_width()
	var answer := range(256).map(stays)
	var arrays := whole.surface_get_arrays(0)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var middles := middles_of(name,arrays,wide)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var boots := range(256).map(func(mark): return hem>0.0 and roundi(mark/float(PARTS))==3)
	hem += .036
	var left := PackedInt32Array()
	left.resize(index.size())
	var n := 0
	for t in middles.size():
		if boots[from[middles[t]]] and minf(at[index[t*3]].y,minf(at[index[t*3+1]].y,at[index[t*3+2]].y))>hem:
			continue
		if answer[from[middles[t]]]:
			left[n] = index[t*3]
			left[n+1] = index[t*3+1]
			left[n+2] = index[t*3+2]
			n += 3
	left.resize(n)
	# With everything off nothing is left, and a surface needs a triangle, if only of no size.
	arrays[Mesh.ARRAY_INDEX] = left if left else PackedInt32Array([0,0,0])
	return keep(key,rebuilt(whole,arrays))
