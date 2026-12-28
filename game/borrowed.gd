extends Node3D

# What it looks like when somebody has borrowed something (loan.gd shown): the Sun's
# warmth on their body, the Moon's at a healer's hands, and on whoever goes on mending
# from those. It lights nothing. Client only and only for show. Made the first time
# somebody has any, and does nothing while they don't.

const Moonglow = preload("res://moonglow.gd")
const Loan = preload("res://loan.gd")
const COMES := .22           # seconds until all of it shows,
const GOES := .8             # and until it has gone
const BURST := .55           # and until what comes over them at first has
const PALM := .95            # how tall the air about a hand is, m
const TURNS := 2.6           # seconds from one to the other and back, for somebody with both on them

# One thing that comes and goes.
class Part:
	var level := 0.0
	var burst := 0.0
	var on := false
	func tell(now: bool):
		if now and not on:
			burst = 1.0
		on = now
	func advance(dt: float):
		level = move_toward(level,float(on),dt/(COMES if on else GOES)) if dt>0 else float(on)
		burst = maxf(0.0,burst-dt/BURST)

var warm := Part.new()       # the Sun's on them
var green := Part.new()      # and what goes on mending
var hands := Part.new()      # the Moon's, at their hands
var level := 0.0             # how much of anything lies on their body
var skin := ShaderMaterial.new()
var air := cloud()
var palms := []
var _worn := false
var _time := 0.0

func _init():
	skin.shader = preload("res://art/borrowed.gdshader")
	add_child(air)
	visible = false

static var _quads: ArrayMesh
static func cloud() -> MeshInstance3D:
	if not _quads:
		_quads = Moonglow.quads()
	var out := MeshInstance3D.new()
	out.mesh = _quads
	out.material_override = ShaderMaterial.new()
	out.material_override.shader = preload("res://art/borrowed_air.gdshader")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-2,-.5,-2),Vector3(4,4,4))
	return out

func tell(what: int):
	warm.tell(what&Loan.WARM!=0)
	green.tell(what&Loan.GROWS!=0)
	hands.tell(what&Loan.HANDS!=0)
	if hands.on and palms.is_empty():
		for side in ["HandL","HandR"]:
			var palm := cloud()
			palm.material_override.set_shader_parameter("moon",1.0)
			palm.material_override.set_shader_parameter("tall",PALM)
			palm.set_meta("bone",side)
			add_child(palm)
			palms.append(palm)

# Whether any of it lies on their body, and not only at their hands (traveler.gd overlay).
func covers() -> bool:
	return visible and level>0

# Every step of the figure it is on.
func advance(actor,dt: float):
	if not (warm.on or green.on or hands.on) and not visible:
		return
	for part in [warm,green,hands]:
		part.advance(dt)
	_time += dt
	level = maxf(warm.level,green.level)
	visible = level>0 or hands.level>0
	# Again when there is something new for it to lie on, as after a change of clothes.
	if covers()!=_worn or covers() and actor.Guise.Face.parts(actor.skeleton).any(func(part): return part.material_overlay==null):
		_worn = covers()
		actor.overlay()
	air.visible = level>0
	if level>0:
		# Both at once: now one, now the other.
		var moon := green.level/(green.level+warm.level)
		if warm.level>0 and green.level>0:
			moon = lerpf(moon,smoothstep(-.35,.35,sin(_time*TAU/TURNS)),minf(warm.level,green.level))
		for look in [skin,air.material_override]:
			look.set_shader_parameter("strength",level)
			look.set_shader_parameter("moon",moon)
			look.set_shader_parameter("burst",maxf(warm.burst,green.burst))
			look.set_shader_parameter("tall",1.75*actor.stature())
	for palm in palms:
		palm.visible = hands.level>0
		if palm.visible:
			var bone: int = actor.skeleton.find_bone(palm.get_meta("bone"))
			if bone<0:
				palm.visible = false
				continue
			var at: Vector3 = to_local(actor.skeleton.global_transform*actor.skeleton.get_bone_global_pose(bone).origin)
			palm.position = at-Vector3.UP*PALM*.55
			var look: ShaderMaterial = palm.material_override
			look.set_shader_parameter("feet",palm.position.y)
			look.set_shader_parameter("strength",hands.level*2.6)
			look.set_shader_parameter("burst",hands.burst)
