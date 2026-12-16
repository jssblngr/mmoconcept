extends Node3D

const Character = preload("res://character.gd")
const CLIPS = ["Idle","Walk","Run","Hit","Swing","Fall"]
# Each pair shares a rig and six clips. Order also defines the solo F7 cycle.
const LABELS := {"human":"human", "elf":"elf", "dwarf_m":"male dwarf", "dwarf_f":"female dwarf"}
const STRIDES := {"human":Vector2(1.38,3.15), "dwarf_m":Vector2(1.04,2.32)}
var rig_id := "human"
var model: Node3D = Character.BODIES["human"].instantiate()
var body := "human"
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
	preload("res://daylight.gd").footing(self,.95)
	player = model.get_node("AnimationPlayer")
	skeleton = model.get_node("Traveler/Skeleton3D")
	# The imported pieces are a library. One merged, dyed mesh is what draws.
	for child in skeleton.get_children():
		child.free()
	var mesh := MeshInstance3D.new()
	mesh.name = "Outfit"
	skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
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
	var elapsed: float = state.INTERVAL - state.cooldown
	# Corrections and collision slides move the feet but must never steer
	# the character. Only the opening swing briefly faces its strike.
	var facing: Vector2 = state.swing_direction if elapsed < .28 else state.facing
	if state.health <= 0:
		fallen = minf(1,fallen+dt)
	elif steer_body and not facing.is_zero_approx():
		var angle := -atan2(facing.x,facing.y)
		rotation.y = angle if dt==0 else lerp_angle(rotation.y,angle,.32)
	var distance := travel.length()
	speed = move_toward(speed,distance/dt if dt>0 else 0.0,dt*42)
	# Walk and run share foot phase. Scale cadence with the shortened stride near idle.
	var run := smoothstep(1.85,4.6,speed)
	var moving := minf(speed/.9,1)
	var strides: Vector2 = STRIDES[rig_id]
	phase = fposmod(phase + distance/(lerpf(strides.x,strides.y,run)*maxf(.22,moving)),1)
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

# Wearable cuts by mantle id. Residents' own cuts keep their names for the map.
const CUTS = {"": "", "ember": "Ember", "fern": "Fern", "dusk": "Dusk", "tide": "Tide",
	"host": "", "factor": "", "care": "Fern", "loom": "Tide", "reed": "Dusk"}
# Mantle wool and trim. A hood is cut from the same cloth.
const MANTLES = {"Ember": ["df6326","fbb543"], "Fern": ["365034","e8b357"],
	"Dusk": ["59387c","f9d390"], "Tide": ["247f8b","e3ad50"]}
# The Healer's white is unbleached well linen: pale, never paper white.
const LINEN := "eee7d6"
# Residents: wool, hair, skin, and body.
const RESIDENTS = {"host": ["994229","dbb384","a55836","human"], "loom": ["974160","332023","864528","human"],
	"reed": ["343149","b9b6ac","d9b494","elf"], "factor": ["be8732","734329","d79158","human"],
	"care": ["d4c990","c5bda4","ad6241","human"]}
const LOOKS = {"human": {"skin":"c98a68","hair":"3b2418"}, "elf": {"skin":"d9a98a","hair":"aaa49a"},
	"dwarf_m":{"skin":"c48a68","hair":"78361e"}, "dwarf_f":{"skin":"b87656","hair":"472330"}}
const Tailoring = preload("res://tailoring.gd")
var attire := []
# What the character is wearing, by piece. Tests and the healing glow read this.
var wearing: Array = []
var hooded := false
# Residents may wear a beard; a character creator would set this too.
var beard := false

func outfit_from(book):
	var w = book.worn
	dress(w.Mantle,w.Head,w.Shirt,w.Pants,w.Boots,book.hood)

# Development and residents: change the body under the same clothes.
func set_body(next: String):
	if next==body or not Character.BODIES.has(next):
		return
	shape(next)
	var again := attire
	attire = []
	if again.size():
		dress.callv(again)

func shape(next: String):
	# Keep the animation graph, phase, attachments and outfit node across a rig swap.
	var target := "dwarf_m" if next.begins_with("dwarf_") else "human"
	if target!=rig_id:
		var source: Node = Character.BODIES[target].instantiate()
		var rest: Skeleton3D = source.get_node("Traveler/Skeleton3D")
		var clips: AnimationPlayer = source.get_node("AnimationPlayer")
		tree.active = false
		tree.anim_player = NodePath()
		for i in skeleton.get_bone_count():
			var j := rest.find_bone(skeleton.get_bone_name(i))
			skeleton.set_bone_rest(i,rest.get_bone_rest(j))
		skeleton.reset_bone_poses()
		player.remove_animation_library("")
		player.add_animation_library("",clips.get_animation_library(""))
		tree.clear_caches()
		tree.anim_player = tree.get_path_to(player)
		tree.active = true
		source.free()
		rig_id = target
	body = next
	model.scale = Vector3.ONE*(1.035 if body=="elf" else 1.0)

