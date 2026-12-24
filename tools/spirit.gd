# Two ways with Spirit (docs/classes.md, part B). A company hunts den after den,
# and the healer's Spirit has to last: fights in the game's own server code,
# then mending what's left, then the walk to the next den.
#
# Most of the rules tried here aren't in the game. spirit.sh lays them on a copy
# of it (spirit.patch) and runs this there. SPIRIT holds the rules to try.
#
# evening  the first two hours of a healer with two Fighters
# outing   the same company at 20, 60, 150 and 400 ranks
# edge     single fights at the edge of what they can do
# seven    four Holt hounds at 20 ranks, 48 times, for a healer of one people
extends "peoples.gd"

var rules: Dictionary = JSON.parse_string(OS.get_environment("SPIRIT")) if OS.get_environment("SPIRIT") else {}
# Whose birth the healer has.
var healer_born := {}

class Hearth extends Kin:
	var gives := false       # presses on with their own Health
	var reserve := 45.5      # Spirit kept back for a raise
	var between := false     # nothing left to fight
	var helpless := 0.0      # seconds somebody was hurt and the Healer couldn't help
	func bot(w,g,party: Array,foes: Array) -> bool:
		if g.book.profession!="Healer" or g.fight.player.health<=0:
			return super.bot(w,g,party,foes)
		if not g.has_meta("born"):
			var i := party.find(g)
			g.set_meta("born",births[i] if i<births.size() else {})
			script_ref.bear(g.fight.player,g.book.lessons,g.book.profession,g.get_meta("born"))
			g.set_meta("stout",g.fight.player.vitality)
		var f = g.fight
		var p = f.player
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
		var fallen: bool = patient!=null and patient.fight.player.health<=0
		var bleed: bool = gives and patient!=null and p.health>p.vitality*(.35 if not between else .6) and (fallen or patient.fight.player.health<patient.fight.player.vitality*(.45 if not between else .6))
		f.care.giving = bleed
		# Own wounds: with Spirit nobody else needs more.
		if p.health<p.vitality*(.5 if not between else .8) and p.spirit>12 and not f.care.self_active and (patient==null or worst>.6):
			request += 1
			w.action(g,request,"mend","","on")
		var enough: bool = p.spirit>(Care.raise_cost(Care.depth(patient.fight.player))+1 if fallen else 1.0 if between or p.quiet>0 else minf(6.0,p.spirit_max*.1)) if patient else false
		if patient and not fallen and not between and not gives and p.spirit<reserve and worst>.5:
			enough = false      # keeps the rest for a raise
		if patient and not enough and not bleed:
			helpless += DT
			patient = null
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
		for g in here:
			var p = g.fight.player
			if p.health<=0:
				p.lain += DT
			g.fight.care.advance(p,DT)
		if here.any(func(g): return g.fight.player.health<=0):
			w.helpers()
		for g in here:
			if g.book.profession!="Healer" or g.fight.player.health<=0:
				continue
			var patient = g.get_meta("patient") if g.has_meta("patient") else null
			if patient==null or patient.has_meta("gone"):
				g.active = false
			else:
				g.fight.motion.point = patient.fight.motion.point+Vector2(-.82,0)
				g.direction = Vector2.RIGHT
				g.active = true
			w.offer(g)

	# One den, then mending until everyone is fit to go on. State carries over.
	func den(party: Array,foe: Array,seed: int,states: Array,patience: float) -> Dictionary:
		var kind := ""
		for k in Encounter.KINDS:
			for f in Encounter.KINDS[k].forms:
				if f.id==foe[0]:
					kind = k
		motion.map.dens = [{"tile":motion.map.key_at(ground),"name":"Trial","creature":kind,"count":foe[1],"variant":foe[0],"at":ground}]
		seed(seed)
		var w := World.new(motion,"user://spirit")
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
			g.set_meta("born",births[i] if i<births.size() else {})
			script_ref.bear(g.fight.player,g.book.lessons,g.book.profession,g.get_meta("born"))
			g.set_meta("stout",g.fight.player.vitality)
			var p = g.fight.player
			if states:
				p.health = p.vitality*states[i][0]
				p.spirit = minf(p.spirit_max,states[i][1])
			g.fight.rng.seed = seed*31+i
			g.fight.motion.point = motion.resume(start+Vector2(-1.5*(i/2),1.2*(i%2)-.6))
			people.append(g)
		var t := 0
		var fell := 0
		var lost := false
		var fought := 0.0
		between = false
		var hold_on := 150*60
		var spirit_low := INF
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
					hold_on = t+int(patience*60)
				if here.all(func(g): return g.fight.player.health>=g.fight.player.vitality*.75):
					break
			for g in here:
				g.set_meta("was",g.fight.player.health)
				bot(w,g,people,foes)
			if between:
				quietly(w,here)
			else:
				w.step()
			for g in here:
				if g.get_meta("was")>0 and g.fight.player.health<=0:
					fell += 1
				if g.book.profession=="Healer":
					spirit_low = minf(spirit_low,g.fight.player.spirit)
			t += 1
		var alive := people.filter(func(g): return not g.has_meta("gone") and g.fight.player.health>0)
		var fit: bool = alive.size()==people.size() and people.all(func(g): return g.fight.player.health>=g.fight.player.vitality*.74)
		return {"seconds":t*DT,"fought":fought if between else t*DT,"lost":lost,"home":not lost and alive.size()==people.size(),"fit":fit,"fell":fell,
			"learned":people.map(func(g): return g.book.practice-g.get_meta("initial")),
			"states":people.map(func(g): return [g.fight.player.health/g.fight.player.vitality,g.fight.player.spirit,g.fight.player.spirit_max,g.fight.player.spirit_rate]),"low":spirit_low}

