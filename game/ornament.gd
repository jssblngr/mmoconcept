# What a woman wears in her hair (guise.gd ORNAMENT, the barber's mirror). A hairstyle
# gives places: "brow" a ring round the head, "ear" a spot over one ear. places.json
# has them for every style, as it lies on the painted skull and on the even one of the
# new faces, measured from the hair itself (tools/looks/hair_places.py). An ornament
# hangs at one of those places and is put together here from a few small pieces
# (hair_ornaments.py), all in one picture and one material. docs/art/looks/hair.
extends RefCounted

const FOLDER := "res://art/painted/ornaments/"
# By number, as in "ornaments" in data/guises.json: where each one hangs.
const HANGS := {1: "ear", 2: "brow", 3: "brow"}

static var _places := {}
static var _pieces := {}
static var _made := {}
static var _paint: WeakRef

static func places(body: String,style: int) -> Dictionary:
	if _places.is_empty():
		_places = load(FOLDER+"places.json").data
	return _places.get(body,{}).get(str(style),{})

# Whether an ornament can be worn with this hair: only where the hair gives its place.
# The one answer to that: the mirror offers what this says, and so does Guise.tidy().
static func goes(body: String,style: int,ornament: int) -> bool:
	return ornament==0 or places(body,style).has(HANGS.get(ornament,"nowhere"))

# Puts one on, over whatever hair is on the skeleton, or takes it off. face is the new
# face worn, or 0. hang is how hair is moved to fit it (face.gd fitted()).
static func wear(skeleton: Skeleton3D,body: String,style: int,ornament: int,face: int,hang: Callable):
	var old: MeshInstance3D = skeleton.get_node_or_null("Ornament")
	var key := [body,style,ornament,face>0,face]
	if old and old.get_meta("cut")==key:
		return
	if old:
		old.mesh = null
		skeleton.remove_child(old)
		old.free()
	if ornament==0 or not goes(body,style,ornament):
		return
	var piece := MeshInstance3D.new()
	piece.name = "Ornament"
	piece.set_meta("cut",key)
	piece.mesh = shaped(body,style,ornament,face>0)
	var skin := Skin.new()
	var head := skeleton.find_bone("Head")
	skin.add_named_bind("Head",skeleton.get_bone_global_rest(head).affine_inverse())
	piece.skin = hang.call(skin)
	piece.set_surface_override_material(0,paint())
	piece.layers = skeleton.get_node("Outfit").layers
	skeleton.add_child(piece)
	piece.skeleton = NodePath("..")
	tuck(skeleton,skeleton.get_meta("hooded",false))

# Under a raised hood there is no room for it.
static func tuck(skeleton: Skeleton3D,away: bool):
	var piece: MeshInstance3D = skeleton.get_node_or_null("Ornament")
	if piece:
		piece.visible = not away

static func paint() -> Material:
	var had = _paint.get_ref() if _paint else null
	if had:
		return had
	var m := ShaderMaterial.new()
	m.shader = load(FOLDER+"ornament.gdshader")
	m.set_shader_parameter("sheet",load(FOLDER+"sheet.png"))
	_paint = weakref(m)
	return m

# ---------------------------------------------------------------- putting together

# One mesh for everybody of this body with this hair, on the painted skull or an even one.
static func shaped(body: String,style: int,ornament: int,even: bool) -> ArrayMesh:
	var key := [body,style,ornament,even]
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var size: float = _places[body].size
	var at := []
	for row in places(body,style)[HANGS[ornament]]:
		var i := 6 if even else 0
		at.append([Vector3(row[i],row[i+1],row[i+2]),Vector3(row[i+3],row[i+4],row[i+5]).normalized()])
	var work := Work.new()
	match ornament:
		1: poppy(work,at,size)
		2: circlet(work,at,size)
		3: wreath(work,at,size)
	var out := work.mesh()
	_made[key] = weakref(out)
	return out

# A place to stand a piece: looking out, upright, turned a little if asked.
static func stood(spot: Array,size: float,turn := 0.0,along = null) -> Transform3D:
	var z: Vector3 = spot[1]
	var x := (along as Vector3 if along!=null else Vector3.UP.cross(z)).slide(z).normalized()
	return Transform3D(Basis(x,z.cross(x),z)*Basis(Vector3.BACK,turn)*Basis.from_scale(Vector3.ONE*size),spot[0])

