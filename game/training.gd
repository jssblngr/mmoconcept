extends RefCounted

const Content = preload("res://content.gd")
# Teachers, ledger size and what each rank gives live in data/teachers.json.
static var DATA: Dictionary = Content.data("teachers")
static var SLOTS: int = DATA.slots
static var FITNESS_CAP: int = DATA.fitness_cap
static var COURSES: Dictionary = DATA.courses
static var RANKS: Dictionary = DATA.ranks
# Combat standing and the fading of what creatures teach (0.39). Hidden:
# computed and used on the server only, never sent. docs/economy.md.
static var STANDING: Dictionary = DATA.standing
# How deep a fall a Healer can raise from (0.40, care.gd). docs/economy.md.
static var RAISING: Dictionary = DATA.raising
# The unteacher's price (0.40, wardrobe.gd unlearn).
static var UNTRAINING: Dictionary = DATA.untraining
# Who makes Fighters (0.48, services.gd). Sella makes Healers.
static var CHAMPION: Dictionary = DATA.champion

# What the helping hand learns (0.48, world.gd award).
static var HELPING: Dictionary = DATA.helping
# How Spirit comes back by itself (care.gd).
static var SPIRIT: Dictionary = DATA.spirit
# How a new Healer mends, and what mending teaches once the fight is over
# (care.gd, world.gd credit_sores).
static var MENDING: Dictionary = DATA.mending
# What a Healer can still do when Spirit is out (0.68, care.gd).
static var GIVING: Dictionary = DATA.giving
# How much harder a dangerous creature is to hit (0.48, encounter.gd).
static var LANDING: Dictionary = DATA.landing
# How bright an ember burns (coal.gd), by what somebody has learned.
static var EMBER: Dictionary = DATA.ember
# Where a lesson stands between Earth, Sun and Moon, if it leans anywhere (lean.gd).
static var PLACES: Dictionary = DATA.places
# What learning from another side costs, and who counts as what (turning.gd).
static var TURNING: Dictionary = DATA.turning

# Hidden combat standing (0.48): completed ranks weighted by skill, plus the
# ranks saved experience would buy, on a scale where every step up takes
# about a third more ranks than the last. The same for both paths. Saved
# experience joins the trained ranks as the long side of a right angle:
# ranks cost ever more, so a pool split between the two buys what the whole
# would, and saving it looks neither weaker nor stronger than spending it.
static func standing(xp: Dictionary,unspent: int) -> float:
	var trained := 0.0
	for skill in xp:
		trained += STANDING.weights.get(skill,0.0)*rank(xp[skill])
	var split: int = STANDING.unspent_split
	var saved: float = STANDING.unspent*split*(sqrt(1.0+float(unspent)/split/5.0)-1)/2
	return measure(sqrt(trained*trained+saved*saved))

# Weighted ranks to standing.
static func measure(ranks: float) -> float:
	return STANDING.scale*log(1+ranks/STANDING.knee)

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
	return minf(1.0,teaching(at,lesson))*grasp(at,lesson)

# How much of a creature far above someone they can take in when others did
# the fighting (0.48).
static func grasp(at: float,lesson: float) -> float:
	return 1.0-smoothstep(STANDING.share_from,STANDING.share_to,lesson-at)

# Whether a blow from this standing still teaches those who watch (0.48): 1
# for anyone near the creature's own measure, 0 for a veteran well past it.
static func example(at: float,lesson: float) -> float:
	return minf(1.0,teaching(at-STANDING.blow_slack,lesson))

# Ranks completed in the skills a teacher teaches (remarks, requires).
# Every rank completed, in any skill.
static func ranks_in(xp: Dictionary) -> int:
	var total := 0
	for skill in xp:
		total += rank(xp[skill])
	return total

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
	# Since the lock is gone (2 January 2027), whoever has chosen may learn from the other
	# side as well. What both sides teach they still learn from their own.
	if role!="Traveller":
		for id in COURSES:
			if skill in COURSES[id].skills:
				return id
	return ""

# What players see a skill called. Saves, sets and pictures go by its id.
static func title(skill: String) -> String:
	return DATA.titles.get(skill,skill)

# What Ena taught before archive 18, and how many lessons came in a set of it.
# Healers' saves from then are read by these rules and turned into Kindling
# (wardrobe.gd melt).
const KINDLING := "Kindling"
const MELTED := {"Spirit":8,"Flow":8}
static func melted(role: String,skill: String,version: float) -> bool:
	return version<18 and role=="Healer" and MELTED.has(skill)

static func rank(xp: int) -> int:
	return floori((sqrt(1.0+xp/5.0)-1)/2)