var hearth := Hearth.new()

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth.script_ref = get_script()
	hearth.mend_below = .92
	hearth.gives = rules.has("give")
	kin.script_ref = get_script()
	party = kin
	for word in OS.get_cmdline_user_args():
		if word in BORN and word!="Nobody":
			healer_born = BORN[word]
	for word in OS.get_cmdline_user_args():
		if word in ["evening","outing","edge","seven"]:
			call(word)
	quit(0)

# How a healer spends ranks: as today, or beginning with the combined lesson.
func healer(total: int) -> Dictionary:
	if not rules.has("kindling"):
		return spread("Healer","even",total) if total else {}
	if total<=4:
		return {"Kindling":total}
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

# A chain of dens: what each learns in an hour of it.
const WALK := 25.0
func chain(members: Array,foe: Array,away: float,dens_: int,seed: int) -> Dictionary:
	var states := []
	var out := {"seconds":0.0,"learned":[0,0,0],"wait":0.0,"fell":0,"homes":0,"helpless":0.0,"fights":0.0}
	hearth.helpless = 0
	hearth.births = [{},{},healer_born]
	var trip_ := 2*away/PACE+20
	for i in dens_:
		var r := hearth.den(members,foe,seed*100+i,states,minf(trip_,240))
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
			out.seconds += trip_+(60 if not r.home else 0)
			states = []
		out.seconds += WALK
	out.helpless = hearth.helpless
	return out

