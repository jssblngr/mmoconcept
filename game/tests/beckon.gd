# The small light in the village that fetches a Healer to whoever is hurt (0.121, beckon.gd):
# when it is there, what it looks like to everybody and who can ask it, that it can be left be,
# and how it leads: a few steps ahead, never out of sight, still when they are still, back at
# their side when they go wrong, and all the way to each of them. Online and in solo play.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/beckon.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Ailing = preload("res://ailing.gd")
const Strays = preload("res://strays.gd")
const Beckon = preload("res://beckon.gd")
const Wisp = preload("res://wisp.gd")
const Residents = preload("res://residents.gd")
const Protocol = preload("res://protocol.gd")
const Coal = preload("res://coal.gd")
const Album = preload("res://album.gd")
const DT := 1.0/60
var failures := 0
var n := 0
var w: World
var D: Dictionary = Beckon.DATA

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
	w = World.new(Motion.new(),"user://beckon/")
	w.clock.running = false
	w.clock.day = 12.5
	w.clock.hour = 12.0
	w.folk.start(12.0)
	w.join("Mara",1)
	w.join("Thorn",2)
	healer("Mara")
	healer("Thorn")
	w.beckon.rng.seed = 121
	there()
	whom()
	told()
	leading()
	waiting()
	corner()
	astray()
	ends()
	everywhere()
	await solo()
	print("Beckon failures ",failures)
	quit(1 if failures else 0)

func healer(who: String):
	var g = w.people[who]
	g.book.profession = "Healer"
	g.book.stone = true
	g.book.dark = false
	g.book.worn.Hand = "stone"
	g.book.apply_training()
	g.fight.player.health = g.fight.player.vitality
	return g

func act(g,key: String):
	n += 1
	return w.action(g,n,Beckon.VERB,"",key)

func stand(g,p: Vector2):
	g.fight.motion.ensure_at(p)
	g.fight.motion.point = p
	g.fight.motion.storey = 0
	g.fight.motion.velocity = Vector2.ZERO

# The world's own step for these two, without all the rest of it.
func step(seconds: float,each:=Callable()):
	for i in roundi(seconds/DT):
		w.tick += 1
		if each:
			each.call()
		var near := w.people.values().map(func(g): return g.fight.motion.point)
		w.folk.step(DT,w.clock.hour,near,{})
		w.ailing.step(DT,w.clock.day,near,{})
		var g = w.people.get(w.beckon.who)
		w.beckon.step(DT,w.clock.day,near,g.book if g and g.peer else null)

# Somebody steers there, as a pointer does (motion.gd), walls and all.
func walk(g,p: Vector2):
	g.fight.motion.step(g.fight.motion.point.direction_to(p),true,DT)

func halt(g):
	g.fight.motion.step(Vector2.ZERO,false,DT)

func patient() -> String:
	return w.beckon.somebody(w.clock.day)

# In front of it, where it can be asked.
func beside(g):
	stand(g,Beckon.font())
	step(1.0)
	stand(g,w.beckon.at+Vector2(1,0))

func fresh(g):
	w.beckon.mode = Beckon.AWAY
	w.beckon.who = ""
	beside(g)
	act(g,"follow")

# ------------------------------------------------------------ being there

func there():
	for g in w.people.values():
		stand(g,Vector2(1440,6000))
	step(1.0)
	check(not w.beckon.out(),"with nobody in the village there is no light")
	stand(w.people.Mara,Beckon.font())
	step(1.0)
	check(w.beckon.out() and w.beckon.id==patient() and Ailing.today(w.today())[w.beckon.id].has("word"),"somebody comes, and it is there for whoever is hurt in the village")
	var far := 0.0
	var fast := 0.0
	var went := 0.0
	for i in 60:
		var was: Vector2 = w.beckon.at
		step(1.0)
		far = maxf(far,w.beckon.at.distance_to(Beckon.font()))
		fast = maxf(fast,w.beckon.at.distance_to(was))
		went += w.beckon.at.distance_to(was)
	check(far<=D.round+1.0 and fast<2.0 and went>15.0,"it drifts about the font, slowly enough to walk up to (%.1f m off, %.1f m in a second, %.0f m in a minute)" % [far,fast,went])
	# Nothing for it to fetch anybody for.
	w.ailing.rests[patient()] = w.clock.day+1
	step(1.0)
	check(not w.beckon.out(),"and with nobody hurt it isn’t")
	w.ailing.rests.clear()
	step(1.0)
	check(w.beckon.out(),"until somebody is again")

