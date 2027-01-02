extends RefCounted

const REACH := .92
const WINDUP := .38
const HEALTH_PER_HP := .1
const Training = preload("res://training.gd")
const Loan = preload("res://loan.gd")
# 0.40: how deep a fall can be raised comes from teachers.json "raising".
static var RAISING: Dictionary = Training.RAISING
static var LIGHT_BLOW: float = RAISING.light
static var RAISE_COST: float = RAISING.cost
static var GIVING: Dictionary = Training.GIVING
static var EMBER: Dictionary = Training.EMBER
static var CHILLED: float = preload("res://content.gd").data("moonlight").cold.returns
const MIN_SUPPORT := 8.0
# Once the hand is on somebody (0.117), it isn't easily lost again: it finds them this
# much further off and steered this much less straight at, and when it slips off them
# altogether it has so many seconds to come back and go on as if it hadn't.
const KEEPS := .35
const LEANS := .5            # as far as grip.gd holds them to each other (WIDE)
const SLIPS := .4
const FIRST := .86           # and how straight at somebody it has to be to begin
const STAYS := .12           # somebody else has to be meant so much more clearly
const LIGHT := .18           # a cursor nearer the middle than this presses on nobody
const SEEKS := 3.0           # and this far off somebody hurt is near (grip.gd)
# How hurt Sella's hand is, to practise on.
const PRACTICE := 12.0
var target := 0
var held := 0.0
# Where whoever the hand is on stood after the last step, or INF. The next step holds the
# healer to them by it (grip.gd). Only the server knows, or whoever plays alone.
var at := Vector2.INF
var slipped := 0.0           # seconds since the hand last touched them
var seeks := false           # somebody hurt is near, and the hand is on its way
var blocked := false
var self_active := false
var flowing := false
var last_amount := 0.0
var raised := false
# The fights whose hands were needed for the last raise.
var lifted := []
var holding := false
var planted := []         # whoever goes on mending by itself from this hand (loan.gd plant)
var practice_patient
# Giving of oneself (0.68). When Spirit runs out the hand lets go, and nobody
# ever slides from Spirit into their own Health. Only a Healer who lets go too,
# and then presses again, goes on with that.
#   refused  the hand has let go for want of Spirit, and none has come back
#   free     and so has the Healer, since
#   chosen   so this press is a choice, for one patient
#   giving   whose, once they have begun
#   asked    seconds in which to answer. After that they are asked again, so
#            that nobody walks off with an old yes and spends it on the next
const NEARLY_OUT := .5       # seconds of mending left: as good as none
const ASKED := 5.0
var asked := 0.0
var refused := false
var free := false
var chosen := false
var giving := 0

func release():
	if practice_patient:
		practice_patient.player.mending = 0
	self_active = false
	seeks = false
	# Being stopped is not letting go: whoever is torn away, or whose line
	# drops for a moment, is asked again.
	refused = false
	free = false
	chosen = false
	giving = 0
	end_contact()

func end_contact():
	target = 0
	held = 0
	at = Vector2.INF
	slipped = 0
	blocked = false
	holding = false
	flowing = false

func practice():
	practice_patient = load("res://encounter.gd").new(preload("res://motion.gd").new(),false)
	practice_patient.motion.point = preload("res://residents.gd").PEOPLE.care.place
	practice_patient.player.health = practice_patient.player.vitality-PRACTICE
	release()

static func equipped(book) -> bool:
	return book.has_ember() and book.stone and not book.dark and book.fight.player.health>0

# Whether what is in their hand is more than a glow: enough to raise somebody by, to light
# another from, and for the things in the Blackspruce to mind (shun.gd). Otherwise every
# Fighter would carry one for that alone.
static func shines(book) -> bool:
	return equipped(book) and book.fight.player.ember>=EMBER.raises_from

func advance(p,dt):
	if practice_patient:
		var hand = practice_patient.player
		hand.mending = maxf(0,hand.mending-dt)
		Loan.grow(practice_patient,dt)
	p.rest(dt,CHILLED)

