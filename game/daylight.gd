extends RefCounted
# The world's light: one shadowed lamp in the sky (the sun by day, the moon by
# night) against a cooler fill. Since 0.43 it follows the hour (clock.gd).
#
# At CALM (16:00) every value is the late-afternoon light the world was
# painted in: a stronger sun against a weaker, bluer fill, so sunlit routes
# and sheltered edges read as different places.
#
# Night (0.46) is only as bright as its moon. The night rows of HOURS are a
# full moon well up: a traveller, a creature and a path still read at play
# zoom without a torch. STARLIGHT is a night with no moon: shapes a few steps
# off, and nothing beyond. Every other night lies between (clock.gd moonlight),
# and the haze that hides far hills by day closes in as it darkens, so
# distance is the first thing to go. Rock overhead (shelter, a cave) takes
# away sun, moon and stars alike.
# The tonemap stays linear so lamps, windows and the approved healing glow
# keep their exact brightness; that is also why they seem to light up as the
# world darkens round them. Prototype tuning.

const Clock = preload("res://clock.gd")
const Tone = preload("res://tone.gd")
const Deep = preload("res://deep.gd")
# hour, lamp colour, lamp energy, fill colour, fill energy, haze, zenith,
# saturation, contrast. Blended between rows, round midnight.
const HOURS := [
	[0.0,"86a6f2",.50,"5470bc",.30,"15203a","0a1328",.80,1.04],
	[4.5,"86a6f2",.47,"5672ba",.30,"1a2742","0f1a34",.80,1.04],
	[5.2,"d8a9b4",.0,"8a90c8",.80,"9a8ca6","41578a",.84,1.03],
	[6.0,"ffbd92",1.2,"94a2d0",.74,"ecc2ab","7496c4",.88,1.04],
	[8.0,"ffdcb2",1.12,"93aad6",.70,"dcd7cd","6f9dcc",.86,1.07],
	[11.5,"fff1da",.90,"96b0da",.68,"cbdce5","6a9fd2",.86,1.08],
	[14.0,"ffe9c6",.95,"92acd8",.67,"c8d9e0","6c9dcc",.86,1.08],
	[16.0,"ffdcae",1.06,"8fa9d4",.66,"c3d3da","6f9bc6",.86,1.08],
	[18.0,"ffc88c",1.18,"939fce",.68,"e6cbaa","7190be",.88,1.06],
	[19.7,"ffa274",1.3,"9490cc",.70,"f2a474","5f6fae",.88,1.04],
	[20.5,"e08a86",.0,"8886c8",.84,"b0747c","3a4a80",.86,1.03],
	[21.4,"86a6f2",.46,"5a74bc",.33,"1f2b49","111b37",.80,1.04],
]
# With no moon: fill colour and energy, haze, zenith, saturation.
const STARLIGHT := ["4a5c94",.045,"04060c","03060f",.62]
# Under rock, where no sky reaches.
const BURIED := ["4a4a5c",.006,"000000"]
# The haze: metres past the traveller where it begins, and where it is whole.
const CLEAR := [100.0,3560.0]
const MOONLIT := [16.0,2200.0]
const MOONLESS := [2.0,46.0]
const UNDER := [3.0,30.0]
# Indoors (0.58). The roof itself stops the sun (world/pieces/walk_in.gd). This
# is what the walls give back of the sky: the colour it leans to and how far,
# the share of it left, and the least and most there is of it.
const ROOFED := ["d9b48c",.55,.62,.09,.43]
# Where the lamp stands: hour, pitch, yaw. The sun rises east, passes the
# south and sets north-west, where the fixed camera looks from high ground
# (vista.gd). It never drops below 19 degrees, so shadows stay on screen.
# The moon's place goes by the hours either side of its highest (clock.gd).
const SUN := [[5.2,-19.0,104.0],[8.0,-29.0,76.0],[11.0,-50.0,34.0],[13.0,-55.0,-10.0],[16.0,-41.0,-67.0],[18.4,-26.0,-108.0],[20.5,-19.0,-146.0]]
const MOON := [[-6.2,-19.0,84.0],[-3.5,-28.0,62.0],[.4,-54.0,8.0],[4.6,-30.0,-52.0],[6.2,-19.0,-72.0]]
const SUN_UP := 5.2
const SUN_DOWN := 20.5
# The lamp's direction moves in small steps: a shadow edge that crawls every
# frame shimmers, one that shifts a centimetre each second does not.
const STEP := 1.0

