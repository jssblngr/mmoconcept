# SPOILERS (docs/teachers.md). The way over the lagoon: rocks under the water
# that are there while the Moon shines on it. Every hour of a whole month, one
# alone walking over and back by night, nobody over by day, the way closing on
# somebody half way, home by day from the islet, two old stones that do nothing,
# clouds, creatures, forged messages, signing out on the rocks, what is sent and
# what is drawn. Every step is steered. And on a night without a moon, somebody who
# has a light of their own, and whom they lead. Whoever falls out there lies where
# a Healer can get to them, and gets up as a light like anywhere else.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/lagoon.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Lagoon = preload("res://lagoon.gd")
const Protocol = preload("res://protocol.gd")
const Encounter = preload("res://encounter.gd")
const Places = preload("res://tests/places.gd")
const Residents = preload("res://residents.gd")
const Clock = preload("res://clock.gd")
const Voices = preload("res://voices.gd")
const Moonlight = preload("res://moonlight.gd")
const Training = preload("res://training.gd")
const Prediction = preload("res://prediction.gd")
const DT := 1.0/60

var failures := 0
var w
var way: Dictionary
var beach: Vector2
var islet: Vector2
var shore := [Vector2(1412,6008),Vector2(1468,6008)]   # where the two old stones lay
var request := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	hours()
	var m := Motion.new()
	m.index_map()
	w = World.new(m,"user://lagoon")
	place()
	stones()
	over()
	by_day()
	closing()
	signed_out()
	sky()
	forged()
	creatures()
	sent()
	words()
	alone_by_it()
	led()
	goes_out()
	not_theirs()
	delayed()
	greeted()
	fallen()
	adrift()
	costs()
	await solo()
	print("Lagoon failures ",failures)
	quit(1 if failures else 0)

# When there is a way, over every night of a month, looked at every minute.
func hours():
	var nights := 0
	var by_night := []
	for night in 28:
		var minutes := 0
		for i in 24*60:
			var h := 12.0+i/60.0
			var age := fposmod(night+h/24.0,28.0)
			if Lagoon.there(fposmod(h,24.0),age):
				minutes += 1
				check(Clock.dark(fposmod(h,24.0))>.5,"never by day (%.1f h, moon %.1f)" % [fposmod(h,24.0),age])
				check(Clock.phase(age)!="new moon","nor under a new moon (%.1f)" % age)
		by_night.append(minutes*250.0/3600.0)
		nights += int(minutes>0)
	print("A way over on %d nights of 28, in minutes of play: %s" % [nights,", ".join(by_night.map(func(m): return "%.0f" % m))])
	check(nights>=19 and nights<=22,"most nights have one (%d)" % nights)
	check(by_night[14]>34,"a full moon the whole night long (%.0f)" % by_night[14])
	check(by_night.any(func(m): return m>0 and m<8),"a thin one only for a little while")

func at(hour: float,moon:=14.0):
	w.clock.hour = hour
	w.clock.moon = moon
	w.clock.day = 400.0+hour/24.0
	for i in 31:
		w.step()

func open() -> bool:
	return w.lagoon.open and w.habitat.motion.map.open_sites.has(Lagoon.SITE)

func join(who: String,to: Vector2):
	check(w.join(who,w.people.size()+2)=="","join "+who)
	var g = w.people[who]
	put(g,to)
	return g

func put(g,to: Vector2):
	g.fight.motion.storey = 0
	g.fight.motion.point = to
	g.halt()

func gone(who: String):
	w.leave(who)
	w.people.erase(who)

# Steer g toward each point in turn, one server tick at a time; a client
# predicting the same inputs (if given) must stay with the server exactly.
# Returns how far short of the last point g stopped.
func walk(g,points: Array,client=null,prediction=null) -> float:
	for target: Vector2 in points:
		for i in 60*20:
			if g.fight.motion.point.distance_to(target)<.4:
				break
			var heading: Vector2 = g.fight.motion.point.direction_to(target)
			w.steer(g,g.sequence+1,heading,true)
			w.step()
			if client:
				prediction.move(client,heading,true)
				if client.motion.point!=g.fight.motion.point:
					check(false,"the client foresees every step exactly (%s against %s)" % [client.motion.point,g.fight.motion.point])
					client = null
		if g.fight.motion.point.distance_to(target)>=.4:
			return g.fight.motion.point.distance_to(target)
	return 0.0

func place():
	var ways: Array = w.habitat.motion.map.ways.filter(func(x): return x.site==Lagoon.SITE)
	check(ways.size()==1,"one way belongs to the lagoon")
	way = ways[0]
	beach = way.a+Vector2(0,-1.5)
	islet = way.b+Vector2(0,1.5)
	check(shore.all(w.habitat.motion.clear_spot),"where the two old stones lay is open ground")
	check(w.habitat.motion.map.sites.filter(func(s): return s.site==Lagoon.SITE).map(func(s): return s.part)==["centre"],"and they are gone")
	check(Residents.PEOPLE.tidekeeper.place.distance_to(way.b)<8,"the tidekeeper waits beyond")
	check(Places.route(w.habitat.motion,beach,islet,90.0).is_empty(),"and there is no other way round to the islet")