# What ranks give when they never run out (0.48): the first adds step, each
# later one a little less, always approaching limit.
static func mellow(step: float,limit: float,ranks: float) -> float:
	return limit*step*ranks/(limit+step*ranks) if ranks>0 else 0.0

# The same, and it runs on below nothing, where somebody falls short by birth.
static func lean(step: float,limit: float,ranks: float) -> float:
	return limit*step*ranks/(limit+step*ranks)

# What somebody is born with (0.82, peoples.json), in ranks: {} for everybody
# from before that, whatever they look like. visits says whether they came
# ashore as one of their people (wardrobe.gd BORN); under is who a hooded one is.
static var PEOPLES: Dictionary = Content.data("peoples")
const BORN := "born"
# Whether whoever lands in a shared world is born to their people too. Solo play
# always has it. For development, "births" after -- turns it on (server and client).
static var ABROAD: bool = PEOPLES.online or "births" in OS.get_cmdline_user_args()
static func birth(visits,body,under="") -> Dictionary:
	if not visits is Array or BORN not in visits:
		return {}
	var who: String = under if under is String and under else body if body is String else ""
	return PEOPLES.born.get(who.left(-2),{})

# Effective ranks with those of their birth on top. Only for what a skill does:
# how sure a hand is, how creatures judge somebody and which way they lean go by
# what they have learned.
static func with_birth(at: Dictionary,born: Dictionary) -> Dictionary:
	if born.is_empty():
		return at
	var out := at.duplicate()
	for skill in born:
		out[skill] = out.get(skill,0.0)+born[skill]
	return out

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

static func spirit_max(xp: Dictionary,born:={}) -> float:
	return 100+lean(RANKS.Spirit.spirit,RANKS.Spirit.spirit_limit,with_birth(effective(levels(xp)),born).get("Spirit",0.0))

# The six physical skills Fitness and Vanguard spread over.
const PHYSICAL := ["Endurance","Poise","Footwork","Aim","Dodge","Force"]
# Skills that add a share of a rank to other skills (their ranks entry names
# skills). Since 0.40 any number of them, in data.
const BLENDS := ["Stewardship","Wellspring","Tidewalking","Kindling","Watch","Tending"]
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
static func raise_depth(xp: Dictionary,born:={}) -> float:
	var r: Dictionary = DATA.raising
	var at := with_birth(effective(levels(xp)),born)
	return r.light+RANKS.Raising.depth*at.get("Raising",0.0)+r.per_mending*at.get("Mending",0.0)

# Which concealed ways (map.gd ways) this traveller's feet know.
static func passes(xp: Dictionary,ways: Array) -> Dictionary:
	var known: float = RANKS.Pathfinding.ways*effective(levels(xp)).get("Pathfinding",0.0)
	var out := {}
	for way in ways:
		if not way.get("site","") and known+1e-6>=way.rank:
			out[way.name] = true
	return out

# How dangerous a creature a traveller strikes as surely as any other, on the
# scale of creature lessons, and how many swings go wide beyond that (0.48).
# part: how much of a Fighter they are (crafts).
static func hand(role:="",aim:=0.0,force:=0.0,part:=1.0) -> float:
	var l := LANDING
	var known: float = l.base+(l.fighter*part if role=="Fighter" else 0.0)+l.aim*aim+l.force*force
	return l.scale*log(1+known/l.knee)

# A hand weaker than a Fighter's on their first day soon finds that a creature
# beyond it is too much: the weaker it is, the sooner. Not while somebody
# with a better hand keeps it busy: then their blows find it as anybody's would.
static func able(own: float) -> bool:
	return own>=hand("Fighter")-1e-6

static func wide(own: float,lesson: float,busy:=false) -> float:
	var gap := maxf(0,lesson-own)
	var weak := 0.0 if busy else maxf(0,hand("Fighter")-own)
	var half: float = LANDING.half/(1+LANDING.weak*weak)
	var most: float = lerpf(LANDING.most,LANDING.weak_most,minf(1,weak))
	return most*gap*gap/(gap*gap+half*half)

# How far somebody has turned away from fighting, 0 to 1. What Fitness lends to
# the hand goes with it, down to what they had on the first day and no further.
# It goes by what they have learned, not by what they call themselves: whoever
# trains as much for fighting as for healing keeps all of it. What belongs to no
# path (Endurance, Renewal, the Moon's light) turns nobody by itself. Beside
# healing it counts as far as healing does, up to four times as much of it. Mab's
# lessons (teachers.json ember, halves) are half the one and half the other.
static var HEALING := lessons_of("Healer")
static var FIGHTING := lessons_of("Fighter")