var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial     # set by vista.gd
var hour := -1.0
var moon := Clock.FULL
var shelter := 0.0         # how much rock is overhead, 0 to 1 (coast.gd)
var closed := 0.0          # and how thickly needles close over the traveller (deep.gd)
var pale := 0.0            # among dead trees, in standing mist
var housed := 0.0          # how far indoors, 0 to 1 (world/stream.gd)
var back := 40.6           # how far the camera stands off (coast.gd)
var now := {}
var weather                # skies.gd, in a scene that has any
var _clock := STEP
var _shown := Vector4(-1,-1,-1,-1)
var _under := Vector4(-1,0,0,0)
var _lit := 0.0
var _wood := Vector2(-1,-1)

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

# The same, under a moon this many days old.
static func under(h: float,age: float) -> Dictionary:
	var out := sample(h)
	var gloom := Clock.gloom(h,age)
	var light_ := Clock.moonlight(h,age)
	out.moonlight = light_*Clock.deep(h)
	out.gloom = gloom
	if h<SUN_UP or h>=SUN_DOWN:
		out.energy *= light_
	out.fill = out.fill.lerp(Color(STARLIGHT[0]),gloom)
	# The eye adds these up by ratio, so they are blended by ratio too: a half
	# moon then looks half way between, not like a full one.
	out.fill_energy = out.fill_energy*pow(STARLIGHT[1]/out.fill_energy,gloom)
	out.haze = out.haze.lerp(Color(STARLIGHT[2]),gloom)
	out.zenith = out.zenith.lerp(Color(STARLIGHT[3]),gloom)
	out.saturation = lerpf(out.saturation,STARLIGHT[4],gloom)
	var deep := Clock.deep(h)
	out.near = lerpf(CLEAR[0],lerpf(MOONLESS[0],MOONLIT[0],light_),deep)
	out.far = CLEAR[1]*pow(MOONLESS[1]*pow(MOONLIT[1]/MOONLESS[1],light_)/CLEAR[1],deep)
	return out

# What rock overhead takes from it, 0 outside to 1 deep in.
static func beneath(out: Dictionary,shelter_: float) -> Dictionary:
	if shelter_<=0:
		return out
	out.energy *= 1.0-shelter_
	out.fill = out.fill.lerp(Color(BURIED[0]),shelter_)
	out.fill_energy = out.fill_energy*pow(BURIED[1]/out.fill_energy,shelter_)
	out.haze = out.haze.lerp(Color(BURIED[2]),shelter_)
	out.near = lerpf(out.near,minf(out.near,UNDER[0]),shelter_)
	out.far = lerpf(out.far,minf(out.far,UNDER[1]),shelter_)
	return out

# What a roof overhead leaves of it, 0 in the street to 1 well inside.
static func inside(out: Dictionary,housed_: float) -> Dictionary:
	if housed_<=0:
		return out
	out.fill = out.fill.lerp(out.fill.lerp(Color(ROOFED[0]),ROOFED[1]),housed_)
	out.fill_energy = lerpf(out.fill_energy,clampf(out.fill_energy*ROOFED[2],ROOFED[3],ROOFED[4]),housed_)
	return out

# What cloud makes of it (0.59). cover how much of the sky it hides, shade how
# deep in one cloud's shadow the traveller is, falls and white the rain and how
# much of it is snow. A whole sky of cloud leaves a flat grey light that comes
# from everywhere; rain and snow close the distance in.
const GREY := "aeb6bd"
const OVERCAST := .24         # what is left of the sun under it
const RAINY := [4.0,240.0]
const SNOWY := [-6.0,78.0]
static func clouded(out: Dictionary,cover: float,shade: float,falls: float,white: float) -> Dictionary:
	var lid := smoothstep(.40,.95,cover)
	out.sun_part = out.energy/maxf(out.energy+out.fill_energy,.001)
	if cover<=0 and falls<=0:
		return out
	out.energy *= lerpf(1.0,OVERCAST,lid)*(1.0-shade)
	out.fill_energy *= 1.0+.65*lid*smoothstep(.1,.5,out.fill_energy)
	# The sky's own light, evened out: as bright as it was, without its blue.
	var bright: float = out.haze.get_luminance()
	var grey := Color(GREY)
	grey = Color(grey.r,grey.g,grey.b)*clampf(bright/.80,.05,1.0)
	out.fill = out.fill.lerp(Color(.66,.69,.75)*maxf(out.fill.v/.86,.3),lid*.6)
	out.haze = out.haze.lerp(grey*(1.0-.12*falls),lid*.85)
	out.zenith = out.zenith.lerp(grey*.80,lid*.9)
	out.saturation *= 1.0-.12*lid
	var thick := lid*smoothstep(0.0,.75,falls)
	var near := lerpf(RAINY[0],SNOWY[0],white)
	var far := lerpf(RAINY[1],SNOWY[1],white)
	out.near = lerpf(out.near,minf(out.near,near),thick)
	out.far = out.far*pow(minf(far/out.far,1.0),thick)
	return out

