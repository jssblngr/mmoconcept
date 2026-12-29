# Somebody who has fallen and gets up as a small light (wisp.gd): how fast and
# where it goes, what it is sent and what others are, what it can't do, how a
# fall gets deeper, coming back, leaving the game, and that nothing is done and
# not a byte sent while nobody is one. Then the same in solo play, with the
# friend who stands in for one there (friend.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/wisp.gd
extends SceneTree

const Residents = preload("res://residents.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Prediction = preload("res://prediction.gd")
const Encounter = preload("res://encounter.gd")
const Wisp = preload("res://wisp.gd")
const Walks = preload("res://walks.gd")
const Care = preload("res://care.gd")
const Book = preload("res://wardrobe.gd")
const Host = preload("res://server/host.gd")
const TOWN := Vector2(1456,3930)
var failures := 0
var w: World
var a
var b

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
	print("As fast as ",Wisp.TOP," m/s")
	check(absf(Wisp.TOP-3*Motion.new().max_speed)<1e-6,"three times a runner")
	fresh()
	nothing()
	rising()
	speed()
	edges()
	sent()
	mute()
	moonlit()
	harmless()
	deeper()
	home()
	away()
	predicted()
	hive()
	islet()
	help()
	crowd()
	await alone()
	print("Wisp failures ",failures)
	quit(1 if failures else 0)

func fresh():
	w = World.new(Motion.new(),"user://wisp/")
	w.habitat.only([])
	for who in ["Mara","Thorn"]:
		check(w.join(who,w.people.size()+1)=="","join")
	a = w.people.Mara
	b = w.people.Thorn
	know(a,TOWN,8)
	put(a,TOWN)
	put(b,TOWN+Vector2(8,0))

func know(g,p: Vector2,r: int):
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			g.book.walks.add(Walks.square(p)+Vector2i(x,y))

func put(g,p: Vector2):
	g.fight.motion.ensure_at(p)
	g.fight.motion.point = g.fight.motion.resume(p)

func act(g,verb: String,id:="",key:="") -> Dictionary:
	return w.action(g,g.request+1,verb,id,key)

func fall(g,blow:=14.0):
	g.fight.player.health = 0
	g.fight.player.blow = blow
	g.fight.player.lain = 2
	w.step()

func go(g,way: Vector2,ticks: int,active:=true):
	for i in ticks:
		w.steer(g,g.sequence+1,way,active)
		w.step()

func raised(g):
	g.fight.player.health = 20
	g.fight.player.lain = 0
	w.step()

func bytes(g) -> PackedByteArray:
	return Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors)

func read(g) -> Array:
	return Protocol.decode_snapshot(bytes(g),Encounter.index_of_ids(w.habitat.actors))

# ------------------------------------------------------------ the rules

func nothing():
	w.step()
	check(w.adrift.is_empty() and w.snapshot(a)[14]=={},"nobody is one")
	var frame: Array = w.snapshot(a)
	check(Protocol.encode_snapshot(frame.slice(0,14),w.habitat.actors)==Protocol.encode_snapshot(frame,w.habitat.actors),"and not a byte is sent for it")
	act(a,"wisp","","on")
	check(a.light==null,"nobody on their feet gets up as one")

func rising():
	fall(a)
	a.fight.player.lain = 1
	act(a,"wisp","","on")
	check(a.light==null,"not in the first moment, whatever keys are still being hammered")
	a.fight.player.lain = 2
	var body: Vector2 = a.fight.motion.point
	for key in ["","yes","off","ON"]:
		act(a,"wisp","",key)
	check(a.light==null,"only when asked")
	act(a,"wisp","","on")
	check(a.light and a.light.point==body and w.adrift.keys()==["Mara"],"up as a light, from the body")
	go(a,Vector2.LEFT,20)
	check(a.fight.motion.point==body and a.fight.player.health<=0,"which stays where it fell")
	check(a.light.point.x<body.x-2,"and the light goes")
	var other = a.light
	act(a,"wisp","","on")
	check(is_same(a.light,other),"asking again changes nothing")
	go(a,Vector2.LEFT,40)
	act(a,"wisp","","off")
	check(a.light!=null,"nobody lies down from afar")
	a.light.point = body+Vector2(2,0)
	act(a,"wisp","","off")
	check(a.light==null and w.adrift.is_empty(),"close by they can")
	raised(a)

