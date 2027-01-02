# Mab by the halfway fire, and a Fighter's ember (0.80, coal.gd, care.gd,
# training.gd bright). SPOILERS. Who may learn what, how bright an ember burns,
# what a dim one can and can't do, that a Healer mends exactly as before, going
# to ground, saves from before, and what is sent.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/halfway.gd
# How three Fighters with embers do beside two and a Healer is measured in
# docs/teachers.md, by tests/embers.gd.
extends "res://tests/ember.gd"

const Care = preload("res://care.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const OPEN := Vector2(1440,3925)

func run():
	w = World.new(Motion.new(),"user://halfway/")
	w.habitat.only([])
	w.clock.running = false
	w.weather.start(w.clock,["weather=clear"])
	glass = w.glass
	w.join("Mara",1)
	w.join("Thorn",2)
	brightness()
	as_before()
	mab()
	asking()
	mending()
	spirit()
	lifting()
	going_dark()
	keeping()
	sending()
	print("Halfway failures ",failures)
	quit(1 if failures else 0)

func near(a: float,b: float,by:=.005) -> bool:
	return absf(a-b)<=by

# Somebody of that calling, with so many ranks of each.
func be(g,role: String,ranks: Dictionary,lit:=false):
	fresh(g)
	g.book.dark = false
	g.book.heard = {}
	g.book.profession = role
	g.book.lessons = {"Endurance":0,"Poise":0}
	g.book.practice = 0
	for skill in ranks:
		g.book.lessons[skill] = Training.threshold(ranks[skill])
		g.book.practice += g.book.lessons[skill]
	g.book.materials = {}
	g.book.starts = {}
	g.book.reserve = 0
	g.book.focus = ""
	g.book.exhausted = ""
	if lit:
		g.book.visits.append(Coal.LIT)
	g.book.apply_training()
	if role=="Healer" or lit:
		g.book.show_stone(true)
	var p = g.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	g.fight.care.release()
	g.fight.care.self_active = false

func made(role: String,ranks: Dictionary):
	var e := Encounter.new()
	var xp := {}
	for skill in ranks:
		xp[skill] = Training.threshold(ranks[skill])
	Training.apply(e.player,role,xp)
	return e.player

# ------------------------------------------------------------ how bright

func brightness():
	# How it goes on from there is in tests/turning.gd. Since anybody can learn to heal it is
	# next to nothing until most of what they know is healing (the creator's wish).
	check(near(made("Fighter",{"Force":200,"Tending":80}).ember,.017,.005),"two hundred of fighting and eighty of Tending: a glimmer (%.3f)" % made("Fighter",{"Force":200,"Tending":80}).ember)
	check(near(made("Healer",{"Mending":300,"Watch":100}).ember,.965,.011),"a Healer who keeps watch as well: nearly all of it (%.3f)" % made("Healer",{"Mending":300,"Watch":100}).ember)
	check(made("Fighter",{"Force":80,"Endurance":50}).ember==0,"no Tending, no warmth")
	check(made("Fighter",{}).ember==0 and made("Healer",{}).ember==1,"nor for a new Fighter, and all of it for a new Healer")
	check(made("Healer",{"Endurance":300,"Fitness":7}).ember==1,"what belongs to nobody’s path dims nothing")
	var last := 0.0
	for n in [1,5,20,60,150,600]:
		var now: float = made("Fighter",{"Force":100,"Poise":50,"Tending":n}).ember
		check(now>last and now<.25,"it grows with every rank of Tending, %d: %.3f" % [n,now])
		last = now
	# Every lesson belongs somewhere, and no two places.
	for skill in Training.HEALING:
		check(skill not in Training.FIGHTING,"%s is one or the other" % skill)
	for skill in ["Watch","Tending"]:
		check(skill not in Training.HEALING and skill not in Training.FIGHTING,"%s is both" % skill)
		check(Training.teacher("Fighter",skill)=="halfway" and Training.teacher("Healer",skill)=="halfway","and Mab’s, for everybody")
	# Who has chosen may learn from the other side too, and pays for it (turning.gd). Nobody
	# does before.
	for skill in Training.HEALING:
		check(Training.teacher("Fighter",skill)==Training.teacher("Healer",skill) and Training.teacher("Traveller",skill)=="","a Fighter learns %s where a Healer does, and a Traveller nowhere" % skill)

# Whatever a Healer could learn until now, they mend as they did.
func as_before():
	var kinds := Training.HEALING+["Endurance","Fitness"]
	var dice := RandomNumberGenerator.new()
	dice.seed = 78
	for i in 60:
		var ranks := {}
		for skill in kinds:
			if dice.randf()<.5:
				ranks[skill] = dice.randi_range(1,200)
		var p = made("Healer",ranks)
		check(p.ember==1 and p.self_rate==Training.MENDING.own and p.self_cost==Training.MENDING.own_spends,"a Healer’s ember is whole: %s" % [ranks])
	var a = w.people.Mara
	var b = w.people.Thorn
	be(a,"Healer",{"Kindling":40,"Mending":30})
	be(b,"Fighter",{"Force":30})
	b.fight.player.health = 40
	var spent: float = a.fight.player.spirit
	var had: float = b.fight.player.health
	a.fight.motion.point = OPEN
	b.fight.motion.point = OPEN+Vector2(.8,0)
	check(a.fight.care.transfer(a.fight,b.fight,.5),"a Healer mends")
	check(near(b.fight.player.health-had,a.fight.player.ally_rate*.5,1e-6) and near(spent-a.fight.player.spirit,a.fight.player.ally_rate*.5*a.fight.player.ally_cost,1e-6),"as fast and for as much as ever")

# ------------------------------------------------------------ Mab

func mab():
	var g = w.people.Mara
	at_hour(10)
	for role in ["Traveller","Fighter","Healer"]:
		be(g,role,{"Fitness":7})
		var hello := meet(g,"halfway")
		check("Watch" in keys(hello) and "Tending" in keys(hello),"Mab has both for a %s: %s" % [role,keys(hello)])
		check(act(g,"answer","halfway","Tending").get("message","")==Training.COURSES.halfway.lines.gives and g.book.materials.has("Tending"),"and gives it in her own way")
		check(act(g,"answer","halfway","Watch").get("message","")==Training.COURSES.halfway.lines.gives and g.book.materials.has("Watch"),"both, if they like")
	for line in Training.COURSES.halfway.lines.values()+Training.COURSES.halfway.remarks.map(func(r): return r[1]):
		check("train" not in line.to_lower() and not digits.search(line),"she never calls it training: "+line)
	# What it is good for, only from somebody who carries one.
	be(g,"Fighter",{"Force":10})
	meet(g,"halfway")
	check(act(g,"answer","halfway","alone").get("message","")!=Training.COURSES.halfway.lines.alone,"not to somebody without an ember")
	be(g,"Fighter",{"Force":10},true)
	meet(g,"halfway")
	check(act(g,"answer","halfway","alone").get("message","")==Training.COURSES.halfway.lines.alone,"what is it good for?")
	# Her lessons are worth something to a Fighter, and never cost them their hand.
	for skill in ["Watch","Tending"]:
		for start in [{},{"Force":20,"Aim":20},{"Force":100,"Aim":80,"Fitness":7},{"Endurance":60,"Force":40}]:
			var before := -INF
			for n in [0,1,5,20,80,300]:
				var ranks: Dictionary = start.duplicate()
				ranks[skill] = n
				var hand: float = made("Fighter",ranks).hand
				check(hand>=before-1e-6,"no Fighter’s hand sinks with %s, %d on %s" % [skill,n,start])
				before = hand

# ------------------------------------------------------------ Sella, the coal and the glass

func asking():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(11)
	be(g,"Fighter",{"Force":30})
	meet(g,"care")
	var said := act(g,"answer","care","coal")
	check(said.message==Coal.DATA.sella.gives_fighter and g.book.coal==0 and not said.get("review",""),"a Fighter may ask for a coal")
	act(g,"answer","care","coal")
	check(g.book.coal==0,"and has one, not two")
	check(act(g,"answer","care","Healer").get("review","")=="" and g.book.profession=="Fighter","it isn’t a pledge")
	act(g,"answer","care","pledge Healer")
	check(g.book.profession=="Fighter","nor can it be made one")
	check(Coal.DATA.sella.waits[0] in meet(g,"care").message,"she asks after it")
	check(Coal.DATA.coal[0].title in Needs.pocket(g.book),"it is in the pocket")
	check(not g.book.stone and not g.book.show_stone(true),"and not in the hand")
	for i in Coal.enough():
		check(Coal.warm(g.book)==Coal.DATA.coal[i+1].feels,"it wakes, %d" % i)
	check(Coal.DATA.sella.ready in meet(g,"care").message,"awake")
	check(Coal.DATA.keeper.warm==meet(g,"keeper").message,"Cobb notices")
	act(g,"bye")
	clear_glass()
	g.book.coal = Coal.enough()
	at_hour(11)
	var t := 0.0
	while t<200 and not g.book.has_ember():
		stand(b,on_ring(glass.gleam),Lighthouse.GALLERY)
		stand(g,glass.centre+glass.spot())
		w.step()
		t += DT
	check(g.book.has_ember() and g.book.profession=="Fighter" and t>50,"the lighthouse lights it, and they stay a Fighter (%.0f s)" % t)
	check(g.book.stone and g.book.coal==Coal.NONE and not Coal.lit(g.book),"it is theirs at once")
	check(g.book.ember()==0,"and as good as cold")
	check(Coal.DATA.sella.grow in meet(g,"care").message,"Sella sees how small it is")
	check(act(g,"answer","care","low").get("message","")==Coal.DATA.sella.low,"and knows who could help")
	check("Mab" in Coal.DATA.sella.low,"by name")
	check(Coal.DATA.sella.grow not in meet(g,"care").message,"she says it once")
	g.book.lessons.Mending = Training.threshold(60)
	g.book.apply_training()
	check(g.book.ember()>Coal.BRIGHT and Coal.DATA.sella.grown in meet(g,"care").message,"and is proud of it later")
	check(act(g,"answer","care","coal").get("message","") not in [Coal.DATA.sella.gives_fighter,Coal.DATA.sella.waits[0]] and g.book.coal==Coal.NONE,"one each")
	# A Traveller who had begun with her and then becomes a Fighter keeps it.
	fresh(b)
	b.book.lessons = {"Fitness":Training.threshold(7),"Force":Training.threshold(30)}
	b.book.practice = 100000
	b.book.coal = 3
	b.book.reviewing = "Fighter"
	check(b.book.choose("Fighter") and b.book.coal==3 and Coal.carried(b.book),"a coal outlasts the pledge")
	fresh(b)
	b.book.visits.append(Coal.LIT)
	b.book.reviewing = "Fighter"
	check(b.book.choose("Fighter") and b.book.has_ember(),"and so does an ember")
	clear_glass()

# ------------------------------------------------------------ mending

func side_by_side(g,b):
	stand(g,OPEN)
	stand(b,OPEN+Vector2(.8,0))

func mending():
	var g = w.people.Mara
	var b = w.people.Thorn
	be(b,"Fighter",{"Force":30})
	# With an ember, and nothing learned.
	be(g,"Fighter",{"Force":60},true)
	b.fight.player.health = 40
	side_by_side(g,b)
	var spirit: float = g.fight.player.spirit
	for i in int(2/DT):
		w.steer(g,g.sequence+1,Vector2(1,0),true)
		w.step()
	check(b.fight.player.health==40 and g.fight.player.spirit==spirit,"a Fighter without Tending mends nobody")
	g.halt()
	g.fight.player.health = 30
	act(g,"mend","","on")
	check(not g.fight.care.self_active,"nor themselves")
	# With Tending, slower than a Healer who knows as much, and for more.
	var ranks := {"Force":40,"Mending":40,"Tending":20}
	be(g,"Fighter",ranks,true)
	var p = g.fight.player
	check(p.ember>.15 and p.ember<.35,"a small ember, half and half (%.2f)" % p.ember)
	b.fight.player.health = 40
	check(g.fight.care.transfer(g.fight,b.fight,.5),"which mends")
	check(near(b.fight.player.health-40,p.ally_rate*p.ember*.5,1e-6),"as much slower as it is dimmer")
	check(near(p.spirit_max-p.spirit,p.ally_rate*.5*p.ally_cost,1e-6),"for as much Spirit a second as a bright one")
	# Anybody: a Healer, and somebody with an ember of their own.
	for other in [["Healer",{"Kindling":10},false],["Fighter",{"Tending":10,"Force":10},true]]:
		be(b,other[0],other[1],other[2])
		p.spirit = p.spirit_max
		b.fight.player.health = 40
		side_by_side(g,b)
		for i in int(1.5/DT):
			w.steer(g,g.sequence+1,Vector2(1,0),true)
			w.step()
		check(b.fight.player.health>41,"an ember warms anybody, a %s with one (%.1f)" % [other[0],b.fight.player.health])
		g.halt()
	# Not one that is put away.
	g.book.show_stone(false)
	b.fight.player.health = 40
	for i in int(1.5/DT):
		w.steer(g,g.sequence+1,Vector2(1,0),true)
		w.step()
	check(b.fight.player.health==40,"but not from a pocket")
	g.halt()

func spirit():
	var g = w.people.Mara
	var ranks := {"Force":60,"Tending":300}
	be(g,"Fighter",ranks,true)
	var p = g.fight.player
	check(p.spirit_rate==Training.SPIRIT.returns,"a Fighter’s Spirit comes back as everybody’s does (%.2f)" % p.spirit_rate)
	check(made("Fighter",{"Tending":5}).spirit_rate==made("Fighter",{"Tending":500}).spirit_rate,"however much they have learned")
	var healer = made("Healer",{"Mending":60,"Tending":300})
	check(healer.spirit_rate>5*p.spirit_rate,"a Healer’s hurries (%.2f)" % healer.spirit_rate)
	p.spirit = 0
	p.quiet = 0
	for i in int(10/DT):
		g.fight.care.advance(p,DT)
	check(near(p.spirit,Training.SPIRIT.returns*10,.05),"ten seconds of it (%.2f)" % p.spirit)
	# Their own wounds: dearer than a Healer's, dim or bright.
	p.health = 30
	p.spirit = 50
	g.fight.care.last_amount = 0
	g.fight.care.mend_self(g.fight,1.0)
	var mended: float = p.health-30
	var paid: float = 50-p.spirit
	check(near(mended,Training.EMBER.own*p.self_speed*p.ember,1e-6),"their own wounds close slowly (%.2f)" % mended)
	check(near(paid/mended,Training.EMBER.own_spends/p.ember,1e-6) and paid/mended>Training.MENDING.own_spends*2,"and dearly (%.2f Spirit for each)" % (paid/mended))

# ------------------------------------------------------------ lifting somebody

func lifting():
	var g = w.people.Mara
	var b = w.people.Thorn
	var raise := func(ranks: Dictionary,blow: float) -> bool:
		be(g,"Fighter",ranks,true)
		be(b,"Fighter",{"Force":30})
		side_by_side(g,b)
		b.fight.player.health = 0
		b.fight.player.blow = blow
		b.fight.player.lain = 0
		for i in int(3/DT):
			w.steer(g,g.sequence+1,Vector2(1,0),true)
			w.step()
			if b.fight.player.health>0:
				break
		g.halt()
		return b.fight.player.health>0
	check(made("Fighter",{"Force":100,"Tending":20}).raise_depth==0,"too dim to lift anybody")
	check(not raise.call({"Force":100,"Tending":20},6.0),"not even from a light fall")
	check(not raise.call({"Force":20,"Tending":100},6.0),"nor with a hundred lessons of Mab’s")
	check(raise.call({"Force":30,"Mending":60},6.0),"a third of the way to bright, a light fall")
	check(not raise.call({"Force":30,"Mending":60},40.0),"but not a deep one")
	for n in [60,200,900]:
		check(made("Fighter",{"Tending":n}).raise_depth==0,"Mab’s lessons alone raise nobody, %d" % n)
	var both = made("Healer",{"Kindling":100,"Mending":100,"Raising":20,"Watch":50})
	check(both.raise_depth>Training.RAISING.light,"a Healer who keeps watch still can")

# ------------------------------------------------------------ gone dark

func going_dark():
	var g = w.people.Mara
	var b = w.people.Thorn
	be(g,"Fighter",{"Force":30,"Tending":30},true)
	be(b,"Healer",{"Kindling":10})
	fall(g)
	check(g.book.dark and g.book.ember()==0 and g.book.has_ember(),"going to ground puts out a Fighter’s ember")
	check(not g.fight.care.equipped(g.book),"and then it mends nobody")
	check(Coal.DATA.sella.dark in meet(g,"care").message,"Sella knows")
	act(g,"bye")
	stand(g,OPEN)
	b.fight.player.health = b.fight.player.vitality
	press(b,g,3.0)
	check(not g.book.dark and g.book.ember()>0,"a Healer’s lights it again")
	be(g,"Fighter",{"Force":30})
	fall(g)
	check(not g.book.dark,"a Fighter without one has nothing to go out")

# ------------------------------------------------------------ saves

func keeping():
	var g = w.people.Mara
	be(g,"Fighter",{"Force":30,"Tending":30},true)
	var kept: Dictionary = g.book.record()
	check(kept.version==preload("res://archive.gd").NEWEST and g.book.save() and g.book.archive.read(g.book.file,Book.ITEMS,Book.LESSONS).version==float(preload("res://archive.gd").NEWEST),"it is saved")
	var again := reread(kept)
	check(again.has_ember() and again.stone and again.level("Tending")==30 and near(again.ember(),g.book.ember(),1e-6),"and comes back as bright")
	kept.dark = true
	check(reread(kept).dark,"or as dark")
	# Before there was any of this.
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.book.file))
	var old := on_disk.duplicate(true)
	old.version = 23.0
	preload("res://tests/places.gd").before_burning(old)
	old.worn.erase("Gloves")      # which nobody had a place for before 30
	old.stone = false
	check(g.book.archive.valid(old,Book.ITEMS,Book.LESSONS),"a save from before opens")
	check(not reread(old).has_ember(),"and no Fighter had an ember then")
	old.stone = true
	check(not g.book.archive.valid(old,Book.ITEMS,Book.LESSONS),"nor one in the hand")
	var without := on_disk.duplicate(true)
	without.visits = without.visits.filter(func(id): return id!=Coal.LIT)
	check(not g.book.archive.valid(without,Book.ITEMS,Book.LESSONS),"nor now, without having lit one")
	be(g,"Healer",{"Kindling":30,"Mending":30})
	var healer: Dictionary = g.book.record()
	healer.version = 23
	preload("res://tests/places.gd").before_burning(healer)
	healer.worn.erase("Gloves")
	var same := reread(healer)
	check(same.profession=="Healer" and same.stone and same.ember()==1 and same.fight.player.spirit_rate==g.fight.player.spirit_rate,"a Healer from before is as they were")
	var walked := reread(healer.merged({"profession":"Traveller","stone":false,"visits":["care",Coal.LIT]},true))
	check(Coal.lit(walked),"and a Traveller’s lit coal is still lit")