# A flash of lightning (thunder.gd), 0 to 1. It comes from the sky, so a roof
# lets it in at the windows only, and rock not at all.
const BOLT := ["bccbff",.34,.13]
static func struck(out: Dictionary,flash: float) -> Dictionary:
	if flash<=0:
		return out
	var white := Color(BOLT[0])
	out.light = out.light.lerp(white,flash*.85)
	out.energy += BOLT[1]*flash
	out.fill = out.fill.lerp(white,flash*.6)
	out.fill_energy += BOLT[2]*flash
	out.haze = out.haze.lerp(white,flash*.42)
	out.zenith = out.zenith.lerp(white,flash*.42)
	return out

static func angle(h: float,age := Clock.FULL) -> Vector3:
	var night := h<SUN_UP or h>=SUN_DOWN
	return track(MOON,Clock.moon_angle(h,age)) if night else track(SUN,h)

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
	if _clock>=STEP or absf(h-hour)>.05 or not same():
		show_hour(h)

# Whether all but the hour is as it was last shown.
func same() -> bool:
	if weather and (sky_now()-_under).abs()[(sky_now()-_under).abs().max_axis_index()]>.006:
		return false
	if weather and absf(weather.flash-_lit)>.008:
		return false
	if absf(closed-_wood.x)>.004 or absf(pale-_wood.y)>.004:
		return false
	return absf(moon-_shown.x)<.02 and absf(shelter-_shown.y)<.004 and absf(back-_shown.z)<.02 and absf(housed-_shown.w)<.004

func sky_now() -> Vector4:
	return Vector4(weather.cloud,weather.shade*weather.contrast(),weather.fall,weather.white) if weather else Vector4.ZERO

func show_hour(h: float):
	_clock = 0.0
	if is_equal_approx(h,hour) and same():
		return
	hour = h
	_shown = Vector4(moon,shelter,back,housed)
	_wood = Vector2(closed,pale)
	now = under(h,moon)
	_under = sky_now()
	# No rain or snow hangs in the air of a room.
	now = clouded(now,_under.x,_under.y*(weather.DARK if weather else 0.0),_under.z*(1.0-housed),_under.w)
	if weather:
		weather.cast(now.sun_part)
		_lit = weather.flash
		now = struck(now,_lit)
	now = Deep.under(now,closed,pale)
	# What the sky gives to the first steps of a cave (art/cave.gdshader).
	var fill: Color = now.fill.srgb_to_linear()*now.fill_energy+now.light.srgb_to_linear()*now.energy*.35
	now = beneath(inside(now,housed),shelter)
	sun.rotation_degrees = angle(h,moon)
	sun.light_color = now.light
	sun.light_energy = now.energy
	sun.visible = now.energy>.01
	env.ambient_light_color = now.fill
	env.ambient_light_energy = now.fill_energy
	Tone.sun(sun,env)
	env.adjustment_saturation = now.saturation
	env.adjustment_contrast = now.contrast
	env.fog_light_color = now.haze
	reach(back+now.near,back+now.far)
	var disc := toward(track(SUN,clampf(h,SUN_UP,SUN_DOWN)),h)
	var glow := glowing(h)
	var clear := 1.0-smoothstep(.35,.85,_under.x)
	# The sea shows the same sky (art/sea.gdshaderinc).
	# As the screen shows them: the renderer works in those terms, and adds a
	# shadowed lamp to the fill on the screen itself. So a strength counts as its
	# 2.2nd root.
	var haze: Color = now.haze
	RenderingServer.global_shader_parameter_set("air_haze",Vector3(haze.r,haze.g,haze.b))
	RenderingServer.global_shader_parameter_set("air_fill",Vector3(fill.r,fill.g,fill.b))
	# And its surface is lit without the renderer's lamps (world/water.gdshader).
	var high: Color = now.zenith
	var dim: Color = now.fill*pow(now.fill_energy,1/2.2)
	var lamp: Color = now.light*pow(maxf(now.energy,0),1/2.2)
	RenderingServer.global_shader_parameter_set("air_zenith",Vector3(high.r,high.g,high.b))
	RenderingServer.global_shader_parameter_set("air_dim",Vector3(dim.r,dim.g,dim.b))
	RenderingServer.global_shader_parameter_set("air_lamp",Vector3(lamp.r,lamp.g,lamp.b))
	RenderingServer.global_shader_parameter_set("air_toward",sun.basis.z)
	var dark := night(h)
	var seen := moon_seen(Clock.moon_angle(h,moon))
	RenderingServer.global_shader_parameter_set("air_sun",disc if glow>dark and h>12.0 else seen)
	RenderingServer.global_shader_parameter_set("air_road",ROAD*glow*clear*float(h>12.0) if glow>dark else MOON_ROAD*dark*Clock.moonlight(h,moon)*clear)
	if sky:
		sky.set_shader_parameter("haze",Tone.ink(now.haze))
		sky.set_shader_parameter("zenith",Tone.ink(now.zenith))
		sky.set_shader_parameter("night",dark)
		sky.set_shader_parameter("sun",disc)
		sky.set_shader_parameter("moon",seen)
		sky.set_shader_parameter("age",moon/Clock.MONTH*TAU)
		sky.set_shader_parameter("moonlight",Clock.lit_face(moon))
		sky.set_shader_parameter("glow",glow*clear)
		sky.set_shader_parameter("cover",_under.x)