# A poppy tucked in over the ear, its leaves lying back along the head.
static func poppy(work: Work,at: Array,size: float):
	work.put(pieces("poppy"),stood(at[0],size))
	work.put(pieces("stem"),stood(at[1],size,0.0,Vector3.BACK))

# A band of gold, rising to a stone over the brow.
static func circlet(work: Work,at: Array,size: float):
	var n := at.size()
	var rise := func(i: int) -> float:
		var round := absf(360.0*i/n-180.0)
		return exp(-pow(round/17.0,2.0))
	work.band(at,"gold",7,func(i): return .0075*size,func(i): return (.0075+.0170*rise.call(i))*size,.0024*size)
	var front: Array = at[n/2]
	work.put(pieces("gem"),stood([front[0]+front[1]*.0030*size+Vector3.UP*.0050*size,front[1]],size))

# Small flowers and leaves, all the way round.
static func wreath(work: Work,at: Array,size: float):
	var n := at.size()
	var order := ["white","pink","white","blue","white","pink","blue"]
	for i in n:
		var on: Vector3 = at[(i+1)%n][0]-at[posmod(i-1,n)][0]
		if i%2:
			work.put(pieces(order[(i/2)%order.size()]),stood([at[i][0]+at[i][1]*.004*size+Vector3.UP*.004*size*(1 if i%4==1 else -1),at[i][1]],size*(1.0+.12*sin(i*2.1)),i*1.3))
		else:
			work.put(pieces("sprig"),stood(at[i],size,.25*sin(i*1.7),on))

static func pieces(name: String) -> Array:
	if _pieces.is_empty():
		var source: Node = load(FOLDER+"pieces.glb").instantiate()
		for part in source.find_children("*","MeshInstance3D",true,false):
			_pieces[String(part.name)] = part.mesh.surface_get_arrays(0)
		source.free()
	return _pieces[name]

# Where strips lie on the sheet (hair_ornaments.py SHEET), of 512 dots.
const STRIPS := {"gold": Rect2(0,480,512,32)}

class Work:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var shades := PackedColorArray()
	var index := PackedInt32Array()

	func put(from: Array,to: Transform3D):
		var first := points.size()
		var turn := to.basis.orthonormalized()
		for i in from[Mesh.ARRAY_VERTEX].size():
			points.append(to*from[Mesh.ARRAY_VERTEX][i])
			normals.append(turn*from[Mesh.ARRAY_NORMAL][i])
			uvs.append(from[Mesh.ARRAY_TEX_UV][i])
			shades.append(Color(from[Mesh.ARRAY_COLOR][i].r,0,0,0))
		for i in from[Mesh.ARRAY_INDEX]:
			index.append(first+i)

	# A band round a ring of places: so far below it and above it, a little rounded, its strip
	# repeated so many times.
	func band(at: Array,strip: String,times: int,below: Callable,above: Callable,puff: float):
		var n := at.size()
		var r: Rect2 = STRIPS[strip]
		for i in n:
			var u := fposmod(float(i)*times/n,1.0)
			for side in 2:
				var j := (i+side)%n
				var on: Vector3 = (at[(j+1)%n][0]-at[posmod(j-1,n)][0]).normalized()
				var out: Vector3 = at[j][1]
				var up := on.cross(out).normalized()
				up *= signf(up.y)
				for k in 3:
					var h: float = [-below.call(j),(above.call(j)-below.call(j))*.5,above.call(j)][k]
					points.append(at[j][0]+up*h+out*(puff if k==1 else 0.0))
					normals.append((out+up*(k-1)*.7).normalized())
					uvs.append((r.position+Vector2((u+float(side)*times/n)*r.size.x,(1.0-k*.5)*(r.size.y-2.0)+1.0))/512.0)
					shades.append(Color(.667,0,0,0))
			var a := points.size()-6
			for k in 2:
				for t in [a+k,a+k+3,a+k+4,a+k,a+k+4,a+k+1]:
					index.append(t)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = shades
		arrays[Mesh.ARRAY_INDEX] = index
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(points.size()*4)
		weights.resize(points.size()*4)
		for i in points.size():
			weights[i*4] = 1.0
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return out
