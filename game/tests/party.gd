# Shared by balance.gd: a scripted party against one den, on the real server
# world (world.gd), so credit, sharing, healing and raising are the live
# rules. The bots are group.gd's: Fighters walk at the nearest creature and
# press; Healers mend whoever is worst hurt, keep Spirit back for a raise and
# raise the fallen first; the fallen leave when nobody near could raise them.
extends RefCounted

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Care = preload("res://care.gd")
const DT := 1.0/60
const NAMES := ["Brand","Corin","Dara","Ewan","Fenn","Gale"]

var motion := Motion.new()
var request := 0
# How hurt a companion is before the Healer turns to them.
var mend_below := .75
# Healers go on with their own Health when Spirit is out and somebody is badly
# hurt (0.68), so they need keep no Spirit back for a raise.
var gives := true
# Healers who only fight, to see what their blows are worth.
var healers_strike := false
# Open ground used for every fight: the den the group test also uses.
var ground: Vector2

func _init():
	motion.index_map()
	for d in motion.map.dens:
		if d.name=="HoltEast":
			ground = d.at

# party: [[role, ranks], ...]. foe: [variant id, how many].
# ties: [[sharer index, recipient index], ...] experience shares.
func fight(party: Array,foe: Array,seed: int,limit:=150.0,ties:=[]) -> Dictionary:
	var kind := ""
	for k in Encounter.KINDS:
		for f in Encounter.KINDS[k].forms:
			if f.id==foe[0]:
				kind = k
	motion.map.dens = [{"tile":motion.map.key_at(ground),"name":"Trial","creature":kind,"count":foe[1],"variant":foe[0],"at":ground}]
	seed(seed)
	var w := World.new(motion,"user://party")
	w.habitat.rng.seed = seed
	w.habitat.spawn_rng.seed = seed
	w.habitat.populate()
	var foes: Array = w.habitat.actors
	var start: Vector2 = motion.resume(foes[0].home+Vector2(-9,0))
	var people := []
	for i in party.size():
		w.join(NAMES[i],i+2)
		var g = w.people[NAMES[i]]
		g.book.file = ""
		g.book.profession = party[i][0]
		g.book.stone = party[i][0]=="Healer"
		for skill in party[i][1]:
			g.book.lessons[skill] = Training.threshold(int(party[i][1][skill]))
			g.book.practice += g.book.lessons[skill]
		g.set_meta("initial",g.book.practice)
		g.book.apply_training()
		var p = g.fight.player
		p.health = p.vitality
		p.spirit = p.spirit_max
		p.balance = p.capacity
		g.fight.rng.seed = seed*31+i
		g.fight.motion.point = motion.resume(start+Vector2(-1.5*(i/2),1.2*(i%2)-.6))
		people.append(g)
	for tie in ties:
		w.sharing.links.get_or_add(NAMES[tie[0]],{})[NAMES[tie[1]]] = {"mature":0.0,"carry":0.0}
	begins(w,people)
	var raises := 0
	var departed := 0
	var seconds := limit
	var fell := 0
	for t in int(limit*60):
		var cleared := foes.all(func(s): return s.health<=0)
		var here := people.filter(func(g): return not g.has_meta("gone"))
		var lying := here.filter(func(g): return g.fight.player.health<=0)
		if here.size()==lying.size():
			seconds = t*DT
			break
		if cleared:
			var hands := here.filter(func(g): return g.book.profession=="Healer" and g.fight.player.health>0)
			if lying.is_empty() or hands.is_empty():
				seconds = t*DT
				break
		for g in here:
			g.set_meta("was",g.fight.player.health)
			if not bot(w,g,people,foes):
				departed += 1
		w.step()
		for g in here:
			var hp: float = g.fight.player.health
			if g.get_meta("was")<=0 and hp>0 and not g.has_meta("gone"):
				raises += 1
			elif g.get_meta("was")>0 and hp<=0:
				fell += 1
	ends(people)
	var alive := people.filter(func(g): return not g.has_meta("gone") and g.fight.player.health>0)
	var won := foes.all(func(s): return s.health<=0)
	var learned := people.map(func(g): return g.book.practice-g.get_meta("initial"))
	var health := 0.0
	for g in alive:
		health += g.fight.player.health/g.fight.player.vitality/people.size()
	return {"won":won,"clean":won and alive.size()==people.size(),"seconds":seconds,"raises":raises,"fell":fell,"departed":departed,"learned":learned,"health":health}

# For whoever measures something else besides (borrowing.gd).
func begins(_w,_people: Array):
	pass
func ends(_people: Array):
	pass

