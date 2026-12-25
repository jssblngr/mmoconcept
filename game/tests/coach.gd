extends SceneTree

# Barrow on the road (0.70): nothing at all while nobody is near, a day like haul.gd's
# while somebody is, and what happens when he is stopped, bitten, raised or left there.
const Haul = preload("res://haul.gd")
const Coach = preload("res://coach.gd")
const Clock = preload("res://clock.gd")
const World = preload("res://world.gd")
const Folk = preload("res://folk.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Residents = preload("res://residents.gd")
const Content = preload("res://content.gd")
const Protocol = preload("res://protocol.gd")
const Care = preload("res://care.gd")
const Services = preload("res://services.gd")
const Dressing = preload("res://dressing.gd")
const DT := 1.0/60
var failures := 0
var checks := 0
var me: Dictionary = Residents.PEOPLE.carrier

func check(ok: bool,what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func _initialize():
	go()

func go():
	await process_frame
	Content.hint("no_bow")
	words()
	asked()
	kept()
	prices()
	a_day()
	turning()
	in_the_way()
	spoken_to()
	bitten()
	raised()
	no_farm()
	little()
	left()
	sent()
	the_fort()
	bandaged()
	bystander()
	await left_alone()
	print("Coach: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func fresh() -> World:
	var w := World.new(Motion.new(),"user://coach-test")
	w.clock.running = false
	w.coach.rng.seed = 5
	return w

func at(day: float,hour: float) -> float:
	return day+hour/24.0

# ---------------------------------------------------------------- words

func words():
	var lines := []
	for kind in Haul.PLAN.says:
		lines += Haul.PLAN.says[kind] if Haul.PLAN.says[kind] is Array else [Haul.PLAN.says[kind]]
	for id in Haul.PLAN.meets:
		check(Residents.PEOPLE.has(id),"%s is somebody" % id)
		for talk in Haul.PLAN.meets[id]:
			for line in talk:
				check(line[0] in [id,"carrier"],"who speaks: %s" % line[0])
				lines.append(line[1])
	for line in lines:
		for d in range(0,40,2):
			var said := Haul.words(line,d+.5)
			check(said.length()<=80 and "{" not in said and "}" not in said,"\"%s\" fits a bubble (%d)" % [said,said.length()])
	for d in range(0,60,2):
		var on := Haul.passengers(d)
		check(Haul.words("{Aboard}. And {odd}.",d+.3)==Haul.words("{Aboard}. And {odd}.",d+1.9),"on the way home he speaks of the same ones")
		check(Haul.words("{aboard}/{fewer}",d)==Haul.number(on.n)+"/"+Haul.number(on.n-3),"three got off")
	check(Haul.number(30)=="thirty" and Haul.number(31)=="thirty-one" and Haul.number(28)=="twenty-eight","numbers in words")

func asked():
	var mab := Haul.nearest(Vector2(3767,3866))
	var lines: Dictionary = Haul.PLAN.asked
	check(Haul.asked("halfway",{"s":mab-300,"out":true})==lines.halfway[1],"not at Mab's yet")
	check(Haul.asked("halfway",{"s":mab+300,"out":true})==lines.halfway[0].replace("{on}","east"),"been, and gone east")
	check(Haul.asked("halfway",{"s":mab-300,"out":false})==lines.halfway[0].replace("{on}","west"),"been, on his way home")
	check(Haul.asked("halfway",{"s":mab+300,"out":false})==lines.halfway[1],"nor on the way home yet")
	check(Haul.asked("chum",{"s":0.0,"out":true})==lines.chum[1] and Haul.asked("chum",{"s":900.0,"out":true})==lines.chum[0],"Chum sees him off")
	check(Haul.asked("sergeant",{"s":Haul.LENGTH,"out":true})==lines.sergeant[0] and Haul.asked("sergeant",{"s":900.0,"out":true})==lines.sergeant[1],"Rook sees him in")
	# Between them they know which stretch he is lying on.
	var told := {}
	for i in 60:
		var here := {"s":Haul.LENGTH*i/59.0,"out":true}
		var been := 0
		for id in ["chum","warden","halfway","tollkeeper","sergeant"]:
			been += int(Haul.asked(id,here)!=lines[id][1])
		told[been] = true
	check(told.size()==6,"six stretches: %s" % [told.keys()])

func kept():
	for wrong in [null,3,[],{},{"down":true},{"down":true,"out":true,"since":"x","s":3.0},{"down":false,"out":true,"since":1.0,"s":3.0},{"down":true,"out":true,"since":INF,"s":3.0},{"down":1,"out":true,"since":1.0,"s":3.0}]:
		check(Haul.read(wrong)=={},"nothing is made of %s" % [wrong])
	var short := {"since":4.5,"down":true,"s":99999.0,"out":false}
	check(Haul.read(JSON.parse_string(JSON.stringify(short)))=={"since":4.5,"down":true,"s":Haul.LENGTH,"out":false},"on the road, wherever that ends")
	short = {"since":4.5,"down":false,"s":10.0,"out":true,"raised":6.0,"more":1}
	check(Haul.read(short)=={"since":4.5,"down":false,"s":10.0,"out":true,"raised":6.0},"and no more than there should be")

func prices():
	check(Haul.dearer({},50.0)==0,"nothing is dearer while all is well")
	var fell := at(50,12)
	var short := {"since":fell,"down":true,"s":2000.0,"out":true}
	check(Haul.dearer(short,fell)==0 and Haul.dearer(short,fell+.99)==0,"nor on the first day")
	check(Haul.dearer(short,fell+1.01)==1 and Haul.dearer(short,fell+5.5)==5 and Haul.dearer(short,fell+300)==300,"a step for each day he lies there")
	short = {"since":fell,"down":false,"s":2000.0,"out":true,"raised":fell+3.2}
	var there := Haul.arrives(floorf(fell+3.2) if Haul.outward(fell+3.2) else floorf(fell+3.2)+1)
	check(there>fell+3.2 and there<fell+5.3,"he gets there within two days")
	check(Haul.dearer(short,there-.01)==3 and Haul.dearer(short,there+.01)==0,"it stays so until he comes in, and is over then")
	# Raised on a day out, after he should have been there: that load doesn't count.
	short.raised = Haul.arrives(52.0)+.01
	check(not Haul.mended(short,53.5) and not Haul.mended(short,Haul.arrives(54.0)-.01) and Haul.mended(short,Haul.arrives(54.0)),"not before the next load")

# ---------------------------------------------------------------- the road

func run(w: World,seconds: float,from: float,people: Array,held:={},each:=Callable()) -> float:
	var day := from
	for i in roundi(seconds/DT):
		day += DT/Clock.DAY
		w.coach.step(DT,day,people,held)
		if each.is_valid():
			each.call(day)
	return day

func a_day():
	var w := fresh()
	var day := at(100,8)
	# Nobody: nothing.
	var t := Time.get_ticks_usec()
	run(w,60,day,[Vector2(9000,9000)])
	var cost := (Time.get_ticks_usec()-t)/3600.0
	check(w.coach.fight==null and me.place==me.home or me.place==Folk.AWAY,"he isn't there while nobody is")
	print("a step without him: %.2f microseconds" % cost)
	check(cost<8.0,"and costs nothing: %.2f" % cost)
	# Somebody walks along with him.
	var plan := Haul.when(day)
	var beside := [Haul.point(plan.s)+Vector2(0,4)]
	t = Time.get_ticks_usec()
	var worst := [0.0,0.0,Vector2.INF]
	day = run(w,120,day,beside,{},func(now):
		beside[0] = Haul.point(Haul.when(now).s)+Vector2(0,4)
		if not w.coach.fight:
			return
		worst[0] = maxf(worst[0],absf(w.coach.s-Haul.when(now).s))
		if worst[2].is_finite():
			worst[1] = maxf(worst[1],me.place.distance_to(worst[2]))
		worst[2] = me.place)
	print("a step beside him: %.1f microseconds" % ((Time.get_ticks_usec()-t)/7200.0))
	check(w.coach.fight!=null and me.walking and not me.solid,"with somebody near he walks")
	check(worst[0]<.2,"where he should be (%.2f m off at most)" % worst[0])
	check(worst[1]<Haul.PLAN.pace*DT*1.05,"at his own pace (%.4f)" % worst[1])
	check(Residents.near(me.place,1.0).has("carrier"),"and can be found")
	check(me.heading.dot(Haul.ahead(w.coach.s,true))>.999,"looking where he goes")
	# They leave.
	day = run(w,Coach.ALONE+1,day,[Vector2(9000,9000)])
	check(w.coach.fight==null and me.place==Folk.AWAY and w.folk.extra.is_empty(),"and is only a place on a timetable again")

func turning():
	# At the fort in the evening, unhitched until morning, then home.
	var w := fresh()
	var end := Haul.point(Haul.LENGTH)
	var heard := []
	var day := Haul.arrives(100.0)-20.0/Clock.DAY
	day = run(w,60,day,[end+Vector2(0,5)],{},func(_now):
		heard.append_array(w.folk.said)
		w.folk.said.clear())
	check(w.coach.s==Haul.LENGTH and not me.walking and me.solid,"there, and standing")
	check(heard.any(func(l): return l[0]=="quartermaster"),"Oswin counts them: %s" % [heard])
	check(w.folk.motion.bodies.size()>=2 and w.folk.extra.size()==2,"nobody walks through him or the coach")
	var bed: Vector3 = w.folk.extra[0]
	check(Vector2(bed.x,bed.y).distance_to(Haul.cart(w.coach.s,true))<.6,"which is where it looks to be")
	day = run(w,5,at(101,Haul.PLAN.leaves)-4.0/Clock.DAY,[end+Vector2(0,5)])
	check(not w.coach.out,"he turns round when it is time to go")
	day = run(w,20,day,[end+Vector2(0,5)])
	check(me.walking and w.coach.s<Haul.LENGTH-20,"and goes home")
	# And at the pier Chum sends him off.
	w = fresh()
	var pier := Haul.point(0)
	Residents.put("chum",Vector2(1335,3925.2))
	heard = []
	run(w,60,at(100,Haul.PLAN.leaves)-40.0/Clock.DAY,[pier+Vector2(4,4)],{},func(_now):
		heard.append_array(w.folk.said)
		w.folk.said.clear())
	Residents.put("chum",Residents.PEOPLE.chum.home)
	var who := heard.map(func(l): return l[0])
	check(who.slice(0,4)==["chum","carrier","chum","carrier"],"Chum and he: %s" % [heard])
	check(heard.size()>=5 and heard[4][1] in Haul.PLAN.says.off.map(func(l): return Haul.words(l,100.5)),"and off: %s" % [heard])

func in_the_way():
	var w := fresh()
	var day := at(100,9)
	var ahead := Haul.point(Haul.when(day).s+4.0)
	var stood := [0.0]
	day = run(w,9,day,[ahead],{},func(_now):
		if w.coach.fight and not me.walking:
			stood[0] += DT)
	check(stood[0]>4.0 and stood[0]<=Coach.PATIENCE+.1,"he waits for whoever stands in the road (%.1f s)" % stood[0])
	check(w.folk.said.any(func(l): return l[1] in Haul.PLAN.says.block),"and says so")
	day = run(w,10,day,[ahead])
	check(w.coach.s>Haul.nearest(ahead)+1.0,"but not for ever")

func spoken_to():
	var w := fresh()
	var day := at(100,9)
	day = run(w,3,day,[Haul.point(Haul.when(day).s)+Vector2(0,3)])
	var here: float = w.coach.s
	var by := [me.place+Vector2(0,1.6)]
	day = run(w,60,day,by,{"carrier":by[0]})
	check(w.coach.s==here and me.solid,"he stops for whoever speaks to him")
	check(Residents.nearest(by[0])=="carrier","and can be spoken to")
	day = run(w,10,day,by)
	check(w.coach.s>here+10 and w.coach.s<Haul.when(day).s-70,"then goes on, late, at his own pace")
	run(w,Coach.ALONE+1,day,[])
	check(w.coach.whereabouts()==Haul.when(w.coach.day),"and is where he ought to be once nobody is looking")

# ---------------------------------------------------------------- teeth

# A traveller standing by him, and a creature that will go for him.
func scene(w: World,who:="Mara",kind:="") -> Array:
	var g = w.guest()
	g.who = who
	g.peer = 7
	w.people[who] = g
	var day := at(100,9)
	w.clock.day = day
	w.clock.hour = 9.0
	var spot := Haul.point(Haul.when(day).s)
	g.fight.motion.point = spot+Vector2(0,20)
	var beast: Encounter.Creature
	for c in w.habitat.actors:
		if c.definition.habit=="territorial" and c.definition.bites and (kind=="" or c.definition.kind==kind):
			beast = c
			break
	w.habitat.only([beast])
	w.habitat.settle(beast)
	beast.home = spot+Vector2(3,1)
	beast.den = beast.home
	beast.habitat = beast.home
	beast.point = beast.home
	return [g,beast,spot]

func tick(w: World,n: int,each:=Callable()):
	for i in n:
		w.clock.day += DT/Clock.DAY
		w.clock.hour = fposmod(w.clock.day,1.0)*24.0
		w.step()
		if each.is_valid():
			each.call()

func bitten():
	var w := fresh()
	w.folk.start(9.0)
	var on := scene(w)
	var g = on[0]
	var beast = on[1]
	var least := [999.0]
	tick(w,60*40,func():
		if w.coach.fight:
			least[0] = minf(least[0],w.coach.fight.player.health))
	check(least[0]<Coach.TOUGH,"%s goes for him" % beast.definition.name)
	check(g.fight.player.health==g.fight.player.vitality,"and not for whoever stands further off")
	tick(w,60*200)
	check(w.coach.lies() and me.fallen and not me.walking,"in the end he falls")
	check(w.coach.changed and w.coach.short.down and is_equal_approx(w.coach.short.s,w.coach.s),"and that is to be saved: %s" % w.coach.short)
	check(beast.quarry!=Coach.WHO,"nothing goes on biting him")
	check(Residents.nearest(me.place)!="carrier","nobody talks to him now")
	check(w.folk.extra.size()==2,"he and the coach are still in the road")
	# He is there tomorrow, and after a restart.
	var again := fresh()
	again.coach.short = Haul.read(JSON.parse_string(JSON.stringify(w.coach.short)))
	run(again,2,w.clock.day+3.0,[me.place+Vector2(3,0)])
	check(again.coach.lies() and me.fallen and again.coach.fight.player.health==0 and me.place.distance_to(Haul.point(w.coach.s))<.1,"he lies there still")
	# Struck by a traveller, a creature lets go of him.
	w = fresh()
	w.folk.start(9.0)
	on = scene(w)
	g = on[0]
	beast = on[1]
	beast.health = 60
	tick(w,60*8)
	check(beast.quarry==Coach.WHO,"it is after him")
	g.fight.motion.point = beast.point+Vector2(.8,0)
	g.direction = Vector2.LEFT
	g.active = true
	g.received = 1<<30
	tick(w,60*4)
	check(beast.quarry=="Mara","until somebody steps in: %s" % beast.quarry)

func healer(w: World,who: String):
	var g = w.guest()
	g.who = who
	g.peer = 8
	w.people[who] = g
	g.book.profession = "Healer"
	g.book.stone = true
	g.book.apply_training()
	return g

func press(g,at_him: Vector2):
	g.fight.motion.point = at_him+Vector2(-.7,0)
	g.direction = Vector2.RIGHT
	g.active = true
	g.received = 1<<30

func raised():
	var w := fresh()
	w.folk.start(9.0)
	var day := at(100,9)
	w.clock.day = day
	w.clock.hour = 9.0
	w.habitat.only([])
	var fell := at(98,20)
	w.coach.short = {"since":fell,"down":true,"s":1500.0,"out":true}
	var g = healer(w,"Orrin")
	var here := Haul.point(1500.0)
	g.fight.motion.point = here+Vector2(-4,0)
	tick(w,60)
	check(me.fallen and w.coach.fight.player.help>0,"a Healer is near")
	check(Care.depth(w.coach.fight.player)<=g.fight.player.raise_depth,"any Healer can reach him, however long he has lain")
	var heard := []
	press(g,here)
	var stood := [-1]
	tick(w,60*4,func():
		heard.append_array(w.folk.said)
		w.folk.said.clear()
		if stood[0]<0 and not me.fallen:
			stood[0] = 1
			g.active = false)
	check(stood[0]==1 and w.coach.fight.player.health>0,"and puts him on his feet")
	check(not w.coach.short.down and w.coach.short.raised>=day and w.coach.short.since==fell,"which is saved: %s" % w.coach.short)
	check(g.fight.player.spirit<g.fight.player.spirit_max-20,"for Spirit, as ever")
	g.fight.motion.point = here+Vector2(-4,3)
	tick(w,60*8,func():
		heard.append_array(w.folk.said)
		w.folk.said.clear())
	check(heard.any(func(l): return l[1]==Haul.PLAN.says.thanks),"he thanks them: %s" % [heard])
	check(w.coach.s>1505 and me.walking,"and goes on")
	check(w.news.any(func(n): return n.kind=="raised" and n.words.who=="Barrow"),"people talk of it")
	check(g.book.practice==int(Haul.PLAN.teaches),"and they learned a little: %s" % g.book.practice)
	check(Haul.dearer(w.coach.short,w.clock.day)==1,"things are as dear as they were")
	w.clock.day = Haul.arrives(100.0)+.001
	check(Haul.dearer(w.coach.short,w.clock.day)==0,"until he is there")
	# A strong creature's blow is no deeper on him than anybody can reach.
	w.coach.fight.player.health = 1.0
	w.coach.fight.player.blow = 0
	var before: float = w.coach.fight.player.health
	w.coach.fight.player.health = 0.0
	w.coach.fight.player.blow = 60.0
	w.coach.hurt(before)
	check(w.coach.fight.player.blow==Coach.EASY,"nor is a hard one")
	# He falls again before he got there: the days are still counted from the first time.
	check(w.coach.short.since==fell or Haul.mended({"since":fell,"down":false,"raised":day,"s":0.0,"out":true},w.coach.day),"from the first time")

# However often he is let fall and raised, a creature teaches no more than one lesson.
func no_farm():
	var most := {}
	for times in [1,12]:
		var w := fresh()
		w.folk.start(9.0)
		var on := scene(w)
		var g = on[0]
		var beast = on[1]
		w.people.erase("Mara")
		g = healer(w,"Orrin")
		g.fight.motion.point = on[2]+Vector2(0,30)
		tick(w,30)
		var c = w.coach
		var start: int = g.book.experience if "experience" in g.book else 0
		for i in times:
			# Felled by the beast, then raised beside it.
			beast.alert = true
			beast.quarry = Coach.WHO
			c.fight.player.health = .5
			var tries := 0
			while c.fight.player.health>0 and tries<200:
				tries += 1
				beast.point = c.fight.motion.point+Vector2(.5,0)
				beast.cooldown = 0
				c.suffer(w.tick)
			check(c.lies() and beast.felled.has(Coach.WHO),"felled %d" % i)
			g.fight.player.spirit = 100
			g.fight.player.health = 100
			beast.point = beast.home
			beast.health = beast.definition.health
			w.credit_raise([g],c)
			c.fight.player.health = 20
			c.rise()
			check(not beast.felled.has(Coach.WHO),"and that is settled")
		check(beast.raisers.get("Orrin",0.0)<=1.0,"never more than one lesson: %s" % beast.raisers)
		most[times] = beast.raisers.get("Orrin",0.0)
		check(c.fall.is_empty() and c.sores.is_empty(),"nothing else is owed")
	check(most[1]>0 and is_equal_approx(most[1],most[12]),"twelve times teach what once does: %s" % most)

# Raising him teaches each Healer the same, once a day, and nobody else at all.
func little():
	var gain := int(Haul.PLAN.teaches)
	var w := fresh()
	w.folk.start(9.0)
	w.clock.day = at(100,9)
	w.clock.hour = 9.0
	w.habitat.only([])
	var first = healer(w,"Orrin")
	var second = healer(w,"Sable")
	var other = healer(w,"Mara")
	other.book.profession = "Fighter"
	var here := Haul.point(1500.0)
	# Down, and somebody at him, or two. True once he is up.
	var go_ := func(day_: float,hands: Array) -> bool:
		w.clock.day = day_
		w.coach.day = day_
		w.coach.short = {"since":day_,"down":true,"s":1500.0,"out":true}
		if w.coach.fight:
			w.coach.fight.player.health = 0.0
			w.coach.fight.player.blow = 10.0
		for g in [first,second,other]:
			g.active = false
			g.fight.motion.point = here+Vector2(0,40)
			g.fight.player.spirit = g.fight.player.spirit_max
		for i in 60*8:
			for k in hands.size():
				press(hands[k],here)
				if k:
					hands[k].fight.motion.point = here+Vector2(.7,0)
					hands[k].direction = Vector2.LEFT
			w.step()
			if not w.coach.short.down:
				return true
		return false
	check(not go_.call(at(100,9),[other]) and other.book.practice==0,"no hand but a Healer's")
	check(go_.call(at(100,9.2),[first]) and first.book.practice==gain,"the first time: %s" % first.book.practice)
	check(go_.call(at(100,9.4),[first]) and first.book.practice==gain,"not again the same day: %s" % first.book.practice)
	check(go_.call(at(100,9.6),[second]) and second.book.practice==gain,"another Healer does learn: %s" % second.book.practice)
	check(go_.call(at(101,9),[first]) and first.book.practice==2*gain,"and the first again the next day: %s" % first.book.practice)
	check(w.coach._taught.keys()==["Orrin"],"nobody is remembered longer than a day")
	# Whoever has learned a great deal has just as much for it.
	first.book.lessons["Mending"] = 32800
	var had: int = first.book.practice
	check(go_.call(at(102,9),[first]) and first.book.practice==had+gain,"however much they know: %s" % (first.book.practice-had))
	check(other.book.practice==0,"and nobody else learns by it")

# Nobody comes: nothing changes but the price.
func left():
	var w := fresh()
	w.coach.short = {"since":at(98,20),"down":true,"s":1500.0,"out":true}
	run(w,30,at(300,9),[])
	check(w.coach.fight==null and w.coach.whereabouts()=={"s":1500.0,"out":true} and not w.coach.changed,"he waits, and nothing runs")
	check(Haul.asked("warden",w.coach.whereabouts())==Haul.PLAN.asked.warden[0],"Wenna saw him go by")

func sent():
	var w := fresh()
	w.folk.start(9.0)
	w.habitat.only([])
	w.clock.day = at(100,9)
	w.clock.hour = 9.0
	var g = w.guest()
	g.who = "Mara"
	g.peer = 7
	w.people.Mara = g
	w.coach.short = {"since":at(98,20),"down":true,"s":1500.0,"out":true}
	g.fight.motion.point = Haul.point(1500.0)+Vector2(0,6)
	tick(w,60)
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors),w.habitat.actors)
	var row: Array = frame[8].filter(func(r): return r[0]=="carrier")[0]
	check(row[1].distance_to(Haul.point(1500.0))<.01 and row[2].dot(Haul.ahead(1500.0,true))>.999,"where he is, over the wire")
	check(row[3]==false and row[4]==true and row[6]==true,"lying there, with the coach in the road: %s" % [row])
	check(Protocol.resident_ids().size()<65536 and "carrier" in Protocol.resident_ids(),"there is room for more people")
	g.fight.motion.point = Haul.point(1500.0)+Vector2(0,60)
	tick(w,5)
	check(w.snapshot(g)[8].all(func(r): return r[0]!="carrier"),"and nobody is told who can't see him")

# ---------------------------------------------------------------- the fort goes without

func the_fort():
	var w := fresh()
	var g = w.guest()
	g.who = "Mara"
	g.peer = 7
	w.people.Mara = g
	g.fight.motion.point = Residents.PEOPLE.quartermaster.home+Vector2(0,1.2)
	Residents.put("quartermaster",Residents.PEOPLE.quartermaster.home)
	w.clock.day = at(100,20)
	w.coach.day = w.clock.day
	g.book.glints = 40
	var said: Dictionary = w.interact(g,"meet","quartermaster","") if w.has_method("interact") else Services.greet(g.book,"quartermaster",w.context(g))
	check(said.dearer==0,"three glints while all is well")
	said = Services.answer(g.book,"quartermaster","bandage",false,w.context(g))
	check(g.book.glints==37 and g.book.bag.get("bandage",0)==1,"a bandage for three: %s" % said.message)
	Services.answer(g.book,"quartermaster","bandage",false,w.context(g))
	check(g.book.bag.get("bandage",0)==2,"and another")
	w.coach.short = {"since":at(98,12),"down":true,"s":1500.0,"out":true}
	said = Services.greet(g.book,"quartermaster",w.context(g))
	check(said.dearer==2 and said.message==Haul.PLAN.fort.dearer[1],"dearer by two after two days: %s" % said)
	var before: int = g.book.glints
	Services.answer(g.book,"quartermaster","bandage",false,w.context(g))
	check(before-g.book.glints==5,"which is what is taken")
	g.book.glints = 4
	said = Services.answer(g.book,"quartermaster","bandage",false,w.context(g))
	check(g.book.glints==4 and g.book.bag.bandage==3 and "short" in said.message,"four is not five: %s" % said.message)
	w.coach.short.since = at(40,12)
	check(Services.greet(g.book,"quartermaster",w.context(g)).dearer==Haul.PLAN.fort.most,"but never more than so much")
	for id in ["quay","factor","loom","reed"]:
		check(Services.greet(g.book,id,w.context(g)).dearer==0,id+" asks what they always asked")
	var question: String = Haul.PLAN.asked.question
	for id in Haul.PLAN.asked:
		if id!="question":
			check(Services.answer(g.book,id,question,false,w.context(g)).message==Haul.words(Haul.asked(id,w.coach.whereabouts()),w.coach.day),id+" can be asked")
	check(not Services.answer(g.book,"loom",question,false,w.context(g)).has("message"),"and nobody else")

func bandaged():
	var w := fresh()
	w.folk.start(9.0)
	var on := scene(w)
	var g = on[0]
	var beast = on[1]
	w.habitat.only([])
	var p = g.fight.player
	g.book.bag.bandage = 3
	p.health = p.vitality*.8
	check(not Dressing.apply(g.book,false) and g.book.bag.bandage==3,"no use to whoever is well enough")
	p.health = 0
	check(not Dressing.apply(g.book,false) and p.health==0,"nor to the fallen")
	p.health = 10
	check(not Dressing.apply(g.book,true),"nor with something after them")
	check(Dressing.apply(g.book,false) and g.book.bag.bandage==2,"one is used up")
	check(not Dressing.apply(g.book,false) and g.book.bag.bandage==2,"but not two at once")
	tick(w,600)
	check(absf(p.health-20.0)<.2,"a point of Health a second: %.2f" % p.health)
	g.active = true
	g.direction = Vector2.LEFT
	g.received = 1<<30
	tick(w,120)
	check(absf(p.health-20.0)<.2,"not on the move")
	g.active = false
	tick(w,60*60)
	check(absf(p.health-p.vitality*.5)<.1 and not p.dressed,"and up to half: %.1f" % p.health)
	p.health = 10
	Dressing.apply(g.book,false)
	tick(w,30)
	p.health -= 5
	tick(w,60)
	check(not p.dressed and p.health<6,"a bite is the end of it")
	check(beast!=null and g.book.bag.bandage==1,"three less two")

# Hurt, he stands still for whoever comes close, in case they can mend him. He mends by
# himself as well, so nobody can keep him there.
func bystander():
	var w := fresh()
	w.folk.start(9.0)
	var g = scene(w)[0]
	w.habitat.only([])
	tick(w,2)
	w.coach.fight.player.health = 5.0
	var stood := 0
	for i in 60*120:
		g.fight.motion.point = me.place+Vector2(0,1.5)
		tick(w,1)
		if me.walking:
			break
		stood += 1
	check(stood>60*5 and stood<60*110,"he waits for a hand, but not for ever (%.0f s)" % (stood/60.0))

# ---------------------------------------------------------------- playing alone

func left_alone():
	var scene_ = load("res://coast.tscn").instantiate()
	scene_.set_physics_process(false)
	root.add_child(scene_)
	await process_frame
	scene_.set_physics_process(false)
	check(scene_.coach!=null and scene_.fight.ward==scene_.coach,"he is there in solo play")
	var f = scene_.fight
	scene_.clock.day = at(100,9)
	scene_.clock.hour = 9.0
	scene_.folk.start(9.0)
	var here := Haul.point(1500.0)
	scene_.coach.short = {"since":at(98,20),"down":true,"s":1500.0,"out":true}
	f.motion.point = here+Vector2(-4,0)
	f.only([])
	for i in 60:
		scene_.live(DT)
	check(me.fallen and scene_.coach.fight!=null,"and lies there as well")
	check(scene_.down_here()!="","whoever stands there is told: %s" % scene_.down_here())
	scene_.book.profession = "Healer"
	scene_.book.stone = true
	scene_.book.apply_training()
	var up := false
	var knew: int = scene_.book.practice
	for i in 240:
		f.motion.point = here+Vector2(-.7,0)
		scene_.tend(Vector2.RIGHT,true,DT)
		scene_.live(DT)
		if not me.fallen:
			up = true
			break
	check(up and not scene_.coach.short.down,"a Healer playing alone can raise him")
	check(scene_.book.practice==knew+int(Haul.PLAN.teaches),"and learns as much by it: %s" % (scene_.book.practice-knew))
	check(not FileAccess.file_exists("user://coach.json"),"and a test keeps nothing")
	# Something comes for him while the hero stands further off.
	var beast = null
	for c in f.actors:
		if c.definition.habit=="territorial" and c.definition.bites:
			beast = c
			break
	f.only([beast])
	f.settle(beast)
	beast.health = beast.definition.health
	var place: Vector2 = scene_.coach.fight.motion.point
	beast.home = place+Vector2(2.0,1.0)
	beast.den = beast.home
	beast.habitat = beast.home
	beast.point = beast.home
	f.motion.point = place+Vector2(0,18)
	f.motion.ensure_at(f.motion.point)
	var before: float = scene_.coach.fight.player.health
	var hero: float = f.player.health
	for i in 60*25:
		scene_.live(DT)
		f.step(Vector2.RIGHT,false,DT)
		if scene_.coach.fight.player.health<before-3:
			break
	check(scene_.coach.fight.player.health<before,"what lives by the road can bite him there too")
	check(f.player.health>=hero,"and not the hero")
	# R in development, which makes every creature anew.
	scene_.reset(false)
	check(scene_.fight.ward==scene_.coach and is_same(scene_.coach.actors,scene_.fight.actors) and scene_.coach.fight==null,"after a fresh start he is among the new creatures")
	scene_.free()
