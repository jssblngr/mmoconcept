# 0.114 The moonstone amulet of a closed beta: who is given one, what it does and to whom, that
# nothing learned with it on is lost, that nobody can pass it on, what it is when the beta
# is over, and the host's reset-ranks.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/amulet.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const World = preload("res://world.gd")
const Encounter = preload("res://encounter.gd")
const Content = preload("res://content.gd")
const Motion = preload("res://motion.gd")
const Residents = preload("res://residents.gd")
const Training = preload("res://training.gd")
const Chest = preload("res://sea_chest.gd")
const Loan = preload("res://loan.gd")
const Amulet = preload("res://amulet.gd")
const Vault = preload("res://server/vault.gd")
const Settings = preload("res://server/settings.gd")
const Admin = preload("res://server/admin.gd")
const Archive = preload("res://archive.gd")
const Fallow = preload("res://fallow.gd")
const TIMES := 25
var failures := 0
var worlds := 0
var land
var w
var n := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	given()
	afterwards()
	many_times()
	sets()
	nothing_lost()
	two_of_them()
	lying_fallow()
	kept()
	told()
	forgotten()
	by_the_host()
	in_the_settings()
	print("Amulet failures ",failures)
	quit(1 if failures else 0)

# ---------------------------------------------------------------- helpers

func world(early: int,folder:=""):
	worlds += 1
	if not land:
		land = Motion.new()
		land.index_map()
	w = World.new(land,folder if folder else "user://amulet%d" % worlds)
	w.early = early

func enter(who: String):
	check(w.join(who,w.people.size()+2)=="",who+" joins")
	return w.people[who]

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func said(g,hint: String) -> bool:
	return g.fight.events.any(func(l): return str(l).contains(Content.hint(hint)))

# Somebody with a path and what a teacher gave them, and the amulet round their neck.
func pupil(role:="Fighter",on:=true,early:=TIMES) -> Book:
	var b := Book.new()
	b.bind(Encounter.new())
	b.profession = role
	b.early = early
	if on:
		b.worn.Neck = Amulet.ITEM
	return b

func take(b: Book,skill: String):
	b.collect(Training.teacher(b.profession,skill),skill)
	check(b.manage(skill,"train") and b.focus==skill,"%s in training" % skill)

func sum(b: Book) -> int:
	return b.reserve+b.lessons.values().reduce(func(a,xp): return a+xp,0)

# Whether a save of theirs would open again, exactly as it is.
func opens(b: Book) -> bool:
	b.file = "user://amulet-save.json"
	if not b.save():
		return false
	var c := Book.new()
	c.bind(Encounter.new())
	return c.restore(b.file) and c.lessons==b.lessons and c.materials==b.materials and c.starts==b.starts and c.reserve==b.reserve and c.practice==b.practice and c.focus==b.focus and c.exhausted==b.exhausted and c.worn==b.worn

# ---------------------------------------------------------------- who gets one

