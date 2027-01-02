extends Node3D

const Tone = preload("res://tone.gd")
const Character = preload("res://character.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")
const Garb = preload("res://garb.gd")
const Worn = preload("res://worn.gd")
const CLIPS = ["Idle","Walk","Run","Hit","Swing","Fall"]
# Two kinds of figure. Travellers and residents are painted (painted.gd): one
# figure each, body and clothes together, with its own clips. The character studio
# still has those dressed from pieces (character.gd): a body is bound to one
# skeleton, and the model of that skeleton carries its clips (RIGS). An elf is that
# rig drawn taller; halflings and dwarves have their own.
const PERSON := "human_m"    # who a figure is until told otherwise
var model: Node3D
var body := PERSON
var painted := PERSON        # the painted figure, or "" for one made of pieces
var rig := ""
var player: AnimationPlayer
var skeleton: Skeleton3D
var tree: AnimationTree
var graph: AnimationNodeBlendTree
var shade: MeshInstance3D
var phase := 0.0
var speed := 0.0
var time := 0.0
var fallen := 0.0
var reaction := 1.0
var previous_flash := 0.0
const BraidMotion = preload("res://braid_motion.gd")
var braids: BraidMotion
var drape := preload("res://mantle_motion.gd").new()
var cape_bone := -1
var cape_amount := 0.0
var cape_yaw := 0.0

# The engine complains if a figure's paint goes before the figure does, as it
# would when the last one wearing it leaves.
func _notification(what: int):
	if what==NOTIFICATION_PREDELETE:
		strip()

func strip():
	if is_instance_valid(skeleton):
		for piece in skeleton.get_children():
			if piece is MeshInstance3D:
				piece.mesh = null

func _ready():
	shade = preload("res://daylight.gd").footing(self,.95)
	mount()

# Bring in the model this body is bound to. Changing between bodies on one
# skeleton keeps it; a body on another skeleton swaps the model and its clips.
func mount():
	shade.scale = Vector3.ONE*lerpf(1,stature(),.6)
	if model and not painted and rig==Character.RIGS[body]:
		model.scale = Vector3.ONE*Character.DRAW[body]
		return
	var stone := holding_stone()
	var lit := torch_hand
	var gives: float = torch.said() if torch else 1.0
	torch_hand = ""
	var strung := bow!=null
	bow = null
	var in_hand := tool
	if in_hand:
		in_hand.get_parent().remove_child(in_hand)
		tool = null
	if model:
		strip()
		tree.free()
		model.free()
		stone_hand = null
		made = null
		torch = null
		glow_strength = 0.0
	rig = "" if painted else Character.RIGS[body]
	if painted:
		model = Painted.figure(painted,garb.is_empty(),in_gear())
	else:
		model = Character.scene(rig).instantiate()
		model.scale = Vector3.ONE*Character.DRAW[body]
	add_child(model)
	player = model.get_node("AnimationPlayer")
	skeleton = model.get_node("Traveler/Skeleton3D")
	cape_bone = skeleton.find_bone("Cape")
	cape_cloth = null
	hood_cloth = null
	mantle_cloth = null
	crown = null
	cloak_worn = ""
	cloak_cloth = []
	if painted:
		ember = Ember.put_in(skeleton.get_node("Moonstone"))
		Ember.warm(ember,ember_heat,ember_low)
		if in_gear():
			var cut: String = attire[0] if attire else ""
			if Painted.CLOAKS.has(cut):
				cloak_cloth = Painted.cloak(painted,cut,skeleton)
				cloak_worn = cut
		else:
			# Under blankets there is no cape to work out (garb.gd bundle()).
			if Painted.has_cape(painted) and not garb.has("blankets"):
				cape_cloth = Painted.cape(painted,skeleton)
			# Residents never raise theirs, so nothing is loaded for it.
			if garb.is_empty() and Painted.has_hood(painted):
				hood_cloth = Painted.hood(painted,skeleton)
			if Painted.has_mantle(painted):
				mantle_cloth = Painted.mantle(painted,skeleton)
		raise_hood(hood_up)
	if not painted:
		# The imported pieces are a library. One merged, dyed mesh is what draws.
		for child in skeleton.get_children():
			child.free()
		var mesh := MeshInstance3D.new()
		mesh.name = "Outfit"
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
	tree = AnimationTree.new()
	graph = AnimationNodeBlendTree.new()
	for clip in CLIPS:
		var anim := AnimationNodeAnimation.new()
		anim.animation = clip
		graph.add_node(clip,anim)
		graph.add_node(clip+"Clock",AnimationNodeTimeSeek.new())
		graph.connect_node(clip+"Clock",0,Painted.layered(graph,clip,skeleton) if painted else clip)
	blend("Stride","WalkClock","RunClock")
	blend("Move","IdleClock","Stride")
	blend("Flinch","Move","HitClock")
	blend("Attack","Flinch","SwingClock")
	blend("Down","Attack","FallClock")
	graph.connect_node("output",0,"Down")
	add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.tree_root = graph
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true
	if shining:
		shining.free()
		shining = null
	if painted and Painted.shines(painted):
		shining = preload("res://handlight.gd").new()
		add_child(shining)
	if painted and not bare:
		colour_in()
		for item in held:
			carry(held[item],item)
	show_stone(stone)
	show_torch(lit,gives)
	show_bow(strung)
	if in_hand:
		wield(in_hand)

func blend(label: String, a: String, b: String):
	graph.add_node(label,AnimationNodeBlend2.new())
	graph.connect_node(label,0,a)
	graph.connect_node(label,1,b)

func sample(clip: String, t: float):
	tree.set("parameters/"+clip+"Clock/seek_request",t)

# Too far from whoever is watching for loose cloth and hair to show (neighbors.gd).
var distant := false

