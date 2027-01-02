# Hairstyles for the painted travellers and crowns for the Frosk women.
#
# Style 0 is the figure exactly as painted: nothing here is loaded for it. Every
# other style takes the bald figure (the painted one with a clean skull under its
# hair) and hangs one piece on its skeleton. Files load when a style is worn and
# are released with it. Made by tools/looks/hair*.py; see docs/art/looks/hair.
extends RefCounted

const Tone = preload("res://tone.gd")

const FOLDER := "res://art/painted/"
const PIECES := "res://art/painted/hair/"
const NO_CREST := 30             # The bald figure and nothing on it.
const MADDER := Color(.46,.090,.075)     # A headscarf nobody has dyed, as hair.gdshader has it.
const SCARF := 36                # Cloth: the hair colour chosen dyes that, and the hair stays its own.
const CRESTS := [31,32,33,34,35,67,68,69,70,71]     # Crowns, not hair: painted on a sheet of their own.

# Append only: the number is what is saved. bodies are offered it. faces are bodies
# that are not, but have a new face that comes with it.
const STYLES := {
	1: {"title": "Cropped", "length": "short", "bodies": ["human_m", "elf_m", "dwarf_m", "halfling_m", "zo_m", "zo_f"]},
	2: {"title": "Tousled", "length": "short", "bodies": ["dwarf_m", "halfling_m"], "faces": ["human_m"]},
	3: {"title": "Swept back", "length": "short", "bodies": ["human_m", "elf_m", "halfling_m"]},
	4: {"title": "Shaved sides", "length": "short", "bodies": ["human_m", "elf_m", "dwarf_m", "dwarf_f"]},
	5: {"title": "Bob", "length": "medium", "bodies": ["human_f", "elf_f", "dwarf_f", "halfling_f"]},
	6: {"title": "Loose waves", "length": "medium", "bodies": ["human_m", "human_f", "elf_m", "elf_f", "dwarf_m", "dwarf_f", "halfling_m", "halfling_f"]},
	7: {"title": "Long and loose", "length": "long", "bodies": ["human_m", "human_f", "elf_m", "elf_f", "dwarf_m", "dwarf_f", "zo_m", "zo_f"]},
	8: {"title": "Tied tail", "length": "long", "bodies": ["human_m", "elf_m", "dwarf_m", "dwarf_f", "halfling_m", "halfling_f", "zo_m", "zo_f"]},
	9: {"title": "Topknot", "length": "medium", "bodies": ["human_f", "elf_m", "elf_f", "dwarf_m"]},
	10: {"title": "Tight coils", "length": "medium", "bodies": ["human_m", "human_f", "elf_f", "dwarf_f", "halfling_m", "halfling_f", "zo_m", "zo_f"]},
	11: {"title": "Locs", "length": "long", "bodies": ["human_m", "human_f", "elf_m", "dwarf_m", "halfling_m", "zo_m", "zo_f"]},
	12: {"title": "Plait crown", "length": "long", "bodies": ["human_f", "elf_f", "dwarf_f", "halfling_f"]},
	13: {"title": "Two plaits", "length": "long", "bodies": ["elf_f", "dwarf_f", "halfling_f", "zo_f"]},
	14: {"title": "Cornrows", "length": "long", "bodies": ["human_m", "human_f", "halfling_m", "zo_m", "zo_f"]},
	15: {"title": "Low knot", "length": "long", "bodies": ["human_f", "elf_f", "halfling_f", "zo_f"]},
	16: {"title": "Half up", "length": "long", "bodies": ["elf_m", "elf_f"]},
	17: {"title": "Forge plaits", "length": "long", "bodies": ["dwarf_m", "dwarf_f"]},
	18: {"title": "Mop of curls", "length": "medium", "bodies": ["halfling_m", "halfling_f"]},
	19: {"title": "Kerchief", "length": "medium", "bodies": ["halfling_f"]},
	20: {"title": "Mountain plait", "length": "long", "bodies": ["zo_m", "zo_f"]},
	21: {"title": "Thinning", "length": "short", "bodies": ["human_m", "elf_m", "dwarf_m", "halfling_m"]},
	# From here on they are the women's.
	22: {"title": "Pixie", "length": "short", "bodies": ["human_f", "elf_f", "halfling_f"]},
	23: {"title": "Shorn side", "length": "medium", "bodies": ["human_f"]},
	24: {"title": "Shoulder plait", "length": "long", "bodies": ["human_f", "halfling_f", "zo_f"]},
	25: {"title": "Two knots", "length": "medium", "bodies": ["dwarf_f", "halfling_f"]},
	26: {"title": "Ringlets", "length": "medium", "bodies": ["halfling_f"]},
	27: {"title": "High cloud", "length": "medium", "bodies": ["elf_f", "dwarf_f", "zo_f"]},
	28: {"title": "To the waist", "length": "waist", "bodies": ["elf_f"]},
	29: {"title": "Fine plaits", "length": "long", "bodies": ["elf_f", "zo_f"]},
	36: {"title": "Headscarf", "length": "short", "bodies": ["human_f", "dwarf_f", "halfling_f", "zo_f"]},
	37: {"title": "Bound curls", "length": "medium", "bodies": ["human_f"]},
	38: {"title": "Corded tail", "length": "long", "bodies": ["elf_f"]},
	39: {"title": "Shield knot", "length": "medium", "bodies": ["dwarf_f"]},
	40: {"title": "Ear coils", "length": "medium", "bodies": ["dwarf_f"]},
	41: {"title": "Cairn", "length": "medium", "bodies": ["zo_f"]},
	# Five for each people, its men and its women.
	42: {"title": "Page cut", "length": "medium", "bodies": ["human_m", "human_f"]},
	43: {"title": "Half knot", "length": "medium", "bodies": ["human_m", "human_f"]},
	44: {"title": "Side parting", "length": "short", "bodies": ["human_m", "human_f"]},
	45: {"title": "Ridge plait", "length": "long", "bodies": ["human_m", "human_f"]},
	46: {"title": "Sea-blown", "length": "medium", "bodies": ["human_m", "human_f"]},
	47: {"title": "High tail", "length": "long", "bodies": ["elf_m", "elf_f"]},
	48: {"title": "Falling plait", "length": "long", "bodies": ["elf_m", "elf_f"]},
	49: {"title": "Heron knot", "length": "medium", "bodies": ["elf_m", "elf_f"]},
	50: {"title": "Temple cords", "length": "long", "bodies": ["elf_m", "elf_f"]},
	51: {"title": "Feathered", "length": "medium", "bodies": ["elf_m", "elf_f"]},
	52: {"title": "War plait", "length": "long", "bodies": ["dwarf_m", "dwarf_f"]},
	53: {"title": "Bristle", "length": "short", "bodies": ["dwarf_m", "dwarf_f"]},
	54: {"title": "Ringed tail", "length": "long", "bodies": ["dwarf_m", "dwarf_f"]},
	55: {"title": "Twin ridges", "length": "long", "bodies": ["dwarf_m", "dwarf_f"]},
	56: {"title": "Rivets", "length": "medium", "bodies": ["dwarf_m", "dwarf_f"]},
	57: {"title": "Heaped curls", "length": "short", "bodies": ["halfling_m", "halfling_f"]},
	58: {"title": "Long spirals", "length": "long", "bodies": ["halfling_m", "halfling_f"]},
	59: {"title": "Bramble tail", "length": "medium", "bodies": ["halfling_m", "halfling_f"]},
	60: {"title": "Stub plaits", "length": "medium", "bodies": ["halfling_m", "halfling_f"]},
	61: {"title": "Haystack", "length": "medium", "bodies": ["halfling_m", "halfling_f"]},
	62: {"title": "Standing tail", "length": "long", "bodies": ["zo_m", "zo_f"]},
	63: {"title": "Ram coils", "length": "medium", "bodies": ["zo_m", "zo_f"]},
	64: {"title": "Ring of stones", "length": "short", "bodies": ["zo_m", "zo_f"]},
	65: {"title": "Bound locs", "length": "long", "bodies": ["zo_m", "zo_f"]},
	66: {"title": "Rope twists", "length": "medium", "bodies": ["zo_m", "zo_f"]},
	30: {"title": "No crown", "length": "none", "bodies": ["thoom_f"]},
	31: {"title": "Pearls", "length": "short", "bodies": ["thoom_f"]},
	32: {"title": "Tall horns", "length": "medium", "bodies": ["thoom_f"]},
	33: {"title": "Brow fringe", "length": "short", "bodies": ["thoom_f"]},
	34: {"title": "Short horns", "length": "short", "bodies": ["thoom_f"]},
	35: {"title": "Curled horns", "length": "medium", "bodies": ["thoom_f"]},
	67: {"title": "Antlers", "length": "medium", "bodies": ["thoom_f"]},
	68: {"title": "Bulrushes", "length": "medium", "bodies": ["thoom_f"]},
	69: {"title": "Fronds", "length": "medium", "bodies": ["thoom_f"]},
	70: {"title": "Thorns", "length": "short", "bodies": ["thoom_f"]},
	71: {"title": "Water lilies", "length": "short", "bodies": ["thoom_f"]},
}

