# What goes on a head: the soldiers' kettle helm, a straw hat, a knitted cap, a felt
# one and the champion's circlet. Made in code from a few rings each and one small picture they all share
# (tools/looks/wear_paint.py). Residents wear them. Nothing here is about residents, so a
# traveller could too, one day.
#
# Hair is drawn in to a finger's breadth, as under a hood (Face.tuck), but only down to the
# rim: below it the hair, plaits and beard stay as they are. Whatever is worn in the hair
# goes away. Keep it so for as long as the hat is on.
extends RefCounted

const Face = preload("res://face.gd")
const SHEET := "res://art/painted/wear.jpg"
# The skull of each body as every new face has it, at rest and in metres: across, how high
# the crown is, front to back, and half as wide and half as deep as it is at the brow. No
# two Minou have the same. Never measure across the ears: a Halfling's start 6 cm below the
# crown and are 2 cm further out.
const SKULL := {
	"human_m": [.007,1.787,-.010,.084,.094], "human_f": [.001,1.760,-.046,.068,.085],
	"elf_m": [.0,1.880,-.068,.075,.092], "elf_f": [.0,1.831,-.053,.066,.085],
	"dwarf_m": [.0,1.391,-.029,.092,.101], "dwarf_f": [.009,1.366,.0,.077,.098],
	"halfling_m": [.013,1.109,-.008,.070,.095], "halfling_f": [.008,1.059,-.019,.073,.083],
	"zo_m": [.0,2.136,-.002,.101,.113], "zo_f": [.0,2.109,-.042,.096,.103],
	# Between the ears and under them, which go out through the hat (holes).
	"fen_m_1": [.005,1.788,-.031,.068,.081], "fen_m_2": [.004,1.789,-.032,.073,.080], "fen_m_3": [.004,1.788,-.031,.078,.078], "fen_m_4": [.004,1.788,-.029,.081,.075],
	"fen_m_5": [.005,1.784,-.032,.069,.087], "fen_m_6": [.005,1.788,-.031,.077,.078], "fen_m_7": [.004,1.790,-.031,.076,.083], "fen_m_8": [.004,1.790,-.031,.072,.080],
	"fen_f_1": [.006,1.735,.009,.078,.080], "fen_f_2": [.006,1.737,.009,.070,.077], "fen_f_3": [.006,1.738,.012,.069,.073], "fen_f_4": [.006,1.734,.010,.084,.078],
	"fen_f_5": [.005,1.737,.009,.072,.083], "fen_f_6": [.006,1.735,.012,.076,.075], "fen_f_7": [.006,1.736,.011,.075,.078], "fen_f_8": [.005,1.734,.010,.070,.082],
}
const LEVELS := 5         # at which a head is measured for a band
const THICK := .07        # of a band: this much of what its rings say
const ROOM := .019        # between skin and hat: hair needs .013 of it (tests/hair.gd)
# Which square of the sheet each stuff is painted in.
const STUFF := {"steel": Vector2(0,0), "straw": Vector2(1,0), "knit": Vector2(0,1), "cloth": Vector2(1,1)}
const STEEL := Color("7c7872")
const DARK := Color("4b4843")
# rim: how far below the crown the hat comes. tilt: how far it is pushed back.
# rings, from the crown down: how far out (1 is the skull and the room round it), how far
# below the crown, the stuff, its colour, and how light. No colour is the wearer's own.
const HATS := {
	"helm": {"rim": .070, "tilt": .17, "sides": 28, "rings": [
		[.0,-.018,"steel",STEEL,1.05],[.30,-.014,"steel",STEEL,1.05],[.62,.0,"steel",STEEL,1.0],[.84,.020,"steel",STEEL,1.0],[.96,.042,"steel",STEEL,.96],[1.0,.054,"steel",STEEL,.92],
		[1.035,.055,"steel",DARK,1.0],[1.04,.072,"steel",DARK,1.0],[1.01,.074,"steel",STEEL,.7],
		[1.15,.080,"steel",STEEL,1.0],[1.34,.092,"steel",STEEL,1.04],[1.48,.104,"steel",STEEL,1.12],[1.495,.110,"steel",DARK,1.2],[1.46,.110,"steel",DARK,.6],[1.15,.090,"steel",STEEL,.42],[1.0,.082,"steel",STEEL,.35]]},
	"straw": {"rim": .072, "tilt": .12, "sides": 24, "rings": [
		[.0,-.022,"straw",null,1.05],[.42,-.020,"straw",null,1.05],[.74,-.010,"straw",null,1.0],[.90,.014,"straw",null,.98],[.95,.050,"straw",null,.92],
		[.97,.051,"cloth","band",1.0],[.98,.074,"cloth","band",.9],[.97,.076,"straw",null,.75],
		[1.20,.076,"straw",null,1.0],[1.50,.083,"straw",null,1.05],[1.78,.097,"straw",null,1.08],[1.80,.101,"straw",null,.8],[1.48,.089,"straw",null,.5],[.90,.082,"straw",null,.36]]},
	"cap": {"rim": .080, "tilt": .12, "sides": 24, "rings": [
		[.0,-.030,"knit",null,1.05],[.34,-.028,"knit",null,1.05],[.70,-.012,"knit",null,1.0],[.92,.014,"knit",null,1.0],[1.0,.046,"knit",null,.92],
		[1.01,.048,"knit",null,.6],[1.10,.052,"knit",null,1.08],[1.13,.070,"knit",null,1.05],[1.09,.090,"knit",null,.95],[.97,.094,"knit",null,.6],[.86,.086,"knit",null,.35]]},
	"felt": {"rim": .070, "tilt": .12, "sides": 32, "droop": .030, "turned": .062, "rings": [
		[.0,.004,"cloth",null,1.08],[.36,.0,"cloth",null,1.05],[.66,.004,"cloth",null,1.0],[.86,.018,"cloth",null,.98],[.97,.040,"cloth",null,.92],[1.01,.060,"cloth",null,.84],
		[1.03,.064,"cloth","band",.9],[1.03,.071,"cloth","band",.8],[1.02,.073,"cloth",null,.70],
		[1.13,.076,"cloth",null,.92],[1.30,.078,"cloth",null,1.02],[1.48,.080,"cloth",null,1.12],[1.49,.085,"cloth",null,.85],[1.30,.086,"cloth",null,.62],[1.0,.083,"cloth",null,.42]]},
	# A band, drawn tight round the head it is on (girth): against the skin of the forehead,
	# and over the hair, which is pressed down beneath it and nowhere else. Leather between
	# two wires, as the bristle circlet is. Its rings say how thick it is, not how wide.
	"circlet": {"rim": .092, "tilt": .10, "sides": 40, "over": true, "rings": [
		[.94,.082,"cloth","band",.6],[1.0,.082,"cloth","band",1.4],[1.005,.087,"cloth","band",1.3],[.985,.088,"cloth",null,1.0],[.995,.096,"cloth",null,1.05],[.99,.104,"cloth",null,1.05],[1.01,.105,"cloth","band",1.4],[1.005,.110,"cloth","band",1.3],[.94,.111,"cloth","band",.5]]},
}
# A Minou's brow is high: a narrower brim, pushed a little further back, or it hides their eyes
# from above. A Halfling's hat is a size smaller. How wide the brim is, how much further back it
# sits, and how much higher.
const FIT := {"fen": [.50,.14,.010], "halfling": [.90,.07,.010]}
# The same for a band: a Halfling's has to pass above their ears, so it sits high and level, and
# a Minou's in front of theirs.
const BAND_FIT := {"fen": [1.0,.27,.042], "halfling": [1.0,-.05,.032]}
# A hole in a hat is this much wider than the ear that comes out of it, and its edge is bound.
# HOLES is how fine the picture of them is, round the hat and from ring to ring.
const HOLES := Vector2i(128,4)
const FAR := .03
static var _made := {}
static var _paint: ShaderMaterial