func given():
	world(TIMES)
	var g = enter("Mara")
	check(g.book.profession=="Traveller" and g.book.early==TIMES and g.book.worn.Neck==Amulet.ITEM and not g.book.bag.has(Amulet.ITEM),"whoever is new has it on")
	check(said(g,"amulet_given") and said(g,"amulet_on"),"and is told: %s" % [g.fight.events])
	check(g.book.absorb(3)==3*TIMES and g.book.reserve==3*TIMES,"and it works before they have a path, or a teacher")
	check(Archive.new().valid(JSON.parse_string(JSON.stringify(g.book.as_they_stand())),Book.ITEMS,Book.LESSONS),"and is saved with them")
	g.book.reserve = 0
	g.fight.events.clear()
	g.book.lessons.Endurance = Training.threshold(Training.CHAMPION.ranks)
	g.book.practice = g.book.lessons.Endurance
	var varn: String = Training.CHAMPION.resident
	g.fight.motion.ensure_at(Residents.PEOPLE[varn].place)
	g.fight.motion.point = Residents.PEOPLE[varn].place+Vector2(1.25,0)
	act(g,"meet",varn)
	act(g,"answer",varn,"Fighter")
	var shown: bool = g.book.geared
	act(g,"answer",varn,"pledge Fighter")
	check(g.book.profession=="Fighter" and g.book.worn.Neck==Amulet.ITEM and not g.book.bag.has(Amulet.ITEM),"a new Fighter goes on wearing it")
	check(not said(g,"amulet_given"),"and isn't given another: %s" % [g.fight.events])
	check(g.book.geared==shown,"their clothes are shown as before")
	check(Archive.new().valid(JSON.parse_string(JSON.stringify(g.book.as_they_stand())),Book.ITEMS,Book.LESSONS),"and are saved with it")
	# Whoever has been here for longer finds one as they come in.
	for who in ["Thorn","Wren","Ash","Sol","Fen"]:
		var b := pupil({"Wren":"Healer","Fen":"Traveller"}.get(who,"Fighter"),who=="Ash")
		if who=="Thorn":
			b.worn.Neck = "marrows_claw"
		if who=="Sol":
			b.chest = {Amulet.ITEM:1}
		b.fight.log_event("")
		b.file = w.path_for(who)
		b.checkpoint = {}
		check(b.save(),who+" from before")
	var thorn = enter("Thorn")
	check(thorn.book.worn.Neck=="marrows_claw" and thorn.book.bag.get(Amulet.ITEM)==1 and said(thorn,"amulet_by"),"with something else at the neck it is in the satchel")
	var wren = enter("Wren")
	check(wren.book.worn.Neck==Amulet.ITEM and said(wren,"amulet_given"),"a Healer has it on")
	var fen = enter("Fen")
	check(fen.book.profession=="Traveller" and fen.book.worn.Neck==Amulet.ITEM and said(fen,"amulet_given"),"and so has somebody who stays a Traveller")
	var ash = enter("Ash")
	check(ash.book.worn.Neck==Amulet.ITEM and not ash.book.bag.has(Amulet.ITEM) and not said(ash,"amulet_given"),"nobody gets a second one")
	var sol = enter("Sol")
	check(sol.book.worn.Neck=="" and not sol.book.bag.has(Amulet.ITEM) and sol.book.chest=={Amulet.ITEM:1},"nor whoever keeps it in their chest")
	# It can be taken off, and coming back reminds them of it.
	check(ash.book.change(Amulet.ITEM,true) and ash.book.save(),"off with it")
	w.leave("Ash")
	w.people.erase("Ash")
	ash = enter("Ash")
	check(ash.book.bag.get(Amulet.ITEM)==1 and said(ash,"amulet_reminder") and not said(ash,"amulet_given"),"a word about it, and no other one")

func afterwards():
	world(1)
	var b := pupil()
	b.file = w.path_for("Mara")
	check(b.save(),"from the beta")
	b = pupil("Healer",false)
	b.file = w.path_for("Wren")
	check(b.save(),"and somebody who wasn't there")
	var mara = enter("Mara")
	var wren = enter("Wren")
	check(mara.book.worn.Neck==Amulet.ITEM and not Amulet.works(mara.book),"when it is over they still have it")
	check(not Amulet.has(wren.book),"and nobody else gets one")
	take(mara.book,"Poise")
	take(wren.book,"Mending")
	check(mara.book.absorb(100)==100 and wren.book.absorb(100)==100 and mara.book.practice==wren.book.practice,"and it does nothing")
	check(not mara.book.view().has("early") and mara.fight.events.all(func(l): return "amulet" not in str(l).to_lower()),"nor says anything")

# ---------------------------------------------------------------- what it does

func many_times():
	var b := pupil()
	take(b,"Poise")
	check(b.absorb(7)==7*TIMES and b.practice==7*TIMES and b.lessons.Poise==7*TIMES,"many times as much")
	check(b.change(Amulet.ITEM,true),"off")
	check(b.absorb(7)==7 and b.practice==7*TIMES+7,"only while it is worn")
	check(b.change(Amulet.ITEM,false),"and on")
	check(b.absorb(7)==7*TIMES,"again")
	# What is owed for going to ground is paid at the usual rate.
	b = pupil()
	take(b,"Poise")
	b.debt = 100
	check(b.absorb(60)==0 and b.debt==40 and b.practice==0,"a debt takes as long as ever")
	check(b.absorb(60)==20*TIMES and b.debt==0 and b.practice==20*TIMES,"and only what is left over is many times as much")
	# With nothing chosen it is saved, as always.
	b = pupil()
	check(b.absorb(9)==9*TIMES and b.reserve==9*TIMES and opens(b),"saved until they choose")

