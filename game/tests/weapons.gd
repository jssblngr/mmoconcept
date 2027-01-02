# What is in the hand and what that does to a blow (weapons.gd, data/weapons.json).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/weapons.gd
extends SceneTree

const Duel = preload("res://tests/duel.gd")
const Encounter = preload("res://encounter.gd")
const Weapons = preload("res://weapons.gd")
const Training = preload("res://training.gd")
const Player = preload("res://player.gd")
const Book = preload("res://wardrobe.gd")
const Services = preload("res://services.gd")
const DT := 1.0/60
var failures := 0

func check(ok: bool,label: String):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	blows()
	heavy()
	training()
	hands()
	saves()
	seen()
	shop()
	served()
	await keys()
	print("Weapon failures ",failures)
	quit(1 if failures else 0)

# Somebody facing one creature that takes a lot and does nothing.
func bout(id: String,sits:=1.0,kind:="shingle_crab") -> Encounter:
	var e := Encounter.new(Duel.arena(),false)
	e.archery = preload("res://archery.gd").new()
	Training.apply(e.player,"Traveller",{"Endurance":0,"Poise":0})
	Weapons.apply(e.player,id,sits)
	e.player.miss = 0.0
	# A hand just good enough for it: nothing glances off and nothing is doubled.
	e.player.hand = Encounter.FORMS[kind].lesson
	e.player.bonus_hit = 0.0
	e.player.recovery = 1000.0
	var s := Encounter.Creature.new(Encounter.FORMS[kind],Vector2(0,1.0))
	s.health = 1000
	s.cooldown = 1e9
	e.add(s)
	e.engaged = s
	return e

# Steps until so many seconds are over, with nobody moving. Returns when each
# whole blow was taken.
func swing(e: Encounter,seconds: float) -> Array:
	var s = e.actors[0]
	var out := []
	for i in roundi(seconds/DT):
		var hp: int = s.health
		e.prepare(Vector2.ZERO,false,DT)
		e.engaged = s
		e.strike()
		if s.health<hp:
			out.append([i,hp-s.health])
	return out

func total(took: Array) -> int:
	return took.reduce(func(sum,x): return sum+x[1],0)

func blows():
	var sword := swing(bout("Sword"),17.0)
	check(sword.size()==20 and total(sword)==20 and sword[1][0]-sword[0][0]==51,"a sword is what it always was (%d, %d)" % [sword.size(),total(sword)])
	var plain := Player.new()
	Weapons.apply(plain,"Sword")
	check(plain.interval==Player.INTERVAL and plain.swing_cost==Player.COST and plain.force==1.0 and not plain.heavy and plain.lag==0.0,"to the last number")
	var dagger := bout("Dagger")
	var cuts := swing(dagger,17.0)
	check(absi(total(cuts)-17)<=1 and cuts.all(func(c): return c[1]==1),"a dagger makes a whole blow of two (%d)" % total(cuts))
	check(dagger.player.swing_cost==16.0 and dagger.player.shot_cost==31.0,"and costs half, but an arrow doesn't")
	Weapons.apply(dagger.player,"Dagger")
	Weapons.apply(dagger.player,"Dagger")
	check(dagger.player.swing_cost==16.0,"however often it is worked out")

func heavy():
	var e := bout("Maul",1.0,"bristleback")
	var took := swing(e,17.0)
	check(total(took)==20 and took[0][0]==roundi(.42/DT) or absi(took[0][0]-roundi(.42/DT))<=1,"a maul comes down late and hard (%s)" % [took])
	check(absi(took[1][0]-took[0][0]-102)<=1,"and takes its time")
	check(total(swing(bout("Maul"),17.0))==26,"more on a shell")
	check(e.player.heavy and not e.player.hilt,"it is a heavy blow")
	# On its way down when what it was meant for goes.
	e = bout("Maul")
	swing(e,.2)
	check(e.player.raised==e.actors[0] and e.actors[0].health==1000,"on its way down")
	var spent: float = e.player.cooldown
	e.actors[0].point = Vector2(0,9)
	for i in 30:
		e.prepare(Vector2.ZERO,false,DT)
		e.engaged = null
		e.strike()
	check(e.actors[0].health==1000 and e.player.raised==null and spent>1.0 and e.events.back().contains("nothing"),"it falls on nothing (%s)" % [e.events])
	# Changing in the middle of it is no way to strike sooner.
	e = bout("Maul")
	swing(e,.2)
	Weapons.apply(e.player,"Dagger")
	Weapons.change(e.player)
	took = swing(e,3.0)
	check(e.player.raised==null and took[0][0]>=roundi(1.4/DT),"nobody strikes sooner for having changed (%s)" % [took.slice(0,1)])
	e = bout("Sword")
	Weapons.change(e.player)
	check(absi(swing(e,2.0)[0][0]-roundi(Weapons.CHANGING/DT))<=1,"and it takes a moment")
	# Whoever falls lets go of it.
	e = bout("Maul")
	swing(e,.2)
	e.player.health = .1
	for i in 20:
		if e.player.health>0:
			e.bite(e.actors[0],Vector2(0,1))
	check(e.player.health>0 or e.player.raised==null,"nobody strikes lying down")

