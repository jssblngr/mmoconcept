# 0.40: a small group at the forest edge, with and without a trained Healer.
# Scripted server-side bots (two Fighters, optionally a Healer) fight the
# Holt hounds, and separately a plain mossback, over many seeds. Prints the
# outcomes for docs/economy.md and checks that a Healer who can raise makes
# the difference the design wants.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/group.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Care = preload("res://care.gd")
const DT := 1.0/60

const SEEDS := 40
const FIGHTER := {"Fitness":6}
const HEALER := {"Fitness":2,"Renewal":3,"Spirit":2,"Reach":2,"Raising":4,"Mending":3}
const PLAIN_HEALER := {"Fitness":2,"Renewal":3,"Spirit":2,"Reach":2,"Mending":3}
# The markers' names are older than what lives there now: "GloamHounds" holds
# the three Holt hounds nearest town, "HoltEast" two gloam hounds close by.
const FIGHTS := [["the Holt hounds","GloamHounds"],["a plain mossback","TollboardGuard"]]
# Not yet for a group this new (0.47): country is unlocked slowly.
const BEYOND := ["the gloam hounds","HoltEast"]

var failures := 0
var motion := Motion.new()
var request := 0
var flank := false
var heavy := false

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	motion.index_map()
	# Isolate these duels from unrelated spawns and their random draws.
	motion.map.dens = motion.map.dens.filter(func(d): return d.name in ["GloamHounds","TollboardGuard","HoltEast"])
	if "formation" in OS.get_cmdline_user_args():
		compare_approaches()
		quit(0)
		return
	var results := {}
	print("| Group (%d seeds each) | against | won, nobody departed | won, someone departed | lost | raises | clean wins where both Fighters learned |" % SEEDS)
	print("|---|---|---:|---:|---:|---:|---:|")
	for healer in ["none","plain","raiser"]:
		for fight in (FIGHTS+[BEYOND] if healer=="raiser" else FIGHTS):
			var tally := {"clean":0,"costly":0,"lost":0,"raises":0,"both":0}
			for seed in SEEDS:
				var r := run(seed,healer,fight[1])
				tally[r.outcome] += 1
				tally.raises += r.raises
				if r.outcome=="clean" and r.both:
					tally.both += 1
			results[[healer,fight[1]]] = tally
			print("| %s | %s | %d | %d | %d | %d | %d |" % [{"none":"Two Fighters","plain":"Two Fighters and a Healer without Raising","raiser":"Two Fighters and a Healer with Raising"}[healer],fight[0],tally.clean,tally.costly,tally.lost,tally.raises,tally.both])
	for fight in FIGHTS:
		var none: Dictionary = results[["none",fight[1]]]
		var raiser: Dictionary = results[["raiser",fight[1]]]
		check(raiser.clean>none.clean,"a Healer who can raise brings more of the group home against %s (%d vs %d)" % [fight[0],raiser.clean,none.clean])
		check(raiser.lost<=none.lost,"and loses no more often (%d vs %d)" % [raiser.lost,none.lost])
	var hounds: Dictionary = results[["raiser","GloamHounds"]]
	check(hounds.clean+hounds.costly>=SEEDS*.6,"with a raising Healer the forest edge is workable: the hounds usually fall (%d of %d)" % [hounds.clean+hounds.costly,SEEDS])
	var raised := func(who): return results[[who,"GloamHounds"]].raises+results[[who,"TollboardGuard"]].raises
	check(raised.call("raiser")>raised.call("plain"),"Raising reaches falls a plain Healer cannot (%d vs %d raises)" % [raised.call("raiser"),raised.call("plain")])
	var gloam: Dictionary = results[["raiser",BEYOND[1]]]
	check(gloam.clean<=SEEDS*.2,"but deeper country waits: the same group cannot yet clear the gloam hounds (%d of %d)" % [gloam.clean,SEEDS])
	print("Group failures ",failures)
	quit(1 if failures else 0)

# Optional equipment and positioning experiment on the same two encounters.
func compare_approaches():
	for fight in FIGHTS:
		for use_hilt in [false,true]:
			for pair in [false,true]:
				flank = pair
				heavy = use_hilt
				var clean := 0
				var both := 0
				var duration := 0.0
				for i in SEEDS:
					var r := run(i,"raiser",fight[1])
					if r.outcome=="clean":
						clean += 1
						both += int(r.both)
						duration += r.seconds
				print("%s heavy=%s flank=%s clean=%d both=%d mean=%.1fs" % [fight[0],heavy,flank,clean,both,duration/maxi(clean,1)])