# ------------------------------------------------------------ what others are told

func sending():
	var g = w.people.Mara
	var b = w.people.Thorn
	be(b,"Healer",{"Kindling":10})
	be(g,"Healer",{"Kindling":30})
	side_by_side(g,b)
	var size := func() -> int: return Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors).size()
	var row := func() -> Array: return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors),w.habitat.actors)[1].Mara
	var plain: int = size.call()
	check(row.call()[40]==1.0,"a bright ember is simply bright")
	be(g,"Fighter",{"Force":60,"Tending":60},true)
	side_by_side(g,b)
	check(size.call()==plain+1,"a dim one costs one byte (%d)" % (size.call()-plain))
	check(near(row.call()[40],g.fight.player.ember,.005) and row.call()[15]=="Fighter" and row.call()[16]==true,"and everybody sees how dim")
	be(g,"Fighter",{"Force":60})
	side_by_side(g,b)
	check(size.call()<=plain+1,"nobody else pays for it")
	be(g,"Fighter",{"Force":60,"Tending":60},true)
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(JSON.parse_string(JSON.stringify(g.book.view())))
	var had: float = g.book.ember()
	var view: Dictionary = g.book.view()
	# As the server really tells it (picture.gd), and what is made of it.
	var Picture = load("res://picture.gd")
	var Companion = load("res://companion.gd")
	var hears = load("res://album.gd").new()
	var told := func() -> Array:
		w.tick += Picture.ROUND
		g.changed = true
		var board = w.board()
		var parts: Array = w.picture(b,board)
		for card in w.introductions(b):
			hears.learn(card)
		var frame := []
		for part in parts:
			frame = hears.take(part,w.habitat.roster.places,"Thorn")
		return frame[1].Mara
	var seen: Array = told.call()
	check(seen[16] and near(seen[40],g.fight.player.ember,.005) and not Companion.holds_coal(seen),"a small ember in the hand, told in the short way too (%.2f)" % seen[40])
	g.book.show_stone(false)
	seen = told.call()
	check(not seen[16] and seen[40]==1.0,"nobody is told how bright one in a pocket is")
	g.book.show_stone(true)
	g.book.dark = true
	seen = told.call()
	check(seen[35] and Companion.holds_coal(seen),"gone dark, it is a coal again")
	be(g,"Fighter",{"Force":60,"Tending":60})
	g.book.coal = 3
	stand(g,glass.centre+Vector2(1,1))
	stand(b,glass.centre+Vector2(3,1))
	seen = told.call()
	check(seen[16] and Companion.holds_coal(seen) and not seen[35],"and so is one on its way, in the hall of the lighthouse")
	check(Companion.holds_coal(row.call()),"told in either way")
	be(g,"Healer",{"Kindling":10})
	stand(g,glass.centre+Vector2(1,1))
	seen = told.call()
	check(seen[16] and seen[40]==1.0 and not Companion.holds_coal(seen),"a Healer’s is whole")
	check(client.has_ember() and near(client.ember(),had,.006) and client.ember_title()=="Dim ember","their own client knows")
	check(not digits.search(str(view.get("coal",""))),"and no figure is shown")
