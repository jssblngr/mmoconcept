# What a company of three gets out of an evening, and how a new Healer spends
# theirs: they hunt den after den and mend in between, in the game's own server
# code. Numbers for docs/economy.md; nothing here passes or fails.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/evenings.gd -- evening
#
# evening  the first two hours of two Fighters and a Healer
# outing   the same company at 20, 60, 150 and 400 ranks
# edge     single fights at the edge of what they can do
# hounds   four Holt hounds at 20 ranks, 48 times
# never    the same, with a Healer who never gives of themselves
# bold     they go on with half their Health, and not only with three quarters
extends "res://tests/balance.gd"

class Hearth extends "res://tests/party.gd":
	# Out of Spirit they go on with their own Health for somebody below this,
	# as long as they have this much themselves: in a fight, and after it.
	const FOR := [.45,.6]
	const WHILE := [.35,.6]
	var between := false     # nothing left to fight
	var fit_at := .75        # they go on once everybody has so much of their Health
	var linger := 0.0        # and not before so many seconds, when they walk on meanwhile
	var helpless := 0.0      # seconds somebody was hurt and the Healer couldn't help
	var idle := 0.0          # seconds of a fight in which the Healer mended nobody
	var given := 0.0         # Health of their own that went
	var huddled := false
	var stays := true        # false: as they were until 0.80
	var alone_too := true    # whether a Fighter with an ember mends themselves
	var rescues := .35       # below this a Fighter with an ember leaves the fight for a friend
	func bot(w,g,party: Array,foes: Array) -> bool:
		if not g.book.has_ember() or g.fight.player.health<=0:
			return super.bot(w,g,party,foes)
		var f = g.fight
		var p = f.player
		if g.book.profession=="Fighter":
			# A Fighter with an ember of their own (coal.gd) mends themselves as they
			# fight, leaves it for somebody close to falling, or fallen, and mends
			# everybody afterwards.
			if alone_too and p.ember>0 and p.health<p.vitality*.85 and p.spirit>2 and not f.care.self_active:
				request += 1
				w.action(g,request,"mend","","on")
			var urgent := party.filter(func(o): return o!=g and not o.has_meta("gone") and (o.fight.player.health<=0 and o.fight.player.fall==1 and p.raise_depth>0 or o.fight.player.health>0 and o.fight.player.health<o.fight.player.vitality*rescues and p.spirit>8 and p.ember>.2))
			if not between and urgent.is_empty():
				return super.bot(w,g,party,foes)
		var here := party.filter(func(o): return o!=g and not o.has_meta("gone"))
		var patient = null
		var worst := 1.0
		for o in here:
			var part: float = o.fight.player.health/o.fight.player.vitality
			if part<=0 and o.fight.player.fall==1:
				patient = o
				break
			if part>0 and part<minf(worst,mend_below):
				worst = part
				patient = o
		# Stay with whoever they have begun with until they are well, or until
		# somebody is much worse off. A hand has to rest a moment before it mends,
		# so going to and fro between two who are hurt alike helps neither (until
		# 0.80 these did, and a Healer in company looked far weaker than they are).
		var kept = g.get_meta("patient") if g.has_meta("patient") else null
		if stays and kept!=null and kept!=patient and patient!=null and kept in here:
			var part: float = kept.fight.player.health/kept.fight.player.vitality
			if part>0 and part<.97 and worst>part-.25 and not (patient.fight.player.health<=0 and patient.fight.player.fall==1):
				patient = kept
				worst = part
		var fallen: bool = patient!=null and patient.fight.player.health<=0
		# Own wounds: with Spirit nobody else needs more.
		if (alone_too or g.book.profession=="Healer") and p.health<p.vitality*(.5 if not between else .8) and p.spirit>12 and not f.care.self_active and (patient==null or worst>.6):
			request += 1
			w.action(g,request,"mend","","on")
		# The choice, as a player makes it: let go once the hand has, and press again.
		var own: bool = gives and patient!=null and p.health>p.vitality*WHILE[int(between)] and (fallen or worst<FOR[int(between)])
		var enough: bool = p.spirit>(Care.raise_cost(Care.depth(patient.fight.player))+1 if fallen else 1.0 if between or p.quiet>0 else minf(6.0,p.spirit_max*.1)) if patient else false
		if patient and own and not enough and (f.care.refused and not f.care.chosen and not f.care.free):
			g.set_meta("patient",null)
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		if patient and not enough and not own:
			helpless += DT
			patient = null
		if not between and f.care.last_amount<=0:
			idle += DT
		g.set_meta("patient",patient)
		if between:
			return true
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
		var front := here.filter(func(o): return o.fight.player.health>0 and o.book.profession=="Fighter")
		if front:
			var d: Vector2 = front[0].fight.motion.point+Vector2(-2.5,0)-f.motion.point
			w.steer(g,g.sequence+1,heading(g,f.motion.point+d) if d.length()>.5 else Vector2.ZERO,d.length()>.5)
		else:
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
		return true

	# After a fight only care goes on: no creatures, no residents, no walking.
	func quietly(w,here: Array):
		w.tick += 1
		# With more than one who can mend, they stand close enough to reach each
		# other. Going to each other's side, three of them would go round in rings.
		huddled = here.filter(func(g): return g.book.has_ember()).size()>1
		if huddled:
			var at: Vector2 = here[0].fight.motion.point
			for i in here.size():
				here[i].fight.motion.point = at+Vector2.from_angle(TAU*i/here.size())*.44-Vector2(.44,0)
		for g in here:
			var p = g.fight.player
			if p.health<=0:
				p.lain += DT
			g.fight.care.advance(p,DT)
		if here.any(func(g): return g.fight.player.health<=0):
			w.helpers()
		for g in here:
			if not g.book.has_ember() or g.fight.player.health<=0:
				continue
			var patient = g.get_meta("patient") if g.has_meta("patient") else null
			if patient==null or patient.has_meta("gone"):
				g.active = false
			else:
				if not huddled:
					g.fight.motion.point = patient.fight.motion.point+Vector2(-.82,0)
				g.direction = g.fight.motion.point.direction_to(patient.fight.motion.point)
				g.active = true
			w.offer(g)

	# One den, then mending until everyone is fit to go on. State carries over.
	# party: [role, ranks], then true for a Fighter with an ember of their own, and
	# the people they were born to, if they were.
	var holds := "Sword"     # what everybody strikes with
	func den(party: Array,foe: Array,seed_: int,states: Array,patience: float) -> Dictionary:
		var kind := ""
		for k in Encounter.KINDS:
			for f in Encounter.KINDS[k].forms:
				if f.id==foe[0]:
					kind = k
		motion.map.dens = [{"tile":motion.map.key_at(ground),"name":"Trial","creature":kind,"count":foe[1],"variant":foe[0],"at":ground}]
		seed(seed_)
		var w := World.new(motion,"user://evenings")
		w.habitat.rng.seed = seed_
		w.habitat.spawn_rng.seed = seed_
		w.habitat.populate()
		var foes: Array = w.habitat.actors
		var start: Vector2 = motion.resume(foes[0].home+Vector2(-9,0))
		var people := []
		for i in party.size():
			w.join(NAMES[i],i+2)
			var g = w.people[NAMES[i]]
			g.book.file = ""
			g.book.profession = party[i][0]
			if party[i].size()>2 and party[i][2]:
				g.book.visits.append(preload("res://coal.gd").LIT)
			g.book.stone = g.book.has_ember()
			if party[i].size()>3 and party[i][3]:
				# Born to a people (0.81).
				g.book.body = party[i][3]+"_f"
				g.book.visits.append(Training.BORN)
			for skill in party[i][1]:
				g.book.lessons[skill] = Training.threshold(int(party[i][1][skill]))
				g.book.practice += g.book.lessons[skill]
			g.set_meta("initial",g.book.practice)
			g.book.blade = holds
			g.book.apply_training()
			var p = g.fight.player
			p.health = p.vitality
			p.spirit = p.spirit_max
			p.balance = p.capacity
			if states:
				p.health = p.vitality*states[i][0]
				p.spirit = minf(p.spirit_max,states[i][1])
			g.fight.rng.seed = seed_*31+i
			g.fight.motion.point = motion.resume(start+Vector2(-1.5*(i/2),1.2*(i%2)-.6))
			people.append(g)
		var t := 0
		var fell := 0
		var lost := false
		var fought := 0.0
		var left := []           # and of Spirit
		var after := []          # what each had left when the last creature fell
		between = false
		var hold_on := 150*60
		while t<hold_on:
			var cleared := foes.all(func(s): return s.health<=0)
			var here := people.filter(func(g): return not g.has_meta("gone"))
			if here.all(func(g): return g.fight.player.health<=0):
				lost = true
				break
			if cleared:
				if not between:
					between = true
					fought = t*DT
					after = people.map(func(g): return g.fight.player.health/g.fight.player.vitality)
					left = people.map(func(g): return roundi(g.fight.player.spirit))
					hold_on = t+int(patience*60)
				if here.all(func(g): return g.fight.player.health>=g.fight.player.vitality*fit_at) and t*DT-fought>=linger:
					break
			for g in here:
				g.set_meta("was",g.fight.player.health)
				bot(w,g,people,foes)
			var had := here.map(func(g): return g.fight.player.health if g.fight.care.giving else 0.0)
			if between:
				quietly(w,here)
			else:
				w.step()
			for i in here.size():
				if had[i]>0 and here[i].fight.player.giving>0:
					given += maxf(0,had[i]-here[i].fight.player.health)
			for g in here:
				if g.get_meta("was")>0 and g.fight.player.health<=0:
					fell += 1
			t += 1
		var alive := people.filter(func(g): return not g.has_meta("gone") and g.fight.player.health>0)
		var fit: bool = alive.size()==people.size() and people.all(func(g): return g.fight.player.health>=g.fight.player.vitality*(fit_at-.01))
		return {"seconds":t*DT,"fought":fought if between else t*DT,"home":not lost and alive.size()==people.size(),"fit":fit,"fell":fell,"after":after,"left":left,
			"learned":people.map(func(g): return g.book.practice-g.get_meta("initial")),
			"states":people.map(func(g): return [g.fight.player.health/g.fight.player.vitality,g.fight.player.spirit,g.fight.player.spirit_max,g.fight.player.spirit_rate])}