# Two people where the two stones lay, a Healer among them, as long as they like.
func stones():
	at(12.0)
	var a = join("Aster",shore[0])
	var b = join("Briar",shore[1])
	a.book.profession = "Healer"
	a.book.show_stone(true)
	var news: int = w.news.size()
	for i in 60*20:
		w.steer(a,a.sequence+1,Vector2.ZERO,true)
		w.step()
	check(not open() and w.news.size()==news,"by day two people on the old places move nothing, and nobody hears of it")
	at(23.0,0.0)
	for i in 60*10:
		w.step()
	check(not open(),"nor under a new moon")
	gone("Aster")
	gone("Briar")

# One alone, at night: from the beach over the rocks, up to Pip, and back.
func over():
	at(23.0)
	check(open(),"under a full moon the way is there")
	var g = join("Cress",shore[1])
	var client = Encounter.new(Motion.new())
	client.motion.share_map(w.habitat.motion)
	var prediction = load("res://prediction.gd").new()
	var there := Places.route(w.habitat.motion,g.fight.motion.point,beach)
	check(not there.is_empty() and walk(g,there)==0.0,"to the beach on foot")
	client.motion.point = g.fight.motion.point
	client.motion.velocity = g.fight.motion.velocity
	var short := walk(g,[islet],client,prediction)
	check(short==0.0,"one alone walks over (%.1f m short, at %s)" % [short,g.fight.motion.point])
	var pool: Vector2 = w.pool.centre
	var up := Places.route(w.habitat.motion,g.fight.motion.point,pool,20.0)
	check(not up.is_empty() and walk(g,up)==0.0,"and up the hill, into the pool")
	var down := Places.route(w.habitat.motion,g.fight.motion.point,islet,20.0)
	check(walk(g,down)==0.0 and walk(g,[beach])==0.0,"and back again")
	# Off the line the side slides like a wall, and nobody falls in.
	walk(g,[way.a.lerp(way.b,.6)])
	var stuck := 0
	for i in 180:
		var before: Vector2 = g.fight.motion.point
		w.steer(g,g.sequence+1,Vector2(0,1).rotated(deg_to_rad(-30)),true)
		w.step()
		stuck += int(g.fight.motion.point==before)
		if g.fight.motion.point.y>way.b.y:
			break
	check(stuck==0 and g.fight.motion.point.y>way.b.y-.5,"a little askew they slide along its side (%d ticks stuck)" % stuck)
	gone("Cress")

func by_day():
	var g = join("Dale",beach)
	for time in [[12.0,14.0],[17.0,7.0],[5.6,14.0],[19.8,14.0],[23.0,0.0],[1.0,27.6],[23.0,2.0]]:
		at(time[0],time[1])
		check(not open(),"no way at %.1f with a moon of %.1f days" % time)
		put(g,beach)
		var short := walk(g,[islet])
		check(short>20 and not w.habitat.motion.map.blocked(g.fight.motion.point),"and nobody gets over (%.0f m short)" % short)
	# Whoever is over there comes home at any hour, also in the middle of the day.
	for time in [[12.0,14.0],[23.0,0.0]]:
		at(time[0],time[1])
		put(g,Residents.PEOPLE.moonwright.home+Vector2(0,-2))
		var down := Places.route(w.habitat.motion,g.fight.motion.point,islet,20.0)
		check(walk(g,down)==0.0 and walk(g,[beach])==0.0,"from Pip back to the shore at %.0f (at %s)" % [time[0],g.fight.motion.point])
	gone("Dale")

# Dawn finds somebody half way over.
func closing():
	at(4.9)
	var g = join("Ember",beach)
	check(open() and walk(g,[way.a.lerp(way.b,.5)])==0.0,"half way over before dawn")
	g.halt()
	at(5.5)
	check(not open(),"and the way is gone")
	var from: Vector2 = g.fight.motion.point
	check(from.distance_to(way.a.lerp(way.b,.5))<.6,"they stand where they stood")
	walk(g,[islet])
	check(g.fight.motion.point.distance_to(way.a)<=from.distance_to(way.a)+1e-4,"no step further out")
	check(walk(g,[beach])==0.0,"but every step back")
	gone("Ember")

# Somebody signs out on the rocks at night and comes back at noon.
func signed_out():
	at(23.0)
	var g = join("Fern",beach)
	walk(g,[way.a.lerp(way.b,.7)])
	gone("Fern")
	at(12.0)
	check(w.join("Fern",2)=="","back at noon")
	g = w.people.Fern
	check(walk(g,[beach])==0.0,"and ashore from wherever that is (%s)" % g.fight.motion.point)
	gone("Fern")

# Whatever the clouds do.
func sky():
	w.weather.held = "storm" if "storm" in w.weather.get_script().get_script_constant_map().get("HELD",{}) else "rain"
	at(23.0)
	w.weather.cloud = 1.0
	w.weather.fall = 1.0
	for i in 31:
		w.step()
	check(open(),"a clouded moon carries as well as a clear one")
	w.weather.cloud = 0.0
	w.weather.fall = 0.0
	w.weather.held = ""