func training():
	var none := {"Endurance":0,"Poise":0}
	check(Weapons.fit("Dagger",none)==1.0 and Weapons.fit("Sword",none)==1.0 and Weapons.fit("Maul",none)<0,"a maul asks for something")
	var some := {"Endurance":0,"Poise":0,"Force":Training.threshold(20)}
	var enough := {"Endurance":0,"Poise":0,"Force":Training.threshold(40)}
	check(absf(Weapons.fit("Maul",some))<.01 and Weapons.fit("Maul",enough)==1.0,"half of it, and all of it")
	check(Weapons.fit("Maul",{"Endurance":0,"Poise":0,"Force":Training.threshold(90)})==1.0,"more adds nothing")
	check(Weapons.fit("Maul",some,{"Force":10})>Weapons.fit("Maul",some) and Weapons.fit("Maul",some,{"Force":-5})<0,"and birth counts, both ways")
	for people in Training.PEOPLES.born:
		check(Weapons.fit("Short",none,Training.PEOPLES.born[people])==1.0,"a short sword is for a %s too" % people)
	var badly := bout("Maul",0.0).player
	var well := bout("Maul").player
	check(badly.interval>well.interval and badly.force<well.force and badly.swing_cost>well.swing_cost and badly.awry>0 and well.awry==0,"badly is worse in every way")
	check(is_equal_approx(bout("Maul",.5).player.awry,badly.awry*.5),"and evenly less so")

func bound(e: Encounter,file:="") -> Book:
	var b := Book.new()
	b.file = file
	b.bind(e)
	return b

func hands():
	var e := bout("Sword")
	var b := bound(e)
	b.profession = "Healer"
	b.bag["torch"] = 1
	b.hold("torch","Left")
	check(b.lend("Maul",false).contains("ground") and b.wielded()=="Sword" and b.worn.Left=="torch","too much for them, and nothing changes")
	b.lend("Maul",true)
	check(b.wielded()=="Maul" and b.worn.Left=="" and b.bag.has("torch") and e.player.lag>0,"both hands")
	b.show_stone(true)
	check(b.wielded()=="Sword" and b.stone and e.player.lag==0.0,"an ember, and the maul is put by")
	b.lend("Maul",true)
	check(not b.stone,"or the other way round")
	b.hold("torch","Left")
	check(b.wielded()=="Sword" and b.worn.Left=="torch","so with a torch")
	b.lend("Dagger",true)
	check(b.wielded()=="Dagger" and b.worn.Left=="torch","a dagger leaves a hand for it")
	b.lend("Maul",true)
	b.add(b.fight.archery.LOAN)
	b.take_tool("practice_bow")
	check(b.wielded()=="Sword" and e.archery.bow,"or a bow")
	# Bram's hilt goes on what is held in one hand.
	b.put_by()
	b.visits.append("weighted_hilt")
	b.apply_training()
	check(e.player.hilt and e.player.heavy,"a heavy hilt makes heavy blows")
	var cost: float = e.player.swing_cost
	b.lend("Maul",true)
	check(not e.player.hilt and e.player.heavy,"a maul has none, and makes them all the same")
	var bare: float = e.player.swing_cost
	b.worn.Neck = "marrows_claw"
	b.apply_training()
	check(is_equal_approx(e.player.swing_cost,bare*Book.Named.heavy_balance(b.worn)) and e.player.swing_cost<bare,"and the claw eases it")
	b.worn.Neck = ""
	b.lend("Sword",true)
	check(b.lent=="" and is_equal_approx(e.player.swing_cost,cost),"and it is on the sword again")