var hearth := Hearth.new()

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth.mend_below = .92
	# "never": they rest instead of giving their own Health.
	hearth.gives = "never" not in OS.get_cmdline_user_args()
	if "bold" in OS.get_cmdline_user_args():
		hearth.fit_at = .5
	for word in OS.get_cmdline_user_args():
		if word in ["evening","outing","edge","hounds"]:
			call(word)
	quit(0)

# How a Healer spends ranks: Kindling first, then a little of everything.
func healer(total: int) -> Dictionary:
	if total<=4:
		return {"Kindling":total} if total else {}
	var ranks := {"Fitness":mini(7,total/5)}
	var core := {"Kindling":1.5,"Endurance":1.0,"Mending":1.1,"Solace":.4}
	if total>=30:
		core.merge({"Stewardship":.7,"Raising":.8})
	if total>=100:
		core.erase("Raising")
		ranks.Raising = 10
	if total>=150:
		core.Wellspring = .3
	var left := total
	for skill in ranks:
		left -= ranks[skill]
	var sum := 0.0
	for skill in core:
		sum += core[skill]
	for skill in core:
		ranks[skill] = roundi(left*core[skill]/sum)
	return ranks

func fighter(total: int) -> Dictionary:
	return spread("Fighter","even",total) if total else {}