# Each figure's own hair colour, as its painting has it: what tint gives "as painted".
const NATURAL := {
	"human_m": Color("583f2d"), "human_f": Color("4a3a2e"), "elf_m": Color("a39a91"), "elf_f": Color("a8a09a"),
	"dwarf_m": Color("955832"), "dwarf_f": Color("6d402c"), "halfling_m": Color("774a2c"), "halfling_f": Color("5d402a"),
	"zo_m": Color("412f23"), "zo_f": Color("45362a"), "thoom_m": Color("a9564c"), "thoom_f": Color("a9564c"),
}

# Whether this style has any hair or crown to colour. 0 is the painted head, and
# the Thoom man came without a crest.
static func coloured(body: String, style: int) -> bool:
	return style!=NO_CREST and not (style==0 and body=="thoom_m")

# The styles a body can choose, in the order to offer them. 0 is always first.
static func styles(body: String) -> Array:
	var out := [0]
	for id in STYLES:
		if body in STYLES[id].bodies:
			out.append(id)
	return out

# What a style means on this body: itself, or 0 where nothing is made for it.
static func fitting(body: String, style: int) -> int:
	var made: Dictionary = STYLES.get(style,{})
	return style if body in made.get("bodies",[])+made.get("faces",[]) else 0

# The figure with its hair off. mesh and skin replace those of its Outfit. The
# mesh has two surfaces: the painted figure with its own pictures, and the scalp,
# the ears and any cloth made good, which have a picture between them, maps that say
# which is which, and no relief. The Thoom man has nothing to take off: for him this
# is empty and the figure stays as it is.
static func bald(body: String) -> Dictionary:
	if body=="thoom_m":
		return {}
	var source: Node3D = load(PIECES+body+"_bald.glb").instantiate()
	var outfit: MeshInstance3D = source.find_child("Outfit",true,false)
	var out := {"mesh": outfit.mesh, "skin": outfit.skin, "scalp": PIECES+body+"_scalp.jpg"}
	source.free()
	return out

