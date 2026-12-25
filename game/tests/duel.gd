# Shared by balance.gd: one build against one den's worth of creatures, in
# the real combat code on open ground, many seeds. No server, no storage.
extends RefCounted

const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Weapons = preload("res://weapons.gd")
const DT := 1.0/60
# What they hold, and how well it sits (tests/arms.gd). Nothing: the plain sword.
static var arm := ""
static var sits := 1.0

# Flat ground with nothing in the way, so only the numbers decide.
class Arena extends Motion:
	func clear_spot(_p: Vector2,_level:=0) -> bool:
		return true
	func constrain(_origin: Vector2,next: Vector2,_walker:=true) -> Vector2:
		return next
	func grade(_p: Vector2,_direction: Vector2,_level:=0) -> float:
		return 0.0
	func move_to(p: Vector2):
		point = p

static func arena() -> Arena:
	var m := Arena.new()
	m.point = Vector2.ZERO
	m.storey = 0
	return m

static func kind_of(id: String) -> Dictionary:
	for kind in Encounter.KINDS.values():
		for f in kind.forms:
			if f.id==id:
				return kind
	return {}

static func experience(ranks: Dictionary) -> Dictionary:
	var xp := {"Endurance":0,"Poise":0}
	for skill in ranks:
		xp[skill] = Training.threshold(int(ranks[skill]))
	return xp

# One fight. The bot walks straight at the nearest creature and keeps
# pressing. A Healer keeps their stone on themselves whenever hurt.
static func fight(role: String,xp: Dictionary,id: String,count: int,seed: int,limit:=180.0,heavy:=false) -> Dictionary:
	var e := Encounter.new(arena(),false)
	var form: Dictionary = Encounter.FORMS[id]
	var p = e.player
	Training.apply(p,role,xp)
	if arm:
		Weapons.apply(p,arm,sits)
	if heavy:
		p.hilt = true
		p.swing_cost += 6.0
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity
	e.rng.seed = seed*7919+17
	e.spawn_rng.seed = seed
	for i in count:
		var at: Vector2 = Vector2(0,5)+(Vector2.from_angle(i*TAU/count)*form.spread*.8 if count>1 else Vector2.ZERO)
		var s := Encounter.Creature.new(form,at)
		s.health = form.health
		s.cooldown = form.wake_delay
		e.add(s)
		if form.get("damage",0.0)>0:
			e.spiders.append(s)
	for i in count:
		for j in count:
			if i!=j:
				e.actors[i].near.append(j)
		e.actors[i].mates = PackedInt32Array(range(count))
	var t := 0.0
	var taken := 0.0
	var spent := 0.0
	var fell := false
	while t<limit:
		var target = null
		for s in e.actors:
			if s.health>0 and (target==null or s.point.distance_squared_to(e.motion.point)<target.point.distance_squared_to(e.motion.point)):
				target = s
		if target==null:
			break
		var hp: float = p.health
		e.step(e.motion.point.direction_to(target.point),true,DT)
		if p.health<hp:
			taken += hp-p.health
		if p.health<=0:
			fell = true
			break
		if role=="Healer" and p.health<p.vitality:
			var spirit: float = p.spirit
			e.care.last_amount = 0
			e.care.raised = false
			e.care.mend_self(e,DT)
			spent += spirit-p.spirit
		t += DT
	return {"seconds":t,"taken":taken,"fell":fell,"timeout":t>=limit,"health":p.health/p.vitality,"spirit":spent,"left":e.actors.filter(func(s): return s.health>0).size()}

static func many(role: String,xp: Dictionary,id: String,count: int,seeds: int,heavy:=false) -> Dictionary:
	var out := {"wins":0,"seconds":0.0,"taken":0.0,"spirit":0.0}
	for i in seeds:
		var r := fight(role,xp,id,count,i+1,180.0,heavy)
		if not r.fell and not r.timeout:
			out.wins += 1
		out.seconds += r.seconds
		out.taken += r.taken
		out.spirit += r.spirit
	for k in ["seconds","taken","spirit"]:
		out[k] /= seeds
	out.rate = float(out.wins)/seeds
	return out