func forged():
	at(12.0)
	var g = join("Sly",beach)
	for verb in ["lagoon","tide","open","site","stone","answer","meet","work","find"]:
		request += 1
		w.action(g,request,verb,"lagoon","on")
	w.steer(g,g.sequence+1,Vector2(50,50),true)
	for i in 120:
		w.step()
	check(not open(),"no message brings the rocks")
	# A client that lets itself over is alone with that.
	for i in 60*8:
		w.steer(g,g.sequence+1,Vector2(0,1),true)
		w.step()
	check(g.fight.motion.point.distance_to(way.a)<9,"and steering at the water gets nobody into it (%.1f m)" % g.fight.motion.point.distance_to(way.a))
	gone("Sly")

func creatures():
	at(23.0)
	var m = w.habitat.motion
	var from: Vector2 = way.a.lerp(way.b,.6)
	var to: Vector2 = way.a.lerp(way.b,.65)
	check(m.map.blocked(from) and m.constrain(from,to,true)==to and m.constrain(from,to,false)==from,"creatures never take it")

func sent():
	at(23.0)
	var g = join("Gale",beach)
	var bytes := Protocol.encode_snapshot(w.snapshot(g),w.habitat.actors)
	check(Protocol.decode_snapshot(bytes,w.habitat.actors)[6]==true,"a client is told that there is a way")
	var frame: Array = w.snapshot(g)
	frame[6] = false
	var other := Protocol.encode_snapshot(frame,w.habitat.actors)
	check(Protocol.decode_snapshot(other,w.habitat.actors)[6]==false and other.size()==bytes.size(),"or that there isn’t, in one byte")
	gone("Gale")

# Nobody sends two people to stand on two stones any more.
func words():
	check(not Voices.VOICES.news.has("tide"),"no news of it")
	for id in Residents.PEOPLE:
		var person: Dictionary = Residents.PEOPLE[id]
		var all: Array = [person.hello]+person.topics.values()
		for list in Voices.VOICES.get("topics",{}).get(id,{}).values()+Voices.VOICES.greetings.get(id,{}).values():
			all.append_array(list)
		for line: String in all:
			for old in ["both of them or neither","Bring friends","hold the sea back","ask the sea to wait"]:
				check(not line.contains(old),"%s no longer explains the old way (%s)" % [id,line])
	check(Residents.PEOPLE.reed.topics["The northern lagoon"].contains("two flat stones"),"but the stones are remembered")

# ------------------------------------------- a night without a moon

func act(g,verb: String,id:="",key:="") -> Dictionary:
	request += 1
	return w.action(g,request,verb,id,key)

# Somebody with so many of Pip's lessons, all their Spirit, and their light on.
func lit(who: String,to: Vector2,ranks:=10,on:=true):
	var g = join(who,to)
	var skill: String = Moonlight.LESSON.skill
	g.book.lessons[skill] = Training.threshold(ranks)
	g.book.materials[skill] = ranks
	g.book.starts[skill] = ranks-Training.batch(g.book.profession,skill)
	g.book.practice = g.book.lessons.values().reduce(func(a,b): return a+b,0)
	g.book.apply_training()
	g.fight.player.spirit = g.fight.player.spirit_max
	if on:
		act(g,"light","","on")
		check(g.book.moon.on,who+" lights it")
		w.step()
		w.step()
	return g

# What a client is told, as it arrives there.
func told(viewer) -> Array:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(viewer),w.habitat.actors),w.habitat.actors)

# A client's own game, which shares nothing with the server's but the land.
func client_of(g):
	var client = Encounter.new(Motion.new())
	client.motion.share_map(w.habitat.motion)
	client.motion.point = g.fight.motion.point
	client.motion.velocity = g.fight.motion.velocity
	return client

# The land is one object in this process. While a client reckons it holds what
# the client was told, and then again what the server knows.
func reckon(what: Callable,known: Array) -> Array:
	var map = w.habitat.motion.map
	var servers: Array = map.bearers
	map.bearers = known
	what.call()
	var out: Array = map.bearers
	map.bearers = servers
	return out