func pose(travel: Vector2, dt: float, state, steer_body:=true):
	if dt == 0 and state.health > 0:
		phase = 0
		time = 0
		speed = 0
		fallen = 0
		reaction = 1
		rotation = Vector3.ZERO
	time += dt
	if state.mending>0 or ripple:
		show_mending(state.mending)
	if state.giving>0 or giving>0 or pale>0:
		show_giving(state,dt)
	if moon:
		moon.advance(self,dt)
	if loan:
		loan.advance(self,dt)
	var elapsed: float = state.interval-state.cooldown
	var beat := Moves.clip(weapon,elapsed)
	# Corrections and collision slides move the feet but must never steer
	# the character. Only the opening swing briefly faces its strike.
	var facing: Vector2 = state.swing_direction if elapsed<Moves.faces(weapon) else state.facing
	if state.health <= 0:
		fallen = minf(1,fallen+dt)
	elif steer_body and not facing.is_zero_approx():
		var angle := -atan2(facing.x,facing.y)
		# Whoever is posed less often (companion.gd) turns as quickly as anybody.
		rotation.y = angle if dt==0 else lerp_angle(rotation.y,angle,.32 if dt<.02 else 1-pow(.68,dt*60))
	var distance := travel.length()
	speed = move_toward(speed,distance/dt if dt>0 else 0.0,dt*42)
	# Walk and run share foot phase. Scale cadence with the shortened stride near idle.
	# Each body covers its own ground: stride lengths match the baked clips.
	var gait: Array = strides()
	var run := smoothstep(gait[2],gait[3],speed)
	var moving := minf(speed/.9,1)
	phase = fposmod(phase + distance/(lerpf(gait[0],gait[1],run)*preview_scale()*maxf(.22,moving)),1)
	if state.flash > previous_flash:
		reaction = 0
	previous_flash = state.flash
	reaction += dt
	sample("Idle",fposmod(time,player.get_animation("Idle").length))
	sample("Walk",phase)
	sample("Run",phase*player.get_animation("Run").length)
	sample("Hit",reaction)
	sample("Swing",beat)
	sample("Fall",fallen)
	tree.set("parameters/Stride/blend_amount",run)
	tree.set("parameters/Move/blend_amount",moving)
	tree.set("parameters/Flinch/blend_amount",sin(PI*clampf(reaction/player.get_animation("Hit").length,0,1)))
	tree.set("parameters/Attack/blend_amount",smoothstep(0,.05,beat)*(1-smoothstep(.31,.43,beat))*(.35 if weapon=="Maul" else 1.0))
	tree.set("parameters/Down/blend_amount",smoothstep(0,.12,fallen))
	tree.advance(0)
	if painted:
		let_hands_hang(run*moving)
		if torch and not (tool and torch_hand=="Right"):
			raise_torch(dt)
			if torch_hand=="Left":
				Painted.left_fist(self)
		if tool:
			raise_tool(dt)
		if bow:
			roll_bow(run*moving)
			raise_bow(dt)
			Painted.left_fist(self)
		if made and made.visible:
			Moves.hold(self,elapsed,1.0-float(tree.get("parameters/Down/blend_amount")))
		if acting:
			acting.act(self,dt)
		if mood:
			# A blow, a bow at full draw or a work, and that was that.
			if acting or bow_drawn>=0 or mood.Emotes.broken(state):
				mood.leave()
			mood.act(self,dt)
			if mood.done():
				mood = null
		if shining:
			shining.advance(self,dt)
		if distant:
			for cloth in [cape_cloth,mantle_cloth]+cloak_cloth:
				if cloth:
					cloth.carry()
			return
		# Tail, ears, forearms and fingers are in the painted clips. Loose cloth
		# is worked out here, so it answers to real steps, turns and stops.
		if cape_cloth:
			cape_cloth.advance(travel,rotation.y,dt)
		if mantle_cloth:
			mantle_cloth.advance(travel,rotation.y,dt)
		for piece in cloak_cloth:
			piece.advance(travel,rotation.y,dt)
		if hood_cloth and hood_cloth.piece.visible:
			hood_cloth.advance(travel,rotation.y,dt)
		Guise.Hair.move(skeleton,travel,rotation.y,dt)
		Guise.Beard.move(skeleton,travel,rotation.y,dt)
		return
	# The clips write human translations on every sample. Keep their rotations.
	fit_arms()
	if torch and not (tool and torch_hand=="Right"):
		raise_torch(dt)
	if tool:
		raise_tool(dt)
	if bow:
		raise_bow(dt)
	if cape_amount>0 and cape_bone>=0:
		pose_mantle(travel,dt)
		drape.apply(skeleton.get_node("Outfit"),skeleton,dt if fallen<=0 else 0.,cape_amount)
	if articulated_grip():
		var attack := float(tree.get("parameters/Attack/blend_amount"))
		var ease := 1.-moving*.74
		if grip.R<.94:
			roll_arm("R",1.10*(1.-smoothstep(0.,.94,grip.R))*ease)
		if grip.L<.94:
			roll_arm("L",-1.32*(1.-smoothstep(0.,.94,grip.L))*ease)
		if attack>0. and fallen<=0.:
			align_strike(attack)
	if outfit_motion:
		var layer := (1.-float(tree.get("parameters/Attack/blend_amount")))*(1.-smoothstep(0,.12,fallen))
		outfit_motion.apply(self,moving,run,layer)
		if outfit_motion.cut:
			outfit_motion.follow(self,dt)
	if fern_preview in [FERN_CONCEPT, FERN_GEAR, RIPPLE_CONCEPT, RIPPLE_GEAR] and not hooded:
		sway_locks(dt if fallen<=0 else 0.)
	if braids and not hooded:
		braids.advance(skeleton.get_node("Outfit"),skeleton,travel,rotation.y,dt if fallen<=0 else 0.)
	if hood_motion and hooded:
		hood_motion.advance(skeleton,travel,rotation.y,dt)

# One spring for the free tips. Follow head motion relative to the body,
# including the bob of each stride. The shader pins each lock at the scalp.
var last_crown := Vector3.ZERO
var lock_offset := Vector3.ZERO
var lock_speed := Vector3.ZERO

func sway_locks(dt: float):
	var crown := skeleton.get_bone_global_pose(skeleton.find_bone("Head")) * Vector3(0,.21,-.05)
	if dt<=0. or dt>.16 or last_crown==Vector3.ZERO:
		lock_offset = Vector3.ZERO
		lock_speed = Vector3.ZERO
	else:
		var target := ((last_crown-crown)*(.012/dt)).limit_length(.009)
		var steps := ceili(dt*120.)
		var h := dt/steps
		for i in steps:
			lock_speed += ((target-lock_offset)*440.-lock_speed*29.)*h
			lock_offset += lock_speed*h
	last_crown = crown
	skeleton.get_node("Outfit").set_instance_shader_parameter(&"nape",lock_offset)

# Use the fitted arm axes so the elbow stays in place through a swing.
# Preserve the intended palm orientation relative to the upper arm's parent.
func roll_arm(side: String, turn: float):
	var hand := skeleton.find_bone("Hand"+side)
	var elbow := skeleton.get_bone_parent(hand)
	var arm := skeleton.get_bone_parent(elbow)
	var upper := skeleton.get_bone_pose_rotation(arm)
	var lower := skeleton.get_bone_pose_rotation(elbow)
	var palm := upper*lower*skeleton.get_bone_pose_rotation(hand)*Quaternion(Vector3.UP,turn)
	upper *= Quaternion(-skeleton.get_bone_pose_position(elbow).normalized(),turn*(.22 if side=="L" else .12))
	lower *= Quaternion(-skeleton.get_bone_pose_position(hand).normalized(),turn*(.56 if side=="L" else .68))
	skeleton.set_bone_pose_rotation(arm,upper)
	skeleton.set_bone_pose_rotation(elbow,lower)
	skeleton.set_bone_pose_rotation(hand,(upper*lower).inverse()*palm)

# Measure the fitted forearm and middle knuckle in elbow space. Ease the
# excess bend out of the wrist and carry part of the cut through the elbow.
func align_strike(attack: float):
	var hand := skeleton.find_bone("HandR")
	var elbow := skeleton.get_bone_parent(hand)
	var wrist := skeleton.get_bone_pose_rotation(hand)
	var forearm := skeleton.get_bone_pose_position(hand).normalized()
	var palm := wrist*skeleton.get_bone_pose_position(skeleton.find_bone("Middle1R")).normalized()
	var bend := palm.angle_to(forearm)
	var excess := (bend-deg_to_rad(16.))*.86
	if excess<=0.:
		return
	var straighten := Quaternion.IDENTITY.slerp(Quaternion(palm,forearm),excess*attack/bend)
	skeleton.set_bone_pose_rotation(hand,straighten*wrist)
	var carry := Quaternion.IDENTITY.slerp(straighten.inverse(),.46)
	skeleton.set_bone_pose_rotation(elbow,skeleton.get_bone_pose_rotation(elbow)*carry)

# Apply residual motion to the animated Cape bone. The clip already lifts the
# cloth on each stride. Limit additional pitch so the hem stays behind the legs.
func pose_mantle(travel: Vector2, dt: float):
	var turn := angle_difference(cape_yaw,rotation.y)
	cape_yaw = rotation.y
	if dt<=0 or fallen>0:
		drape.reset()
		return
	var velocity := basis.inverse()*Vector3(travel.x,0,-travel.y)/dt
	drape.advance(velocity,turn/dt,dt)
	var offset := drape.swing*cape_amount
	if offset==Vector3.ZERO:
		return
	var extra := Vector3(-maxf(0,offset.z)*.46,-offset.y,offset.x)
	var baked := skeleton.get_bone_pose_rotation(cape_bone)
	skeleton.set_bone_pose_rotation(cape_bone,Quaternion.from_euler(extra)*baked)

func fit_mantle(amount: float):
	if cape_amount!=amount:
		drape.apply(skeleton.get_node("Outfit"),skeleton,0.,0.)
		cape_amount = amount
		cape_yaw = rotation.y
		drape.reset()

# Visual only. The arc follows the baked motion even as the actor turns.
func arc_anchor() -> Vector3:
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("HandR"))
	return model.transform * (hand * (Painted.tip(painted) if painted else Character.TIP[rig]))

var held := {"Sword":0.0,"Moonstone":0.0}
var reach := {}

func stature() -> float:
	return Painted.stature(painted) if painted else Character.STATURE[body]

func strides() -> Array:
	return Painted.of(painted).gait if painted else Character.GAIT[body]

# What is in the palm: an ember, or for a Traveller on the way to one the coal
# it is lit from (ember.gd). heat 0 a black coal, 1 an ember.
const Ember = preload("res://ember.gd")
var ember := []              # its looks
var ember_heat := 1.0
var ember_low := 0.0
# brightness: how bright it burns once it is lit (training.gd bright).
func warm_ember(heat: float,brightness:=1.0):
	var low := 1-clampf(brightness,0,1)
	if absf(heat-ember_heat)>.004 or (heat!=ember_heat and heat in [0.0,1.0]) or absf(low-ember_low)>.004:
		ember_heat = heat
		ember_low = low
		Ember.warm(ember,heat,low)