func speed():
	fall(a)
	act(a,"wisp","","on")
	go(a,Vector2.UP,60)
	var from: Vector2 = a.light.point
	go(a,Vector2.UP,60)
	check(absf(a.light.point.distance_to(from)-Wisp.TOP)<.2,"%.1f m in a second" % a.light.point.distance_to(from))
	# A changed client: more steering, longer strides, from the past.
	from = a.light.point
	for i in 30:
		for k in 8:
			w.steer(a,a.sequence+1,Vector2.DOWN,true)
		w.steer(a,a.sequence+1,Vector2(0,-40),true)
		w.step()
	check(a.light.point.distance_to(from)<=Wisp.TOP*.5+.2,"no faster for sending more")
	go(a,Vector2.ZERO,60,false)
	check(a.light.velocity.is_zero_approx(),"it stops when let go")
	# Over water, walls and rock.
	a.light.point = TOWN
	var solid := 0
	for i in 500:
		var way: Vector2 = Vector2.from_angle(i*.02)
		go(a,way,1)
		if not w.habitat.motion.clear_spot(a.light.point,0):
			solid += 1
	check(solid>0,"through what stops a runner (%d steps)" % solid)
	raised(a)

func edges():
	a.book.walks.read("")
	for x in 6:
		a.book.walks.add(Walks.square(TOWN)+Vector2i(x,0))
	a.book.walks.add(Walks.square(TOWN)+Vector2i(6,1))
	fall(a)
	act(a,"wisp","","on")
	var outside := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var way := Vector2.RIGHT
	for i in 6000:
		if i%40==0:
			way = Vector2.from_angle(dice.randf()*TAU)
		go(a,way,1)
		if not a.light.walks.knows(a.light.point):
			outside += 1
	check(outside==0,"never over ground its owner hasn't walked (%d)" % outside)
	a.light.point = (Vector2(Walks.square(TOWN))+Vector2(.5,.5))*32
	go(a,Vector2.RIGHT,900)
	check(Walks.square(a.light.point)==Walks.square(TOWN)+Vector2i(5,0),"to the end of what they know, and not round a corner")
	var edge: float = (Walks.square(TOWN).x+6)*32
	check(edge-a.light.point.x<3 and edge-a.light.point.x>.5,"the mist holds it just short (%.2f m)" % (edge-a.light.point.x))
	# Moving it is not walking: nothing new is learned.
	check(a.book.walks.count()==7,"and it learns no new ground")
	# The square they lie in is always theirs.
	raised(a)
	a.book.walks.read("")
	a.book.walks._at = Walks.square(a.fight.motion.point)
	fall(a)
	act(a,"wisp","","on")
	go(a,Vector2.RIGHT,300)
	check(Walks.square(a.light.point)==Walks.square(a.light.home),"nor out of the square they lie in, if that is all they have")
	raised(a)

