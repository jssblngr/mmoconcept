# What learning from the other side costs (turning.gd, training.gd away): what fades and how
# fast, that no experience is ever made by going to and fro, that an ember is next to useless
# in a Fighter's hand and a Healer struggles to fight, that nobody forgets anything without
# having been told, and that a save adds up or isn't one.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/turning.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Turning = preload("res://turning.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Archive = preload("res://archive.gd")
const Coal = preload("res://coal.gd")
const Care = preload("res://care.gd")
const Ailing = preload("res://ailing.gd")
const Amulet = preload("res://amulet.gd")
const Content = preload("res://content.gd")
const Lucid = preload("res://server/lucid.gd")

const FIGHTER := {"Fitness":7,"Endurance":40,"Renewal":10,"Force":45,"Vanguard":30,"Aim":35,"Poise":35,"Footwork":30,"Dodge":25,"Challenge":8}
const HEALER := {"Fitness":7,"Endurance":30,"Kindling":45,"Mending":45,"Solace":25,"Stewardship":25,"Reach":12,"Surge":10,"Circle":10,"Raising":8}
const SUN := ["Mending","Kindling","Solace","Stewardship"]
const EARTH := ["Force","Poise","Footwork","Aim","Vanguard"]

var failures := 0
var checks := 0
var w
var request := 0
var digits := RegEx.create_from_string("[0-9]")
var dice := RandomNumberGenerator.new()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func near(a: float,b: float,by:=.005) -> bool:
	return absf(a-b)<=by

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	dice.seed = 1202
	distances()
	costs()
	own_side()
	turning_round()
	to_and_fro()
	never_ahead()
	anything_at_all()
	what_an_ember_is_worth()
	healers_who_fight()
	by_themselves()
	the_spoon()
	thanks()
	saves()
	what_a_client_hears()
	w = World.new(Motion.new(),"user://turning/")
	w.habitat.only([])
	told_first()
	a_glow_is_no_use()
	print("Turning: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

# Somebody of that calling with so many ranks of each, and an ember if they are a Healer.
func made(role: String,ranks: Dictionary,lit:=false) -> Book:
	var b := Book.new()
	b.bind(Encounter.new(Motion.new(),false))
	be(b,role,ranks,lit)
	return b

func be(b,role: String,ranks: Dictionary,lit:=false):
	b.profession = role
	b.lessons = {"Endurance":0,"Poise":0}
	b.practice = 0
	b.reserve = 0
	b.turning = Turning.blank()
	b.materials = {}
	b.starts = {}
	b.focus = ""
	b.exhausted = ""
	b.reviewing = ""
	b.heard = {}
	for skill in ranks:
		b.lessons[skill] = Training.threshold(ranks[skill])
		b.practice += b.lessons[skill]
	b.visits = [Coal.LIT] if lit else []
	b.apply_training()
	if role=="Healer" or lit:
		b.show_stone(true)
	var p = b.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity

func sides(b) -> Array:
	var on := [0,0]
	for skill in b.lessons:
		if skill in Training.HEALING:
			on[0] += b.level(skill)
		elif skill in Training.FIGHTING:
			on[1] += b.level(skill)
	return on

# All they have learned, all that waits and all that is kept.
func all_of(b) -> int:
	return b.lessons.values().reduce(func(sum,xp): return sum+xp,0)+b.reserve+b.turning.kept

# One more lesson in this, earned in the field, materials and all.
func learn(b,skill: String) -> int:
	var id := Training.teacher(b.profession,skill)
	if b.materials.get(skill,-1)<=b.level(skill):
		if b.materials.size()>=Training.SLOTS and not b.materials.has(skill):
			b.manage(b.materials.keys()[0],"remove")
		b.collect(id,skill)
	if b.focus!=skill and not b.manage(skill,"train"):
		check(false,"%s can be trained" % skill)
		return 0
	var need: int = Training.threshold(b.level(skill)+1)-b.lessons[skill]
	return b.absorb(need)

func least(b,of: Array) -> String:
	var out: String = of[0]
	for skill in of:
		if b.level(skill)<b.level(out):
			out = skill
	return out

func sound(b) -> bool:
	b.as_they_stand()
	return b.archive.valid(JSON.parse_string(JSON.stringify(b.record())),Book.ITEMS,Book.LESSONS)

# ------------------------------------------------------------ how far apart

func distances():
	for a in Training.HEALING:
		for c in Training.HEALING:
			check(Training.away(a,c)==0,"%s and %s are on one side" % [a,c])
		for c in Training.FIGHTING:
			check(Training.away(a,c)>=0 and Training.away(a,c)<=1 and Training.away(c,a)<=1,"%s from %s is a part" % [a,c])
	for a in Training.FIGHTING:
		for c in Training.FIGHTING:
			check(Training.away(a,c)==0,"%s and %s are on one side" % [a,c])
	check(Training.away("Force","Mending")==1 and Training.away("Mending","Force")==1,"corner to corner is all the way")
	check(Training.away("Force","Mending")>Training.away("Aim","Mending") and Training.away("Aim","Mending")>Training.away("Poise","Mending") and Training.away("Poise","Mending")>Training.away("Challenge","Mending"),"the furthest the most")
	# What everybody may learn pulls nobody and is never forgotten.
	for id in Training.COURSES:
		if Training.COURSES[id].role=="":
			for skill in Training.COURSES[id].skills:
				check(Training.pull(skill)==0,"%s pulls nobody" % skill)
				for other in Training.HEALING+Training.FIGHTING:
					check(Training.away(skill,other)==0 and Training.away(other,skill)==0,"%s is nobody’s, beside %s" % [skill,other])
	check(Training.pull("Endurance")==0 and Training.away("Endurance","Mending")==0,"nor does what both sides teach")

func costs():
	var all := func(role: String,ranks: Dictionary,skill: String) -> float:
		var sum := 0.0
		for part in Training.wears(Training.levels(made(role,ranks).lessons),skill).values():
			sum += part
		return sum
	for pair in [["Mending",1.333],["Kindling",1.333],["Wellspring",1.333],["Circle",1.13],["Reach",.103],["Surge",.103],["Watch",0],["Tending",0],["Fitness",0],["Endurance",0]]:
		check(near(all.call("Fighter",FIGHTER,pair[0]),pair[1],.01),"%s costs a Fighter %.2f (%.3f)" % [pair[0],pair[1],all.call("Fighter",FIGHTER,pair[0])])
	for pair in [["Force",1.333],["Vanguard",1.333],["Fury",1.333],["Aim",1.0],["Poise",.762],["Dodge",.762],["Houndlore",0],["Moonlight",0],["Mending",0]]:
		check(near(all.call("Healer",HEALER,pair[0]),pair[1],.01),"%s costs a Healer %.2f (%.3f)" % [pair[0],pair[1],all.call("Healer",HEALER,pair[0])])
	check(all.call("Fighter",{"Fitness":7,"Endurance":5},"Mending")==0,"nothing to lose, nothing lost")

# Whoever stays what they are never notices any of this.
func own_side():
	for one in [["Fighter",FIGHTER.merged({"Tending":20,"Watch":10,"Houndlore":8,"Moonlight":9}),EARTH],["Healer",HEALER.merged({"Tending":20,"Watch":10,"Houndlore":8,"Moonlight":9}),SUN]]:
		var b := made(one[0],one[1])
		var before := Training.levels(b.lessons)
		for i in 60:
			learn(b,least(b,one[2]))
		for skill in before:
			check(b.level(skill)>=before[skill],"a %s forgets nothing at home, %s" % [one[0],skill])
		check(Turning.bare(b) and not b.record().has("turning"),"and nothing is written down")
		check(sides(b)[0]+sides(b)[1]==sides(made(one[0],one[1]))[0]+sides(made(one[0],one[1]))[1]+60,"sixty lessons are sixty ranks")

# ------------------------------------------------------------ turning round

func turning_round():
	for one in [["Fighter",FIGHTER,SUN],["Healer",HEALER,EARTH]]:
		var b := made(one[0],one[1],one[0]=="Fighter")
		var old: int = 1 if one[0]=="Fighter" else 0
		var had: int = sides(b)[old]
		var table := [0,0]
		var lessons := 0
		var half := 0
		while sides(b)[old]>0 and lessons<600:
			var was: int = sides(b)[old]
			learn(b,least(b,one[2]))
			lessons += 1
			check(was-sides(b)[old]<=9 and sides(b)[old]<=was,"a %s forgets a little at a time" % one[0])
			if not half and sides(b)[old]*2<=had:
				half = lessons
				table = sides(b)
		print("%s of %d: half of it gone after %d lessons (healing %d, fighting %d), all of it after %d (healing %d, fighting %d)" % [one[0],had,half,table[0],table[1],lessons,sides(b)[0],sides(b)[1]])
		check(lessons>had*.7 and lessons<had*1.1,"it takes three lessons for every four ranks or more, and never much longer than it took to get there (%d for %d)" % [lessons,had])
		check(all_of(b)==b.practice and sound(b),"and adds up")
		for skill in ["Fitness","Endurance","Renewal"]:
			check(b.level(skill)>=one[1].get(skill,0),"what is nobody’s stays, %s" % skill)
	# Spread by distance: after some of it everything far is less, and the furthest least.
	var f := made("Fighter",FIGHTER,true)
	for i in 50:
		learn(f,least(f,SUN))
	var left := func(skill: String) -> float: return float(f.level(skill))/FIGHTER[skill]
	check(left.call("Force")<left.call("Aim") and left.call("Aim")<=left.call("Poise") and left.call("Poise")<left.call("Challenge") and left.call("Force")>.3,"Force goes first, then Aim, then Poise, and Challenge last (%.2f %.2f %.2f %.2f)" % [left.call("Force"),left.call("Aim"),left.call("Poise"),left.call("Challenge")])

# There and back: whoever only tried it has nearly everything again, and never more.
func to_and_fro():
	var b := made("Fighter",FIGHTER,true)
	var home := made("Fighter",FIGHTER,true)
	var ranks := func(one) -> int: return sides(one)[0]+sides(one)[1]
	for i in 20:
		learn(b,least(b,["Mending","Kindling"]))
	check(sides(b)[1]<sides(home)[1]-15,"twenty lessons cost a good deal of fighting (%d of %d)" % [sides(b)[1],sides(home)[1]])
	for i in 60:
		learn(b,least(b,["Force","Vanguard","Aim","Poise","Footwork","Dodge"]))
	# The one who never strayed, for as much experience.
	while home.practice<b.practice:
		learn(home,least(home,["Force","Vanguard","Aim","Poise","Footwork","Dodge"]))
	check(sides(b)[0]<=3,"sixty lessons later the healing is gone again (%d)" % sides(b)[0])
	check(sides(b)[1]<=sides(home)[1] and sides(b)[1]>=sides(home)[1]-6,"and the fighting is back, no more than without it (%d, %d)" % [sides(b)[1],sides(home)[1]])
	# Flipping every lesson, for a long time.
	b = made("Fighter",FIGHTER,true)
	for i in 300:
		learn(b,least(b,SUN if i%2 else EARTH))
	check(all_of(b)==b.practice,"three hundred turns make nothing")
	var fights: Dictionary = Training.levels(b.lessons)
	check(b.fight.player.ember<.3 or Training.crafts("Fighter",fights)[1]<.3,"and nobody is both (ember %.2f)" % b.fight.player.ember)

# Turning never gets anybody further than having been it all along, for as much experience.
func never_ahead():
	for start in [60,150,400]:
		var even := {"Fitness":7}
		for skill in EARTH:
			even[skill] = roundi(start/5.0)
		var b := made("Fighter",even,true)
		while sides(b)[1]>0:
			learn(b,least(b,SUN))
		var born := made("Healer",{"Fitness":7})
		while born.practice<b.practice:
			learn(born,least(born,SUN))
		check(sides(b)[0]<=sides(born)[0]+1,"a Fighter of %d who turned heals like %d, and somebody who always did like %d" % [start,sides(b)[0],sides(born)[0]])
		check(sides(b)[0]>=sides(born)[0]-8,"and not far behind")

# Whatever they do, in any order: it adds up, it can be saved, and nothing is made.
func anything_at_all():
	for life in 40:
		var b := made("Fighter" if life%2 else "Healer",FIGHTER if life%4>1 else HEALER if life%4==0 else {"Fitness":7,"Force":3,"Endurance":4},true)
		if life%5==0:
			b.early = 20
			b.worn.Neck = Amulet.ITEM
		var given := all_of(b)
		for i in 120:
			var all := Training.HEALING+Training.FIGHTING+["Endurance","Tending","Watch","Houndlore","Renewal","Tidewalking"]
			var skill: String = all[dice.randi()%all.size()]
			var was: int = b.practice
			match dice.randi()%8:
				0,1:
					b.collect(Training.teacher(b.profession,skill),skill)
				2,3:
					if b.materials:
						b.manage(b.materials.keys()[dice.randi()%b.materials.size()],"train")
				4:
					if b.materials:
						b.manage(b.materials.keys()[dice.randi()%b.materials.size()],"remove")
						check(b.practice<=was,"to throw a set away never pays")
						given -= was-b.practice
						was = b.practice
				5:
					given += b.thank()
				_:
					var gain: int = [3,40,700,9000][dice.randi()%4]
					b.absorb(gain)
					check(b.practice-was<=gain*(b.early if Amulet.helps(b) else 1),"nobody earns more than they are given")
					given += b.practice-was
			if all_of(b)!=b.practice or b.practice!=given or not sound(b):
				check(false,"life %d, step %d adds up (%d, %d, %d) %s" % [life,i,all_of(b),b.practice,given,b.record()])
				break
			if b.turning.kept<0 or b.turning.due<0 or b.turning.due>=1 or b.turning.waning.values().any(func(part): return part<0 or part>=1):
				check(false,"parts are parts: %s" % [b.turning])
				break
			for capped in ["Reach","Surge","Circle","Raising","Challenge","Fury"]:
				check(b.level(capped)<=maxi(Training.cap(capped),12),"%s has an end" % capped)
			var p = b.fight.player
			check(p.health<=p.vitality and p.spirit<=p.spirit_max+1e-6 and p.balance<=p.capacity+1e-6,"nobody holds more than they can")
		var again := Book.new()
		again.bind(Encounter.new(Motion.new(),false))
		again.restore_record(JSON.parse_string(JSON.stringify(b.record())))
		check(again.turning.kept==b.turning.kept and Training.levels(again.lessons)==Training.levels(b.lessons) and again.practice==b.practice,"and it comes back as it was")

# ------------------------------------------------------------ the creator's two asks

# "Nearly useless without being heavily aimed at being a healer."
func what_an_ember_is_worth():
	var bright := func(ranks: Dictionary) -> float: return made("Fighter",ranks,true).fight.player.ember
	check(bright.call(FIGHTER)==0,"a Fighter’s does nothing")
	check(bright.call(FIGHTER.merged({"Reach":12,"Surge":14}))<.02,"next to nothing with all Maud can teach")
	check(bright.call(FIGHTER.merged({"Tending":60}))<.02 and bright.call(FIGHTER.merged({"Tending":60}))>bright.call(FIGHTER.merged({"Tending":30})) and bright.call(FIGHTER.merged({"Tending":30}))>0,"with sixty of Tending too, though it shows")
	check(bright.call(FIGHTER.merged({"Tending":60,"Reach":12,"Surge":14}))<.03,"and with both")
	check(bright.call({"Fitness":7,"Force":60,"Tending":900})<.25,"Mab’s lessons alone never make more than a glow")
	var b := made("Fighter",FIGHTER,true)
	var whole = made("Healer",HEALER).fight.player
	var n := 0
	var marks := {}
	while b.fight.player.ember<.95 and n<400:
		learn(b,least(b,SUN))
		n += 1
		for step in [.1,.3333,.5,.95]:
			if b.fight.player.ember>=step and not marks.has(step):
				marks[step] = [n,sides(b)]
	print("A Fighter of %d: a glow (0.1) after %s lessons, raises after %s, half after %s, whole after %s" % [sides(made("Fighter",FIGHTER))[1],marks.get(.1),marks.get(.3333),marks.get(.5),marks.get(.95)])
	check(marks[.1][0]>=35 and marks[.3333][1][0]>marks[.3333][1][1],"it takes dozens of lessons for a glow, and more healing than fighting to raise anybody")
	# What it gives for as much Spirit, against a Healer's, somebody half and half.
	var half = made("Fighter",{"Fitness":7,"Force":20,"Vanguard":20,"Aim":20,"Poise":20,"Footwork":20,"Mending":30,"Kindling":30,"Solace":20,"Stewardship":20},true).fight.player
	check(half.ember<.3 and half.raise_depth==0,"half and half is a glow that raises nobody (%.2f)" % half.ember)
	check(half.ally_rate*half.ember<whole.ally_rate*.25,"and mends less than a quarter as fast as a Healer (%.2f, %.2f)" % [half.ally_rate*half.ember,whole.ally_rate])
	check(half.spirit_rate<whole.spirit_rate*.35,"nor does its Spirit hurry (%.2f, %.2f)" % [half.spirit_rate,whole.spirit_rate])
	# And whoever really turns is one.
	check(b.fight.player.spirit_rate>4*Training.SPIRIT.returns and b.fight.player.raise_depth>Training.RAISING.light,"somebody who goes all the way is a healer, whatever they once chose")
	# The first lesson turns nobody round.
	check(made("Fighter",{"Fitness":7,"Mending":1},true).fight.player.ember<.02 and made("Healer",{"Fitness":7,"Force":1}).fight.player.ember>.9,"one lesson turns nobody")

# "Healers should struggle to become good at fighting."
func healers_who_fight():
	var b := made("Healer",HEALER)
	var fighter := made("Fighter",FIGHTER)
	var whole: float = b.fight.player.ember
	var f = fighter.fight.player
	var blow: float = b.fight.player.bonus_hit
	for n in range(1,61):
		learn(b,least(b,EARTH))
		check(b.fight.player.bonus_hit>=blow-1e-6,"no lesson in fighting makes a Healer hit softer")
		blow = b.fight.player.bonus_hit
		if n in [20,40,60]:
			var p = b.fight.player
			print("A Healer after %d lessons in fighting: healing %d, fighting %d, ember %.2f, hand %.1f (a Fighter's %.1f), Balance back %.1f (%.1f), a swing %.1f (%.1f), extra harm %.2f (%.2f)" % [n,sides(b)[0],sides(b)[1],p.ember,p.hand,f.hand,p.recovery,f.recovery,p.swing_cost,f.swing_cost,p.bonus_hit,f.bonus_hit])
	var p = b.fight.player
	check(p.ember<.5*whole,"sixty lessons put out half their ember (%.2f)" % p.ember)
	check(p.hand<f.hand-1 and p.recovery<f.recovery-3 and p.swing_cost>f.swing_cost,"and they are still no Fighter")
	check(Training.crafts("Healer",Training.levels(b.lessons))[1]<.5,"nor half of one")
	# The first lessons give the most, so a few of Orla's would be nearly as good as all.
	# They count for a fifth until somebody is a fighter (Training.grasped).
	var few := made("Healer",HEALER.merged({"Force":20,"Vanguard":12,"Aim":14,"Poise":14}))
	var on: float = Training.crafts("Healer",Training.levels(few.lessons))[1]
	check(on<.1 and few.fight.player.bonus_hit<.5*f.bonus_hit and few.fight.player.capacity<f.capacity-10,"a Healer with sixty ranks of it hits less than half as much harder as a Fighter does (%.2f, %.2f)" % [few.fight.player.bonus_hit,f.bonus_hit])
	check(Training.grasped(FIGHTER,1.0)==FIGHTER and Training.grasped(HEALER.merged({"Watch":30}),0.0)==HEALER.merged({"Watch":30}),"where a Fighter has all of theirs, and a Healer all that Mab and their own teachers taught")
	# What a Fighter has for the word alone they have when they are one.
	while sides(b)[0]>0:
		learn(b,least(b,EARTH))
	check(Training.crafts("Healer",Training.levels(b.lessons))==[0.0,1.0] and b.fight.player.ember<.01,"whoever goes all the way is a Fighter, with an ember that does nothing")
	# Nobody who was something before is anything else now.
	for one in [["Fighter",{}],["Fighter",FIGHTER],["Fighter",FIGHTER.merged({"Watch":80,"Tending":80})],["Healer",{}],["Healer",HEALER],["Healer",HEALER.merged({"Watch":80,"Tending":80})]]:
		check(Training.crafts(one[0],Training.levels(made(one[0],one[1]).lessons))==([0.0,1.0] if one[0]=="Fighter" else [1.0,0.0]),"a %s is one, with %s" % [one[0],one[1]])
	check(Training.crafts("Traveller",{"Fitness":7})==[0.0,0.0],"and a Traveller neither")

# ------------------------------------------------------------ nothing by itself

# The amulet goes on to the next set by itself. Never to one that would cost them something.
func by_themselves():
	var b := made("Fighter",FIGHTER,true)
	b.early = 20
	b.worn.Neck = Amulet.ITEM
	check(Amulet.helps(b),"the amulet works")
	b.collect("hospice","Mending")
	b.collect("captain","Force")
	b.manage("Force","train")
	var had: int = sides(b)[1]
	for i in 30:
		b.absorb(900)
	check(b.level("Mending")==0 and sides(b)[1]>had and b.focus=="Force","it stays with what wears at nothing (%s)" % b.focus)
	# With nothing else, what was learned waits.
	b.manage("Force","remove")
	b.exhausted = ""
	b.absorb(900)
	check(b.level("Mending")==0 and b.reserve>0 and b.focus=="","and waits if there is nothing else")
	had = sides(b)[1]
	b.manage("Mending","train")
	check(b.level("Mending")>0 and sides(b)[1]<had,"until they say so")
	for i in 10:
		b.absorb(900)
	check(b.focus=="Mending","and goes on with what they chose themselves")
	check(all_of(b)==b.practice and sound(b),"it adds up")

# Ommet takes his share of what is kept as well, or it would be somewhere to hide it.
func the_spoon():
	var b := made("Fighter",FIGHTER,true)
	for i in 25:
		learn(b,least(b,["Mending"]))
	check(b.turning.kept>1000,"a good deal is kept (%d)" % b.turning.kept)
	b.glints = 100
	var had: int = b.practice
	b.unlearn()
	check(b.reserve==had-ceili(had*Training.UNTRAINING.lost) and Turning.bare(b) and b.practice==b.reserve and sound(b),"all of it goes the same way (%d of %d)" % [b.reserve,had])
	b = made("Fighter",FIGHTER,true)
	learn(b,"Mending")
	check(not Turning.bare(b) and b.forget_ranks() and Turning.bare(b) and b.practice==0 and sound(b),"and nothing is left when a server takes all ranks")

# Thanks go into the lesson they are at, and the rest waits. With a rank or two paid for on
# the way a set holds more than it seemed to.
func thanks():
	for left in [1,2,3]:
		var b := made("Fighter",FIGHTER,true)
		for i in 10:
			learn(b,"Mending")
		b.manage("Mending","remove")
		b.collect("hospice","Mending")
		b.manage("Mending","train")
		while b.materials.Mending-b.level("Mending")>left:
			learn(b,"Mending")
		b.lessons.Mending += 5
		b.practice += 5
		var had: int = b.practice
		var got: int = b.thank()
		check(b.practice==had+got and all_of(b)==b.practice and sound(b) and (b.focus=="" or b.reserve==0),"thanks with %d to go add up" % left)

# ------------------------------------------------------------ saves

func saves():
	var b := made("Fighter",FIGHTER,true)
	for i in 7:
		learn(b,"Mending")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(b.as_they_stand()))
	var opens := func(data) -> bool: return Archive.new().valid(data,Book.ITEMS,Book.LESSONS)
	check(kept.has("turning") and kept.turning.kept>0 and opens.call(kept),"what is kept is written down")
	for lie in [{"kept":kept.turning.kept+1000},{"kept":-1.0},{"kept":1.5},{"due":1.5},{"due":"much"},{"waning":{"Force":2.0}},{"waning":{"Endurance":.5}},{"waning":{"Nonsense":.5}},{"waning":[]}]:
		var bad: Dictionary = kept.duplicate(true)
		bad.turning.merge(lie,true)
		check(not opens.call(bad),"no save with %s" % [lie])
	var bad: Dictionary = kept.duplicate(true)
	bad.erase("turning")
	check(not opens.call(bad),"nor without it, since it would no longer add up")
	bad = kept.duplicate(true)
	bad.version = 36.0
	check(not opens.call(bad),"nor from before there was any")
	# Somebody from before opens as they were.
	var old: Dictionary = JSON.parse_string(JSON.stringify(made("Healer",HEALER).as_they_stand()))
	old.version = 36.0
	check(opens.call(old),"a save from before opens")
	var again := Book.new()
	again.bind(Encounter.new(Motion.new(),false))
	again.restore_record(old)
	check(Training.levels(again.lessons)==Training.levels(made("Healer",HEALER).lessons) and Turning.bare(again) and again.fight.player.ember==1,"and has lost nothing")