func whom():
	var g = w.people.Mara
	beside(g)
	check(w.beckon.may("Mara",g.book),"a Healer with an ember can ask it")
	for how in [["Fighter",false,"a Fighter"],["Fighter",true,"a Fighter with an ember"],["Traveller",false,"a Traveller"]]:
		g.book.profession = how[0]
		if how[1]:
			g.book.visits.append(Coal.LIT)
		check(g.book.has_ember()==how[1] and not w.beckon.may("Mara",g.book),"%s can’t" % how[2])
		act(g,"follow")
		check(w.beckon.who=="","and it goes with nobody of the kind")
		g.book.visits.erase(Coal.LIT)
	g.book.profession = "Healer"
	g.book.dark = true
	act(g,"follow")
	check(w.beckon.who=="","nor does it want a Healer whose ember is out")
	g.book.dark = false
	g.fight.player.health = 0
	act(g,"follow")
	check(w.beckon.who=="","nor one who has fallen")
	g.fight.player.health = 50
	stand(g,w.beckon.at+Vector2(6,0))
	act(g,"follow")
	check(w.beckon.who=="","nor from over there, whatever a client says")
	stand(g,w.beckon.at+Vector2(1,0))
	for bad in ["","on","leave","follow "]:
		act(g,bad)
	check(w.beckon.who=="" and w.beckon.mode==Beckon.DRIFTS,"nor in any other words. Leaving it be changes nothing")

# The same row as anybody who is a light: a number and how far off.
func told():
	var g = w.people.Mara
	var t = w.people.Thorn
	beside(g)
	stand(t,w.beckon.at+Vector2(0,3))
	var sees := func(one) -> Array:
		return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(one),w.habitat.actors),w.habitat.actors)[14].get("lights",[])
	check(sees.call(g).size()==1 and sees.call(g)[0][0]==Beckon.FREE and sees.call(g)[0][0]<Wisp.LOST,"it is told of as any light is, and drawn as one: %s" % [sees.call(g)])
	check(sees.call(g)[0][1].distance_to(w.beckon.at-g.fight.motion.point)<.1,"where it is")
	# What the server sends in pieces (picture.gd) says the same, near and far.
	var places: Dictionary = w.habitat.roster.places
	for one in [g,t]:
		for off: Vector2 in [Vector2(0,3),Vector2(0,900)]:
			stand(one,w.beckon.at+off)
			w.tick += 1
			var album := Album.new()
			var board = w.board()
			var told_: Array = w.picture(one,board)
			for b in w.introductions(one):
				album.learn(b)
			var frame := []
			for b in told_:
				frame = album.take(b,places,one.who)
			check(frame.size()==16 and frame[14].get("lights",[])==sees.call(one) and sees.call(one).size()==(1 if off.y<100 else 0),"%s, %d m off, hears the same either way: %s" % [one.who,off.y,frame[14] if frame.size()>14 else frame.size()])
	stand(g,w.beckon.at+Vector2(1,0))
	stand(t,w.beckon.at+Vector2(0,3))
	act(g,"follow")
	check(sees.call(g)[0][0]==Beckon.YOURS and sees.call(t)[0][0]==Beckon.TAKEN,"whoever it leads knows, and everybody else that it is busy")
	act(t,"follow")
	check(w.beckon.who=="Mara","nobody takes it from them")
	act(t,"leave")
	check(w.beckon.who=="Mara","or sends it off")
	act(g,"leave")
	check(w.beckon.who=="" and w.beckon.mode==Beckon.DRIFTS and sees.call(t)[0][0]==Beckon.FREE,"they can let it go, and then it is there for the next")
	for i in 400:
		t.light = null
		w.adrift.clear()
		t.fight.player.health = 0
		t.fight.player.lain = 10.0
		Wisp.ask(w,t,"on")
		if t.light.number>=Wisp.OURS:
			check(false,"nobody who has fallen has a number of its own")
			break
	Wisp.end(w,t)
	healer("Thorn")
	stand(t,Vector2(1440,6000))

# ------------------------------------------------------------ leading

# Follows it from where they are to whoever is hurt, at a run, and always at the light itself.
func follow(g,limit:=120.0) -> Dictionary:
	var out := {"far":0.0,"time":0.0,"stuck":0.0}
	while w.beckon.mode==Beckon.LEADS and out.time<limit:
		step(DT,func():
			var goal: Vector2 = w.beckon.at
			# They see where it is and go there, and stop a step short of it.
			if g.fight.motion.point.distance_to(goal)>.25:
				walk(g,goal)
			else:
				halt(g))
		if g.fight.motion.velocity.length()<.3:
			out.stuck += DT
		out.far = maxf(out.far,w.beckon.at.distance_to(g.fight.motion.point))
		out.time += DT
	return out