func alone_by_it():
	at(23.0,0.0)
	var m = w.habitat.motion
	var plain = join("Holt",beach)
	check(not open() and walk(plain,[islet])>20,"without a moon nobody gets over")
	gone("Holt")
	var g = lit("Ives",beach)
	var client = client_of(g)
	Prediction.new().shine(client.motion,told(g)[1],"Ives")
	check(client.motion.lit==8.0 and g.fight.motion.lit==8.0,"their own game knows how far (%s)" % client.motion.lit)
	check(walk(g,[islet],client,load("res://prediction.gd").new())==0.0,"but somebody with a light of their own does, and foresees every step (at %s)" % g.fight.motion.point)
	check(not open(),"and there is still no way for anybody else")
	check(walk(g,[beach])==0.0,"and back")
	# As far as it reaches and no further, whoever asks.
	put(g,way.a.lerp(way.b,.3))
	w.step()
	w.step()
	var here: Vector2 = g.fight.motion.point
	for far: float in [1.0,4.0,7.0,7.9,8.1,10.0,15.0]:
		var p := here+Vector2(0,far)
		check(m.opening(p,p-Vector2(0,.05))==(far<8.0),"%.1f m before them %s" % [far,"holds" if far<8 else "is water"])
	check(m.constrain(here,here+Vector2(0,.05),false)==here,"creatures never take it")
	# More lessons reach further.
	gone("Ives")
	g = lit("Jory",way.a.lerp(way.b,.3),60)
	check(g.fight.motion.lit>10 and told(g)[1].Jory[36][1]==g.fight.motion.lit,"with sixty it is %.2f m, which is just what is sent" % g.fight.motion.lit)
	check(m.opening(here+Vector2(0,10),here+Vector2(0,9.95)),"and holds further out")
	gone("Jory")
	w.step()
	check(m.map.bearers.is_empty(),"and is forgotten with them")

# A friend who keeps close, one who doesn't, and both ways back.
func led():
	at(23.0,0.0)
	var a = lit("Kestrel",beach)
	var b = join("Linden",beach+Vector2(0,-2))
	# On the left and on the right, for nobody walks through anybody.
	var side := Vector2(1.1,0)
	var together := func(goal: Vector2,seconds: int) -> float:
		for i in 60*seconds:
			for one in [[a,goal-side],[b,goal+side]]:
				var at_: Vector2 = one[0].fight.motion.point
				w.steer(one[0],one[0].sequence+1,at_.direction_to(one[1]) if at_.distance_to(one[1])>.4 else Vector2.ZERO,true)
			w.step()
		return b.fight.motion.point.distance_to(goal)
	check(together.call(islet,22)<2.2,"whoever keeps close is led over (%s)" % b.fight.motion.point)
	check(together.call(beach,22)<2.2,"and back")
	# Somebody who falls behind stands before water, as far as the light goes.
	put(a,way.a.lerp(way.b,.2)-side)
	put(b,way.a.lerp(way.b,.1)+side)
	w.step()
	walk(a,[way.a.lerp(way.b,.8)-side])
	a.halt()
	var short := walk(b,[way.a.lerp(way.b,.8)+side])
	check(short>8 and b.fight.motion.point.distance_to(way.a)<way.a.distance_to(way.b)*.8-7.9,"whoever falls behind stands before water (%.1f m short)" % short)
	check(walk(b,[beach])==0.0,"and can always go back")
	walk(a,[islet-side])
	a.halt()
	put(b,way.a.lerp(way.b,.5)+side)
	w.step()
	var stood: Vector2 = b.fight.motion.point
	walk(b,[islet+side])
	check(b.fight.motion.point.distance_to(way.a)<=stood.distance_to(way.a)+.01,"nor forward from the middle, once it has gone on (%s)" % b.fight.motion.point)
	walk(a,[way.a.lerp(way.b,.6)-side])
	a.halt()
	check(walk(b,[way.a.lerp(way.b,.7)+side])==0.0,"until it comes back for them (from %s to %s)" % [stood,b.fight.motion.point])
	gone("Linden")
	gone("Kestrel")

# It goes out half way: of itself, by their own hand, with whoever signs out.
func goes_out():
	at(23.0,0.0)
	for how in ["spirit","hand","away"]:
		var side := Vector2(1.1,0)
		var a = lit("Maple",way.a.lerp(way.b,.5)-side)
		var b = join("Nettle",way.a.lerp(way.b,.45)+side)
		w.step()
		check(walk(b,[way.a.lerp(way.b,.55)+side])==0.0,how+": led so far")
		b.halt()
		var from: Vector2 = b.fight.motion.point
		if how=="spirit":
			a.fight.player.spirit = .02
		elif how=="hand":
			act(a,"light","","off")
		else:
			w.leave("Maple")
		for i in 6:
			w.step()
		check(a.fight.motion.lit==0 and w.habitat.motion.map.bearers.is_empty(),how+": it is out")
		walk(b,[islet])
		check(b.fight.motion.point.distance_to(way.a)<=from.distance_to(way.a)+1e-4,how+": no step further for a friend")
		check(walk(b,[beach+side])==0.0,how+": but every step back")
		if how!="away":
			var stood: Vector2 = a.fight.motion.point
			walk(a,[islet])
			check(a.fight.motion.point.distance_to(way.a)<=stood.distance_to(way.a)+1e-4 and walk(a,[beach])==0.0,how+": nor for themselves")
			gone("Maple")
		else:
			w.people.erase("Maple")
		gone("Nettle")