# ------------------------------------------------------------ what they are told

func what_a_client_hears():
	var b := made("Fighter",FIGHTER,true)
	b.collect("hospice","Mending")
	b.collect("bonesetter","Reach")
	b.collect("captain","Force")
	b.manage("Mending","train")
	var view: Dictionary = b.view()
	check(not view.has("turning") and "kept" not in JSON.stringify(view),"what is kept is not told")
	for row in view.rows:
		check(row.size()==5 and row[3] in [0,1,2] and row[4].all(func(skill): return skill is String),"a row says how hard and at what, in names: %s" % [row])
	var client := Book.new()
	client.bind(Encounter.new(Motion.new(),false))
	client.restore_view(JSON.parse_string(JSON.stringify(view)))
	check(client.wearing()[1]==b.wearing()[1] and int(client.wearing()[0])==Turning.MUCH and client.wearing()[1][0]=="Force","a client knows what is fading: %s" % [client.wearing()])
	check(b.ledger_rows()[1][3]==Turning.LITTLE and b.ledger_rows()[2][3]==Turning.NONE,"Reach wears a little, and Force at nothing of theirs")
	var line := Turning.warning(client,"Mending",client.wearing())
	check("Mending" in line and "Force" in line and not digits.search(line),"and can say so: "+line)
	b.manage("Force","train")
	check(b.wearing()==[Turning.NONE,[]],"at home nothing fades")
	for words in Training.TURNING.words.values():
		check(not digits.search(words),"no numbers: "+words)