func sent():
	know(a,TOWN,8)
	put(a,TOWN+Vector2(0,150))
	fall(a)
	act(a,"wisp","","on")
	a.light.point = TOWN
	b.fight.motion.point = TOWN+Vector2(10,0)
	w.serial += 1
	w.drops[w.serial] = {"point":TOWN+Vector2(3,3),"items":["hide"],"until":w.tick+999,"who":""}
	var mine := read(a)
	check(mine[1].Mara[0]==TOWN and mine[1].has("Thorn"),"it sees people by the light")
	check(mine[1].Mara[3]<=0,"and is still down")
	check(mine[14].own[0].distance_to(a.fight.motion.point)<.01 and mine[14].own[2].size()==7,"it knows where it lies")
	check(mine[3].is_empty() and mine[10].is_empty() and not mine[6] and mine[13]==0 and mine[12].is_empty(),"no goods, finds, stones or glass")
	check(mine[8].size()>0 and mine[8].all(func(r): return r[1].distance_to(TOWN)<=Wisp.DATA.sees+.1),"residents close by")
	b.fight.motion.point = TOWN+Vector2(Wisp.DATA.sees+1,0)
	check(not read(a)[1].has("Thorn"),"nobody further off")
	# Somebody close, but on ground the owner never walked.
	a.book.walks.read("")
	a.book.walks.add(Walks.square(TOWN))
	var next := Vector2((Walks.square(TOWN).x+1)*32+1,TOWN.y)
	b.fight.motion.point = next
	a.light.point = Vector2(next.x-3,TOWN.y)
	check(not read(a)[1].has("Thorn"),"nobody out in the mist, however near")
	check(read(a)[8].all(func(r): return a.book.walks.knows(r[1])),"no resident either")
	check(Protocol.decode_snapshot(bytes(a).slice(0,-1),{}).is_empty(),"a cut message is refused")
	know(a,TOWN,8)
	# What others see of it.
	a.light.point = TOWN+Vector2(2.5,-7.25)
	b.fight.motion.point = TOWN
	var theirs := read(b)
	check(theirs[14].lights.size()==1 and (TOWN+theirs[14].lights[0][1]).distance_to(a.light.point)<.03,"others see a light where it is")
	check(theirs[14].keys()==["lights"] and theirs[14].lights[0].size()==2,"and a number, and nothing else")
	check(not theirs[1].has("Mara") and not bytes(b).get_string_from_ascii().contains("Mara") and bytes(b).hex_encode().find("Mara".to_utf8_buffer().hex_encode())<0,"no name anywhere in it")
	b.fight.motion.point = a.fight.motion.point+Vector2(1,0)
	check(read(b)[1].has("Mara"),"the name is at the body")
	# Barrow, lying somewhere: no light of his, and warm enough to be found by one.
	var barrow: Dictionary = Residents.PEOPLE.carrier
	var kept := [barrow.place,barrow.fallen]
	barrow.fallen = true
	Residents.put("carrier",a.light.point+Vector2(10,0))
	check(read(a)[8].any(func(r): return r[0]=="carrier" and r[6]),"a light sees him lying there")
	check(w.adrift.size()==1,"and he has none")
	Residents.put("carrier",a.light.point+Vector2(60,0))
	check(not read(a)[8].any(func(r): return r[0]=="carrier"),"but not from far off")
	Residents.put("carrier",kept[0])
	barrow.fallen = kept[1]
	var n: int = a.light.number
	var same := 0
	for i in 40:
		raised(a)
		fall(a)
		act(a,"wisp","","on")
		same += int(a.light.number==n)
	check(same<5,"another number each time")
	# Raised by a Healer out of Spirit, with their own Health (0.68).
	raised(a)
	fall(a,10)
	act(a,"wisp","","on")
	a.light.point = TOWN+Vector2(20,0)
	b.book.profession = "Healer"
	b.book.stone = true
	b.book.apply_training()
	b.fight.player.health = b.fight.player.vitality
	b.fight.player.spirit = 0
	b.fight.motion.point = a.fight.motion.point+Vector2(-.82,0)
	b.fight.player.quiet = 3
	for press in [120,0,120]:
		for i in maxi(press,6):
			w.steer(b,b.sequence+1,Vector2.RIGHT,press>0)
			w.step()
		if a.fight.player.health>0: break
	check(a.fight.player.health>0 and b.fight.player.health<b.fight.player.vitality-10,"a Healer without Spirit raises them with their own Health")
	check(a.light==null and w.adrift.is_empty(),"which calls the light back like any other raise")
	b.book.profession = ""
	b.book.stone = false
	b.book.apply_training()
	b.fight.player.health = b.fight.player.vitality
	raised(a)
	w.drops.clear()
	# Beasts.
	var full := World.new(Motion.new(),"user://wisp-beasts/")
	full.join("Mara",1)
	var g = full.people.Mara
	var wild = full.habitat.actors.filter(func(s): return s.definition.id=="rat")[0]
	know(g,wild.habitat,3)
	g.fight.motion.point = wild.habitat+Vector2(3,0)
	full.step()
	check(not full.snapshot(g)[11].is_empty(),"a walker sees beasts there")
	g.fight.motion.point = TOWN
	g.fight.player.health = 0
	g.fight.player.lain = 2
	full.action(g,1,"wisp","","on")
	g.light.point = wild.habitat+Vector2(3,0)
	full.step()
	check(full.snapshot(g)[11].is_empty(),"a light is sent none")
	check(not wild.alert and wild.asleep,"and wakes none")

# SPOILERS. The Moon's light and somebody who falls with it on (0.69).
func moonlit():
	const Moonlight = preload("res://moonlight.gd")
	fresh()
	raised(a)
	var hour: float = w.clock.hour
	w.clock.hour = 0.0
	Moonlight.lent = true
	a.fight.player.spirit = a.fight.player.spirit_max
	var word := Moonlight.turn(a.book,true,true)
	check(a.book.moon.on,"their own light is on ("+word+")")
	w.step()
	check(not read(b)[1].Mara[36].is_empty(),"for all to see")
	fall(a)
	w.step()
	check(not a.book.moon.on and read(b)[1].Mara[36].is_empty(),"it goes out when they fall, and none is on the body")
	var cold: float = a.book.moon.cold
	check(cold>0,"then the cold")
	act(a,"wisp","","on")
	check(a.light!=null,"and they get up as a light")
	check(read(b)[14].lights[0].size()==2,"which is told of like any other")
	act(a,"light","","on")
	check(not a.book.moon.on,"and can light nothing")
	for i in 60*10:
		w.step()
	check(absf(cold-a.book.moon.cold-10)<1.5,"the cold goes on passing meanwhile (%.1f)" % (cold-a.book.moon.cold))
	# Somebody near with a light of their own: seen to shine, and not that it is theirs.
	b.fight.player.spirit = b.fight.player.spirit_max
	Moonlight.turn(b.book,true,true)
	w.step()
	w.step()
	check(b.book.moon.on and w.snapshot(b)[1].Thorn[36][2],"another lights theirs")
	check(read(a)[1].Thorn[36].size()==3 and not read(a)[1].Thorn[36][2],"a light sees it, and isn't told whose it is")
	Moonlight.put_out(b.book)
	b.book.moon.cold = 0.0
	w.step()
	# With the pool's light on them: it stays with the body.
	a.book.moon.left = 100.0
	a.light.point = TOWN+Vector2(12,0)
	w.step()
	check(w.moonlit(a.light.home) and not w.moonlit(a.light.point+Vector2(8,0)),"the pool's light stays with the body")
	w.pool.eggs = 1.0
	check(read(a)[13]==0.0,"nor is a light told what shines in the pool")
	w.pool.eggs = 0.0
	raised(a)
	Moonlight.lent = false
	w.clock.hour = hour

