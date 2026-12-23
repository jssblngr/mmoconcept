# How fast travellers learn from creatures (0.39), worked out from the data
# alone: the kills-to-rank table in docs/economy.md is this script's output,
# and the first hour is checked against 0.38's fixed practice limits.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/pace.gd
extends SceneTree

const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Content = preload("res://content.gd")
const Toll = preload("res://toll.gd")
const Ground = preload("res://world/ground.gd")

# 0.38's numbers, for comparison only: a kill taught its full xp until the
# traveller's practice reached the kind's limit, then nothing.
const OLD := {"rat":{"xp":12,"limit":180,"health":1},"bristleback":{"xp":40,"limit":2400,"health":5}}

const BUILDS := [
	["A fresh traveller","",{},"Fitness"],
	["Fighter, Fitness 3","",{"Fitness":3},"Fitness"],
	["Fighter, Fitness 5 and Vanguard 3","",{"Fitness":5,"Vanguard":3},"Vanguard"],
	["Guard, Fitness 3 and Poise 5","",{"Fitness":3,"Poise":5},"Poise"],
	["Healer, Fitness 2 and Renewal 5","",{"Fitness":2,"Renewal":5},"Renewal"],
	["At 0.38's old cap, Fitness 7 and Vanguard 7","",{"Fitness":7,"Vanguard":7},"Vanguard"],
	# 0.40: wide builds across the new teachers.
	["Healer, five ranks in each of ten healing skills","",{"Spirit":5,"Flow":5,"Mending":5,"Solace":5,"Stewardship":5,"Reach":5,"Surge":5,"Circle":5,"Raising":5,"Wellspring":5},"Spirit"],
	["Fighter, Fitness 5, Vanguard 3, Challenge 3 and Fury 2","",{"Fitness":5,"Vanguard":3,"Challenge":3,"Fury":2},"Fury"],
	["Wanderer, Fitness 3, Pathfinding 4 and Tidewalking 4","",{"Fitness":3,"Pathfinding":4,"Tidewalking":4},"Tidewalking"],
	# 0.48: a hundred, three hundred and a thousand ranks.
	["Fighter of a hundred ranks","",{"Fitness":7,"Endurance":16,"Poise":15,"Footwork":15,"Dodge":15,"Aim":8,"Force":15,"Vanguard":9},"Force"],
	["Healer of a hundred ranks","",{"Fitness":7,"Endurance":14,"Spirit":14,"Flow":14,"Mending":14,"Solace":10,"Stewardship":14,"Raising":10,"Reach":3},"Mending"],
	["Fighter of three hundred","",{"Fitness":7,"Endurance":42,"Poise":42,"Footwork":42,"Dodge":42,"Aim":20,"Force":42,"Vanguard":42,"Tidewalking":21},"Force"],
	["Fighter of a thousand","",{"Fitness":7,"Endurance":140,"Poise":140,"Footwork":140,"Dodge":140,"Aim":70,"Force":140,"Vanguard":140,"Tidewalking":83},"Force"],
]
const PREY := ["rat","field_hare","shingle_crab","reed_stoat","bristleback","pale_bristleback","grey_strider","holt_hound","mossback","gloam_hound","lichen_mossback","elder_mossback"]

var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var names: Dictionary = Content.names().creatures
	print("| Build, training for the next rank in | "+" | ".join(PREY.map(func(id): return names[id]))+" |")
	print("|---|"+"---|".repeat(PREY.size()))
	for build in BUILDS:
		var cells := []
		for id in PREY:
			var n := kills_to_rank(build[2],build[3],Encounter.FORMS[id])
			cells.append(str(n) if n>0 else "—")
		print("| %s → %s %d | %s |" % [build[0],build[3],build[2].get(build[3],0)+1," | ".join(cells)])
	print("")
	first_hour()
	print("")
	to_the_fort()
	print("Pace failures ",failures)
	quit(1 if failures else 0)

# Kills of one creature to complete the next rank of one skill, learning as
# standing rises; 0 when it stops teaching first (or would take over 999).
func kills_to_rank(ranks: Dictionary,skill: String,form: Dictionary) -> int:
	var xp := {}
	for k in ranks:
		xp[k] = Training.threshold(ranks[k])
	var goal := Training.threshold(ranks.get(skill,0)+1)
	xp[skill] = xp.get(skill,0)
	for n in range(1,1000):
		var gain := roundi(form.xp*Training.teaching(Training.standing(xp,0),form.lesson))
		if gain<=0:
			return 0
		xp[skill] += gain
		if xp[skill]>=goal:
			return n
	return 0

