# Beards for the new faces of the Human, Alder, Halfling, Knott and Dwarf men
# (face.gd). The painted faces keep what they were painted with.
#
# One file for each style and body. It fits a man with an even jaw, and holds a
# shape for each of that body's five faces, so that it sits on every one of them.
# Made by tools/looks/beard_*.py; see docs/art/looks/beards.
extends RefCounted

const Tone = preload("res://tone.gd")
const Hair = preload("res://hair.gd")
const PIECES := "res://art/painted/beards/"
const MEN := ["human_m","elf_m","halfling_m","zo_m","dwarf_m"]
const DWARVES := ["dwarf_m"]
const SHAVEN := 1
const STUBBLE := 2

# Append only: the number is what is saved, and they are offered in the order they stand
# here. 0 is what a face comes with. under is
# how much shows in the skin beneath: on the lip, the chin, the jaw and the throat.
const STYLES := {
	1: {"title": "Clean-shaven", "bodies": MEN, "under": Color(0,0,0,0)},
	2: {"title": "Stubble", "bodies": MEN, "under": Color(.85,.85,.80,.55)},
	3: {"title": "Moustache", "bodies": MEN, "under": Color(.9,0,0,0)},
	4: {"title": "Goatee", "bodies": MEN, "under": Color(.9,.9,0,0)},
	5: {"title": "Side whiskers", "bodies": MEN, "under": Color(0,0,.95,.3)},
	6: {"title": "Trimmed", "bodies": MEN, "under": Color(.95,.95,.95,.85)},
	7: {"title": "Full", "bodies": MEN, "under": Color(.9,.9,.95,.8)},
	8: {"title": "Long", "bodies": MEN, "under": Color(.9,.9,.95,.8)},
	15: {"title": "Tight curls", "bodies": MEN, "under": Color(.95,.95,.95,.85)},
	9: {"title": "Two plaits", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
	10: {"title": "Great plait", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
	11: {"title": "Forked", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
	12: {"title": "To the belt", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
	13: {"title": "Ring-bound", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
	14: {"title": "Door knocker", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
}

# What each face arrives with, from 1. The other peoples come as their faces were made.
const COMES := {"dwarf_m": [9,14,12,13,11,8,5,15]}

# The styles a body can choose, in the order to offer them. 0 is always first.
static func styles(body: String) -> Array:
	return [0]+STYLES.keys().filter(func(id): return body in STYLES[id].bodies)

# What is really on this face: the style chosen, or the one the face comes with.
static func worn(body: String,face: int,style: int) -> int:
	if face>0 and style in styles(body):
		return style if style>0 else COMES[body][face-1] if COMES.has(body) else 0
	return 0

# Coils and locs lie deep in their own shadow, and loose hair in some. A beard of the same
# colour beside them has to be as dark, by the hairstyle's number (hair.gd). Measured from pictures.
const DEPTH := {0: 0.0, 6: .62, 7: .60, 10: 1.0, 11: .98, 16: .35, 20: .62, 21: 0.0}

static func depth(hairstyle: int) -> float:
	return DEPTH.get(hairstyle,.18)

static func drop(rig: Skeleton3D):
	var old: MeshInstance3D = rig.get_node_or_null("Beard")
	if old:
		old.mesh = null
		rig.remove_child(old)
		old.free()

# Whether there is a beard to hang, and not only skin to shade.
static func grown(style: int) -> bool:
	return style>STUBBLE and STYLES.has(style)

# The beard on this face, in this colour, ready to hang under the figure's Skeleton3D.
static func piece(body: String,face: int,style: int,color: Color,deep := 0.0) -> MeshInstance3D:
	var source: Node3D = load(PIECES+"%s_%d.glb" % [body,style]).instantiate()
	var found: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var beard := MeshInstance3D.new()
	beard.name = "Beard"
	beard.mesh = found.mesh
	beard.skin = found.skin
	source.free()
	beard.skeleton = NodePath("..")
	Hair.give(beard,strands(color,deep))
	beard.set_blend_shape_value(beard.find_blend_shape_by_name("Face%d" % face),1.0)
	beard.set_meta("cut",[body,face,style])
	return beard

static var _shared := {}

# One material for beards of this colour, which everybody has a copy of (hair.gd give). Never change it: ask for another.
static func strands(color: Color,deep := 0.0) -> Material:
	var old: WeakRef = _shared.get([color,deep])
	if old and old.get_ref():
		return old.get_ref()
	var paint := ShaderMaterial.new()
	paint.shader = load(PIECES+"beard.gdshader")
	paint.set_shader_parameter("sheet",load(PIECES+"beard.png"))
	paint.set_shader_parameter("tint",Tone.ink(color))
	paint.set_shader_parameter("hollow",deep)
	_shared[[color,deep]] = weakref(paint)
	return paint

# Puts a beard on a new face or takes it off. It goes with the figure's other pieces.
static func wear(rig: Skeleton3D,body: String,face: int,style: int,color: Color,deep := 0.0):
	if not grown(style) or face==0:
		drop(rig)
		return
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard and beard.get_meta("cut")==[body,face,style]:
		Hair.give(beard,strands(color,deep))
		return
	drop(rig)
	beard = piece(body,face,style,color,deep)
	beard.layers = rig.get_node("Outfit").layers
	load("res://face.gd").seat(rig,beard)
	rig.add_child(beard)
	tuck(rig,rig.get_meta("hooded",false))
	lie(rig)

# Under a raised hood its sides draw in, so that the cloth can close over them.
static func tuck(rig: Skeleton3D,away: bool):
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard:
		beard.set_blend_shape_value(beard.find_blend_shape_by_name("HoodTuck"),1.0 if away else 0.0)

# A long beard lags behind the head, once a frame after the clip is sampled, as hair does
# (hair.gd move()). It swings to the sides and lifts off the chest, and never goes into it.
const STIFF := 120.0
const DAMP := 11.0
const REACH := 0.045

# How far a bent head pulls a beard into the chest, and so how far it has to come forward:
# a shape made for a head bent by NOD (beard_groom.py nodded()).
const NOD := 0.42

# How far the head is bent over the chest, 1 being as far as NOD.
static func bent(rig: Skeleton3D) -> float:
	var turned := func(name: String) -> Basis:
		var bone := rig.find_bone(name)
		return rig.get_bone_global_pose(bone).basis.orthonormalized()*rig.get_bone_global_rest(bone).basis.orthonormalized().inverse()
	return clampf(-(turned.call("Chest").inverse()*turned.call("Head")).get_euler().x/NOD,0.0,1.2)

static func nod(rig: Skeleton3D,beard: MeshInstance3D):
	var shape := beard.find_blend_shape_by_name(String(beard.get_meta("over",""))+"Nod")
	if shape<0:          # Nothing they wear comes near it.
		shape = beard.find_blend_shape_by_name("Nod")
	if shape>=0:
		beard.set_blend_shape_value(shape,bent(rig))

# What a beard lies on, by what comes furthest out of all they have on: these, "TabardIn" for a tabard drawn in on a
# thin shirt (worn.gd), "Cloak" for any cloak, else "Shirt". Each was laid on the chest of the painted
# figure, cloak and all. In clothes the head stands further back over the chest, and a tabard or a breastplate comes
# further out, so a long beard went in under the chin and came out again below. tools/looks/beard_lie.py brought
# it forward on each of these, standing and with the head bent: two shapes, by these names, where there is need.
const KINDS := {"mail_chest":"Mail","plate_chest":"Plate","requited_chest":"Plate"}

static func over(rig: Skeleton3D,body: String) -> String:
	var gear: Array = rig.get_meta("gear",[])          # painted.gd dye(): the last is what cloak there is
	if gear.is_empty():
		return ""
	if gear[3]>0:
		return "Cloak"
	var worn: Dictionary = rig.get_meta("worn",{})
	if worn.has("Mantle"):
		return "Tabard" if load("res://worn.gd").harnessed(worn,body) else "TabardIn"
	if worn.has("Shirt"):
		return KINDS.get(worn.Shirt,"Shirt")
	return "Skin"      # Only the Dwarf man has a shape for a bare chest: his lies so much further in than what he was painted in.

# Called for every change of beard and clothes.
static func lie(rig: Skeleton3D):
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard==null:
		return
	beard.set_meta("over",over(rig,beard.get_meta("cut")[0]))
	for i in beard.get_blend_shape_count():
		var shape := String(beard.mesh.get_blend_shape_name(i))
		if shape.trim_suffix("Nod") in ["","Skin","Shirt","Mail","Plate","Tabard","TabardIn","Cloak"]:
			beard.set_blend_shape_value(i,1.0 if shape==beard.get_meta("over") else 0.0)
	nod(rig,beard)

static func move(rig: Skeleton3D,travel: Vector2,yaw: float,dt: float):
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard==null:
		return
	nod(rig,beard)
	var was: Dictionary = beard.get_meta("motion",{})
	var at := rig.get_bone_global_pose(rig.find_bone("Head"))*Vector3(0,-.05,-.08)
	if was.is_empty() or dt<=0. or dt>.16 or travel.length()>dt*12.:
		beard.set_meta("motion",{"at": at,"yaw": yaw,"speed": Vector3.ZERO,"off": Vector3.ZERO,"rate": Vector3.ZERO})
		Hair.swing(beard,Vector3.ZERO)
		return
	var turn := clampf(angle_difference(was.yaw,yaw)/dt,-7.,7.)
	var speed: Vector3 = Vector3(travel.x,0,-travel.y).rotated(Vector3.UP,-yaw)/dt+(at-was.at)/dt+Vector3(at.z,0,-at.x)*turn
	speed = was.speed.lerp(speed,1.-exp(-dt*24.))
	var pull: Vector3 = (((speed-was.speed)/dt).limit_length(22.)*.55+speed*.9)*Vector3(1,.35,1)
	var off: Vector3 = was.off
	var rate: Vector3 = was.rate
	var steps := ceili(dt*120.)
	for i in steps:
		rate += (-pull-off*STIFF-rate*DAMP)*(dt/steps)
		off = (off+rate*(dt/steps)).limit_length(REACH)
	off.z = minf(off.z,.002)
	beard.set_meta("motion",{"at": at,"yaw": yaw,"speed": speed,"off": off,"rate": rate})
	Hair.swing(beard,off)