func mute():
	fall(a)
	act(a,"wisp","","on")
	for verb in ["say","ask","gather","wear","bow","work","pull","rest","meet","answer","drop","stone","mend","find","reach","ledger","body"]:
		check(act(a,verb,"care","on").is_empty(),"a light can't "+verb)
	check(a.light!=null and a.fight.player.health<=0,"and is one still")
	var here = w.people.Thorn.fight.motion
	a.light.point = here.point+Vector2(4,0)
	check(Host.hears(a,here),"it hears what is said near it")
	a.light.point = here.point+Vector2(100,0)
	a.fight.motion.point = here.point+Vector2(1,0)
	check(not Host.hears(a,here),"and not what is said over its body")
	a.light.point = here.point+Vector2(4,0)
	a.light.home = TOWN+Vector2(900,900)
	a.book.walks.read("")
	check(not Host.hears(a,here),"nor a voice out of the mist")
	know(a,TOWN,8)
	put(a,TOWN)
	put(b,TOWN+Vector2(8,0))
	raised(a)
	check(Host.hears(b,a.fight.motion),"people hear as ever")

func harmless():
	fall(a)
	act(a,"wisp","","on")
	a.light.point = b.fight.motion.point+Vector2(.3,0)
	check(not a.light.point in w.neighbors(b),"nobody bumps into it")
	var from: Vector2 = b.fight.motion.point
	go(b,Vector2.RIGHT,30)
	check(b.fight.motion.point.x>from.x+.8 and b.fight.engaged==null,"nor strikes it")
	check(w.context(b).company==0,"it is no company")
	raised(a)

func deeper():
	var p = a.fight.player
	p.health = 0
	p.blow = 14.0
	for pair in [[0,14],[1,18],[2,22],[15,27.2],[60,45.2],[120,60],[600,60]]:
		p.lain = pair[0]*60.0
		check(absf(Care.depth(p)-pair[1])<.01,"%d minutes: %.1f" % [pair[0],Care.depth(p)])
	p.lain = 0
	fall(a)
	fall(b)
	act(a,"wisp","","on")
	b.fight.player.lain = a.fight.player.lain
	for i in 600:
		w.step()
	check(absf(Care.depth(a.fight.player)-Care.depth(b.fight.player))<1e-6,"the same out of the body as in it")
	raised(a)
	raised(b)

func home():
	know(a,TOWN,8)
	put(a,TOWN+Vector2(0,150))
	fall(a,10.0)
	var body: Vector2 = a.fight.motion.point
	act(a,"wisp","","on")
	a.light.point = TOWN
	b.book.profession = "Healer"
	b.book.stone = true
	b.fight.player.spirit = 100
	b.fight.motion.point = body+Vector2(.85,0)
	for i in 240:
		w.steer(b,b.sequence+1,b.fight.motion.point.direction_to(body),true)
		w.steer(a,a.sequence+1,Vector2.LEFT,true)
		w.step()
		if a.fight.player.health>0:
			break
	check(a.fight.player.health>0,"a healer raises the body while its light is far off (%s %s)" % [b.fight.events.slice(-3),b.fight.motion.point.distance_to(body)])
	check(a.light==null and w.adrift.is_empty() and a.fight.motion.point.distance_to(body)<1.0,"back in it that very step")
	check(not read(a)[14].has("own"),"and told so")
	b.book.stone = false
	b.book.profession = "Traveller"
	raised(a)
	# Home by the font, from anywhere.
	fall(a)
	act(a,"wisp","","on")
	a.light.point = TOWN+Vector2(60,60)
	act(a,"return")
	check(a.light==null and a.fight.player.health>0 and w.adrift.is_empty(),"nor does one go home and stay a light")

