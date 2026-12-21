extends SceneTree

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Services = preload("res://services.gd")
const Places = preload("res://tests/places.gd")
const TRIALS := 256
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	var m := Motion.new()
	m.index_map()
	var yard := Encounter.new(m)
	yard.populate()
	for prefix in ["EastMill","UpperMill"]:
		for suffix in ["Rats","Burrow"]:
			var group := Encounter.from_den(yard.actors,prefix+suffix)
			check(group.size()==(3 if suffix=="Rats" else 1),"shed population")
			for rat in group:
				check(m.clear_spot(rat.point) and rat.point.distance_to(m.START)<160,"near, open den")
				check(not Encounter.heeds(rat,m.START),"safe font")
	for id in ["mill_rat","vicious_rat"]:
		duels(m,id)
	course(m)
	print("Granary failures ",failures)
	quit(1 if failures else 0)

func duels(m: Motion,id: String):
	var form: Dictionary = Encounter.FORMS[id]
	var losses := 0
	var damage := 0.0
	var attempts := 0
	var hurt := 0
	for roll in TRIALS:
		var f := Encounter.new(m,false)
		f.rng.seed = roll
		var rat := Encounter.Creature.new(form,Places.OPEN)
		f.actors.append(rat)
		m.point = Places.OPEN+Vector2.LEFT*5.5
		m.velocity = Vector2.ZERO
		check(Encounter.heeds(rat,m.point)==(id=="vicious_rat"),"only vicious rats charge on sight")
		var hits := 0
		for frame in 600:
			var hp := rat.health
			var balance := f.player.balance
			f.step(m.point.direction_to(rat.point),true,1./60)
			attempts += int(f.player.balance<balance)
			hits += int(rat.health<hp)
			if not rat.health or f.player.health<=0:
				break
		if rat.health>0:
			losses += 1
		else:
			check(hits==(3 if id=="vicious_rat" else 2),"landed hits")
		damage += 100-f.player.health
		hurt += int(f.player.health<100)
	print("%s: %.2f swings, mean loss %.1f Health, %d hurt, %d lost of %d" % [id,float(attempts)/TRIALS,damage/TRIALS,hurt,losses,TRIALS])
	check(losses<=TRIALS*.03,"newcomer usually survives")
	check(damage/TRIALS>=23 and damage/TRIALS<=42,"noticeable but survivable bite cost")

func course(m: Motion):
	var b := Book.new()
	b.bind(Encounter.new(m,false))
	var regular: Dictionary = Encounter.FORMS.mill_rat
	var vicious: Dictionary = Encounter.FORMS.vicious_rat
	var kills := 0
	for stage in [["master","Fitness",7],["master","Renewal",25],["spring","Endurance",48]]:
		var skill: String = stage[1]
		while b.level(skill)<stage[2] and kills<5000:
			if not b.focus:
				Services.reply(b,stage[0],skill,true)
				if not b.manage(skill,"train"):
					check(false,"Traveller can renew "+skill)
					return
			var ranks := b.yard_ranks()
			var prey := regular if ranks<60 and kills%4!=3 else vicious
			if b.learn(prey)<=0:
				check(false,"mills teach through rank 80")
				return
			kills += 1
			if ranks!=b.yard_ranks() and b.yard_ranks() in [50,60,80]:
				print("Rank %d at %d kills" % [b.yard_ranks(),kills])
			if b.yard_ranks()==60:
				check(not b.gain_for(regular) and not b.share_of(regular),"outgrow grey rats")
	check(b.yard_ranks()==80 and not b.gain_for(vicious) and not b.share_of(vicious),"outgrow both sheds")
	check(b.gain_for(Encounter.FORMS.elder_mossback)>0,"wilderness still teaches")
	b.reviewing = "Fighter"
	check(b.choose("Fighter") and b.archive.valid_ledger(JSON.parse_string(JSON.stringify(b.record()))),"carry Endurance over to Kest")
	b.glints = 15
	b.unlearn()
	var rejoined := Book.new()
	rejoined.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	check(rejoined.former_ranks==80 and not rejoined.gain_for(vicious),"unlearning cannot reopen mills")
