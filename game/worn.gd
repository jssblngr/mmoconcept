extends RefCounted

# Garments that are a piece of their own (docs/clothing.md): made once by tools/looks/wear.py,
# fitted to every body, and hung on the figure's own bones over the bare one (under.gd). An item
# has one when data/items.json gives it a cut, the name of its folder in art/worn. The plain
# trousers and boots every people is painted in are not here: those are painted.gd dye().

const Tone = preload("res://tone.gd")
const Face = preload("res://face.gd")
const Tailoring = preload("res://tailoring.gd")
const FOLDER := "res://art/worn/"
const DEEP := .09            # as in tools/looks/wear.py
# What lies over what, so that the one under it can draw in: trousers in boots, sleeves in gloves.
const OVER := {"Pants":"Boots","Shirt":"Gloves"}
const CROPPED := [1,4,14,21,22,44,52,53,57]  # Hair (hair.gd STYLES) too short to hold a pin. A cord does it there (tools/looks/wear_finds.py).
# How far each arm is held from the side so that the hand hangs outside what is worn, in degrees: left and right over
# trousers, and left and right over a skirt or a dress. The left one hangs further in, in every clip. Who isn't here has
# room enough. tools/looks/hands_aside.sh measures it, for a new garment on the hips or a new body.
const ASIDE := {"human_m": [4,2], "human_f": [4,2,6,4], "elf_m": [3,1], "elf_f": [3,1,5,3], "dwarf_m": [4,0], "dwarf_f": [2,0,4,1],
	"halfling_m": [4,1], "halfling_f": [3,3,7,6], "zo_f": [0,0,1,1], "thoom_f": [7,4,9,5], "fen_m": [2,0], "fen_f": [1,0,2,0]}
static var _low := {}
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

# A dress is worn where a shirt is, and goes down to the ankles: nothing on the legs is seen with it.
static func long(id: String,body: String) -> bool:
	var folder := cut(id,body)
	return folder!="" and about(folder).get("dress",false)

# Whether what is worn on the chest is too thick for a tabard to draw in on.
static func harnessed(worn: Dictionary,body: String) -> bool:
	return worn.has("Shirt") and about(cut(worn.Shirt,body)).get("thick",false)

static func barred(id: String,body: String) -> bool:
	return load("res://wardrobe.gd").barred(id,body)!=""

static func about(folder: String) -> Dictionary:
	if not _about.has(folder):
		_about[folder] = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+folder+"/about.json"))
	return _about[folder]

# worn: slot to item id, only those that have a cut. gear: Painted.dye()'s, for what else is on.
static func wear(skeleton: Skeleton3D,body: String,worn: Dictionary,gear: Array):
	skeleton.set_meta("aside",aside(body,worn))  # traveler.gd let_hands_hang()
	var files := {}
	for slot in worn:
		files[slot] = cut(worn[slot],body)+"/"+body+("_tucked" if slot=="Shirt" and tucks(body,worn) else "")
	for child in skeleton.get_children():
		if child.has_meta("worn") and (worn.get(child.get_meta("worn"),"")!=child.get_meta("item") or files[child.get_meta("worn")]!=child.get_meta("file")):
			child.mesh = null
			skeleton.remove_child(child)
			child.free()
	for slot in worn:
		var folder := cut(worn[slot],body)
		var piece: MeshInstance3D = skeleton.get_node_or_null("Worn"+slot)
		if not piece:
			Face.hang(skeleton,FOLDER+files[slot],"Worn"+slot)
			piece = skeleton.get_node("Worn"+slot)
			piece.set_meta("worn",slot)
			piece.set_meta("item",worn[slot])
			piece.set_meta("file",files[slot])
			piece.set_meta("whole",piece.mesh)
		var over: String = OVER.get(slot,"")
		# A skirt goes into no boot, but it is drawn in under whatever hangs over it, as far down as that goes.
		var hem: float = hem(folder,body,worn,gear) if slot=="Pants" and about(folder).has("tops") else 0.0
		if about(folder).has("tops"):
			over = ""
		# Whatever is wound round the shins goes over trousers, and takes the place of so much of them.
		var winds := []
		if slot=="Pants" and over!="" and worn.has("Boots"):
			winds = about(cut(worn.Boots,body)).get("winds",{}).get(body,[])
			over = "" if winds else over
		var tucked: bool = over!="" and (worn.has(over) or over=="Boots" and gear[2]!="")
		var thick := false
		var yoke := false
		if slot=="Head" and not covers(worn):
			# The hair three of the men came with is cropped as well.
			var hair: Node = skeleton.get_node_or_null("Hair")
			tucked = hair.get_meta("style",0) not in CROPPED if hair else not skeleton.has_node("FaceHair")
		if slot=="Mantle":
			# A tabard is cut to clear a harness and the widest tunic, and draws in to whichever is there.
			thick = harnessed(worn,body)
			tucked = not thick
			# A shirt that hangs wide may still lie close on the shoulders, and so do the straps then.
			yoke = thick and about(cut(worn.Shirt,body)).get("yoke",false)
		if slot=="Boots" and low(body,worn)>0.0:
			# Boots and wraps under a long skirt or a dress come through it at a run, so only what stands out below it is drawn. Her shins are left out as well.
			var ends := low(body,worn)+(.17 if body=="thoom_f" else 0.0)  # Her feet come out in front of it, and would float.
			hem = ends if ends+.04<piece.get_meta("whole").get_aabb().end.y else 0.0
		piece.mesh = shown(files[slot],piece.get_meta("whole"),gear[3]>0,tucked,slot=="Pants" and gear[0]!="",over!="" and slot=="Pants" and gear[2]!="" and not worn.has("Boots") and body not in load("res://under.gd").BAREFOOT,hem,winds,yoke)
		var size: float = load("res://painted.gd").stature(body)*about(folder).get("deep",1.0)
		piece.material_override = paint(worn[slot],folder,DEEP*size*(-1.0 if gear[3]>1 else 1.0) if gear[3]>0 or thick else 0.0,
			DEEP*size if tucked or hem>0.0 else 0.0)