# Where haze begins and is whole, metres from the camera: for the renderer, and
# for what has to lay its own (art/mist.gdshaderinc).
func reach(from: float,to: float):
	env.fog_depth_begin = from
	env.fog_depth_end = to
	RenderingServer.global_shader_parameter_set("air_reach",Vector3(from,to,0) if env.fog_enabled else Vector3(1e5,2e5,0))

# How far the low sun colours the sky, and how far night has taken it: 0 to 1.
static func glowing(h: float) -> float:
	return smoothstep(17.0,19.4,h)*(1.0-smoothstep(20.4,21.6,h))+smoothstep(4.6,5.6,h)*(1.0-smoothstep(6.4,8.0,h))
static func night(h: float) -> float:
	return Clock.dark(h)*(1.0-glowing(h))

# The painted moon crosses the lens from right to left in the hours it is up,
# rising out of the horizon and going back into it. A real one would climb out
# of the south-east; from this fixed camera nobody would ever see that.
static func moon_seen(angle_: float) -> Vector3:
	var height := cos(clampf(angle_/Clock.UP,-1.6,1.6)*PI*.5)
	var degrees := Vector3(-MOON_HIGH*height if height>0 else 4.0*-height,MOON_SEEN+MOON_SWING*clampf(angle_/Clock.UP,-1.2,1.2),0)
	return Basis.from_euler(Vector3(deg_to_rad(degrees.x),deg_to_rad(degrees.y),0)).z

# The disc drawn in the sky sinks right to the horizon as the sun goes down,
# though its light keeps to a useful angle, and it goes down in the
# north-north-west: the lens is 43 degrees wide and the usual view looks 30
# degrees west of north, so that is where a traveller at the edge of a cliff
# can watch it (vista.gd). The moon keeps to the same stretch of sky.
const SETS := -157.0
const ROAD := Vector3(.86,.52,.27)
const MOON_ROAD := Vector3(.16,.22,.34)
const MOON_SEEN := -146.0
const MOON_SWING := 13.0
const MOON_HIGH := 3.7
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
static var _shades := {}      # how dark -> its material, shared by all as dark

static func shade_of(depth: float) -> ShaderMaterial:
	if not _shades.has(depth):
		_shades[depth] = ShaderMaterial.new()
		_shades[depth].shader = preload("res://art/footing.gdshader")
		_shades[depth].set_shader_parameter("depth",depth)
	return _shades[depth]

static func footing(parent: Node3D, width: float, depth := .5) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(width,width)
	var shade := MeshInstance3D.new()
	shade.mesh = plane
	shade.position.y = .025
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.material_override = shade_of(depth)
	parent.add_child(shade)
	return shade