func leading():
	var g = w.people.Mara
	fresh(g)
	check(w.beckon.mode==Beckon.LEADS and g.fight.events.has(D.joined),"they follow it")
	check(g.book.errands.asked.has(Ailing.KEY+w.beckon.id),"and have it among their key items whom it is about")
	var id: String = w.beckon.id
	var went := follow(g)
	check(w.beckon.mode==Beckon.STAYS and g.fight.motion.point.distance_to(Residents.PEOPLE[id].place)<=D.there+.2,"it brings them to %s (%.0f s, %.1f m off at most)" % [id,went.time,went.far])
	check(went.far<=D.most+.1,"and was never further ahead than can be seen")
	check(g.fight.events.any(func(line): return Ailing.called(id) in line),"which the log says")
	step(4.0)
	check(w.beckon.at.distance_to(Residents.PEOPLE[id].place)<1.5,"and stays over them")
	check(w.beckon.about("Mara",g.fight.motion.point,100.0)[0][0]==Beckon.TAKEN,"and is out of the way of whoever wants to talk to them")
	# Mended by whoever: then it goes out, there and for everybody.
	w.ailing.rests[id] = w.clock.day+1
	step(.6)
	check(w.beckon.mode==Beckon.SINKS,"when they are well it sinks down beside them")
	step(D.sinks+.5)
	check(not w.beckon.out(),"and is gone")
	w.ailing.rests.clear()

func waiting():
	var g = w.people.Mara
	fresh(g)
	stand(g,Beckon.font()+Vector2(-2,-16))
	var here: Vector2 = g.fight.motion.point
	step(8.0)
	var off: float = w.beckon.at.distance_to(here)
	var was: Vector2 = w.beckon.at
	check(w.beckon.mode==Beckon.LEADS and off>1.0 and off<=D.ahead+.2,"it goes ahead by a few steps and no more (%.1f m)" % off)
	step(20.0)
	check(w.beckon.at.distance_to(was)<.3 and w.beckon.mode==Beckon.LEADS,"and waits there for as long as they stand")
	# They go on very slowly: it keeps to them and doesn't run off.
	var far := 0.0
	for i in 300:
		step(DT,func():
			g.fight.motion.velocity = here.direction_to(w.beckon.at)*.8
			g.fight.motion.point = g.fight.motion.point.move_toward(w.beckon.at,.8*DT))
		far = maxf(far,w.beckon.at.distance_to(g.fight.motion.point))
	check(far<=D.most and w.beckon.at.distance_to(was)>1.0,"it goes as they go (%.1f m)" % far)

# Hard by a wall with its corner at arm's length, where there is next to nowhere to wait.
func corner():
	var g = w.people.Mara
	for from: Vector2 in [Vector2(1425.638,3975.38),Vector2(1425.054,3975.856),Vector2(1424.507,3976.001),Vector2(1424.348,3976.925)]:
		fresh(g)
		stand(g,from)
		w.beckon.at = from+Vector2(.5,0)
		var went := follow(g,70.0)
		check(w.beckon.mode==Beckon.STAYS,"out from behind the corner at %s (%.0f s)" % [from,went.time])

func astray():
	var g = w.people.Mara
	for turn: float in [PI,PI*.75,-PI*.75]:
		fresh(g)
		stand(g,Beckon.font()+Vector2(-2,-16))
		w.beckon.at = g.fight.motion.point
		step(6.0)
		var m = g.fight.motion
		var ahead: float = w.beckon.at.distance_to(m.point)
		var right: Vector2 = m.point.direction_to(Strays.place(w.beckon.way,Strays.along(w.beckon.way,m.point)+2.0))
		var way := right.rotated(turn)
		var near := INF
		var far := 0.0
		for i in roundi(2.5/DT):
			step(DT,func():
				m.step(way,true,DT))
			far = maxf(far,w.beckon.at.distance_to(m.point))
			if i*DT>1.6:
				near = minf(near,w.beckon.at.distance_to(m.point))
		check(near<=D.beside+.6,"they go another way (%.0f°), and it comes back to their side (%.1f m, %.1f m before)" % [rad_to_deg(turn),near,ahead])
		check(far<=D.most+.2,"and is in sight all the while (%.1f m)" % far)
		step(4.0,func(): halt(g))
		check(w.beckon.at.distance_to(m.point)>D.beside+.5 and w.beckon.at.distance_to(m.point)<=D.most,"they stop, and it sets off again")
		var went := follow(g)
		check(w.beckon.mode==Beckon.STAYS,"and from there it still brings them (%.0f s)" % went.time)

