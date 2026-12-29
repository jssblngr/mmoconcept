# SPOILERS. The lost lights a healer brings home (strays.gd): what the keeper says and when,
# that every way can be walked, that a light comes, leads, hides and gets there, that nothing
# loses it, who says something, two healers at once, saves, what is sent, and the key.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/strays.gd [-- part ...]
extends "res://tests/loan.gd"

const Strays = preload("res://strays.gd")
const Residents = preload("res://residents.gd")
const OURS := ["ways","asking","coming","leading","hiding","losing","noticed","two","kept_","spared","served","played"]

func run_all():
	motion.index_map()
	var parts := OS.get_cmdline_user_args()
	for part in OURS:
		if parts.is_empty() or part in parts:
			await call(part)
	print("Strays: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func sent(done:=[]) -> Wardrobe:
	var b := healer(260)
	b.visits.clear()
	b.strays = {"asked":true,"done":done.duplicate(),"heard":[]}
	b.stone = false
	return b

# So long with a light, walking to a place or standing. Returns the light.
func on_way(s,b,seconds: float,to:=Vector2.INF,hour:=23.0,said:=[]):
	var m = b.fight.motion
	for i in roundi(seconds*60):
		if to!=Vector2.INF and m.point.distance_to(to)>.3:
			m.ensure_at(m.point)
			m.step(m.point.direction_to(to),true,DT)
			b.fight.player.facing = m.point.direction_to(to)
		else:
			m.velocity = Vector2.ZERO
		if i%30==0:
			s.look_round(hour,[["Mara",b]],[])
		s.step(DT,hour,[["Mara",b]],said)
	return s.out.get("Mara")

func put(b,at: Vector2):
	b.fight.motion.ensure_at(at)
	b.fight.motion.storey = 0
	b.fight.motion.point = at
	b.fight.motion.velocity = Vector2.ZERO

func ways():
	for light in Strays.LIGHTS:
		var way: Array = light.way
		var m := Motion.new()
		m.share_map(motion)
		m.ensure_at(way[0])
		m.point = way[0]
		check(m.clear_spot(way[0]),"%s: it waits where one can stand" % light.id)
		var steps := 0
		var next := 1
		while next<way.size() and steps<60*600:
			m.step(m.point.direction_to(way[next]),true,DT)
			steps += 1
			if m.point.distance_to(way[next])<1.2:
				next += 1
		check(next==way.size(),"%s: its way can be walked to the end (%d of %d at %s)" % [light.id,next,way.size(),m.point])
		var wet: bool = m.map.kind_at(Strays.water(way))==4 or m.map.kind_at(way[-1].lerp(Strays.water(way),.6))==4
		check(wet,"%s: and there is water" % light.id)
		print("%s: %d m, %.0f s at a run" % [light.id,Strays.along(way,way[-1]),steps*DT])

func asking():
	var ask := Loan.MARK+Loan.FLOURISH
	for role in ["Healer"]:
		var b := book_of(role)
		b.visits.clear()
		ranked(b,"Healer",499)
		check(offered(b,"tidekeeper").is_empty() and not Strays.on(b),"%s: below 500 ranks not a word" % role)
		ranked(b,"Healer",500)
		check(offered(b,"tidekeeper")==[ask] and talk(b,"tidekeeper",["stray fort"])==[""],"then one question, and nothing of the lights before it")
		var said: Array = talk(b,"tidekeeper",[ask])
		check(Loan.ALL.flourish.soon in said[0] and Strays.WORDS.tells in said[0] and b.strays.asked,"she says what it is waiting for")
		check(offered(b,"tidekeeper")==[ask,"stray fort","stray broken","stray hive"],"and where, one by one: %s" % [offered(b,"tidekeeper")])
		for light in Strays.LIGHTS:
			check(talk(b,"tidekeeper",["stray "+light.id])==[light.says],"which she says as often as asked")
		check(Strays.WORDS.again in talk(b,"tidekeeper",[ask])[0],"and how")
		check(talk(b,"spring",["stray fort"])==[""],"nobody else does")
		b.strays.done = ["fort"]
		check(not "stray fort" in offered(b,"tidekeeper"),"nor of one that is home")
	var f := book_of()
	f.visits.clear()
	ranked(f,"Fighter",500)
	talk(f,"tidekeeper",[ask])
	check(not f.strays.asked,"a Fighter isn't sent for them")
	f = sent()
	f.profession = "Fighter"
	check(not Strays.on(f),"nor goes on with them who has become one")
	Loan.ALL.flourish.quest = false
	check(not Strays.on(sent()),"and while the switch is off nobody is")
	Loan.ALL.flourish.quest = true

func coming():
	for light in Strays.LIGHTS:
		var s := Strays.new()
		var b := sent()
		put(b,light.way[0]+Vector2(0,30))
		check(on_way(s,b,1.0,Vector2.INF,13.0)==null,"%s: by day there is nothing" % light.id)
		var one = on_way(s,b,1.0)
		check(one and one.id==light.id and one.mode==Strays.WAITS and s.about(b.fight.motion.point,50).size()==1,"by night a light, for everybody to see")
		put(b,light.way[0])
		one.last = light.way[0]
		one.still = 0.0
		on_way(s,b,1.0)
		check(one.mode==Strays.WAITS,"it takes a moment")
		on_way(s,b,1.0)
		check(one.mode==Strays.GOES and light.joined in str(b.fight.events.back()),"and then it comes, and a line says which water")
	var s := Strays.new()
	var b := sent(["fort"])
	put(b,Strays.LIGHTS[0].way[0])
	check(on_way(s,b,3.0)==null,"not one that is home already")

func with_one(light: Dictionary) -> Array:
	var s := Strays.new()
	var b := sent()
	put(b,light.way[0])
	on_way(s,b,3.0)
	return [s,b,s.out.Mara]

func leading():
	for light in Strays.LIGHTS:
		var it := with_one(light)
		var s = it[0]
		var b = it[1]
		var one = it[2]
		var way: Array = light.way
		var m = b.fight.motion
		# As somebody who knows nothing but the light: stand until it is ahead, and go to it.
		var steps := 0
		var said := []
		var worst := 0.0
		while s.out.has("Mara") and one.mode==Strays.GOES and steps<700:
			on_way(s,b,1.6,Vector2.INF,23.0,said)
			if one.mode!=Strays.GOES:
				break
			var far: float = m.point.distance_to(one.at)
			if far<3.0 and m.point.distance_to(way[-1])>20:
				check(false,"%s: it goes ahead at %s (%.1f)" % [light.id,m.point,far])
				break
			var to: Vector2 = one.at
			on_way(s,b,1.2,m.point+m.point.direction_to(to)*6.0,23.0,said)
			worst = maxf(worst,Strays.place(way,Strays.along(way,m.point)).distance_to(m.point))
			steps += 1
		check(light.id in b.strays.done,"%s: whoever only follows it gets there (%d looks, never more than %.0f m off, at %s)" % [light.id,steps,worst,m.point])
		check(Strays.WORDS.home in str(b.fight.events),"and it goes in")
		on_way(s,b,4.0)
		check(s.out.is_empty(),"and is gone")
	# From well off its way.
	var it := with_one(Strays.LIGHTS[2])
	var at: Vector2 = Strays.place(Strays.LIGHTS[2].way,400)+Vector2(30,0)
	put(it[1],at)
	it[2].last = at
	it[2].at = at
	on_way(it[0],it[1],2.0)
	check(it[2].at.x<at.x-3,"off its way it shows the way back to it: %s" % (it[2].at-at))

func hiding():
	for held in ["torch","ember"]:
		var it := with_one(Strays.LIGHTS[0])
		var s = it[0]
		var b = it[1]
		var show := func(on: bool):
			if held=="torch":
				b.bag.torch = 1
				b.hold("torch","Left" if on else "")
			else:
				b.stone = on
		show.call(true)
		on_way(s,b,1.0)
		check(s.about(b.fight.motion.point,50).is_empty() and Strays.WORDS.hides in str(b.fight.events),"a lit %s hides it from everybody, and a line says why" % held)
		var to: Vector2 = Strays.place(Strays.LIGHTS[0].way,60)
		on_way(s,b,14.0,to)
		show.call(false)
		on_way(s,b,.2)
		check(s.out.Mara.mode==Strays.GOES and s.about(b.fight.motion.point,8).size()==1,"in the dark it is there again, wherever they have got to")
	var waits := Strays.new()
	var b := sent()
	b.stone = true
	put(b,Strays.LIGHTS[0].way[0])
	on_way(waits,b,5.0)
	check(waits.out.Mara.mode==Strays.WAITS and not waits.out.Mara.shown,"nor does it come to anybody with a light")
	b.moon.on = true
	b.stone = false
	on_way(waits,b,3.0)
	check(waits.out.Mara.mode==Strays.GOES,"the Moon's own light doesn't trouble it")

func losing():
	var light: Dictionary = Strays.LIGHTS[1]
	for what in ["falls","dawn","leaves","elsewhere"]:
		var it := with_one(light)
		var s = it[0]
		var b = it[1]
		b.strays.done = ["fort"]
		on_way(s,b,5.0,Strays.place(light.way,30))
		match what:
			"falls": b.fight.player.health = 0.0
			"elsewhere": put(b,Vector2(1440,3930))
			"leaves": s.step(DT,23.0,[],[])
		on_way(s,b,.1,Vector2.INF,7.5 if what=="dawn" else 23.0)
		check((not s.out.has("Mara") or s.out.Mara.mode==Strays.WAITS) and b.strays.done==["fort"],"%s: it has gone back, and what is done is done" % what)
		b.fight.player.health = 50.0
		put(b,light.way[0])
		var one = on_way(s,b,3.0)
		check(one and one.mode==Strays.GOES,"%s: and it can be fetched again" % what)

func noticed():
	var it := with_one(Strays.LIGHTS[0])
	var said := []
	var brin: Dictionary = Residents.PEOPLE.fortshield
	var home: Vector2 = brin.home
	var moved := 0.0
	for far in range(6,110,3):
		on_way(it[0],it[1],1.0,Strays.place(Strays.LIGHTS[0].way,far),23.0,said)
		moved = maxf(moved,brin.place.distance_to(home))
	check(said==[["quartermaster","Thirty-nine."]],"Oswin counts, once: %s" % [said])
	check(moved>1.5 and brin.place.distance_to(home)<.05,"Brin makes room, and stands there again after (%.1f m)" % moved)
	var again := with_one(Strays.LIGHTS[0])
	again[1].strays.heard = ["quartermaster"]
	said = []
	put(again[1],Residents.PEOPLE.quartermaster.home+Vector2(0,3))
	again[2].last = again[1].fight.motion.point
	on_way(again[0],again[1],2.0,Vector2.INF,23.0,said)
	check(said.is_empty(),"and not twice to the same traveller")
	again = with_one(Strays.LIGHTS[1])
	put(again[1],Residents.PEOPLE.logboss.home+Vector2(3,8))
	again[2].last = again[1].fight.motion.point
	on_way(again[0],again[1],2.0,Vector2.INF,23.0,said)
	check(said==[["logboss","Sit down. It’s still warm."]],"Brannoch ladles out one bowl more")

func two():
	var s := Strays.new()
	var way: Array = Strays.LIGHTS[0].way
	var a := sent()
	var b := sent()
	for one in [a,b]:
		put(one,way[0])
	var here := [["Mara",a],["Nell",b]]
	for i in 180:
		if i%30==0:
			s.look_round(23.0,here,[255])
		s.step(DT,23.0,here,[])
	check(s.out.size()==2 and s.out.Mara.number!=s.out.Nell.number and 255 not in [s.out.Mara.number,s.out.Nell.number] and s.about(way[0],50).size()==2,"two healers, two lights, both to be seen by both")
	a.strays.done = ["broken","hive"]
	put(a,way[-1])
	s.out.Mara.last = way[-1]
	s.step(DT,23.0,here,[])
	check("fort" in a.strays.done and b.strays.done.is_empty(),"one home doesn't count for the other")
	check(Loan.EARNED+"flourish" in a.visits and talk(a,"tidekeeper",[Loan.MARK+"flourish"])==[Loan.ALL.flourish.says],"and after the third she teaches")
	check(talk(a,"tidekeeper",[Loan.MARK+"flourish yes"])==[Loan.ALL.flourish.learned] and Loan.has(a,"flourish"),"the healer learns it")

func kept_():
	var b := sent(["hive"])
	b.strays.heard = ["quartermaster"]
	var again := back(kept(b))
	check(again.strays==b.strays,"it is saved")
	check(not kept(healer()).has("strays"),"and nobody who was never asked is written down")
	var older := kept(b)
	older.erase("strays")
	check(back(older).strays==Strays.blank(),"a save from before is nobody having been asked")
	for spoilt in [[],"x",3.0,null,{"asked":1},{"asked":true,"done":"fort"},{"asked":true,"done":["moon",4,"fort","fort"]}]:
		var got := Strays.read(spoilt)
		check(got.done in [[],["fort"]] and got.heard==[],"nor does a spoilt one lose anybody: %s" % [spoilt])

# Animals make way for whoever a light goes with, playing alone and on the server alike.
# Only along its way: nobody takes one along to look at dangerous country.
func spared():
	var it := with_one(Strays.LIGHTS[1])
	var m = it[1].fight.motion
	check(it[1].fight.led,"whoever has one with them is let by")
	var way: Array = Strays.LIGHTS[1].way
	for off in [Strays.DATA.peace-5,Strays.DATA.peace+5]:
		var spot := Vector2.INF
		for i in 720:
			var p: Vector2 = way[12]+Vector2.from_angle(i*TAU/720)*off
			if absf(Strays.place(way,Strays.along(way,p)).distance_to(p)-off)<.5 and m.clear_spot(p,0):
				spot = p
				break
		put(it[1],spot)
		it[2].last = spot
		on_way(it[0],it[1],.1)
		check(it[1].fight.led==(off<Strays.DATA.peace) and it[0].out.has("Mara"),"%d m from its way %s" % [off,"as well" if off<Strays.DATA.peace else "not any more, and it stays with them"])
	for id in ["holt_hound","grey_wolf","rust_bristleback","sow"]:
		for led in [false,true]:
			var f = Encounter.new(Motion.new())
			f.motion.share_map(motion)
			f.motion.ensure_at(Places.OPEN)
			f.motion.point = Places.OPEN
			f.populate()
			var s = f.actors.filter(func(a): return a.definition.id==id or a.definition.kind==Encounter.FORMS[id].kind)[0]
			f.roster.list.assign([s])
			s.definition = Encounter.FORMS[id].duplicate()
			s.health = s.definition.health
			s.den = Places.OPEN+Vector2(4,0)
			s.home = s.den
			s.point = s.den
			s.unplaced = false
			s.settled = true
			s.asleep = false
			f.player.vitality = 1e6
			f.player.health = 1e6
			f.led = led
			for i in 60*12:
				(f.nobody() if led and f.spares(s) else f).advance_creature(s,DT)
				f.retaliate()
			check((f.player.health<1e6)!=led,"%s: %s" % [id,"lets them by" if led else "bites anybody else"])
			if led:
				s.health -= 1
				check(not f.spares(s),"%s: but not whoever has hurt it" % id)

func served():
	var w = World.new(motion,"user://strays/")
	w.habitat.only([])
	w.clock.running = false
	w.clock.hour = 23.0
	w.weather.start(w.clock,["weather=clear"])
	for who in ["Mara","Thorn"]:
		w.join(who,w.people.size()+2)
	var m = w.people.Mara
	var t = w.people.Thorn
	var way: Array = Strays.LIGHTS[0].way
	for g in [m,t]:
		g.book.profession = "Healer"
		ranked(g.book,"Healer",500)
		g.book.visits.clear()
		g.fight.motion.ensure_at(way[0])
		g.fight.motion.point = way[0]+Vector2([m,t].find(g)*3.0,0)
	# Whoever has not been asked can say what they like.
	for verb in ["stray","strays","lights","bring"]:
		act(w,t,verb,"fort","done")
	act(w,t,"answer","tidekeeper","stray fort")
	m.book.strays.asked = true
	for i in 240:
		w.step()
	check(w.strays.out.keys()==["Mara"] and w.strays.out.Mara.mode==Strays.GOES and t.book.strays==Strays.blank(),"on the server it comes to whoever was asked, and not to somebody who only says so")
	for g in [m,t]:
		var frame: Array = w.snapshot(g)
		check(frame[14].lights.size()==1,"both are told of it")
	check(not m.book.view().has("strays"),"a client is told nothing about whose it is")
	# Somebody who is there already, by their own account.
	act(w,m,"land","","fort")
	check(m.book.strays.done.is_empty(),"nobody arrives by saying so")
	w.leave("Mara")
	for i in 40:
		w.step()
	check(w.strays.out.is_empty(),"and it goes when they do")

func played():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.motion.point = Places.OPEN
	scene.clock.hour = 13.0
	var book = scene.book
	book.file = "user://try.json"
	book.save()
	var disk := FileAccess.get_file_as_string(book.file)
	var before := kept(book)
	for light in Strays.LIGHTS:
		scene.dev.use("errand")
		await process_frame
		check(scene.motion.point.distance_to(light.way[0])<12 and scene.clock.hour>22 and Strays.on(book) and not book.stone,"the errands: at %s, by night, with nothing lit" % light.id)
		for i in 240:
			scene._physics_process(DT)
		check(scene.strays.out.has("you") and scene.strays.out.you.mode==Strays.GOES and scene.drift.others.size()==1,"and it comes, to be seen")
	# The Sun's errands come after them (tests/sunfire.gd).
	for i in 1+scene.ERRANDS.size():
		scene.dev.use("errand")
		await process_frame
	var after := kept(book)
	for data in [before,after]:
		data.erase("state")
	check(after==before and scene.motion.point.distance_to(Places.OPEN)<1 and absf(scene.clock.hour-13.0)<.1,"and then back, as they were, where and when they were")
	check(scene.strays.out.is_empty(),"with no light about")
	scene.queue_free()
	await process_frame