# Everything at once, on a painted figure: the clean skull, its skin and the piece.
# rig is its Skeleton3D. paint is what the figure is coloured with, or null for the
# material it came with. Call it again whenever the style or a colour changes; 0
# gives back the painted head. Returns the piece, or null when there is none. Not
# for a new face (face.gd), which has a skull of its own and takes only piece().
static func wear(rig: Skeleton3D, body: String, style: int, color: Color, paint: Material = null) -> MeshInstance3D:
	style = fitting(body,style)
	if style==0:
		bare(rig)
		return null
	var outfit: MeshInstance3D = rig.get_node("Outfit")
	if not rig.has_meta("painted_head"):
		rig.set_meta("painted_head",{"mesh": outfit.mesh, "skin": outfit.skin, "own": outfit.get_surface_override_material(0)})
		var made := bald(body)
		if made:
			var tucks := range(outfit.get_blend_shape_count()).map(func(i): return outfit.get_blend_shape_value(i))
			outfit.mesh = made.mesh
			outfit.skin = made.skin
			for i in tucks.size():
				outfit.set_blend_shape_value(i,tucks[i])
	var own: Material = paint if paint else rig.get_meta("painted_head").own
	outfit.set_surface_override_material(0,own)
	if outfit.mesh.get_surface_count()>1:
		outfit.set_surface_override_material(1,scalp(own,PIECES+body+"_scalp.jpg"))
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair and hair.get_meta("cut",[])==[body,style]:
		give(hair,strands(style,color))
		return hair
	drop(rig)
	hair = piece(body,style,color)
	if hair:
		even(hair,false)
		give(hair,strands(style,color))
		hair.layers = outfit.layers
		rig.add_child(hair)
		tuck(rig,rig.get_meta("hooded",false))
	return hair

