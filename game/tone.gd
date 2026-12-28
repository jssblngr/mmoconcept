extends RefCounted
# The world was painted by the Compatibility renderer, which adds a lamp that throws
# shadows to all other light on the screen itself: the two are summed as the eye sees
# them, not as amounts of light, and sunny ground comes out far brighter for it. Mobile,
# which draws by Metal on Macs, sums amounts of light. So there such a lamp is made as
# strong as it has to be for level ground to look the same. What faces the light
# more or less than that comes within a few shades. The shaders have their own part of this
# (art/tone.gdshaderinc). With Compatibility nothing here does anything.

const GROUND := Vector3(.12,.12,.06)      # how much light ordinary ground gives back: earth and grass have little blue
const NEAR := 1.5                         # metres from a fire where it has to look the same,
const FAR := 4.0                          # and again

static var _sums := -1

# A colour for a shader. Mobile turns a Color into an amount of light on its way there,
# whatever the shader says, and the painting is done before that (art/tone.gdshaderinc).
static func ink(c: Color) -> Vector3:
	return Vector3(c.r,c.g,c.b)
static func ink4(c: Color) -> Vector4:
	return Vector4(c.r,c.g,c.b,c.a)

# Whether light is summed as amounts of it.
static func sums() -> bool:
	if _sums<0:
		_sums = int(RenderingServer.get_current_rendering_method() in ["mobile","forward_plus"])
	return _sums==1

static func eye(light: float) -> float:
	return maxf(0,1.055*pow(maxf(light,0),1/2.4)-.055)
static func light(eye_: float) -> float:
	return eye_/12.92 if eye_<=.04045 else pow((eye_+.055)/1.055,2.4)

# What has to be added, as an amount of light, to look as "more" does on the screen.
static func added(there: Vector3,more: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for i in 3:
		out[i] = light(eye(GROUND[i]*there[i])+eye(GROUND[i]*more[i]))/GROUND[i]-there[i]
	return out

# The sun or the moon, set already, over ground that "fill" lights as well.
static func sun(lamp: DirectionalLight3D,env: Environment):
	if not sums() or lamp.light_energy<=0 or not lamp.shadow_enabled:
		return
	var slant := maxf(sin(-lamp.rotation.x),.2)
	lay(lamp,added(fill(env),full(lamp.light_color,lamp.light_energy*slant))/slant)

static func fill(env: Environment) -> Vector3:
	return full(env.ambient_light_color,env.ambient_light_energy)
static func full(color: Color,strength: float) -> Vector3:
	return ink(color.srgb_to_linear())*strength

# The one fire that throws shadows (lamps.gd), its strength and reach set already. color is
# its own, and others the lamps that burn about it. It has to fall off otherwise as well,
# to look the same near and far.
static func fire(lamp: OmniLight3D,color: Color,env: Environment,others: Array):
	if not sums():
		return
	lamp.light_color = color
	lamp.omni_attenuation = 1.0
	if not lamp.shadow_enabled or lamp.light_energy<=0 or lamp.omni_range<=NEAR*1.5:
		return
	# A torch that has burned down reaches no further than that (lamps.gd).
	var out := minf(FAR,lamp.omni_range*.8)
	var there := fill(env)
	for other in others:
		if other!=lamp and other.visible:
			there += full(other.light_color,other.light_energy*.5)*reaching(maxf(lamp.position.distance_to(other.position),NEAR),other.omni_range)
	var of := full(color,lamp.light_energy*.5)
	var near := added(there,of*reaching(NEAR,lamp.omni_range))*2.0
	var far := added(there,of*reaching(out,lamp.omni_range))*2.0
	var most := of.max_axis_index()
	var steep := log(near[most]/far[most]*ends(out,lamp.omni_range)/ends(NEAR,lamp.omni_range))/log(out/NEAR)
	lamp.omni_attenuation = steep
	lay(lamp,near/ends(NEAR,lamp.omni_range)*pow(NEAR,steep))

# How much of a lamp's light there is so far from it.
static func reaching(away: float,reach: float) -> float:
	return ends(away,reach)/away if away<reach else 0.0

# How the renderer brings a lamp's light to nothing at the end of its reach.
static func ends(away: float,reach: float) -> float:
	return pow(maxf(1.0-pow(away/reach,4),0),2)

static func lay(lamp: Light3D,amount: Vector3):
	var most := maxf(amount[amount.max_axis_index()],.0001)
	lamp.light_energy = most
	lamp.light_color = Color(amount.x/most,amount.y/most,amount.z/most).linear_to_srgb()
