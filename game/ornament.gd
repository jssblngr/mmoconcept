# What a woman wears in her hair (guise.gd ORNAMENT, the barber's mirror). A hairstyle
# gives places: "brow" a ring round the head, "stone" on the forehead below it, "ear" a spot over each ear, "comb" where
# one stands, "knot" where a ribbon is tied, "ends" the ends of its plaits. places.json
# has them for every style, as it lies on the painted skull and on the even one of the
# new faces, measured from the hair itself (tools/looks/hair_places.py). An ornament
# hangs at one of those places and is put together here from a few small pieces
# (hair_ornaments.py), all in one picture and one material. docs/art/looks/hair.
extends RefCounted

const Hair = preload("res://hair.gd")
const FOLDER := "res://art/painted/ornaments/"
# By number, as in "ornaments" in data/guises.json: where each one hangs.
const HANGS := {1: "ear", 2: "brow", 3: "brow", 4: "comb", 5: "knot", 6: "brow", 7: "ends",
	8: "brow", 9: "brow", 10: "ear", 11: "ear", 12: "ear"}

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
	# Hair hangs elsewhere over a shirt than over a cloak, and what is tied into it goes with it.
	var hair: MeshInstance3D = skeleton.get_node_or_null("Hair")
	var on_shirt := Hair.on_shirt(skeleton) if hair and hair.find_blend_shape_by_name("Shirt")>=0 else 0.0
	var key := [body,style,ornament,face>0,face,on_shirt]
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
	piece.mesh = shaped(body,style,ornament,face>0,hair,on_shirt)
	var skin := Skin.new()
	for bone in _places[body].bones:
		if skeleton.find_bone(bone)<0:
			bone = "Chest"     # face.gd seat()
		skin.add_named_bind(bone,skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse())
	piece.skin = hang.call(skin)
	Hair.give(piece,paint())
	piece.layers = skeleton.get_node("Outfit").layers
	skeleton.add_child(piece)
	piece.skeleton = NodePath("..")
	tuck(skeleton,skeleton.get_meta("hooded",false))

# Under a raised hood or anything else on the head there is no room for it. All of it goes, the
# beads on a plait too: the plait is inside the collar. Only face.gd tuck() calls this.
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
# hair is the piece it hangs in, and on_shirt how far that has gone down to a shirt (hair.gd).
static func shaped(body: String,style: int,ornament: int,even: bool,hair: MeshInstance3D = null,on_shirt := 0.0) -> ArrayMesh:
	var key := [body,style,ornament,even,on_shirt]
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var size: float = _places[body].size
	var here := places(body,style)
	var at: Array = here[HANGS[ornament]].map(func(row): return Spot.new(row,even))
	if on_shirt>0.0:
		follow(at,hair,size,on_shirt)
	var work := Work.new()
	match ornament:
		1: poppy(work,at,size)
		2: circlet(work,at,Spot.new(here.stone[0],even),size)
		3: wreath(work,at,size)
		4: work.put(pieces("comb"),stood(at[0],size,0.0,null,Vector3.DOWN*.007),at[0])
		5: ribbon(work,at,size)
		6: work.band(at,"weave",2,func(_i): return .0135*size,func(_i): return .0135*size,.0030*size)
		7: beads(work,at,size)
		8: sea_glass(work,at,size)
		9: silver(work,at,size)
		10: discs(work,at,size)
		11: barley(work,at,size)
		12: feathers(work,at,size)
	var out := work.mesh()
	_made[key] = weakref(out)
	return out

# With the hair beside it, and turned as that is, for what does not rest on the head.
static func follow(at: Array,hair: MeshInstance3D,size: float,far: float):
	var loose := at.filter(func(spot): return spot.hangs)
	if not loose:
		return
	var step := .03*size
	var all := Hair.moves(hair,loose.map(func(spot): return spot.p),step*2.5)
	var from: Array = all[0]
	var by: Array = all[1]
	if not from:
		return
	var goes := func(p: Vector3) -> Vector3:
		var sum := Vector3.ZERO
		var of := 0.0
		for i in from.size():
			var w := 1.0/pow(p.distance_squared_to(from[i])+.00002,2.0)
			sum += by[i]*w
			of += w
		return p+sum/of*far
	for spot in loose:
		var p: Vector3 = goes.call(spot.p)
		if spot.along:
			var along: Vector3 = (goes.call(spot.p+spot.along*step)-goes.call(spot.p-spot.along*step)).normalized()
			spot.n = (goes.call(spot.p+spot.n*step*.5)-p).slide(along).normalized()
			spot.along = along
		spot.p = p

# Where something hangs: the point, the way out from the hair, and for what doesn't rest
# on the head the way it hangs, how thick the plait is, and what carries it.
class Spot:
	var p: Vector3
	var n: Vector3
	var along := Vector3.DOWN
	var thick := 0.0
	var sway := 0.0
	var hold := [[0,1.0]]
	var hangs := false

	func _init(row: Array,even: bool):
		var i := 6 if even else 0
		p = Vector3(row[i],row[i+1],row[i+2])
		n = Vector3(row[i+3],row[i+4],row[i+5]).normalized()
		if row.size()>12:
			hangs = true
			sway = row[12]
			along = Vector3(row[13],row[14],row[15])
			thick = row[16]
			hold = range(17,row.size(),2).map(func(k): return [int(row[k]),float(row[k+1])])

