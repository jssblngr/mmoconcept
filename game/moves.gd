extends RefCounted

# How each weapon is carried and swung (docs/crafting/weapons.md). Only a picture.
# The sword has the clip that came with the figures. The others keep that clip's
# body and legs, at their own pace, and have their arms put in place in code as a
# torch and a bow have (traveler.gd hold_out). So nothing is fitted to any one
# body, and a new way of moving is a few lines here.

const Weapons = preload("res://weapons.gd")
const Maul = preload("res://maul.gd")
const CLIP := .12            # seconds into the clip that the blade is in front (blows.gd)
# What is made in code, in place of the sword the figures came with.
const MODELS := {"Dagger":preload("res://voyage/dagger.gd"),"Maul":Maul,"Short":preload("res://short_sword.gd")}
# How long an arc it draws in the air beside the sword's. A stab and a chop have none.
const ARCS := {"Dagger":0.0,"Maul":0.0,"Short":.78}
# How a swing and a blow of it sound beside the sword's: pitch, decibels.
const TONES := {"Dagger":[1.28,-3.0],"Maul":[.62,2.5],"Short":[1.12,-1.0]}
# How much flies when it lands, and how long the creature takes to get over it.
const MESS := {"Dagger":.55,"Maul":1.7}
const JOLTS := {"Dagger":.7,"Maul":1.9}

static func tone(who) -> Array:
	var id = who.get("weapon") if is_instance_valid(who) else null
	return TONES.get(id,[1.0,0.0]) if id is String else [1.0,0.0]

static func lands(id: String) -> float:
	return Weapons.of(id).lands

# How long the body is turned to what is being struck.
static func faces(id: String) -> float:
	return lands(id)+.16

# Where in the sword's clip somebody is, so long after they began. A slower
# weapon takes longer to come up and longer to follow through.
static func clip(id: String,elapsed: float) -> float:
	var there := lands(id)
	if there==CLIP or elapsed<=0:
		return elapsed
	if elapsed<there:
		return elapsed*CLIP/there
	return CLIP+(elapsed-there)*clampf(CLIP/there,.45,1.3)

# Keys of one arm: [seconds beside the landing, reach (out, up, ahead of the
# shoulder), which way what is held points]. The first and last are how it is carried.
const SHOULDERED := [Vector3(-.05,-.17,-.24),Vector3(.02,.62,.78)]
const CHOP := [
	[-.42,Vector3(-.05,-.17,-.24),Vector3(.02,.62,.78)],
	[-.20,Vector3(-.10,.34,-.14),Vector3(-.10,.72,.70)],
	[-.11,Vector3(-.11,.36,-.18),Vector3(-.10,.86,.50)],
	[0.0,Vector3(-.16,-.27,-.42),Vector3(-.08,-.30,-.95)],
	[.10,Vector3(-.16,-.36,-.36),Vector3(-.08,-.46,-.88)],
	[.42,Vector3(-.16,-.34,-.35),Vector3(-.08,-.42,-.90)],
	[.85,Vector3(-.05,-.17,-.24),Vector3(.02,.62,.78)]]
const STAB := [
	[-.08,Vector3(.08,-.30,-.10),Vector3(-.05,.10,-1)],
	[-.045,Vector3(.12,-.24,.06),Vector3(-.10,.05,-1)],
	[0.0,Vector3(-.13,-.06,-.50),Vector3(-.06,-.10,-1)],
	[.07,Vector3(-.13,-.07,-.49),Vector3(-.06,-.10,-1)],
	[.24,Vector3(.08,-.30,-.14),Vector3(-.05,.10,-1)]]

static func between(keys: Array,at: float) -> Array:
	if at<=keys[0][0]:
		return [keys[0][1],keys[0][2]]
	for i in keys.size()-1:
		if at<keys[i+1][0]:
			var t: float = smoothstep(0,1,(at-keys[i][0])/(keys[i+1][0]-keys[i][0]))
			return [keys[i][1].lerp(keys[i+1][1],t),keys[i][2].slerp(keys[i+1][2],t) if keys[i][2].cross(keys[i+1][2]).length()>.01 else keys[i][2].lerp(keys[i+1][2],t)]
	return [keys[-1][1],keys[-1][2]]

# After the clips have been laid down, and only while it is in their hand.
static func hold(actor,elapsed: float,up: float):
	if up<=.001:
		return
	var there := lands(actor.weapon)
	match actor.weapon:
		"Dagger":
			var span: float = smoothstep(0,.03,elapsed)*(1-smoothstep(there+.13,there+.24,elapsed))
			if span>.001:
				var now := between(STAB,elapsed-there)
				actor.hold_out("R",now[0],now[1],span*up,Vector3(.7,-1,.2))
		"Maul":
			var now := between(CHOP,elapsed-there)
			lean(actor,elapsed-there,up)
			actor.hold_out("R",now[0],now[1],up,Vector3(.8,-.8,.1))
			# The left hand comes to the butt for the blow, and goes again after.
			var both: float = smoothstep(.0,.16,elapsed)*(1-smoothstep(there+.42,there+.72,elapsed))*up
			if both>.001:
				if both>.4:
					actor.Painted.left_fist(actor)
				actor.reach_for(Vector3(0,0,Maul.BUTT),both)

# The back goes into it: up and away first, then down over the blow.
static func lean(actor,at: float,up: float):
	var bone: int = actor.skeleton.find_bone("Chest")
	if bone<0:
		return
	var back := smoothstep(-.40,-.14,at)*(1-smoothstep(-.11,0,at))
	var down := smoothstep(-.09,.03,at)*(1-smoothstep(.36,.8,at))
	actor.tip(bone,deg_to_rad(30.0*down-14.0*back)*up)