func away():
	know(a,TOWN,8)
	put(a,TOWN+Vector2(40,0))
	fall(a)
	var body: Vector2 = a.fight.motion.point
	act(a,"wisp","","on")
	for i in 60*60*4:
		a.fight.player.lain += World.DT
	a.light.point = TOWN
	var deep := Care.depth(a.fight.player)
	w.leave("Mara")
	check(w.adrift.is_empty() and w.snapshot(b)[14]=={},"whoever leaves takes the light along")
	w.people.erase("Mara")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(Vector2(saved.state.x,saved.state.n).distance_to(body)<.01,"the save is where they lie")
	for i in 600:
		w.step()
	check(w.join("Mara",7)=="","and back")
	a = w.people.Mara
	check(a.light==null and a.fight.player.health<=0 and a.fight.motion.point.distance_to(body)<.5,"in the body, and still down")
	check(absf(Care.depth(a.fight.player)-deep)<.01,"no deeper for the time away")
	var before := Care.depth(a.fight.player)
	a.fight.player.lain += 60
	check(absf(Care.depth(a.fight.player)-before-.4)<.01,"and doesn't begin to hurry again")
	act(a,"wisp","","on")
	check(a.light!=null,"up again if they like")
	w.leave("Mara")
	w.people.erase("Mara")
	for bad in ["x",-5.0,1e300,[],true,null]:
		saved.state.lain = bad
		var file := FileAccess.open(w.path_for("Mara"),FileAccess.WRITE)
		file.store_string(JSON.stringify(saved))
		file.close()
		check(w.join("Mara",7)=="","a spoilt save opens (%s)" % str(bad))
		if w.people.has("Mara"):
			check(is_finite(Care.depth(w.people.Mara.fight.player)) and w.people.Mara.fight.motion.point.distance_to(body)<.5,"lying where they were")
			w.people.erase("Mara")
	w.join("Mara",7)
	a = w.people.Mara
	raised(a)

# A client that guesses with only what it has been told lands where the
# server does.
func predicted():
	a.book.walks.read("")
	know(a,TOWN,2)
	put(a,TOWN)
	fall(a)
	act(a,"wisp","","on")
	var f = Encounter.new(Motion.new(),false)
	f.actors = w.habitat.actors
	var guess := Prediction.new()
	var worst := 0.0
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var way := Vector2.RIGHT
	a.sequence = 0
	a.simulated = 0
	a.pending.clear()
	guess.accept(f,read(a),"Mara")
	check(guess.light!=null,"the client knows it is a light")
	for i in 1500:
		if i%50==0:
			way = Vector2.from_angle(dice.randf()*TAU)
		guess.predict(f,way,true)
		w.steer(a,guess.sequence,way,true)
		w.step()
		if i%3==0:
			guess.accept(f,read(a),"Mara")
			worst = maxf(worst,guess.correction)
	check(worst<.05,"no correction to be seen, edges and all (%.3f m)" % worst)
	raised(a)
	guess.accept(f,read(a),"Mara")
	check(guess.light==null and f.motion.point.distance_to(a.fight.motion.point)<.01,"and home at once")

# Down in the hive and out by its mouth, to somebody above.
func hive():
	var map = w.habitat.motion.map
	var mouth = map.seams.filter(func(s): return not Wisp.Hollow.Ground.under(s.at))[0]
	var under: Vector2 = mouth.at+mouth.shift
	var light := Wisp.new(under+mouth["in"]*20,0,Walks.new())
	for p in [mouth.at,under]:
		for x in range(-3,4):
			for y in range(-3,4):
				light.walks.add(Walks.square(p)+Vector2i(x,y))
	check(Wisp.lead(map,light.point,mouth.at-mouth["in"]*30).distance_to(under)<.1,"the way up leads by the doorway")
	check(Wisp.lead(map,mouth.at-mouth["in"]*30,light.point).distance_to(mouth.at)<.1,"and the way down")
	for i in 200:
		light.drift(map,light.point.direction_to(under-mouth["in"]*3),true,World.DT)
		if not Wisp.Hollow.Ground.under(light.point):
			break
	check(not Wisp.Hollow.Ground.under(light.point),"and it gets out")

