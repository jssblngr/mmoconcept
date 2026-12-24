extends RefCounted

const REACH := .92
const WINDUP := .38
const ALLY_RATE := 5.0
const SELF_RATE := 3.0
const SPIRIT_PER_HP := 1.2
const SELF_SPIRIT_PER_HP := 1.6
const HEALTH_PER_HP := .1
const Training = preload("res://training.gd")
# 0.40: how deep a fall can be raised comes from teachers.json "raising".
static var RAISING: Dictionary = Training.RAISING
static var LIGHT_BLOW: float = RAISING.light
static var RAISE_COST: float = RAISING.cost
const MIN_SUPPORT := 8.0
var target := 0
var held := 0.0
var blocked := false
var self_active := false
var flowing := false
var last_amount := 0.0
var raised := false
# The fights whose hands were needed for the last raise.
var lifted := []
var holding := false
var practice_patient

func release():
	if practice_patient:
		practice_patient.player.mending = 0
	self_active = false
	end_contact()

func end_contact():
	target = 0
	held = 0
	blocked = false
	holding = false
	flowing = false

func practice():
	practice_patient = load("res://encounter.gd").new(preload("res://motion.gd").new(),false)
	practice_patient.motion.point = preload("res://residents.gd").PEOPLE.care.place
	practice_patient.player.health = 76
	release()

static func equipped(book) -> bool:
	return book.profession=="Healer" and book.stone and book.ember()>0 and book.fight.player.health>0

func advance(p,dt):
	if practice_patient:
		var hand = practice_patient.player
		hand.mending = maxf(0,hand.mending-dt)
	p.mending = maxf(0,p.mending-dt)
	p.quiet = maxf(0,p.quiet-dt)
	if p.health>0 and p.regen>0:
		p.health = minf(p.vitality,p.health+p.regen*dt)
	if p.health>0 and p.quiet<=0:
		p.spirit = minf(p.spirit_max,p.spirit+p.spirit_rate*dt)

func self_care(book,enabled: bool):
	var f = book.fight
	self_active = enabled and equipped(book) and f.player.health<f.player.vitality
	if self_active:
		f.log_event("Mending with Spirit.")

func press(book,heading: Vector2,active: bool,patients: Array,dt: float):
	shared_care.clear()
	last_amount = 0
	raised = false
	# Sella's loan can only reach her own practice hand. It cannot
	# restore a travelling companion, raise someone or enable self care.
	if practice_patient and book.profession=="Traveller" and book.fight.player.health>0:
		return contact(book.fight,heading,active,[practice_patient],dt)
	if not equipped(book):
		release()
		return null
	var f = book.fight
	var patient = contact(f,heading,active,patients,dt)
	# Give the companion first claim on the remaining Spirit.
	if self_active:
		mend_self(f,dt)
	return patient

func contact(f,heading: Vector2,active: bool,patients: Array,dt: float):
	if not active or heading.length()<.18:
		end_contact()
		return null
	var patient = select_patient(f,heading.normalized(),patients)
	if not patient:
		end_contact()
		return null
	if target!=patient.get_instance_id():
		end_contact()
		target = patient.get_instance_id()
	held += dt
	if held<WINDUP or blocked:
		return null
	if not transfer(f,patient,dt):
		# A Healer whose hand helps others raise keeps pressing.
		blocked = not holding
		return null
	if not raised:
		spread(f,patient,patients,last_amount)
	if patient.player.health>=patient.player.vitality:
		if patient==practice_patient:
			f.log_event("Sella flexes her hand. ‘Good!’")
		end_contact()
	return patient

func select_patient(f,heading: Vector2,patients: Array):
	var patient
	var best := .86
	for other in patients:
		if other==f or not f.motion.shares_space(other.motion) or other.player.health>=other.player.vitality:
			continue
		var delta: Vector2 = other.motion.point-f.motion.point
		var score := heading.dot(delta.normalized())
		# Reach (0.40) carries a touch a little further.
		if delta.length()<=REACH+f.player.reach and score>best:
			var clear := true
			for i in range(1,8):
				if other!=practice_patient and not f.motion.clear_spot(f.motion.point+delta*(i/8.0)):
					clear = false
					break
			if clear:
				patient = other
				best = score
	return patient

# Charge for the fraction actually restored, including the final short tick.
# A light rescue stays atomic so an interrupted attempt cannot leave a
# standing companion with a fraction of one Health.
func transfer(f,patient,dt: float) -> bool:
	var p = f.player
	var ally = patient.player
	var raising: bool = ally.health<=0
	var cost_of_raise := RAISE_COST
	if raising:
		var verdict := reach_fall(f,ally)
		if verdict=="":
			cost_of_raise = raise_cost(depth(ally))
		else:
			if verdict=="almost":
				if not holding:
					f.log_event(RAISING.almost)
					patient.log_event(RAISING.wait)
				holding = true
			else:
				holding = false
				f.log_event(RAISING.beyond)
				patient.log_event(RAISING.depart)
			return false
	var missing: float = ally.vitality-ally.health
	# Surge (0.40): quicker on someone badly hurt, at a higher Spirit price.
	var rate: float = ALLY_RATE*p.ally_speed
	var per_hp := SPIRIT_PER_HP
	if not raising and p.surge>0 and ally.health<ally.vitality*p.surge_below:
		rate *= 1+p.surge
		per_hp *= 1+p.surge_spirit
	var amount := minf(missing,rate*dt)
	amount = minf(amount,p.spirit/per_hp)
	amount = minf(amount,(p.health-1)/HEALTH_PER_HP)
	if raising:
		amount = 20
		lifted = [f.get_instance_id()] if p.raise_depth+1e-9>=depth(ally) else ally.hands.keys()
	var cost := cost_of_raise if raising else amount*per_hp
	var toll := 5.0 if raising else amount*HEALTH_PER_HP
	if amount<=1e-9 or p.spirit+1e-9<cost or p.health-toll<1-1e-9:
		f.log_event("Low Spirit. Rest and retry." if p.spirit<cost or p.spirit<1e-9 else "Too weak. Seek Sella.")
		patient.log_event("Your healer needs rest.")
		return false
	last_amount = amount
	raised = raising
	p.spirit = maxf(0,p.spirit-cost)
	p.health = maxf(1,p.health-toll)
	p.quiet = 3.0
	ally.health = ally.vitality if missing-amount<1e-9 else ally.health+amount
	ally.blow = 0
	ally.lain = 0
	ally.hands.clear()
	p.glow()
	ally.glow()
	if raising:
		f.log_event("Raised · Health & Spirit spent")
		patient.log_event("An ember’s warmth puts you back on your feet.")
	elif not flowing:
		f.log_event("Sharing Health and Spirit.")
		patient.log_event("A healer shares their strength.")
	flowing = true
	return true