# What doesn't do it: the pool's, a torch, the day, and a client's word for it.
func not_theirs():
	at(23.0,0.0)
	var g = join("Olive",beach)
	Moonlight.give(g.book,w.clock.day)
	for i in 3:
		w.step()
	check(told(g)[1].Olive[36][0]==1.0 and not told(g)[1].Olive[36][2] and walk(g,[islet])>20,"what the pool has given does nothing to the water")
	g.book.moon.left = 0.0
	g.book.add("torch")
	g.book.hold("torch","Left")
	check(walk(g,[islet])>20,"nor does a torch")
	act(g,"light","","on")
	for i in 60*8:
		w.steer(g,g.sequence+1,Vector2(0,1),true)
		w.step()
	check(not g.book.moon.on and g.fight.motion.point.distance_to(way.a)<9,"nor asking for one that isn’t theirs")
	gone("Olive")
	at(12.0,0.0)
	g = lit("Perrin",beach,10,false)
	act(g,"light","","on")
	check(not g.book.moon.on and walk(g,[islet])>20,"nor by day")
	# Under a moon it is as it always was.
	at(23.0,14.0)
	act(g,"light","","on")
	w.step()
	var b = join("Quill",way.a.lerp(way.b,.1)+Vector2(1.3,0))
	var short := walk(b,[islet+Vector2(1.3,0)])
	check(open() and short==0.0,"under a moon the way is there for everybody, lit or not (%s, %.1f)" % [open(),short])
	gone("Quill")
	gone("Perrin")

# Over a line with a delay a friend's own game may be a little off at the very edge
# of the light, and nowhere else.
func delayed():
	at(23.0,0.0)
	for gap: float in [2.5,7.6]:
		for late in [0,3,6]:
			var a = lit("Rowan",beach+Vector2(0,gap))
			var b = join("Sorrel",beach)
			w.step()
			var client = client_of(b)
			client.motion.share_map(w.habitat.motion)
			var p = load("res://prediction.gd").new()
			p.sequence = b.sequence
			var known := []
			var there_ := []        # inputs on their way
			var back := []          # and snapshots
			var worst := 0.0
			var offs := 0
			var most := 0.0
			for i in 60*22:
				w.steer(a,a.sequence+1,a.fight.motion.point.direction_to(islet+Vector2(0,9)),true)
				var goal: Vector2 = islet
				known = reckon(func(): p.predict(client,client.motion.point.direction_to(goal),true),known)
				there_.append([i+late,p.sequence,p.history[-1][1]])
				while there_ and there_[0][0]<=i:
					var one: Array = there_.pop_front()
					w.steer(b,one[1],one[2],true)
				w.step()
				if i%3==0:
					back.append([i+late,told(b)])
				while back and back[0][0]<=i:
					var frame: Array = back.pop_front()[1]
					known = reckon(func(): p.accept(client,frame,"Sorrel"),known)
					worst = maxf(worst,p.correction)
					offs += int(p.correction>.02)
				most = maxf(most,b.fight.motion.point.distance_to(way.a))
				if b.fight.motion.point.distance_to(islet)<.5:
					break
			print("Led %.1f m behind, %d ms there and back: worst correction %.3f m, %d snapshots of more than 2 cm" % [gap,late*2*1000/60,worst,offs])
			if gap<5:
				check(b.fight.motion.point.distance_to(islet)<.6 and worst<.06,"%.1f m behind and %d ms late they are led over without a jerk (%.3f, at %s)" % [gap,late*33,worst,b.fight.motion.point])
			else:
				check(worst<.35,"at the edge of it, %d ms late, they are off by no more than a step or two (%.3f)" % [late*33,worst])
			gone("Sorrel")
			gone("Rowan")

# What Seren says to whoever was led over, on a night without a moon.
func greeted():
	var line: String = Moonlight.DATA.way.brought
	check(line.contains("You brought one?"),"there is something to say")
	var dark_ := 0
	for night in 28:
		var said := []
		for h: float in [20.0,23.0,1.0,4.5]:
			said.append(Lagoon.moonless(h,fposmod(night+fposmod(h-12.0,24.0)/24.0,28.0)))
		check(said.all(func(s): return s==said[0]),"a night is moonless or not, whenever one asks (%d)" % night)
		dark_ += int(said[0])
	check(dark_==8,"eight nights have no way (%d)" % dark_)
	at(23.0,0.0)
	var a = lit("Tansy",beach)
	var b = join("Umber",beach+Vector2(1.1,0))
	var seren: Vector2 = Residents.PEOPLE.tidekeeper.place+Vector2(0,-1.4)
	for g in [a,b]:
		g.book.visits.append("tidekeeper")
	for i in 60*22:
		for g in [a,b]:
			var goal: Vector2 = islet+Vector2(-1.1 if g==a else 1.1,0)
			w.steer(g,g.sequence+1,g.fight.motion.point.direction_to(goal) if g.fight.motion.point.distance_to(goal)>.4 else Vector2.ZERO,true)
		w.step()
	for g in [a,b]:
		put(g,seren)
		check(act(g,"meet","tidekeeper").message==line,g.who+": she sees that they brought one")
		act(g,"bye")
		check(act(g,"meet","tidekeeper").message!=line,g.who+": once")
		act(g,"bye")
	gone("Tansy")
	gone("Umber")
	# Under a moon, and for somebody she doesn't know yet, it's as before.
	at(23.0,14.0)
	b = join("Vetch",beach)
	b.book.visits.append("tidekeeper")
	walk(b,[islet])
	put(b,seren)
	check(b.book.led==Moonlight.NEVER and act(b,"meet","tidekeeper").message!=line,"not under a moon")
	gone("Vetch")
	b = join("Willow",seren)
	b.book.led = Moonlight.night_of(w.clock.day)
	check(act(b,"meet","tidekeeper").message==Residents.PEOPLE.tidekeeper.hello,"a stranger hears who she is first")
	gone("Willow")