# Whether the shirt goes inside the band of a skirt. It has another shape for that, without its belt and what hangs below it
# (tools/looks/wear_laced.py tucked_in), and hides as much of the body: what it no longer covers, the skirt does.
static func tucks(body: String,worn: Dictionary) -> bool:
	return worn.has("Shirt") and worn.has("Pants") and about(cut(worn.Pants,body)).has("tops") and body in about(cut(worn.Shirt,body)).get("tucked",[])

static func aside(body: String,worn: Dictionary) -> Array:
	if not ASIDE.has(body) or not worn.has("Shirt"):
		return [0,0]
	return ASIDE[body].slice(2) if low(body,worn)>0.0 else ASIDE[body].slice(0,2)

# How low a skirt or a dress hangs at rest, or 0 without one. under.gd asks as well, for the boots painted on the figure.
static func low(body: String,worn: Dictionary) -> float:
	var slot := "Shirt" if long(worn.get("Shirt",""),body) else "Pants"
	if not worn.has(slot) or slot=="Pants" and not about(cut(worn.Pants,body)).has("tops"):
		return 0.0
	var path: String = FOLDER+cut(worn[slot],body)+"/"+body
	if not _low.has(path):
		var source: Node3D = load(path+".glb").instantiate()
		_low[path] = source.find_children("*","MeshInstance3D",true,false)[0].mesh.get_aabb().position.y
		source.free()
	return _low[path]

# How high what hangs over a skirt ends, at rest, or 0 for bare skin. A skirt's about.json has that for every
# shirt there was when it was made, and for the painted tunics.
static func hem(folder: String,body: String,worn: Dictionary,gear: Array) -> float:
	if tucks(body,worn):
		return 0.0
	var tops: Dictionary = about(folder).tops
	if worn.has("Shirt"):
		return tops.get(cut(worn.Shirt,body),tops.painted)[body]
	return tops.painted[body] if gear[0]!="" else 0.0