# How much deeper a fall has got after so many seconds: quickly at first, so
# that a Healer in the fight has to hurry, and then slowly.
static func deepened(lain: float) -> float:
	var minutes := lain/60.0
	var hurry: float = RAISING.hurry_minutes
	return RAISING.deepen_per_minute*(minf(minutes,hurry)+maxf(0,minutes-hurry)*RAISING.then_slower)

# Raising (0.40). A fall's depth is the blow that felled them, deepening
# the longer they lie, up to the deepest.
static func depth(p) -> float:
	if p.health>0:
		return 0.0
	return minf(RAISING.deepest,p.blow+deepened(p.lain))

# How much of a creature's lesson raising someone it felled is worth: the
# harder the blow, the more. How long they lay is left out, so that nobody
# learns by waiting.
static func raise_worth(blow: float) -> float:
	return clampf(remap(blow,RAISING.light,RAISING.learn_whole,RAISING.learn_light,1.0),RAISING.learn_light,1.0)

static func raise_cost(d: float) -> float:
	return RAISING.cost+RAISING.cost_per_depth*maxf(0,d-RAISING.light)

# Healers together: the strongest reach plus a share of every other's.
static func combined(reaches: Array) -> float:
	if reaches.is_empty():
		return 0.0
	var sorted := reaches.duplicate()
	sorted.sort()
	var total: float = sorted.pop_back()
	for r in sorted:
		total += RAISING.helpers*r
	return total

# What the fallen are told: 0 standing, 1 hands nearby could raise them
# (help is set by the server from the Healers near), 2 nobody near could.
static func band(p) -> int:
	if p.health>0:
		return 0
	return 1 if p.help>0 and p.help+1e-9>=depth(p) else 2

# This Healer's hand on a fallen traveller: "" when the hands on them now
# reach deep enough, "almost" when the Healers near could together, else
# "beyond". Hands count while pressed within `together` seconds.
func reach_fall(f,ally) -> String:
	var d := depth(ally)
	ally.hands[f.get_instance_id()] = [ally.lain,f.player.raise_depth]
	var reaches := []
	for id in ally.hands.keys():
		var hand: Array = ally.hands[id]
		if ally.lain-hand[0]<=RAISING.together:
			reaches.append(hand[1])
		else:
			ally.hands.erase(id)
	if combined(reaches)+1e-9>=d:
		return ""
	if maxf(ally.help,combined(reaches))+1e-9>=d:
		return "almost"
	return "beyond"

# Circle (0.40): others close beside the patient share part of each
# moment's healing, for Spirit at the usual price. Never raises the fallen.
var spread_amount := 0.0
var shared_care := {}
func spread(f,patient,patients: Array,amount: float):
	spread_amount = 0.0
	var p = f.player
	if p.circle_radius<=0 or amount<=0:
		return
	for other in patients:
		if other==f or other==patient or other==practice_patient or not patient.motion.shares_space(other.motion):
			continue
		var o = other.player
		if o.health<=0 or o.health>=o.vitality or other.motion.point.distance_to(patient.motion.point)>p.circle_radius:
			continue
		var give := minf(o.vitality-o.health,amount*p.circle_share)
		give = minf(give,p.spirit/SPIRIT_PER_HP)
		if give<=1e-9:
			break
		p.spirit -= give*SPIRIT_PER_HP
		o.health = o.vitality if o.vitality-o.health-give<1e-9 else o.health+give
		o.glow()
		spread_amount += give
		shared_care[other.get_instance_id()] = give

func mend_self(f,dt: float):
	var p = f.player
	var missing: float = p.vitality-p.health
	if missing<=0 or p.spirit<1e-9:
		self_active = false
		if missing>0:
			f.log_event("Low Spirit. Rest and retry.")
		return
	# Double the ally toll only during overlap. A partial last tick can
	# end either stream early. A raise has its own fixed cost.
	var ally_rate: float = ALLY_RATE*p.ally_speed
	var self_rate: float = SELF_RATE*p.self_speed
	var overlap := 0.0 if raised else last_amount/ally_rate
	var extra_rate := ally_rate*HEALTH_PER_HP
	var seconds := minf(dt,p.spirit/(self_rate*SELF_SPIRIT_PER_HP))
	seconds = minf(seconds,missing/(self_rate-extra_rate))
	seconds = minf(seconds,(missing+overlap*extra_rate)/self_rate)
	p.spirit = maxf(0,p.spirit-seconds*self_rate*SELF_SPIRIT_PER_HP)
	p.health += seconds*self_rate-minf(seconds,overlap)*extra_rate
	p.quiet = 3.0
	p.glow()
	if p.vitality-p.health<1e-9:
		p.health = p.vitality
		self_active = false