func down(g):
	g.fight.player.health = 0
	g.fight.player.blow = 9.0
	g.fight.player.lain = 2
	g.halt()

func healer(who: String,to: Vector2,ranks:=0,on:=false):
	var g = lit(who,to,ranks,on) if on else join(who,to)
	g.book.profession = "Healer"
	g.book.show_stone(true)
	g.book.apply_training()
	g.fight.player.health = g.fight.player.vitality
	g.fight.player.spirit = g.fight.player.spirit_max
	return g

# A Healer walks up to where they lie and presses into them until they rise.
func raise_(h,g) -> bool:
	for i in 60*30:
		var to: Vector2 = h.fight.motion.point.direction_to(g.fight.motion.point)
		w.steer(h,h.sequence+1,to,true)
		w.step()
		if g.fight.player.health>0:
			return true
	return false

# Somebody falls out on the rocks. They lie there as long as there are rocks, and
# whoever gets there can raise them. After that the water brings them to the shore.
func fallen():
	var m = w.habitat.motion
	var out: Vector2 = way.a.lerp(way.b,.6)
	# Under a moon.
	at(23.0,14.0)
	var g = join("Yarrow",out)
	var h = healer("Zinnia",beach)
	down(g)
	for i in 60*10:
		w.step()
	check(g.fight.motion.point==out and raise_(h,g),"under a moon they lie on the rocks, and a Healer walks out to them (at %s)" % g.fight.motion.point)
	# It sets.
	down(g)
	put(g,out)
	put(h,beach)
	at(12.0,14.0)
	for i in 60*30:
		w.step()
	var lies: Vector2 = g.fight.motion.point
	check(m.clear_spot(lies) and lies.distance_to(way.a)<5 and g.fight.player.health<=0,"when it has set they are brought to the shore, on dry ground (%s)" % lies)
	for i in 60*5:
		w.step()
	check(g.fight.motion.point==lies,"and no further")
	check(raise_(h,g),"where a Healer raises them by day")
	put(h,beach+Vector2(6,-4))
	check(walk(g,[beach+Vector2(-3,-2)])==0.0,"and they walk away")
	gone("Yarrow")
	gone("Zinnia")
	# On a night without one: whoever carried the light falls, and it goes out.
	at(23.0,0.0)
	var a = lit("Alder",out)
	h = healer("Briony",way.a.lerp(way.b,.55))
	w.step()
	down(a)
	for i in 3:
		w.step()
	check(not a.book.moon.on and m.map.bearers.is_empty(),"whoever falls carries no light")
	check(raise_(h,a) and a.fight.motion.point.distance_to(way.a)<5,"a Healer who was with them follows them in and raises them (at %s, from %s)" % [a.fight.motion.point,h.fight.motion.point])
	check(walk(a,[beach+Vector2(2,0)])==0.0 and walk(h,[beach])==0.0,"and both come home")
	put(a,out)
	down(a)
	for i in 60*30:
		w.step()
	check(raise_(h,a),"or on the shore, if they weren’t there")
	gone("Alder")
	gone("Briony")
	# Somebody they led falls: they lie in the light, for as long as it stays.
	h = healer("Clover",way.a.lerp(way.b,.5),10,true)
	g = join("Dill",out)
	w.step()
	down(g)
	for i in 60*8:
		w.step()
	check(g.fight.motion.point==out and h.book.moon.on,"in somebody’s light they lie where they fell")
	check(raise_(h,g),"where whoever carries it can raise them")
	down(g)
	put(g,out)
	walk(h,[beach+Vector2(0,-8)])
	h.halt()
	for i in 60*30:
		w.step()
	check(m.clear_spot(g.fight.motion.point),"and come ashore once it has gone (%s)" % g.fight.motion.point)
	gone("Clover")
	gone("Dill")
	# On the islet and on the shore nobody is moved.
	at(12.0,14.0)
	for p: Vector2 in [islet,islet+Vector2(0,2),beach,shore[0]]:
		g = join("Elm",p)
		p = g.fight.motion.point
		down(g)
		for i in 60*4:
			w.step()
		check(g.fight.motion.point==p,"nobody is moved who lies on land (%s)" % p)
		gone("Elm")