# Empty for a Frosk, who has eyes where a hat would go, and for a painted head, which is not even.
static func skull(body: String,face: int) -> Array:
	return SKULL.get("%s_%d" % [body,face],SKULL.get(body,[])) if face>0 else []

# Puts a hat on a figure, or takes off what is there with "". colours is the hat's own and
# its band's.
static func wear(skeleton: Skeleton3D,body: String,hat: String,colours := []) -> MeshInstance3D:
	var old := skeleton.get_node_or_null("Headgear")
	if old:
		skeleton.remove_child(old)
		old.queue_free()
	var bone := skull(body,Face.worn(skeleton))
	if hat=="" or bone.is_empty():
		return null
	var seat := BoneAttachment3D.new()
	seat.name = "Headgear"
	skeleton.add_child(seat)
	seat.bone_name = "Head"
	var piece := MeshInstance3D.new()
	var over: bool = HATS[hat].get("over",false)
	var fit: Array = (BAND_FIT if over else FIT).get(body.get_slice("_",0),[1.0,.0,.0])
	if over:
		press(skeleton,bone,HATS[hat],fit)
		piece.mesh = turned(bone,HATS[hat],colours,fit,girth(skeleton,bone,HATS[hat],fit))
	else:
		piece.mesh = made(bone,hat,colours,fit)
		if skeleton.find_bone("EarL")>=0:
			piece.material_override = holed(skeleton,bone,piece.mesh,HATS[hat])
	seat.add_child(piece)
	piece.transform = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).affine_inverse()
	piece.layers = skeleton.get_node("Outfit").layers
	if not over:
		draw_in(skeleton,bone[1]-HATS[hat].rim)
	return piece

