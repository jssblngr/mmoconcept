extends Node3D

const MODEL = preload("res://art/traveler.glb")
const CLIPS = ["Idle","Walk","Run","Hit","Swing","Fall"]
var model := MODEL.instantiate()
var player: AnimationPlayer
var skeleton: Skeleton3D
var tree := AnimationTree.new()
var graph := AnimationNodeBlendTree.new()
var phase := 0.0
var speed := 0.0
var time := 0.0
var fallen := 0.0
var reaction := 1.0
var previous_flash := 0.0

func _ready():
	add_child(model)
	player = model.get_node("AnimationPlayer")
	skeleton = model.get_node("Traveler/Skeleton3D")
	var mesh: MeshInstance3D = skeleton.get_node("Outfit")
	# Compatibility needs explicit vertex albedo on this imported skin.
	mesh.material_override = preload("res://art/traveler.tres")
	for clip in CLIPS:
		var anim := AnimationNodeAnimation.new()
		anim.animation = clip
		graph.add_node(clip,anim)
		graph.add_node(clip+"Clock",AnimationNodeTimeSeek.new())
		graph.connect_node(clip+"Clock",0,clip)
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

func blend(label: String, a: String, b: String):
	graph.add_node(label,AnimationNodeBlend2.new())
	graph.connect_node(label,0,a)
	graph.connect_node(label,1,b)

func sample(clip: String, t: float):
	tree.set("parameters/"+clip+"Clock/seek_request",t)

func pose(travel: Vector2, dt: float, state):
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
	if gem:
		gem.scale = Vector3.ONE*(.09+.004*sin(time*3)+.022*smoothstep(.38,.85,state.pulse))
	var elapsed: float = state.INTERVAL - state.cooldown
	var facing: Vector2 = state.swing_direction if elapsed < .28 else travel
	if state.health <= 0:
		fallen = minf(1,fallen+dt)
	elif not facing.is_zero_approx():
		rotation.y = lerp_angle(rotation.y,-atan2(facing.x,facing.y),.32)
	var distance := travel.length()
	speed = move_toward(speed,distance/dt if dt>0 else 0.0,dt*42)
	# Walk and run share foot phase. Scale cadence with the shortened stride near idle.
	var run := smoothstep(1.85,4.6,speed)
	var moving := minf(speed/.9,1)
	phase = fposmod(phase + distance/(lerpf(1.38,3.15,run)*maxf(.22,moving)),1)
	if state.flash > previous_flash:
		reaction = 0
	previous_flash = state.flash
	reaction += dt
	sample("Idle",fposmod(time,player.get_animation("Idle").length))
	sample("Walk",phase)
	sample("Run",phase*player.get_animation("Run").length)
	sample("Hit",reaction)
	sample("Swing",elapsed)
	sample("Fall",fallen)
	tree.set("parameters/Stride/blend_amount",run)
	tree.set("parameters/Move/blend_amount",moving)
	tree.set("parameters/Flinch/blend_amount",sin(PI*clampf(reaction/player.get_animation("Hit").length,0,1)))
	tree.set("parameters/Attack/blend_amount",smoothstep(0,.05,elapsed)*(1-smoothstep(.31,.43,elapsed)))
	tree.set("parameters/Down/blend_amount",smoothstep(0,.12,fallen))
	tree.advance(0)

# Visual only. The arc follows the baked motion even as the actor turns.
func arc_anchor() -> Vector3:
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("HandR"))
	return hand * Vector3(0,-.051,-.79)

# Share immutable skins across actors. Only the live skeleton owns animation state.
const CUTS = {"ember": MODEL, "tide": preload("res://art/tide.glb"),
	"host":preload("res://art/host.glb"), "care":preload("res://art/care.glb"),
	"reed":preload("res://art/reed.glb"), "loom":preload("res://art/loom.glb"),
	"factor":preload("res://art/factor.glb"),
	"fern": preload("res://art/fern.glb"), "dusk": preload("res://art/dusk.glb"),
	"": preload("res://art/tunic.glb")}
static var skins := {}
var circlet: BoneAttachment3D