func holding_stone() -> bool:
	return stone_wanted if painted else stone_hand!=null and stone_hand.visible

# Painted travellers have two looks: the outfit they were painted in, and the clothes
# they wear, which are on the same person in shirt sleeves. The hooded traveller has
# only the one, and residents are always as painted.
var geared := false
var crown: Node3D
var cloak_worn := ""
var cloak_cloth: Array[Painted.Cloth] = []  # The cloak they put on, and its long back.

func in_gear() -> bool:
	return geared and Painted.LIGHT.has(painted) and garb.is_empty()

func wear_gear(on: bool):
	if on==geared:
		return
	var before := in_gear()
	geared = on
	if in_gear()!=before and is_inside_tree():
		mount()
		redress_preview()

# Shirt, trousers, boots, cloak and circlet over the figure in shirt sleeves.
func fit_gear(cut: String,head: String,shirt: String,pants: String,boots: String,gloves: String):
	if cloak_worn!=(cut if Painted.CLOAKS.has(cut) else ""):
		mount()
	# What is a piece of its own is put on over the bare body, and not dyed on the painted figure.
	var pieces := {}
	var all := {"Shirt":shirt,"Pants":pants,"Boots":boots,"Gloves":gloves,"Head":head,"Mantle":cut}
	for slot in all:
		if all[slot] and Worn.barred(all[slot],painted):  # The server lets nobody put it on. Never a hole where it would have been.
			all[slot] = ""
		if Worn.cut(all[slot],painted):
			pieces[slot] = all[slot]
	if Worn.long(all.Shirt,painted):  # Trousers or a skirt stay on under a dress, but would only come through it.
		all.Pants = ""
		pieces.erase("Pants")
	head = all.Head
	skeleton.set_meta("worn",pieces)
	tuck_head()
	for slot in ["Shirt","Pants","Boots"]:
		if pieces.has(slot):
			all[slot] = ""
	Painted.dye(skeleton,all.Shirt,all.Pants,all.Boots,0 if cloak_worn=="" else 1 if Painted.CLOAKS.get(cloak_worn,"short")=="short" else 2)
	head = "" if pieces.has("Head") else head
	if (head!="")!=(crown!=null):
		if crown:
			crown.free()
			crown = null
		else:
			crown = Painted.crown(painted,skeleton)
	wearing.append("Gear")
	if cloak_worn:
		wearing.append(CUTS.get(cloak_worn,"Sealskin"))
	if crown:
		wearing.append("Circlet")
	wearing.append_array(pieces.values())

var stone_wanted := false
var acting                     # voyage/manners.gd, for people with something to do
var mood: RefCounted           # gestures.gd, while they show how they feel (emotes.gd)
var cape_cloth: Painted.Cloth  # The cape that is part of a painted figure.
var hood_cloth: Painted.Cloth  # Its raised hood, hidden while the hood is down.
var mantle_cloth: Painted.Cloth  # A shoulder mantle worn over the cape.
var hood_up := false

func raise_hood(raised: bool):
	hood_up = raised
	if hood_cloth:
		hood_cloth.piece.visible = raised
		hood_cloth.reset()
		# Hair and ears draw in under the hood so they cannot poke through it.
		var outfit: MeshInstance3D = skeleton.get_node("Outfit")
		var index := outfit.find_blend_shape_by_name("HoodTuck")
		if index>=0:
			outfit.set_blend_shape_value(index,1. if raised else 0.)
	if painted:
		tuck_head()

# Hair, beard and ears draw in under a raised hood, and under a coif, a helm or a hat (worn.gd).
func tuck_head():
	# Only somebody with a hood to raise: hood_up is kept from one body to the next.
	var under: bool = hood_up and hood_cloth!=null or Worn.covers(skeleton.get_meta("worn",{}))
	if under!=skeleton.get_meta("hooded",false):
		Guise.Face.tuck(skeleton,under)

# Swing the arm between its empty and carrying clips. The prop appears as the
# fingers close, so it never hangs in an open hand.
func hold(item: String, holding: bool, immediate := false):
	if reach.has(item):
		reach[item].kill()
		reach.erase(item)
	var amount := 1.0 if holding else 0.0
	if immediate or not is_inside_tree():
		carry(amount,item)
	elif held[item]!=amount:
		var motion := create_tween().set_trans(Tween.TRANS_SINE)
		reach[item] = motion
		motion.tween_method(carry.bind(item),held[item],amount,.24)
		motion.finished.connect(func(): reach.erase(item))
	else:
		# The fist stays closed, but what is in it may have changed.
		carry(amount,item)

func carry(amount: float, item: String):
	held[item] = amount
	if not painted or not tree:
		return
	amount *= 1.0-laid_by[item]
	for clip in CLIPS:
		tree.set("parameters/"+clip+item+"/blend_amount",amount)
	var shown: bool = amount>.6 and torch_hand!=Painted.HOLDS[item] and not (item=="Sword" and tool)
	skeleton.get_node(item).visible = shown and (item!="Sword" or weapon=="Sword")
	if item=="Sword":
		show_made(shown and Moves.MODELS.has(weapon))

# What is in a hand that is wanted for a gesture goes away for as long as that takes, 1
# being gone (gestures.gd). Only a picture: they have it all the while.
var laid_by := {"Sword":0.0,"Moonstone":0.0}

func lay_by(side: String,amount: float):
	var item := "Sword" if side=="R" else "Moonstone"
	laid_by[item] = amount
	carry(held[item],item)
	var mounted := _tool_mount if side=="R" else _bow_mount
	if mounted and is_instance_valid(mounted):
		mounted.visible = amount<.5

# How firmly a hand is round something, 0 to 1.
func grips(side: String) -> float:
	var item := "Sword" if side=="R" else "Moonstone"
	return held[item]*(1.0-laid_by[item])

# One more of emotes.gd, by its place there, or 0 for none, and what they go on with from
# now on. settled: they have been at that all along.
func feel(stays: int,latest:=0,settled:=false):
	if not painted or not (stays or latest or mood):
		return
	if mood==null:
		mood = preload("res://gestures.gd").new()
	mood.stay(stays,settled)
	if latest:
		mood.begin(latest)

# What a painted traveller carries in the right hand (weapons.gd), or nothing.
# Only a picture: the rules go by the book.
const Moves = preload("res://moves.gd")
var weapon := "Sword"
# Whichever is made in code (moves.gd MODELS), in the right fist.
var made: BoneAttachment3D

func arm(next: String):
	if next!=weapon:
		weapon = next
		redress_preview()
		carry(held.Sword,"Sword")

func show_made(shown: bool):
	if not shown and not is_instance_valid(made):
		return
	if not is_instance_valid(made):
		made = BoneAttachment3D.new()
		made.name = "Made"
		skeleton.add_child(made)
		made.bone_name = "HandR"
		var piece := MeshInstance3D.new()
		made.add_child(piece)
		piece.position = Painted.grip(painted)
		piece.scale = Vector3.ONE*Painted.of(painted).hand
		if torch_hand:
			piece.layers = 2
	if shown:
		made.get_child(0).mesh = Moves.MODELS[weapon].model()
	made.visible = shown

# Wearable cuts by mantle id.
const CUTS = {"": "", "ember": "Ember", "fern": "Fern", "dusk": "Dusk", "tide": "Tide"}
# Mantle wool and trim. A hood is cut from the same cloth.
const MANTLES = {"Bracken":["413824","c78635"], "Aster":["4c2928","cea061"],
	"Stars":["4b2c34","dba453"], "Rust":["994721","e7ad67"],
	"Cairn": ["57302a","ce9e50"], "Ripple": ["293244","c5975a"],
	"Zo": ["503923","ce9e50"], "Thoom": ["293244","c5975a"],
	"Ember": ["df6326","fbb543"], "Fern": ["365034","e8b357"],
	"Dusk": ["59387c","f9d390"], "Tide": ["247f8b","e3ad50"]}
# The Healer's white is unbleached well linen: pale, never paper white.
const LINEN := "eee7d6"
# Skin and hair of the bodies made of pieces.
const LOOKS = {"elf": {"skin":"d9a98a","hair":"aaa49a"},
	"halfling_m": {"skin":"d39a76","hair":"7a4a26"}, "halfling_f": {"skin":"e0ab8c","hair":"a8552a"},
	"dwarf_m":{"skin":"c48a68","hair":"78361e"}, "dwarf_f":{"skin":"b87656","hair":"472330"}}