func self_care(book,enabled: bool):
	var f = book.fight
	if enabled and equipped(book) and f.player.ember<=0:
		f.log_event(EMBER.faint)
		return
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
	asked = maxf(0,asked-dt)
	if asked<=0:
		refused = false
		free = false
		chosen = false
		giving = 0
	if not active:
		free = refused
		chosen = false
		giving = 0
	elif free:
		free = false
		chosen = true
	seeks = false
	if not active:
		end_contact()
		return null
	if heading.length()<LIGHT:
		# They have stopped, or the cursor has only crossed the middle.
		flowing = false
		slip(dt)
		return null
	var patient = select_patient(f,heading.normalized(),patients)
	if not patient:
		keep_hold(f,heading.normalized(),dt)
		return null
	if target!=patient.get_instance_id():
		end_contact()
		target = patient.get_instance_id()
	at = patient.motion.point
	slipped = 0
	held += dt
	if held<WINDUP or blocked:
		return null
	Loan.plant(f,patient)
	if not transfer(f,patient,dt):
		# A Healer whose hand helps others raise keeps pressing.
		blocked = not holding
		return null
	if raised:
		# On their feet. If it cost them more than Spirit, that is enough, and
		# to go on is another choice.
		blocked = giving!=0
		refused = blocked
		asked = ASKED
		chosen = false
		giving = 0
	if not raised:
		spread(f,patient,patients,last_amount)
	if patient.player.health>=patient.player.vitality:
		if patient==practice_patient:
			f.log_event("Sella flexes her hand. ‘Good!’")
			end_contact()
		rest()
	return patient

# They are well. The hand stays where it is, and begins afresh with the next wound.
func rest():
	held = 0
	blocked = false
	flowing = false

# Nobody under the hand needs it just now. It stays on whoever it was on while they are
# well, as long as the healer goes on pressing, and for a moment when they have slipped away.
func keep_hold(f,heading: Vector2,dt: float):
	var hand = instance_from_id(target) if target else null
	if not hand or hand==practice_patient or not f.motion.shares_space(hand.motion):
		end_contact()
		return
	var delta: Vector2 = hand.motion.point-f.motion.point
	at = hand.motion.point
	flowing = false
	if hand.player.health>=hand.player.vitality and heading.dot(delta.normalized())>LEANS and delta.length()<=REACH+f.player.reach+KEEPS:
		slipped = 0
		rest()
		return
	slip(dt)

func slip(dt: float):
	slipped += dt
	if held<WINDUP:
		held = 0
	if slipped>SLIPS:
		end_contact()

func select_patient(f,heading: Vector2,patients: Array):
	var patient
	var best := 0.0
	for other in patients:
		if other==f or not f.motion.shares_space(other.motion) or other.player.health>=other.player.vitality:
			continue
		var delta: Vector2 = other.motion.point-f.motion.point
		seeks = seeks or delta.length()<SEEKS
		var score := heading.dot(delta.normalized())
		var on_them: bool = other.get_instance_id()==target
		# Reach (0.40) carries a touch a little further.
		if score<=(LEANS if on_them else FIRST) or delta.length()>REACH+f.player.reach+(KEEPS if on_them else 0.0):
			continue
		if on_them:
			score += STAYS
		if score>best:
			var clear := true
			for i in range(1,8):
				var between: Vector2 = f.motion.point+delta*(i/8.0)
				# A way that carries them both (motion.gd opening) is ground as well.
				if other!=practice_patient and not f.motion.clear_spot(between) and not (f.motion.storey==0 and f.motion.opening(between)):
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
	# An ember that burns low (training.gd bright).
	if p.ember<=0 or raising and p.raise_depth<=0:
		f.log_event(EMBER.faint if p.ember<=0 else EMBER.low)
		return false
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
	# A dim ember takes as much Spirit each second as a bright one, for less.
	var rate: float = p.ally_rate*p.ember
	var per_hp: float = p.ally_cost/p.ember
	if not raising and p.surge>0 and ally.health<ally.vitality*p.surge_below:
		rate *= 1+p.surge
		per_hp *= 1+p.surge_spirit
	# One choice is for one patient, and only while there is no Spirit.
	if patient==practice_patient or (giving and giving!=patient.get_instance_id()):
		chosen = false
	if not raising and p.spirit>=per_hp*rate*NEARLY_OUT:
		refused = false
		chosen = false
	var own := 0.0
	var bare: bool = chosen and not raising and p.spirit<per_hp*rate*dt
	if bare:
		rate = maxf(rate,GIVING.least*p.ember)
	var amount := minf(missing,rate*dt)
	var cost := 0.0
	var toll := 0.0
	if raising:
		amount = 20
		lifted = [f.get_instance_id()] if p.raise_depth+1e-9>=depth(ally) else ally.hands.keys()
		cost = cost_of_raise
		toll = 5.0
		if chosen and p.spirit<cost:
			own = cost-p.spirit
			cost = p.spirit
	elif bare:
		amount = minf(amount,(p.health-1)/GIVING.cost)
		own = amount*GIVING.cost
	else:
		amount = minf(amount,p.spirit/per_hp)
		amount = minf(amount,(p.health-1)/HEALTH_PER_HP)
		cost = amount*per_hp
		toll = amount*HEALTH_PER_HP
	if amount<=1e-9 or p.spirit+1e-9<cost or p.health-toll-own<1-1e-9:
		var dry: bool = own<=0 and not bare and (p.spirit<cost or p.spirit<1e-9)
		# Whether there is still something else to give, if they choose to.
		refused = dry and patient!=practice_patient and p.health>1+(5.0+cost-p.spirit if raising else GIVING.cost)
		chosen = false
		asked = ASKED
		f.log_event(GIVING.spent if refused else "Low Spirit. Rest and retry." if dry else "Too weak. Seek Sella.")
		patient.log_event("Your healer needs rest.")
		return false
	if own>0:
		if not giving:
			giving = patient.get_instance_id()
			f.log_event(GIVING.yours)
			p.drawn = GIVING.beat      # the first is felt at once
		heartbeat(p,own)
		p.given_to = patient.get_instance_id()
		asked = ASKED
	toll += own
	last_amount = amount
	raised = raising
	p.spirit = maxf(0,p.spirit-cost)
	p.health = maxf(1,p.health-toll)
	p.quiet = Training.SPIRIT.waits
	ally.health = ally.vitality if missing-amount<1e-9 else ally.health+amount
	ally.blow = 0
	ally.lain = 0
	ally.hands.clear()
	p.glow()
	ally.glow()
	if raising:
		if own<=0:
			f.log_event("Raised · Health & Spirit spent")
		patient.log_event("An ember’s warmth puts you back on your feet.")
	elif not flowing:
		if own<=0:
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

