# What it would mean to be born a Knott or a Halfling (docs/classes.md, part A).
# Real fights in the game's own combat and server code, with a people's gifts
# and shortfalls laid on top. Nothing in the game uses this or is changed by it.
#
#   cd game && XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) \
#     godot --headless -s ../tools/peoples.gd -- first
#
# first    a newcomer's body, and their first fights
# strength against a Human with the same ranks, from 0 to 3,000
# roles    the same for a guard, a striker and a healer
# company  two Human Fighters and one of each people as their Healer, or third Fighter
# evening  ranks after the first two hours
# Several words run one after the other. Add a people's name for that one only,
# to run them side by side. PEOPLES names another file than tools/peoples.json.
extends "res://tests/balance.gd"

# Born ranks. Above nothing is a gift, below it a shortfall. They change what a
# skill does, never what the next rank costs, how creatures judge you, or how
# sure your hand is far from home (Training.hand).
static var BORN := born()

static func born() -> Dictionary:
	var file := OS.get_environment("PEOPLES")
	if not file:
		file = ProjectSettings.globalize_path("res://").path_join("../tools/peoples.json")
	var out: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	out.erase("about")
	# Somebody born with nothing: the game as it is today.
	out["Nobody"] = {}
	return out

# More or less of something that never runs out, on both sides of nothing.
static func lean(step: float,limit: float,ranks: float) -> float:
	return limit*step*ranks/(limit+step*ranks)

static func more(step: float,limit: float,at: Dictionary,born: Dictionary,skill: String) -> float:
	return lean(step,limit,at.get(skill,0.0))-lean(step,limit,at.get(skill,0.0)-born.get(skill,0))

# Lay a birth on a traveller whose training has just been applied.
static func bear(p,xp: Dictionary,role: String,born: Dictionary):
	var e: Dictionary = Training.RANKS
	var at := Training.effective(Training.levels(xp))
	for skill in born:
		at[skill] = at.get(skill,0.0)+born[skill]
	p.vitality = 100+lean(e.Endurance.health,e.Endurance.health_limit,at.get("Endurance",0.0))+e.Fury.health*minf(at.get("Fury",0.0),Training.cap("Fury"))
	p.capacity = 100+lean(e.Poise.balance,e.Poise.balance_limit,at.get("Poise",0.0))
	var plain: float = Training.mellow(e.Footwork.balance_per_second,e.Footwork.balance_per_second_limit,at.get("Footwork",0.0)-born.get("Footwork",0.0))
	p.recovery += lean(e.Footwork.balance_per_second,e.Footwork.balance_per_second_limit,at.get("Footwork",0.0))-plain
	p.precision = maxf(0,at.get("Aim",0.0))
	p.miss = p.MISS_CHANCE/(1+e.Aim.accuracy*at.get("Aim",0.0))
	p.quick = lean(e.Aim.draw,e.Aim.draw_limit,at.get("Aim",0.0))
	p.dodge = lean(e.Dodge.evasion,e.Dodge.evasion_limit,at.get("Dodge",0.0))
	# Less than no Force: that part of the blows that land does nothing.
	var force := lean(e.Force.extra_damage,e.Force.extra_damage_limit,at.get("Force",0.0))
	p.bonus_hit = maxf(0,force)
	if force<0:
		p.miss = 1-(1-p.miss)*(1+force)
	p.regen = clampf(e.Renewal.health_per_second*at.get("Renewal",0.0),0,e.Renewal.health_per_second_limit)
	p.spirit_max = 100+lean(e.Spirit.spirit,e.Spirit.spirit_limit,at.get("Spirit",0.0))
	# On top of whatever the game gives, so that spirit.gd can try other rules.
	p.spirit_rate = maxf(.3,p.spirit_rate+more(e.Flow.spirit_per_second,e.Flow.spirit_per_second_limit,at,born,"Flow"))
	# Under the accepted Spirit rules a rank of Mending is worth more at first.
	var tried = (Training as GDScript).get("TRY")
	if "ally_rate" in p:
		# Since 0.63 the game has them.
		p.ally_rate += more(e.Mending.heal_others,e.Mending.heal_others_limit,at,born,"Mending")
		var now: Dictionary = (Training as GDScript).get("MENDING")
		p.ally_cost = maxf(now.cheapest,now.spends/p.ally_rate)
	elif tried is Dictionary and tried.has("heal"):
		p.ally_speed += more(.184,12.3,at,born,"Mending")/5.0
	else:
		p.ally_speed += more(e.Mending.heal_others,e.Mending.heal_others_limit,at,born,"Mending")
	p.self_speed = 1+lean(e.Solace.heal_self,e.Solace.heal_self_limit,at.get("Solace",0.0))
	p.health = p.vitality
	p.balance = p.capacity
	p.spirit = p.spirit_max

