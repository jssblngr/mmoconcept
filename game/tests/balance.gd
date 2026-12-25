# 0.48: are the paths balanced, does country open slowly, and does helping
# pay without beating hunting? Everything is measured in the real combat and
# server code (duel.gd, party.gd). Prints the tables for docs/economy.md.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/balance.gd
# Add "-- years" for the slower projection of a life of play. "-- alone" and
# "-- company" are the two halves, to run side by side.
extends SceneTree

const Duel = preload("res://tests/duel.gd")
const Party = preload("res://tests/party.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Care = preload("res://care.gd")
const Training = preload("res://training.gd")
const Map = preload("res://world/map.gd")
const Book = preload("res://wardrobe.gd")
const DT := 1.0/60

# Sensible ways to spend ranks, as weights.
const SPREADS := {
	"Fighter":{
		"even":{"Endurance":1,"Poise":1,"Footwork":1,"Dodge":1,"Aim":.5,"Force":1,"Vanguard":1,"Tidewalking":.7},
		"striker":{"Endurance":.6,"Poise":.3,"Footwork":1.4,"Dodge":.2,"Aim":1,"Force":2,"Vanguard":1},
		"guard":{"Endurance":2,"Poise":1.2,"Footwork":.8,"Dodge":1.6,"Force":.3,"Vanguard":1,"Tidewalking":.5},
	},
	"Healer":{
		"even":{"Kindling":1.5,"Endurance":1.0,"Mending":1.1,"Solace":.4,"Stewardship":.7,"Raising":.8,"Wellspring":.3},
		"wayfarer":{"Kindling":1.2,"Endurance":1.8,"Solace":1.6,"Mending":.2,"Tidewalking":1.8},
		"mender":{"Kindling":2,"Endurance":.6,"Mending":2,"Solace":.2,"Stewardship":1.4,"Wellspring":1},
	},
}
# The strongest builds a search found for standing alone, for the same
# experience as an even spread (docs/economy.md, 0.48).
const SHARPEST := {
	"Fighter":[
		[50000,{"Endurance":23,"Force":20,"Vanguard":20,"Poise":18,"Footwork":18,"Aim":9,"Dodge":8,"Fitness":7,"Tidewalking":7,"Renewal":5,"Fury":3}],
		[250000,{"Endurance":58,"Force":42,"Tidewalking":42,"Vanguard":41,"Footwork":40,"Dodge":28,"Poise":24,"Aim":16,"Renewal":8,"Fitness":7}],
	],
	"Healer":[
		[50000,{"Endurance":35,"Stewardship":24,"Solace":13,"Kindling":12,"Fitness":7,"Renewal":7,"Tidewalking":7,"Wellspring":2}],
		[250000,{"Endurance":65,"Tidewalking":54,"Stewardship":39,"Kindling":39,"Solace":32,"Wellspring":20,"Renewal":15,"Fitness":7}],
	],
}

var failures := 0
var party := Party.new()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	# An attentive Healer, who doesn't wait for a companion to be badly hurt.
	party.mend_below = .9
	if "years" in OS.get_cmdline_user_args():
		years()
	elif "alone" in OS.get_cmdline_user_args():
		alone()
	else:
		if "company" not in OS.get_cmdline_user_args():
			alone()
		country()
		company()
		wayfarers()
		blows()
		beyond()
		helping()
		nips()
		raising()
		afterwards()
		no_farming()
	print("Balance failures ",failures)
	quit(1 if failures else 0)

func alone():
	builds()
	growth()
	limits()
	landing()

# ------------------------------------------------------------ builds

static func spread(role: String,kind: String,total: int) -> Dictionary:
	var core: Dictionary = SPREADS[role][kind].duplicate()
	var ranks := {}
	if total>0:
		ranks.Fitness = mini(7,maxi(1,total/4))
	if total<150:
		core.erase("Tidewalking")
		core.erase("Wellspring")
	if total<30:
		core.erase("Vanguard")
		core.erase("Stewardship")
	if core.has("Raising") and total>=100:
		core.erase("Raising")
		ranks.Raising = 10
	var left := total
	for skill in ranks:
		left -= ranks[skill]
	var sum := 0.0
	for skill in core:
		sum += core[skill]
	for skill in core:
		ranks[skill] = maxi(0,roundi(left*core[skill]/sum))
	return ranks

static func price(ranks: Dictionary) -> int:
	var sum := 0
	for skill in ranks:
		sum += Training.threshold(ranks[skill])
	return sum

static func total_for(role: String,kind: String,xp: int) -> int:
	var total := 1
	while price(spread(role,kind,total+1))<=xp:
		total += 1
	return total

# How many blows a lone traveller lands before falling to a creature that
# never dies: heavy, quick and very heavy biters in turn (geometric mean).
const TRIALS := [[24.0,9.0,1.3],[14.0,6.0,1.0],[38.0,12.0,2.2]]
func stand(role: String,ranks: Dictionary,seeds:=6,lesson:=11.0) -> float:
	var product := 1.0
	for trial in TRIALS:
		var form: Dictionary = Encounter.FORMS.black_bristleback.duplicate()
		form.health = 1000000
		form.lesson = lesson
		form.damage = trial[0]
		form.guard_reduction = trial[1]
		form.bite_interval = trial[2]
		var dealt := 0.0
		for i in seeds:
			var e := Encounter.new(Duel.arena(),false)
			var p = e.player
			Training.apply(p,role,Duel.experience(ranks))
			p.health = p.vitality
			p.spirit = p.spirit_max
			p.balance = p.capacity
			e.rng.seed = i*7+3
			var s := Encounter.Creature.new(form,Vector2(0,2))
			e.add(s)
			e.spiders.append(s)
			for t in 60*600:
				e.step(e.motion.point.direction_to(s.point),true,DT)
				if p.health<=0:
					break
				if role=="Healer" and p.health<p.vitality:
					e.care.last_amount = 0
					e.care.raised = false
					e.care.mend_self(e,DT)
			dealt += form.health-s.health
		product *= dealt/seeds
	return pow(product,1.0/TRIALS.size())

func builds():
	print("| Alone, for the same experience | ranks | standing | strength against an even spread |")
	print("|---|---:|---:|---:|")
	for role in SPREADS:
		for sharp in SHARPEST[role]:
			var even := stand(role,spread(role,"even",total_for(role,"even",sharp[0])))
			for kind in SPREADS[role]:
				var total := total_for(role,kind,sharp[0])
				var ranks := spread(role,kind,total)
				var ratio := stand(role,ranks)/even
				print("| %s, %s, %s | %d | %.1f | %.2f |" % [role,kind,grouped(sharp[0]),total,Training.standing(Duel.experience(ranks),0),ratio])
				if kind!="mender":
					check(ratio>=.6,"%s %s stands up for itself (%.2f of an even spread)" % [role,kind,ratio])
			var best: float = stand(role,sharp[1])/even
			var count := 0
			for skill in sharp[1]:
				count += sharp[1][skill]
			check(absf(price(sharp[1])-sharp[0])<sharp[0]*.07,"the sharpest build costs what it says")
			print("| %s, sharpest found, %s | %d | %.1f | %.2f |" % [role,grouped(sharp[0]),count,Training.standing(Duel.experience(sharp[1]),0),best])
			# A mender alone is so little by now that anything looks like more.
			check(best<=(1.35 if role=="Fighter" else 1.75),"the sharpest %s is not far beyond a sensible one (%.2f)" % [role,best])
	print("")

static func grouped(n: int) -> String:
	return str(n) if n<1000 else "%d,%03d" % [n/1000,n%1000]

func growth():
	print("| Ranks, evenly spread | Fighter | Healer | Healer, wayfarer | (strength against a black bristleback; a fresh traveller against easy prey is one) |")
	print("|---:|---:|---:|---:|---|")
	# Against something of their own measure.
	var fresh := stand("Traveller",{},6,0.0)
	var seen := {}
	for total in [10,30,100,300,1000,3000]:
		var row := [stand("Fighter",spread("Fighter","even",total))/fresh,stand("Healer",spread("Healer","even",total))/fresh,stand("Healer",spread("Healer","wayfarer",total))/fresh]
		seen[total] = row
		print("| %s | %.1f | %.1f | %.1f | |" % [grouped(total),row[0],row[1],row[2]])
	check(seen[100][0]>=1.5 and seen[100][0]<=4,"a hundred ranks matter without making a giant (%.1f)" % seen[100][0])
	check(seen[1000][0]>=2*seen[300][0] and seen[3000][0]>=1.5*seen[1000][0],"and a thousand more always matter")
	check(seen[3000][0]<=40,"but nobody outgrows the world (%.1f)" % seen[3000][0])
	# Wayfarers are healers (creator, 0.48): never a Fighter's match at the
	# same rank, and further from it the longer both train.
	var last := 1.0
	for total in seen:
		var part: float = seen[total][2]/seen[total][0]
		check(part<=.75 and seen[total][1]<seen[total][0],"a wayfarer is no Fighter (%d ranks: %.2f of one)" % [total,part])
		# Their first lessons in Fitness still bring them a little nearer.
		check(part<=last+(.08 if total<100 else .03),"and falls further behind (%d ranks: %.2f)" % [total,part])
		last = part
	# Against what they'd really hunt alone: bristlebacks, then dusk stoats.
	for row in [[30,5.0],[100,7.0]]:
		var own: float = stand("Healer",spread("Healer","wayfarer",row[0]),6,row[1])/fresh
		check(own>=1.2,"a young Healer can look after themselves (%d ranks: %.1f)" % [row[0],own])
	# The creator, 25 December: after about 150 ranks they need friends.
	check(seen[300][2]<=.1*seen[300][0] and seen[1000][2]<=.05*seen[1000][0],"an old one is nothing alone (%.2f)" % (seen[1000][2]/seen[1000][0]))
	print("")

# Ranks ease off but never stop, and no build turns the heavy hilt's
# opening into every blow.
func limits():
	for skill in ["Endurance","Poise","Footwork","Dodge","Force","Spirit","Flow","Mending","Solace"]:
		var last := -INF
		for rank in [0,1,10,100,1000,3000]:
			var e := Encounter.new(Duel.arena(),false)
			Training.apply(e.player,"Healer" if skill in ["Spirit","Flow","Mending","Solace"] else "Fighter",Duel.experience({skill:rank}))
			var p = e.player
			var now: float = {"Endurance":p.vitality,"Poise":p.capacity,"Footwork":p.recovery,"Dodge":p.dodge,"Force":p.bonus_hit,"Spirit":p.spirit_max,"Flow":p.spirit_rate,"Mending":p.ally_rate,"Solace":p.self_speed}[skill]
			check(now>last,"%s is never finished (rank %d)" % [skill,rank])
			last = now
	for ranks in [{"Footwork":3000},{"Footwork":3000,"Tidewalking":3000,"Fitness":7,"Vanguard":3000},{"Footwork":3000,"Poise":3000}]:
		var e := Encounter.new(Duel.arena(),false)
		var p = e.player
		Training.apply(p,"Fighter",Duel.experience(ranks))
		var swing: float = p.swing_cost+6
		# Every swing costs more than returns before the next, so the hilt's
		# full-Balance blows run out after a few.
		var drain: float = swing-p.recovery*p.INTERVAL
		check(drain>0 and .05*p.capacity/drain<4,"the heavy hilt opens a fight, never carries it (%s)" % [ranks])

# ------------------------------------------------------------ country

func clears(roles: Array,total: int,foe: Array,seeds:=8) -> float:
	return party.many(roles.map(func(r): return [r,spread(r,"even",total)]),foe,seeds).clean

# Country opens with ranks and with company.
func country():
	print("| Den | alone at | everyone came home |")
	print("|---|---|---:|")
	const F := ["Fighter"]
	const FF := ["Fighter","Fighter"]
	const FFH := ["Fighter","Fighter","Healer"]
	for row in [
		["bristleback",1,F,20,true],["dusk_stoat",3,F,8,false],["dusk_stoat",3,F,100,true],
		["holt_hound",2,F,40,false],["holt_hound",2,F,200,true],["holt_hound",3,FF,6,false],["holt_hound",3,FF,60,true],
		["black_bristleback",2,FF,10,false],["black_bristleback",2,FF,100,true],
		["gloam_hound",2,F,200,false],["gloam_hound",2,F,700,true],["gloam_hound",2,FF,20,false],["gloam_hound",2,FFH,150,true],
		["lichen_mossback",1,F,200,false],["lichen_mossback",1,F,1000,true],["lichen_mossback",1,FF,50,false],["lichen_mossback",1,FFH,200,true],
		["elder_mossback",1,F,1000,false],["elder_mossback",1,FF,300,false],["elder_mossback",1,FFH,700,true],
	]:
		var rate := clears(row[2],row[3],[row[0],row[1]])
		var who := " and ".join(row[2].map(func(r): return r[0]))
		print("| %s × %d | %s, %d ranks each | %d%% |" % [row[0],row[1],who,row[3],roundi(rate*100)])
		check(rate>=.7 if row[4] else rate<=.4,"%s × %d against %s at %d ranks: %d%% came home" % [row[0],row[1],who,row[3],roundi(rate*100)])
	print("")

# At the edge of what a group can do, a Healer decides it and learns too.
func company():
	print("| Den, ranks each | two Fighters | two Fighters and a Healer | three Fighters | the Healer learns, of a Fighter's part |")
	print("|---|---:|---:|---:|---:|")
	var parts := []
	for row in [["black_bristleback",3,100],["gloam_hound",3,150],["gloam_hound",2,60]]:
		var foe := [row[0],row[1]]
		var pair := clears(["Fighter","Fighter"],row[2],foe)
		var with := party.many(["Fighter","Fighter","Healer"].map(func(r): return [r,spread(r,"even",row[2])]),foe,8)
		var three := clears(["Fighter","Fighter","Fighter"],row[2],foe)
		var part: float = with.learned[2]/maxf(1,(with.learned[0]+with.learned[1])/2)
		parts.append(part)
		print("| %s × %d, %d | %d%% | %d%% | %d%% | %d%% |" % [row[0],row[1],row[2],roundi(pair*100),roundi(with.clean*100),roundi(three*100),roundi(part*100)])
		check(with.clean>=pair and with.clean>=.6,"a Healer brings the group home from %s (%d%%, %d%% without)" % [row[0],roundi(with.clean*100),roundi(pair*100)])
	var mean: float = parts.reduce(func(a,b): return a+b)/parts.size()
	check(mean>=.5,"and learns a fair part of what the Fighters do (%.2f)" % mean)
	print("")

# Farther country is hard to strike without Aim and Force (0.48): Fighters
# hardly notice, wayfarers do more and more.
func landing():
	print("| Swings that land | Fighter | Healer, wayfarer, alone | while a Fighter keeps it busy |")
	print("|---|---:|---:|---:|")
	var last := 1.0
	for row in [["bristleback",20],["holt_hound",100],["gloam_hound",150],["lichen_mossback",300],["elder_mossback",700]]:
		var hits := []
		var beside := 0.0
		for role in ["Fighter","Healer"]:
			var e := Encounter.new(Duel.arena(),false)
			Training.apply(e.player,role,Duel.experience(spread(role,"even" if role=="Fighter" else "wayfarer",row[1])))
			var foe := Encounter.Creature.new(Encounter.FORMS[row[0]],Vector2(0,2))
			hits.append(1-e.miss_chance(foe))
			foe.held = 0
			beside = 1-e.miss_chance(foe)
		print("| %s, %d ranks | %d%% | %d%% | %d%% |" % [row[0].replace("_"," "),row[1],roundi(hits[0]*100),roundi(hits[1]*100),roundi(beside*100)])
		# But for the four the creator chose to raise (0.56, docs/decisions.md):
		# those stay hard to hit for years, though not hopeless.
		check(hits[0]>=(.6 if row[0]=="elder_mossback" else .9),"a Fighter's training reaches a %s (%.2f)" % [row[0],hits[0]])
		check(hits[1]<last and hits[1]>0,"a wayfarer alone finds each harder (%s: %.2f)" % [row[0],hits[1]])
		check(beside>=.15 and beside>=hits[1],"and is of some use beside a Fighter (%s: %.2f)" % [row[0],beside])
		last = hits[1]
	var e := Encounter.new(Duel.arena(),false)
	Training.apply(e.player,"Traveller",{})
	check(e.miss_chance(Encounter.Creature.new(Encounter.FORMS.bristleback,Vector2(0,2)))==e.player.miss,"nothing near home is harder to hit")
	print("")
	easy()
	turning()

# The other way round: easy creatures go down with fewer blows of a trained
# Fighter's sword. Not a beginner's, not a Healer's, and nothing dangerous.
func easy():
	print("| Blows that land until it falls | 0 ranks | 20 | 40 | 60 | 150 |")
	print("|---|---:|---:|---:|---:|---:|")
	for id in ["mill_rat","shingle_crab","reed_stoat","bristleback","dusk_stoat","holt_hound"]:
		var row := [0,20,40,60,150].map(func(n): return until_down(id,n))
		print("| %s | %s |" % [id.replace("_"," ")," | ".join(row.map(func(b): return "%.1f" % b))])
		if id=="mill_rat":
			check(row[0]==2.0,"a rat takes a beginner two blows (%.2f)" % row[0])
			check(row[1]<row[0] and row[2]<row[1] and row[3]<row[2] and row[2]<=1.55,"and fewer with every lesson (%s)" % [row])
	print("")
	for id in Encounter.FORMS:
		var lesson: float = Encounter.FORMS[id].lesson
		check(Training.sure(armed("Fighter","even",0).player.hand,lesson)==0,"no beginner has it (%s)" % id)
		for kind in SPREADS.Healer:
			check(Training.sure(armed("Healer",kind,1000).player.hand,lesson)==0,"nor any Healer (%s)" % id)
		check(lesson<6 or Training.sure(armed("Fighter","striker",3000).player.hand,lesson)==0,"nor anybody against something dangerous (%s)" % id)

# Healers alone: as good as ever against what they began with, however
# long they heal, and helpless against more, unless a Fighter keeps it busy.
func turning():
	for kind in SPREADS.Healer:
		for total in [10,40,70,100,150,300,3000]:
			var e = armed("Healer",kind,total)
			for id in ["rat","mill_rat","reed_stoat","bristleback"]:
				var foe := Encounter.Creature.new(Encounter.FORMS[id],Vector2(0,1))
				check(e.miss_chance(foe)<=armed("Healer",kind,0).miss_chance(foe)+1e-6,"%s of %d ranks strikes a %s as surely as on the first day" % [kind,total,id])
			check(e.player.hand>=Training.hand("Healer")-1e-6,"and their hand never sinks below that")
			check(not Training.able(e.player.hand),"nor does it keep anything busy for others")
	for kind in SPREADS.Fighter:
		for total in [0,1,100,3000]:
			var ranks := spread("Fighter",kind,total) if total else {}
			check(Training.turned(ranks)==0 and Training.able(armed("Fighter",kind,total).player.hand),"a Fighter has turned from nothing (%s, %d)" % [kind,total])
	# Nothing that a Fighter can learn ever costs them any of their hand.
	check("Mending" in Training.HEALING and "Force" in Training.FIGHTING and "Endurance" not in Training.HEALING+Training.FIGHTING,"whose lesson is whose")
	for start in [{},{"Fitness":7},{"Fitness":7,"Force":5},{"Fitness":7,"Aim":20,"Force":30,"Dodge":10},{"Fitness":7,"Endurance":90,"Moonlight":8}]:
		for id in Training.COURSES:
			for skill in Training.COURSES[id].skills:
				if Training.COURSES[id].role=="Healer" or skill in Training.HEALING:
					continue
				var last := 0.0
				for more in [0,1,10,50,100,150,400]:
					var ranks: Dictionary = start.duplicate()
					ranks[skill] = ranks.get(skill,0)+more
					var e := Encounter.new(Duel.arena(),false)
					Training.apply(e.player,"Fighter",Duel.experience(ranks))
					check(e.player.hand>=last-1e-6,"a Fighter's hand never sinks with %s (%d on top of %s)" % [skill,more,start])
					last = e.player.hand
	check(Training.turned({"Fitness":7,"Kindling":70,"Mending":80,"Aim":50,"Force":50,"Footwork":50})==0,"nor has somebody half and half")
	var scout := Encounter.Creature.new(Encounter.FORMS.redjaw_scout,Vector2(0,1))
	var land := [40,100,150,300].map(func(n): return 1-armed("Healer","mender",n).miss_chance(scout))
	check(land[0]>=.55 and land[1]>=.25 and land[1]<=.55 and land[2]<=.2 and land[3]<=land[2],"a scout is too much for them after about 150 ranks %s" % [land])
	# What glances off still turns it on them.
	var weak = armed("Healer","mender",150)
	weak.rng.seed = 3
	for i in 12:
		weak.engaged = scout
		weak.player.cooldown = 0.0
		weak.player.balance = weak.player.capacity
		weak.player.exhausted = false
		scout.quarry = ""
		scout.health = 99
		weak.motion.point = scout.point+Vector2(.8,0)
		weak.strike("Wren",10+i)
		check(scout.quarry=="Wren" or weak.events.back()=="Your swing misses.","a glancing blow draws it (%s)" % weak.events.back())
	check(scout.health>=99-3,"and does no harm (%d)" % scout.health)
	scout.contributors.clear()
	var friend = armed("Fighter","even",150)
	friend.engaged = scout
	friend.strike("Moss",1000)
	var healer = armed("Healer","mender",150)
	check(1-healer.miss_chance(scout,true,1010)>=.7 and 1-healer.miss_chance(scout,true,1000+Encounter.BUSY+1)<=.2,"but not while a Fighter keeps it busy")

func armed(role: String,kind: String,total: int):
	var e := Encounter.new(Duel.arena(),false)
	Training.apply(e.player,role,Duel.experience(spread(role,kind,total)) if total else {})
	return e

func until_down(id: String,total: int) -> float:
	var e = armed("Fighter","even",total)
	e.rng.seed = 7
	var landed := 0
	for i in 400:
		var foe = Encounter.Creature.new(Encounter.FORMS[id],Vector2(0,1))
		while foe.health>0:
			var before: int = foe.health
			e.engaged = foe
			e.player.cooldown = 0.0
			e.player.balance = e.player.capacity
			e.player.exhausted = false
			e.strike()
			landed += int(foe.health<before)
	return landed/400.0

# What a wayfarer is for in a group: raising and mending, not striking.
func wayfarers():
	var foe := ["gloam_hound",3]
	var pair := [["Fighter",spread("Fighter","even",150)],["Fighter",spread("Fighter","even",150)]]
	var plain := spread("Healer","wayfarer",150)
	var raiser := plain.duplicate()
	raiser.Raising = 10
	var pairs: float = party.many(pair,foe,16).clean
	var third: float = party.many(pair+[pair[0]],foe,16).clean
	var mending: float = party.many(pair+[["Healer",plain]],foe,16).clean
	var raising: float = party.many(pair+[["Healer",raiser]],foe,16).clean
	party.healers_strike = true
	var striking: float = party.many(pair+[["Healer",plain]],foe,16).clean
	party.healers_strike = false
	print("| Three gloam hounds, 150 ranks each: two Fighters and | everyone came home |")
	print("|---|---:|")
	for row in [["nobody",pairs],["a wayfarer who only strikes",striking],["a wayfarer who mends",mending],["a wayfarer who mends and has learned Raising",raising],["a third Fighter",third]]:
		print("| %s | %d%% |" % [row[0],roundi(row[1]*100)])
	check(striking<=third-.15,"a wayfarer's blows are no Fighter's (%.2f, %.2f)" % [striking,third])
	check(raising>=pairs+.35 and raising>striking,"raising is worth more than striking (%.2f, %.2f)" % [raising,striking])
	print("")

# ------------------------------------------------------------ credit

const HERE := Vector2(2160,3890)

# A world with one creature at arm's length of everyone named.
func yard(id: String,people: Dictionary) -> Dictionary:
	var motion := Motion.new()
	motion.index_map()
	var kind := ""
	for k in Encounter.KINDS:
		for f in Encounter.KINDS[k].forms:
			if f.id==id:
				kind = k
	motion.map.dens = [{"tile":motion.map.key_at(HERE),"name":"Trial","creature":kind,"count":1,"variant":id,"at":HERE}]
	var w := World.new(motion,"user://balance")
	var s = w.habitat.actors[0]
	for who in people:
		w.join(who,w.people.size()+2)
		var g = w.people[who]
		g.book.file = ""
		g.book.profession = people[who][0]
		g.book.stone = people[who][0]=="Healer"
		for skill in people[who][1]:
			g.book.lessons[skill] = Training.threshold(people[who][1][skill])
			g.book.practice += g.book.lessons[skill]
		g.book.apply_training()
		g.fight.player.health = g.fight.player.vitality
		g.fight.motion.point = s.point+Vector2(1.2,0)
		g.fight.events.clear()
		g.set_meta("initial",g.book.practice)
	return {"w":w,"s":s}

# This many of its hits, landed by hand; the world tallies and awards.
func land(at: Dictionary,who: String,count: int):
	var w = at.w
	var s = at.s
	var g = w.people[who]
	for i in count:
		if s.health<=0:
			return
		s.contributors[who] = w.tick
		var stood: int = s.health
		s.health -= 1
		w.tally(s,g,stood-s.health)
		if s.health==0:
			w.award(s,g)

func learned(at: Dictionary,who: String) -> int:
	var book = at.w.people[who].book
	return book.practice-at.w.people[who].get_meta("initial")

const VETERAN := {"Fitness":7,"Endurance":60,"Force":60,"Vanguard":60,"Footwork":60,"Poise":60,"Dodge":60}
const FRIEND := {"Fitness":7,"Endurance":6,"Force":6,"Vanguard":6}
const NOVICE := {"Fitness":5}

# A veteran's blows teach nobody; a friend a little ahead costs nothing.
func blows():
	var full := 0
	var at := yard("bristleback",{"Kit":["Fighter",NOVICE]})
	full = at.w.people.Kit.book.gain_for(at.s.definition)
	land(at,"Kit",at.s.health)
	check(learned(at,"Kit")==full and full>=at.s.definition.xp,"alone, a novice learns it all (%d)" % full)
	at = yard("bristleback",{"Kit":["Fighter",NOVICE],"Mara":["Fighter",FRIEND]})
	land(at,"Mara",3)
	land(at,"Kit",at.s.health)
	check(learned(at,"Kit")==full,"a friend a little ahead takes nothing away")
	at = yard("bristleback",{"Kit":["Fighter",NOVICE],"Orla":["Fighter",VETERAN]})
	land(at,"Kit",1)
	land(at,"Orla",at.s.health)
	var tagged := learned(at,"Kit")
	check(tagged<=ceili(full*.25),"one blow beside a veteran teaches one blow's worth (%d of %d)" % [tagged,full])
	check(Training.HELPING.wasted in at.w.people.Orla.fight.events,"and the veteran is told so")
	check(not RegEx.create_from_string("[0-9]").search(Training.HELPING.wasted+Training.HELPING.learned),"in words")
	# A veteran alone in easy country hears nothing of the kind.
	at = yard("bristleback",{"Orla":["Fighter",VETERAN]})
	land(at,"Orla",at.s.health)
	check(Training.HELPING.wasted not in at.w.people.Orla.fight.events,"nobody to teach, nothing said")
	# The mill rats judge by ranks; the same holds.
	at = yard("mill_rat",{"Kit":["Fighter",NOVICE],"Orla":["Fighter",VETERAN]})
	land(at,"Orla",at.s.health-1)
	land(at,"Kit",1)
	check(learned(at,"Kit")<=ceili(at.s.definition.xp*.55),"nor do veterans clear the mill for newcomers (%d)" % learned(at,"Kit"))

# Creatures far above someone teach them only for blows of their own.
func beyond():
	const KEEN := {"Fitness":7,"Endurance":75,"Force":75,"Vanguard":75,"Footwork":75,"Poise":75,"Dodge":75}
	var at := yard("lichen_mossback",{"Kit":["Fighter",NOVICE],"Mara":["Fighter",KEEN]})
	check(at.w.people.Mara.book.gain_for(at.s.definition)>0,"a lichen mossback still teaches the strong friend")
	land(at,"Kit",1)
	land(at,"Mara",at.s.health)
	check(learned(at,"Kit")<=at.s.definition.xp*.1,"a single blow beside them teaches a newcomer almost nothing (%d)" % learned(at,"Kit"))
	at = yard("lichen_mossback",{"Kit":["Fighter",NOVICE],"Ash":["Fighter",NOVICE]})
	var half: int = at.s.health/2
	land(at,"Kit",half)
	land(at,"Ash",at.s.health)
	check(learned(at,"Kit")>=at.s.definition.xp,"two newcomers who bring one down themselves learn it all (%d)" % learned(at,"Kit"))

# Helping in easier country.
func helping():
	var own := 0
	for case in ["guard","mend","token","idle","far","unshared","veterans"]:
		var kit: Dictionary = VETERAN if case=="veterans" else NOVICE
		var at := yard("bristleback",{"Kit":["Fighter",kit],"Orla":["Healer",VETERAN]})
		var w = at.w
		var s = at.s
		var orla = w.people.Orla
		var full: int = w.people.Kit.book.gain_for(s.definition)
		if case!="unshared":
			w.sharing.links["Kit"] = {"Orla":{"mature":0.0,"carry":0.0}}
		match case:
			"guard","far","unshared","veterans":
				s.drew["Orla"] = w.tick
			"mend":
				orla.mended["Kit"] = [w.tick,12.0]
			"token":
				orla.mended["Kit"] = [w.tick,2.0]
		if case=="far":
			orla.fight.motion.point = s.point+Vector2(40,0)
		check(orla.book.gain_for(s.definition)==0,"the veteran has outgrown it")
		land(at,"Kit",s.health)
		var got := learned(at,"Orla")
		if case in ["guard","mend"]:
			own = roundi(full*(.1+Training.HELPING.part))
			check(absi(got-own)<=1 and Training.HELPING.learned in orla.fight.events,"a veteran learns by helping: %s (%d of %d)" % [case,got,full])
			check(learned(at,"Kit")>=floori(full*.9),"the one they help loses only the share they chose to give")
		else:
			check(got==0 and Training.HELPING.learned not in orla.fight.events,"nothing for it: %s (%d)" % [case,got])
	# Five newcomers at once still teach a veteran less than hunting does.
	var hunting: float = Encounter.FORMS.lichen_mossback.xp
	check(own*2<hunting*.5,"helping is small beside hunting (%d for a bristleback, %d for a lichen mossback)" % [own,hunting])

# Lay someone out as this creature's doing, and raise them by hand.
func lay(at: Dictionary,who: String,blow: float):
	var p = at.w.people[who].fight.player
	p.health = 0
	p.blow = blow
	p.lain = 0
	p.hands.clear()
	at.s.felled[who] = blow
	at.w.people[who].last_health = 0.0

func lift(at: Dictionary,healers: Array,who: String) -> bool:
	var w = at.w
	var down = w.people[who]
	for g in healers:
		g.fight.player.spirit = g.fight.player.spirit_max
		g.fight.motion.point = down.fight.motion.point+Vector2(-.82,0)
	for i in 60:
		for g in healers:
			g.direction = Vector2.RIGHT
			g.active = true
			w.offer(g)
		if down.fight.player.health>0:
			for g in healers:
				g.fight.care.release()
			w.up_again(down)
			return true
	return false

# Raising after a fight teaches what the creature would have, more for a
# harder blow, and never twice (0.48).
func raising():
	var kit := {"Fitness":5,"Mending":3,"Raising":6}
	var full := 0
	for case in ["light","deep","lain","mended","twice","two down","alive","never fell","departed","veteran"]:
		var at := yard("bristleback",{"Kit":["Fighter",NOVICE],"Ash":["Fighter",NOVICE],"Orla":["Healer",VETERAN if case=="veteran" else kit]})
		var w = at.w
		var s = at.s
		var orla = w.people.Orla
		if case=="veteran":
			orla.book.lessons = {"Fitness":Training.threshold(7),"Endurance":Training.threshold(150),"Poise":0,"Kindling":Training.threshold(300),"Mending":Training.threshold(300),"Stewardship":Training.threshold(300),"Raising":Training.threshold(6)}
			orla.book.apply_training()
		full = orla.book.gain_for(s.definition)
		var deep: float = Training.RAISING.learn_whole
		if case=="mended":
			s.contributors["Orla"] = w.tick
		lay(at,"Kit",deep if case in ["deep","alive","twice","never fell","veteran","departed"] else Training.RAISING.light)
		if case=="two down":
			lay(at,"Ash",deep)
		if case=="alive":
			check(lift(at,[orla],"Kit") and learned(at,"Orla")==0,"a raise pays nothing while the creature stands")
		if case=="never fell":
			for i in 5:
				check(lift(at,[orla],"Kit"),"raised again")
				lay(at,"Kit",deep)
			check(learned(at,"Orla")==0,"falling again and again to a creature nobody fells teaches nothing")
			s.forget_fight()
			check(lift(at,[orla],"Kit") and learned(at,"Orla")==0,"nor once it has gone home")
			continue
		land(at,"Ash",s.health)
		var before := learned(at,"Orla")
		if case=="departed":
			w.action(w.people.Kit,1,"return","","")
			check(w.people.Kit.fall.is_empty(),"home by the font, there is nothing left to raise")
			continue
		if case=="lain":
			w.people.Kit.fight.player.lain = 240
		if case!="alive":
			check(lift(at,[orla],"Kit"),"raised (%s)" % case)
		if case=="twice":
			lay(at,"Kit",deep)
			lift(at,[orla],"Kit")
		if case=="two down":
			w.people.Kit.fight.motion.point += Vector2(0,6)
			check(lift(at,[orla],"Ash"),"and the second")
		var got := learned(at,"Orla")
		match case:
			"light","lain":
				check(absi(got-roundi(full*Training.RAISING.learn_light))<=1 and Training.RAISING.learned in orla.fight.events,"a light fall teaches part of it, however long they lay (%s: %d of %d)" % [case,got,full])
			"veteran":
				check(full==0 and got==0,"what I have outgrown teaches nothing by falls either")
			"mended":
				check(before==full and got==full,"mending and raising pay one lesson between them (%d of %d)" % [got,full])
			_:
				check(absi(got-full)<=1,"never more than one lesson of a creature (%s: %d of %d)" % [case,got,full])

	# Far above them, a trained hand learns from the fall it reached; newcomers
	# who only reach it together learn next to nothing.
	for case in ["trained","newcomers","untaught"]:
		var hand: Dictionary = {"Fitness":3,"Mending":3,"Raising":6} if case!="newcomers" else {"Fitness":1}
		var at := yard("gloam_hound",{"Kit":["Fighter",FRIEND],"Ash":["Fighter",VETERAN if case=="untaught" else FRIEND],"Orla":["Healer",hand],"Reed":["Healer",hand],"Wren":["Healer",hand]})
		var orla = at.w.people.Orla
		var part: float = orla.book.grasp_of(at.s.definition)
		var whole: int = orla.book.gain_for(at.s.definition)
		lay(at,"Kit",28.0)
		if case=="untaught":
			at.w.people.Ash.book.lessons["Force"] = Training.threshold(4000)
		land(at,"Ash",at.s.health)
		check(part<.2,"far above them (%.2f)" % part)
		check(lift(at,["Orla","Reed","Wren"].slice(0,3 if case=="newcomers" else 1).map(func(n): return at.w.people[n]),"Kit"),"raised (%s)" % case)
		var got := learned(at,"Orla")
		match case:
			"trained":
				check(absi(got-roundi(whole*Care.raise_worth(28)))<=1,"a trained raise is their own work (%d of %d)" % [got,whole])
			"newcomers":
				check(got<=whole*.2,"newcomers cannot rise on a strong friend's falls (%d of %d)" % [got,whole])
			"untaught":
				check(got==0,"nor can anyone when a veteran did the killing (%d)" % got)

# A wound of this creature on someone, as its bite leaves it, and what a
# Healer's hand gives back.
func wound(at: Dictionary,who: String,hurt:=30.0):
	var p = at.w.people[who].fight.player
	p.health = maxf(1,p.health-hurt)
	at.s.bites[who] = {"tick":at.w.tick,"aid":{}}

func mend(at: Dictionary,healer: String,who: String,hp: float):
	var p = at.w.people[who].fight.player
	hp = minf(hp,p.vitality-p.health)
	p.health += hp
	at.w.credit_aid(at.w.people[healer],at.w.people[who],hp)

# Mending once the fight is over teaches a part of the creature's lesson, and
# nobody can make more of it than that.
func afterwards():
	var kit := {"Fitness":5,"Mending":3,"Raising":6}
	var m: Dictionary = Training.MENDING
	check(m.after>0 and m.after<1,"less than mending in the fight, or friends would be left hurt")
	var row := {}
	for case in ["after","in the fight","both","again","bit by bit","a scratch","late","two hurt","then raised","raised, then mended","two hands","a token hand","never fell","gone home","departed","left","outgrown","untaught"]:
		var at := yard("bristleback",{"Kit":["Fighter",NOVICE],"Ash":["Fighter",VETERAN if case=="untaught" else NOVICE],"Orla":["Healer",VETERAN if case=="outgrown" else kit],"Reed":["Healer",kit]})
		var w = at.w
		var s = at.s
		var orla = w.people.Orla
		var full: int = orla.book.gain_for(s.definition)
		var part := roundi(full*m.after)
		# Up and about, as anything that bites is, which may move it.
		w.habitat.waken([s.point])
		s.alert = true
		for who in w.people:
			w.people[who].fight.motion.point = s.point+Vector2(1.2,0)
		wound(at,"Kit")
		if case=="two hurt":
			wound(at,"Ash")
		if case in ["in the fight","both"]:
			mend(at,"Orla","Kit",8)
			if case=="both":
				wound(at,"Kit")
		if case=="never fell":
			for i in 30:
				wound(at,"Kit",10)
				mend(at,"Orla","Kit",10)
			check(learned(at,"Orla")==0 and w.people.Kit.sores.is_empty(),"a creature that still stands pays nobody")
			continue
		if case=="gone home":
			s.forget_fight()
			mend(at,"Orla","Kit",8)
			check(learned(at,"Orla")==0,"nor one that went home")
			continue
		if case=="then raised":
			lay(at,"Ash",Training.RAISING.light)
		if case=="raised, then mended":
			lay(at,"Ash",Training.RAISING.learn_whole)
		w.people.Ash.fight.motion.point += Vector2(0,6)
		land(at,"Ash" if case=="untaught" else "Kit",s.health)
		match case:
			"late":
				w.tick += roundi(m.within*60)+1
			"departed":
				w.people.Kit.fight.player.health = 0
				w.action(w.people.Kit,1,"return","","")
				check(w.people.Kit.sores.is_empty(),"the font leaves no wound to learn from")
				continue
			"left":
				w.leave("Kit")
				w.join("Kit",9)
				w.people.Kit.book.file = ""
				w.people.Kit.fight.player.health = 40
			"raised, then mended":
				check(lift(at,[orla],"Ash"),"raised first")
		match case:
			"bit by bit":
				for i in 16:
					mend(at,"Orla","Kit",.5)
			"a scratch":
				mend(at,"Orla","Kit",7.5)
			"two hands":
				mend(at,"Orla","Kit",4)
				mend(at,"Reed","Kit",4)
			"a token hand":
				mend(at,"Reed","Kit",2)
				mend(at,"Orla","Kit",6)
			_:
				mend(at,"Orla","Kit",8)
		if case=="again":
			# Hurt and mended for the rest of the minute, by anything at all.
			for i in 40:
				w.people.Kit.fight.player.health -= 20
				mend(at,"Orla","Kit",20)
		if case=="two hurt":
			mend(at,"Orla","Ash",8)
		if case=="then raised":
			check(lift(at,[orla],"Ash"),"raised afterwards")
		var got := learned(at,"Orla")
		row[case] = float(got)/maxi(1,full)
		match case:
			"in the fight","both":
				check(got==full,"mending in the fight teaches the whole of it, once (%s: %d of %d)" % [case,got,full])
			"a scratch","late","left":
				check(got==0,"nothing for it (%s: %d of %d)" % [case,got,full])
			"outgrown":
				check(full==0 and got==0,"nor from what I have outgrown")
			"untaught":
				check(got<=roundi(part*.8),"a veteran's part of the killing teaches nobody (%d of %d)" % [got,full])
			"raised, then mended":
				check(got==full,"a raise and a wound pay one lesson between them (%d of %d)" % [got,full])
			"two hands":
				check(got==part and learned(at,"Reed")==part,"two who close it between them both learn (%d of %d)" % [got,full])
			"a token hand":
				check(got==part and learned(at,"Reed")==0,"a token hand teaches nothing (%d of %d)" % [got,full])
			_:
				check(absi(got-part)<=1 and m.learned in orla.fight.events,"a part of one lesson, however it is done (%s: %d of %d)" % [case,got,full])
	print("Mending after the fight, of a creature's lesson: ",", ".join(row.keys().map(func(k): return "%s %d%%" % [k,roundi(100*row[k])])))
	# From a creature far above them only as far as they can take it in.
	var at := yard("lichen_mossback",{"Kit":["Fighter",FRIEND],"Orla":["Healer",{"Fitness":3,"Mending":3}]})
	var whole: int = at.w.people.Orla.book.gain_for(at.s.definition)
	wound(at,"Kit")
	land(at,"Kit",at.s.health)
	mend(at,"Orla","Kit",8)
	check(learned(at,"Orla")<=ceili(whole*at.w.people.Orla.book.grasp_of(at.s.definition)*m.after)+1,"nor can strong friends carry a new Healer (%d of %d)" % [learned(at,"Orla"),whole])
	# Fighters who never meet a Healer don't gather old wounds for ever.
	at = yard("bristleback",{"Kit":["Fighter",NOVICE]})
	for i in 40:
		at.w.people.Kit.sores.append({"kind":at.s.definition,"taught":1.0,"had":{},"aid":{},"tick":-100000})
	wound(at,"Kit")
	land(at,"Kit",at.s.health)
	check(at.w.people.Kit.sores.size()==1,"old wounds are forgotten (%d)" % at.w.people.Kit.sores.size())

# The endless loop: a Fighter who stands and is bitten for five minutes while
# a Healer mends. Nothing for either until it falls, then one lesson each.
func no_farming():
	var at := yard("bristleback",{"Kit":["Fighter",VETERAN],"Orla":["Healer",{"Fitness":5,"Mending":3,"Kindling":5}]})
	var w = at.w
	var s = at.s
	var kit = w.people.Kit
	var orla = w.people.Orla
	kit.fight.motion.point = HERE
	var restored := 0.0
	var wounds := 0
	for i in 5*60*60:
		s.point = HERE+Vector2(1.0,0)
		s.alert = true
		s.quarry = "Kit"
		s.health = s.definition.health
		orla.fight.motion.point = HERE+Vector2(-.82,0)
		orla.fight.player.spirit = orla.fight.player.spirit_max
		orla.fight.player.health = orla.fight.player.vitality
		kit.fight.motion.point = HERE
		w.steer(kit,kit.sequence+1,Vector2.ZERO,false)
		w.steer(orla,orla.sequence+1,Vector2.RIGHT,true)
		w.step()
		restored += orla.fight.care.last_amount
		if s.contributors.get("Orla",-1)==w.tick:
			wounds += 1
	check(restored>300 and wounds>=10,"a long loop of wounds was mended (%d Health, %d wounds)" % [restored,wounds])
	check(learned(at,"Orla")==0 and learned(at,"Kit")==0,"and taught nobody anything")
	w.join("Ash",9)
	var ash = w.people.Ash
	ash.book.file = ""
	ash.set_meta("initial",ash.book.practice)
	ash.fight.motion.point = s.point
	s.contributors["Orla"] = w.tick
	var one: int = orla.book.gain_for(s.definition)
	land(at,"Ash",s.health)
	check(learned(at,"Orla")<=one and learned(at,"Orla")>0,"when it falls there is one lesson of it, not %d (%d of %d)" % [wounds,learned(at,"Orla"),one])

# Several small bites make a wound a Healer can earn by closing.
func nips():
	var at := yard("reed_stoat",{"Kit":["Fighter",NOVICE],"Ena":["Healer",NOVICE]})
	var w = at.w
	var s = at.s
	var kit = w.people.Kit
	# Up and about, as anything that bites is.
	w.habitat.waken([s.point])
	s.alert = true
	var bites := 0
	while not s.bites.has("Kit") and bites<30:
		s.quarry = "Kit"
		s.cooldown = 0
		s.point = kit.fight.motion.point+Vector2(.5,0)
		kit.fight.retaliate("Kit",w.tick,[s] as Array[Encounter.Creature])
		bites += 1
	check(s.bites.has("Kit") and bites>=2,"small bites add up to a wound (%d)" % bites)
	w.credit_aid(w.people.Ena,kit,8.0)
	check(s.contributors.has("Ena"),"and mending it earns the Healer their part")

# ------------------------------------------------------------ years

# A rough life of play: at each number of ranks, the best hunting each
# company can do (fights measured in the real server; walks between dens and
# rests worked out), then ranks against hours. Not a promise: people talk,
# explore and get lost. BUSY is the part of an hour spent hunting.
const BUSY := .45
const PACE := 5.0          # metres a second, about a walk with the path
const BETWEEN := 25.0      # seconds from one den to the next
const AT := [5,20,45,75,110,170,270,420,650,950,1350,1900]
const HOURS := [2,10,25,50,130,260,520,780,1300,2600]
const COMPANIES := {"F":["Fighter"],"H":["Healer"],"FH":["Fighter","Healer"],"FFH":["Fighter","Fighter","Healer"]}
const LIVES := {
	"Fighter, always alone":["F",{"F":1.0}],
	"Healer, always alone":["H",{"H":1.0}],
	"Fighter, a third alone, a third with a Healer, a third in three":["F",{"F":.35,"FH":.35,"FFH":.3}],
	"Healer, the same":["H",{"H":.35,"FH":.35,"FFH":.3}],
	"Fighter in a regular three":["F",{"F":.1,"FFH":.9}],
	"Healer in a regular three":["H",{"H":.1,"FFH":.9}],
}

func years():
	var dens := {}
	var map = Map.shared()
	for d in map.dens:
		if d.get("variant",""):
			# A mixed den ("field_hare: 5, jack_hare: 1") counts as its usual one.
			dens.get_or_add(d.variant.get_slice(",",0).get_slice(":",0).strip_edges(),[]).append([way_to(d.at,map.font_point()),d.count])
	var hourly := {}
	print("| Ranks | "+" | ".join(COMPANIES.keys())+" | (experience an hour while hunting, and where) |")
	print("|---:|"+"---:|".repeat(COMPANIES.size())+"---|")
	for total in AT:
		var cells := []
		for name in COMPANIES:
			# The den that teaches the company most, and what each path gets there.
			var best := {"all":0.0,"Fighter":0.0,"Healer":0.0,"where":"—"}
			for id in dens:
				var found := hunt(COMPANIES[name],total,id,dens[id])
				if found.get("all",0.0)>best.all:
					best = found
					best.where = id.replace("_"," ")
			for role in ["Fighter","Healer"]:
				hourly[[role,name,total]] = best.get(role,0.0)
			cells.append("%s %s" % ["/".join(["Fighter","Healer"].filter(func(r): return r in COMPANIES[name]).map(func(r): return grouped(int(best.get(r,0.0))))),best.where])
		print("| %s | %s | |" % [grouped(total)," | ".join(cells)])
	print("")
	print("| Ranks after this many hours of play | "+" | ".join(HOURS.map(func(h): return grouped(h)))+" |")
	print("|---|"+"---:|".repeat(HOURS.size()))
	var typical := []
	var healing := []
	for life in LIVES:
		var row := live(hourly,"Fighter" if LIVES[life][0]=="F" else "Healer",LIVES[life][1])
		if LIVES[life][1].size()==3 and LIVES[life][0]=="F":
			typical = row
		elif LIVES[life][1].size()==3:
			healing = row
		print("| %s | %s |" % [life," | ".join(row.map(func(r): return grouped(r)))])
	check(typical[0]<=120,"a first evening is a beginning (%d ranks)" % typical[0])
	check(typical[5]>=500 and typical[5]<=1500,"a year of five hours a week comes near the disciplines (%d)" % typical[5])
	for i in range(3,HOURS.size()):
		check(healing[i]>=typical[i]*.75 and healing[i]<=typical[i]*1.25,"the two paths keep pace (%d and %d after %d hours)" % [typical[i],healing[i],HOURS[i]])
	check(typical[8]>=typical[5]*1.25,"five years on they're still learning (%d)" % typical[8])

# Metres from the font to a den. The hive's floors lie far to the east on the
# map, but the way there is by its mouth in the North Farms (0.56).
const MOUTH := Vector2(1757,4946)
const FLOOR := Vector2(12486,3874)

func way_to(at: Vector2,font: Vector2) -> float:
	if at.x>12000:
		return font.distance_to(MOUTH)+FLOOR.distance_to(at)
	return font.distance_to(at)

func hunt(roles: Array,total: int,id: String,where: Array) -> Dictionary:
	where.sort()
	# A round goes to the eight nearest (0.56). Before, one more den at the far
	# end of the region made every hunt of its kind a longer walk.
	var middle: Array = where[mini(8,where.size())/2]
	var form: Dictionary = Encounter.FORMS[id]
	var members := roles.map(func(r): return [r,spread(r,"wayfarer" if roles==["Healer"] else "even",total)])
	var worth := 0.0
	for m in members:
		var book := Book.new()
		for skill in m[1]:
			book.lessons[skill] = Training.threshold(m[1][skill])
		worth += book.gain_for(form)
	if worth<=0 or form.damage<=0:
		return {}
	var r := party.many(members,[id,middle[1]],3)
	if r.clean<.6:
		return {}
	var e := Encounter.new(Duel.arena(),false)
	var lost := 0.0
	var heal := 0.0
	var flow := 0.0
	for m in members:
		Training.apply(e.player,m[0],Duel.experience(m[1]))
		lost += e.player.vitality*maxf(0,1-r.health)
		if m[0]=="Healer":
			heal += e.player.ally_rate if members.size()>1 else 3*e.player.self_speed
			flow += e.player.spirit_rate
	var rest := 0.0
	if heal>0:
		rest = lost/heal+lost*(e.player.ally_cost if members.size()>1 else 1.6)/flow
	else:
		# Alone and hurt: back to the font whenever half their Health is gone.
		rest = maxf(0,1-r.health)/.5*(2*middle[0]/PACE+20)
	var falls: float = (1-r.clean)*(2*middle[0]/PACE+60)
	var hour: float = 3600/(r.seconds+BETWEEN+rest+falls)
	# No faster than they come back, on a round of eight dens.
	hour = minf(hour,mini(8,where.size())*3600/float(form.respawn))
	var out := {"all":0.0}
	for i in roles.size():
		out.all += hour*r.learned[i]/roles.size()
		out[roles[i]] = out.get(roles[i],0.0)+hour*r.learned[i]/roles.count(roles[i])
	return out

func live(hourly: Dictionary,role: String,mix: Dictionary) -> Array:
	var total := 0.0
	var clock := 0.0
	var row := []
	for mark in HOURS:
		while clock<mark:
			var rate := 0.0
			for name in mix:
				rate += mix[name]*between(hourly,role,name,total)*BUSY
			# Three skills at first, then eight that never end and a few small ones.
			var skills := 3.0 if total<20 else 8.0
			var held := total/3 if total<20 else maxf(0,total-minf(total*.3,57))/8
			var step := minf(.25 if clock<10 else 1.0,mark-clock)
			total += rate*step/(40*(held+1))
			clock += step
		row.append(roundi(total))
	return row

func between(hourly: Dictionary,role: String,name: String,total: float) -> float:
	var low: int = AT[0]
	var high: int = AT[-1]
	for at in AT:
		if at<=total:
			low = at
		if at>=total:
			high = at
			break
	var a: float = hourly[[role,name,low]]
	var b: float = hourly[[role,name,high]]
	return a if high<=low else lerpf(a,b,clampf((total-low)/(high-low),0,1))
