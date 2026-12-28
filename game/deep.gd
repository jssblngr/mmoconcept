extends RefCounted

# SPOILERS. How far somebody is into the deep Blackspruce, and what that takes from
# the light, the sounds and the ground. Client only, and only to look at and to hear:
# no rule goes by it. art/deep.gdshaderinc has the same sums for the ground, and
# tools/penobay/deep.py for what grows; tests/deep.gd holds the three together.

const GATE := Vector2(5566,4197)     # just outside the fort's east gate
const WEST := [5960.0,6040.0]        # nothing of this before here, all of it from there
const NORTHS := [3250.0,5100.0]
const HUSH := [430.0,540.0]          # metres in: birds and wind go, then grass
const DUSK := [400.0,900.0]          # and the light
const BELT := [6880.0,6980.0]        # where the trees are dead, and mist stands
const NOON := Vector3(6446,4486,17)  # one hole in the roof of needles

static func depth(p: Vector2) -> float:
	if p.x<=WEST[0] or p.x>7680 or p.y<=NORTHS[0] or p.y>=NORTHS[1]:
		return 0.0
	return p.distance_to(GATE)

static func _in(p: Vector2,from: Array) -> float:
	return smoothstep(from[0],from[1],depth(p))*smoothstep(WEST[0],WEST[1],p.x)

# 0 to 1 each.
static func hush(p: Vector2) -> float:
	return _in(p,HUSH)

static func closed(p: Vector2) -> float:
	var hole := 1.0-smoothstep(NOON.z*.45,NOON.z,p.distance_to(Vector2(NOON.x,NOON.y)))
	return _in(p,DUSK)*(1.0-.85*hole)

static func pale(p: Vector2) -> float:
	return smoothstep(BELT[0],BELT[1],p.x)*_in(p,HUSH)

# What the needles overhead leave of the light (daylight.gd). By night there is
# little to take but the moon's.
static func under(out: Dictionary,shut: float,pale_: float) -> Dictionary:
	if shut<=0:
		return out
	var day: float = smoothstep(.1,.6,out.fill_energy)
	out.energy *= lerpf(1.0,lerpf(.45,.44,day),shut)
	out.fill = out.fill.lerp(Color("6d86a0").lerp(Color("93a3a8"),pale_),shut*.75)
	out.fill_energy *= lerpf(1.0,lerpf(.80,lerpf(1.02,.92,pale_),day),shut)
	var mist := Color("1f2d2b").lerp(Color("59666a"),pale_)
	out.haze = out.haze.lerp(mist*lerpf(.16,1.0,day),shut)
	out.zenith = out.zenith.lerp(out.haze,shut)
	out.saturation *= lerpf(1.0,lerpf(.86,.70,pale_),shut)
	out.near = lerpf(out.near,minf(out.near,lerpf(-9.0,-14.0,pale_)),shut)
	out.far = out.far*pow(minf(lerpf(74.0,58.0,pale_)/out.far,1.0),shut)
	return out