# The scripted party of tests/party.gd, each born to a people.
class Kin extends "res://tests/party.gd":
	var births := []
	var script_ref
	func bot(w,g,party: Array,foes: Array) -> bool:
		if not g.has_meta("born"):
			var i := party.find(g)
			g.set_meta("born",births[i] if i<births.size() else {})
			script_ref.bear(g.fight.player,g.book.lessons,g.book.profession,g.get_meta("born"))
			g.set_meta("stout",g.fight.player.vitality)
		assert(g.fight.player.vitality==g.get_meta("stout"),"training was applied again in the middle of a fight")
		return super.bot(w,g,party,foes)

var kin := Kin.new()
var only := ""

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	kin.script_ref = get_script()
	kin.mend_below = .9
	party = kin
	for word in OS.get_cmdline_user_args():
		if word in BORN:
			only = word
	for word in OS.get_cmdline_user_args():
		if word in ["first","strength","roles","company","evening"]:
			call(word)
			print("")
	quit(1 if failures else 0)

func peoples() -> Array:
	return [only] if only else BORN.keys()

# A traveller of a people, with these ranks, on open ground.
func somebody(who: String,role: String,ranks: Dictionary) -> Encounter:
	var e := Encounter.new(Duel.arena(),false)
	var xp := Duel.experience(ranks)
	Training.apply(e.player,role,xp)
	bear(e.player,xp,role,BORN.get(who,{}))
	return e

# Duel.fight, for somebody born.
func meet(who: String,role: String,ranks: Dictionary,id: String,count: int,seed: int) -> Dictionary:
	var e := somebody(who,role,ranks)
	var form: Dictionary = Encounter.FORMS[id]
	var p = e.player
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
	while t<120 and p.health>0:
		var target = null
		for s in e.actors:
			if s.health>0 and (target==null or s.point.distance_squared_to(e.motion.point)<target.point.distance_squared_to(e.motion.point)):
				target = s
		if target==null:
			break
		e.step(e.motion.point.direction_to(target.point),true,DT)
		if role=="Healer" and p.health<p.vitality and p.health>0:
			e.care.last_amount = 0
			e.care.raised = false
			e.care.mend_self(e,DT)
		t += DT
	return {"won":p.health>0 and t<120,"left":maxf(0,p.health/p.vitality),"seconds":t}

func bouts(who: String,role: String,ranks: Dictionary,id: String,count: int,seeds: int) -> Dictionary:
	var out := {"won":0.0,"left":0.0,"seconds":0.0}
	for i in seeds:
		var r := meet(who,role,ranks,id,count,i+1)
		out.won += float(r.won)/seeds
		out.left += r.left/seeds
		out.seconds += r.seconds/seeds
	return out

func first():
	print("| Newcomer | Health | Balance | back a second | blows that count | lucky ones | bites that miss | Spirit | back a second | mends |")
	print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	for who in peoples():
		var p = somebody(who,"Traveller",{}).player
		print("| %s | %d | %d | %.1f | %d%% | %d%% | %d%% | %d | %.1f | %d%% |" % [who,roundi(p.vitality),roundi(p.capacity),p.recovery,roundi(100*(1-p.miss)),roundi(100*p.bonus_hit),roundi(100*evaded(who)),roundi(p.spirit_max),p.spirit_rate,roundi(100*mends(p)/5)])
		sure(who)
	print("")
	const PREY := [["mill_rat",1],["mill_rat",2],["vicious_rat",1],["reed_stoat",2],["shingle_crab",1],["bristleback",1],["grey_strider",1],["holt_hound",1]]
	print("| Untrained, alone: won, Health left, seconds | "+" | ".join(PREY.map(func(x): return "%s%s" % [x[0].replace("_"," ")," × %d" % x[1] if x[1]>1 else ""]))+" |")
	print("|---|"+"---|".repeat(PREY.size()))
	for who in peoples():
		var cells := []
		for x in PREY:
			var r := bouts(who,"Traveller",{},x[0],x[1],60)
			cells.append("%d%%, %d%%, %.0f s" % [roundi(r.won*100),roundi(r.left*100),r.seconds])
		print("| %s | %s |" % [who," | ".join(cells)])

# The part of a bristleback's bites that never land, fighting on and on.
func evaded(who: String) -> float:
	var e := somebody(who,"Traveller",{})
	e.rng.seed = 5
	var form: Dictionary = Encounter.FORMS.bristleback.duplicate()
	form.health = 1000000
	var s := Encounter.Creature.new(form,Vector2(0,2))
	e.add(s)
	e.spiders.append(s)
	var bites := 0
	var missed := 0
	while bites<3000:
		var before: float = s.cooldown
		e.player.health = e.player.vitality
		e.step(e.motion.point.direction_to(s.point),true,DT)
		if s.cooldown>before+.5:
			bites += 1
			missed += int(e.player.health>=e.player.vitality)
	return float(missed)/bites

