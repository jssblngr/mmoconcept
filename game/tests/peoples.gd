# How the seven peoples fare (0.81), in the game's own code. Measures, and passes or
# fails nothing (tests/born.gd does). The tables in docs/peoples.md are made with it.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/peoples.gd -- first zo
# first     a newcomer's body, and their first fights
# strength  fighting alone, beside a Human with the same training, at ranks=0,50,300,1000
# company   two Fighters born with nothing and one of these, how often all come home
# evening   minutes of hunting alone until so many ranks, as=Healer or as=Fighter, seed=1
# Without a name all seven and somebody born with nothing (nobody), one after the other.
# They share nothing, so run them side by side. Everybody has the newcomer's dagger;
# sword for a sword.
extends "res://tests/climb.gd"

const Peoples = preload("res://training.gd")
const SEVEN := ["nobody","human","halfling","dwarf","elf","zo","fen","thoom"]
const FIRST := [["mill_rat",1],["mill_rat",2],["vicious_rat",1],["reed_stoat",2],["bristleback",1],["holt_hound",1]]
var arm := "Dagger"
var chosen_ := []

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var ranks := [0,50,300,1000]
	var as_ := "Healer"
	var seed_ := 1
	var what := []
	for a in OS.get_cmdline_user_args():
		if a in SEVEN: chosen_.append(a)
		elif a=="sword": arm = "Sword"
		elif a.begins_with("ranks="): ranks = Array(a.trim_prefix("ranks=").split(",")).map(func(n): return int(n))
		elif a.begins_with("as="): as_ = a.trim_prefix("as=")
		elif a.begins_with("seed="): seed_ = int(a.trim_prefix("seed="))
		else: what.append(a)
	if chosen_.is_empty():
		chosen_ = SEVEN
	for who in chosen_:
		if "first" in what: first(who)
		if "strength" in what: strength(who,ranks)
		if "company" in what: in_company(who)
		if "evening" in what: evening_of(who,as_,seed_)
	quit(0)

static func born(who: String) -> Dictionary:
	return Peoples.PEOPLES.born.get(who,{})

func somebody(who: String,role: String,ranks: Dictionary) -> Encounter:
	var e := Encounter.new(Duel.arena(),false)
	Training.apply(e.player,role,Duel.experience(ranks),born(who))
	Duel.Weapons.apply(e.player,arm)
	e.player.health = e.player.vitality
	e.player.balance = e.player.capacity
	e.player.spirit = e.player.spirit_max
	return e

func first(who: String):
	var p = somebody(who,"Traveller",{}).player
	print("%s: Health %d, Balance %d, back %.1f a second, blows that count %d%%, that count double %d%%, Spirit %d" % [who,roundi(p.vitality),roundi(p.capacity),p.recovery,roundi(100*(1-p.miss)*(1-p.feeble)),roundi(100*p.bonus_hit),roundi(p.spirit_max)])
	var line := []
	for foe in FIRST:
		var won := 0
		var left := 0.0
		for i in 60:
			var r := one_fight(somebody(who,"Traveller",{}),foe[0],foe[1],i+1)
			won += int(r.won)
			left += r.left/60
		line.append("%s x%d won %d%%, %d%% left" % [foe[0],foe[1],roundi(won/.6),roundi(left*100)])
	print("%s, untrained, alone: %s" % [who,"; ".join(line)])

# Standing and pressing, on open ground.
func one_fight(e: Encounter,id: String,count: int,seed_: int) -> Dictionary:
	var form: Dictionary = Encounter.FORMS[id]
	var p = e.player
	e.rng.seed = seed_*7919+17
	e.spawn_rng.seed = seed_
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
		t += DT
	return {"won":p.health>0 and t<120,"left":maxf(0,p.health/p.vitality)}

# Blows landed before falling to something that never dies (balance.gd stand).
func hold_out(who: String,ranks: Dictionary,seeds: int,lesson: float) -> float:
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
			var e := somebody(who,"Fighter",ranks)
			var p = e.player
			e.rng.seed = i*7+3
			var s := Encounter.Creature.new(form,Vector2(0,2))
			e.add(s)
			e.spiders.append(s)
			for t in 60*400:
				e.step(e.motion.point.direction_to(s.point),true,DT)
				if p.health<=0:
					break
			dealt += form.health-s.health
		product *= dealt/seeds
	return pow(product,1.0/TRIALS.size())

func strength(who: String,all: Array):
	for total in all:
		var ranks: Dictionary = spread("Fighter","even",total) if total else {}
		var seeds: int = 40 if total<100 else 16 if total<1000 else 8
		var lesson := 0.0 if total<100 else 7.0 if total<300 else 11.0
		print("%s, %d ranks: %d%% of a Human" % [who,total,roundi(100*hold_out(who,ranks,seeds,lesson)/hold_out("human",ranks,seeds,lesson))])

func in_company(who: String):
	hearth.holds = arm
	hearth.fit_at = .75
	var line := []
	for row in [["Healer","holt_hound",4,20],["Healer","black_bristleback",3,60],["Fighter","holt_hound",4,20]]:
		var home := 0
		var third := ["Healer",healer(row[3]),false,who] if row[0]=="Healer" else ["Fighter",fighter(row[3]),false,who]
		if who=="nobody":
			third.pop_back()
		for i in 36:
			home += int(hearth.den([["Fighter",fighter(row[3])],["Fighter",fighter(row[3])],third],[row[1],row[2]],i+1,[],120.0).home)
		line.append("as the %s, %s x%d, %d ranks each: %d%%" % [row[0],row[1],row[2],row[3],roundi(home/.36)])
	print("%s with two Fighters, all came home: %s" % [who,"; ".join(line)])

var hunter := []
func person(role: String,total: int) -> Array:
	return [role,fighter(total) if role=="Fighter" else healer(total)]+hunter

func evening_of(who: String,role: String,seed_: int):
	hearth = Keen.new()
	hearth.mend_below = .92
	hearth.holds = arm
	hunter = [] if who=="nobody" else [false,who]
	print(who," ",arm)
	climb(role,seed_)