func dress(cut: String, head: String):
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	if not skins.has(cut):
		var source = CUTS[cut].instantiate()
		var part = source.get_node("Traveler/Skeleton3D/Outfit")
		skins[cut] = [part.mesh,part.skin]
		source.free()
	outfit.mesh = skins[cut][0]
	outfit.skin = skins[cut][1]
	if head == "" and not circlet:
		return
	if not circlet:
		circlet = BoneAttachment3D.new()
		skeleton.add_child(circlet)
		circlet.bone_name = "Head"
		var band := TorusMesh.new()
		band.inner_radius = .106
		band.outer_radius = .125
		band.rings = 24
		band.ring_segments = 6
		ornament(band,Vector3(0,.168,0),Vector3(1,1.4,1.15),"efb24c")
		for side in [-1,1]:
			ornament(SphereMesh.new(),Vector3(side*.107,.208,0),Vector3(.045,.15,.05),"e05328").rotation.z = -.43*side
	circlet.visible = head != ""

func ornament(shape: Mesh, offset: Vector3, dims: Vector3, tint: String, parent: Node = null) -> MeshInstance3D:
	var jewel := MeshInstance3D.new()
	jewel.mesh = shape
	jewel.position = offset
	jewel.scale = dims
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	jewel.material_override = material
	(parent if parent else circlet).add_child(jewel)
	return jewel

# Stable development palette. Keep the actual purchased cuts unchanged.
func dye(who: String):
	var outfit = skeleton.get_node("Outfit")
	var cloth = preload("res://art/traveler.tres").duplicate()
	cloth.albedo_color = Color(["fff4df","d4ebff","ffdbbd","dbffde"][who.hash()%4])
	outfit.material_override = cloth

func show_arc(streak,state):
	var elapsed: float = state.INTERVAL-state.cooldown
	streak.visible = elapsed>=.08 and elapsed<.25 and state.health>0
	if streak.visible:
		var tip := arc_anchor()
		streak.position.y = tip.y
		streak.rotation.y = atan2(-tip.x,-tip.z)-.935

# Attach to the live rig so the same regalia fits every cut and the satchel.
var regalia := []
var identity := ""
var gem: MeshInstance3D

func badge(bone: String) -> BoneAttachment3D:
	var joint := BoneAttachment3D.new()
	skeleton.add_child(joint)
	joint.bone_name = bone
	regalia.append(joint)
	return joint

func identify(role: String,ready_stone: bool):
	var key := role+str(ready_stone)
	if identity==key:
		return
	identity = key
	for joint in regalia:
		joint.queue_free()
	regalia.clear()
	gem = null
	if role=="Fighter":
		for side in [-1,1]:
			var arm := badge("ArmL" if side<0 else "ArmR")
			ornament(SphereMesh.new(),Vector3(side*.08,-.046,0),Vector3(.35,.32,.44),"233752",arm)
			ornament(SphereMesh.new(),Vector3(side*.08,-.015,0),Vector3(.41,.21,.51),"e69a35",arm)
			ornament(SphereMesh.new(),Vector3(side*.08,.035,0),Vector3(.34,.25,.43),"425878",arm)
	elif role=="Healer":
		var chest := badge("Chest")
		for side in [-1,1]:
			ornament(SphereMesh.new(),Vector3(side*.19,.37,0),Vector3(.28,.15,.44),"fff3c9",chest).rotation.z = side*.38
			ornament(SphereMesh.new(),Vector3(side*.21,.325,0),Vector3(.29,.14,.45),"178d8b",chest).rotation.z = side*.38
		if ready_stone:
			var hand := badge("HandL")
			var center := Vector3(-.045,-.065,-.042)
			var ring := TorusMesh.new()
			ring.inner_radius = .049
			ring.outer_radius = .063
			ring.rings = 20
			ring.ring_segments = 6
			ornament(ring,center,Vector3.ONE,"ffc665",hand).rotation.x = 1.05
			gem = ornament(SphereMesh.new(),center,Vector3.ONE*.09,"73fff3",hand)
			gem.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

# One short rising ring on the recipient, visible even behind the healer.
var ripple: MeshInstance3D

func show_mending(remaining: float):
	if not ripple:
		var ring := TorusMesh.new()
		ring.inner_radius = .44
		ring.outer_radius = .47
		ring.rings = 28
		ring.ring_segments = 5
		ripple = ornament(ring,Vector3.ZERO,Vector3.ONE,"83ffdf",self)
		ripple.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.visible = remaining>0
	var phase_left := remaining/.65
	ripple.position.y = 1.7-1.55*phase_left
	ripple.scale = Vector3.ONE*(.26+.83*sin(PI*phase_left))
