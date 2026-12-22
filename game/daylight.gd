extends RefCounted
# The world's light: one shadowed lamp in the sky (the sun by day, the moon by
# night) against a cooler fill. Since 0.43 it follows the hour (clock.gd).
#
# At CALM (16:00) every value is the late-afternoon light the world was
# painted in: a stronger sun against a weaker, bluer fill, so sunlit routes
# and sheltered edges read as different places. Night is moonlit, never
# black: a traveller, a creature and a path must all still read at play zoom.
# The tonemap stays linear so lamps, windows and the approved healing glow
# keep their exact brightness; that is also why they seem to light up as the
# world darkens round them. Prototype tuning.

const Clock = preload("res://clock.gd")
# hour, lamp colour, lamp energy, fill colour, fill energy, haze, zenith,
# saturation, contrast. Blended between rows, round midnight.
const HOURS := [
	[0.0,"86a6f2",.62,"5470bc",.50,"24355c","0b152d",.84,1.04],
	[4.5,"86a6f2",.58,"5672ba",.50,"2f4268","14203f",.84,1.04],
	[5.2,"d8a9b4",.0,"8a90c8",.80,"9a8ca6","41578a",.84,1.03],
	[6.0,"ffbd92",1.2,"94a2d0",.74,"ecc2ab","7496c4",.88,1.04],
	[8.0,"ffdcb2",1.12,"93aad6",.70,"dcd7cd","6f9dcc",.86,1.07],
	[11.5,"fff1da",.90,"96b0da",.68,"cbdce5","6a9fd2",.86,1.08],
	[14.0,"ffe9c6",.95,"92acd8",.67,"c8d9e0","6c9dcc",.86,1.08],
	[16.0,"ffdcae",1.06,"8fa9d4",.66,"c3d3da","6f9bc6",.86,1.08],
	[18.0,"ffc88c",1.18,"939fce",.68,"e6cbaa","7190be",.88,1.06],
	[19.7,"ffa274",1.3,"9490cc",.70,"f2a474","5f6fae",.88,1.04],
	[20.5,"e08a86",.0,"8886c8",.84,"b0747c","3a4a80",.86,1.03],
	[21.2,"86a6f2",.56,"5a74bc",.56,"35466e","14203f",.84,1.04],
]
# Where the lamp stands: hour, pitch, yaw. The sun rises east, passes the
# south and sets north-west, where the fixed camera looks from high ground
# (vista.gd). It never drops below 19 degrees, so shadows stay on screen.
const SUN := [[5.2,-19.0,104.0],[8.0,-29.0,76.0],[11.0,-50.0,34.0],[13.0,-55.0,-10.0],[16.0,-41.0,-67.0],[18.4,-26.0,-108.0],[20.5,-19.0,-146.0]]
const MOON := [[20.5,-26.0,62.0],[24.6,-54.0,8.0],[29.2,-30.0,-58.0]]
const SUN_UP := 5.2
const SUN_DOWN := 20.5
# The lamp's direction moves in small steps: a shadow edge that crawls every
# frame shimmers, one that shifts a centimetre each second does not.
const STEP := 1.0

var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial     # set by vista.gd
var hour := -1.0
var now := {}
var _clock := STEP

# Still scenes (the studio, the prop shelf) only want the lamp at CALM.
static func build(parent: Node, camera: Camera3D) -> DirectionalLight3D:
	return kindle(parent,camera).sun

# A light whose hour can move on (coast.gd).
static func kindle(parent: Node, camera: Camera3D):
	var light = new()
	light.sun = DirectionalLight3D.new()
	parent.add_child(light.sun)
	light.sun.shadow_enabled = true
	light.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.sun.directional_shadow_max_distance = 65
	light.env = Environment.new()
	light.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light.env.adjustment_enabled = true
	camera.environment = light.env
	light.show_hour(Clock.CALM)
	return light

static func sample(h: float) -> Dictionary:
	h = fposmod(h,24.0)
	var a: Array = HOURS[-1]
	var b: Array = HOURS[0]
	for i in HOURS.size():
		if HOURS[i][0]<=h:
			a = HOURS[i]
			b = HOURS[(i+1)%HOURS.size()]
	var span := Clock.until(a[0],b[0])
	var t := Clock.until(a[0],h)/span if span>0 else 0.0
	var out := {}
	for k in 8:
		var name_: String = ["light","energy","fill","fill_energy","haze","zenith","saturation","contrast"][k]
		if a[k+1] is String:
			out[name_] = Color(a[k+1]).lerp(Color(b[k+1]),t)
		else:
			out[name_] = lerpf(a[k+1],b[k+1],t)
	return out