func act(g,verb: String,id: String,key:="") -> Dictionary:
	request += 1
	return w.action(g,request,verb,id,key)

func beside(m,id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0),Vector2(.9,.9),Vector2(-.9,-.9)]:
		if m.clear_spot(place+offset):
			return place+offset
	return m.resume(place+Vector2(0,1.25))

func meet(g,id: String) -> Dictionary:
	g.fight.motion.point = beside(g.fight.motion,id)
	return act(g,"meet",id)

# The teacher says what it costs before the first set, on the server, whatever a client asks.
func told_first():
	w.join("Mara",1)
	w.join("Thorn",2)
	w.join("Una",3)
	var g = w.people.Mara
	for one in [["Fighter",FIGHTER,"hospice","Mending"],["Fighter",FIGHTER,"spring","Kindling"],["Fighter",FIGHTER,"bonesetter","Reach"],["Healer",HEALER,"guard","Poise"],["Healer",HEALER,"captain","Force"],["Healer",HEALER,"mauler","Fury"]]:
		be(g.book,one[0],one[1],one[0]=="Fighter")
		g.book.visits.append(one[2])
		var id: String = one[2]
		var skill: String = one[3]
		var lines: Dictionary = Training.COURSES[id].lines
		var met := meet(g,id)
		check(lines.pulls in met.message,"%s says it before anything: %s" % [id,met.message])
		var offer: Array = met.offers.filter(func(o): return o[0]==skill)
		check(offer.size()==1 and offer[0].size()==3 and offer[0][2]=="pulls","and the lesson is marked %s" % [offer])
		check(met.message.length()<=Content.SAID,"and it fits")
		# Straight to the answer, as a client of somebody's own might.
		act(g,"answer",id,Services.PULLS+skill)
		check(skill not in g.book.materials,"nobody can agree before they are told")
		meet(g,id)
		var warned := act(g,"answer",id,skill)
		check(skill not in g.book.materials and lines.pulls in warned.message and not digits.search(warned.message) and warned.message.length()<=Content.SAID+40,"asked for %s, they are told what it costs: %s" % [skill,warned.message])
		check(warned.offers.any(func(o): return o[0]==Services.PULLS+skill) and warned.offers.any(func(o): return o[0]=="keep"),"and asked")
		act(g,"answer",id,"keep")
		act(g,"answer",id,Services.PULLS+skill)
		check(skill not in g.book.materials,"no is no")
		act(g,"answer",id,skill)
		# Whoever comes back to it later is told again.
		act(g,"bye","")
		meet(g,id)
		act(g,"answer",id,Services.PULLS+skill)
		check(skill not in g.book.materials,"and it has to be the next thing they say")
		act(g,"answer",id,skill)
		act(g,"answer",id,Services.PULLS+skill)
		check(g.book.materials.has(skill),"yes is yes")
		check(sides(g.book)==sides(made(one[0],one[1])),"and nothing is gone until they train it")
	# A lesson of their own side is just given.
	be(g.book,"Fighter",FIGHTER,true)
	meet(g,"guard")
	check(act(g,"answer","guard","Poise").offers.all(func(o): return not o[0].begins_with(Services.PULLS)) and g.book.materials.has("Poise"),"at home nobody is asked twice")
	check(Training.teacher("Fighter","Endurance")=="captain" and Training.teacher("Healer","Endurance")=="spring","what both teach they learn at home")
	# Without an ember there is no healing to learn.
	be(g.book,"Fighter",FIGHTER)
	var met := meet(g,"hospice")
	check(Training.TURNING.words.no_ember in met.message and not met.offers.any(func(o): return o[0] in Training.HEALING),"a Fighter without an ember is sent to Sella")
	act(g,"answer","hospice","Mending")
	act(g,"answer","hospice",Services.PULLS+"Mending")
	check(g.book.materials.is_empty(),"and gets nothing by asking anyway")
	# Travellers still choose first.
	be(g.book,"Traveller",{"Fitness":7})
	for pair in [["hospice","Mending"],["captain","Force"]]:
		meet(g,pair[0])
		act(g,"answer",pair[0],pair[1])
		act(g,"answer",pair[0],Services.PULLS+pair[1])
		check(g.book.materials.is_empty(),"a Traveller learns neither, %s" % pair[1])
	# What a hidden teacher asks for they ask of anybody.
	be(g.book,"Healer",{"Fitness":7,"Mending":5})
	g.book.visits.append("mauler")
	met = meet(g,"mauler")
	check(Training.COURSES.mauler.lines.refuse in met.message and not met.offers.any(func(o): return o[0]=="Fury"),"Brunna asks as much of a Healer")

