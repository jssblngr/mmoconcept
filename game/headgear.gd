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
	# Their eyes are high, so theirs are the skulls lifted 3 cm: a hat sits up between the ears.
	"fen_m_1": [.004,1.826,-.047,.082,.108], "fen_m_2": [.005,1.827,-.044,.080,.104], "fen_m_3": [.004,1.825,-.043,.091,.102],
	"fen_m_4": [.005,1.825,-.043,.107,.105], "fen_m_5": [.005,1.824,-.051,.077,.116],
	"fen_m_6": [.005,1.824,-.043,.095,.103], "fen_m_7": [.005,1.829,-.047,.090,.110], "fen_m_8": [.004,1.829,-.044,.083,.105],
	"fen_f_1": [.006,1.773,-.006,.083,.103], "fen_f_2": [.006,1.775,-.001,.079,.095], "fen_f_3": [.005,1.776,-.005,.089,.102],
	"fen_f_4": [.006,1.771,.002,.098,.097], "fen_f_5": [.005,1.775,-.007,.077,.107],
	"fen_f_6": [.006,1.772,.004,.093,.095], "fen_f_7": [.006,1.773,-.005,.089,.105], "fen_f_8": [.005,1.772,-.005,.076,.107],
}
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
	"straw": {"rim": .072, "tilt": .12, "sides": 28, "rings": [
		[.0,-.034,"straw",null,1.05],[.45,-.032,"straw",null,1.05],[.80,-.020,"straw",null,1.0],[.97,.010,"straw",null,.98],[1.02,.050,"straw",null,.92],
		[1.05,.051,"cloth","band",1.0],[1.06,.076,"cloth","band",.9],[1.04,.078,"straw",null,.75],
		[1.30,.078,"straw",null,1.0],[1.72,.086,"straw",null,1.05],[2.08,.104,"straw",null,1.08],[2.10,.108,"straw",null,.8],[1.70,.092,"straw",null,.5],[1.0,.084,"straw",null,.36]]},
	"cap": {"rim": .080, "tilt": .12, "sides": 24, "rings": [
		[.0,-.030,"knit",null,1.05],[.34,-.028,"knit",null,1.05],[.70,-.012,"knit",null,1.0],[.92,.014,"knit",null,1.0],[1.0,.046,"knit",null,.92],
		[1.01,.048,"knit",null,.6],[1.10,.052,"knit",null,1.08],[1.13,.070,"knit",null,1.05],[1.09,.090,"knit",null,.95],[.97,.094,"knit",null,.6],[.86,.086,"knit",null,.35]]},
	"felt": {"rim": .070, "tilt": .12, "sides": 32, "droop": .030, "turned": .062, "rings": [
		[.0,.004,"cloth",null,1.08],[.36,.0,"cloth",null,1.05],[.66,.004,"cloth",null,1.0],[.86,.018,"cloth",null,.98],[.97,.040,"cloth",null,.92],[1.01,.060,"cloth",null,.84],
		[1.03,.064,"cloth","band",.9],[1.03,.071,"cloth","band",.8],[1.02,.073,"cloth",null,.70],
		[1.13,.076,"cloth",null,.92],[1.30,.078,"cloth",null,1.02],[1.48,.080,"cloth",null,1.12],[1.49,.085,"cloth",null,.85],[1.30,.086,"cloth",null,.62],[1.0,.083,"cloth",null,.42]]},
	# Worn over the hair, which stays as it is. Leather between two wires, as the
	# bristle circlet is.
	"circlet": {"rim": .092, "tilt": .10, "sides": 40, "over": true, "rings": [
		[.94,.082,"cloth","band",.6],[1.0,.082,"cloth","band",1.4],[1.005,.087,"cloth","band",1.3],[.985,.088,"cloth",null,1.0],[.99,.104,"cloth",null,1.05],[1.01,.105,"cloth","band",1.4],[1.005,.110,"cloth","band",1.3],[.94,.111,"cloth","band",.5]]},
}
# A Minou's brow is high and their ears are where the crown goes: a narrower brim, pushed
# further back, or it hides their eyes from above. A Halfling's hat is a size smaller. How
# wide the brim is, how much further back it sits, how much higher, and how much wider what
# is worn over the hair has to be, to go round a Halfling's ears.
const FIT := {"fen": [.56,.27,.004], "halfling": [.90,.07,.010,.016]}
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
	piece.mesh = made(bone,hat,colours,FIT.get(body.get_slice("_",0),[1.0,.0,.0]))
	seat.add_child(piece)
	piece.transform = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).affine_inverse()
	piece.layers = skeleton.get_node("Outfit").layers
	if not HATS[hat].get("over",false):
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

static func turned(bone: Array,hat: Dictionary,colours: Array,fit: Array) -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = hat.sides
	var rings: Array = hat.rings
	# The skull is pushed back with the hat, about the brow.
	var middle := Vector3(bone[0],bone[1]-.05,bone[2])
	var lean := Transform3D(Basis(Vector3.RIGHT,hat.tilt+fit[1]),middle)*Transform3D(Basis.IDENTITY,-middle)
	var around := Vector2(bone[3]+ROOM,bone[4]+ROOM)
	if hat.get("over",false) and fit.size()>3:
		around.x += fit[3]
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
			# An old felt has gone soft: it sags here and lifts there.
			# Its brim is turned up behind, and soft in front.
			var sag: float = -turned_up*brim*2.0*smoothstep(-.35,.95,cos(way))+droop*(brim*2.0*(.55+.45*sin(way*2.0+.8)+.35*sin(way*3.0-1.1))+(.22*sin(way*2.0-.6) if ring[0]>.3 and ring[0]<1.0 else 0.0))
			batch.set_color(Color(tint.r,tint.g,tint.b)*(ring[4]*.5))
			# Twice round the square and back, so that no seam shows. Towards the crown there is
			# less of it to go round, so it narrows in four gores, as a knitter takes in stitches.
			var u := .5+(absf(fposmod(s*4.0/sides,2.0)-1.0)-.5)*minf(ring[0],1.0)
			batch.set_uv((STUFF[ring[2]]+Vector2(.02+.96*u,.98-.96*down))*.5)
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
			var much := smoothstep(rim-.042,rim-.006,rest[i].y)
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
	out.set_meta("rim",rim)
	_made[key] = weakref(out)
	return out
