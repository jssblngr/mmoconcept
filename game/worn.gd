extends RefCounted

# Garments that are a piece of their own (docs/clothing.md): made once by tools/looks/wear.py,
# fitted to every body, and hung on the figure's own bones over the bare one (under.gd). An item
# has one when data/items.json gives it a cut, the name of its folder in art/worn. The four plain
# garments every people is painted in are not here: those are painted.gd dye().

const Face = preload("res://face.gd")
const Tailoring = preload("res://tailoring.gd")
const FOLDER := "res://art/worn/"
const DEEP := .09            # as in tools/looks/wear.py
# What lies over what, so that the one under it can draw in: trousers in boots, sleeves in gloves.
const OVER := {"Pants":"Boots","Shirt":"Gloves"}
const CROPPED := [1,4,14,21,22]  # Hair (hair.gd STYLES) too short to hold a pin. A cord does it there (tools/looks/wear_finds.py).
static var _about := {}
static var _cut := {}

static func items() -> Dictionary:
	return load("res://wardrobe.gd").ITEMS

# The folder of what somebody with this body wears for an item, or "".
static func cut(id: String,body: String) -> String:
	var folder: String = items().get(id,{}).get("cut","")
	return folder if folder and ResourceLoader.exists(FOLDER+folder+"/"+body+".glb") else ""

# Whether there is something on the head that hair and ears have to draw in under. A pin goes through the hair.
static func covers(worn: Dictionary) -> bool:
	return worn.has("Head") and not items().get(worn.Head,{}).get("band",false)

static func barred(id: String,body: String) -> bool:
	return load("res://wardrobe.gd").barred(id,body)!=""

static func about(folder: String) -> Dictionary:
	if not _about.has(folder):
		_about[folder] = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+folder+"/about.json"))
	return _about[folder]

# worn: slot to item id, only those that have a cut. gear: Painted.dye()'s, for what else is on.
static func wear(skeleton: Skeleton3D,body: String,worn: Dictionary,gear: Array):
	for child in skeleton.get_children():
		if child.has_meta("worn") and worn.get(child.get_meta("worn"),"")!=child.get_meta("item"):
			child.mesh = null
			skeleton.remove_child(child)
			child.free()
	for slot in worn:
		var folder := cut(worn[slot],body)
		var piece: MeshInstance3D = skeleton.get_node_or_null("Worn"+slot)
		if not piece:
			Face.hang(skeleton,FOLDER+folder+"/"+body,"Worn"+slot)
			piece = skeleton.get_node("Worn"+slot)
			piece.set_meta("worn",slot)
			piece.set_meta("item",worn[slot])
			piece.set_meta("whole",piece.mesh)
		var over: String = OVER.get(slot,"")
		var tucked: bool = over!="" and (worn.has(over) or over=="Boots" and gear[2]!="")
		var thick := false
		if slot=="Head" and not covers(worn):
			# The hair three of the men came with is cropped as well.
			var hair: Node = skeleton.get_node_or_null("Hair")
			tucked = hair.get_meta("style",0) not in CROPPED if hair else not skeleton.has_node("FaceHair")
		if slot=="Mantle":
			# A tabard is cut to clear a harness and the widest tunic, and draws in to whichever is there.
			thick = worn.has("Shirt") and about(cut(worn.Shirt,body)).get("thick",false)
			tucked = not thick
		piece.mesh = shown(folder+"/"+body,piece.get_meta("whole"),gear[3]>0,tucked,slot=="Pants" and gear[0]!="",slot=="Pants" and gear[2]!="" and not worn.has("Boots") and body not in load("res://under.gd").BAREFOOT)
		piece.material_override = paint(worn[slot],folder)
		var size: float = load("res://painted.gd").stature(body)
		piece.set_instance_shader_parameter(&"deep",DEEP*size*(-1.0 if gear[3]>1 else 1.0) if gear[3]>0 or thick else 0.0)
		piece.set_instance_shader_parameter(&"tuck",DEEP*size if tucked else 0.0)

# Without what a cloak, a boot or a painted tunic would hide for certain, and might come through.
static func shown(name: String,whole: ArrayMesh,cloaked: bool,tucked: bool,skirted: bool,booted := false) -> ArrayMesh:
	if not cloaked and not tucked and not skirted and not booted:
		return whole
	var key := [name,cloaked,tucked,skirted,booted]
	var was: WeakRef = _cut.get(key)
	if was and was.get_ref():
		return was.get_ref()
	var arrays := whole.surface_get_arrays(0)
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var marks: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var left := PackedInt32Array()
	for i in range(0,index.size(),3):
		var flag := flags[index[i]]
		if not (cloaked and flag.x>1.9 or tucked and flag.y>1.9 or skirted and marks[index[i]].g>.5 or booted and marks[index[i]].b>.5):
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	arrays[Mesh.ARRAY_INDEX] = left if left else PackedInt32Array([0,0,0])
	var out: ArrayMesh = load("res://under.gd").rebuilt(whole,arrays)
	_cut[key] = weakref(out)
	return out

# One material for everybody with the same thing in the same colour.
static func paint(id: String,folder: String) -> ShaderMaterial:
	var had := Face.kept([id,"worn"])
	if had:
		return had
	var m := ShaderMaterial.new()
	m.shader = load("res://art/painted_worn.gdshader")
	m.set_shader_parameter("picture",load(FOLDER+folder+"/color.jpg"))
	m.set_shader_parameter("relief",load(FOLDER+folder+"/relief.jpg"))
	m.set_shader_parameter("look",load(FOLDER+folder+"/look.png"))
	m.set_shader_parameter("usual",maxf(about(folder).light,.05))
	var item: Dictionary = items()[id]
	if item.has("dye"):
		m.set_shader_parameter("dye",Color(item.dye))
	Face._paints[[id,"worn"]] = weakref(m)
	return m

# Which triangles of the bare body a garment covers: a dot for each, at the middle of its place in
# the body's picture. They are not drawn, so they can't come through.
static func hides(id: String,body: String) -> Image:
	return load(FOLDER+cut(id,body)+"/"+body+"_hides.png")