func run(seed: int,healer: String,den: String) -> Dictionary:
	seed(seed)
	var w := World.new(motion,"user://group-%s-%s-%d-%s-%s" % [healer,den,seed,heavy,flank])
	var foes: Array = Encounter.from_den(w.habitat.actors,den)
	# Pick the starting line from the seeded home, too.
	w.habitat.rng.seed = seed
	w.habitat.spawn_rng.seed = seed
	w.habitat.populate()
	for s in w.habitat.actors:
		if not s in foes:
			s.health = 0
			s.dead_time = -1e9
	var party := []
	var names := ["Brand","Corin"]+(["Ilse"] if healer!="none" else [])
	var start: Vector2 = motion.resume(foes[0].home+Vector2(-9,0))
	for i in names.size():
		w.join(names[i],i+2)
		var g = w.people[names[i]]
		var skills: Dictionary = FIGHTER if i<2 else (HEALER if healer=="raiser" else PLAIN_HEALER)
		g.book.profession = "Fighter" if i<2 else "Healer"
		g.book.stone = i==2
		for skill in skills:
			g.book.lessons[skill] = Training.threshold(skills[skill])
			g.book.practice += g.book.lessons[skill]
		g.set_meta("initial",g.book.practice)
		if heavy and i<2:
			g.book.visits.append("weighted_hilt")
		g.book.apply_training()
		var p = g.fight.player
		p.health = p.vitality
		p.spirit = p.spirit_max
		g.fight.rng.seed = seed*31+i
		g.fight.motion.point = motion.resume(start+Vector2(-1.5*(i/2),1.2*(i%2)-.6))
		party.append(g)
	var departed := false
	var raises := 0
	for t in 60*150:
		if foes.all(func(s): return s.health<=0):
			# Afterwards the fallen wait for the Healer, if one stands.
			var lying := party.filter(func(g): return not g.has_meta("gone") and g.fight.player.health<=0)
			var healing := party.filter(func(g): return not g.has_meta("gone") and g.fight.player.health>0 and g.book.profession=="Healer")
			if lying.is_empty() or healing.is_empty() or t>=60*150-1:
				var both := party.slice(0,2).all(func(g): return g.book.practice>g.get_meta("initial"))
				return {"outcome":"costly" if departed or not lying.is_empty() else "clean","raises":raises,"both":both,"seconds":t*DT}
		var standing := party.filter(func(g): return g.fight.player.health>0 and not g.has_meta("gone"))
		if standing.is_empty():
			return {"outcome":"lost","raises":raises}
		for g in party:
			if g.has_meta("gone"):
				continue
			var was: float = g.fight.player.health
			if not bot(w,g,party,foes):
				departed = true
			g.set_meta("was",was)
		w.step()
		for g in party:
			if not g.has_meta("gone") and g.get_meta("was")<=0 and g.fight.player.health>0 and g.fight.motion.point.distance_to(start)<60:
				raises += 1
	return {"outcome":"lost","raises":raises}

# One bot's tick. Returns false when it departs.
func bot(w,g,party: Array,foes: Array) -> bool:
	var f = g.fight
	var p = f.player
	if p.health<=0:
		# Wait while help near could raise; otherwise go home.
		if p.fall==2:
			request += 1
			w.action(g,request,"return","","")
			g.set_meta("gone",true)
			return false
		return true
	if g.book.profession=="Healer":
		var patient = null
		for other in party:
			if other.has_meta("gone"):
				continue
			if other!=g and other.fight.player.health<=0 and (patient==null or patient.fight.player.health>0):
				patient = other
			elif other!=g and other.fight.player.health<other.fight.player.vitality*.6 and patient==null and p.spirit>Care.raise_cost(25)+8:
				# Keep Spirit back for a raise, as the notch on the bar advises.
				patient = other
		if p.health<p.vitality*.5 and not f.care.self_active:
			request += 1
			w.action(g,request,"mend","","on")
		if patient and patient.fight.player.health<=0 and p.spirit<Care.raise_cost(Care.depth(patient.fight.player))+1:
			# Not enough Spirit to raise yet: let go and gather it.
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		if patient:
			var at: Vector2 = patient.fight.motion.point
			# Close enough to touch: press toward them.
			if f.motion.point.distance_to(at)<=Care.REACH+p.reach-.04:
				w.steer(g,g.sequence+1,f.motion.point.direction_to(at),true)
				return true
			# Otherwise walk to a free spot beside them; when a body stops the
			# way, step sideways for a moment.
			var stuck: int = g.get_meta("stuck",0)
			var last: Vector2 = g.get_meta("last",Vector2.INF)
			stuck = stuck+1 if last.distance_to(f.motion.point)<.01 else maxi(0,stuck-1)
			g.set_meta("last",f.motion.point)
			g.set_meta("stuck",stuck)
			var spot := beside(at,f.motion.point,party,foes,g,Vector2.INF)
			g.set_meta("spot",spot)
			var to: Vector2 = (spot-f.motion.point).normalized()
			if stuck>8:
				to = to.rotated(PI/2*(1 if (w.tick/40)%2==0 else -1))
			w.steer(g,g.sequence+1,to,true)
			return true
		var fighters := party.filter(func(o): return o!=g and o.fight.player.health>0 and not o.has_meta("gone"))
		if fighters.is_empty():
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		var behind: Vector2 = fighters[0].fight.motion.point+Vector2(-2.5,0)
		var d: Vector2 = behind-f.motion.point
		w.steer(g,g.sequence+1,d.normalized() if d.length()>.5 else Vector2.ZERO,d.length()>.5)
		return true
	var target = null
	for s in foes:
		if s.health>0 and (target==null or s.point.distance_to(f.motion.point)<target.point.distance_to(f.motion.point)):
			target = s
	if target:
		var goal: Vector2 = target.point
		if flank and absf(f.motion.point.x-goal.x)>1.3:
			goal.y += -1.45 if g==party[0] else 1.45
		w.steer(g,g.sequence+1,f.motion.point.direction_to(goal),true)
	return true

# A free spot at touching distance beside the patient, nearest the Healer.
func beside(at: Vector2,from: Vector2,party: Array,foes: Array,me,avoid: Vector2) -> Vector2:
	var best := at
	var best_d := INF
	for k in 12:
		var spot := at+Vector2.from_angle(k*TAU/12)*.85
		if not motion.clear_spot(spot) or spot.distance_to(avoid)<.3:
			continue
		var crowded := false
		for o in party:
			if o!=me and not o.has_meta("gone") and o.fight.motion.point.distance_to(spot)<.95 and o.fight.motion.point.distance_to(at)>.01:
				crowded = true
		for s in foes:
			if s.health>0 and s.point.distance_to(spot)<.9:
				crowded = true
		if not crowded and spot.distance_to(from)<best_d:
			best = spot
			best_d = spot.distance_to(from)
	return best