func sets():
	var b := pupil()
	take(b,"Poise")
	var batch: int = Training.batch("Fighter","Poise")
	var more: int = Training.threshold(batch*3)+50
	@warning_ignore("integer_division")
	b.absorb(more/TIMES+1)
	check(b.level("Poise")==batch*3 and b.focus=="Poise" and b.exhausted=="" and b.materials.Poise-b.starts.Poise<=batch,"one kill can go through three sets of it: %d" % b.level("Poise"))
	check(sum(b)==b.practice and opens(b),"with nothing lost, and it opens again")
	check(not b.fight.events.any(func(l): return "exhausted" in str(l)),"and nobody says it has run out")
	# Without it a set runs out, and the rest is gone. That is the usual game.
	var c := pupil("Fighter",false)
	take(c,"Poise")
	c.absorb(more)
	check(c.level("Poise")==batch and c.exhausted=="Poise" and c.absorb(50)==0,"without it a set runs out as ever")
	# Put on after that, it goes on where it was.
	c.worn.Neck = Amulet.ITEM
	check(c.absorb(1)==TIMES and c.focus=="Poise" and c.exhausted=="" and opens(c),"and is fresh again once it is on")
	# With more than one in the ledger, on to the one they know least.
	b = pupil()
	for skill in ["Footwork","Aim","Endurance"]:
		b.collect(Training.teacher("Fighter",skill),skill)
	take(b,"Poise")
	b.absorb(1)
	check(b.focus=="Poise","what they chose comes first")
	@warning_ignore("integer_division")
	b.absorb(Training.threshold(batch)/TIMES)
	check(b.level("Poise")==batch and b.focus!="Poise" and b.level(b.focus)==0,"and when its set is done, one they know less of: "+b.focus)
	check(b.fight.events.any(func(l): return "Next: " in str(l)),"which they are told")
	for i in 400:
		b.absorb(60)
	var held: Array = b.materials.keys().map(b.level)
	check(held.max()-held.min()<=Training.batch("Fighter","Aim") and held.min()>=15,"so they all keep up: %s" % [held])
	check(sum(b)==b.practice and opens(b),"and nothing of it is lost")
	# Whoever would rather have only one thing taught takes the others out.
	for skill in ["Footwork","Aim","Endurance"]:
		b.manage(skill,"remove")
	check(b.manage("Poise","train") or b.focus=="Poise","only Poise")
	var others: Array = [b.level("Footwork"),b.level("Aim"),b.level("Endurance")]
	var was: int = b.level("Poise")
	for i in 60:
		b.absorb(60)
	check(b.level("Poise")>was+batch and others==[b.level("Footwork"),b.level("Aim"),b.level("Endurance")],"is all they learn")
	# Nothing left to learn in it: from there on it is saved.
	b = pupil()
	take(b,"Fitness")
	b.absorb(Training.threshold(Training.FITNESS_CAP+2))
	check(b.level("Fitness")==Training.FITNESS_CAP and b.exhausted=="Fitness" and b.focus=="" and b.reserve>0 and sum(b)==b.practice and opens(b),"a mastered skill leaves the rest saved")
	var saved: int = b.reserve
	check(b.absorb(10)==10*TIMES and b.reserve==saved+10*TIMES,"and what comes after it")
	check(not b.manage("Fitness","train"),"mastered is mastered")
	# And it goes into whatever they choose next, as far as it reaches.
	take_set(b,"Poise")
	check(b.focus=="Poise" and b.reserve==0 and b.level("Poise")>batch and sum(b)==b.practice and opens(b),"until they choose something else: %d" % b.level("Poise"))
	# A spent one can be chosen again, if it is there and the amulet is on.
	c = pupil("Fighter",false)
	take(c,"Poise")
	c.absorb(more)
	check(not c.manage("Poise","train"),"not without the amulet")
	c.worn.Neck = Amulet.ITEM
	check(c.manage("Poise","train") and c.focus=="Poise" and opens(c),"a spent set trains again without its teacher")

func take_set(b: Book,skill: String):
	b.collect(Training.teacher(b.profession,skill),skill)
	check(b.manage(skill,"train"),"%s chosen" % skill)