const Tailoring = preload("res://tailoring.gd")
var attire := []
const Fern = preload("res://fern.gd")
enum { STANDARD, FERN_CONCEPT, FERN_GEAR, TIDE_CONCEPT, TIDE_GEAR, ZO_CONCEPT, ZO_GEAR, THOOM_CONCEPT, THOOM_GEAR, STARS_CONCEPT, STARS_GEAR, RUST_CONCEPT, RUST_GEAR, BRACKEN_CONCEPT, BRACKEN_GEAR, ASTER_CONCEPT, ASTER_GEAR, CAIRN_CONCEPT, CAIRN_GEAR, RIPPLE_CONCEPT, RIPPLE_GEAR }
const STYLES := ["","Fern","Fern","Tide","Tide","Zo","Zo","Thoom","Thoom","Stars","Stars","Rust","Rust","Bracken","Bracken","Aster","Aster","Cairn","Cairn","Ripple","Ripple"]
var arm_offsets := {}
var outfit_motion
var hood_motion
var cloak_cut := 0

func dwarf_preview() -> bool:
	return fern_preview in [BRACKEN_CONCEPT,BRACKEN_GEAR,ASTER_CONCEPT,ASTER_GEAR]

func cloak_pair() -> Array:
	return ["Bracken","Aster"] if dwarf_preview() else ["Stars","Rust"]

func paired_preview() -> bool:
	return dwarf_preview() or fern_preview in [STARS_CONCEPT, STARS_GEAR, RUST_CONCEPT, RUST_GEAR]

func cycle_cloak_cut():
	if paired_preview():
		# Concept outfits already include their own cut.
		if concept_preview():
			var other := 2 if fern_preview in [STARS_CONCEPT,BRACKEN_CONCEPT] else 1
			cloak_cut = other if cloak_cut==0 else (3 if cloak_cut==other else 0)
		else:
			cloak_cut = (cloak_cut+1)%4
		redress_preview()


# Studio picks one of the two cuts directly before rebuilding the outfit.
func alternate_cloak() -> String:
	if not paired_preview():
		return ""
	var pair := cloak_pair()
	return pair[1] if STYLES[fern_preview]==pair[0] else pair[0]

func select_alternate_cloak(alternate: bool):
	cloak_cut = cloak_pair().find(alternate_cloak())+1 if alternate else 0

func fit_arms():
	for index in arm_offsets:
		skeleton.set_bone_pose_position(index,arm_offsets[index])

func preview_scale() -> float:
	match fern_preview:
		ZO_CONCEPT, ZO_GEAR, CAIRN_CONCEPT, CAIRN_GEAR: return 1.2
		THOOM_CONCEPT, THOOM_GEAR, RIPPLE_CONCEPT, RIPPLE_GEAR, BRACKEN_CONCEPT, BRACKEN_GEAR, ASTER_CONCEPT, ASTER_GEAR: return .8
	return 1.0

var fern_preview := STANDARD

func articulated_grip() -> bool:
	return zo_preview() or thoom_preview() or fern_preview in [FERN_CONCEPT, FERN_GEAR, TIDE_CONCEPT, TIDE_GEAR]

func thoom_preview() -> bool:
	return fern_preview in [THOOM_CONCEPT, THOOM_GEAR, RIPPLE_CONCEPT, RIPPLE_GEAR]

func zo_preview() -> bool:
	return fern_preview in [ZO_CONCEPT,ZO_GEAR,CAIRN_CONCEPT,CAIRN_GEAR]

func concept_preview() -> bool:
	return fern_preview in [FERN_CONCEPT,TIDE_CONCEPT,ZO_CONCEPT,THOOM_CONCEPT,STARS_CONCEPT,RUST_CONCEPT,BRACKEN_CONCEPT,ASTER_CONCEPT,CAIRN_CONCEPT,RIPPLE_CONCEPT]

var blade_stowed := false
var trial_hood := false
var preview_cuffs := true
var drawing_blade := false
var grip := {"L":0.0,"R":0.0}
var finger_motion := {}

func set_grip(item: String, holding: bool, immediate:=false):
	if not fern_preview:
		return
	var side: String = Fern.items[item].side
	var empty := 0.0 if articulated_grip() else .12
	var amount := 1.0 if holding and not Fern.fits[item].is_empty() else empty
	if finger_motion.has(side):
		finger_motion[side].kill()
		finger_motion.erase(side)
	if immediate:
		curl_hand(amount,item)
	elif grip[side]!=amount:
		var motion := create_tween().set_trans(Tween.TRANS_SINE)
		finger_motion[side] = motion
		var duration := .24 if articulated_grip() else .19
		motion.tween_method(curl_hand.bind(item),grip[side],amount,duration)
		motion.finished.connect(func(): finger_motion.erase(side))

func curl_hand(amount: float, item: String):
	var side: String = Fern.items[item].side
	grip[side] = amount
	Fern.curl(skeleton,item,amount,articulated_grip(),thoom_preview())
	# Reveal each prop only once the fingers clear its resting position.
	if item=="Moonstone" and stone_hand:
		stone_hand.get_child(0).visible = Fern.can_show("Moonstone",amount)
	if item=="Sword" and drawing_blade and Fern.can_show("Sword",amount):
		drawing_blade = false
		redress_preview()

func preview_hood(raised: bool):
	if concept_preview() and trial_hood!=raised:
		trial_hood = raised
		redress_preview()

func preview_blade(stowed: bool):
	if painted:
		if stowed!=blade_stowed:
			blade_stowed = stowed
			redress_preview()
		return
	if not fern_preview or stowed==blade_stowed:
		return
	blade_stowed = stowed
	drawing_blade = not stowed and not Fern.can_show("Sword",grip.R)
	set_grip("Sword",not stowed)
	if not drawing_blade:
		redress_preview()

func redress_preview():
	var again := attire
	attire = []
	if again:
		dress.callv(again)

func clear_grip():
	last_crown = Vector3.ZERO
	braids = null
	hood_motion = null
	outfit_motion = null
	cloak_cut = 0
	for index in arm_offsets:
		skeleton.set_bone_pose_position(index,skeleton.get_bone_rest(index).origin)
	arm_offsets.clear()
	for motion in finger_motion.values():
		motion.kill()
	finger_motion.clear()
	blade_stowed = false
	drawing_blade = false
	trial_hood = false

# Who was there before a wardrobe preview, to go back to: [body, plain].
var beneath := []

func preview_fern(mode: int):
	if mode==STANDARD:
		if fern_preview:
			set_body(beneath[0],beneath[1])
		return
	if not fern_preview:
		beneath = [body,painted==""]
	var again := attire
	attire = []
	if painted or body!=Character.FRAME:
		shape(Character.FRAME,true)
	clear_grip()
	fern_preview = mode
	model.scale = Vector3.ONE*preview_scale()
	shade.scale = Vector3.ONE*lerpf(1.0,preview_scale(),.6)
	Fern.bind_fingers(skeleton)
	var fit := Fern.variant(STYLES[mode])
	# Tide's loose curls and ribbon use shorter sections of the same spring chains.
	if fit.parts.has("DrapedPlaits") or mode in [TIDE_CONCEPT,TIDE_GEAR]:
		braids = BraidMotion.new(skeleton)
	if paired_preview():
		outfit_motion = preload("res://elf_motion.gd").new(skeleton,fit.skin)
	for bone in fit.arms:
		arm_offsets[skeleton.find_bone(bone)] = fit.arms[bone]
	fit_arms()
	set_grip("Moonstone",stone_hand!=null and stone_hand.visible,true)
	fit_stone()
	if again:
		dress.callv(again)
	# The torch goes into this model's own fist.
	if torch_hand:
		var lit := torch_hand
		var gives: float = torch.said() if torch else 1.0
		if torch:
			torch.told = 1.0         # it isn’t going out
		show_torch("")
		show_torch(lit,gives)
	if bow:
		show_bow(false)
		show_bow(true)

# What the character is wearing, by piece. Tests and the healing glow read this.
var wearing: Array = []
var hooded := false
# The cloth a resident wears, in colours of their own (garb.gd). Empty for a traveller.
var garb := {}

func outfit_from(book):
	var w: Dictionary = book.outfit()
	wear_gear(book.geared)
	dress(w.Mantle,w.Head,w.Shirt,w.Pants,w.Boots,book.hood,false,w.get("Gloves",""))

