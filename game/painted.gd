# Painted travellers, modelled from the race paintings. Each has two looks: the
# outfit they were painted in, and the clothes they wear (docs/clothing.md), which
# is the same person in shirt sleeves with dyes, a cloak and a circlet put on.
# Since 0.58 these are the bodies travellers have (wardrobe.gd BODIES), saved and
# shared. "cloaked" is the hooded traveller: who everyone is until they have
# chosen (voyage/voyage.gd). "gamemaster" is who the host makes of a game master
# (server/admin.gd cloak). Both are made by tools/cloaked.py.
# Residents wear these figures in cloth of their own (garb.gd).
# A figure and its two pictures load when it is chosen and are released after.
extends RefCounted

const Tone = preload("res://tone.gd")
const Cloth = preload("res://drape_cloth.gd")
const Tailoring = preload("res://tailoring.gd")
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
	"gamemaster": {"title": "Game Master", "height": 1.80, "gait": [1.264, 2.885, 1.85, 4.6], "hand": 1.00, "shines": true},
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
# The bare skin of the same pictures, for people. A Thoom's or Fen's is as on the painted outfit.
const BARE := {
	"human_m": Vector3(.599,.403,.284),
	"human_f": Vector3(.567,.363,.243),
	"elf_m": Vector3(.624,.421,.302),
	"elf_f": Vector3(.685,.484,.386),
	"dwarf_m": Vector3(.706,.459,.343),
	"dwarf_f": Vector3(.643,.415,.298),
	"halfling_m": Vector3(.665,.429,.276),
	"halfling_f": Vector3(.623,.385,.248),
	"zo_m": Vector3(.542,.351,.224),
	"zo_f": Vector3(.584,.364,.227),
}
# Which cut each cloak has. Every body has its own fit of the three cuts.
const CLOAKS := {"fern": "short", "tide": "short", "ember": "long", "dusk": "tails", "nells_coat": "long"}
# Nell's coat is a wet hide and no wool, and has a bone toggle where the others have a brooch (tools/looks/wear_seal.py).
const SEALSKIN := "nells_coat"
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

# With nothing in it, a hand hangs as in the creator's paintings (docs/art/concepts/bodies): the thumb forward, the back
# of the hand outward and the wrist straight. The clips hold a hand as if something were in it, palm back. Which way the
# fingers and the thumb point then, in the way a traveller faces, on the right:
const FINGERS := Vector3(.03,-.97,-.20)
const THUMB := Vector3(-.30,-.12,-.95)
# The fingers lie together, a little bent, and the thumb beside them. Where the first joint of each points: toward the
# thumb, along the hand and into the palm.
const LOOSE := {"Thumb1": Vector3(.42,.84,.32), "Index1": Vector3(.05,.98,.16), "Middle1": Vector3(.01,.97,.20),
	"Ring1": Vector3(-.04,.96,.25), "Little1": Vector3(-.09,.95,.30)}
static var _easy := {}