# What only the teachers of one path teach.
static func lessons_of(role: String) -> Array:
	var own := {}
	for id in COURSES:
		if COURSES[id].role==role:
			for skill in COURSES[id].skills:
				own[skill] = true
	for id in COURSES:
		if COURSES[id].role!=role:
			for skill in COURSES[id].skills:
				own.erase(skill)
	return own.keys()

# [healing, fighting, neither], in ranks. For the ember alone: the chart in the
# ledger has a rule of its own (lean.gd), on purpose.
static func leaning(held: Dictionary) -> Array:
	var out := [0.0,0.0,0.0]
	for skill in held:
		if skill in EMBER.halves:
			out[0] += held[skill]*.5
			out[1] += held[skill]*.5
		elif skill in HEALING:
			out[0] += held[skill]
		elif skill in FIGHTING:
			out[1] += held[skill]
		elif skill!="Fitness":
			out[2] += held[skill]
	return out

# How much of a side a share of what they know makes them, 0 to 1: nothing for a
# few lessons, little for a half, and all of it only for somebody who is nearly all that.
static func given(share: float) -> float:
	return smoothstep(TURNING.from,TURNING.to,share)

# The share of it that is healing. What they chose counts for a few ranks of its own, so
# that one first lesson from the other side doesn't turn anybody round.
static func share(role: String,heals: float,fights: float) -> float:
	var vow: float = TURNING.vow
	return (heals+(vow if role=="Healer" else 0.0))/(heals+fights+vow)

# How bright an ember burns in their hand, 0 to 1. A Traveller has only the one that Sella
# lends for practice.
static func bright(role: String,held: Dictionary) -> float:
	var on := leaning(held)
	if role=="Traveller":
		return 1.0
	# Whoever has learned any of it has a glimmer to show for it, and little use of it.
	var part := share(role,on[0],on[1])
	return maxf(given(part),TURNING.glimmer*part)

# [how much of a healer they are, how much of a fighter], 0 to 1. What used to come with
# the word alone goes by what they have learned since anybody can learn either: the quick
# Spirit and the easy hand with their own wounds, the surer blow and the quicker Balance.
# In between they are not much of both. Mab's lessons leave all of it alone.
static func crafts(role: String,held: Dictionary) -> Array:
	if role=="Traveller":
		return [0.0,0.0]
	var heals := 0.0
	var fights := 0.0
	for skill in held:
		if skill in HEALING:
			heals += held[skill]
		elif skill in FIGHTING:
			fights += held[skill]
	var part := share(role,heals,fights)
	return [given(part),given(1-part)]

# What the Fighters' teachers taught counts only as far as somebody is a fighter, as healing
# does by how bright an ember burns. Every first lesson gives the most, so a Healer with a
# few of them would hit nearly as hard as a Fighter with all. Mab's lessons count in full.
static func grasped(held: Dictionary,part: float) -> Dictionary:
	if part>=1:
		return held
	var out := held.duplicate()
	for skill in held:
		if skill in FIGHTING:
			out[skill] = held[skill]*lerpf(TURNING.grasp,1.0,part)
	return out

# ------------------------------------------------------------ what pulls (turning.gd)

# Whether a lesson belongs to one side. What everybody may learn from the first day, or from
# either side (Endurance), pulls nobody and is never forgotten.
static func sided(skill: String) -> bool:
	return skill in HEALING or skill in FIGHTING

# What a lesson lacks of Earth, Sun and Moon, against its own strongest.
static func lacks(skill: String) -> Vector3:
	var at: Vector3 = PLACES[skill]
	return Vector3.ONE-at/at[at.max_axis_index()]

# How far something they know lies from a lesson, 0 to 1. Up to a half of it may belong
# elsewhere and it is still on the same side.
static func away(known: String,skill: String) -> float:
	if not sided(known) or not sided(skill):
		return 0.0
	var far: float = 2*PLACES[known].dot(lacks(skill))-1
	return far if far>1e-6 else 0.0

# How hard a lesson pulls at most, 0 to 1, on whatever lies furthest from it.
static func pull(skill: String) -> float:
	if not sided(skill):
		return 0.0
	var lack := lacks(skill)
	return maxf(0.0,2*lack[lack.max_axis_index()]-1)

# What one lesson in this costs somebody with these ranks: skill -> part of a rank. In all
# it is rate times how far the furthest lies, shared out by how far each lies and how many
# ranks they have of it.
static func wears(held: Dictionary,skill: String) -> Dictionary:
	var far := {}
	var all := 0.0
	var most := 0.0
	for known in held:
		if held[known]>0 and known!=skill:
			var off := away(known,skill)
			if off>0:
				far[known] = off*held[known]
				all += far[known]
				most = maxf(most,off)
	for known in far:
		far[known] *= TURNING.rate*most/all
	return far