func rate(members: Array,foe: Array,away: float,dens_: int,seeds_: int) -> Dictionary:
	var out := {"F":0.0,"H":0.0,"wait":0.0,"fell":0.0,"homes":0.0,"helpless":0.0,"seconds":0.0}
	for s in seeds_:
		var c := chain(members,foe,away,dens_,s+1)
		out.F += (c.learned[0]+c.learned[1])/2.0
		out.H += c.learned[2]
		for k in ["wait","fell","homes","helpless","seconds"]:
			out[k] += c[k]
	var n := float(dens_*seeds_)
	return {"F":out.F*3600/out.seconds,"H":out.H*3600/out.seconds,"wait":out.wait/n,"fell":out.fell/n,"homes":out.homes/n,"helpless":out.helpless/n,"each":out.seconds/n}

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
		var members := [["Fighter",_f(fighters(f))],["Fighter",_f(fighters(f))],["Healer",healer(healers(h))]]
		var best := {"all":-1.0}
		var order := HUNTS.duplicate()
		order.sort_custom(func(a,b): return _worth(members,a)>_worth(members,b))
		for foe in order.slice(0,3):
			var r := rate(members,foe,foe[2],3,2)
			r.all = 2*r.F+r.H
			if r.all>best.all:
				best = r
				best.where = foe[0]
		print("  %3.0f min  F %d  H %d  %s: F learns %d an hour, H %d (%d%%), waits %.0f s a den, helpless %.0f s, falls %.1f, to the well %.1f" % [i*24,fighters(f),healers(h),best.where,best.F,best.H,roundi(100*best.H/maxf(1,best.F)),best.wait,best.helpless,best.fell,best.homes])
		f += best.F*step
		h += best.H*step
	print("| %s | F %d | H %d |" % [OS.get_environment("NAME"),fighters(f),healers(h)])

func _f(n: int) -> Dictionary:
	return spread("Fighter","even",n) if n else {}

func _worth(members: Array,foe: Array) -> float:
	var sum := 0.0
	for m in members:
		sum += teaches(m[1],Encounter.FORMS[foe[0]])*foe[1]
	# What they can hardly beat isn't worth trying.
	return sum if Encounter.FORMS[foe[0]].lesson<=2.0+3*log(1+members[0][1].values().reduce(func(a,b): return a+b,0))+3 else 0.0

func outing():
	for row in [[20,"bristleback",2],[60,"holt_hound",3],[150,"black_bristleback",3],[400,"gloam_hound",3]]:
		var members := [["Fighter",_f(row[0])],["Fighter",_f(row[0])],["Healer",healer(row[0])]]
		var r := rate(members,[row[1],row[2]],700.0,4,3)
		print("| %s | %d ranks, %s × %d | F %d | H %d | a den takes %.0f s | of it waiting %.0f | helpless %.0f | falls %.2f | well %.2f |" % [OS.get_environment("NAME"),row[0],row[1],row[2],r.F,r.H,r.each,r.wait,r.helpless,r.fell,r.homes])

func edge():
	for row in [[20,"holt_hound",4],[60,"black_bristleback",3],[150,"gloam_hound",3],[400,"lichen_mossback",3]]:
		var members := [["Fighter",_f(row[0])],["Fighter",_f(row[0])],["Healer",healer(row[0])]]
		if rules.get("nobody",false):
			members.pop_back()
		var home := 0.0
		var fell := 0.0
		var f := 0.0
		var h := 0.0
		hearth.births = [{},{},healer_born]
		for s in 16:
			var r := hearth.den(members,[row[1],row[2]],s+1,[],60.0)
			home += float(r.home)/16
			fell += r.fell/16.0
			f += (r.learned[0]+r.learned[1])/2.0
			h += r.learned[2] if r.learned.size()>2 else 0
		print("| %s | %d ranks, %s × %d | home %d%% | falls %.1f | H learns %d%% |" % [OS.get_environment("NAME"),row[0],row[1],row[2],roundi(100*home),fell,roundi(100*h/maxf(1,f))])

func seven():
	var members := [["Fighter",_f(20)],["Fighter",_f(20)],["Healer",healer(20)]]
	var home := 0.0
	var fell := 0.0
	hearth.births = [{},{},healer_born]
	for s in 48:
		var r := hearth.den(members,["holt_hound",4],s+1,[],60.0)
		home += float(r.home)/48
		fell += r.fell/48.0
	print("| %s | home %d%% | falls %.1f |" % [" ".join(OS.get_cmdline_user_args()),roundi(100*home),fell])