# SPOILERS. The islet behind the lagoon: nobody who hasn't been there gets there
# as a light, or sees any of it or anybody on it, however much of the shore they
# know and whether or not the way lies open. Whoever has been may, at any hour.
func islet():
	var map = w.habitat.motion.map
	var Ground = preload("res://world/ground.gd")
	var dry := func(p: Vector2) -> bool: return not Ground.blocking(map.kind_at(p))
	var isle := {}
	var todo := [Vector2i(map.residents.moonwright.at)]
	while todo:
		var c: Vector2i = todo.pop_back()
		if isle.has(c) or not dry.call(Vector2(c)):
			continue
		isle[c] = true
		todo.append_array([c+Vector2i.LEFT,c+Vector2i.RIGHT,c+Vector2i.UP,c+Vector2i.DOWN])
	check(isle.size()>10000 and isle.size()<40000,"an islet (%d m2)" % isle.size())
	# Every dry step of the country round about, the islet left out, and the
	# first rocks of the way with it.
	var shore := Walks.new()
	for e in range(1100,1800,2):
		for n in range(5700,6500,2):
			if not isle.has(Vector2i(e,n)) and dry.call(Vector2(e,n)):
				shore.add(Walks.square(Vector2(e,n)))
	for n in range(6000,6034):
		shore.add(Walks.square(Vector2(1440,n)))
	var both := {}
	for c in isle:
		if shore.knows_square(Walks.square(Vector2(c))):
			both[Walks.square(Vector2(c))] = true
	check(both.size()>=2,"squares lie on both sides of the water (%d)" % both.size())
	for e in range(1340,1560,2):
		for n in range(5980,6034,2):
			if not isle.has(Vector2i(e,n)) and (dry.call(Vector2(e,n)) or absf(e-1440)<2.1):
				shore.tread(Vector2(e,n))
	check(shore.found==0,"none of that is being there")
	for hour in [13.0,0.5]:
		w.clock.hour = hour
		w.habitat.motion.map.open_sites["lagoon"] = hour<1
		for body in [Vector2(1440,5990),Vector2(1476,6017),Vector2(1385,6017),Vector2(1440,6030)]:
			a.book.walks.tiles = shore.tiles.duplicate()
			a.fight.motion.point = body
			fall(a)
			a.fight.motion.point = body
			act(a,"wisp","","on")
			var on := 0
			var shown := 0
			for i in 3000:
				var target := Vector2(1350+fposmod(i*37.0,190.0),6120)
				w.steer(a,a.sequence+1,a.light.point.direction_to(target) if i%600<450 else a.light.point.direction_to(target).rotated(PI),true)
				w.step()
				on += int(isle.has(Vector2i(a.light.point.round())))
				if i%50==0:
					var told := read(a)
					var mid := Walks.square(told[1].Mara[0])
					var bits: PackedByteArray = told[14].own[2]
					for k in 49:
						if bits[k>>3]>>(k&7)&1 and mid.y+k/7-3>188:
							shown += 1
					shown += told[8].filter(func(r): return isle.has(Vector2i(r[1].round()))).size()+int(told[6])+told[14].own[4]
			check(on==0,"never on the islet from %s at %d (%d)" % [body,hour,on])
			check(shown==0,"nor told of a square of it, a soul on it or the way (%d)" % shown)
			# And they can always get away from there.
			for i in 900:
				w.steer(a,a.sequence+1,a.light.point.direction_to(Vector2(1440,5950)),true)
				w.step()
			check(a.light.point.distance_to(Vector2(1440,5950))<8,"nor stuck (%s from %s)" % [a.light.point,body])
			raised(a)
	w.habitat.motion.map.open_sites.erase("lagoon")
	# Somebody who has been there.
	for n in range(6000,6124):
		shore.tread(Vector2(1440,n))
	check(shore.found==1,"over there, once")
	a.book.walks.tiles = shore.tiles.duplicate()
	a.book.walks.found = shore.found
	w.clock.hour = 13.0
	a.fight.motion.point = Vector2(1440,5990)
	fall(a)
	act(a,"wisp","","on")
	for i in 700:
		w.steer(a,a.sequence+1,a.light.point.direction_to(Vector2(1440,6110)),true)
		w.step()
	check(a.light.point.distance_to(Vector2(1440,6110))<8,"back to Pip by day, over the water")
	raised(a)
	# The cove under the cliff on the south shore, from the top of it.
	a.book.walks.found = 0
	a.book.walks.read("")
	for e in range(860,980,2):
		for n in range(1960,2003,2):
			if dry.call(Vector2(e,n)):
				a.book.walks.tread(Vector2(e,n))
	check(a.book.walks.found==0 and a.book.walks.knows(Vector2(912,2012)),"the cliff shares a square with the cove")
	a.fight.motion.point = Vector2(910,1990)
	fall(a)
	a.fight.motion.point = Vector2(910,1990)
	act(a,"wisp","","on")
	var inside := 0
	for i in 900:
		w.steer(a,a.sequence+1,a.light.point.direction_to(Vector2(900+i%60,2038)),true)
		w.step()
		inside += int(a.light.point.distance_to(Vector2(913,2037))<33.9)
	check(inside==0 and read(a)[8].is_empty(),"and shows neither it nor who lives there")
	raised(a)
	a.book.walks.tread(Vector2(912,2030))
	check(a.book.walks.found==2,"standing in it is finding it")
	know(a,TOWN,8)
	put(a,TOWN)