# Born with nothing must be exactly what the game itself makes of the training.
func sure(who: String):
	if BORN[who]:
		return
	for ranks in [{},{"Fitness":7,"Endurance":12,"Force":9,"Aim":4},spread("Fighter","even",300),spread("Healer","wayfarer",300)]:
		for role in ["Traveller","Fighter","Healer"]:
			var e := Encounter.new(Duel.arena(),false)
			Training.apply(e.player,role,Duel.experience(ranks))
			var p = somebody(who,role,ranks).player
			for key in ["vitality","capacity","recovery","swing_cost","precision","miss","quick","dodge","bonus_hit","regen","spirit_max","spirit_rate","ally_rate" if "ally_rate" in e.player else "ally_speed","self_speed","hand"]:
				check(absf(p[key]-e.player[key])<1e-6,"%s of a plain %s (%f, %f)" % [key,role,p[key],e.player[key]])

# Health a second for somebody else, before 0.63 and since.
func mends(p) -> float:
	return p.ally_rate if "ally_rate" in p else 5*p.ally_speed

# Blows landed before falling to something that never dies (balance.gd stand).
func hold(who: String,role: String,ranks: Dictionary,seeds: int,lesson: float) -> float:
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
			var e := somebody(who,role,ranks)
			var p = e.player
			e.rng.seed = i*7+3
			var s := Encounter.Creature.new(form,Vector2(0,2))
			e.add(s)
			e.spiders.append(s)
			for t in 60*400:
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

func compare(rows: Array):
	print("| Strength alone, somebody born with nothing is 100% | "+" | ".join(peoples())+" |")
	print("|---|"+"---:|".repeat(peoples().size()))
	for row in rows:
		var ranks: Dictionary = spread(row[0],row[1],row[2]) if row[2] else {}
		var seeds: int = 40 if row[2]<100 else 16 if row[2]<1000 else 6
		var lesson := 0.0 if row[2]<100 else 7.0 if row[2]<300 else 11.0
		var human: float = hold("Nobody",row[0],ranks,seeds,lesson)
		var cells := []
		for who in peoples():
			cells.append("%d%%" % roundi(100*hold(who,row[0],ranks,seeds,lesson)/human))
		print("| %s, %s, %d | %s |" % [row[0],row[1],row[2]," | ".join(cells)])

func strength():
	compare([0,20,50,100,300,1000].map(func(n): return ["Fighter","even",n]))

func roles():
	compare([["Fighter","guard",50],["Fighter","striker",50],["Healer","wayfarer",0],["Healer","wayfarer",50],["Healer","wayfarer",300],["Fighter","guard",1000],["Fighter","striker",1000]])

func company():
	const EDGE := [["Healer","black_bristleback",3,60],["Healer","holt_hound",4,20],["Fighter","holt_hound",4,20]]
	print("| Two Fighters and | "+" | ".join(EDGE.map(func(r): return "%s: %s × %d, %d ranks: came home, falls, learns of a Fighter's part" % [r[0],r[1].replace("_"," "),r[2],r[3]]))+" |")
	print("|---|"+"---|".repeat(EDGE.size()))
	for who in peoples():
		kin.births = [{},{},BORN[who]]
		var cells := []
		for row in EDGE:
			var r: Dictionary = kin.many([["Fighter",spread("Fighter","even",row[3])],["Fighter",spread("Fighter","even",row[3])],[row[0],spread(row[0],"even",row[3])]],[row[1],row[2]],36)
			cells.append("%d%%, %.1f, %d%%" % [roundi(r.clean*100),r.fell,roundi(100*r.learned[2]/maxf(1,(r.learned[0]+r.learned[1])/2))])
		print("| %s | %s |" % [who," | ".join(cells)])
	kin.births = []