# A long hunt of random gains, choices and changes of mind, amulet on and off. Whatever
# happens, all that was learned with it on is there, and every save opens again.
func nothing_lost():
	var dice := RandomNumberGenerator.new()
	dice.seed = 20261230
	for role in ["Fighter","Healer","Traveller"]:
		for life in 6:
			var b := pupil(role)
			var skills: Array = []
			for id in Training.COURSES:
				if Training.COURSES[id].role in ["",role]:
					skills.append_array(Training.COURSES[id].skills.keys())
			for step in 300:
				var roll := dice.randf()
				if roll<.06:
					var skill: String = skills[dice.randi()%skills.size()]
					b.collect(Training.teacher(role,skill),skill)
				elif roll<.16 and b.materials:
					var skill: String = b.materials.keys()[dice.randi()%b.materials.size()]
					b.manage(skill,"train" if dice.randf()<.9 else "remove")
				elif roll<.2:
					b.change(Amulet.ITEM,b.worn.Neck==Amulet.ITEM)
				elif roll<.22:
					b.debt += dice.randi_range(1,300)
				else:
					var gain := dice.randi_range(0,230)
					var paid: int = mini(gain,b.debt)
					var before := b.practice
					var had: int = b.absorb(gain)
					if b.practice-before!=had or (b.worn.Neck==Amulet.ITEM and had!=(gain-paid)*TIMES):
						check(false,"%s, life %d, step %d: %d of %d arrived" % [role,life,step,had,(gain-paid)*TIMES])
						return
				if sum(b)!=b.practice or (b.focus and b.reserve>0) or step%10==0 and not Archive.new().valid_ledger(JSON.parse_string(JSON.stringify(b.as_they_stand()))):
					check(false,"%s, life %d, step %d: the ledger is sound: %s" % [role,life,step,b.as_they_stand()])
					return
			check(b.practice>10000 and opens(b),"%s, life %d, opens again" % [role,life])

# Everybody's own, and nobody else's.
func two_of_them():
	world(TIMES)
	var a = enter("Mara")
	var b = enter("Thorn")
	for g in [a,b]:
		g.book.profession = "Fighter"
		Amulet.give(g.book)
		take(g.book,"Poise")
	b.book.change(Amulet.ITEM,true)
	w.sharing.share("Mara","Thorn")
	var rat: Dictionary = Encounter.FORMS.vicious_rat
	var kept_: int = w.sharing.divert("Mara",rat,1000)
	var share: int = 1000-kept_
	check(share>0 and b.book.practice==share,"a share is what it always was: %d" % b.book.practice)
	a.book.absorb(kept_)
	check(a.book.practice==kept_*TIMES,"and what is kept is many times as much")
	b.book.change(Amulet.ITEM,false)
	b.book.practice = 0
	b.book.lessons.Poise = 0
	w.sharing.divert("Mara",rat,1000)
	check(b.book.practice==share*TIMES,"it is multiplied once, by whoever gets it")
	asleep(rat,share)

# A friend who walks along in their sleep (server/lucid.gd) learns as from a share: the
# usual amount for as long as they sleep, and many times as much once they are here.
func asleep(rat: Dictionary,share: int):
	world(TIMES)
	var file := FileAccess.open(w.path_for("Thorn"),FileAccess.WRITE)
	var b := pupil()
	take(b,"Poise")
	file.store_string(JSON.stringify(b.as_they_stand()))
	file.close()
	var a = enter("Mara")
	w.lucids.met[w.lucids.pair("Mara","Thorn")] = w.lucids.enough()
	check("fast asleep" in w.lucids.call_for(a,"Thorn"),"a friend walks along")
	var l = w.lucids.with("Mara")[0]
	check(l.book.worn.Neck=="" and l.book.early==1,"without the amulet")
	w.sharing.divert("Mara",rat,1000)
	var gain: int = w.lucids.asleep.Thorn.gain
	check(gain>0 and gain<=share,"what they learn is no more than a share: %d" % gain)
	var g = enter("Thorn")
	check(g.book.practice==gain*TIMES and w.lucids.asleep.Thorn.gain==0,"and many times that when they wake with the amulet on: %d" % g.book.practice)
	# Unless their host has taken it back before.
	w.leave("Thorn")
	w.people.erase("Thorn")
	check("fast asleep" in w.lucids.call_for(a,"Thorn"),"once more")
	w.lucids.asleep.Thorn.merge({"gain":0,"today":0},true)
	w.sharing.divert("Mara",rat,1000)
	check(w.lucids.asleep.Thorn.gain>0,"they learn again")
	w.lucids.unlearn("Thorn")
	check(w.lucids.out.is_empty() and w.lucids.asleep.Thorn.gain==0 and w.lucids.changed,"with their ranks gone nobody dreams of them, and that is gone too")

