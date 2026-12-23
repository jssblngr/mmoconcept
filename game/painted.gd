# Painted travellers, modelled from the race paintings. Each has two looks: the
# outfit they were painted in, and the gear they wear, which is the same person
# in shirt sleeves with dyes, a cloak and a crown put on.
# Since 0.58 these are the bodies travellers have (wardrobe.gd BODIES), saved and
# shared. "cloaked" is the hooded traveller: who everyone is until they have
# chosen (voyage/voyage.gd), and what the host may give a game master.
# Human residents use the two human figures in their own colours (dyed).
# A figure and its two pictures load when it is chosen and are released after.
extends RefCounted

const Cloth = preload("res://drape_cloth.gd")
const Dye = preload("res://painted_dye.gdshader")
const Tailoring = preload("res://tailoring.gd")
const Looks = preload("res://looks.gd")
const FOLDER := "res://art/painted/"
const CLIPS := ["Idle","Walk","Run","Hit","Swing","Fall"]
# Metres tall, ground covered by a walk and a run cycle with the speeds between
# which one hands over to the other, and the size of the hand and what it holds.
# "head" is how much larger the head is drawn than it was modelled.
const CAST := {
	"human_m": {"title": "Human M", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00},
	"human_f": {"title": "Human F", "height": 1.76, "gait": [1.236, 2.821, 1.85, 4.6], "hand": 0.92},
	"elf_m": {"title": "Elf M", "height": 1.88, "gait": [1.318, 3.009, 1.85, 4.6], "hand": 1.00},
	"elf_f": {"title": "Elf F", "height": 1.84, "gait": [1.290, 2.945, 1.85, 4.6], "hand": 0.95},
	"dwarf_m": {"title": "Dwarf M", "height": 1.40, "gait": [0.744, 2.376, 1.85, 4.6], "hand": 1.08},
	"dwarf_f": {"title": "Dwarf F", "height": 1.37, "gait": [0.737, 2.355, 1.85, 4.6], "hand": 0.86},
	"halfling_m": {"title": "Halfling M", "height": 1.14, "gait": [0.596, 1.905, 1.5, 3.9], "hand": 0.78},
	"halfling_f": {"title": "Halfling F", "height": 1.10, "gait": [0.545, 1.742, 1.5, 3.9], "hand": 0.68},
	"zo_m": {"title": "Zo M", "height": 2.13, "gait": [1.345, 3.070, 1.85, 4.6], "hand": 1.30},
	"zo_f": {"title": "Zo F", "height": 2.09, "gait": [1.335, 3.046, 1.85, 4.6], "hand": 1.24},
	"thoom_m": {"title": "Thoom M", "height": 1.44, "gait": [0.674, 2.153, 1.85, 4.6], "hand": 1.00, "head": 0.90},
	"thoom_f": {"title": "Thoom F", "height": 1.52, "gait": [0.950, 2.776, 1.85, 4.6], "hand": 0.84, "head": 0.93},
	"fen_m": {"title": "Fen M", "height": 1.85, "gait": [1.206, 2.752, 1.85, 4.6], "hand": 1.00, "head": 1.18},
	"fen_f": {"title": "Fen F", "height": 1.80, "gait": [1.245, 2.842, 1.85, 4.6], "hand": 0.92, "head": 1.14},
	"cloaked": {"title": "Hooded Traveller", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00},
}
# How bright the painted shirt, trousers and boots are, so a dye keeps the folds.
# Whoever is listed here has gear to wear.
# No boots: the halflings and Thoom go barefoot.
const LIGHT := {
	"human_m": Vector3(.498,.234,.282),
	"human_f": Vector3(.515,.214,.282),
	"elf_m": Vector3(.288,.212,.273),
	"elf_f": Vector3(.242,.227,.286),
	"dwarf_m": Vector3(.415,.230,.285),
	"dwarf_f": Vector3(.255,.209,.266),
	"halfling_m": Vector3(.220,.230,0),
	"halfling_f": Vector3(.282,.225,0),
	"zo_m": Vector3(.439,.236,.263),
	"zo_f": Vector3(.407,.221,.272),
	"thoom_m": Vector3(.284,.263,0),
	"thoom_f": Vector3(.223,.195,0),
	"fen_m": Vector3(.240,.221,.274),
	"fen_f": Vector3(.294,.213,.245),
}
# The skin, scales or fur they were painted with, then their hair or crest. A
# chosen shade is laid on relative to these, so blushes, stripes and curls stay.
const OWN := {
	"human_m": [Vector3(.599,.403,.284), Vector3(.291,.222,.157)],
	"human_f": [Vector3(.567,.363,.243), Vector3(.237,.203,.170)],
	"elf_m": [Vector3(.624,.421,.302), Vector3(.532,.421,.339)],
	"elf_f": [Vector3(.685,.484,.386), Vector3(.578,.471,.402)],
	"dwarf_m": [Vector3(.706,.459,.343), Vector3(.514,.309,.188)],
	"dwarf_f": [Vector3(.643,.415,.298), Vector3(.369,.220,.152)],
	"halfling_m": [Vector3(.665,.429,.276), Vector3(.395,.243,.140)],
	"halfling_f": [Vector3(.623,.385,.248), Vector3(.296,.191,.124)],
	"zo_m": [Vector3(.542,.351,.224), Vector3(.239,.175,.125)],
	"zo_f": [Vector3(.584,.364,.227), Vector3(.244,.180,.143)],
	"thoom_m": [Vector3(.610,.541,.345), Vector3(0,0,0)],
	"thoom_f": [Vector3(.581,.526,.342), Vector3(.686,.406,.346)],
	"fen_m": [Vector3(.500,.314,.195), Vector3(0,0,0)],
	"fen_f": [Vector3(.568,.406,.259), Vector3(0,0,0)],
}
# Which cut each cloak has. Every body has its own fit of the three cuts.
const CLOAKS := {"fern": "short", "tide": "short", "ember": "long", "dusk": "tails"}
# The arm that carries each prop. Its clips replace only that arm.
const ARMS := {"Sword": "R", "Moonstone": "L"}
const LAYER := {"Sword": "_Sword", "Moonstone": "_Stone"}
const LIMB := ["Arm","Elbow","Roll","Hand","Thumb","Index","Middle","Ring","Little"]