# A place to stand a piece: looking out, upright, turned a little or looking up if asked.
static func stood(spot: Spot,size: float,turn := 0.0,along = null,off := Vector3.ZERO,up := 0.0) -> Transform3D:
	var z := spot.n
	var x := (along as Vector3 if along!=null else Vector3.UP.cross(z)).slide(z).normalized()
	return Transform3D(Basis(x,z.cross(x),z)*Basis(Vector3.RIGHT,-up)*Basis(Vector3.BACK,turn)*Basis.from_scale(Vector3.ONE*size),spot.p+off*size)

# A poppy tucked in over the ear, its leaves lying back along the head.
static func poppy(work: Work,at: Array,size: float):
	work.put(pieces("poppy"),stood(at[0],size),at[0])
	work.put(pieces("stem"),stood(at[1],size,0.0,Vector3.BACK),at[1])

# How near the front of the ring a place is: 1 over the brow, falling away to either side.
static func ahead(i: int,n: int,wide: float) -> float:
	return exp(-pow((360.0*i/n-180.0)/wide,2.0))

# A band of gold that dips to a point over the brow, with a stone hanging from it.
static func circlet(work: Work,at: Array,stone: Spot,size: float):
	var n := at.size()
	var dip: Vector3 = stone.p-at[n/2].p
	for i in n:
		at[i].p += dip*.50*ahead(i,n,13.0)
	work.band(at,"gold",7,func(_i): return .0075*size,func(_i): return .0075*size,.0024*size)
	work.put(pieces("gem"),stood(stone,size,0.0,null,stone.n*.0030),stone)

# Small flowers and leaves, all the way round.
static func wreath(work: Work,at: Array,size: float):
	var n := at.size()
	var order := ["white","pink","white","blue","white","pink","blue"]
	for i in n:
		if i%2:
			# They look up as well as out, every other one more: the game is seen from above.
			var high := i%4==1
			work.put(pieces(order[(i/2)%order.size()]),stood(at[i],size*(1.0+.12*sin(i*2.1)),i*1.3,null,at[i].n*.005+Vector3.UP*(.0075 if high else -.002),.95 if high else .35),at[i])
		else:
			work.put(pieces("sprig"),stood(at[i],size,.25*sin(i*1.7),at[(i+1)%n].p-at[posmod(i-1,n)].p),at[i])

# A bow at each tie, and its two ends hanging down whatever is below.
static func ribbon(work: Work,at: Array,size: float):
	var small := .92 if at.size()>9 else 1.08
	for k in range(0,at.size(),9):
		work.put(pieces("bow"),stood(at[k],size*small),at[k])
		for tail in 2:
			work.strip([at[k]]+at.slice(k+1+tail*4,k+5+tail*4),"ribbon",[.007,.013,.016,.017,.018].map(func(w): return w*size*small))

# Rings and glass beads on the plaits: a ring over the tie and a bead or two above it,
# fewer on each where there are many plaits.
static func beads(work: Work,at: Array,size: float):
	var row := [["ring",0.0],["bead",-.026],["ring",-.052]] if at.size()<=2 else [["ring",0.0],["bead",-.026]] if at.size()<=4 else [["bead",-.010]]
	for spot in at:
		# Never so thin that it is lost.
		var fat: float = maxf(spot.thick*1.12,(.0135 if at.size()<=4 else .0095)*size)
		var y: Vector3 = spot.along
		var x: Vector3 = y.cross(spot.n).normalized()
		for one in row:
			work.put(pieces(one[0]),Transform3D(Basis(x*fat,y*.0165*size,x.cross(y)*fat),spot.p+y*one[1]*size),spot)

# Drops of sea glass on a cord of gold, smaller toward the sides.
static func sea_glass(work: Work,at: Array,size: float):
	var n := at.size()
	work.band(at,"gold",7,func(_i): return .0026*size,func(_i): return .0026*size,.0010*size)
	for i in n:
		var near := ahead(i,n,95.0)
		work.put(pieces("drop" if i%2==0 else "drop2"),stood(at[i],size*(.78+.42*near),0.0,null,at[i].n*.0022),at[i])

# A silver band with leaves lying back over the hair from it, as in a laurel: the largest over the brow.
static func silver(work: Work,at: Array,size: float):
	var n := at.size()
	work.band(at,"silver",4,func(_i): return .0045*size,func(_i): return .0045*size,.0018*size)
	for i in range(n/2-6,n/2+7):
		var off := i-n/2
		# Every other one small, so that each can be told from the next.
		var small := off%2!=0
		work.put(pieces("silver"),stood(at[i],size*(.62+.38*ahead(i,n,42.0))*(.56 if small else 1.0),-.17*off,null,at[i].n*(.0022 if small else .0045),.14),at[i])

