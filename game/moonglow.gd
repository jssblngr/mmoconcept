extends Node3D

# What it looks like when the Moon's light stands on somebody (moonlight.gd):
# on their body, in the air about them, and in ripples over the ground they walk
# on. The light by which one sees is one of lamps.gd's. Client only and only for
# show. Made the first time somebody has any, and does nothing while they don't.

const NET := .62             # how much of the light's reach the ripples cover
const SPECKS := 14
const STEPS := 8
const RING := 2.4            # seconds until a ring has gone
const CREST := 3.6           # and until the wide one has, when it is all on them
const WIDE := 9.0            # how far that one goes, m
const WATER := .45           # where it begins on them, m: as high as they stand in the pool
const HEIGHT := 1.45         # where on them the light is, m
static var dark := 1.0       # how much of it shows: nothing by day (lamps.gd)
static var ripples := true   # whether the ground has any (display.gd)
static var _haze: ArrayMesh
static var _box: BoxMesh

var shown := []              # what the server says of it (moonlight.gd shown)
var own := false             # whether it is their own, and shows the rocks in the lagoon
var level := 0.0             # how far up them it stands now
var reach := 0.0
var skin := ShaderMaterial.new()
var mask := ShaderMaterial.new()    # the same on the face, where it gives way to paleness
var haze := MeshInstance3D.new()
var water := MeshInstance3D.new()
var rings := []              # [east, south, seconds, how hard], newest last
var _crest := CREST          # seconds since then
var _from := Vector2.ZERO    # and where
var _goal := 0.0
var _up := false             # whether it is climbing up them
var _rising := 0.0           # which has to be seen, and then settles
var _worn := false
var _foot := 0
var _rest := 0.0

func _init():
	skin.shader = preload("res://art/moonlit.gdshader")
	mask.shader = skin.shader
	if not _haze:
		_haze = quads()
		_box = BoxMesh.new()
	for part in [[haze,_haze,preload("res://art/moonhaze.gdshader")],[water,_box,preload("res://art/moonwater.gdshader")]]:
		part[0].mesh = part[1]
		part[0].material_override = ShaderMaterial.new()
		part[0].material_override.shader = part[2]
		part[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part[0])
	haze.custom_aabb = AABB(Vector3(-2,-.5,-2),Vector3(4,4,4))
	water.material_override.render_priority = -1
	visible = false

static func quads(many := SPECKS+1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		for q in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(q)
			st.set_uv2(Vector2(i,0))
			st.add_vertex(Vector3.ZERO)
	return st.commit()

func light_point() -> Vector3:
	return global_position+Vector3.UP*HEIGHT

# Every step of the figure it stands on.
func advance(actor,dt: float):
	var goal: float = shown[0] if shown else 0.0
	if shown:
		reach = shown[1]
		own = shown.size()>2 and shown[2]
	# It has come all the way up.
	if goal>=1.0 and _goal>.9 and _goal<1.0:
		_crest = 0.0
		_from = Vector2(global_position.x,global_position.z)
	if goal!=_goal:
		_up = goal>_goal and goal<1.0
	_goal = goal
	_rising = move_toward(_rising,float(_up),dt if _up else dt*.3)
	if level<=0 and goal<=0:
		return
	# The server tells of its last seconds one at a time.
	level = goal if dt<=0 else move_toward(level,goal,dt*.5)
	var strength := smoothstep(0.0,.12,level)*dark
	visible = strength>0
	# Again when there is something new for it to lie on, as after a change of
	# clothes. What else lies there is known to the figure alone (traveler.gd).
	if visible!=_worn or visible and actor.Guise.Face.parts(actor.skeleton).any(func(part): return part.material_overlay==null):
		_worn = visible
		actor.overlay()
	if not visible:
		rings.clear()
		return
	var tall: float = 1.75*actor.stature()
	for look in [skin,mask]:
		look.set_shader_parameter("level",level)
		look.set_shader_parameter("strength",dark)
		look.set_shader_parameter("rising",_rising)
		look.set_shader_parameter("tall",tall)
		look.set_shader_parameter("low",WATER/tall)
	mask.set_shader_parameter("strength",dark*(1.0-clampf(actor.pale*2.5,0.0,.9)))
	_crest = minf(CREST,_crest+dt)
	haze.material_override.set_shader_parameter("strength",(lerpf(level*level,level,_rising)+1.4*exp(-_crest*2.4)*float(_crest<CREST))*dark)
	haze.material_override.set_shader_parameter("tall",tall)
	water.visible = ripples
	if ripples:
		tread(actor,dt)
		var look: ShaderMaterial = water.material_override
		var across := reach*NET
		var box := maxf(across,WIDE) if _crest<CREST else across
		water.scale = Vector3(box*2,7,box*2)
		look.set_shader_parameter("reach",across)
		look.set_shader_parameter("crest",Vector4(_from.x,_from.y,_crest/CREST,WIDE))
		look.set_shader_parameter("strength",level*dark)
		look.set_shader_parameter("stands",global_position)

# A ring for every footfall, and now and then one for somebody who only stands.
func tread(actor,dt: float):
	for ring in rings:
		ring[2] += dt
	rings = rings.filter(func(r): return r[2]<RING)
	var foot := int(actor.phase*2.0)
	_rest += dt
	var hard := 0.0
	if foot!=_foot and actor.speed>.3:
		hard = 1.0
	elif _rest>2.6:
		hard = .55
	if hard>0 and actor.fallen<=0:
		_rest = 0.0
		var side: Vector3 = actor.global_basis.x*(.11 if foot else -.11) if hard==1.0 else Vector3.ZERO
		rings.append([global_position.x+side.x,global_position.z+side.z,0.0,hard*level])
		if rings.size()>STEPS:
			rings.pop_front()
	_foot = foot
	var told := PackedVector4Array()
	for ring in rings:
		told.append(Vector4(ring[0],ring[1],ring[2],ring[3]))
	told.resize(STEPS)
	water.material_override.set_shader_parameter("steps",told)