# Without what a cloak, a boot or a painted tunic would hide for certain, and might come through.
static func shown(name: String,whole: ArrayMesh,cloaked: bool,tucked: bool,skirted: bool,booted := false,hem := 0.0,winds := [],yoke := false) -> ArrayMesh:
	if not cloaked and not tucked and not skirted and not booted and hem<=0.0 and not winds and not yoke:
		return whole
	var key := [name,cloaked,tucked,skirted,booted,hem,winds,yoke]
	var was: WeakRef = _cut.get(key)
	if was and was.get_ref():
		return load("res://under.gd").lately(was.get_ref())
	var arrays := whole.surface_get_arrays(0)
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var marks: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var left := PackedInt32Array()
	# A shirt's tails are higher at the sides, a painted tunic is as long all round.
	var gone := hem+(.02 if skirted else .085)*whole.get_aabb().end.y
	if winds:
		# Cut clean along the band's edges. What would end right behind its lower one is all in it.
		var low: float = -1.0 if winds[0]-whole.get_aabb().position.y<.035*whole.get_aabb().end.y else winds[0]
		for i in range(0,index.size(),3):
			var y := [at[index[i]].y,at[index[i+1]].y,at[index[i+2]].y]
			if y.min()>low and y.max()<winds[1]:
				index[i+1] = index[i]
				index[i+2] = index[i]
		for i in at.size():
			if at[i].y>low and at[i].y<winds[1]:
				at[i].y = winds[1] if low<0.0 or at[i].y>(low+winds[1])*.5 else low
		arrays[Mesh.ARRAY_VERTEX] = at
	if yoke:
		# A tabard as over a harness, and its straps as over the thinnest shirt but for a centimetre.
		var top := whole.get_aabb().end.y
		for i in flags.size():
			flags[i].x = lerpf(flags[i].x,maxf(flags[i].x,flags[i].y-.11),smoothstep(.905*top,.945*top,at[i].y))
		arrays[Mesh.ARRAY_TEX_UV2] = flags
	if hem>0.0:
		# Slim down to the hem over it, and out to its own width in the next two hands' breadths. If it ends
		# hardly lower than that, it is under there altogether.
		var box := whole.get_aabb()
		var ease := .16*box.end.y
		if hem-box.position.y>ease*.6:
			for i in flags.size():
				flags[i].y *= smoothstep(hem-ease,hem-.01*box.end.y,at[i].y)
		arrays[Mesh.ARRAY_TEX_UV2] = flags
	for i in range(0,index.size(),3):
		var flag := flags[index[i]]
		if hem>0.0 and minf(at[index[i]].y,minf(at[index[i+1]].y,at[index[i+2]].y))>gone:
			continue
		if winds and index[i]==index[i+1]:
			continue
		if not (cloaked and flag.x>1.9 or tucked and flag.y>1.9 or skirted and marks[index[i]].g>.5 or booted and marks[index[i]].b>.5):
			left.append(index[i])
			left.append(index[i+1])
			left.append(index[i+2])
	arrays[Mesh.ARRAY_INDEX] = left if left else PackedInt32Array([0,0,0])
	var out: ArrayMesh = load("res://under.gd").rebuilt(whole,arrays)
	_cut[key] = weakref(out)
	return load("res://under.gd").lately(out)

# One material for everybody with the same thing in the same colour.
# deep and tuck are the shader's: how far it draws in under what is over it. Everybody who has
# the same garment on in the same way has the same paint.
static func paint(id: String,folder: String,deep := 0.0,tuck := 0.0) -> ShaderMaterial:
	var plain := cloth(id,folder)
	if deep==0.0 and tuck==0.0:
		return plain
	var key := [id,"worn",deep,tuck]
	var had := Face.kept(key)
	if had:
		return had
	var m: ShaderMaterial = plain.duplicate()
	m.set_shader_parameter("deep",deep)
	m.set_shader_parameter("tuck",tuck)
	Face._paints[key] = weakref(m)
	return m

static func cloth(id: String,folder: String) -> ShaderMaterial:
	var had := Face.kept([id,"worn"])
	if had:
		return load("res://under.gd").lately(had)
	var m := ShaderMaterial.new()
	m.shader = load("res://art/painted_worn.gdshader")
	m.set_shader_parameter("picture",load(FOLDER+folder+"/color.jpg"))
	m.set_shader_parameter("relief",load(FOLDER+folder+"/relief.jpg"))
	m.set_shader_parameter("look",load(FOLDER+folder+"/look.png"))
	m.set_shader_parameter("usual",maxf(about(folder).light,.05))
	var item: Dictionary = items()[id]
	if item.has("dye"):
		m.set_shader_parameter("dye",Tone.ink4(Color(item.dye)))
	Face._paints[[id,"worn"]] = weakref(m)
	return load("res://under.gd").lately(m)

# Which triangles of the bare body a garment covers: a dot for each, at the middle of its place in
# the body's picture. They are not drawn, so they can't come through.
static func hides(id: String,body: String) -> Image:
	return load(FOLDER+cut(id,body)+"/"+body+"_hides.png")