# Whoever sleeps in the Fallow (server/fallow.gd) has a tenth of what they learned settle,
# with the amulet on as without it, and counted once.
func lying_fallow():
	for on in [true,false]:
		world(TIMES)
		w.fallow.time = 1e6
		var g = enter("Mara")
		g.book.profession = "Fighter"
		Amulet.give(g.book)
		if not on:
			g.book.change(Amulet.ITEM,true)
		take(g.book,"Poise")
		g.book.absorb(200)
		var learned: int = g.book.practice
		check(learned==200*(TIMES if on else 1),"a day's work")
		lie_down(g)
		check(is_equal_approx(w.fallow.notes.Mara.rest,20),"a tenth of it has yet to settle: %s" % w.fallow.notes.Mara.rest)
		w.fallow.time += 30*86400.0
		g = enter("Mara")
		@warning_ignore("integer_division")
		check(g.book.practice==learned+learned/10 and sum(g.book)==g.book.practice,"and it does, once: %d of %d" % [g.book.practice-learned,learned])
		check(w.fallow.notes.Mara.rest==0,"with nothing left over, or less than nothing: %s" % w.fallow.notes.Mara.rest)
		# A server that starts again still knows who lies there.
		g.book.absorb(200)
		lie_down(g)
		var file = JSON.parse_string(JSON.stringify(w.lucids.record()))
		world(TIMES)
		w.lucids.restore(file)
		check(w.fallow.lies("Mara") and is_equal_approx(w.fallow.notes.Mara.rest,20),"and is kept: %s" % w.fallow.notes)
		w.lucids.unlearn("Mara")
		check(w.fallow.lies("Mara") and w.fallow.notes.Mara.rest==0,"without their ranks they sleep on, and nothing settles")

func lie_down(g):
	var bed: Vector2 = Fallow.AT+Vector2(3.4,-3.4)
	g.fight.motion.ensure_at(bed)
	g.fight.motion.point = g.fight.motion.resume(bed)
	g.dirty = true
	w.checkpoint(g)
	w.leave(g.who)
	w.people.erase(g.who)

# ---------------------------------------------------------------- theirs alone

func kept():
	world(TIMES)
	var g = enter("Mara")
	g.book.profession = "Fighter"
	Amulet.give(g.book)
	g.book.change(Amulet.ITEM,true)
	for key in ["one","all"]:
		act(g,"drop",Amulet.ITEM,key)
	check(g.book.bag.get(Amulet.ITEM)==1 and w.drops.is_empty() and g.book.set_down(Amulet.ITEM,true).is_empty(),"nobody can set it down")
	check(not Book.PRICES.has(Amulet.ITEM) and not g.book.trade("factor",Amulet.ITEM),"or sell it")
	check(Book.STOCK.values().all(func(shop): return not shop.has(Amulet.ITEM)) and Encounter.FORMS.values().all(func(f): return not f.get("drops",{}).has(Amulet.ITEM)),"nobody sells one, and nothing drops it")
	check(Chest.put(g.book,Amulet.ITEM,true) and g.book.chest=={Amulet.ITEM:1} and not Amulet.give(g.book) and Chest.take(g.book,Amulet.ITEM,true),"it can lie in the sea chest")
	check(g.book.change(Amulet.ITEM,false) and Amulet.helps(g.book),"and be worn again")
	# Old Marrow's claw may still go to somebody else.
	g.book.bag = {"marrows_claw":1}
	check(g.book.set_down("marrows_claw",false)==["marrows_claw"],"others may be given away as before")