# Another body, keeping what is worn and held: a painted figure, or one made of
# pieces for a name only those have. plain asks for the one made of pieces.
func set_body(next: String,plain := false):
	var pieces: bool = Character.BODIES.has(next) and (plain or not Painted.has(next))
	if (next==body and pieces==(painted=="") and not fern_preview) or not (pieces or Painted.has(next)):
		return
	# Somebody else, as painted until told otherwise.
	guise = []
	garb = {}
	shape(next,pieces)
	var again := attire
	attire = []
	if again.size():
		dress.callv(again)

# The colours and pattern they chose at the barber's (guise.gd), or as painted.
var guise: Array = []

func set_guise(next: Array):
	if next==guise:
		return
	guise = next.duplicate()
	if painted and skeleton:
		colour_in()

# Somebody else altogether: who they are, what they look like and what they wear, for
# whoever comes in sight (companion.gd). One thing after another would make them twice
# or three times over. outfit is what dress() takes.
var waiting := false
func become(next: String,look: Array,gear: bool,outfit: Array):
	if not Painted.has(next) or next==body and gear==geared and painted==next:
		set_body(next)
		set_guise(look)
		wear_gear(gear)
		dress.callv(outfit)
		return
	waiting = true
	garb = {}
	geared = gear
	guise = look.duplicate()
	attire = outfit.slice(0,1)      # The cloak hangs on the figure from the start.
	shape(next)
	attire = []
	waiting = false
	dress.callv(outfit)

# Somebody the game has made up (content.gd build_look): their body, who they are and
# what they wear. Best before they join the tree, so that nothing is loaded twice.
func play(look: Dictionary):
	set_body(look.body)
	guise = look.guise.duplicate()
	garb = look.cloth
	if painted and skeleton:
		colour_in()

# For whoever makes somebody a part at a time (neighbors.gd): only the body for now.
var bare := false

func colour_in():
	if waiting:
		return
	if garb:
		Garb.wear(skeleton,painted,guise,garb)
	else:
		Guise.wear(skeleton,painted,guise)

func shape(next: String,plain := false):
	var stone := holding_stone()
	var other := painted!="" or not plain
	clear_grip()
	body = next
	painted = "" if plain else next
	fern_preview = STANDARD
	stone_wanted = stone
	if not plain:
		rig = ""
	if is_inside_tree():
		if not other:
			fit_stone()
		mount()
		if other:
			show_stone(stone)
			fit_stone()

func dress(cut: String, head: String, shirt:="npc", pants:="", boots:="", hood:=false, explicit_dyes:=false, gloves:=""):
	var next := [cut,head,shirt,pants,boots,hood,explicit_dyes,gloves]
	if attire==next:
		return
	attire = next
	if painted:
		wearing = ["Painted"]
		hooded = false
		if in_gear():
			fit_gear(cut,head,shirt,pants,boots,gloves)
		var armed := shirt!="npc" and weapon!="" and not blade_stowed and not tool and not bow
		# The hand that carries a blade also closes round a torch or a tool.
		var busy: bool = torch_hand=="Right" or tool!=null
		hold("Sword",armed or busy,busy)
		if armed and torch_hand!="Right":
			wearing.append(weapon)
		colour_in()
		return
	# The trial FBX includes its clothing. Keep the real equipment for the return trip.
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	if not Character.FINE.has(body) and skeleton.has_node("Blade"):
		skeleton.get_node("Blade").free()
	if Character.FINE.has(body):
		# A fine-detail trial body is one fixed outfit; only the sword comes and goes.
		fit_mantle(1)
		wearing = ["Outfit"]
		hooded = false
		outfit.mesh = Character.fine(body)
		outfit.skin = Character.skin(body)
		var blade: MeshInstance3D = skeleton.get_node_or_null("Blade")
		if not blade:
			blade = MeshInstance3D.new()
			blade.name = "Blade"
			skeleton.add_child(blade)
			blade.skeleton = NodePath("..")
		blade.mesh = Character.fine(body,"Sword")
		blade.skin = outfit.skin
		blade.visible = shirt!="npc" and torch_hand!="Right" and not tool and not bow
		return
	var style: String = STYLES[fern_preview]
	var mantle: String = CUTS.get(cut,"")
	if concept_preview():
		mantle = style
	if outfit_motion:
		# Local visual override only. Zero follows the concept or owned outfit.
		if cloak_cut:
			mantle = cloak_pair()[cloak_cut-1] if cloak_cut<3 else ""
		var fitted := mantle in cloak_pair() or (style in ["Bracken","Aster"] and mantle in ["Ember","Dusk","Fern","Tide"])
		outfit_motion.set_cut(mantle if fitted else "")
	# Ember and Dusk reach past the knee. Short shoulder cuts carry less swing.
	fit_mantle(1.0 if mantle in ["Ember","Dusk","Stars","Rust","Aster"] else .38 if mantle else 0.0)
	var names := ["Skin","Fists" if (torch_hand=="Left" or bow) and Character.has_piece(body,"Fists") else "Hands","Eyes","Lashes","Brows"]
	var palette: Dictionary = LOOKS.get(body,{}).duplicate()
	var top: Color = Tailoring.DYES.get(shirt,Color("8e7652"))
	names.append("Linen" if shirt=="white" else "Tunic")
	if shirt=="white":
		top = Color(LINEN)
	names.append_array(["Belt","Breeches","Boots"])
	if mantle:
		names.append(mantle)
		palette.mantle = MANTLES[mantle][0]
		palette.mantle_trim = MANTLES[mantle][1]
	hooded = (hood or (trial_hood and cut=="")) and mantle!=""
	if hood_motion and not hooded:
		hood_motion.active=false
	names.append("Hood" if hooded else "Hair")
	if style in ["Zo","Cairn"] and preview_cuffs:
		names.append("Cuffs")
	if style=="Bracken" or body=="dwarf_m" and Character.has_piece(body,"Beard"):
		names.append("Beard")
	if shirt!="npc" and torch_hand!="Right" and not tool and not bow and not blade_stowed and not drawing_blade and (not fern_preview or Fern.can_show("Sword",1.0)):
		names.append("Sword")
	if head!="" and not hooded:
		names.append("Circlet")
	palette.shirt = top.to_html(false)
	palette.shirt_trim = top.darkened(.3).to_html(false)
	palette.pants = Tailoring.DYES.get(pants,Color("332723")).to_html(false)
	palette.boots = Tailoring.DYES.get(boots,Color("30241e")).to_html(false)
	wearing = names
	if fern_preview:
		if not finger_motion.has("R"):
			set_grip("Sword","Sword" in names or torch_hand=="Right" or tool!=null,true)
		outfit.mesh = Fern.build(names,palette,shirt,pants,boots,concept_preview() and not explicit_dyes,style)
	else:
		outfit.mesh = Character.build(body,names,palette)
	var fit := Fern.variant(style) if fern_preview else {}
	if hooded and style in ["Fern","Ripple"]:
		last_crown = Vector3.ZERO
		outfit.set_instance_shader_parameter(&"nape",Vector3.ZERO)
	if braids and hooded:
		braids.reset(outfit)
	var dynamic_hood := hooded and (fit.has("hood_skin") if fern_preview else Character.pieces(body).has("@hood_skin"))
	if dynamic_hood and not hood_motion:
		hood_motion = preload("res://hood_motion.gd").new(skeleton)
	if fern_preview:
		outfit.skin = fit.hood_skin if dynamic_hood else fit.skin
	else:
		outfit.skin = Character.skin(body,dynamic_hood)

func ornament(shape: Mesh, offset: Vector3, dims: Vector3, tint: String, parent: Node = null) -> MeshInstance3D:
	var jewel := MeshInstance3D.new()
	jewel.mesh = shape
	jewel.position = offset
	jewel.scale = dims
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	jewel.material_override = material
	(parent if parent else self).add_child(jewel)
	return jewel

# Stable development palette. Keep the actual purchased cuts unchanged.
func dye(who: String):
	if painted:
		return
	var outfit = skeleton.get_node("Outfit")
	var cloth = Character.material(body).duplicate()
	cloth.set_shader_parameter("tint",Tone.ink4(Color(["fff4df","d4ebff","ffdbbd","dbffde"][who.hash()%4])))
	outfit.material_override = cloth

func show_arc(streak,state):
	var elapsed: float = state.interval-state.cooldown
	streak.visible = elapsed>=.08 and elapsed<.25 and state.health>0 and Moves.ARCS.get(weapon,1.0)>0
	if streak.visible:
		var tip := arc_anchor()
		streak.position.y = tip.y
		streak.rotation.y = atan2(-tip.x,-tip.z)-.935
		streak.scale = Vector3.ONE*(stature() if painted else Character.REACH[rig])*Moves.ARCS.get(weapon,1.0)