const HOLDS := {"Sword": "Right", "Moonstone": "Left"}

# Where a stick goes through the closed fist, from the wrist.
static func grip(id: String) -> Vector3:
	return Vector3(-.001,-.082,0)*CAST[id].hand

# The painted clips close the right hand round a sword and cup the left under a
# moonstone. A torch in the left takes the right hand's fist, mirrored.
static func left_fist(figure: Node3D):
	var rig: Skeleton3D = figure.skeleton
	var clip: Animation = figure.player.get_animation("Idle"+LAYER.Sword)
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D:
			continue
		var bone := clip.track_get_path(track).get_concatenated_subnames()
		var part := bone.left(-1)
		if not bone.ends_with("R") or part.rstrip("0123456789") not in LIMB.slice(4):
			continue
		var other := rig.find_bone(part+"L")
		if other>=0:
			var q := clip.rotation_track_interpolate(track,0)
			rig.set_bone_pose_rotation(other,Quaternion(q.x,-q.y,-q.z,q.w))

static func stature(id: String) -> float:
	return CAST[id].height/1.8

static func tip(id: String) -> Vector3:
	return Vector3(-.001,-.082,-.812)*CAST[id].hand

# The forearm turns with the wrist a third at a time, as in the clips.
static func twist(skeleton: Skeleton3D, side: String):
	var hand := skeleton.find_bone("Hand"+side)
	var along := skeleton.get_bone_rest(hand).origin.normalized()
	var turn := skeleton.get_bone_pose_rotation(hand)
	var about := along*Vector3(turn.x,turn.y,turn.z).dot(along)
	var roll := Quaternion(about.x,about.y,about.z,turn.w)
	if roll.length_squared()<.0001:
		return
	roll = roll.normalized()
	if roll.w<0:
		roll = -roll
	for i in [1,2]:
		skeleton.set_bone_pose_rotation(skeleton.find_bone("Roll%d%s" % [i,side]),Quaternion.IDENTITY.slerp(roll,i/3.0))