func saves():
	var b := bound(bout("Sword"),"user://arms.json")
	b.voyage = Book.embark()
	b.land("human_m")
	check(b.fight.player.force==.5 and b.fight.player.interval==.5,"a dagger from the first step ashore")
	b.lend("Maul",true)
	b.fight.player.cooldown = 1.6
	check(b.save(),"saved with a maul on their shoulder")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	check(data.blade=="Dagger" and not JSON.stringify(data).contains("Maul") and data.version==preload("res://archive.gd").NEWEST,"nothing of it is kept")
	var again := bound(bout("Sword"))
	check(again.restore("user://arms.json") and again.wielded()=="Dagger" and again.fight.player.force==.5 and again.fight.player.interval==.5,"a newcomer's dagger is one")
	# Before 23 it was a picture of a dagger, and struck as a sword does.
	data.version = 22
	preload("res://tests/places.gd").before_burning(data)
	data.worn.erase("Gloves")      # which nobody had a place for before 30
	var file := FileAccess.open("user://older.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var old := bound(bout("Sword"))
	check(old.restore("user://older.json") and old.blade=="Sword" and old.fight.player.force==1.0,"whoever is here already keeps what they strike with")
	check(old.save() and bound(bout("Sword")).restore("user://older.json"),"and goes on keeping it")

func seen():
	var b := bound(bout("Sword"))
	b.blade = "Dagger"
	b.apply_training()
	b.lent = ""
	var view: Dictionary = b.view()
	var client := bound(bout("Sword"))
	client.restore_view(view)
	check(client.fight.player.interval==.5 and client.fight.player.swing_cost==16.0 and client.fight.player.shot_cost==31.0,"a client is told how long a swing takes and what it costs")
	check(client.lend("Maul",true)=="" and client.wielded()=="Dagger","and can't help itself to anything")
	check(not JSON.stringify(view).contains("force") and not JSON.stringify(view).contains("lent"),"and nothing more")

# For sale at the fort, and for more in Pebblewick.
func shop():
	var sold: Dictionary = Weapons.of("Short").sold
	check(sold.armourer.price==40 and sold.fletcher.price==100,"forty where it is made, a hundred over the road")
	for id in Weapons.OWNED:
		check(id=="Short" or Weapons.of(id).sold.is_empty(),"nobody sells a %s" % id)
	check(Weapons.of("Maul").sold.is_empty(),"nor a maul")
	for who in sold:
		var b := bound(bout("Sword"))
		b.voyage = Book.embark()
		b.land("human_m")
		b.glints = sold[who].price-1
		var had := b.glints
		check(Services.reply(b,who,"Short",true).message==sold[who].short and b.arms==["Dagger"] and b.glints==had,"one glint short, at %s" % who)
		check(Services.reply(b,"quay","Short",true).get("message","")!=sold[who].thanks and b.arms==["Dagger"],"and Tarn has none")
		b.glints += 1
		# Linnet says first what it is and what it isn't (0.122). Said once, and nothing is paid.
		if sold[who].first:
			check(Services.reply(b,who,"Short",true).message==sold[who].first and b.arms==["Dagger"] and b.glints==had+1,"%s says what it is good for" % who)
		check((sold[who].first!="")==(who=="fletcher"),"which Linnet does, at more than twice the price")
		check(Services.reply(b,who,"Short",true).message==sold[who].thanks and b.arms==["Dagger","Short"] and b.glints==0,"bought from %s" % who)
		var p = b.fight.player
		check(b.wielded()=="Short" and p.force==.75 and p.interval==.65 and is_equal_approx(p.drawing,.3) and not p.heavy,"and in hand, quickly")
		b.glints = 500
		check(Services.reply(b,who,"Short",true).message.contains("already") and b.glints==500 and b.arms.size()==2,"one is enough")
		check(b.draw("Dagger") and is_equal_approx(p.drawing,Weapons.CHANGING) and p.force==.5,"back to the dagger, in its own time")
		check(not b.draw("Dagger") and not b.draw("Maul") and not b.draw("Sword"),"nothing they haven't got")
		# With their hands full of other things.
		b.hold("torch","Right")
		check(b.draw("Short") and b.worn.Left=="torch" and b.worn.Right=="","the light goes over")
		b.add(b.fight.archery.LOAN)
		b.take_tool("practice_bow")
		check(b.draw("Short") and not b.fight.archery.bow and b.blade=="Short","and a bow goes away")
		b.file = "user://bought.json"
		check(b.save(),"saved")
		var again := bound(bout("Sword"))
		check(again.restore(b.file) and again.arms==["Dagger","Short"] and again.blade=="Short" and again.fight.player.force==.75,"and they have both when they come back")
	# What a spoilt or a strange record says.
	check(Book.armoury(["Short","Short","Spoon",3,"Maul"],"Sword")==["Sword","Short"],"only what there is, once each")
	check(Book.armoury(null,"Dagger")==["Dagger"],"and always the one in hand")

# In a shared world the server says, and others see it.
func served():
	var motion = preload("res://motion.gd").new()
	var w = preload("res://world.gd").new(motion,"user://armed")
	w.join("Mara",2)
	w.join("Thorn",3)
	var g = w.people.Mara
	g.book.blade = "Dagger"
	g.book.arms = ["Dagger"]
	w.action(g,1,"arm","","Short")
	w.action(g,2,"arm","","Maul")
	w.action(g,3,"arm","","Sword")
	check(g.book.blade=="Dagger","asking for what isn't theirs brings nothing")
	g.book.arms.append("Short")
	w.action(g,4,"arm","","Short")
	check(g.book.blade=="Short" and g.fight.player.drawing>0,"and for what is, brings it")
	var row: Array = w.row_of("Mara")
	var Protocol = preload("res://protocol.gd")
	for n in 8:
		var s := StreamPeerBuffer.new()
		if row.is_empty():
			break
		row[33] = n
		row[27] = "torch"
		row[28] = ""
		Protocol.put_row(s,row,w.habitat.actors)
		s.seek(0)
		var got: Array = Protocol.get_row(s,preload("res://encounter.gd").index_of_ids(w.habitat.actors))
		check(got[33]==n and got[27]=="torch" and got[28]=="","told as weapon %d (%s)" % [n,got[33]])
	check(Weapons.at(7)=="Sword" and Weapons.at(Weapons.place("Short"))=="Short","and an unknown one is a sword")
	var Picture = preload("res://picture.gd")
	var look: PackedByteArray = Picture.look_of(g)
	var read := StreamPeerBuffer.new()
	read.data_array = look
	check(preload("res://album.gd").read_look(read)[33]==Weapons.place("Short"),"others see it too")

func keys():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		check(is_equal_approx(scene.fight.player.force,.5),"the dagger is one aboard too")
		scene.try_weapon(false)
		check(scene.book.lent=="","and there is nothing to try there")
		scene.disembark()
	var had := []
	for i in 4:
		scene.dev.use("weapon")
		had.append(scene.book.wielded())
		check(scene.hero.weapon==scene.book.wielded() and scene.panel.actor.weapon==scene.hero.weapon,"both pictures show it: "+scene.hero.weapon)
		scene.fight.player.cooldown = 0.0
		for step in 3:
			scene.present(Vector2.ZERO,DT)
		check((scene.hero.made!=null and scene.hero.made.visible)==scene.hero.Moves.MODELS.has(scene.hero.weapon) or scene.hero.reach.has("Sword"),"in the hand: "+scene.hero.weapon)
	had.sort()
	check(had==["Dagger","Maul","Short","Sword"],"it goes round them all (%s)" % [had])
	# The number of the sword goes to the other one, once there is one.
	scene.book.lent = ""
	scene.book.blade = "Dagger"
	scene.book.arms = ["Dagger"]
	scene.bar.Deeds.use(scene,"sword")
	check(scene.book.blade=="Dagger" and not scene.book.other_arm() and scene.book.sheathed,"nothing to change for, so it goes away")
	scene.bar.Deeds.use(scene,"sword")
	check(not scene.book.sheathed,"and comes out again")
	scene.book.arms = ["Dagger","Short"]
	scene.bar.Deeds.use(scene,"sword")
	check(scene.book.blade=="Short" and scene.hero.weapon=="Short","1, and there is the other")
	check(scene.bar.Deeds.note(scene,"sword").contains("dagger"),"and it says which comes next")
	scene.panel.act(["Dagger","arm"])
	check(scene.book.blade=="Dagger","or from the page")
	# Online it does nothing at all.
	scene.net = Link.new()
	scene.try_weapon(false)
	var was: String = scene.book.wielded()
	scene.try_weapon(false)
	check(scene.book.wielded()==was and scene.net.sent.is_empty(),"nor sends anything")
	scene.net.free()
	scene.net = null
	scene.queue_free()
	await process_frame

class Link extends Node:
	var online := true
	var others := {}
	var sent := []
	func send(verb: String,id:="",key:=""):
		sent.append([verb,id,key])