func dress(cut: String, head: String, shirt:="npc", pants:="", boots:="", hood:=false):
	var next := [cut,head,shirt,pants,boots,hood]
	if attire==next:
		return
	attire = next
	var resident: Array = RESIDENTS.get(cut,[])
	if resident and body!=resident[3]:
		shape(resident[3])
	var mantle: String = CUTS.get(cut,"")
	var names := ["Skin","Hands","Eyes","Lashes","Brows"]
	var palette: Dictionary = LOOKS[body].duplicate()
	var top: Color = Tailoring.DYES.get(shirt,Color("8e7652"))
	names.append("Linen" if shirt=="white" else "Tunic")
	if shirt=="white":
		top = Color(LINEN)
	names.append_array(["Belt","Breeches","Boots"])
	if mantle:
		names.append(mantle)
		palette.mantle = MANTLES[mantle][0]
		palette.mantle_trim = MANTLES[mantle][1]
	if resident:
		# Residents wear their own wool: the mantle if they have one, else the shirt.
		if mantle:
			palette.mantle = resident[0]
		else:
			top = Color(resident[0])
		palette.hair = resident[1]
		palette.skin = resident[2]
	hooded = hood and mantle!=""
	names.append("Hood" if hooded else "Hair")
	if (beard or body=="dwarf_m") and Character.has_piece(body,"Beard"):
		names.append("Beard")
	if shirt!="npc":
		names.append("Sword")
	if head!="" and not hooded:
		names.append("Circlet")
	palette.shirt = top.to_html(false)
	palette.shirt_trim = top.darkened(.3).to_html(false)
	palette.pants = Tailoring.DYES.get(pants,Color("332723")).to_html(false)
	palette.boots = Tailoring.DYES.get(boots,Color("30241e")).to_html(false)
	wearing = names
	var outfit: MeshInstance3D = skeleton.get_node("Outfit")
	outfit.mesh = Character.build(body,names,palette)
	outfit.skin = Character.skin(body)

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
	var outfit = skeleton.get_node("Outfit")
	var cloth = Character.material(body).duplicate()
	cloth.set_shader_parameter("tint",Color(["fff4df","d4ebff","ffdbbd","dbffde"][who.hash()%4]))
	outfit.material_override = cloth

func show_arc(streak,state):
	var elapsed: float = state.INTERVAL-state.cooldown
	streak.visible = elapsed>=.08 and elapsed<.25 and state.health>0
	if streak.visible:
		var tip := arc_anchor()
		streak.position.y = tip.y
		streak.rotation.y = atan2(-tip.x,-tip.z)-.935

# Keep the tool attached across changes of clothing.
var stone_hand: BoneAttachment3D

func show_stone(equipped: bool):
	if stone_hand:
		stone_hand.visible = equipped
		return
	if not equipped:
		return
	stone_hand = BoneAttachment3D.new()
	skeleton.add_child(stone_hand)
	stone_hand.bone_name = "HandL"
	var center := Vector3(-.045,-.065,-.042)
	var ring := TorusMesh.new()
	ring.inner_radius = .049
	ring.outer_radius = .063
	ring.rings = 20
	ring.ring_segments = 6
	ornament(ring,center,Vector3.ONE,"ffc665",stone_hand).rotation.x = 1.05
	var gem := ornament(SphereMesh.new(),center,Vector3.ONE*.09,"73fff3",stone_hand)
	gem.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

# Allocate only on first care. The shaders share the renderer clock, so
# both ends of a transfer breathe together without an extra light pass.
var ripple: MeshInstance3D
var halo: MeshInstance3D
var rim: ShaderMaterial
var glow_strength := 0.0

func show_mending(remaining: float):
	if not ripple:
		var ring := TorusMesh.new()
		ring.inner_radius = .43
		ring.outer_radius = .475
		ring.rings = 28
		ring.ring_segments = 5
		ripple = ornament(ring,Vector3.UP*.08,Vector3.ONE,"62dfff",self)
		ripple.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	var strength := smoothstep(0,.21,remaining)
	if strength==glow_strength:
		return
	glow_strength = strength
	halo.visible = strength>0
	ripple.visible = halo.visible
	ripple.scale = Vector3.ONE*maxf(.01,strength)
	halo.material_override.set_shader_parameter("strength",strength)
	rim.set_shader_parameter("strength",strength)
	skeleton.get_node("Outfit").material_overlay = rim if halo.visible else null