# An ember that is only a glow does none of the other things one is good for.
func a_glow_is_no_use():
	var g = w.people.Mara
	var h = w.people.Thorn
	be(g.book,"Fighter",FIGHTER.merged({"Tending":60}),true)
	check(Care.equipped(g.book) and not Care.shines(g.book),"it is lit, and no more than that")
	var at: Vector2 = Residents.PEOPLE.care.place+Vector2(3,0)
	check(not Coal.holds_to(g.book,true,Vector2.RIGHT,at,at+Vector2(1,0)),"another can’t be lit from it")
	check(not Ailing.able(g.book) and not Ailing.waits(g.book,0),"nobody lies waiting for them")
	be(h.book,"Healer",HEALER)
	check(Care.shines(h.book) and Coal.holds_to(h.book,true,Vector2.RIGHT,at,at+Vector2(1,0)) and Ailing.waits(h.book,0),"a Healer’s does all of it")
	while sides(h.book)[0]>0:
		learn(h.book,least(h.book,EARTH))
	check(not Ailing.waits(h.book,0) and not Care.shines(h.book),"until they have turned to fighting")
	for i in 150:
		learn(g.book,least(g.book,SUN))
	check(Ailing.waits(g.book,0) and Care.shines(g.book),"and a Fighter who has become a healer can do it all")
	# A friend who is dreamt of (server/lucid.gd) comes along as what they are now.
	check(Lucid.likeness(g.book).stone and Coal.LIT in Lucid.likeness(g.book).visits,"and is dreamt of with an ember in their hand")
	check(not Lucid.likeness(h.book).stone,"where somebody who turned from healing comes with a sword")
