extends RefCounted

# A fresh approach must hold through the wind-up. Cooldown belongs to the
# healer, so changing patients or clicking twice cannot hurry a pulse.
const REACH := .92
const WINDUP := .38
const INTERVAL := .85
const LIGHT_BLOW := 14.0
const RAISE_COST := 32.0
const MIN_SUPPORT := 8.0
var target := 0
var held := 0.0
var blocked := false
var last_amount := 0.0
var practice_patient

func release():
	target = 0
	held = 0
	blocked = false

func practice():
	practice_patient = load("res://encounter.gd").new()
	practice_patient.motion.point = preload("res://residents.gd").PEOPLE.care.place
	practice_patient.player.health = 76
	release()

static func equipped(book) -> bool:
	return book.profession=="Healer" and book.stone and book.fight.player.health>0

static func advance(p,dt):
	p.mending = maxf(0,p.mending-dt)
	p.pulse = maxf(0,p.pulse-dt)
	p.quiet = maxf(0,p.quiet-dt)
	if p.health>0 and p.quiet<=0:
		p.spirit = minf(100,p.spirit+4*dt)

func press(book,heading: Vector2,active: bool,patients: Array,dt: float):
	if not active or heading.length()<.18 or not equipped(book):
		release()
		return null
	var f = book.fight
	var patient
	var best := .86
	for other in patients:
		if other==f or other.player.health>=other.player.vitality:
			continue
		var delta: Vector2 = other.motion.point-f.motion.point
		var score := heading.normalized().dot(delta.normalized())
		if delta.length()<=REACH and score>best:
			var clear := true
			for i in range(1,8):
				if other!=practice_patient and not f.motion.clear_spot(f.motion.point+delta*(i/8.0)):
					clear = false
			if clear:
				patient = other
				best = score
	if not patient:
		release()
		return null
	if target!=patient.get_instance_id():
		release()
		target = patient.get_instance_id()
	held += dt
	if held<WINDUP or blocked or f.player.pulse>0:
		return null
	if not give(book,patient):
		blocked = true
		return null
	if patient.player.health>=patient.player.vitality:
		release()
	return patient

func self_care(book):
	release()
	if equipped(book):
		give(book,book.fight)

func give(book,patient) -> bool:
	var f = book.fight
	var p = f.player
	var ally = patient.player
	var own: bool = patient==f
	var raising: bool = ally.health<=0
	var amount := minf(10 if own else 20 if raising else 12,ally.vitality-ally.health)
	var cost := RAISE_COST if raising else 22.0 if own else 14.0
	var toll := 0.0 if own else amount*.25
	if amount<=0 or p.pulse>0:
		f.log_event("Already well." if amount<=0 else "Let the stone settle.")
		return false
	if raising and ally.blow>LIGHT_BLOW:
		f.log_event("Too deep. Advise E to return.")
		patient.log_event("Deep fall. Use E to return.")
		return false
	if p.spirit<cost or p.health<=toll:
		f.log_event("Low Spirit. Rest and retry." if p.spirit<cost else "Too weak. Seek Sella.")
		if not own:
			patient.log_event("Your healer needs rest.")
		return false
	last_amount = amount
	p.spirit -= cost
	p.health -= toll
	p.pulse = INTERVAL
	p.quiet = 3.0
	ally.health = minf(ally.vitality,ally.health+amount)
	ally.blow = 0
	ally.mending = .65
	if own:
		f.log_event("Spirit knits your wounds.")
	else:
		f.log_event("Raised · Health & Spirit spent" if raising else "Mended · Health & Spirit spent")
		patient.log_event("You rise by moonstone." if raising else "A healer shares their strength.")
		if patient==practice_patient and ally.health>=ally.vitality:
			f.log_event("Sella flexes her hand. ‘Good!’")
	return true