func many(party: Array,foe: Array,seeds: int,ties:=[]) -> Dictionary:
	var out := {"won":0.0,"clean":0.0,"seconds":0.0,"raises":0.0,"fell":0.0,"health":0.0,"learned":[]}
	out.learned.resize(party.size())
	out.learned.fill(0.0)
	for i in seeds:
		var r := fight(party,foe,i+1,150.0,ties)
		for k in ["won","clean","seconds","raises","fell","health"]:
			out[k] += float(r[k])/seeds
		for j in party.size():
			out.learned[j] += float(r.learned[j])/seeds
	return out

func bot(w,g,party: Array,foes: Array) -> bool:
	var f = g.fight
	var p = f.player
	if p.health<=0:
		if p.fall==2:
			request += 1
			w.action(g,request,"return","","")
			g.set_meta("gone",true)
			return false
		return true
	var here := party.filter(func(o): return o!=g and not o.has_meta("gone"))
	var standing := here.filter(func(o): return o.fight.player.health>0)
	if g.book.profession=="Healer" and here and not healers_strike:
		if p.health<p.vitality*.5 and not f.care.self_active:
			request += 1
			w.action(g,request,"mend","","on")
		var patient = null
		for o in here:
			var hp: float = o.fight.player.health/o.fight.player.vitality
			if hp<=0:
				patient = o
				break
			if hp<mend_below and (p.spirit>Care.raise_cost(25)+8 or gives and (p.spirit>8 or hp<.45 and p.health>p.vitality*.4)) and (patient==null or hp<patient.fight.player.health/patient.fight.player.vitality):
				patient = o
		var own: bool = gives and patient!=null and p.health>p.vitality*.4 and patient.fight.player.health<patient.fight.player.vitality*.45
		if patient and patient.fight.player.health<=0 and not own and p.spirit<Care.raise_cost(Care.depth(patient.fight.player))+1:
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		# The choice, as a player makes it: let go once the hand has, and press again.
		if own and f.care.refused and not f.care.chosen and not f.care.free:
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		if patient and f.care.giving and not own:
			patient = null
		if patient:
			var at: Vector2 = patient.fight.motion.point
			if f.motion.point.distance_to(at)<=Care.REACH+p.reach-.04:
				w.steer(g,g.sequence+1,f.motion.point.direction_to(at),true)
				return true
			var last: Vector2 = g.get_meta("last",Vector2.INF)
			var stuck: int = g.get_meta("stuck",0)
			stuck = stuck+1 if last.distance_to(f.motion.point)<.01 else maxi(0,stuck-1)
			g.set_meta("last",f.motion.point)
			g.set_meta("stuck",stuck)
			var to: Vector2 = heading(g,beside(at,f.motion.point,party,foes,g))
			if stuck>8:
				to = to.rotated(PI/2*(1 if (w.tick/40)%2==0 else -1))
			w.steer(g,g.sequence+1,to,true)
			return true
		var front := standing.filter(func(o): return o.book.profession=="Fighter")
		if front:
			var d: Vector2 = front[0].fight.motion.point+Vector2(-2.5,0)-f.motion.point
			w.steer(g,g.sequence+1,heading(g,f.motion.point+d) if d.length()>.5 else Vector2.ZERO,d.length()>.5)
			return true
	var target = null
	for s in foes:
		if s.health>0 and (target==null or s.point.distance_to(f.motion.point)<target.point.distance_to(f.motion.point)):
			target = s
	if target:
		# Fan out a little so companions do not queue behind one another.
		var goal: Vector2 = target.point
		var place := party.find(g)
		if party.size()>1 and f.motion.point.distance_to(goal)>1.6:
			goal += Vector2(0,1.3*(1 if place%2 else -1))
		w.steer(g,g.sequence+1,heading(g,goal),true)
	else:
		w.steer(g,g.sequence+1,Vector2.ZERO,false)
	return true

# Which way to walk for somewhere: straight, on open ground. The hive's
# parties (hive_fights.gd) know their way round corners.
func heading(g,goal: Vector2) -> Vector2:
	return g.fight.motion.point.direction_to(goal)

func beside(at: Vector2,from: Vector2,party: Array,foes: Array,me) -> Vector2:
	var best := at
	var nearest := INF
	for k in 12:
		var spot := at+Vector2.from_angle(k*TAU/12)*.85
		if not motion.clear_spot(spot) or spot.distance_to(from)>=nearest:
			continue
		var free := true
		for o in party:
			if o!=me and not o.has_meta("gone") and o.fight.motion.point.distance_to(spot)<.95 and o.fight.motion.point.distance_to(at)>.01:
				free = false
		for s in foes:
			if s.health>0 and s.point.distance_to(spot)<.9:
				free = false
		if free:
			best = spot
			nearest = spot.distance_to(from)
	return best