static func paint() -> ShaderMaterial:
	if not _paint:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://art/painted_wear.gdshader")
		_paint.set_shader_parameter("sheet",load(SHEET))
	return _paint

# One mesh for everybody with the same skull and hat, where it sits on the resting figure.
static func made(bone: Array,hat: String,colours: Array,fit := [1.0,.0,.0]) -> ArrayMesh:
	var key := [bone,hat,fit]+colours
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var out := turned(bone,HATS[hat],colours,fit)
	_made[key] = weakref(out)
	return out

# How a hat leans: pushed back with the skull, about the brow.
static func leaning(bone: Array,hat: Dictionary,fit: Array) -> Transform3D:
	var middle := Vector3(bone[0],bone[1]-.05,bone[2])
	return Transform3D(Basis(Vector3.RIGHT,hat.tilt+fit[1]),middle)*Transform3D(Basis.IDENTITY,-middle)

# girths: for a band, how far out the head is on every side, from its upper edge to its lower.
static func turned(bone: Array,hat: Dictionary,colours: Array,fit: Array,girths := []) -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = hat.sides
	var rings: Array = hat.rings
	var lean := leaning(bone,hat,fit)
	var around := Vector2(bone[3]+ROOM,bone[4]+ROOM)
	var droop: float = hat.get("droop",0.0)
	var turned_up: float = hat.get("turned",0.0)
	# How far down its square of the sheet a ring is, and which way that is going.
	var down := 0.0
	var onward := 1.0
	for i in rings.size():
		var ring: Array = rings[i]
		if i>0:
			# At the end of the square it turns back, and always at a ring. Halfway between two,
			# the little that is left of the square would be drawn out over all of the gap.
			var on := Vector2((ring[0]-rings[i-1][0])*around.y,ring[1]-rings[i-1][1]).length()/.13
			if down+on*onward>1.0 or down+on*onward<0.0:
				onward = -onward
			down += on*onward
		var own = ring[3]
		var tint: Color = own if own is Color else Color(colours[1] if own is String and colours.size()>1 else colours[0] if colours else "8a7a60")
		for s in sides+1:
			var way := s*TAU/sides
			# Past the skull a brim is as wide all round, not as long as the head is.
			var brim: float = maxf(ring[0]-1.0,0.0)*fit[0]
			var out: Vector2 = Vector2(sin(way),cos(way))*(minf(ring[0],1.0)*around+Vector2.ONE*brim*(around.x+around.y)*.5)
			if girths:
				var along := inverse_lerp(rings[0][1],rings[-1][1],ring[1])*(girths.size()-1)
				var above := mini(int(along),girths.size()-2)
				out = Vector2(sin(way),cos(way))*(lerpf(girths[above][s%sides],girths[above+1][s%sides],along-above)+(ring[0]-rings[0][0])*THICK)
			# An old felt has gone soft: it sags here and lifts there.
			# Its brim is turned up behind, and soft in front.
			var sag: float = -turned_up*brim*2.0*smoothstep(-.35,.95,cos(way))+droop*(brim*2.0*(.55+.45*sin(way*2.0+.8)+.35*sin(way*3.0-1.1))+(.22*sin(way*2.0-.6) if ring[0]>.3 and ring[0]<1.0 else 0.0))
			batch.set_color(Color(tint.r,tint.g,tint.b)*(ring[4]*.5))
			# Twice round the square and back, so that no seam shows. Towards the crown there is
			# less of it to go round, so it narrows in four gores, as a knitter takes in stitches.
			var u := .5+(absf(fposmod(s*4.0/sides,2.0)-1.0)-.5)*minf(ring[0],1.0)
			batch.set_uv((STUFF[ring[2]]+Vector2(.02+.96*u,.98-.96*down))*.5)
			batch.set_uv2(Vector2(s/float(sides),i/(rings.size()-1.0)))
			batch.set_smooth_group(0)
			batch.add_vertex(lean*Vector3(bone[0]+out.x,bone[1]+ROOM+fit[2]-ring[1]-sag,bone[2]+out.y))
	for i in rings.size()-1:
		for s in sides:
			var a := i*(sides+1)+s
			var b := a+sides+1
			for k in [a,a+1,b,a+1,b+1,b]:
				batch.add_index(k)
	batch.generate_normals()
	batch.set_material(paint())
	return batch.commit()