func told():
	var b := pupil()
	take(b,"Poise")
	b.absorb(10)
	var words := str(b.view())
	check(b.view().get("early")==true and str(TIMES) not in words.replace(str(b.view().stats),""),"a client hears that it works and not how much: %s" % words)
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(bytes_to_var(var_to_bytes(b.view())))
	check(Amulet.works(client) and Amulet.helps(client) and client.early==1,"and knows it from that")
	b.early = 1
	client.restore_view(bytes_to_var(var_to_bytes(b.view())))
	check(not Amulet.works(client),"or that it doesn't")
	for id in ["amulet_given","amulet_on","amulet_by","amulet_reminder","amulet_saved"]:
		check(Content.hint(id)!="" and not RegEx.create_from_string("[0-9]").search(Content.hint(id)),"words without a number: "+id)
	check("test" not in Book.ITEMS[Amulet.ITEM].note.to_lower() and "teach" not in Book.ITEMS[Amulet.ITEM].note.to_lower(),"what stands on it stays true afterwards")

# ---------------------------------------------------------------- without ranks

# Somebody who has come a long way, with all that goes with it.
func veteran(role: String,file: String) -> Book:
	var b := pupil(role)
	b.early = 1
	for skill in Loan.even(role,520):
		b.lessons[skill] = Training.threshold(Loan.even(role,520)[skill])
	b.practice = sum(b)
	b.apply_training()
	take(b,"Endurance")
	b.absorb(100)
	b.debt = 300
	b.unlearned = 2
	b.seasoned = 12.5
	b.former_ranks = 90
	b.melted = 4
	b.glints = 77
	b.bag = {"grain":12,"torch":2}
	b.chest = {"bear_hide":3}
	b.worn.Mantle = "fern"
	b.visits = ["hollow","care",Loan.MARK+"kindle",Loan.EARNED+"kindle"]
	b.charts = []
	b.crafts = {"fishing":400}
	b.stone = role=="Healer"
	b.fight.player.spirit = b.fight.player.spirit_max
	b.file = file
	return b

func forgotten():
	for role in ["Fighter","Healer"]:
		var b := veteran(role,"user://amulet-%s.json" % role)
		check(b.ranks()>500 and b.save(),"a long way")
		var before: Dictionary = b.as_they_stand().duplicate(true)
		var c := Book.new()
		check(c.restore(b.file) and c.forget_ranks() and c.save(),"taken back, as a %s" % role)
		var d := Book.new()
		d.bind(Encounter.new())
		check(d.restore(b.file),"and it opens again")
		check(d.ranks()==0 and d.practice==0 and d.reserve==0 and d.debt==0 and d.standing()==0 and d.former_ranks==0 and d.materials.is_empty() and d.focus=="" and d.exhausted=="","nothing of it is left")
		check(d.gain_for(Encounter.FORMS.barn_rat)==Book.new().gain_for(Encounter.FORMS.barn_rat),"a rat teaches them as it does anybody new")
		var after: Dictionary = d.as_they_stand()
		for key in ["profession","worn","bag","chest","glints","crafts","body","stone","geared"]:
			check(str(after.get(key))==str(JSON.parse_string(JSON.stringify(before)).get(key)) or after.get(key)==before.get(key),"they keep their %s: %s" % [key,after.get(key)])
		check(d.visits==["hollow","care",Loan.EARNED+"kindle"] and not Loan.learned(d,"kindle"),"what they did for people is done, and borrowing has to be learned again: %s" % [d.visits])
		check(not d.forget_ranks(),"there is nothing more to take")
		# And they can begin again.
		take(d,"Endurance")
		check(d.absorb(40)==40 and d.level("Endurance")==1,"and they learn again")