# The glow of each settlement one has been to, along ground one knows.
func help():
	var havens: Array = Wisp.DATA.havens
	var town: Vector2 = havens[0]
	a.book.walks.read("")
	# From town a road east, then north, then back west: help is not the way the
	# bird flies.
	var p := town
	for to in [town+Vector2(400,0),town+Vector2(400,300),town+Vector2(40,300)]:
		while p!=to:
			p = p.move_toward(to,2)
			a.book.walks.tread(p)
	a.fight.motion.point = p
	fall(a)
	a.fight.motion.point = p
	act(a,"wisp","","on")
	go(a,Vector2.ZERO,3,false)
	check(a.light.glows.size()==1 and a.light.glows[0][0]==0,"one they have been to, one glow")
	check(a.light.glows[0][1].x>.9,"which leads back the way they came (%s)" % a.light.glows[0][1])
	var told: Array = read(a)[14].own[3]
	check(told.size()==1 and told[0][1].distance_to(a.light.glows[0][1])<.03,"and is told to them")
	check(not read(b)[14].has("own"),"and to nobody else")
	var steps := 0
	while a.light.glows and steps<4000:
		go(a,a.light.glows[0][1],1)
		steps += 1
	check(a.light.point.distance_to(town)<45,"whoever follows it gets there (%.0f m in %.0f s)" % [a.light.point.distance_to(town),steps/60.0])
	check(a.light.glows.is_empty(),"and it goes out by the real lights")
	raised(a)
	# Two of them, and one never visited however near.
	a.book.walks.read("")
	for haven in [havens[1],havens[2]]:
		p = Vector2(4900,3900)
		while p!=haven:
			p = p.move_toward(haven,2)
			a.book.walks.tread(p)
	a.fight.motion.point = Vector2(4900,3900)
	fall(a)
	a.fight.motion.point = Vector2(4900,3900)
	act(a,"wisp","","on")
	go(a,Vector2.ZERO,10,false)
	check(a.light.glows.map(func(g): return g[0])==[1,2] and a.light.glows[0][2]>a.light.glows[1][2],"the nearest is the brightest %s" % [a.light.glows])
	raised(a)
	# Somebody who has been everywhere.
	a.book.walks.read("")
	for key in w.habitat.motion.map.tile_keys:
		a.book.walks.tiles[key] = Walks.EVERY
	fall(a)
	act(a,"wisp","","on")
	var worst := 0
	var all := 0
	var ticks := 0
	while not a.light.way.done() and ticks<20000:
		var t := Time.get_ticks_usec()
		a.light.way.spread()
		worst = maxi(worst,Time.get_ticks_usec()-t)
		all += Time.get_ticks_usec()-t
		ticks += 1
	print("Everywhere: %d ways worked out in %.0f s, %d us a tick, at most %d" % [a.light.way.fields.size(),ticks/60.0,all/ticks,worst])
	check(a.light.way.fields.size()==havens.size(),"every settlement")
	raised(a)
	check(a.light==null,"gone with the light")
	know(a,TOWN,8)
	put(a,TOWN)

# Ten lights among ten travellers.
func crowd():
	var c := World.new(Motion.new(),"user://wisp-crowd/")
	c.habitat.only([])
	var names := ["Ada","Bea","Cid","Dov","Eli","Fay","Gus","Hal","Ivy","Jon","Kit","Lea","Max","Ned","Ona","Pia","Quy","Rex","Sue","Tom"]
	for i in 20:
		c.join(names[i],i+1)
		var g = c.people[names[i]]
		know(g,TOWN,8)
		g.fight.motion.point = TOWN+Vector2.from_angle(i*TAU/10)*(4 if i<10 else 120)
	var plain := Protocol.encode_snapshot(c.snapshot(c.people.Ada),c.habitat.actors).size()
	for i in range(10,20):
		var g = c.people[names[i]]
		g.fight.player.health = 0
		g.fight.player.lain = 2
		c.step()
		c.action(g,g.request+1,"wisp","","on")
		g.light.point = TOWN+Vector2.from_angle(i)*6
	c.step()
	var told := Protocol.encode_snapshot(c.snapshot(c.people.Ada),c.habitat.actors)
	var frame := Protocol.decode_snapshot(told,Encounter.index_of_ids(c.habitat.actors))
	check(frame[14].lights.size()==10 and frame[1].size()==10,"ten people and ten lights")
	check(told.size()-plain<=41,"ten lights take %d bytes" % (told.size()-plain))
	var one := Protocol.encode_snapshot(c.snapshot(c.people.Kit),c.habitat.actors)
	print("Ten travellers together: ",plain," bytes for one of them. With ten lights among them: ",told.size(),". For one of the lights: ",one.size())
	check(Protocol.decode_snapshot(one,{})[14].lights.size()==9,"a light sees the others")
	var t := Time.get_ticks_usec()
	for i in 600:
		for k in range(10,20):
			c.steer(c.people[names[k]],c.people[names[k]].sequence+1,Vector2.from_angle(i*.01+k),true)
		c.step()
	var with_ := (Time.get_ticks_usec()-t)/600.0
	for i in range(10,20):
		c.people[names[i]].light = null
	c.adrift.clear()
	t = Time.get_ticks_usec()
	for i in 600:
		for k in range(10,20):
			c.steer(c.people[names[k]],c.people[names[k]].sequence+1,Vector2.from_angle(i*.01+k),true)
		c.step()
	print("A step of that world: %.0f us with ten lights moving, %.0f us with the ten only lying there" % [with_,(Time.get_ticks_usec()-t)/600.0])