# How the hand and its fingers lie then, and the two bones of the forearm that share its twist.
static func easy(figure: Node3D,side: String) -> Array:
	var key: String = figure.painted+side
	if _easy.has(key):
		return _easy[key]
	var rig: Skeleton3D = figure.skeleton
	var clip: Animation = figure.player.get_animation("Idle")
	var turns := {}
	for track in clip.get_track_count():
		if clip.track_get_type(track)==Animation.TYPE_ROTATION_3D:
			turns[clip.track_get_path(track).get_concatenated_subnames()] = clip.rotation_track_interpolate(track,0)
	var hand := rig.find_bone("Hand"+side)
	var forearm := Quaternion.IDENTITY
	var bone := rig.get_bone_parent(hand)
	while bone>=0:
		forearm = turns.get(rig.get_bone_name(bone),rig.get_bone_rest(bone).basis.get_rotation_quaternion())*forearm
		bone = rig.get_bone_parent(bone)
	var at := func(part: String): return rig.get_bone_rest(rig.find_bone(part+side)).origin
	var out := Vector3(-1 if side=="L" else 1,1,1)
	var made := square(at.call("Middle1"),at.call("Index1")-at.call("Little1"))
	var turn := (forearm.inverse()*(square(FINGERS*out,THUMB*out)*made.inverse()).get_rotation_quaternion()).normalized()
	# How much of that is a twist of the forearm, from how it was made.
	var along: Vector3 = at.call("Hand").normalized()
	var bent := turn*rig.get_bone_rest(hand).basis.get_rotation_quaternion().inverse()
	var twist := wrapf(2.0*atan2(Vector3(bent.x,bent.y,bent.z).dot(along),bent.w),-PI,PI)
	var all := [["Hand",turn],["Roll1",Quaternion(along,twist*.33)],["Roll2",Quaternion(along,twist*.67)]]
	for part in LOOSE:
		var first := rig.find_bone(part+side)
		if first<0:
			continue
		var now: Quaternion = turns.get(part+side,rig.get_bone_rest(first).basis.get_rotation_quaternion())
		var points: Vector3 = (now*at.call(part.left(-1)+"2")).normalized()
		# The third of the hand's own directions is into the palm on the right, and out of it on the left.
		var goal: Vector3 = (made*(LOOSE[part]*Vector3(1,1,-1 if side=="L" else 1))).normalized()
		all.append([part,Quaternion(points,goal)*now])
	# At a run they half close: each joint as it is round a sword, which only the right hand has a clip for.
	var closed := []
	var fist: Animation = figure.player.get_animation("Idle"+LAYER.Sword)
	for track in fist.get_track_count():
		var bone_name := fist.track_get_path(track).get_concatenated_subnames()
		if fist.track_get_type(track)==Animation.TYPE_ROTATION_3D and bone_name.ends_with("R") and bone_name.left(-2) in LIMB.slice(4):
			var q := fist.rotation_track_interpolate(track,0)
			closed.append([bone_name.left(-1),q if side=="R" else Quaternion(q.x,-q.y,-q.z,q.w)])
	_easy[key] = [all,closed]
	return _easy[key]

static func square(fingers: Vector3,thumb: Vector3) -> Basis:
	var y := fingers.normalized()
	var x := (thumb-y*thumb.dot(y)).normalized()
	return Basis(x,y,x.cross(y))

static func let_hang(figure: Node3D,side: String,amount: float,run: float):
	if amount<=.001:
		return
	var rig: Skeleton3D = figure.skeleton
	var both := easy(figure,side)
	for i in 2 if run>.001 else 1:
		for part in both[i]:
			var bone := rig.find_bone(part[0]+side)
			if bone>=0:
				rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(part[1],amount*(run*.55 if i else 1.0)))

# An arm held away from the side, by so many degrees from the shoulder, or the hand would hang inside a skirt (worn.gd ASIDE).
static func hold_aside(figure: Node3D,side: String,degrees: float):
	if degrees<=.01:
		return
	var rig: Skeleton3D = figure.skeleton
	var arm := rig.find_bone("Arm"+side)
	var above := rig.get_bone_global_pose(rig.get_bone_parent(arm)).basis.get_rotation_quaternion()
	var out := signf(rig.get_bone_global_pose(arm).origin.x)
	rig.set_bone_pose_rotation(arm,above.inverse()*Quaternion(Vector3.BACK,deg_to_rad(degrees)*out)*above*rig.get_bone_pose_rotation(arm))

# Whose pictures a figure's clothes are in: its own, but for the child.
static func clothes(id: String) -> String:
	return of(id).get("clothes",id)

# Whose cloth and hands shine (handlight.gd).
static func shines(id: String) -> bool:
	return of(id).get("shines",false)

static func stature(id: String) -> float:
	return of(id).height/1.8

static func tip(id: String) -> Vector3:
	return Vector3(-.001,-.082,-.812)*of(id).hand