# The first two hours, by the same reckoning as docs/economy.md "Ranks over
# years of play", with only the dens within 1,300 m of
# the font, and nothing that runs away. Alone the fights
# are on open ground, in company in the server's world.
const NEAR := ["rat","barn_rat","mill_rat","vicious_rat","field_hare","shingle_crab","reed_stoat","dusk_stoat","bristleback","pale_bristleback","grey_strider","holt_hound"]
const STEPS := [0,10,30,70]
const EVENINGS := {"Fighter alone":["Fighter",["Fighter"],0],"Healer alone":["Healer",["Healer"],0],"Fighter in three":["Fighter",["Fighter","Fighter","Healer"],0],"Healer in three":["Healer",["Fighter","Fighter","Healer"],2]}
func evening():
	var dens := {}
	var map = Map.shared()
	for d in map.dens:
		var id: String = d.get("variant","").get_slice(",",0).get_slice(":",0).strip_edges()
		if id in NEAR and way_to(d.at,map.font_point())<1300:
			dens.get_or_add(id,[]).append([way_to(d.at,map.font_point()),d.count])
	print("| Ranks after two hours | "+" | ".join(EVENINGS.keys())+" |")
	print("|---|"+"---:|".repeat(EVENINGS.size()))
	for who in peoples():
		var cells := []
		for name in EVENINGS:
			var life: Array = EVENINGS[name]
			kin.births = []
			for i in life[1].size():
				kin.births.append(BORN[who] if i==life[2] else {})
			var hourly := {}
			for total in STEPS:
				var best := {"all":0.0,"own":0.0}
				# The most promising first, and in company only the best three.
				var order: Array = dens.keys()
				order.sort_custom(func(a,b): return promise(life[1],total,a,dens[a])>promise(life[1],total,b,dens[b]))
				for id in order.slice(0,14 if life[1].size()==1 else 3):
					var found := trip(who,life[1],total,id,dens[id],life[2],best.all)
					if found.get("all",0.0)>best.all:
						best = found
				hourly[total] = best.own
			var total := 0.0
			var clock := 0.0
			while clock<2:
				var i := 0
				while i<STEPS.size()-2 and STEPS[i+1]<total:
					i += 1
				var rate := lerpf(hourly[STEPS[i]],hourly[STEPS[i+1]],clampf((total-STEPS[i])/(STEPS[i+1]-STEPS[i]),0,1))*BUSY
				var skills := 3.0 if total<20 else 8.0
				var held := total/3 if total<20 else maxf(0,total-minf(total*.3,57))/8
				total += rate*.05/(40*(held+1))
				clock += .05
			cells.append(str(roundi(total)))
		print("| %s | %s |" % [who," | ".join(cells)])

func teaches(ranks: Dictionary,form: Dictionary) -> int:
	var book := Book.new()
	for skill in ranks:
		book.lessons[skill] = Training.threshold(ranks[skill])
	return book.gain_for(form)

# An hour of this den if its fights took three seconds and cost nothing.
func promise(company_: Array,total: int,id: String,where: Array) -> float:
	where.sort()
	var worth := 0.0
	for role in company_:
		worth += teaches(spread(role,"wayfarer" if company_==["Healer"] else "even",total) if total else {},Encounter.FORMS[id])/float(company_.size())
	return minf(3600/(BETWEEN+3),mini(8,where.size())*3600/float(Encounter.FORMS[id].respawn))*worth*where[mini(8,where.size())/2][1]

# balance.gd hunt, with the learner's own part and more fights a row. Skips a
# den that couldn't beat the best one even if its fights took no time.
func trip(who: String,company_: Array,total: int,id: String,where: Array,mine: int,beat: float) -> Dictionary:
	where.sort()
	var middle: Array = where[mini(8,where.size())/2]
	var form: Dictionary = Encounter.FORMS[id]
	var alone_ := company_.size()==1
	var members := company_.map(func(r): return [r,spread(r,"wayfarer" if company_==["Healer"] else "even",total) if total else {}])
	var most: float = mini(8,where.size())*3600/float(form.respawn)
	if promise(company_,total,id,where)<=beat:
		return {}
	var r := {}
	if alone_:
		var b := bouts(who,company_[0],members[0][1],id,middle[1],12)
		r = {"clean":b.won,"health":b.left,"seconds":b.seconds,"learned":[teaches(members[0][1],form)*middle[1]*b.won]}
	else:
		r = kin.many(members,[id,middle[1]],4)
	if r.clean<.6:
		return {}
	var lost := 0.0
	var heal := 0.0
	var flow := 0.0
	for i in members.size():
		var p = somebody(who if i==mine else "Nobody",members[i][0],members[i][1]).player
		lost += p.vitality*maxf(0,1-r.health)
		if members[i][0]=="Healer":
			heal += 3*p.self_speed if alone_ else mends(p)
			flow += p.spirit_rate
	var rest: float = lost/heal+lost*(1.6 if alone_ else 1.2)/flow if heal>0 else maxf(0,1-r.health)/.5*(2*middle[0]/PACE+20)
	var falls: float = (1-r.clean)*(2*middle[0]/PACE+60)
	var hour: float = minf(3600/(r.seconds+BETWEEN+rest+falls),most)
	return {"all":hour*r.learned.reduce(func(a,b): return a+b)/members.size(),"own":hour*r.learned[mine]}