# ------------------------------------------------------------ solo play

func alone():
	change_scene_to_file("res://coast.tscn")
	await process_frame
	await process_frame
	var coast = current_scene
	coast.book.voyage = {}
	coast.disembark()
	coast.fight.invincible = true
	coast.set_physics_process(false)
	var from: Vector2 = coast.motion.resume(TOWN+Vector2(-8,-8))
	coast.arrive(from)
	coast.place_helper()
	check(coast.helper!=null and coast.friend!=null,"a friend waits")
	for x in range(-6,7):
		for y in range(-6,7):
			coast.book.walks.add(Walks.square(from)+Vector2i(x,y))
	coast.arrive(from+Vector2(-25,-22))
	var body: Vector2 = coast.motion.point
	coast.dev.use("fall")
	check(coast.fight.player.health<=0,"one falls at will")
	coast._physics_process(World.DT)
	tap(coast,KEY_SPACE)
	check(not coast.drift.out(),"no getting up by accident")
	breathe(coast)
	check("Space" in coast.action.text and "E " in coast.action.text,"both ways are told (%s)" % coast.action.text)
	tap(coast,KEY_SPACE)
	check(coast.drift.out(),"Space gets up")
	coast._physics_process(World.DT)
	for i in 700:
		coast.drift.drift(coast.motion.point.direction_to(from) if coast.motion.point.distance_to(from)>3 else Vector2.ZERO,coast.motion.point.distance_to(from)>3,World.DT)
		coast._physics_process(World.DT)
		if coast.friend.following:
			break
	check(coast.friend.following,"found by the friend")
	coast.persist()
	var saved = JSON.parse_string(FileAccess.get_file_as_string(Book.SAVE))
	check(saved==null or Vector2(saved.state.x,saved.state.n).distance_to(body)<.1,"saved with the body")
	var steps := 0
	while coast.fight.player.health<=0 and steps<60*60:
		steps += 1
		var goal: Vector2 = coast.helper_at.move_toward(body,6)
		var gap: float = coast.motion.point.distance_to(goal)
		coast.following = true
		coast.drift.own.drift(coast.motion.map,coast.motion.point.direction_to(goal)*minf(1,gap/8),gap>.5,World.DT)
		coast.motion.point = coast.drift.own.point
		coast.following = false
		coast._physics_process(World.DT)
		if steps%60==0:
			await process_frame
	check(coast.fight.player.health>0,"led back, the friend raises you (after %.0f s)" % (steps/60.0))
	check(not coast.drift.out() and coast.motion.point.distance_to(body)<1.5 and coast.hero.fallen==0,"and you are in your body, on your feet")
	for i in 90:
		coast._physics_process(World.DT)
	check(coast.drift.amount==0 and coast.drift.home==0 and not coast.drift.mist.visible and coast.meadow.visible and coast.hero.visible,"the mist is gone and all is there again")
	# Leaving with E, and starting again, while one is out.
	coast.dev.use("fall")
	breathe(coast)
	tap(coast,KEY_SPACE)
	check(coast.drift.out(),"up again")
	coast._physics_process(World.DT)
	coast.interact()
	for i in 40:
		coast._physics_process(World.DT)
	coast.interact()
	check(coast.fight.player.health>0 and not coast.drift.out(),"to ground from wherever the light is")
	coast._physics_process(World.DT)
	coast.dev.use("fall")
	breathe(coast)
	tap(coast,KEY_SPACE)
	check(coast.drift.out(),"up again")
	coast._physics_process(World.DT)
	coast.reset(false)
	coast._physics_process(World.DT)
	check(not coast.drift.out() and coast.fight.player.health>0,"and a new start begins again")
	coast.queue_free()
	await process_frame

func breathe(coast):
	for i in 100:
		coast._physics_process(World.DT)

func tap(coast,key: int):
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	coast._unhandled_input(e)