# One for every so much of their own that goes, twice as many near the end.
static func heartbeat(p,own: float):
	p.giving = .24
	p.drawn += own
	var each: float = GIVING.beat*(.5 if p.health<p.vitality*GIVING.pale else 1.0)
	if p.drawn>=each:
		p.beats = (p.beats+1)&255
		p.drawn = fmod(p.drawn-each,each)

# Raising (0.40). A fall's depth is the blow that felled them, deepening
# the longer they lie, up to the deepest.
static func depth(p) -> float:
	if p.health>0:
		return 0.0
	return minf(RAISING.deepest,p.blow+(deepened(p.lain) if p.sinks else 0.0))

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
		give = minf(give,p.spirit*p.ember/p.ally_cost)
		if give<=1e-9:
			break
		p.spirit -= give*p.ally_cost/p.ember
		o.health = o.vitality if o.vitality-o.health-give<1e-9 else o.health+give
		o.glow()
		spread_amount += give
		shared_care[other.get_instance_id()] = give

func mend_self(f,dt: float):
	var p = f.player
	var missing: float = p.vitality-p.health
	if missing<=0 or p.spirit<1e-9 or p.ember<=0:
		self_active = false
		if missing>0 and p.ember>0:
			f.log_event("Low Spirit. Rest and retry.")
		return
	# Double the ally toll only during overlap. A partial last tick can
	# end either stream early. A raise has its own fixed cost.
	var ally_rate: float = p.ally_rate*p.ember
	var self_rate: float = p.self_rate*p.self_speed*p.ember
	var per_hp: float = p.self_cost/p.ember
	var overlap := 0.0 if raised else last_amount/ally_rate
	var extra_rate := ally_rate*HEALTH_PER_HP
	var seconds := minf(dt,p.spirit/(self_rate*per_hp))
	seconds = minf(seconds,missing/(self_rate-extra_rate))
	seconds = minf(seconds,(missing+overlap*extra_rate)/self_rate)
	p.spirit = maxf(0,p.spirit-seconds*self_rate*per_hp)
	p.health += seconds*self_rate-minf(seconds,overlap)*extra_rate
	p.quiet = Training.SPIRIT.waits
	p.glow()
	if p.vitality-p.health<1e-9:
		p.health = p.vitality
		self_active = false