# The painted head again, just as it was, on a figure wear() has changed.
static func bare(rig: Skeleton3D):
	if not rig.has_meta("painted_head"):
		return
	drop(rig)
	var was: Dictionary = rig.get_meta("painted_head")
	var outfit: MeshInstance3D = rig.get_node("Outfit")
	var tucks := range(outfit.get_blend_shape_count()).map(func(i): return outfit.get_blend_shape_value(i))
	outfit.mesh = was.mesh
	outfit.skin = was.skin
	outfit.set_surface_override_material(0,was.own)
	for i in mini(tucks.size(),outfit.get_blend_shape_count()):
		outfit.set_blend_shape_value(i,tucks[i])
	rig.remove_meta("painted_head")

static func drop(rig: Skeleton3D):
	var old: MeshInstance3D = rig.get_node_or_null("Hair")
	if old:
		old.mesh = null
		rig.remove_child(old)
		old.free()

# What is shared by everybody who has the same, for as long as anybody does.
static var _shared := {}

static func kept(key: Array):
	var old: WeakRef = _shared.get(key)
	return old.get_ref() if old else null

static func keep(key: Array, what: Object):
	_shared[key] = weakref(what)
	return what

# The figure's own material, dyed or plain, with the scalp's picture in it.
static func scalp(own: Material, picture: String) -> Material:
	var key := ["scalp",own.get_instance_id(),picture]
	var had = kept(key)
	if had:
		return had
	var skin: Material = own.duplicate()
	if skin is StandardMaterial3D:
		skin.albedo_texture = load(picture)
		skin.normal_enabled = false
	elif skin is ShaderMaterial:
		skin.set_shader_parameter("picture",load(picture))
		skin.set_shader_parameter("relief",null)
		# Which of it is skin and which is cloth made good under a lifted plait, for
		# the residents' shader or the mirror's, and a Thoom's markings on the skull.
		for map in ["mask","look"]:
			if skin.get_shader_parameter(map)!=null:
				skin.set_shader_parameter(map,load(picture.replace(".jpg","_%s.png" % map)))
		var marks: Texture2D = skin.get_shader_parameter("pattern")
		if marks:
			var figure := picture.get_file().trim_suffix("_scalp.jpg")
			skin.set_shader_parameter("pattern",load(picture.replace(".jpg",marks.resource_path.get_file().trim_prefix(figure))))
	return keep(key,skin)

# The hair itself, ready to hang under the figure's Skeleton3D, on the skull of a new
# face, with a material that is nobody else's. Null for NO_CREST.
static func piece(body: String, style: int, color: Color) -> MeshInstance3D:
	if style==NO_CREST:
		return null
	var source: Node3D = load(PIECES+"%s_%d.glb"%[body,style]).instantiate()
	var found: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = found.mesh
	hair.skin = found.skin
	source.free()
	give(hair,strands(style,color))
	hair.set_meta("cut",[body,style])
	hair.skeleton = NodePath("..")
	even(hair,true)
	return hair

# Some painted heads are lopsided and every new face is even. Pieces for those bodies
# have a second shape for the even skull (hair_groom.py level()).
static func even(hair: MeshInstance3D, on: bool):
	var shape := hair.find_blend_shape_by_name("Even")
	if shape>=0:
		hair.set_blend_shape_value(shape,1.0 if on else 0.0)