# Keep the tool attached across changes of clothing.
var stone_hand: BoneAttachment3D

func fit_stone():
	if not stone_hand:
		return
	# The Fern palm cups inward. Keep the gem and mounting together.
	var palm := stone_hand.get_child(0) as Node3D
	var size: float = Character.HAND[rig]
	palm.position = Vector3(-.045,-.065,-.042)*size
	var item: Dictionary = Fern.items.Moonstone if fern_preview else {}
	if fern_preview:
		var centre: Array = item.centre_mm
		palm.position = Vector3(centre[0],centre[1],centre[2])*.001
		size *= .50
	palm.scale = Vector3.ONE*size
	palm.visible = not fern_preview or Fern.can_show("Moonstone",grip.L)
	var gem: MeshInstance3D = palm.get_child(0)
	gem.scale = Vector3.ONE*(item.radius_mm*.002/.05 if fern_preview else 1.0)

func show_stone(equipped: bool):
	if painted:
		stone_wanted = equipped
		hold("Moonstone",equipped)
		return
	if equipped!=(stone_hand!=null and stone_hand.visible):
		set_grip("Moonstone",equipped)
	if stone_hand:
		stone_hand.visible = equipped
		return
	if not equipped:
		return
	stone_hand = BoneAttachment3D.new()
	skeleton.add_child(stone_hand)
	stone_hand.bone_name = "HandL"
	# The stone is sized to the hand that holds it.
	var palm := Node3D.new()
	stone_hand.add_child(palm)
	var gem := MeshInstance3D.new()
	gem.mesh = Ember.bare(.05)
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ember = Ember.looks(ember_heat)
	Ember.warm(ember,ember_heat,ember_low)
	for i in 2:
		gem.set_surface_override_material(i,ember[i])
	palm.add_child(gem)
	fit_stone()

# ------------------------------------------------------------ a torch in hand
# Held up and a little forward, whatever the legs are doing (0.46). The swing,
# a flinch and a fall take the arm back; what is in the hand goes with it.
var torch_hand := ""       # Left, Right or ""
var torch: Node3D          # carried.gd
var _mount: BoneAttachment3D
var _raised := 0.0
const REACHES := Vector3(.15,-.02,-.33)   # from the shoulder: out, up, ahead
const RAISE := 5.0

# gives: how much of a fresh one's light there is left in it (torch.gd).
func show_torch(hand: String,gives:=1.0):
	if hand==torch_hand:
		if torch:
			torch.burn(gives)
		return
	if hand=="" and torch and is_inside_tree():
		torch.go_out(get_parent())
	torch_hand = hand
	if _mount and is_instance_valid(_mount):
		_mount.free()
	_mount = null
	torch = null
	if hand and skeleton:
		_mount = BoneAttachment3D.new()
		skeleton.add_child(_mount)
		_mount.bone_name = "HandL" if hand=="Left" else "HandR"
		torch = preload("res://carried.gd").new()
		torch.start(gives)
		_mount.add_child(torch)
		seat_torch()
		torch.scale = Vector3.ONE*lerpf(1.0,Painted.of(painted).hand if painted else Character.HAND[rig],.7)
		_mount.visible = hand=="Left" or not tool
		_raised = 0.0
	if fern_preview and not painted:
		if hand=="Left":
			grip.L = 1.0
			Fern.left_fist(skeleton)
		else:
			grip.L = 0.0
			set_grip("Moonstone",stone_hand!=null and stone_hand.visible,true)
			set_grip("Sword",true,true)
	shade_from_fire(hand!="")
	redress_preview()
	if painted and tree:
		for item in held:
			carry(held[item],item)

# Through the closed fist, where the sword's grip goes.
func seat_torch():
	torch.position = fist()*Vector3(-1 if torch_hand=="Left" else 1,1,1)

func fist() -> Vector3:
	if painted:
		return Painted.grip(painted)
	if fern_preview:
		var centre: Array = Fern.items.Sword.centre_mm
		return Vector3(centre[0],centre[1],0)*.001
	return Character.grip(body)

# Its own flame would throw the bearer's shadow over half the view, so the
# bearer is left out of what firelight casts (lamps.gd OWN).
func shade_from_fire(own: bool):
	for part in find_children("*","MeshInstance3D",true,false):
		if own and part.layers==1:
			part.layers = 2
		elif not own and part.layers==2:
			part.layers = 1

func raise_torch(dt: float):
	_raised = move_toward(_raised,1.0,dt*RAISE) if dt>0 else 1.0
	var amount: float = smoothstep(0,1,_raised)*(1.0-float(tree.get("parameters/Down/blend_amount")))
	if torch_hand=="Right":
		amount *= 1.0-float(tree.get("parameters/Attack/blend_amount"))
	if amount<=.001:
		return
	hold_out("L" if torch_hand=="Left" else "R",REACHES,Vector3(.10,1.0,-.30),amount)

# One arm held out: from the shoulder to there (out, up, ahead), with what is
# in the fist pointing along stands. Both are in the way the traveller faces.
# The elbow goes toward sags.
func hold_out(side: String,reaches: Vector3,stands: Vector3,amount: float,sags:=Vector3(.35,-1,.15)):
	var hand := skeleton.find_bone("Hand"+side)
	var elbow := skeleton.get_bone_parent(hand)
	var arm := skeleton.get_bone_parent(elbow)
	var chest := skeleton.get_bone_global_pose(skeleton.get_bone_parent(arm))
	var upper := skeleton.get_bone_global_pose(arm)
	var lower := skeleton.get_bone_global_pose(elbow)
	var palm := skeleton.get_bone_global_pose(hand)
	var a := upper.origin.distance_to(lower.origin)
	var b := lower.origin.distance_to(palm.origin)
	# The way the traveller faces, in the skeleton's own space.
	var turn := (model.transform.basis*skeleton_turn()).orthonormalized().inverse()
	var out := -1.0 if side=="L" else 1.0
	var goal := turn*(Vector3(reaches.x*out,reaches.y,reaches.z)*((a+b)/.515))
	var reach := clampf(goal.length(),absf(a-b)+.01,(a+b)*.97)
	var along := goal.normalized()
	# The elbow hangs below the line from shoulder to hand, a little outward.
	var hang := turn*Vector3(sags.x*out,sags.y,sags.z)
	hang = (hang-along*hang.dot(along)).normalized()
	var cosine := clampf((a*a+reach*reach-b*b)/(2.0*a*reach),-1,1)
	var bent := upper.origin+(along*cosine+hang*sqrt(1.0-cosine*cosine))*a
	var held := upper.origin+along*reach
	var first := Quaternion((lower.origin-upper.origin).normalized(),(bent-upper.origin).normalized())
	var upper_turn := first*upper.basis.get_rotation_quaternion()
	var second := Quaternion((first*(palm.origin-lower.origin)).normalized(),(held-bent).normalized())
	var lower_turn := second*first*lower.basis.get_rotation_quaternion()
	# What is held stands up, leaning ahead, and the wrist follows the forearm.
	var up := turn*Vector3(stands.x*out,stands.y,stands.z).normalized()
	var back := (bent-held).normalized()
	back = (back-up*back.dot(up)).normalized()
	var palm_turn := Basis(back.cross(-up),back,-up).orthonormalized().get_rotation_quaternion()
	var root := chest.basis.get_rotation_quaternion()
	turn_bone(arm,root.inverse()*upper_turn,amount)
	turn_bone(elbow,upper_turn.inverse()*lower_turn,amount)
	turn_bone(hand,lower_turn.inverse()*palm_turn,amount)

# The left hand goes to a point on what is in the right fist, as far along it as
# that says.
func reach_for(on: Vector3,amount: float):
	var right := skeleton.get_bone_global_pose(skeleton.find_bone("HandR"))
	var size: float = Painted.of(painted).hand
	var there: Vector3 = right*(fist()+on*size)
	var along := (right.basis*Vector3.FORWARD).normalized()
	var hand := skeleton.find_bone("HandL")
	var elbow := skeleton.get_bone_parent(hand)
	var arm_ := skeleton.get_bone_parent(elbow)
	var upper := skeleton.get_bone_global_pose(arm_).origin
	var long := upper.distance_to(skeleton.get_bone_global_pose(elbow).origin)+skeleton.get_bone_global_pose(elbow).origin.distance_to(skeleton.get_bone_global_pose(hand).origin)
	var turn := (model.transform.basis*skeleton_turn()).orthonormalized()
	# The palm is a hand's breadth short of what it holds.
	var way := turn*(there-upper)
	way -= way.normalized()*.07*size
	way *= .515/long
	var points := turn*along
	hold_out("L",Vector3(-way.x,way.y,way.z),Vector3(-points.x,points.y,points.z),amount,Vector3(.7,-1,.1))