# A chain of dens, and what each learns in an hour of it.
const WALK := 25.0
func chain(members: Array,foe: Array,away: float,dens: int,seed_: int) -> Dictionary:
	var states := []
	var out := {"seconds":0.0,"learned":[0,0,0],"wait":0.0,"fell":0,"homes":0}
	hearth.helpless = 0
	hearth.idle = 0
	hearth.given = 0
	var trip := 2*away/PACE+20
	for i in dens:
		var r := hearth.den(members,foe,seed_*100+i,states,minf(trip,240))
		out.seconds += r.seconds
		out.wait += r.seconds-r.fought
		out.fell += r.fell
		for j in 3:
			out.learned[j] += r.learned[j]
		if r.fit:
			states = r.states.map(func(s): return [s[0],minf(s[2],s[1]+s[3]*WALK)])
		else:
			# Back to Sella's well and out again.
			out.homes += 1
			out.seconds += trip+(60 if not r.home else 0)
			states = []
		out.seconds += WALK
	out.helpless = hearth.helpless
	out.idle = hearth.idle
	out.given = hearth.given
	return out

func rate(members: Array,foe: Array,away: float,dens: int,seeds: int) -> Dictionary:
	var out := {"F":0.0,"H":0.0,"wait":0.0,"fell":0.0,"homes":0.0,"helpless":0.0,"idle":0.0,"given":0.0,"seconds":0.0}
	for s in seeds:
		var c := chain(members,foe,away,dens,s+1)
		out.F += (c.learned[0]+c.learned[1])/2.0
		out.H += c.learned[2]
		for k in ["wait","fell","homes","helpless","idle","given","seconds"]:
			out[k] += c[k]
	var n := float(dens*seeds)
	return {"F":out.F*3600/out.seconds,"H":out.H*3600/out.seconds,"wait":out.wait/n,"fell":out.fell/n,"homes":out.homes/n,"helpless":out.helpless/n,"idle":out.idle/n,"given":out.given/n,"each":out.seconds/n}

