extends Node3D

# What a game master's hands do (docs/lore.md): the right has some of the Sun's light in it
# and the left some of the Moon's, and motes of both stay behind in the air wherever the
# hands have been. Only for show, and only the client's: nothing in play asks about it, and
# whoever wears the figure can do no more than anybody else. Made with the figure
# (traveler.gd mount), two draw calls, and nothing for anybody without one.

const Moonglow = preload("res://moonglow.gd")
const PAST := 9              # how many places each hand remembers (handlight.gdshader),
const EVERY := .2            # s between them
const LEAP := 3.0            # m in one step after which they are somewhere else, and nothing trails
const PALM := Vector3(0,-.085,0)    # from the wrist to the middle of the hand, in the hand's own space
# The colours are those of their gloves (tools/cloaked.py SUNLIGHT, MOONLIGHT).
const SIDES := {
	"HandR": {"deep": Vector3(1.0,.48,.10), "pale": Vector3(1.0,.82,.46)},
	"HandL": {"deep": Vector3(.16,.34,1.0), "pale": Vector3(.66,.80,1.0)}}
const WIDE := .50            # m from the hand to where its light ends
const BREATH := 4.2          # s from bright to bright
const SHINES := 1.05         # how strongly the thread, the stars and the hands do
const HEIGHT := 1.05         # m above their feet: where the light they throw about them comes from

var hands := []              # [what draws it, which bone, places], right and left
var level := 1.0             # how bright all of it is, for lamps.gd too: more as they come and go (passing.gd)
var _clock := 0.0
var _since := 0.0

func _init():
	for side in SIDES:
		var air := MeshInstance3D.new()
		air.mesh = quads()
		air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		air.custom_aabb = AABB(Vector3(-4,-2,-4),Vector3(8,5,8))
		var look := ShaderMaterial.new()
		look.shader = preload("res://art/handlight.gdshader")
		look.render_priority = 1
		look.set_shader_parameter("every",EVERY)
		look.set_shader_parameter("wide",WIDE)
		for name_ in SIDES[side]:
			look.set_shader_parameter(name_,SIDES[side][name_])
		air.material_override = look
		add_child(air)
		hands.append([air,side,PackedVector3Array()])

static var _quads: ArrayMesh
static func quads() -> ArrayMesh:
	if not _quads:
		_quads = Moonglow.quads()
	return _quads

func light_point() -> Vector3:
	return global_position+Vector3.UP*HEIGHT

# Every step of the figure, once its bones are where they will be drawn.
func advance(actor,dt: float):
	_clock = fposmod(_clock+dt,3600.0)
	_since += dt
	var next := _since>=EVERY
	if next:
		_since = fposmod(_since,EVERY)
	var bones: Skeleton3D = actor.skeleton
	for hand in hands:
		var now: Vector3 = bones.global_transform*(bones.get_bone_global_pose(bones.find_bone(hand[1]))*PALM)
		var places: PackedVector3Array = hand[2]
		if places.is_empty() or dt<=0 or places[0].distance_squared_to(now)>LEAP*LEAP:
			places.resize(PAST)
			places.fill(now)
		elif next:
			places.insert(1,now)
			places.resize(PAST)
		places[0] = now
		hand[2] = places
		var look: ShaderMaterial = hand[0].material_override
		look.set_shader_parameter("path",places)
		look.set_shader_parameter("since",_since)
		look.set_shader_parameter("clock",_clock)
		# Or the ground would cut it off in a line as they come up through it.
		look.set_shader_parameter("shows",smoothstep(0,1,clampf((now.y-global_position.y-actor.sunk)/WIDE,0,1)) if actor.sunk>0 else 1.0)
	var cloth: StandardMaterial3D = bones.get_node("Outfit").get_surface_override_material(0)
	if cloth:
		cloth.emission_energy_multiplier = SHINES*level*(.90+.10*sin(_clock*TAU/BREATH))