# Bend forward at a bone, as seen by whoever faces the way they do.
func tip(bone: int,angle: float):
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var side := (model.transform.basis*skeleton_turn()).orthonormalized().inverse()*Vector3.RIGHT
	var turn := Quaternion((parent.inverse()*side).normalized(),-angle)
	skeleton.set_bone_pose_rotation(bone,turn*skeleton.get_bone_pose_rotation(bone))

# ------------------------------------------------------------ a tool at work
# Something in the right fist in place of the sword while at a work
# (making/stage.gd). It lies along -z with the grip at the origin, as the torch
# does. One gesture: tool_pose is how high it is held, 0 low to 1 overhead, and
# how far it leans ahead, 0 upright to 1 flat.
var tool: Node3D
var tool_pose := Vector2.ZERO
var _tool_mount: BoneAttachment3D

# A rod out of the satchel, for as long as it is in their hands (tools.gd). At the
# water the work has one of its own to draw, line and all, and that takes its place.
var carried := ""
const CARRIED := Vector2(.22,.20)    # held low, and nearly upright

func show_tool(id: String):
	if id==carried:
		return
	carried = id
	if not tool or tool.has_meta("carried"):
		wield(null)

func wield(thing: Node3D):
	if not thing and carried:
		thing = preload("res://angler.gd").piece("ash_rod" if carried=="ash_rod" else "rod")
		thing.set_meta("carried",true)
		tool_pose = CARRIED
	if _tool_mount and is_instance_valid(_tool_mount):
		_tool_mount.free()
	_tool_mount = null
	tool = thing
	if thing and skeleton:
		_tool_mount = BoneAttachment3D.new()
		skeleton.add_child(_tool_mount)
		_tool_mount.bone_name = "HandR"
		_tool_mount.add_child(thing)
		thing.position = fist()
	if _mount and torch_hand=="Right":
		_mount.visible = thing==null
	redress_preview()

func raise_tool(_dt: float):
	var amount: float = (1.0-float(tree.get("parameters/Down/blend_amount")))*(1.0-float(tree.get("parameters/Attack/blend_amount")))
	if amount<=.001:
		return
	var high := tool_pose.x
	var lean := tool_pose.y*PI*.5
	hold_out("R",Vector3(.14,lerpf(-.24,.36,high),lerpf(-.38,-.16,high)),Vector3(.05,cos(lean),-sin(lean)-.02),amount)

# ------------------------------------------------------------ a bow
# In the left hand in place of the sword (bow.gd, archery.gd). There is no clip
# for drawing one: the arms are held out in code over whatever the body does.
var bow: Node3D
var bow_drawn := -1.0        # how far the string is back, 0 to 1; below 0 at rest
var bow_loaded := false
var _bow_mount: BoneAttachment3D
var _bow_up := 0.0

func show_bow(out: bool):
	if out==(bow!=null):
		return
	if _bow_mount and is_instance_valid(_bow_mount):
		_bow_mount.free()
	_bow_mount = null
	bow = null
	if out and skeleton:
		_bow_mount = BoneAttachment3D.new()
		skeleton.add_child(_bow_mount)
		_bow_mount.bone_name = "HandL"
		bow = preload("res://bow.gd").new()
		_bow_mount.add_child(bow)
		bow.position = fist()*Vector3(-1,1,1)
		bow.scale = Vector3.ONE*lerpf(1.0,Painted.of(painted).hand if painted else Character.HAND[rig],.7)
		_bow_up = 0.0
	if fern_preview and not painted:
		grip.L = 1.0 if bow else 0.0
		if bow:
			Fern.left_fist(skeleton)
		else:
			set_grip("Moonstone",stone_hand!=null and stone_hand.visible,true)
	redress_preview()

# Up quickly, down in its own time, so the end of a shot is seen.
func raise_bow(dt: float):
	_bow_up = move_toward(_bow_up,1.0 if bow_drawn>=0 else 0.0,dt*(7.0 if bow_drawn>=0 else 3.0)) if dt>0 else float(bow_drawn>=0)
	var amount: float = smoothstep(0,1,_bow_up)*(1.0-float(tree.get("parameters/Down/blend_amount")))
	if amount<=.001:
		bow.draw_to(Vector3.ZERO,0,false)
		return
	var back := maxf(0,bow_drawn)
	hold_out("L",Vector3(-.10,.03,-.50),Vector3(-.16,1,0),amount)
	hold_out("R",Vector3(-.16,.06,lerpf(-.33,-.10,back)),Vector3(0,.3,-1),amount,Vector3(1,.05,.5))
	var left := skeleton.get_bone_global_pose(skeleton.find_bone("HandL"))
	var right := skeleton.get_bone_global_pose(skeleton.find_bone("HandR"))
	var fingers: Vector3 = (left*bow.transform).affine_inverse()*(right*fist())
	bow.draw_to(fingers,amount if bow_drawn>=0 else 0.0,bow_loaded)

# At a run the forearm rolls outward, so that the bow leans away from the face
# as that arm swings forward. Most of the turn is the elbow's, as in roll_arm.
const BOW_ROLL := 25.0         # degrees

func roll_bow(amount: float):
	var hand := skeleton.find_bone("HandL")
	var elbow := skeleton.get_bone_parent(hand)
	var forearm := -skeleton.get_bone_rest(hand).origin.normalized()
	var turn := deg_to_rad(BOW_ROLL)*amount
	skeleton.set_bone_pose_rotation(elbow,skeleton.get_bone_pose_rotation(elbow)*Quaternion(forearm,turn*.6))
	skeleton.set_bone_pose_rotation(hand,Quaternion(forearm,turn*.4)*skeleton.get_bone_pose_rotation(hand))

func turn_bone(bone: int,to: Quaternion,amount: float):
	skeleton.set_bone_pose_rotation(bone,skeleton.get_bone_pose_rotation(bone).slerp(to.normalized(),amount))

# A hand with nothing in it hangs at ease, but for a swing and a fall.
func let_hands_hang(run: float):
	var calm: float = (1.0-float(tree.get("parameters/Attack/blend_amount")))*(1.0-float(tree.get("parameters/Down/blend_amount")))
	var lifted: float = smoothstep(0,1,_raised) if torch else 0.0
	# At a walk the arms swing clear by themselves for the most part, and at a run altogether.
	var aside: Array = skeleton.get_meta("aside",[0.0,0.0])
	var stands: float = calm*(1.0-run)*(1.0-.4*float(tree.get("parameters/Move/blend_amount")))
	Painted.hold_aside(self,"L",aside[0]*stands)
	Painted.hold_aside(self,"R",aside[1]*stands)
	Painted.let_hang(self,"R",calm*(1.0-grips("R"))*(0.0 if tool else 1.0-lifted if torch_hand=="Right" else 1.0),run)
	Painted.let_hang(self,"L",calm*(1.0-grips("L"))*(0.0 if bow or acting and acting.holds else 1.0-lifted if torch_hand=="Left" else 1.0),run)

func skeleton_turn() -> Basis:
	return (model.get_node("Traveler") as Node3D).transform.basis*skeleton.transform.basis

# Allocate only on first care. The shaders share the renderer clock, so
# both ends of a transfer breathe together without an extra light pass.
var ripple: MeshInstance3D
var halo: MeshInstance3D
var rim: ShaderMaterial
var glow_strength := 0.0

# An ember's healing is gold, the font's water is blue (0.62). Whoever poses the
# figure says which it is; a glow that is only fading keeps its colour.
const GILT := Color("ffd27a")
const WATER := Color("62dfff")
var from_water := false
var _watered := false
var _mending := 0.0

