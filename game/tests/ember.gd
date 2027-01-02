# The coal, the glass and the ember (0.62, coal.gd, sunglass.gd). SPOILERS.
# Sella's coal and how helping wakes it, the lighting by two people and by one
# with the keeper, straying, cloud and night, what a client may not do, old
# saves, and the pledge at the end.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/ember.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Coal = preload("res://coal.gd")
const Needs = preload("res://needs.gd")
const Sunglass = preload("res://sunglass.gd")
const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const Protocol = preload("res://protocol.gd")
const Skies = preload("res://skies.gd")
const DT := World.DT
var failures := 0
var n := 0
var w: World
var glass
var digits := RegEx.create_from_string("[0-9]")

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
	w = World.new(Motion.new(),"user://ember/")
	w.habitat.only([])
	w.clock.running = false
	w.weather.start(w.clock,["weather=clear"])
	glass = w.glass
	w.join("Mara",1)
	w.join("Thorn",2)
	sums()
	waking()
	tovin()
	together()
	alone()
	straying()
	sun_and_cloud()
	strangers()
	saves()
	wire()
	gone_dark()
	await solo()
	print("Ember failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ help

func act(g,verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(g,n,verb,id,key)

func stand(g,at: Vector2,level:=0):
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = at
	g.fight.motion.storey = level
	g.fight.motion.velocity = Vector2.ZERO

func meet(g,id: String) -> Dictionary:
	act(g,"bye")
	stand(g,Residents.PEOPLE[id].place+Vector2(1.25,0))
	return act(g,"meet",id)

func keys(said: Dictionary) -> Array:
	return said.get("offers",[]).map(func(o): return o[0])

func at_hour(hour: float,sky:="clear"):
	w.weather.held = sky
	w.clock.hour = hour
	w.clock.day = floorf(w.clock.day)+hour/24.0
	w.weather.follow(w.clock)

func fresh(g):
	g.book.profession = "Traveller"
	g.book.coal = Coal.NONE
	g.book.stone = false
	g.book.visits.erase(Coal.LIT)
	g.book.visits.erase(Coal.CALLED)

func on_ring(way: float) -> Vector2:
	return glass.centre+Lighthouse.way(way,2.7)

# Seconds of play, with those two kept where they should be by hand.
func pass_time(seconds: float,up,down) -> float:
	var t := 0.0
	while t<seconds:
		if up:
			stand(up,on_ring(glass.gleam),Lighthouse.GALLERY)
		if down:
			stand(down,glass.centre+glass.spot())
		w.step()
		t += DT
		if down and Coal.lit(down.book):
			return t
	return t

func clear_glass():
	for g in w.people.values():
		stand(g,Vector2(1440,3930))
	for i in 400:
		w.step()
	check(not glass.busy() and glass.heat==0,"nothing goes on by itself")

func said_since(mark: int) -> Array:
	return w.folk.said.slice(mark).filter(func(line): return line[0]=="keeper").map(func(line): return line[1])

# ------------------------------------------------------------ sums

func sums():
	check(glass.present(),"there is a glass")
	check(Residents.PEOPLE.has("keeper") and Residents.PEOPLE.keeper.home.distance_to(glass.centre)<Sunglass.HALL,"and a keeper in the hall")
	var before := 0.0
	for i in range(0,51):
		var h := lerpf(Sunglass.FROM,Sunglass.UNTIL,i/50.0)
		var now := Sunglass.azimuth(h)
		check(now>before,"the Sun goes round, %.1f h: %.0f" % [h,now])
		before = now
	check(Sunglass.azimuth(Sunglass.FROM)<110 and absf(Sunglass.azimuth(12.6)-180)<12 and before>290,"by the south")
	# The brass line is walked at an even pace and comes back to where it began.
	var least := INF
	var most := 0.0
	for i in 200:
		var step := Sunglass.spot_at(i/200.0).distance_to(Sunglass.spot_at((i+1)/200.0))
		least = minf(least,step)
		most = maxf(most,step)
	check(most<least*1.25,"evenly (%.4f to %.4f)" % [least,most])
	check(Sunglass.spot_at(0).distance_to(Sunglass.spot_at(1))<.01,"and round again")
	var m = w.people.Mara.fight.motion
	m.ensure_at(glass.centre)
	m.storey = 0
	for i in 100:
		for astray in [-Sunglass.LOST,0.0,Sunglass.LOST]:
			var p: Vector2 = glass.centre+Sunglass.cast_at(i/100.0,180+astray,180)
			check(m.clear_spot(p),"wherever the light lies somebody can stand %s" % (p-glass.centre))
	m.storey = Lighthouse.GALLERY
	for way in range(98,343,3):
		check(m.clear_spot(on_ring(way)),"and all along the ring, %d" % way)
	m.storey = 0

# ------------------------------------------------------------ the coal

func waking():
	var g = w.people.Mara
	at_hour(9)
	fresh(g)
	g.book.absorb(12)
	var hello := meet(g,"care")
	check("Healers begin with me" in hello.message,"Sella says where healing begins")
	check(not act(g,"answer","care","pledge Healer").get("message","").begins_with("White linen") and g.book.profession=="Traveller","no shortcut")
	var given := act(g,"answer","care","Healer")
	check(given.message==Coal.DATA.sella.gives and given.review=="trial" and g.book.coal==0,"she gives a coal")
	check(Coal.DATA.coal[0].title in Needs.pocket(g.book),"which is in the pocket: "+Needs.pocket(g.book))
	check(act(g,"answer","care","Healer").message==Coal.DATA.sella.waits[0] and g.book.coal==0,"one is enough")
	check("missing" in g.book.quest_hint(),"the hint says what people are like, and no more")
	act(g,"answer","care","pledge Healer")
	check(g.book.profession=="Traveller","a cold coal makes nobody a Healer")
	# Everyone they help warms it, today's or tomorrow's, until it is awake.
	var helped := 0
	var day := floori(w.clock.day)
	while helped<Coal.enough():
		var before: int = g.book.coal
		for id in Needs.today(day):
			var need: Dictionary = Needs.today(day)[id]
			if not need.has("place") or helped>=Coal.enough():
				continue
			w.clock.day = day+9/24.0
			stand(g,Needs.at(need))
			act(g,"find")
			meet(g,id)
			var thanks := act(g,"answer",id,Needs.GIVE)
			check(need.thanks.any(func(t): return t in thanks.message),"thanks from %s" % id)
			helped += 1
			check(g.book.coal==helped,"it notices, %d" % helped)
			check(Coal.DATA.coal[helped].feels in str(g.fight.messages) if "messages" in g.fight else true,"and says so")
			if helped<Coal.enough():
				check(not Coal.awake(g.book) and Coal.DATA.sella.waits[helped] in meet(g,"care").message,"Sella sees it, %d" % helped)
		check(g.book.coal>=before,"never colder")
		day += 1
	check(Coal.awake(g.book),"five people wake it")
	check(Coal.DATA.sella.ready in meet(g,"care").message,"Sella says so, and doesn’t say where")
	check(Coal.warm(g.book)=="" and g.book.coal==Coal.enough(),"it can’t be more than awake")
	check("Sella" in g.book.quest_hint() and "lighthouse" not in g.book.quest_hint().to_lower(),"and the hint is to ask her")
	for step in Coal.DATA.coal:
		check(not digits.search(step.title+step.feels),"never a figure: "+step.title)
	for line in Coal.DATA.sella.values().filter(func(x): return x is String)+Coal.DATA.sella.waits:
		check("lighthouse" not in line.to_lower() and "shrine" not in line.to_lower(),"Sella doesn’t give it away: "+line)
	# Nothing notices when there is no coal. A Fighter's does (tests/halfway.gd).
	var b = w.people.Thorn
	fresh(b)
	check(Coal.warm(b.book)=="" and b.book.coal==Coal.NONE,"no coal, nothing to notice")
	b.book.profession = "Fighter"
	b.book.coal = 3
	check(Coal.warm(b.book)==Coal.DATA.coal[4].feels and b.book.coal==4,"a Fighter’s wakes as well")
	fresh(b)

func tovin():
	var g = w.people.Thorn
	fresh(g)
	at_hour(10)
	w.folk.start(10)
	var ask: String = Needs.FETCH+"hospice"
	g.book.slips = {}
	check(ask not in keys(meet(g,"host")),"nobody thinks of Tovin at first")
	check(Needs.ASK not in keys(meet(g,"hospice")),"and he doesn’t ask")
	act(g,"answer","host",ask)
	check(g.book.errands.held.is_empty(),"not even if a client does")
	g.book.slips = {"quay":2,"care":1,"loom":1}
	g.book.coal = Coal.enough()-1
	check(ask in keys(meet(g,"host")),"somebody who has been about a while might")
	check(Needs.DATA.quiet.handed in act(g,"answer","host",ask).message,"Orris has a cup")
	check(Needs.GIVE in keys(meet(g,"hospice")),"for Tovin")
	var said := act(g,"answer","hospice",Needs.GIVE)
	check(Needs.DATA.quiet.thanks[0] in said.message and not said.has("sits"),"he takes it")
	check(Residents.PEOPLE.hospice.seated and Coal.awake(g.book),"and sits, and the coal is awake")
	check(ask not in keys(meet(g,"host")),"once a day")
	stand(g,Residents.PEOPLE.hospice.place+Vector2(5,0))
	for i in int((Needs.DATA.quiet.sits+2)/DT):
		w.step()
	check(not Residents.PEOPLE.hospice.seated,"and gets up again")
	w.folk.home()
	fresh(g)

# ------------------------------------------------------------ the lighting

func together():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(11)
	clear_glass()
	b.book.profession = "Fighter"
	g.book.coal = Coal.enough()
	# Really walked, a little late and never quite right, as people do.
	stand(g,glass.centre+Vector2(-2,-2))
	stand(b,on_ring(150),Lighthouse.GALLERY)
	var t := 0.0
	var mark: int = w.folk.said.size()
	var seen := [glass.gleam,glass.spot()]
	while t<240 and not Coal.lit(g.book):
		if int(t/DT)%24==0:
			seen = [glass.gleam,glass.spot()]
		for pair in [[b,on_ring(seen[0])],[g,glass.centre+seen[1]]]:
			var way: Vector2 = pair[1]-pair[0].fight.motion.point
			w.steer(pair[0],pair[0].sequence+1,way.normalized()*clampf(way.length()*1.1,.2,.7),way.length()>.18)
		w.step()
		t += DT
	check(Coal.lit(g.book),"two people light it")
	check(t>55 and t<150,"in a minute or two (%.0f s)" % t)
	print("  two people took %.0f s" % t)
	check(g.book.coal==Coal.NONE and Coal.title(g.book)=="","and the coal is one no longer")
	check(not Coal.lit(b.book) and b.book.profession=="Fighter","whoever helps has nothing but the thanks")
	var lines := said_since(mark)
	check(lines.any(func(l): return l in Coal.DATA.keeper.calls.begin) and lines.any(func(l): return l in Coal.DATA.keeper.calls.lit),"the keeper has something to say: %s" % [lines])
	check(lines.size()<30,"but not all the time (%d)" % lines.size())
	check(glass.flash>.5,"and it can be seen from outside")
	check("Healer" not in g.book.profession,"it isn’t a pledge")
	check(Coal.DATA.keeper.golden in meet(g,"keeper").message,"the keeper saw nothing")
	check(Coal.DATA.sella.lit in meet(g,"care").message,"Sella sees it")
	var terms := act(g,"answer","care","Healer")
	check(terms.review=="Healer" and terms.message==Coal.DATA.sella.terms,"and says what it means")
	act(g,"answer","care","pledge Healer")
	check(g.book.profession=="Healer" and g.book.stone and not Coal.lit(g.book) and not g.book.quest_hint(),"a Healer, ember in hand")
	b.book.profession = "Traveller"

func alone():
	var g = w.people.Mara
	at_hour(14)
	clear_glass()
	fresh(g)
	g.book.coal = Coal.enough()
	stand(g,glass.centre+glass.spot())
	pass_time(20,null,g)
	check(glass.heat==0 and glass.strength==0,"nothing happens by itself")
	var hello := meet(g,"keeper")
	check(hello.message==Coal.DATA.keeper.warm and "glass" in keys(hello) and "how" in keys(hello),"the keeper feels the warmth")
	check(act(g,"answer","keeper","how").message==Coal.DATA.keeper.told,"and can explain")
	var yes := act(g,"answer","keeper","glass")
	check(yes.message==Coal.DATA.keeper.yes and not yes.has("turn") and glass.asked=="Mara","and takes the rope")
	var t := pass_time(240,null,g)
	check(Coal.lit(g.book),"so it can be done alone")
	check(t>90 and t<140,"though it takes longer (%.0f s)" % t)
	check(glass.asked=="","and the rope is put away")

func straying():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(11)
	clear_glass()
	fresh(g)
	g.book.coal = Coal.enough()
	pass_time(4,b,g)
	pass_time(30,b,g)
	var warm: float = glass.heat
	check(warm>.35 and warm<.6,"half way (%.2f)" % warm)
	# The coal strays.
	for i in int(6/DT):
		stand(b,on_ring(glass.gleam),Lighthouse.GALLERY)
		stand(g,glass.centre+Vector2(-3.2,-2.4))
		w.step()
	check(glass.heat<warm-.1 and glass.heat>0,"it cools out of the light (%.2f)" % glass.heat)
	pass_time(3,b,g)
	warm = glass.heat
	check(warm>0,"and can be picked up again")
	# The glass strays.
	for i in int(6/DT):
		stand(b,on_ring(glass.gleam+70 if glass.gleam<200 else glass.gleam-70),Lighthouse.GALLERY)
		stand(g,glass.centre+glass.spot())
		w.step()
	check(glass.strength<.1 and glass.heat<warm,"it cools when the glass looks elsewhere (%.2f)" % glass.heat)
	# Out of the door with it.
	stand(g,glass.centre+Vector2(0,-9))
	pass_time(1,b,null)
	check(glass.heat==0 and glass.holder=="","walking out ends it")
	check(Coal.awake(g.book),"but the coal stays awake")

func sun_and_cloud():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(12)
	clear_glass()
	g.book.coal = Coal.enough()
	pass_time(4,b,g)
	pass_time(25,b,g)
	var warm: float = glass.heat
	var light: Vector2 = glass.spot()
	at_hour(12.05,"cloudy")
	pass_time(3,b,g)
	check(glass.sky=="cloud","cloud over the tower")
	var held: float = glass.heat
	pass_time(20,b,g)
	check(is_equal_approx(glass.heat,held) and held>=warm-.01,"a cloud makes both wait and loses nothing")
	check(glass.outlook()=="cloud","and the keeper says so")
	for sky in ["drizzle","storm"]:
		at_hour(12.05,sky)
		pass_time(4,b,g)
		check(glass.sky=="cloud","nor in a "+sky)
	at_hour(12.1)
	var t := pass_time(80,b,g)
	check(Coal.lit(g.book),"it goes on where it was (%.0f s more)" % t)
	# By night there is nothing to catch.
	fresh(g)
	g.book.coal = Coal.enough()
	for hour in [23.0,3.0,6.5,20.0]:
		at_hour(hour)
		clear_glass()
		pass_time(5,b,g)
		check(glass.sky=="night" and glass.heat==0 and glass.strength==0,"not at %.1f" % hour)
		stand(b,Vector2(1440,3930))
		meet(g,"keeper")
		var no := act(g,"answer","keeper","glass")
		check(no.message==Coal.DATA.keeper.night.format({"wait":Coal.till_morning(w.clock.hour)}) and not "{" in no.message and glass.asked=="","and the keeper says so")
	# Under an ordinary sky the clouds pass. How long is the wait?
	var weather = w.weather
	var blocked := 0
	var longest := 0
	var row := 0
	for i in 3000:
		var covered := Sunglass.hidden({"fall":0.0,"cloud":.35,"day":100.0+i*2.0/w.clock.DAY},glass.centre)
		if covered>.5:
			blocked += 1
			row += 1
			longest = maxi(longest,row)
		else:
			row = 0
	check(blocked/3000.0>.1 and blocked/3000.0<.55 and longest*2<120,"clouds come and go: %.0f%% of the time, %d s at the longest" % [blocked/30.0,longest*2])
	print("  under a fair sky the glass is covered %.0f%% of the time, for %d s at the longest" % [blocked/30.0,longest*2])
	# And over the years: how much of the day can it be done at all?
	var could := 0
	var tried := 0
	for i in 4000:
		var when := i*.21+.013
		var hour := fposmod(when,1.0)*24.0
		if hour<Sunglass.FROM or hour>Sunglass.UNTIL:
			continue
		tried += 1
		weather.held = ""
		var now: Dictionary = weather.sky(when)
		could += int(Sunglass.hidden({"fall":now.fall,"cloud":now.cloud,"day":when},glass.centre)<.5)
	print("  by day the Sun reaches the glass %.0f%% of the time" % (100.0*could/tried))
	check(could/float(tried)>.45,"most days it can be done")
	# The same sums as the shadows on the grass.
	var drawn = Skies.new()
	drawn.cloud = .5
	drawn._seconds = 100.4*w.clock.DAY
	check(is_equal_approx(drawn.shade_at(glass.centre),Skies.shade_over(glass.centre,.5,100.4*w.clock.DAY)),"it is the cloud that can be seen")
	drawn.free()

# ------------------------------------------------------------ who else

func strangers():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(13)
	clear_glass()
	fresh(g)
	fresh(b)
	# Anyone can turn the glass and find the light, without a coal between them.
	pass_time(8,b,null)
	check(glass.strength>.9 and glass.heat==0,"anybody can find out what the glass does")
	stand(g,glass.centre+glass.spot())
	pass_time(10,b,g)
	check(glass.heat==0 and glass.holder=="","and stand in it")
	# A cold coal is refused, by the light and by the keeper.
	g.book.coal = Coal.enough()-1
	var mark: int = w.folk.said.size()
	pass_time(20,b,g)
	check(glass.heat==0 and g.book.coal==Coal.enough()-1,"a sleeping coal stays asleep")
	check(said_since(mark).filter(func(l): return l in Coal.DATA.keeper.calls.cold).size()==1,"and the keeper says so once")
	stand(b,Vector2(1440,3930))
	var hello := meet(g,"keeper")
	check(hello.message==Coal.DATA.keeper.chilly and keys(hello)==["glass"],"the keeper knows of nothing")
	check(act(g,"answer","keeper","glass").message==Coal.DATA.keeper.cold and glass.asked=="","and won’t")
	# Without one at all, or with nothing said, or from afar.
	g.book.coal = Coal.NONE
	check(keys(meet(g,"keeper")).is_empty(),"to anybody else it is a lighthouse")
	act(g,"answer","keeper","glass")
	check(glass.asked=="","whatever a client says")
	g.book.coal = Coal.enough()
	act(g,"bye")
	stand(g,Vector2(1440,3930))
	act(g,"answer","keeper","glass")
	check(glass.asked=="","or from wherever")
	act(g,"answer","care","glass")
	check(glass.asked=="" and not Coal.lit(g.book),"or to whomever")
	# Two coals: one at a time, and nobody takes over the other's warmth.
	b.book.coal = Coal.enough()
	w.join("Pearl",3)
	var c = w.people.Pearl
	for i in int(20/DT):
		stand(c,on_ring(glass.gleam),Lighthouse.GALLERY)
		stand(g,glass.centre+glass.spot())
		stand(b,glass.centre+(glass.spot() if i>200 else Vector2(-3,-2)))
		w.step()
	check(glass.holder=="Mara" and glass.heat>.15,"the first goes on")
	var warm: float = glass.heat
	stand(g,Vector2(1440,3930))
	for i in 30:
		stand(c,on_ring(glass.gleam),Lighthouse.GALLERY)
		stand(b,glass.centre+glass.spot())
		w.step()
	check(glass.holder=="Thorn" and glass.heat<warm*.3,"and the next begins afresh")
	# The fallen and the gone hold nothing.
	c.fight.player.health = 0
	pass_time(3,null,b)
	check(glass.turner=="","the fallen turn nothing")
	c.fight.player.health = 100
	w.leave("Pearl")
	pass_time(3,null,b)
	check(glass.turner=="" and glass.strength<.05,"nor do the departed")
	fresh(g)
	fresh(b)

# ------------------------------------------------------------ saves

func reread(data: Dictionary) -> Book:
	var book := Book.new()
	book.bind(Encounter.new())
	book.restore_record(JSON.parse_string(JSON.stringify(data)))
	return book

func saves():
	var book := Book.new()
	book.bind(Encounter.new())
	check(not book.record().has("coal"),"no coal, nothing saved")
	book.coal = 3
	var kept := book.record()
	book.file = "user://ember-save.json"
	check(kept.coal==3 and book.save() and book.archive.read(book.file,Book.ITEMS,Book.LESSONS).coal==3.0,"a coal is saved")
	check(reread(kept).coal==3,"and read back")
	for bad in [-3,99,2.5,"warm",[],null]:
		var d := kept.duplicate(true)
		d.coal = bad
		var hurt := reread(d)
		d = JSON.parse_string(FileAccess.get_file_as_string(book.file))
		d.merge({"coal":bad,"slips":bad,"errands":bad},true)
		check(book.archive.valid(d,Book.ITEMS,Book.LESSONS),"and never loses the traveller")
		check(hurt.coal>=Coal.NONE and hurt.coal<=Coal.enough() and Needs.pocket(hurt)!=null,"a spoiled one does no harm")
	# Half way through the old trial: the spring had answered.
	var old := kept.duplicate(true)
	old.version = 16
	preload("res://tests/places.gd").before_neck(old)
	old.erase("coal")
	old.visits = ["care",Coal.CALLED]
	var g = w.people.Mara
	var half := reread(old)
	check(half.quest_hint()=="Ask Sella about healing, at the font","somebody the spring had answered is told where to go")
	g.book.visits.assign(half.visits)
	g.book.profession = "Traveller"
	g.book.coal = Coal.NONE
	at_hour(10)
	meet(g,"care")
	check(act(g,"answer","care","Healer").message==Coal.DATA.sella.spring and Coal.awake(g.book) and Coal.CALLED not in g.book.visits,"and has a coal that is awake")
	fresh(g)
	# With Pip's stone in their pocket: it is an ember by now.
	old.visits = ["care",Coal.LIT]
	var nearly := reread(old)
	check(Coal.lit(nearly) and "ember" in nearly.quest_hint(),"somebody with an unbound stone has an ember")
	nearly.reviewing = "Healer"
	check(nearly.choose("Healer") and nearly.stone,"and only has to say so")
	# Healers keep everything.
	var healer := kept.duplicate(true)
	healer.version = 16
	preload("res://tests/places.gd").before_neck(healer)
	healer.erase("coal")
	healer.profession = "Healer"
	healer.stone = true
	healer.lessons.merge({"Mending":4000,"Spirit":3000},true)
	var mended := reread(healer)
	check(mended.profession=="Healer" and mended.stone and mended.lessons.Mending==4000 and not Coal.carried(mended) and mended.quest_hint()=="","a Healer is as they were")
	healer["coal"] = 4
	check(reread(healer).coal==Coal.NONE,"and has no use for a coal")

# ------------------------------------------------------------ what a client is told

func wire():
	var g = w.people.Mara
	var b = w.people.Thorn
	at_hour(12)
	clear_glass()
	fresh(g)
	g.book.coal = Coal.enough()
	var idle := Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors)
	check(Protocol.decode_snapshot(idle,w.habitat.actors)[12]==[],"nothing while nothing goes on")
	pass_time(20,b,g)
	var frame := w.snapshot(g)
	var sent := Protocol.encode_snapshot(frame,w.habitat.actors)
	var got: Array = Protocol.decode_snapshot(sent,w.habitat.actors)[12]
	var want: Array = glass.state()
	check(got.size()==6,"the glass at work")
	for i in 6:
		check(absf(got[i]-want[i])<.011,"field %d: %.3f, %.3f" % [i,got[i],want[i]])
	check(sent.size()<1200,"in one datagram (%d bytes)" % sent.size())
	check(Protocol.decode_snapshot(sent+PackedByteArray([7]),w.habitat.actors)==[],"and nothing after it")
	# Whoever looks on sees a coal in a hand, and nothing about whose it is to be.
	var other: Array = w.snapshot(b)[1].Mara
	check(other[16]==true and other[15]=="Traveller","the coal is out for others to see")
	stand(g,glass.centre+Vector2(0,-12))
	w.step()
	check(w.snapshot(b)[1].Mara[16]==false,"and only in the hall")
	stand(b,Vector2(2600,4300))
	check(w.snapshot(b)[12]==[],"far away nothing is told")
	var view: Dictionary = g.book.view()
	check(view.coal==Coal.DATA.coal[-1].title and not digits.search(str(view.coal)),"how awake it is only in words")
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(view)
	check(client.coal==Coal.NONE and client.coal_title()==view.coal and view.coal in Needs.pocket(client),"which the satchel shows")

# ------------------------------------------------------------ gone dark

func healer(g):
	g.book.profession = "Healer"
	g.book.dark = false
	g.book.show_stone(true)
	g.fight.player.health = 100

func fall(g):
	g.fight.player.health = 0
	act(g,"return")

# One Healer pressing toward another for some seconds.
func press(from,to,seconds: float,apart:=1.1):
	for i in int(seconds/DT):
		stand(from,to.fight.motion.point+Vector2(apart,0))
		w.steer(from,from.sequence+1,Vector2(-1,0),true)
		w.step()
	from.halt()

func gone_dark():
	var g = w.people.Mara
	var b = w.people.Thorn
	var open := Vector2(1440,3925)
	at_hour(12)
	clear_glass()
	fresh(g)
	fresh(b)
	# Nobody but a Healer has anything to go out.
	g.book.coal = 3
	fall(g)
	check(not g.book.dark and g.book.coal==3,"a Traveller’s coal is as it was")
	healer(g)
	healer(b)
	check(g.book.ember()==1 and g.fight.care.equipped(g.book),"a Healer’s ember burns")
	check(not g.book.record().has("dark"),"and nothing is said of it")
	# Raised is not departed.
	g.fight.player.health = 0
	g.fight.player.health = 40
	w.step()
	check(not g.book.dark,"being raised doesn’t put it out")
	fall(g)
	check(g.book.dark and g.book.ember()==0 and g.book.stone,"departing does")
	check(not g.fight.care.equipped(g.book),"and then it mends nobody")
	check(g.fight.player.health>0 and "dark" in g.book.quest_hint(),"which is said")
	g.fight.player.health = 30
	act(g,"mend","","on")
	check(not g.fight.care.self_active,"nor themselves")
	fall(g)
	check(g.book.dark,"twice is no worse")
	check(reread(g.book.record()).dark,"it is saved")
	var spoiled: Dictionary = g.book.record()
	for bad in ["yes",1,null,[]]:
		spoiled.dark = bad
		check(not reread(spoiled).dark,"and only the plain truth is read back")
	check(g.book.view().dark==true,"the client is told")
	var row: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors),w.habitat.actors)[1].Mara
	check(row[35]==true and row[15]=="Healer","and so is everybody who can see it")
	check(Coal.DATA.sella.dark in meet(g,"care").message and Coal.DATA.keeper.dark in meet(g,"keeper").message,"Sella and Cobb know about it")
	check(keys(meet(g,"keeper")).is_empty(),"nobody has to turn anything")
	# From another Healer's, close to, and from nobody else's.
	act(g,"bye")
	stand(g,open)
	b.fight.player.health = 100
	press(b,g,3.0,4.0)
	check(g.book.dark,"not from over there")
	b.book.show_stone(false)
	press(b,g,3.0)
	check(g.book.dark,"nor from a pocket")
	b.book.show_stone(true)
	b.book.dark = true
	press(b,g,3.0)
	check(g.book.dark and b.book.dark,"nor from one that is dark itself")
	b.book.dark = false
	b.book.profession = "Fighter"
	press(b,g,3.0)
	check(g.book.dark,"nor from a Fighter")
	healer(b)
	press(b,g,.8)
	check(g.book.dark,"it takes a moment")
	press(b,g,2.0)
	check(not g.book.dark and not b.book.dark and g.fight.care.equipped(g.book),"and then both of them burn")
	# In the lighthouse, by itself, in the middle of the night.
	fall(g)
	check(g.book.dark,"out again")
	stand(b,open)
	at_hour(1)
	stand(g,glass.centre+Vector2(-4,-1))
	for i in 600:
		w.step()
	check(g.book.dark and glass.strength==0,"not anywhere in the hall")
	stand(g,glass.centre+Vector2(.3,.2))
	for i in int(2/DT):
		w.step()
	check(g.book.dark and glass.strength>.5 and glass.spot().distance_to(Vector2(.3,.2))<1.2,"the light comes to them")
	check(Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors),w.habitat.actors)[12].size()==6,"for all to see")
	for i in int(3/DT):
		w.step()
	check(not g.book.dark,"and it burns again, at any hour")
	fresh(g)
	fresh(b)