# And gets up as a light while the way is gone: from the body, wherever the water
# has it, told nothing of the rocks or of anybody's light, and home by the font.
func adrift():
	at(23.0,0.0)
	var out: Vector2 = way.a.lerp(way.b,.6)
	var a = lit("Fennel",beach)
	check(walk(a,[out])==0.0,"out on the rocks on foot")
	var b = lit("Gorse",way.a.lerp(way.b,.5))
	w.step()
	down(a)
	w.step()
	act(a,"wisp","","on")
	check(a.light!=null,"they get up as a light out there")
	var frame: Array = told(a)
	check(not frame[6] and frame[1].has("Gorse") and frame[1].Gorse[36].is_empty(),"and see somebody near, and nothing of their moonlight (%s)" % [frame[1].Gorse[36] if frame[1].has("Gorse") else "nobody"])
	var client = client_of(a)
	var known := reckon(func(): Prediction.new().shine(client.motion,frame[1],"Fennel"),[])
	check(known.is_empty(),"nor does their own game light the water by it")
	check(told(b)[1].has("Fennel") or a.light.at_home(),"while the body lies there for the other one")
	act(b,"light","","off")
	w.steer(a,a.sequence+1,Vector2.DOWN,true)
	for i in 60*30:
		w.steer(a,a.sequence+1,a.light.point.direction_to(a.light.home),a.light.point.distance_to(a.light.home)>1)
		w.step()
		if i%20==0:
			check(a.light.home==a.fight.motion.point,"the light knows where its body is")
			if a.light.home!=a.fight.motion.point:
				break
	check(w.habitat.motion.clear_spot(a.light.home) and told(a)[14].own[0].distance_to(a.fight.motion.point)<.01,"on the shore, in the end (%s)" % a.light.home)
	check(a.light.at_home(),"with the light beside it (%.1f m)" % a.light.point.distance_to(a.light.home))
	act(a,"wisp","","off")
	check(a.light==null and a.fight.player.health<=0,"they lie down in it again")
	act(a,"wisp","","on")
	act(a,"ground")
	act(a,"return")
	w.step()
	check(a.light==null and w.adrift.is_empty() and a.fight.player.health>0 and a.fight.motion.point.distance_to(beach)>500,"and go to ground from there as from anywhere (%s)" % a.fight.motion.point)
	# From the middle of the water too, before it has brought them in.
	put(a,out)
	down(a)
	w.step()
	act(a,"wisp","","on")
	act(a,"ground")
	act(a,"return")
	w.step()
	check(a.light==null and a.fight.player.health>0 and a.fight.motion.point.distance_to(beach)>500,"from out on the water as well (%s)" % a.fight.motion.point)
	gone("Fennel")
	gone("Gorse")

# Nobody with a light costs nothing.
func costs():
	at(23.0,0.0)
	var crowd := []
	for i in 20:
		crowd.append(join("Crowd"+"abcdefghijklmnopqrst"[i],Vector2(1440,3925)+Vector2(i%5,i/5)*1.5))
	var spent := []
	for lights in [0,10]:
		for g in crowd.slice(0,lights):
			g.book.moon.on = true
			w.alight.append(g)
		var start := Time.get_ticks_usec()
		for i in 6000:
			for g in crowd.slice(0,lights):
				w.alight.append(g)
			w.lead()
		spent.append((Time.get_ticks_usec()-start)/6000.0)
	print("Twenty in town: the rocks take %.2f µs a tick, and %.2f with ten lights far away" % spent)
	check(spent[0]<2.0 and w.habitat.motion.map.bearers.is_empty(),"with nobody alight there is nothing to do, and far away it lights no water")
	for g in crowd:
		w.people.erase(g.who)
	w.alight.clear()