# One material for hair of this colour, which everybody has a copy of (give). Never change it: ask for another.
static func strands(style: int, color: Color) -> Material:
	var sheet := "crest.png" if style in CRESTS else "locks.png"
	var key := [sheet,color]
	var had = kept(key)
	if had:
		return had
	var paint := ShaderMaterial.new()
	paint.shader = load(PIECES+("crest.gdshader" if style in CRESTS else "hair.gdshader"))
	paint.set_shader_parameter("sheet",load(PIECES+sheet))
	if style in CRESTS:
		paint.set_shader_parameter("painted",Vector3(.43,.43,.43))
	paint.set_shader_parameter("tint",Tone.ink(color))
	return keep(key,paint)

# Whatever swings has a copy of the shared paint to itself, to say how far. The renderer
# has room for about 250 values that belong to a thing and not to its paint, and a crowd
# with hair, beards and clothes ran out of them: then nobody could be made out any more
# (0.88.1, docs/technical-architecture.md). of is the shared one it was copied from.
static func give(piece: MeshInstance3D, paint: Material):
	if piece.has_meta("of") and piece.get_meta("of")==paint:
		return
	var own: ShaderMaterial = paint.duplicate()
	var was: ShaderMaterial = piece.get_surface_override_material(0)
	if was:
		for what in ["swing","dye"]:
			if was.get_shader_parameter(what)!=null:
				own.set_shader_parameter(what,was.get_shader_parameter(what))
	piece.set_meta("of",paint)
	piece.set_surface_override_material(0,own)

static func swing(piece: MeshInstance3D, off: Vector3):
	var paint: ShaderMaterial = piece.get_surface_override_material(0)
	if paint.get_shader_parameter("swing")!=off:
		paint.set_shader_parameter("swing",off)

# The colour of a headscarf. Null is the cloth's own.
static func dye(rig: Skeleton3D, cloth):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair:
		hair.get_surface_override_material(0).set_shader_parameter("dye",Tone.ink(cloth if cloth!=null else MADDER))

# Under a raised hood or a helm the hair draws in close and the length goes inside
# the collar, as the painted hair does.
static func tuck(rig: Skeleton3D, away: bool):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair:
		hair.set_blend_shape_value(0,1.0 if away else 0.0)
	drape(rig)

# By item: how much of the way a plait or a tail hangs down to where it would lie on a shirt (on_shirt()).
const STANDS_OFF := {"plate_chest":.6,"requited_chest":.6,"sun_tabard":.5}
# Those are plaited or tied: TIED in tools/looks/hair_shirt.py, and the ones that hang. They come down in
# front, under what stands off there. Loose hair lies down the back, further off the cloth, and goes all the way.
const TIED := [8,13,14,17,20,24,29,38,41,45,47,49,52,54,55,62,65]
const ON_A_CLOAK := .5
# A Dwarf man's loose hair, over so broad a back: all the way down it lies on his cloak, and only a little of it on a tabard.
# Half-way, as on everybody else, it was cut off by the roll of the hood, and under a tabard it was gone.
const LOOSE_ON := {"dwarf_m":{"cloak":1.0,"sun_tabard":.12}}

# Whether a style comes only part of the way down over what stands off the shoulders. Not on a Dwarf man: his plaits
# are laid far enough off his shirt for that (AWAY in tools/looks/hair_shirt.py), and half-way they went in under a tabard.
static func holds_off(body: String,style: int) -> bool:
	return style in TIED and body!="dwarf_m"

# Long hair was laid on the thick cloak each figure is painted in. In clothes it is laid on the shirt
# instead (tools/looks/hair_shirt.py): without that a plait stood out in the air where the painted
# cloak had been. Called for every change of hair, hood and clothes.
static func drape(rig: Skeleton3D):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	var shape := hair.find_blend_shape_by_name("Shirt") if hair else -1
	if shape>=0:
		hair.set_blend_shape_value(shape,0.0 if rig.get_meta("hooded",false) else on_shirt(rig))

# How much of the way down to a shirt a style hangs over a cloak, and over whatever else stands off further than a
# shirt does. Over anything that isn't here it goes all the way.
static func hangs(body: String,style: int) -> Dictionary:
	var over := {"cloak":ON_A_CLOAK}
	over.merge(STANDS_OFF if holds_off(body,style) else {} if style in TIED else LOOSE_ON.get(body,{}),true)
	return over