# A fresh traveller kills rats while they teach at least half their amount,
# then bristlebacks, saving the experience (it counts toward standing the
# same as trained ranks). Kills and blows (hits needed) to 40, 120 and 240.
func first_hour():
	var marks := [40,120,240]
	var old := walk(func(kind,practice): return OLD[kind].xp if practice<OLD[kind].limit else 0,
		func(kind,practice): return OLD[kind].xp if practice<OLD[kind].limit else 0,marks,true)
	var now := walk(func(kind,practice): return roundi(Encounter.FORMS[kind].xp*Training.teaching(Training.standing({},practice),Encounter.FORMS[kind].lesson)),
		func(kind,practice): return roundi(Encounter.FORMS[kind].xp*Training.teaching(Training.standing({},practice),Encounter.FORMS[kind].lesson)),marks,false)
	print("| A fresh traveller, rats then bristlebacks | to 40 | to 120 | to 240 |")
	print("|---|---|---|---|")
	print("| 0.38 kills (rats + bristlebacks) | %s |" % " | ".join(old.map(func(r): return "%d (%d + %d)" % [r.rats+r.bristlebacks,r.rats,r.bristlebacks])))
	print("| Now kills (rats + bristlebacks) | %s |" % " | ".join(now.map(func(r): return "%d (%d + %d)" % [r.rats+r.bristlebacks,r.rats,r.bristlebacks])))
	print("| 0.38 blows | %s |" % " | ".join(old.map(func(r): return str(r.blows))))
	print("| Now blows | %s |" % " | ".join(now.map(func(r): return str(r.blows))))
	var ratio: float = float(now.back().blows)/old.back().blows
	check(ratio>=.75 and ratio<=1.3,"the first three ranks take close to 0.38's effort (%.2f of its blows)" % ratio)
	# Newcomers stay close to home for their first fifty to a hundred ranks
	# (0.42.2), but the granary's small rats are outgrown well before that.
	var done := 0
	for ranks in range(0,200):
		if Encounter.FORMS.rat.xp*Training.teaching(Training.measure(ranks),Encounter.FORMS.rat.lesson)>=1:
			done = ranks
	check(done>=5 and done<=30,"granary rats are outgrown within thirty weighted ranks (%d)" % done)

func walk(rat: Callable,bristle: Callable,marks: Array,old: bool) -> Array:
	var practice := 0
	var out := []
	var r := {"rats":0,"bristlebacks":0,"blows":0}
	var health := {"rat":1 if old else Encounter.FORMS.rat.health,"bristleback":5 if old else Encounter.FORMS.bristleback.health}
	for m in marks:
		while practice<m:
			var full: int = OLD.rat.xp if old else Encounter.FORMS.rat.xp
			var g: int = rat.call("rat",practice)
			if g*2>=full:
				practice += g
				r.rats += 1
				r.blows += health.rat
			else:
				practice += bristle.call("bristleback",practice)
				r.bristlebacks += 1
				r.blows += health.bristleback
		out.append(r.duplicate())
	return out

# Everybody must be able to earn free passage at the toll on this side of it
# (0.48). A traveller who trains whichever skill is cheapest next and hunts
# whatever teaches them most, among creatures with ten or more dens short of
# the bridge. Real play is slower: this only shows that nothing stops them.
func to_the_fort():
	var need: int = Toll.GATES.chums_toll.ranks
	var map = preload("res://motion.gd").new().map
	var bar: Vector2 = map.gates.filter(func(g): return g.gate=="chums_toll")[0].at
	var dens := {}
	# A mixed den counts for each kind by its share. The hive is on this side.
	for den in map.dens:
		if den.at.x<bar.x or Ground.under(den.at):
			var parts: Array = Array(den.variant.split(",",false)).map(func(part): return [part.get_slice(":",0).strip_edges(),float(part.get_slice(":",1)) if ":" in part else 1.0])
			var whole: float = parts.reduce(func(sum,part): return sum+part[1],0.0)
			for part in parts:
				dens[part[0]] = dens.get(part[0],0.0)+part[1]/whole
	var prey := dens.keys().filter(func(id): return dens[id]>=10)
	var marks := [100,200,300,400,need,700]
	print("| Kills to this many ranks | "+" | ".join(marks.map(func(m): return str(m)))+" | mostly |")
	print("|---|"+"---|".repeat(marks.size()+1))
	for role in ["Fighter","Healer"]:
		var xp := {"Fitness":0}
		var ranks := 0
		var kills := 0
		var hunted := {}
		var out := []
		while out.size()<marks.size() and kills<20000:
			var skill := cheapest(role,xp)
			var most := 0
			var best := ""
			for id in prey:
				var gain := roundi(Encounter.FORMS[id].xp*Training.teaching(Training.standing(xp,0),Encounter.FORMS[id].lesson))
				if gain>most:
					most = gain
					best = id
			if most<1:
				break
			var before := Training.rank(xp.get(skill,0))
			xp[skill] = xp.get(skill,0)+most
			kills += 1
			hunted[best] = hunted.get(best,0)+1
			ranks += Training.rank(xp[skill])-before
			while out.size()<marks.size() and ranks>=marks[out.size()]:
				out.append(kills)
		var usual := hunted.keys()
		usual.sort_custom(func(a,b): return hunted[a]>hunted[b])
		print("| %s | %s | %s |" % [role," | ".join(marks.map(func(m): return str(out[marks.find(m)]) if marks.find(m)<out.size() else "never")),", ".join(usual.slice(0,3).map(func(id): return "%s %d" % [id,hunted[id]]))])
		check(out.size()>marks.find(need),"a %s can earn free passage at the toll (stopped at %d of %d ranks)" % [role,ranks,need])

func cheapest(role: String,xp: Dictionary) -> String:
	var least := ""
	for id in Training.COURSES:
		var course: Dictionary = Training.COURSES[id]
		if course.role not in ["",role]:
			continue
		for skill in course.skills:
			if not Training.eligible(role,skill,xp) or Training.remaining(skill,xp)==0:
				continue
			if least=="" or Training.rank(xp.get(skill,0))<Training.rank(xp.get(least,0)):
				least = skill
	return least
