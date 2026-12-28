extends Node3D

# What it looks like when somebody has borrowed from the Sun (loan.gd): on their body,
# and in the air about them. It lights nothing. Client only and only for show. Made
# the first time somebody has any, and does nothing while they don't.

const Moonglow = preload("res://moonglow.gd")
const COMES := .22           # seconds until all of it shows,
const GOES := .8             # and until it has gone
const BURST := .55           # and until what comes over them at first has

var having := ""             # which, as the server says (loan.gd shown)
var level := 0.0
var skin := ShaderMaterial.new()
var air := MeshInstance3D.new()
var _burst := 0.0
var _worn := false

func _init():
	skin.shader = preload("res://art/borrowed.gdshader")
	air.mesh = quads()
	air.material_override = ShaderMaterial.new()
	air.material_override.shader = preload("res://art/borrowed_air.gdshader")
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.custom_aabb = AABB(Vector3(-2,-.5,-2),Vector3(4,4,4))
	add_child(air)
	visible = false

static var _quads: ArrayMesh
static func quads() -> ArrayMesh:
	if not _quads:
		_quads = Moonglow.quads()
	return _quads

func tell(what: String):
	if what!=having:
		having = what
		if what:
			_burst = 1.0

# Every step of the figure it is on.
func advance(actor,dt: float):
	if having=="" and level<=0:
		return
	level = move_toward(level,float(having!=""),dt/(COMES if having else GOES)) if dt>0 else float(having!="")
	_burst = maxf(0.0,_burst-dt/BURST)
	visible = level>0
	# Again when there is something new for it to lie on, as after a change of clothes.
	if visible!=_worn or visible and actor.Guise.Face.parts(actor.skeleton).any(func(part): return part.material_overlay==null):
		_worn = visible
		actor.overlay()
	for look in [skin,air.material_override]:
		look.set_shader_parameter("strength",level)
		look.set_shader_parameter("burst",_burst)
		look.set_shader_parameter("tall",1.75*actor.stature())
