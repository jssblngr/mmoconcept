extends RefCounted

const Content = preload("res://content.gd")
# Teachers, ledger size and what each rank gives live in data/teachers.json.
static var DATA: Dictionary = Content.data("teachers")
static var SLOTS: int = DATA.slots
static var FITNESS_CAP: int = DATA.fitness_cap
static var COURSES: Dictionary = DATA.courses
static var RANKS: Dictionary = DATA.ranks
# The price of departing. See wardrobe.gd owe() and docs/economy.md.
static var DEPARTURE: Dictionary = DATA.departure
# Combat standing and the fading of what creatures teach (0.39). Hidden:
# computed and used on the server only, never sent. docs/economy.md.
static var STANDING: Dictionary = DATA.standing
# How deep a fall a Healer can raise from (0.40, care.gd). docs/economy.md.
static var RAISING: Dictionary = DATA.raising
# The unteacher's price (0.40, wardrobe.gd unlearn).
static var UNTRAINING: Dictionary = DATA.untraining

# Hidden combat standing: completed ranks weighted by skill, plus the ranks
# saved experience would buy.
# Since 0.40 the gentle skills (healing, reserves, Pathfinding) count fully
# up to gentle_from together and then ever more slowly, so a traveller who
# spreads across many of them is not starved of creatures to learn from.
static func standing(xp: Dictionary,unspent: int) -> float:
	var total := 0.0
	var gentle := 0.0
	for skill in xp:
		var part: float = STANDING.weights.get(skill,0.0)*rank(xp[skill])
		if skill in STANDING.gentle:
			gentle += part
		else:
			total += part
	var knee: float = STANDING.gentle_from
	var scale: float = STANDING.gentle_scale
	if gentle>knee and scale>0:
		gentle = knee+scale*log(1+(gentle-knee)/scale)
	# Unspent experience counts as the ranks it would buy spread over
	# unspent_split skills (0.40), so saving it up never looks weaker than
	# spending it on a couple of attack skills.
	var split: int = STANDING.unspent_split
	return total+gentle+STANDING.unspent*split*rank(floori(float(unspent)/split))

# How much of a creature's xp a kill teaches at this standing: 1 at or
# below its lesson, a little more well above you (capped), fading smoothly
# to 0 once you are fade_over beyond it.
static func teaching(at: float,lesson: float) -> float:
	# Beyond the farm roads, let veterans keep learning from dangerous
	# prey after outgrowing the mills. Keep the original early fade.
	if at>10 and lesson>=10:
		at = 10+3*log(1+(at-10)/3)
	var gap := at-lesson
	if gap<=0:
		return 1.0+minf(STANDING.above_most,STANDING.above_per_rank*-gap)
	return 1.0-smoothstep(0.0,STANDING.fade_over,gap)

# How much of a companion's share reaches someone at this standing: as far
# as the creature still teaches them, never above its full amount, and
# nothing from creatures far above them.
static func reaching(at: float,lesson: float) -> float:
	return minf(1.0,teaching(at,lesson))*(1.0-smoothstep(STANDING.share_from,STANDING.share_to,lesson-at))

# Ranks completed in the skills a teacher teaches (remarks, requires).
static func ranks_with(xp: Dictionary,id: String) -> int:
	var total := 0
	for skill in COURSES.get(id,{}).get("skills",{}):
		total += rank(xp.get(skill,0))
	return total

static func teacher(role: String,skill: String) -> String:
	# Before the pledge, Ena teaches the one skill both paths share.
	if role=="Traveller" and skill=="Endurance":
		return "spring"
	for id in COURSES:
		var course = COURSES[id]
		if skill in course.skills and course.role in ["",role]:
			return id
	return ""

static func rank(xp: int) -> int:
	return floori((sqrt(1.0+xp/5.0)-1)/2)

static func threshold(level: int) -> int:
	return 20*level*(level+1)

static func batch(role: String,skill: String) -> int:
	var id := teacher(role,skill)
	if role=="Traveller" and skill=="Endurance":
		# A set in progress must remain valid on either path.
		return mini(batch("Fighter",skill),batch("Healer",skill))
	# A legacy Traveller may still carry restricted material.
	return COURSES[id].lessons if id else 2

# The most ranks a skill can ever reach, or 0 for no end (teachers.json caps).
static func cap(skill: String) -> int:
	if skill=="Fitness":
		return FITNESS_CAP
	for id in COURSES:
		if COURSES[id].caps.has(skill):
			return COURSES[id].caps[skill]
	return 0

# A blended lesson can finish a local speciality before its direct cap.
# Round up so the final fractional benefit can still be earned.
static func remaining(skill: String,xp: Dictionary) -> int:
	var top := cap(skill)
	if not top:
		return -1
	var held := effective(levels(xp)) if skill in ["Renewal","Pathfinding"] else levels(xp)
	return maxi(0,ceili(top-held.get(skill,0.0)-1e-6))

static func limit(role: String,skill: String,level: int) -> int:
	if skill=="Fitness":
		return FITNESS_CAP
	var most := cap(skill)
	return mini(most,level+batch(role,skill)) if most>0 else level+batch(role,skill)

static func eligible(role: String,skill: String,xp: Dictionary) -> bool:
	if not teacher(role,skill):
		return false
	# Keep access for Fighters who already collected Vanguard under the old cap.
	return skill!="Vanguard" or rank(xp.get("Fitness",0))>=(4 if "Vanguard" in xp else FITNESS_CAP)