static func on_shirt(rig: Skeleton3D) -> float:
	var gear: Array = rig.get_meta("gear",[])
	if gear.is_empty():
		return 0.0
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	var cut: Array = hair.get_meta("cut",["",0]) if hair else ["",0]
	var over := hangs(cut[0],cut[1])
	var least: float = over.cloak if gear[3]!=0 else 1.0
	for piece in rig.get_children():
		if piece.has_meta("item"):
			least = minf(least,over.get(piece.get_meta("item"),1.0))
	return least

# How far each corner of a piece goes for that, from where it is on this skull: two lists, only
# of those that go anywhere or lie within reach of one of these points.
static func moves(hair: MeshInstance3D,near: Array,reach: float) -> Array:
	var shape := hair.find_blend_shape_by_name("Shirt")
	if shape<0:
		return [[],[]]
	var level := hair.find_blend_shape_by_name("Even")
	var at: PackedVector3Array = hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shapes := hair.mesh.surface_get_blend_shape_arrays(0)
	var whole: bool = hair.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var to: PackedVector3Array = shapes[shape][Mesh.ARRAY_VERTEX]
	var flat: PackedVector3Array = shapes[level][Mesh.ARRAY_VERTEX] if level>=0 and hair.get_blend_shape_value(level)>0.0 else PackedVector3Array()
	var box := AABB(near[0],Vector3.ZERO)
	for p in near:
		box = box.expand(p)
	box = box.grow(reach)
	var from := []
	var by := []
	for i in at.size():
		var p := at[i] if not flat else flat[i] if whole else at[i]+flat[i]
		if box.has_point(p):
			from.append(p)
			by.append(to[i]-at[i] if whole else to[i])
	return [from,by]

# Loose ends lag behind the head, once a frame after the clip is sampled. travel is
# the step taken in the world, as drape_cloth.gd has it. One spring for the whole
# head of hair: every strand feels as much of it as its freedom in the mesh.
const STIFF := 95.0
const DAMP := 9.0
const REACH := 0.055

static func move(rig: Skeleton3D, travel: Vector2, yaw: float, dt: float):
	var hair: MeshInstance3D = rig.get_node_or_null("Hair")
	if hair==null:
		return
	var was: Dictionary = hair.get_meta("motion",{})
	var at := rig.get_bone_global_pose(rig.find_bone("Head"))*Vector3(0,.05,.08)
	if was.is_empty() or dt<=0. or dt>.16 or travel.length()>dt*12. or hair.get_blend_shape_value(0)>.5:
		hair.set_meta("motion",{"at": at, "yaw": yaw, "speed": Vector3.ZERO, "off": Vector3.ZERO, "rate": Vector3.ZERO})
		sway(rig,Vector3.ZERO)
		return
	var turn := clampf(angle_difference(was.yaw,yaw)/dt,-7.,7.)
	var speed: Vector3 = Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt+(at-was.at)/dt+Vector3(at.z,0,-at.x)*turn
	speed = was.speed.lerp(speed,1.-exp(-dt*24.))
	var pull: Vector3 = (((speed-was.speed)/dt).limit_length(22.)*.55+speed*1.1)*Vector3(1,.35,1)
	var off: Vector3 = was.off
	var rate: Vector3 = was.rate
	var steps := ceili(dt*120.)
	for i in steps:
		rate += (-pull-off*STIFF-rate*DAMP)*(dt/steps)
		off = (off+rate*(dt/steps)).limit_length(REACH)
	# It may fly back, and barely forward into the face or down into the neck.
	off.z = maxf(off.z,-.012)
	hair.set_meta("motion",{"at": at, "yaw": yaw, "speed": speed, "off": off, "rate": rate})
	sway(rig,off)

# The hair, and whatever is tied into it.
static func sway(rig: Skeleton3D, off: Vector3):
	for name in ["Hair","Ornament"]:
		var piece: MeshInstance3D = rig.get_node_or_null(name)
		if piece:
			swing(piece,off)