# as_painted is false for a resident, who has pictures of their own (garb.gd). geared is
# the same body in shirt sleeves, for whoever shows the clothes they wear.
static func figure(id: String,as_painted := true,geared := false) -> Node3D:
	var model: Node3D = load(FOLDER+id+("_gear" if geared else "")+".glb").instantiate()
	var bones: Skeleton3D = model.get_node("Traveler/Skeleton3D")
	if geared:
		# guise.gd paints this one: the dyes and the skin beside them are one material.
		dye(bones,"","","",0)
		# The clips only turn a head, so where it sits holds through all of them.
		var low: float = load("res://face.gd").NECKS.get(id,{}).get("low",0.0)
		var neck := bones.find_bone("Head")
		bones.set_bone_pose_position(neck,bones.get_bone_pose_position(neck)+Vector3.DOWN*low)
	elif as_painted:
		var cloth := cloth_paint(FOLDER+clothes(id),.85,.3)
		if shines(id):
			cloth.emission_enabled = true
			cloth.emission_texture = load(FOLDER+id+"_glow.jpg")
			cloth.emission = Color.BLACK
		bones.get_node("Outfit").set_surface_override_material(0,cloth)
	if bones.has_node("Void"):
		hollow(bones.get_node("Void"),shines(id))
	bones.set_bone_pose_scale(bones.find_bone("Head"),Vector3.ONE*of(id).get("head",1.0))
	raise_run(bones,model.get_node("AnimationPlayer"))
	return model

# What is under the hood of somebody whose face nobody sees (tools/cloaked.py void): no
# light falls on it, so it is as dark at noon as at night and has no shape. Nor does
# anything that shines on them lie on it (face.gd parts). Under a game master's there are
# a few stars besides, a long way off.
const DARKNESS := Color("030405")
static var _darkness: StandardMaterial3D
static var _night: ShaderMaterial
static func hollow(piece: MeshInstance3D,starry := false):
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if starry:
		if not _night:
			_night = ShaderMaterial.new()
			_night.shader = preload("res://art/hood_night.gdshader")
		piece.material_override = _night
		return
	if not _darkness:
		_darkness = StandardMaterial3D.new()
		_darkness.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_darkness.albedo_color = DARKNESS
		_darkness.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.material_override = _darkness

static func cloth_paint(path: String, rough: float, shine: float) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(path+"_color.jpg")
	skin.normal_enabled = true
	skin.normal_texture = load(path+"_relief.jpg")
	skin.roughness = rough
	skin.metallic_specular = shine
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

# Which dyes the shirt, trousers and boots have, for Guise.wear() to paint. An empty
# slot keeps the painted cloth. cloaked is 1 under a short cloak and 2 under one with a long back. Kept on the skeleton,
# as what else it wears is.
static func dye(bones: Skeleton3D,shirt: String,pants: String,boots: String,cloaked: int):
	bones.set_meta("gear",[shirt,pants,boots,cloaked])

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
		var seal := item==SEALSKIN
		var cloth := Cloth.new(rig,toggled(shape.mesh,id) if seal and part=="cloak" else shape.mesh,shape.skin,load(path+".json").data,part.capitalize())
		source.free()
		cloth.piece.name = part.capitalize()
		cloth.piece.set_surface_override_material(0,cloth_paint(FOLDER+"cloak_"+item,.42 if seal else .92,.42 if seal else .2))
		pieces.append(cloth)
	return pieces

# The long cloak with its brooch drawn out to a toggle, and its collar rolled thicker. Both hang on what they hung on.
static var _toggled := {}

static func toggled(whole: ArrayMesh,id: String) -> ArrayMesh:
	var was: WeakRef = _toggled.get(id)
	if was and was.get_ref():
		return was.get_ref()
	var arrays := whole.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var size := stature(id)
	var brooch := PackedInt32Array()
	var middle := Vector3.ZERO
	var out := Vector3.ZERO
	for i in at.size():
		if uv[i].y>.8 and uv[i].x>.79:
			brooch.append(i)
			middle += at[i]
			out += ways[i]
		elif uv[i].y>.8:
			at[i] += ways[i]*.006*size
	middle /= brooch.size()
	out = out.normalized()
	var across := (Vector3.RIGHT-out*out.x).normalized()
	var up := out.cross(across)
	for i in brooch:
		var p := at[i]-middle
		at[i] = middle+across*p.dot(across)*1.30+up*p.dot(up)*.40+out*(p.dot(out)*1.5+.012*size)
		var n := ways[i]
		ways[i] = (across*n.dot(across)/1.30+up*n.dot(up)/.40+out*n.dot(out)/1.5).normalized()
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = ways
	var made: ArrayMesh = load("res://under.gd").rebuilt(whole,arrays)
	_toggled[id] = weakref(made)
	return made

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
	m.set_shader_parameter("painted",Tone.ink(AS_PAINTED[id]))
	for i in 3:
		m.set_shader_parameter(["wool","hair","skin"][i],Tone.ink(Color(look[i])))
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
