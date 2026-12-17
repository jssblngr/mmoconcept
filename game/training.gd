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

# Hidden combat standing: completed ranks weighted by skill, plus the ranks
# saved experience would buy.
static func standing(xp: Dictionary,unspent: int) -> float:
	var total := 0.0
	for skill in xp:
		total += STANDING.weights.get(skill,0.0)*rank(xp[skill])
	return total+STANDING.unspent*rank(unspent)

# How much of a creature's xp a kill teaches at this standing: 1 at or
# below its lesson, a little more well above you (capped), fading smoothly
# to 0 once you are fade_over beyond it.
static func teaching(at: float,lesson: float) -> float:
	var gap := at-lesson
	if gap<=0:
		return 1.0+minf(STANDING.above_most,STANDING.above_per_rank*-gap)
	return 1.0-smoothstep(0.0,STANDING.fade_over,gap)

# How much of a companion's share reaches someone at this standing: as far
# as the creature still teaches them, never above its full amount, and
# nothing from creatures far above them.
static func reaching(at: float,lesson: float) -> float:
	return minf(1.0,teaching(at,lesson))*(1.0-smoothstep(STANDING.share_from,STANDING.share_to,lesson-at))

static func teacher(role: String,skill: String) -> String:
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
	# A legacy Traveller may still carry restricted material.
	return COURSES[id].lessons if id else 2

static func limit(role: String,skill: String,level: int) -> int:
	return FITNESS_CAP if skill=="Fitness" else level+batch(role,skill)

static func eligible(role: String,skill: String,xp: Dictionary) -> bool:
	if not teacher(role,skill):
		return false
	# Keep access for Fighters who already collected Vanguard under the old cap.
	return skill!="Vanguard" or rank(xp.get("Fitness",0))>=(4 if "Vanguard" in xp else FITNESS_CAP)

static func spirit_max(xp: Dictionary) -> float:
	return 100+RANKS.Spirit.spirit*(rank(xp.get("Spirit",0))+RANKS.Stewardship.Spirit*rank(xp.get("Stewardship",0)))

static func apply(p,role: String,xp: Dictionary):
	var levels := {}
	var total := 0
	for key in xp:
		levels[key] = rank(xp[key])
		total += levels[key]
	var growth := float(total)/(100+total)
	var e := RANKS
	# Fitness and Vanguard spread over the six physical skills.
	var physical: float = (e.Fitness.physical*levels.get("Fitness",0)+e.Vanguard.physical*levels.get("Vanguard",0))/6.0
	var care: int = levels.get("Stewardship",0)
	var steward: Dictionary = e.Stewardship
	p.vitality = 100+e.Endurance.health*(levels.Endurance+physical+steward.Endurance*care)
	p.capacity = 100+e.Poise.balance*(levels.Poise+physical)
	p.recovery = p.REGEN+e.Footwork.balance_per_second*(levels.get("Footwork",0)+physical)
	p.swing_cost = p.COST
	if role=="Fighter":
		p.recovery += 3+4*growth
		p.swing_cost -= 2
	elif role=="Healer":
		p.swing_cost += 1+26*growth
	p.miss = p.MISS_CHANCE/(1+e.Aim.accuracy*(levels.get("Aim",0)+physical))
	p.dodge = e.Dodge.evasion_limit*(1-1/(1+e.Dodge.evasion*(levels.get("Dodge",0)+physical)))
	p.bonus_hit = 1-1/(1+e.Force.extra_damage*(levels.get("Force",0)+physical))
	p.regen = minf(e.Renewal.health_per_second_limit,e.Renewal.health_per_second*levels.get("Renewal",0))
	p.spirit_max = spirit_max(xp)
	p.spirit_rate = 4+e.Flow.spirit_per_second*(levels.get("Flow",0)+steward.Flow*care)
	p.ally_speed = 1+minf(e.Mending.heal_others_limit,e.Mending.heal_others*(levels.get("Mending",0)+steward.Mending*care))
	p.self_speed = 1+e.Solace.heal_self*levels.get("Solace",0)