# A gold disc over each ear.
static func discs(work: Work,at: Array,size: float):
	for spot in [at[1],at[2]]:
		work.put(pieces("boss"),stood(spot,size*1.12,0.0,null,spot.n*.006),spot)

# Barley put in behind the ear, leaning back, with a daisy and berries at its foot.
static func barley(work: Work,at: Array,size: float):
	var side: Spot = at[1]
	for one in [[-.35,1.0,.0],[-.80,1.08,.003],[-1.22,.92,.001]]:
		work.put(pieces("barley"),stood(side,size*one[1],one[0]*signf(side.p.x)*-1.0,null,side.n*(.004+one[2])),side)
	work.put(pieces("daisy"),stood(at[0],size,0.0,null,at[0].n*.012),at[0])
	for one in [[-.022,-.012],[-.014,-.024],[.020,-.016],[.004,-.026]]:
		work.put(pieces("berry"),stood(at[0],size,0.0,null,at[0].n*.010+Vector3.UP.cross(at[0].n)*one[0]+Vector3.UP*one[1]),at[0])

# Three long pheasant's feathers over the ear, swept back.
static func feathers(work: Work,at: Array,size: float):
	var side: Spot = at[1]
	for one in [[-.60,.88,.0],[-.95,1.0,.004],[-1.30,.80,.002]]:
		work.put(pieces("feather"),stood(side,size*one[1],one[0]*signf(side.p.x)*-1.0,null,side.n*(.004+one[2])),side)

static func pieces(name: String) -> Array:
	if _pieces.is_empty():
		var source: Node = load(FOLDER+"pieces.glb").instantiate()
		for part in source.find_children("*","MeshInstance3D",true,false):
			_pieces[String(part.name)] = part.mesh.surface_get_arrays(0)
		source.free()
	return _pieces[name]

# Where strips lie on the sheet (hair_ornaments.py SHEET), of 512 dots.
const STRIPS := {"gold": Rect2(0,480,512,32), "weave": Rect2(0,440,512,40), "silver": Rect2(0,416,512,24), "ribbon": Rect2(416,0,96,128)}

class Work:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var shades := PackedColorArray()
	var index := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()

	func point(p: Vector3,n: Vector3,uv: Vector2,shade: float,spot: Spot,pale := 0.0):
		points.append(p)
		normals.append(n.normalized())
		uvs.append(uv)
		shades.append(Color(shade,pale,0,spot.sway))
		for k in 4:
			bones.append(spot.hold[k][0] if k<spot.hold.size() else 0)
			weights.append(spot.hold[k][1] if k<spot.hold.size() else 0.0)

	func put(from: Array,to: Transform3D,spot: Spot):
		var first := points.size()
		var turn := to.basis.inverse().transposed()
		for i in from[Mesh.ARRAY_VERTEX].size():
			point(to*from[Mesh.ARRAY_VERTEX][i],turn*from[Mesh.ARRAY_NORMAL][i],from[Mesh.ARRAY_TEX_UV][i],from[Mesh.ARRAY_COLOR][i].r,spot,from[Mesh.ARRAY_COLOR][i].g)
		for i in from[Mesh.ARRAY_INDEX]:
			index.append(first+i)

	# A band round a ring of places: so far below it and above it, a little rounded, its strip
	# repeated so many times.
	func band(at: Array,name: String,times: int,below: Callable,above: Callable,puff: float):
		var n := at.size()
		var r: Rect2 = STRIPS[name]
		for i in n:
			var u := fposmod(float(i)*times/n,1.0)
			for side in 2:
				var j := (i+side)%n
				var out: Vector3 = at[j].n
				var up: Vector3 = (at[(j+1)%n].p-at[posmod(j-1,n)].p).cross(out).normalized()
				up *= signf(up.y)
				for k in 3:
					var h: float = [-below.call(j),(above.call(j)-below.call(j))*.5,above.call(j)][k]
					point(at[j].p+up*h+out*(puff if k==1 else 0.0),out+up*(k-1)*.7,(r.position+Vector2((u+float(side)*times/n)*r.size.x,(1.0-k*.5)*(r.size.y-2.0)+1.0))/512.0,.667,at[j])
			quads(points.size()-6)

	# A ribbon laid along places, so wide at each.
	func strip(at: Array,name: String,wide: Array):
		var r: Rect2 = STRIPS[name]
		var n := at.size()
		for i in n:
			var on: Vector3 = (at[mini(i+1,n-1)].p-at[maxi(i-1,0)].p).normalized()
			var side: Vector3 = on.cross(at[i].n).normalized()
			for k in 3:
				# The end is cut to a swallow's tail.
				var cut: float = .012*absf(k-1) if i==n-1 else 0.0
				point(at[i].p+side*(k-1)*wide[i]+on*cut+at[i].n*(.0016 if k==1 else 0.0),at[i].n+side*(k-1)*.5,(r.position+Vector2(1.0+(r.size.x-2.0)*k*.5,1.0+(r.size.y-2.0)*i/(n-1)))/512.0,.62+.05*(i%2),at[i])
			if i>0:
				quads(points.size()-6)

	# Two squares between the last two rows of three.
	func quads(a: int):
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
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return out