static func spirit_max(xp: Dictionary) -> float:
	return 100+RANKS.Spirit.spirit*effective(levels(xp)).get("Spirit",0.0)

# The six physical skills Fitness and Vanguard spread over.
const PHYSICAL := ["Endurance","Poise","Footwork","Aim","Dodge","Force"]
# Skills that add a share of a rank to other skills (their ranks entry names
# skills). Since 0.40 any number of them, in data.
const BLENDS := ["Stewardship","Wellspring","Tidewalking"]
# A creature study and the kind of creature it is about (creatures.json).
const LORE := {"Houndlore":"hound"}

static func levels(xp: Dictionary) -> Dictionary:
	var out := {}
	for key in xp:
		out[key] = rank(xp[key])
	return out

# Ranks as they count for each skill's effect: a skill's own ranks plus the
# shares Fitness, Vanguard and the blends add to it.
static func effective(given: Dictionary) -> Dictionary:
	var e := RANKS
	var out := {}
	for key in given:
		out[key] = float(given[key])
	var physical: float = (e.Fitness.physical*given.get("Fitness",0)+e.Vanguard.physical*given.get("Vanguard",0))/6.0
	for skill in PHYSICAL:
		out[skill] = out.get(skill,0.0)+physical
	for blend in BLENDS:
		if given.get(blend,0)>0 and e.has(blend):
			for skill in e[blend]:
				out[skill] = out.get(skill,0.0)+e[blend][skill]*given[blend]
	return out

# How deep a fall this traveller can raise someone from (care.gd, 0.40).
static func raise_depth(xp: Dictionary) -> float:
	var r: Dictionary = DATA.raising
	var at := effective(levels(xp))
	return r.light+RANKS.Raising.depth*at.get("Raising",0.0)+r.per_mending*at.get("Mending",0.0)

# Which concealed ways (map.gd ways) this traveller's feet know.
static func passes(xp: Dictionary,ways: Array) -> Dictionary:
	var known: float = RANKS.Pathfinding.ways*effective(levels(xp)).get("Pathfinding",0.0)
	var out := {}
	for way in ways:
		if not way.get("site","") and known+1e-6>=way.rank:
			out[way.name] = true
	return out

static func apply(p,role: String,xp: Dictionary):
	var held := levels(xp)
	var total := 0
	for key in held:
		total += held[key]
	var growth := float(total)/(100+total)
	var e := RANKS
	var at := effective(held)
	p.vitality = 100+e.Endurance.health*at.Endurance+e.Fury.health*minf(at.get("Fury",0.0),cap("Fury"))
	p.health = minf(p.health,p.vitality)
	p.capacity = 100+e.Poise.balance*at.Poise
	p.recovery = p.REGEN+e.Footwork.balance_per_second*at.Footwork
	p.swing_cost = p.COST
	if role=="Fighter":
		p.recovery += 3+4*growth
		p.swing_cost -= 2
	elif role=="Healer":
		p.swing_cost += 1+26*growth
	p.precision = at.Aim
	p.miss = p.MISS_CHANCE/(1+e.Aim.accuracy*at.Aim)
	p.dodge = e.Dodge.evasion_limit*(1-1/(1+e.Dodge.evasion*at.Dodge))
	p.bonus_hit = 1-1/(1+e.Force.extra_damage*at.Force)
	p.regen = minf(e.Renewal.health_per_second_limit,e.Renewal.health_per_second*at.get("Renewal",0.0))
	p.spirit_max = 100+e.Spirit.spirit*at.get("Spirit",0.0)
	p.spirit_rate = 4+e.Flow.spirit_per_second*at.get("Flow",0.0)
	p.ally_speed = 1+minf(e.Mending.heal_others_limit,e.Mending.heal_others*at.get("Mending",0.0))
	p.self_speed = 1+e.Solace.heal_self*at.get("Solace",0.0)
	# 0.40 skills. Each is 0 until trained.
	p.reach = minf(e.Reach.reach_limit,e.Reach.reach*at.get("Reach",0.0))
	p.surge = minf(e.Surge.speed_limit,e.Surge.speed*at.get("Surge",0.0))
	p.surge_below = e.Surge.below
	p.surge_spirit = e.Surge.spirit
	var circle: float = at.get("Circle",0.0)
	p.circle_radius = minf(e.Circle.radius_limit,e.Circle.radius+e.Circle.radius_per_rank*circle) if circle>0 else 0.0
	p.circle_share = minf(e.Circle.share_limit,e.Circle.share+e.Circle.share_per_rank*circle) if circle>0 else 0.0
	var challenge: float = at.get("Challenge",0.0)
	p.challenge = minf(e.Challenge.pull_limit,e.Challenge.pull*challenge)
	p.taunt = minf(e.Challenge.taunt_limit,e.Challenge.taunt+e.Challenge.taunt_per_rank*challenge) if challenge>0 else 0.0
	p.fury = minf(e.Fury.extra_damage_limit,e.Fury.extra_damage*at.get("Fury",0.0))
	p.fury_below = e.Fury.below
	p.lore = {}
	for skill in LORE:
		var known: float = at.get(skill,0.0)
		if known>0:
			p.lore[LORE[skill]] = [minf(e[skill].evasion_limit,e[skill].evasion*known),minf(e[skill].extra_damage_limit,e[skill].extra_damage*known)]
	p.raise_depth = raise_depth(xp)