func show_mending(remaining: float):
	var fed := remaining>0 and remaining>=_mending
	_mending = remaining
	if not ripple:
		var ring := TorusMesh.new()
		ring.inner_radius = .43
		ring.outer_radius = .475
		ring.rings = 28
		ring.ring_segments = 5
		ripple = ornament(ring,Vector3.UP*.08,Vector3.ONE,"ffd27a",self)
		ripple.material_override = ShaderMaterial.new()
		ripple.material_override.shader = preload("res://art/healing_ring.gdshader")
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo = MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2.15,2.85)
		halo.mesh = quad
		halo.position.y = .86
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.material_override = ShaderMaterial.new()
		halo.material_override.shader = preload("res://art/healing.gdshader")
		add_child(halo)
		rim = ShaderMaterial.new()
		rim.shader = preload("res://art/healing_rim.gdshader")
	if fed and from_water!=_watered:
		_watered = from_water
		ripple.material_override.set_shader_parameter("tint",Tone.ink(WATER if _watered else GILT))
		for look in [halo.material_override,rim]:
			look.set_shader_parameter("water",float(_watered))
	var strength := smoothstep(0,.21,remaining)
	var tall := stature()
	halo.scale = Vector3(lerpf(1,tall,.6),tall,1)
	halo.position.y = .86*tall
	if strength==glow_strength:
		return
	glow_strength = strength
	halo.visible = strength>0
	ripple.visible = halo.visible
	ripple.scale = Vector3.ONE*maxf(.01,strength)*lerpf(1,tall,.6)
	halo.material_override.set_shader_parameter("strength",strength)
	rim.set_shader_parameter("strength",strength)
	overlay()

# A Healer giving their own Health (0.68, care.gd). The ember and the light about
# them turn deep red, it beats, and the colour goes out of their face the less
# they have left. A little of that stays when they stop.
const PALE := .6             # how much of its colour a face can lose
var giving := 0.0            # 0 to 1
var pale := 0.0
var _beats := -1
var _since := 9.0            # seconds since the last heartbeat
var _blanch: ShaderMaterial
var _blanch_of := []

# Two thumps, as heard: how much of them is left this long after the first.
static func throb(since: float) -> float:
	return clampf(exp(-since*9.0)+(.62*exp(-(since-.19)*10.0) if since>.19 else 0.0),0,1)

func show_giving(state,dt: float):
	var on: bool = state.giving>0 and state.health>0
	if on and (state.beats!=_beats or giving<=0):
		_since = 0.0
	_beats = state.beats if on else -1
	_since += dt
	giving = move_toward(giving,float(on),dt*(5.0 if on else 3.0)) if dt>0 else float(on)
	var left: float = clampf(state.health/state.vitality,0,1)
	# The first quarter hardly shows. After that anybody can see it.
	var wanted := PALE*smoothstep(1.0,.12,left) if on else 0.0
	pale = move_toward(pale,wanted,dt*(.6 if wanted>pale else .16)) if dt>0 else wanted
	var pulse := throb(_since)
	Ember.bleed(ember,giving,pulse)
	if rim:
		for look in [halo.material_override,rim]:
			look.set_shader_parameter("own",giving)
			look.set_shader_parameter("pulse",pulse)
		ripple.material_override.set_shader_parameter("tint",Tone.ink(GILT.lerp(Color("c81e14"),giving)))
	if not _blanch:
		_blanch = ShaderMaterial.new()
		_blanch.shader = preload("res://art/pale.gdshader")
		_blanch_of = []
	if _blanch_of!=[painted,guise]:
		_blanch_of = [painted,guise.duplicate()]
		_blanch.set_shader_parameter("ashen",Tone.ink(drained(Guise.swatch(painted,Guise.SKIN,guise[Guise.SKIN],guise)[0]) if guise.size()>Guise.SKIN and Guise.painted().has(painted) else Color(.6,.6,.6)))
	_blanch.set_shader_parameter("pale",pale)
	overlay()

# A colour with the blood gone out of it: greyer, a little lighter, a little cold.
static func drained(skin: Color) -> Color:
	var grey := skin.get_luminance()
	var out := skin.lerp(Color(grey,grey,grey),.8)
	return Color(clampf(out.r*1.18+.035,0,1),clampf(out.g*1.22+.045,0,1),clampf(out.b*1.28+.06,0,1))

# What lies over the figure, one over the other so that none hides another:
# paleness on the face, earth, moonlight, and the light of mending or of giving.
var soil := []               # what they wear, and the face (mud.gd), or nothing
var veil := []               # the same of somebody who is asleep (server/lucid.gd)
func dreamt():
	for i in 2:
		veil.append(ShaderMaterial.new())
		veil[i].shader = preload("res://art/lucid.gdshader")
# As pale as a dream on their own screen, for as long as nobody else sees them at all
# (a game master, server/gm.gd).
func seem(unseen: bool):
	if unseen==not veil.is_empty():
		return
	if unseen:
		dreamt()
	else:
		veil.clear()
	overlay()
# The dream they are in comes to its end: 1 is quite pale. Hair is cut out of its
# picture, where nothing can be laid over it, so its own colour goes.
const ASH := Color("cfdcf2")
var faded := 0.0
func fade(faint: float):
	if absf(faint-faded)<.004 and (faint>0 or faded==0):
		return
	faded = faint
	for look in veil:
		look.set_shader_parameter("faint",faint)
	for part in ["Hair","Beard"]:
		var piece: MeshInstance3D = skeleton.get_node_or_null(part)
		var paint = piece.get_surface_override_material(0) if piece else null
		if paint is ShaderMaterial and paint.get_shader_parameter("tint")!=null:
			if not piece.has_meta("own_tint"):
				piece.set_meta("own_tint",paint.get_shader_parameter("tint"))
			var own = piece.get_meta("own_tint")
			var ash = preload("res://tone.gd").ink(ASH)
			paint.set_shader_parameter("tint",own.lerp(ash,faint*.9) if typeof(own)==typeof(ash) else own)
	# The hair that three of the faces come with shares its paint with everybody's.
	var locks: MeshInstance3D = skeleton.get_node_or_null("FaceHair")
	if locks and locks.material_override is ShaderMaterial:
		if not locks.has_meta("shared") or locks.material_override!=locks.get_meta("mine"):
			locks.set_meta("shared",locks.material_override)
			locks.set_meta("mine",locks.material_override.duplicate())
		var all: ShaderMaterial = locks.get_meta("shared")
		var mine: ShaderMaterial = locks.get_meta("mine")
		var own = all.get_shader_parameter("hair" if all.get_shader_parameter("own_hair") else "hair_was")
		mine.set_shader_parameter("own_hair",true)
		mine.set_shader_parameter("hair",own.lerp(preload("res://tone.gd").ink(ASH),faint*.9))
		locks.material_override = mine
func overlay():
	var light: Material = rim if halo and halo.visible else null
	var over := [light,light]          # what they wear, and the face
	if light:
		light.set_shader_parameter("moonlit",float(moon!=null and moon.visible))
	if loan and loan.covers():
		loan.skin.set_shader_parameter("shared",float(light!=null))
		loan.skin.next_pass = light
		light = loan.skin
		over = [light,light]
	if moon and moon.visible:
		over = [moon.skin,moon.mask]
		for look in over:
			# Added up they would only be white: the blue stays inside, and
			# leaves the edges to the other.
			look.set_shader_parameter("shared",float(light!=null))
			look.next_pass = light
	# Earth is on them, and whatever shines lies over it.
	for i in soil.size():
		soil[i].next_pass = over[i]
		over[i] = soil[i]
	for i in veil.size():
		veil[i].next_pass = over[i]
		over[i] = veil[i]
	for part in Guise.Face.parts(skeleton):
		part.material_overlay = over[0]
	var face = skeleton.get_node_or_null("Face")
	if face:
		face.material_overlay = over[1]
		if pale>.004:
			_blanch.next_pass = over[1]
			face.material_overlay = _blanch

# The light at a game master's hands (handlight.gd). Nobody else has any.
var shining
# How far under the ground they still are, m, when they come up out of it (passing.gd).
# Whoever puts them where they stand takes it off.
var sunk := 0.0

# What they have borrowed, and whether they go on mending (loan.gd shown), or 0.
var loan                     # borrowed.gd
func borrow(what: int):
	if not loan and not what:
		return
	if not loan:
		loan = preload("res://borrowed.gd").new()
		add_child(loan)
	loan.tell(what)

# The Moon's light on them, as moonlight.gd shown() has it: how far up them it
# stands and how far it reaches, or nothing.
var moon                     # moonglow.gd
func moonlit(shown: Array):
	if not moon and not shown:
		return
	if not moon:
		moon = preload("res://moonglow.gd").new()
		add_child(moon)
	moon.shown = shown