func by_the_host():
	var vault = Vault.new("user://amulet-vault")
	vault.iterations = 2000
	check(vault.prepare()=="" and vault.acquire() and vault.load_all()=="","a server's data")
	var account = vault.create_account("mara","Mara",vault.new_hash("a long password"))
	for who in ["Mara","Thorn","Wren","Bad"]:
		vault.owners[who] = account.id
		var b := veteran("Healer" if who=="Wren" else "Fighter",vault.characters_dir()+who+".json") if who!="Thorn" else pupil("Traveller",false,1)
		b.owner = account.id
		b.file = vault.characters_dir()+who+".json"
		check(b.save(),"a save of "+who)
	for suffix in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(vault.characters_dir()+"Bad.json"+suffix))
	var spoilt := FileAccess.open(vault.characters_dir()+"Bad.json",FileAccess.WRITE)
	spoilt.store_string("{ not a traveller")
	spoilt.close()
	var dreamt := {"gain":70,"day":20000,"today":70,"with":"Oak","beast":"rat"}
	var sleepers := {"met":{"Mara Oak":600},"asleep":{"Mara":dreamt,"Thorn":dreamt.duplicate(),"Wren":dreamt.duplicate(),"Bad":dreamt.duplicate()},"fallow":{"Mara":{"rest":30.0,"lies":5.0},"Wren":{"rest":40.0,"lies":0.0}}}
	check(vault.keep_lucids(sleepers),"what they learned asleep")
	check(Admin.run(null,vault,"reset-ranks").begins_with("No such traveler") and Admin.run(null,vault,"reset-ranks Nobody").begins_with("No such traveler"),"it wants a name")
	check(ranks_of(vault,"Mara")>500,"and touches nobody without one")
	check(Admin.run(null,vault,"reset-ranks mara")=="Mara begins again without ranks." and ranks_of(vault,"Mara")==0 and ranks_of(vault,"Wren")>500,"one of them")
	check(gains(vault)==[0,70,70,70],"and what they learned asleep, but nobody else's: %s" % [gains(vault)])
	check(vault.lucids().fallow=={"Mara":{"rest":0.0,"lies":5.0},"Wren":{"rest":40.0,"lies":0.0}},"and what has yet to settle: %s" % [vault.lucids().fallow])
	check(Admin.run(null,vault,"reset-ranks Thorn")=="Thorn had no ranks.","somebody without any")
	check(gains(vault)==[0,0,70,70],"who may still have learned something asleep")
	check(Admin.run(null,vault,"reset-ranks Bad").begins_with("Could not read"),"and somebody who can't be read")
	var answer: String = Admin.run(null,vault,"reset-ranks everyone")
	check(answer.begins_with("Without ranks again: 1. Had none: 2.") and "keep theirs: Bad" in answer,"everybody else: "+answer)
	check(ranks_of(vault,"Wren")==0,"Wren too")
	check(gains(vault)==[0,0,0,70] and vault.lucids().met=={"Mara Oak":600.0},"asleep or awake, and they still know each other")
	check(vault.lucids().fallow.Wren.rest==0,"nor does anything settle for them")
	check(FileAccess.get_file_as_string(vault.characters_dir()+"Bad.json")=="{ not a traveller","and what can't be read is left as it was")
	# What was before can be had back.
	var zips := Array(DirAccess.get_files_at(vault.path("backups"))).filter(func(f): return "ranks" in f)
	check(zips.size()==1 and zips[0] in answer,"after a backup: %s" % [zips])
	var zip := ZIPReader.new()
	check(zip.open(vault.path("backups/"+zips[0]))==OK,"which opens")
	var old = JSON.parse_string(zip.read_file("characters/Wren.json").get_string_from_utf8())
	zip.close()
	check(old is Dictionary and old.practice>1000,"with everybody's ranks in it")
	check(Vault.reserved("Everyone"),"nobody can be called Everyone")
	vault.release()

func gains(vault) -> Array:
	return ["Mara","Thorn","Wren","Bad"].map(func(who): return int(vault.lucids().asleep[who].gain))

func ranks_of(vault,who: String) -> int:
	var b = Admin.opened(vault,who)
	return b.ranks() if b else -1

func in_the_settings():
	var s = Settings.new()
	check(s.load_from("user://amulet-server.cfg")=="" and s.values.beta_bonus==1,"it is off unless a host says so")
	check("beta_bonus" in FileAccess.get_file_as_string("user://amulet-server.cfg"),"and stands in the file")
	for pair in [[25,true],[1,true],[Settings.MOST_BONUS,true],[0,false],[-3,false],[Settings.MOST_BONUS+1,false],["\"lots\"",false]]:
		var f := FileAccess.open("user://amulet-server.cfg",FileAccess.WRITE)
		f.store_string("[server]\nbeta_bonus=%s\n" % [pair[0]])
		f.close()
		var problem: String = Settings.new().load_from("user://amulet-server.cfg")
		check((problem=="")==pair[1] and (pair[1] or "beta_bonus" in problem),"beta_bonus=%s: %s" % [pair[0],problem])
	# A server from before has no such line, and goes on as it did.
	var f := FileAccess.open("user://amulet-server.cfg",FileAccess.WRITE)
	f.store_string("[server]\nmax_players=8\n")
	f.close()
	s = Settings.new()
	check(s.load_from("user://amulet-server.cfg")=="" and s.values.beta_bonus==1 and s.values.max_players==8,"without the line nothing changes")