# What there is within reach of the font, how many at once and how far away.
const HUNTS := [["mill_rat",3,120.0],["shingle_crab",3,660.0],["reed_stoat",2,460.0],["bristleback",2,540.0],["dusk_stoat",3,790.0],["pale_bristleback",2,860.0],["holt_hound",2,1100.0]]

func fighters(xp: float) -> int:
	return total_for("Fighter","even",int(xp)) if xp>=40 else 0

func healers(xp: float) -> int:
	var n := 0
	while n<400 and price(healer(n+1))<=xp:
		n += 1
	return n

# The first two hours: at every quarter the den that teaches the three most.
func evening():
	var f := 0.0
	var h := 0.0
	var step := 2.0*BUSY/5
	for i in 5:
		var members := [["Fighter",fighter(fighters(f))],["Fighter",fighter(fighters(f))],["Healer",healer(healers(h))]]
		var best := {"all":-1.0}
		var order := HUNTS.duplicate()
		order.sort_custom(func(a,b): return worth(members,a)>worth(members,b))
		for foe in order.slice(0,3):
			var r := rate(members,foe,foe[2],3,2)
			r.all = 2*r.F+r.H
			if r.all>best.all:
				best = r
				best.where = foe[0]
		print("%3.0f min  Fighters %d ranks, Healer %d, %s: a Fighter learns %d an hour, the Healer %d (%d%%). A den takes %.0f s, of it %.0f waiting; helpless %.0f s, hands idle in the fight %.0f s, gives %.0f of their own. Falls %.1f, to the well %.1f" % [i*24,fighters(f),healers(h),best.where,best.F,best.H,roundi(100*best.H/maxf(1,best.F)),best.each,best.wait,best.helpless,best.idle,best.given,best.fell,best.homes])
		f += best.F*step
		h += best.H*step
	print("After two hours: Fighters %d ranks, Healer %d (%d and %d experience)" % [fighters(f),healers(h),f,h])

func teaches(ranks: Dictionary,form: Dictionary) -> int:
	var book := Book.new()
	for skill in ranks:
		book.lessons[skill] = Training.threshold(ranks[skill])
	return book.gain_for(form)

func worth(members: Array,foe: Array) -> float:
	var sum := 0.0
	for m in members:
		sum += teaches(m[1],Encounter.FORMS[foe[0]])*foe[1]
	# What they can hardly beat isn't worth trying.
	return sum if Encounter.FORMS[foe[0]].lesson<=2.0+3*log(1+members[0][1].values().reduce(func(a,b): return a+b,0))+3 else 0.0

func outing():
	for row in [[20,"bristleback",2],[60,"holt_hound",3],[150,"black_bristleback",3],[400,"gloam_hound",3]]:
		var members := [["Fighter",fighter(row[0])],["Fighter",fighter(row[0])],["Healer",healer(row[0])]]
		var r := rate(members,[row[1],row[2]],700.0,4,3)
		print("%d ranks, %s × %d: a Fighter learns %d an hour, the Healer %d (%d%%). A den takes %.0f s, of it %.0f waiting; helpless %.0f s, gives %.0f of their own. Falls %.2f, to the well %.2f" % [row[0],row[1],row[2],r.F,r.H,roundi(100*r.H/maxf(1,r.F)),r.each,r.wait,r.helpless,r.given,r.fell,r.homes])

func edge():
	for row in [[20,"holt_hound",4],[60,"black_bristleback",3],[150,"gloam_hound",3],[400,"lichen_mossback",3]]:
		bout(row,16)

func hounds():
	bout([20,"holt_hound",4],48)

func bout(row: Array,tries: int):
	var members := [["Fighter",fighter(row[0])],["Fighter",fighter(row[0])],["Healer",healer(row[0])]]
	var home := 0
	var fell := 0
	var f := 0.0
	var h := 0.0
	for s in tries:
		var r := hearth.den(members,[row[1],row[2]],s+1,[],60.0)
		home += int(r.home)
		fell += r.fell
		f += (r.learned[0]+r.learned[1])/2.0
		h += r.learned[2]
	print("%d ranks, %s × %d: all came home %d%% of %d times, falls %.1f, the Healer learns %d%% of a Fighter's part" % [row[0],row[1],row[2],roundi(100.0*home/tries),tries,float(fell)/tries,roundi(100*h/maxf(1,f))])