# The hat's paint with a hole where each ear goes through. A small picture, laid round the hat,
# says how far every place on it is from the ears, as wide as they are at that height.
static func holed(skeleton: Skeleton3D,bone: Array,hat: ArrayMesh,about: Dictionary) -> ShaderMaterial:
	var key := [hat.get_instance_id(),"holes"]
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var ears := outlines(skeleton.get_node("Face"),bone[0])
	var points: PackedVector3Array = hat.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var across: int = about.sides+1
	var tall: int = (about.rings.size()-1)*HOLES.y
	var picture := Image.create_empty(HOLES.x,tall,false,Image.FORMAT_L8)
	picture.fill(Color.WHITE)
	for y in tall:
		var ring := (y+.5)/HOLES.y
		for x in HOLES.x:
			var side: float = (x+.5)/HOLES.x*about.sides
			var at := int(ring)*across+int(side)
			var p := points[at].lerp(points[at+1],fposmod(side,1.0)).lerp(points[at+across].lerp(points[at+across+1],fposmod(side,1.0)),fposmod(ring,1.0))
			var off := away(ears[0 if p.x<bone[0] else 1],p)
			if off<FAR:
				picture.set_pixel(x,y,Color.from_hsv(0,0,.5+.5*off/FAR))
	var out: ShaderMaterial = paint().duplicate()
	out.shader = preload("res://art/painted_wear_ears.gdshader")
	out.set_shader_parameter("holes",ImageTexture.create_from_image(picture))
	out.set_shader_parameter("reach",FAR)
	_made[key] = weakref(out)
	return out

const SLICE := .008
# Both ears, a slice at a time: by height, the line round each from above.
static func outlines(head: MeshInstance3D,middle: float) -> Array:
	var arrays := head.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each: int = arrays[Mesh.ARRAY_BONES].size()/points.size()
	var ear := PackedByteArray()
	for i in points.size():
		var share := 0.0
		for k in each:
			if head.skin.get_bind_name(arrays[Mesh.ARRAY_BONES][i*each+k]).begins_with("Ear"):
				share += arrays[Mesh.ARRAY_WEIGHTS][i*each+k]
		ear.append(1 if share>.5 else 0)
	var found := [{},{}]
	for i in index.size():
		var from := index[i]
		var to := index[i+1 if i%3<2 else i-2]
		if ear[from] and ear[to]:
			var a := points[from]
			var b := points[to]
			for level in range(ceili(minf(a.y,b.y)/SLICE),floori(maxf(a.y,b.y)/SLICE)+1):
				var on := a.lerp(b,clampf(inverse_lerp(a.y,b.y,level*SLICE),0.0,1.0)) if a.y!=b.y else a
				found[0 if on.x<middle else 1].get_or_add(level,PackedVector2Array()).append(Vector2(on.x,on.z))
	for side in found:
		for level in side:
			side[level] = Geometry2D.convex_hull(side[level])
	return found

