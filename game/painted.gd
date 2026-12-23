# Painted travellers: one fixed outfit each, modelled from the race paintings.
# They are previews for solo play and the Character Studio. Nothing here is a
# saved or shared body, so accounts, saves and the protocol do not know them.
# A figure and its two pictures load when it is chosen and are released after.
extends RefCounted

const Cloth = preload("res://drape_cloth.gd")
const FOLDER := "res://art/painted/"
const CLIPS := ["Idle","Walk","Run","Hit","Swing","Fall"]
# Metres tall, ground covered by a walk and a run cycle with the speeds between
# which one hands over to the other, and the size of the hand and what it holds.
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
	"thoom_m": {"title": "Thoom M", "height": 1.44, "gait": [0.674, 2.153, 1.85, 4.6], "hand": 1.00},
	"thoom_f": {"title": "Thoom F", "height": 1.52, "gait": [0.950, 2.776, 1.85, 4.6], "hand": 0.84},
	"fen_m": {"title": "Fen M", "height": 1.85, "gait": [1.206, 2.752, 1.85, 4.6], "hand": 1.00},
	"fen_f": {"title": "Fen F", "height": 1.80, "gait": [1.245, 2.842, 1.85, 4.6], "hand": 0.92},
}
# The arm that carries each prop. Its clips replace only that arm.
const ARMS := {"Sword": "R", "Moonstone": "L"}
const LAYER := {"Sword": "_Sword", "Moonstone": "_Stone"}
const LIMB := ["Arm","Elbow","Roll","Hand","Thumb","Index","Middle","Ring","Little"]
const DIGITS := ["Thumb","Index","Middle","Ring","Little"]

static func stature(id: String) -> float:
	return CAST[id].height/1.8

static func tip(id: String) -> Vector3:
	return Vector3(-.001,-.082,-.812)*CAST[id].hand

# Where the sword's handle, or a torch, runs through the right fist.
static func grip(id: String) -> Vector3:
	return Vector3(-.001,-.082,0)*CAST[id].hand

# The left hand closed as the right one closes on the sword, for a torch. The
# clips hold no left fist, so the right one is mirrored.
static func left_fist(player: AnimationPlayer, skeleton: Skeleton3D) -> Dictionary:
	var out := {}
	var clip := player.get_animation("Idle_Sword")
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(clip.track_get_path(track).get_concatenated_subnames())
		if bone.ends_with("R") and bone.left(-1).rstrip("0123456789") in DIGITS:
			var q := clip.rotation_track_interpolate(track,0.0)
			out[skeleton.find_bone(bone.left(-1)+"L")] = Quaternion(q.x,-q.y,-q.z,q.w)
	return out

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

static func figure(id: String) -> Node3D:
	var model: Node3D = load(FOLDER+id+".glb").instantiate()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(FOLDER+id+"_color.jpg")
	skin.normal_enabled = true
	skin.normal_texture = load(FOLDER+id+"_relief.jpg")
	skin.roughness = .85
	skin.metallic_specular = .3
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	model.get_node("Traveler/Skeleton3D/Outfit").set_surface_override_material(0,skin)
	return model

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
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(path+"_color.jpg")
	skin.normal_enabled = true
	skin.normal_texture = load(path+"_relief.jpg")
	skin.roughness = .92
	skin.metallic_specular = .2
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.piece.set_surface_override_material(0,skin)
	return cloth

# A cape that is part of the painted figure, carried by the same live cloth.
static func has_cape(id: String) -> bool:
	return ResourceLoader.exists(FOLDER+id+"_cape_net.json")

static func cape(id: String, rig: Skeleton3D) -> Cloth:
	return Cloth.new(rig,null,null,load(FOLDER+id+"_cape_net.json").data,"Drape")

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