static func angle(h: float) -> Vector3:
	var moon := h<SUN_UP or h>=SUN_DOWN
	return track(MOON,h+24.0 if h<SUN_UP else h) if moon else track(SUN,h)

static func track(path: Array,h: float) -> Vector3:
	var last: Array = path[0]
	for next in path:
		if h<=next[0]:
			var span: float = next[0]-last[0]
			var t: float = (h-last[0])/span if span>0 else 0.0
			return Vector3(lerpf(last[1],next[1],t),lerpf(last[2],next[2],t),0)
		last = next
	return Vector3(last[1],last[2],0)

func advance(h: float,dt: float):
	_clock += dt
	if _clock>=STEP or absf(h-hour)>.05:
		show_hour(h)

func show_hour(h: float):
	_clock = 0.0
	if is_equal_approx(h,hour):
		return
	hour = h
	now = sample(h)
	sun.rotation_degrees = angle(h)
	sun.light_color = now.light
	sun.light_energy = now.energy
	sun.visible = now.energy>.01
	env.ambient_light_color = now.fill
	env.ambient_light_energy = now.fill_energy
	env.adjustment_saturation = now.saturation
	env.adjustment_contrast = now.contrast
	env.fog_light_color = now.haze
	var disc := toward(track(SUN,clampf(h,SUN_UP,SUN_DOWN)),h)
	var glow := smoothstep(17.0,19.4,h)*(1.0-smoothstep(20.4,21.6,h))+smoothstep(4.6,5.6,h)*(1.0-smoothstep(6.4,8.0,h))
	# The sea shows the same sky (art/sea.gdshaderinc).
	var haze: Color = now.haze.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("air_haze",Vector3(haze.r,haze.g,haze.b))
	var dark := Clock.dark(h)*(1.0-glow)
	var moon := toward(MOON_SEEN,-1.0)
	RenderingServer.global_shader_parameter_set("air_sun",disc if glow>dark and h>12.0 else moon)
	RenderingServer.global_shader_parameter_set("air_road",ROAD*glow*float(h>12.0) if glow>dark else MOON_ROAD*dark)
	if sky:
		sky.set_shader_parameter("haze",now.haze)
		sky.set_shader_parameter("zenith",now.zenith)
		sky.set_shader_parameter("night",dark)
		sky.set_shader_parameter("sun",disc)
		sky.set_shader_parameter("moon",moon)
		sky.set_shader_parameter("glow",glow)

# The disc drawn in the sky sinks right to the horizon as the sun goes down,
# though its light keeps to a useful angle, and it goes down in the
# north-north-west: the lens is 43 degrees wide and the usual view looks 30
# degrees west of north, so that is where a traveller at the edge of a cliff
# can watch it (vista.gd). The moon hangs near by all night for the same reason.
const SETS := -157.0
const ROAD := Vector3(.86,.52,.27)
const MOON_ROAD := Vector3(.16,.22,.34)
const MOON_SEEN := Vector3(-4.0,-143.0,0)
static func toward(degrees: Vector3,h: float) -> Vector3:
	var v := degrees
	if h>17.0:
		var t := smoothstep(17.0,19.4,h)
		v.x = lerpf(v.x,lerpf(-5.0,1.0,clampf((h-19.0)/(SUN_DOWN-19.0),0,1)),t)
		v.y = lerpf(v.y,SETS,t)
	elif h>=0.0 and h<8.0:
		v.x = lerpf(1.0,v.x,smoothstep(SUN_UP,8.0,h))
	return Basis.from_euler(Vector3(deg_to_rad(v.x),deg_to_rad(v.y),0)).z

# Contact shade: the sun's shadow falls to one side, so without this a figure
# standing in shade or under the sun's own shadow seems to hover.
static var footing_material: ShaderMaterial

static func footing(parent: Node3D, width: float, depth := .5) -> MeshInstance3D:
	if not footing_material:
		footing_material = ShaderMaterial.new()
		footing_material.shader = preload("res://art/footing.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(width,width)
	var shade := MeshInstance3D.new()
	shade.mesh = plane
	shade.position.y = .025
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.material_override = footing_material
	if depth != .5:
		shade.set_instance_shader_parameter("depth",depth)
	parent.add_child(shade)
	return shade