func solo():
	w.habitat.motion.map.open_sites.erase(Lagoon.SITE)
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var view = scene.lagoon_view
	var step := func(seconds: float,cloud:=0.0):
		for i in int(seconds*60):
			scene.steps += 1
			scene.tide()
			view.advance(scene.motion.point,scene.lagoon.open,Lagoon.shine(scene.clock.hour,scene.clock.moon),cloud,DT)
	check(view.get_children()==[view.rocks],"there is nothing else to see at the shore")
	scene.motion.point = beach
	scene.clock.hour = 12.0
	scene.clock.moon = 14.0
	step.call(2.0)
	check(not scene.lagoon.open and not view.rocks.visible,"solo: by day there is nothing in the water")
	scene.clock.hour = 23.0
	step.call(9.0)
	var full: float = view.look.get_shader_parameter("light")
	check(scene.lagoon.open and view.rocks.visible and full>.9,"solo: at night the rocks come (%.2f)" % full)
	var p: Vector2 = way.a.lerp(way.b,.5)
	check(absf(scene.sea.footing(p,scene.motion.height_at(p))+scene.sea.SHOAL.w)<.25,"solo: whoever walks there stands on them (%.2f)" % scene.sea.footing(p,scene.motion.height_at(p)))
	step.call(2.0,1.0)
	var clouded: float = view.look.get_shader_parameter("light")
	check(clouded<full*.6 and clouded>.15,"solo: a cloud makes them hard to see, and never nothing (%.2f)" % clouded)
	scene.clock.hour = 21.5
	scene.clock.moon = 5.0
	step.call(2.0)
	var thin: float = view.look.get_shader_parameter("light")
	check(scene.lagoon.open and thin<full*.75 and thin>.25,"solo: fainter under a thin moon (%.2f)" % thin)
	scene.clock.hour = 12.0
	step.call(9.0)
	check(not view.rocks.visible,"solo: and gone with it")
	scene.motion.point = beach+Vector2(400,0)
	scene.clock.hour = 23.0
	scene.clock.moon = 14.0
	step.call(9.0)
	check(not view.rocks.visible,"solo: nothing is drawn for somebody far away")
	# Steered over, as in play.
	scene.motion.point = beach
	for i in 60*12:
		if scene.motion.point.distance_to(islet)<.4:
			break
		scene.fight.step(scene.motion.point.direction_to(islet),true,DT)
	check(scene.motion.point.distance_to(islet)<.4,"solo: one walks over alone (at %s)" % scene.motion.point)
	# On a night without a moon only somebody's own light shows them, round about it.
	scene.clock.hour = 23.0
	scene.clock.moon = 0.0
	scene.motion.point = beach
	var draw_ := func(seconds: float):
		for i in int(seconds*60):
			scene.steps += 1
			scene.tide()
			scene.sync_view()
			scene.hero.pose(Vector2.ZERO,DT,scene.fight.player)
			view.advance(scene.motion.point,scene.lagoon.open,Lagoon.shine(scene.clock.hour,scene.clock.moon),0.0,DT,scene.lights_of_their_own)
	draw_.call(9.0)
	check(not view.rocks.visible and scene.lights_of_their_own().is_empty(),"solo: without a moon there is nothing")
	scene.hero.moonlit([1.0,9.0,false])
	draw_.call(3.0)
	check(not view.rocks.visible,"solo: nor in the pool’s light")
	scene.hero.moonlit([1.0,8.0,true])
	scene.motion.lit = 8.0
	draw_.call(3.0)
	var lights: PackedVector4Array = view.look.get_shader_parameter("lights")
	check(view.rocks.visible and view.look.get_shader_parameter("light")<.01 and Vector2(lights[0].x,-lights[0].y).distance_to(beach)<.1 and lights[0].z==8.0 and lights[0].w>.95 and lights[1].w==0,"solo: in their own they come up, round about them (%s)" % lights[0])
	p = way.a.lerp(way.b,.5)
	check(absf(scene.sea.footing(p,scene.motion.height_at(p))+scene.sea.WADE)<.25,"solo: far off it is water")
	for i in 60*12:
		if scene.motion.point.distance_to(islet)<.4:
			break
		scene.steps += 1
		scene.tide()
		scene.fight.step(scene.motion.point.direction_to(islet),true,DT)
		if scene.motion.point.distance_to(p)<.1:
			check(absf(scene.sea.footing(p,scene.motion.height_at(p))+scene.sea.SHOAL.w)<.25,"solo: under their feet it is rock (%.2f)" % scene.sea.footing(p,scene.motion.height_at(p)))
	check(scene.motion.point.distance_to(islet)<.4 and scene.book.led==Moonlight.night_of(scene.clock.day),"solo: and carry them over (at %s)" % scene.motion.point)
	scene.motion.lit = 0.0
	scene.hero.moonlit([])
	draw_.call(4.0)
	check(not view.rocks.visible,"solo: and are gone with it")
	# Falling out there, as in play.
	scene.book.voyage = {}
	scene.disembark()
	scene.fight.invincible = true
	var tick := func(seconds: float):
		for i in int(seconds*60):
			scene._physics_process(DT)
	var out: Vector2 = way.a.lerp(way.b,.4)
	scene.clock.hour = 23.0
	scene.clock.moon = 14.0
	scene.motion.point = out
	tick.call(1.0)
	scene.dev.use("fall")
	tick.call(6.0)
	check(scene.fight.player.health<=0 and scene.motion.point.distance_to(out)<.2 and view.visible and view.rocks.visible,"solo: under a moon one lies on the rocks (%s)" % scene.motion.point)
	key(scene,KEY_SPACE)
	tick.call(1.0)
	check(scene.drift.out() and not view.visible,"solo: a light sees nothing of them")
	scene.clock.hour = 12.0
	scene.tide()
	tick.call(25.0)
	var lies: Vector2 = scene.drift.own.home
	check(scene.motion.clear_spot(lies) and lies.distance_to(way.a)<5,"solo: and the body is brought ashore (%s)" % lies)
	check(scene.drift.out() and scene.motion.point.distance_to(out)<1,"solo: while the light stays where it is (%s)" % scene.motion.point)
	scene.interact()
	tick.call(.7)
	scene.interact()
	tick.call(.5)
	check(scene.fight.player.health>0 and not scene.drift.out() and scene.motion.point.distance_to(beach)>500 and view.visible,"solo: to ground from there as from anywhere (%s)" % scene.motion.point)
	scene.queue_free()
	await process_frame
	scene = null

func key(scene,code: int):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	scene._unhandled_input(e)
