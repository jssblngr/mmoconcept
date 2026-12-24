# Beards for the new faces of the Human, Alder, Halfling, Knott and Dwarf men
# (face.gd). The painted faces keep what they were painted with.
#
# One file for each style and body. It fits a man with an even jaw, and holds a
# shape for each of that body's five faces, so that it sits on every one of them.
# Made by tools/looks/beard_*.py; see docs/art/looks/beards.
extends RefCounted

const PIECES := "res://art/painted/beards/"
const MEN := ["human_m","elf_m","halfling_m","zo_m","dwarf_m"]
const DWARVES := ["dwarf_m"]
const SHAVEN := 1
const STUBBLE := 2

# Append only: the number is what is saved. 0 is what a face comes with. under is
# how much shows in the skin beneath: on the lip, the chin, the jaw and the throat.
const STYLES := {
	1: {"title": "Clean-shaven", "bodies": MEN, "under": Color(0,0,0,0)},
	2: {"title": "Stubble", "bodies": MEN, "under": Color(.62,.62,.58,.40)},
	7: {"title": "Full", "bodies": MEN, "under": Color(.9,.9,.95,.8)},
	9: {"title": "Two plaits", "bodies": DWARVES, "under": Color(.9,.9,.95,.8)},
}

# What each face arrives with, 1 to 5. The other peoples come as their faces were made.
const COMES := {}

# The styles a body can choose, in the order to offer them. 0 is always first.
static func styles(body: String) -> Array:
	return [0]+STYLES.keys().filter(func(id): return body in STYLES[id].bodies)

# What is really on this face: the style chosen, or the one the face comes with.
static func worn(body: String,face: int,style: int) -> int:
	if face>0 and style in styles(body):
		return style if style>0 else COMES[body][face-1] if COMES.has(body) else 0
	return 0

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
static func piece(body: String,face: int,style: int,color: Color) -> MeshInstance3D:
	var source: Node3D = load(PIECES+"%s_%d.glb" % [body,style]).instantiate()
	var found: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var beard := MeshInstance3D.new()
	beard.name = "Beard"
	beard.mesh = found.mesh
	beard.skin = found.skin
	source.free()
	beard.skeleton = NodePath("..")
	beard.set_surface_override_material(0,strands(color))
	beard.set_blend_shape_value(beard.find_blend_shape_by_name("Face%d" % face),1.0)
	beard.set_meta("cut",[body,face,style])
	return beard

static var _shared := {}

# One material for everybody with a beard of this colour. Never change it: ask for another.
static func strands(color: Color) -> Material:
	var old: WeakRef = _shared.get(color)
	if old and old.get_ref():
		return old.get_ref()
	var paint := ShaderMaterial.new()
	paint.shader = load(PIECES+"beard.gdshader")
	paint.set_shader_parameter("sheet",load(PIECES+"beard.png"))
	paint.set_shader_parameter("tint",color)
	_shared[color] = weakref(paint)
	return paint

# Puts a beard on a new face or takes it off. It goes with the figure's other pieces.
static func wear(rig: Skeleton3D,body: String,face: int,style: int,color: Color):
	if not grown(style) or face==0:
		drop(rig)
		return
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard and beard.get_meta("cut")==[body,face,style]:
		beard.set_surface_override_material(0,strands(color))
		return
	drop(rig)
	beard = piece(body,face,style,color)
	beard.layers = rig.get_node("Outfit").layers
	rig.add_child(beard)
	tuck(rig,rig.get_meta("hooded",false))

static func tuck(rig: Skeleton3D,away: bool):
	var beard: MeshInstance3D = rig.get_node_or_null("Beard")
	if beard:
		beard.set_blend_shape_value(beard.find_blend_shape_by_name("HoodTuck"),1.0 if away else 0.0)