# How far a place is from an ear, less than nothing inside it. Only from as much of the ear as
# stands clear of the hat there: its root runs on beneath the crown, and would be a slit in it.
static func away(ear: Dictionary,p: Vector3) -> float:
	var level := p.y/SLICE
	var here := off_ear(ear,level,p)
	return here if here>=FAR else maxf(here,off_ear(ear,level+1.0,p))

static func off_ear(ear: Dictionary,level: float,p: Vector3) -> float:
	return lerpf(off_slice(ear,floori(level),p),off_slice(ear,floori(level)+1,p),fposmod(level,1.0))

static func off_slice(ear: Dictionary,level: int,p: Vector3) -> float:
	var line: PackedVector2Array = ear.get(level,PackedVector2Array())
	if line.size()<4:
		return FAR
	var at := Vector2(p.x,p.z)
	var out := INF
	for i in line.size()-1:
		out = minf(out,at.distance_to(Geometry2D.get_closest_point_to_segment(at,line[i],line[i+1])))
	return clampf(-out if Geometry2D.is_point_in_polygon(at,line) else out,-FAR,FAR)

# How far out a head and the hair pressed to it are, on every side, at a few heights from a
# band's upper edge to its lower: the outline of both with every hollow bridged, as something drawn tight would have it.
static func girth(skeleton: Skeleton3D,bone: Array,hat: Dictionary,fit: Array,parts := ["Face","Hair","FaceHair"]) -> Array:
	var level := leaning(bone,hat,fit).affine_inverse()
	var out := []
	for step in LEVELS:
		var high: float = bone[1]+ROOM+fit[2]-lerpf(hat.rings[0][1],hat.rings[-1][1],step/(LEVELS-1.0))
		var outline := PackedVector2Array()
		for part in parts:
			var piece: MeshInstance3D = skeleton.get_node_or_null(part)
			if piece:
				# Their ears are no part of it. It goes behind or above them.
				outline.append_array(cut(piece,skeleton,level,high,Vector2(bone[0],bone[2]),bone[3]+.006 if part=="Face" else 1.0))
		outline = Geometry2D.convex_hull(outline)
		var far := PackedFloat32Array()
		for s in hat.sides:
			var way: float = s*TAU/hat.sides
			var aim := Vector2(sin(way),cos(way))
			var reach := 0.0
			for i in outline.size()-1:
				var hit = Geometry2D.segment_intersects_segment(Vector2.ZERO,aim,outline[i],outline[i+1])
				if hit!=null:
					reach = maxf(reach,hit.length())
			far.append(reach if reach>0.0 else bone[3]+ROOM)
		out.append(far)
	return out