static func figure(id: String, geared := false) -> Node3D:
	var path := FOLDER+id+("_gear" if geared else "")
	var model: Node3D = load(path+".glb").instantiate()
	var skin: Material
	if geared:
		skin = toned_paint(path)
		skin.set_shader_parameter("garments",load(path+"_dye.png"))
		skin.set_shader_parameter("light",LIGHT[id])
	else:
		skin = cloth_paint(path,.85,.3)
	var rig: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	rig.get_node("Outfit").set_surface_override_material(0,skin)
	# The clips only turn the head, so its size holds through all of them.
	rig.set_bone_pose_scale(rig.find_bone("Head"),Vector3.ONE*CAST[id].get("head",1.))
	return model

static func cloth_paint(path: String, rough: float, shine: float) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(path+"_color.jpg")
	skin.normal_enabled = true
	skin.normal_texture = load(path+"_relief.jpg")
	skin.roughness = rough
	skin.metallic_specular = shine
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

# Colour the shirt, trousers and boots. An empty slot keeps the painted cloth.
static func dye(model: Node3D, shirt: String, pants: String, boots: String, tuck := 0.0):
	var skin: ShaderMaterial = model.get_node("Traveler/Skeleton3D/Outfit").get_surface_override_material(0)
	for pair in [["shirt",shirt],["trousers",pants],["boots",boots]]:
		var worn: bool = Tailoring.DYES.has(pair[1])
		var c: Color = Tailoring.DYES[pair[1]] if worn else Color.BLACK
		skin.set_shader_parameter(pair[0],Color(c,1. if worn else 0.))
	skin.set_shader_parameter("tuck",tuck)

# Lay a chosen skin and hair on the figure. With neither, the painting is untouched.
static func tone(model: Node3D, id: String, geared: bool, skin_shade: String, hair_shade: String):
	var body: MeshInstance3D = model.get_node("Traveler/Skeleton3D/Outfit")
	var path := FOLDER+id+("_gear" if geared else "")
	var picked := Looks.shades(id,"Skin").has(skin_shade) or Looks.shades(id,"Hair").has(hair_shade)
	var paint: Material = body.get_surface_override_material(0)
	if not picked and not geared:
		if paint is ShaderMaterial:
			body.set_surface_override_material(0,cloth_paint(path,.85,.3))
		return
	if not paint is ShaderMaterial:
		paint = toned_paint(path)
		body.set_surface_override_material(0,paint)
	paint.set_shader_parameter("features",load(path+"_tone.png"))
	paint.set_shader_parameter("blush",.15 if id.begins_with("fen") else .5)
	for pair in [["skin",Looks.shades(id,"Skin").get(skin_shade,""),0],["hair",Looks.shades(id,"Hair").get(hair_shade,""),1]]:
		var c := Color(pair[1]) if pair[1] else Color.BLACK
		paint.set_shader_parameter(pair[0],Color(c,1. if pair[1] else 0.))
		var usual: Vector3 = OWN[id][pair[2]]
		paint.set_shader_parameter(pair[0]+"_usual",Color(usual.x,usual.y,usual.z))