static func turned(held: Dictionary) -> float:
	var on := leaning(held)
	var heals: float = on[0]
	var fights: float = on[1]
	var rest: float = on[2]
	if heals<=0:
		return 0.0
	var part := heals/(heals+fights)
	return smoothstep(LANDING.turns_from,LANDING.turns_to,heals+part*minf(rest,4*heals))*smoothstep(.5,1.0,part)

# How often anybody hits something elusive, blade or arrow. A curve that only
# the most practised get to the top of.
static func finds(own: float,best: float) -> float:
	return best/(1+exp((LANDING.elusive_at-own)/LANDING.elusive_over))

# How often a blow of the sword counts double against an easy creature, for a
# hand far above it. Nothing beyond `easy`, and nothing for a hand no better than
# a Fighter's on their first day, however easy the creature.
static func sure(own: float,lesson: float) -> float:
	var gap: float = own-maxf(lesson+LANDING.sure_from,hand("Fighter"))
	if lesson>LANDING.easy or gap<=0:
		return 0.0
	return LANDING.sure_most*gap*gap/(gap*gap+LANDING.sure_half*LANDING.sure_half)

const SLOWEST := .3        # Spirit a second, however slow somebody is born
# born: what they came into the world with (birth).
static func apply(p,role: String,xp: Dictionary,born:={}):
	var held := levels(xp)
	var total := 0
	for key in held:
		total += held[key]
	var growth := float(total)/(100+total)
	var e := RANKS
	# How much of a healer they are, and how much of a fighter.
	var on := crafts(role,held)
	var learned := effective(grasped(held,on[1]))
	var at := with_birth(learned,born)
	p.vitality = 100+lean(e.Endurance.health,e.Endurance.health_limit,at.Endurance)+e.Fury.health*minf(at.get("Fury",0.0),cap("Fury"))
	p.health = minf(p.health,p.vitality)
	p.capacity = 100+lean(e.Poise.balance,e.Poise.balance_limit,at.Poise)
	p.recovery = p.REGEN+lean(e.Footwork.balance_per_second,e.Footwork.balance_per_second_limit,at.Footwork)
	p.swing_cost = p.COST
	p.recovery += on[1]*(3+4*growth)
	p.swing_cost += on[0]*(1+4*growth)-on[1]*2
	p.shot_cost = p.swing_cost
	p.precision = maxf(0,at.Aim)
	var lent: float = turned(held)*e.Fitness.physical*held.get("Fitness",0)/6.0
	p.hand = hand("Fighter",learned.Aim-lent,learned.Force-lent,on[1])
	p.miss = p.MISS_CHANCE/(1+e.Aim.accuracy*at.Aim)
	p.quick = lean(e.Aim.draw,e.Aim.draw_limit,at.Aim)
	p.dodge = lean(e.Dodge.evasion,e.Dodge.evasion_limit,at.Dodge)
	# Less than no Force: that part of the blows that land does nothing.
	var force := lean(e.Force.extra_damage,e.Force.extra_damage_limit,at.Force)
	p.bonus_hit = maxf(0,force)
	p.feeble = maxf(0,-force)
	p.regen = clampf(e.Renewal.health_per_second*at.get("Renewal",0.0),0,e.Renewal.health_per_second_limit)
	p.spirit_max = 100+lean(e.Spirit.spirit,e.Spirit.spirit_limit,at.get("Spirit",0.0))
	# Spirit that hurries back is the Healers' own (0.80). A Fighter with an ember
	# has it at everybody's pace, and pays more for their own wounds.
	p.spirit_rate = SPIRIT.returns
	if on[0]>0:
		p.spirit_rate = maxf(SLOWEST,SPIRIT.returns+on[0]*lean(e.Flow.spirit_per_second,e.Flow.spirit_per_second_limit,at.get("Flow",0.0)))
	p.self_rate = lerpf(EMBER.own,MENDING.own,on[0])
	p.self_cost = lerpf(EMBER.own_spends,MENDING.own_spends,on[0])
	p.ally_rate = MENDING.first+lean(e.Mending.heal_others,e.Mending.heal_others_limit,at.get("Mending",0.0))
	p.ally_cost = maxf(MENDING.cheapest,MENDING.spends/p.ally_rate)
	p.self_speed = 1+lean(e.Solace.heal_self,e.Solace.heal_self_limit,at.get("Solace",0.0))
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
	p.ember = bright(role,held)
	p.raise_depth = raise_depth(xp,born)
	if p.ember<EMBER.raises_from:
		p.raise_depth = 0.0
	elif on[0]<1:
		# Beyond a light fall only as far as they are a healer.
		p.raise_depth = minf(p.raise_depth,lerpf(RAISING.light,maxf(RAISING.light,p.raise_depth),on[0]))