# Where a level plane goes through something on the head, seen from above and from its middle.
static func cut(piece: MeshInstance3D,skeleton: Skeleton3D,level: Transform3D,high: float,middle: Vector2,wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var to := level*at_rest(piece,skeleton)
	for surface in piece.mesh.get_surface_count():
		var arrays := piece.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = to*pressed(piece,surface,arrays)
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		for i in index.size():
			var a := points[index[i]]
			var b := points[index[i+1 if i%3<2 else i-2]]
			if (a.y<high)!=(b.y<high):
				var on := a.lerp(b,(high-a.y)/(b.y-a.y))
				if absf(on.x-middle.x)<wide:
					out.append(Vector2(on.x,on.z)-middle)
	return out

# A hairstyle hangs a little askew from the head, to match the face (Face.fitted).
static func at_rest(piece: MeshInstance3D,skeleton: Skeleton3D) -> Transform3D:
	for i in piece.skin.get_bind_count():
		if piece.skin.get_bind_name(i)=="Head":
			return skeleton.get_bone_global_rest(skeleton.find_bone("Head"))*piece.skin.get_bind_pose(i)
	return Transform3D.IDENTITY

# Hair as it lies with its first shape on, if it is.
static func pressed(piece: MeshInstance3D,surface: int,arrays: Array) -> PackedVector3Array:
	var rest: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if not piece.mesh.has_meta("band"):
		return rest
	var place: PackedVector3Array = piece.mesh.surface_get_blend_shape_arrays(surface)[0][Mesh.ARRAY_VERTEX]
	if piece.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
		return place
	for i in rest.size():
		rest[i] += place[i]
	return rest

# Hair drawn in beneath a band, and as it was above and below. What lies on the skin already
# stays there: drawn in further it would be under it, and the scalp bare.
static func press(skeleton: Skeleton3D,bone: Array,hat: Dictionary,fit: Array):
	var hair: MeshInstance3D = skeleton.get_node_or_null("Hair")
	if hair==null or hair.mesh.get_blend_shape_count()==0 or hair.mesh.has_meta("band"):
		return
	var to := leaning(bone,hat,fit).affine_inverse()*at_rest(hair,skeleton)
	var middle: float = bone[1]+ROOM+fit[2]-(hat.rings[0][1]+hat.rings[-1][1])*.5
	var skin: PackedFloat32Array = girth(skeleton,bone,hat,fit,["Face"])[LEVELS/2]
	hair.mesh = reshaped(hair.mesh,func(p):
		var at: Vector3 = to*p
		var out := Vector2(at.x-bone[0],at.z-bone[2])
		var side := posmod(roundi(atan2(out.x,out.y)/TAU*skin.size()),skin.size())
		var off := absf(at.y-middle)
		# Right behind the band nobody sees the skin.
		return (1.0-smoothstep(.016,.026,off))*lerpf(1.0,smoothstep(.002,.007,out.length()-skin[side]),smoothstep(.011,.016,off)))
	hair.mesh.set_meta("band",true)
	hair.set_blend_shape_value(0,1.0)

# The hair goes under, down to the rim and no further. The shape a hood uses draws in the
# whole head of it, which leaves the nape ragged when there is no hood to hide it: this is
# the same shape with everything below the rim left alone.
static func draw_in(skeleton: Skeleton3D,rim: float):
	var hair: MeshInstance3D = skeleton.get_node_or_null("Hair")
	if hair:
		hair.mesh = under(hair.mesh,rim)
	Face.tuck(skeleton,true)
	Face.Beard.tuck(skeleton,false)
	# A Minou's ears come out through the crown. Lying flat they'd be under it all day.
	if skeleton.find_bone("EarL")>=0:
		var head: MeshInstance3D = skeleton.get_node_or_null("Face")
		if head and head.get_blend_shape_count()>0:
			head.set_blend_shape_value(0,0.0)

static func under(whole: ArrayMesh,rim: float) -> ArrayMesh:
	if whole.has_meta("rim") or whole.get_blend_shape_count()==0:
		return whole
	var key := [whole.resource_path if whole.resource_path else str(whole.get_instance_id()),snappedf(rim,.001)]
	var kept: WeakRef = _made.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var out := reshaped(whole,func(p): return smoothstep(rim-.042,rim-.006,p.y))
	out.set_meta("rim",rim)
	_made[key] = weakref(out)
	return out

# The same hair, drawn in by its first shape only as much as share says for each place.
static func reshaped(whole: ArrayMesh,share: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.blend_shape_mode = whole.blend_shape_mode
	for i in whole.get_blend_shape_count():
		out.add_blend_shape(whole.get_blend_shape_name(i))
	var absolute := whole.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for surface in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(surface)
		var shapes := whole.surface_get_blend_shape_arrays(surface)
		var rest: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var place: PackedVector3Array = shapes[0][Mesh.ARRAY_VERTEX]
		var face: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var turn: PackedVector3Array = shapes[0][Mesh.ARRAY_NORMAL]
		for i in rest.size():
			var much: float = share.call(rest[i])
			if much<1.0:
				place[i] = rest[i].lerp(place[i],much) if absolute else place[i]*much
				if turn.size()==face.size():
					turn[i] = face[i].lerp(turn[i],much).normalized() if absolute else turn[i]*much
		shapes[0][Mesh.ARRAY_VERTEX] = place
		if turn.size()==face.size():
			shapes[0][Mesh.ARRAY_NORMAL] = turn
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes,{},
			whole.surface_get_format(surface)&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
		out.surface_set_material(surface,whole.surface_get_material(surface))
	return out