# ------------------------------------------------------------ the solo game

# The same from beginning to end where the client decides for itself.
func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.running = false
	scene.clock.hour = 11.0
	scene.clock.day = floorf(scene.clock.day)+11/24.0
	scene.weather.start(scene.clock,["weather=clear"])
	scene.weather.follow(scene.clock)
	var talk := func(id: String,key: String) -> String:
		scene.talk.hide()
		var at: Vector2 = Residents.PEOPLE[id].place+Vector2(1.25,0)
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = 0
		scene.converse(id)
		scene.respond(key)
		return scene.talk.message
	check(talk.call("care","Healer")==Coal.DATA.sella.gives and scene.book.coal==0,"solo: Sella gives a coal")
	scene.book.coal = Coal.enough()-1
	scene.book.slips = {"quay":4}
	talk.call("host",Needs.FETCH+"hospice")
	talk.call("hospice",Needs.GIVE)
	check(Residents.PEOPLE.hospice.get("seated",false) and Coal.awake(scene.book),"solo: Tovin sits")
	# The game's own step works out the sky over the glass.
	scene.set_physics_process(true)
	for i in 4:
		await physics_frame
	scene.set_physics_process(false)
	check(scene.glass.sky=="fine","solo: a clear morning over the glass")
	check(talk.call("keeper","glass")==Coal.DATA.keeper.yes and scene.glass.asked=="you","solo: the keeper takes the rope")
	scene.talk.hide()
	var t := 0.0
	var hot := 0.0
	while t<200 and not Coal.lit(scene.book):
		scene.motion.point = scene.glass.centre+scene.glass.spot()
		scene.shine(1/60.0)
		scene.lighthouse_view.advance(1/60.0)
		hot = maxf(hot,scene.coal_heat(scene.motion.point))
		t += 1/60.0
	check(Coal.lit(scene.book) and t<140,"solo: it is lit (%.0f s)" % t)
	check(hot>.8,"and could be seen getting hotter (%.2f)" % hot)
	scene.hold_out(true)
	talk.call("care","Healer")
	scene.respond("pledge Healer")
	check(scene.book.profession=="Healer" and scene.hero.holding_stone() and scene.hero.ember_heat==1.0,"solo: a Healer with an ember in hand")
	# A helper left on the ring holds the glass while the gleam is near.
	scene.book.profession = "Traveller"
	scene.book.stone = false
	scene.book.coal = Coal.enough()
	scene.helper_at = scene.glass.centre+Lighthouse.way(scene.glass.gleam,2.7)
	scene.helper_level = Lighthouse.GALLERY
	for i in 120:
		scene.motion.point = scene.glass.centre+scene.glass.spot()
		scene.shine(1/60.0)
	check(scene.glass.turner=="helper" and scene.glass.heat>0,"solo: a helper can stand at the glass")
	# A solo Healer who departs, and the way back.
	scene.helper_at = Vector2.INF
	scene.book.profession = "Healer"
	scene.book.coal = Coal.NONE
	scene.book.show_stone(true)
	scene.motion.storey = 0
	scene.clock.hour = 1.0
	scene.fight.player.health = 0
	scene.go_to_ground()
	check(scene.book.dark and scene.fight.player.health>0,"solo: departing puts it out")
	scene.hold_out(true)
	check(scene.hero.ember_heat==0.0 and scene.hero.holding_stone(),"solo: and it is a coal in the hand")
	for i in 400:
		scene.motion.point = scene.glass.centre+Vector2(.2,-.4)
		scene.shine(1/60.0)
	check(not scene.book.dark,"solo: the lighthouse lights it again by night")
	scene.queue_free()
	await process_frame