func ends():
	var g = w.people.Mara
	for how in ["far","fallen","dark","in","gone"]:
		fresh(g)
		check(w.beckon.mode==Beckon.LEADS,"it leads them")
		match how:
			"far": stand(g,Vector2(1440,4100))
			"fallen": g.fight.player.health = 0
			"dark": g.book.dark = true
			"in": g.fight.motion.storey = 1
			"gone": g.peer = 0
		step(DT*2)
		check(w.beckon.who=="" and w.beckon.mode!=Beckon.LEADS,"%s: it waits no longer" % how)
		g.peer = 1
		healer("Mara")
		stand(g,Beckon.font())
	# It drifts home from wherever that was.
	fresh(g)
	follow(g,4.0)
	act(g,"leave")
	stand(g,Beckon.font())
	step(60.0)
	check(w.beckon.at.distance_to(Beckon.font())<=D.round+1.0,"and it is back by the font for the next")

# Each of those in the village, at several hours, from the font: on foot all the way.
func everywhere():
	var g = w.people.Mara
	var met := {}
	var longest := 0.0
	var most := 0.0
	var halted := 0.0
	var turn := 0
	for day in range(20,20+Ailing.DATA.tables[0].size()):
		w.clock.day = day+.5
		turn += 1
		for hour: float in [[7.0,18.5],[12.0,22.0]][turn%2]:
			w.clock.hour = hour
			w.clock.day = day+hour/24
			w.folk.start(hour)
			stand(g,Beckon.font())
			fresh(g)
			var id: String = w.beckon.id
			if w.beckon.mode!=Beckon.LEADS:
				check(false,"day %d at %.0f: it can be asked" % [day,hour])
				continue
			var went := follow(g)
			met[id] = true
			longest = maxf(longest,went.time)
			check(w.beckon.mode==Beckon.STAYS and went.far<=D.most+.1 and went.stuck<4.0,"%s at %.0f: %.0f s, %.1f m off at most, stuck for %.1f s" % [id,hour,went.time,went.far,went.stuck])
			most = maxf(most,went.far)
			halted = maxf(halted,went.stuck)
	check(met.size()==Ailing.DATA.tables[0].size(),"each of them has been fetched for (%d)" % met.size())
	print("    the longest way took %.0f s, it was %.1f m ahead at most, and nobody stood still for more than %.1f s on the way" % [longest,most,halted])

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	await process_frame
	scene.clock.running = false
	scene.clock.day = 12.5
	scene.clock.hour = 12.0
	scene.folk.start(12.0)
	var b = scene.book
	var turn := func():
		for i in 90:
			scene.steps += 1
			scene.live(DT)
			scene.drift.follow(DT)
	stand(w.people.Mara,Vector2(1440,6000))
	scene.motion.ensure_at(Beckon.font())
	scene.motion.point = Beckon.font()
	turn.call()
	check(scene.beckon.out() and scene.drift.others.has(Beckon.FREE),"solo: it is there, and drawn")
	scene.motion.point = scene.beckon.at+Vector2(.6,0)
	check(scene.light_here()==0,"solo: it wants nothing of a Traveller")
	b.profession = "Healer"
	b.stone = true
	check(scene.light_here()==Beckon.FREE,"solo: a Healer can ask it")
	scene.update_actions(0.0)
	check(D.title in scene.action.text and scene.action.visible,"solo: which the screen says: "+scene.action.text)
	scene.interact()
	check(scene.talk.visible and scene.talk.message==D.says and scene.talk.groups()[0][1].map(func(r): return r.label)==[D.follow] and scene.talk.parting==D.leave,"solo: E asks whether to follow it or leave it be")
	await process_frame
	scene.talk.choose.emit("leave")
	check(not scene.talk.visible and scene.beckon.who=="","solo: left be, it stays")
	scene.interact()
	await process_frame
	scene.talk.pick(1)
	check(not scene.talk.visible and scene.beckon.who=="you","solo: followed, it leads")
	turn.call()
	scene.motion.point = scene.beckon.at+Vector2(.6,0)
	for i in 6:
		scene.steps += 1
		scene.bring_home(DT)
		scene.drift.follow(DT)
	check(scene.light_here()==Beckon.YOURS,"solo: and can be asked again on the way")
	scene.interact()
	check(scene.talk.message==D.waits and scene.talk.parting==D.on,"solo: where it waits")
	scene.talk.choose.emit("leave")
	check(scene.beckon.who=="you","solo: E again and it goes on")
	scene.interact()
	await process_frame
	scene.talk.pick(1)
	check(scene.beckon.who=="","solo: and can still be let go")
	scene.queue_free()
	await process_frame
