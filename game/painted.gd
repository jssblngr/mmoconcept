# Painted travellers: one fixed outfit each, modelled from the race paintings.
# Since 0.58 these are the bodies travellers have (wardrobe.gd BODIES), saved and
# shared. "cloaked" is the hooded traveller: who everyone is until they have
# chosen (voyage/voyage.gd), and what the host may give a game master.
# Residents wear these figures in cloth of their own (garb.gd).
# A figure and its two pictures load when it is chosen and are released after.
extends RefCounted

const Cloth = preload("res://drape_cloth.gd")
const FOLDER := "res://art/painted/"
const CLIPS := ["Idle","Walk","Run","Hit","Swing","Fall"]
# Metres tall, ground covered by a walk and a run cycle with the speeds between
# which one hands over to the other, and the size of the hand and what it holds.
# head (0.60): how large the head is drawn beside the painting's, where the
# creator asked for another size. No clip touches a head's size, so it stays.
const CAST := {
	"human_m": {"title": "Human M", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00},
	"human_f": {"title": "Human F", "height": 1.76, "gait": [1.236, 2.821, 1.85, 4.6], "hand": 0.92},
	"elf_m": {"title": "Alder M", "height": 1.88, "gait": [1.318, 3.009, 1.85, 4.6], "hand": 1.00},
	"elf_f": {"title": "Alder F", "height": 1.84, "gait": [1.290, 2.945, 1.85, 4.6], "hand": 0.95},
	"dwarf_m": {"title": "Dwarf M", "height": 1.40, "gait": [0.744, 2.376, 1.85, 4.6], "hand": 1.08},
	"dwarf_f": {"title": "Dwarf F", "height": 1.37, "gait": [0.737, 2.355, 1.85, 4.6], "hand": 0.86},
	"halfling_m": {"title": "Halfling M", "height": 1.14, "gait": [0.596, 1.905, 1.5, 3.9], "hand": 0.78},
	"halfling_f": {"title": "Halfling F", "height": 1.10, "gait": [0.545, 1.742, 1.5, 3.9], "hand": 0.68},
	"zo_m": {"title": "Knott M", "height": 2.13, "gait": [1.345, 3.070, 1.85, 4.6], "hand": 1.30},
	"zo_f": {"title": "Knott F", "height": 2.09, "gait": [1.335, 3.046, 1.85, 4.6], "hand": 1.24},
	"thoom_m": {"title": "Frosk M", "height": 1.44, "gait": [0.674, 2.153, 1.85, 4.6], "hand": 1.00, "head": 0.86},
	"thoom_f": {"title": "Frosk F", "height": 1.52, "gait": [0.950, 2.776, 1.85, 4.6], "hand": 0.84},
	"fen_m": {"title": "Minou M", "height": 1.85, "gait": [1.206, 2.752, 1.85, 4.6], "hand": 1.00, "head": 1.22},
	"fen_f": {"title": "Minou F", "height": 1.80, "gait": [1.245, 2.842, 1.85, 4.6], "hand": 0.92, "head": 1.22},
	"cloaked": {"title": "Hooded Traveller", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00},
}
# Figures no traveller can have, so they are not in CAST, which is wardrobe.gd BODIES over again.
# The child is the Human man's figure and clothes on a ten-year-old's bones (tools/looks/child.py).
# The heavy man is the Human man with a belly (tools/looks/belly.py). clothes: whose pictures they have.
const OTHERS := {
	"child_m": {"title": "Child M", "height": 1.36, "gait": [0.932, 2.126, 1.6, 4.1], "hand": 0.72, "clothes": "human_m"},
	"heavy_m": {"title": "Heavy M", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00, "clothes": "human_m"},
}
# The arm that carries each prop. Its clips replace only that arm.
const ARMS := {"Sword": "R", "Moonstone": "L"}
const LAYER := {"Sword": "_Sword", "Moonstone": "_Stone"}
const LIMB := ["Arm","Elbow","Roll","Hand","Thumb","Index","Middle","Ring","Little"]

const HOLDS := {"Sword": "Right", "Moonstone": "Left"}

static func has(id: String) -> bool:
	return CAST.has(id) or OTHERS.has(id)

static func of(id: String) -> Dictionary:
	return CAST[id] if CAST.has(id) else OTHERS[id]

# Where a stick goes through the closed fist, from the wrist.
static func grip(id: String) -> Vector3:
	return Vector3(-.001,-.082,0)*of(id).hand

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

# Whose pictures a figure's clothes are in: its own, but for the child.
static func clothes(id: String) -> String:
	return of(id).get("clothes",id)

static func stature(id: String) -> float:
	return of(id).height/1.8

static func tip(id: String) -> Vector3:
	return Vector3(-.001,-.082,-.812)*of(id).hand

# as_painted is false for a resident, who has pictures of their own (garb.gd).
static func figure(id: String,as_painted := true) -> Node3D:
	var model: Node3D = load(FOLDER+id+".glb").instantiate()
	var bones: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	bones.set_bone_pose_scale(bones.find_bone("Head"),Vector3.ONE*of(id).get("head",1.0))
	raise_run(bones,model.get_node("AnimationPlayer"))
	if not as_painted:
		return model
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(FOLDER+clothes(id)+"_color.jpg")
	skin.normal_enabled = true
	skin.normal_texture = load(FOLDER+clothes(id)+"_relief.jpg")
	skin.roughness = .85
	skin.metallic_specular = .3
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	bones.get_node("Outfit").set_surface_override_material(0,skin)
	return model

# The run was first made for a hand that always holds a sword. Its wrist bends
# down some 40 degrees to keep the blade level, and the forearm hangs. All the
# painted figures were given that same clip, so it is put right here for all of
# them, once, as a figure loads. The moonstone's arm is carried level already.
const RUN_ARMS := {"Run": ["L","R"], "Run_Sword": ["R"]}
const RUN_WRIST := 10.0        # degrees a hand may still turn from its forearm
const RUN_FOREARM := 20.0      # degrees the forearm is raised

static func raise_run(bones: Skeleton3D, player: AnimationPlayer):
	for clip in RUN_ARMS:
		var run := player.get_animation(clip)
		# Everybody with this figure shares the clip.
		if run.has_meta("raised"):
			continue
		run.set_meta("raised",true)
		for side in RUN_ARMS[clip]:
			var forearm := bones.get_bone_rest(bones.find_bone("Hand"+side)).origin.normalized()
			var knuckle := bones.get_bone_rest(bones.find_bone("Middle1"+side)).origin.normalized()
			for track in run.get_track_count():
				if run.track_get_type(track)!=Animation.TYPE_ROTATION_3D:
					continue
				var bone := run.track_get_path(track).get_concatenated_subnames()
				if bone not in ["Hand"+side,"Elbow"+side]:
					continue
				for key in run.track_get_key_count(track):
					var q: Quaternion = run.track_get_key_value(track,key)
					if bone=="Elbow"+side:
						q *= Quaternion(Vector3.RIGHT,deg_to_rad(RUN_FOREARM))
					else:
						var palm := q*knuckle
						var bend := palm.angle_to(forearm)
						var keep := deg_to_rad(RUN_WRIST)
						if bend>keep:
							q = Quaternion.IDENTITY.slerp(Quaternion(palm,forearm),1.0-keep/bend)*q
					run.track_set_key_value(track,key,q)

# The figure's own picture in another wool, hair and skin (0.58), for the two humans. It was
# the residents' until garb.gd. Only tools/looks/hair_shot.gd asks for it now. look is the three.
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