static func toned_paint(path: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Dye
	paint.set_shader_parameter("paint",load(path+"_color.jpg"))
	paint.set_shader_parameter("relief",load(path+"_relief.jpg"))
	return paint

# A cloak hangs on the same live cloth as the painted capes. Its shoulders ride
# the sleeves and sway. A long back is a second piece that swings free.
static func cloak(id: String, item: String, rig: Skeleton3D) -> Array[Cloth]:
	var pieces: Array[Cloth] = []
	for part in ["cloak","fall"]:
		var path: String = FOLDER+id+"_"+part+"_"+CLOAKS[item]
		if not ResourceLoader.exists(path+".glb"):
			continue
		var source: Node3D = load(path+".glb").instantiate()
		var shape: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
		var cloth := Cloth.new(rig,shape.mesh,shape.skin,load(path+".json").data,part.capitalize())
		source.free()
		cloth.piece.name = part.capitalize()
		cloth.piece.set_surface_override_material(0,cloth_paint(FOLDER+"cloak_"+item,.92,.2))
		pieces.append(cloth)
	return pieces

static func crown(id: String, rig: Skeleton3D) -> Node3D:
	var source: Node3D = load(FOLDER+id+"_crown.glb").instantiate()
	var band := MeshInstance3D.new()
	band.mesh = source.find_children("*","MeshInstance3D",true,false)[0].mesh
	source.free()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("d9a441")
	gold.metallic = .55
	gold.roughness = .34
	band.set_surface_override_material(0,gold)
	var mount := BoneAttachment3D.new()
	mount.name = "Crown"
	rig.add_child(mount)
	mount.bone_name = "Head"
	band.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()
	mount.add_child(band)
	return mount

# The figure's own picture with a resident's wool, hair and skin (0.58). look is
# their row in traveler.gd RESIDENTS or their look in data/residents.json. One
# material per person, shared by the street and the conversation window.
const DYED := preload("res://art/painted_dyed.gdshader")
# How bright the cloak, hair and skin are as painted (tools/painted_masks.py), as
# the greys of a colour: the renderer then treats them as it does the picture.
const AS_PAINTED := {"human_m": Color(0.272,0.291,0.485), "human_f": Color(0.255,0.250,0.420)}
static var _dyed := {}

static func dyed(id: String,look: Array) -> ShaderMaterial:
	if not AS_PAINTED.has(id):
		return null
	var key := [id,look[0],look[1],look[2]]
	var kept: WeakRef = _dyed.get(key)
	if kept and kept.get_ref():
		return kept.get_ref()
	var m := ShaderMaterial.new()
	m.shader = DYED
	m.set_shader_parameter("picture",load(FOLDER+id+"_color.jpg"))
	m.set_shader_parameter("relief",load(FOLDER+id+"_relief.jpg"))
	m.set_shader_parameter("mask",load(FOLDER+id+"_mask.png"))
	m.set_shader_parameter("painted",AS_PAINTED[id])
	for i in 3:
		m.set_shader_parameter(["wool","hair","skin"][i],Color(look[i]))
	_dyed[key] = weakref(m)
	return m

# A raised hood is its own piece, hung on a cloth net and shown when it is up.
static func has_hood(id: String) -> bool:
	return ResourceLoader.exists(FOLDER+id+"_hood.glb")

static func hood(id: String, rig: Skeleton3D) -> Cloth:
	var path := FOLDER+id+"_hood"
	var source: Node3D = load(path+".glb").instantiate()
	var shape: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	var cloth := Cloth.new(rig,shape.mesh,shape.skin,load(path+"_net.json").data,"Hood")
	source.free()
	cloth.piece.name = "Hood"
	cloth.piece.set_surface_override_material(0,cloth_paint(path,.92,.2))
	return cloth

# A cape that is part of the painted figure, carried by the same live cloth.
static func has_cape(id: String) -> bool:
	return ResourceLoader.exists(FOLDER+id+"_cape_net.json")

static func cape(id: String, rig: Skeleton3D) -> Cloth:
	return Cloth.new(rig,null,null,load(FOLDER+id+"_cape_net.json").data,"Drape")

# A shoulder mantle over the cape, on a small net of its own.
static func has_mantle(id: String) -> bool:
	return ResourceLoader.exists(FOLDER+id+"_mantle_net.json")

static func mantle(id: String, rig: Skeleton3D) -> Cloth:
	return Cloth.new(rig,null,null,load(FOLDER+id+"_mantle_net.json").data,"Mantle")

# One clip with the sword arm and the stone arm laid over it. Weight 0 skips a layer.
static func layered(graph: AnimationNodeBlendTree, clip: String, skeleton: Skeleton3D) -> String:
	var below := clip
	for item in ARMS:
		var arm := AnimationNodeAnimation.new()
		arm.animation = clip+LAYER[item]
		graph.add_node(clip+item+"Arm",arm)
		var mix := AnimationNodeBlend2.new()
		mix.filter_enabled = true
		for i in skeleton.get_bone_count():
			var bone := skeleton.get_bone_name(i)
			if bone.ends_with(ARMS[item]) and bone.left(-1).rstrip("0123456789") in LIMB:
				mix.set_filter_path(NodePath("Traveler/Skeleton3D:"+bone),true)
		graph.add_node(clip+item,mix)
		graph.connect_node(clip+item,0,below)
		graph.connect_node(clip+item,1,clip+item+"Arm")
		below = clip+item
	return below
