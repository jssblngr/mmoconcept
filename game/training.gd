extends RefCounted

const SLOTS := 3
const BATCH := 2
const FITNESS_CAP := 4
const COURSES := {
	"master":{"role":"","name":"Bram","skills":{
		"Fitness":"All six physical skills",
		"Renewal":"Slow passive Health recovery"}},
	"guard":{"role":"Fighter","name":"Kest","skills":{
		"Poise":"Maximum Balance",
		"Footwork":"Balance recovery",
		"Dodge":"Evade attacks"}},
	"captain":{"role":"Fighter","name":"Orla","skills":{
		"Aim":"Attack accuracy",
		"Force":"Attack damage",
		"Endurance":"Maximum Health",
		"Vanguard":"All six physical skills"}},
	"spring":{"role":"Healer","name":"Ena","skills":{
		"Spirit":"Maximum Spirit",
		"Flow":"Spirit recovery",
		"Endurance":"Maximum Health"}},
	"hospice":{"role":"Healer","name":"Tovin","skills":{
		"Mending":"Heal others faster",
		"Solace":"Heal yourself faster",
		"Stewardship":"Spirit, Flow, Mending and Health"}}
}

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

static func limit(skill: String,level: int) -> int:
	return mini(FITNESS_CAP,level+BATCH) if skill=="Fitness" else level+BATCH

static func eligible(role: String,skill: String,xp: Dictionary) -> bool:
	return teacher(role,skill)!="" and (skill!="Vanguard" or rank(xp.get("Fitness",0))>=FITNESS_CAP)

static func spirit_max(xp: Dictionary) -> float:
	return 100+8*(rank(xp.get("Spirit",0))+.35*rank(xp.get("Stewardship",0)))

static func apply(p,role: String,xp: Dictionary):
	var levels := {}
	var total := 0
	for key in xp:
		levels[key] = rank(xp[key])
		total += levels[key]
	var growth := float(total)/(100+total)
	var physical: float = (levels.get("Fitness",0)+1.05*levels.get("Vanguard",0))/6.0
	var care: int = levels.get("Stewardship",0)
	p.vitality = 100+8*(levels.Endurance+physical+.15*care)
	p.capacity = 100+6*(levels.Poise+physical)
	p.recovery = p.REGEN+.6*(levels.get("Footwork",0)+physical)
	p.swing_cost = p.COST
	if role=="Fighter":
		p.recovery += 3+4*growth
		p.swing_cost -= 2
	elif role=="Healer":
		p.swing_cost += 1+26*growth
	p.miss = p.MISS_CHANCE/(1+.2*(levels.get("Aim",0)+physical))
	p.dodge = .4*(1-1/(1+.05*(levels.get("Dodge",0)+physical)))
	p.bonus_hit = 1-1/(1+.1*(levels.get("Force",0)+physical))
	p.regen = minf(.25,.01*levels.get("Renewal",0))
	p.spirit_max = spirit_max(xp)
	p.spirit_rate = 4+.25*(levels.get("Flow",0)+.35*care)
	p.ally_speed = 1+minf(3,.08*(levels.get("Mending",0)+.2*care))
	p.self_speed = 1+.08*levels.get("Solace",0)
