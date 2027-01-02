# The small lights at the font that fetch Healers to whoever lies hurt (0.122, one for each of
# them since 0.124: beckon.gd, beckons.gd): when they are there, what they look like to everybody
# and who can ask which, that one can be left be, that several lead several Healers at once, and
# how: a few steps ahead, never out of sight, still when they are still, back at their side when
# they go wrong, and all the way to every place where somebody falls. Online and in solo play.
# The ways take longest. For those alone, or for everything else: -- ways, -- rest
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/beckon.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Ailing = preload("res://ailing.gd")
const Strays = preload("res://strays.gd")
const Beckon = preload("res://beckon.gd")
const Beckons = preload("res://beckons.gd")
const Wisp = preload("res://wisp.gd")
const Residents = preload("res://residents.gd")
const Protocol = preload("res://protocol.gd")
const Coal = preload("res://coal.gd")
const Album = preload("res://album.gd")
const Needs = preload("res://needs.gd")
const DT := 1.0/60
const NAMES := ["Mara","Thorn","Corin"]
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
	for who in NAMES:
		w.join(who,NAMES.find(who)+1)
		healer(who)
	w.ailing.wait = 1e9          # nobody falls but when they are told to here
	w.ailing.rng.seed = 121
	var asked := OS.get_cmdline_user_args()
	if not "ways" in asked:
		there()
		whom()
		told()
		several()
		leading()
		quicker()
		waiting()
		corner()
		astray()
		ends()
	if not "rest" in asked:
		everywhere()
	if not "ways" in asked:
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
	g.book.errands = Needs.blank()
	g.fight.player.health = g.fight.player.vitality
	g.fight.player.spirit = g.fight.player.spirit_max
	return g

func act(g,key: String):
	n += 1
	return w.action(g,n,Beckon.VERB,"",key)

func stand(g,p: Vector2):
	g.fight.motion.ensure_at(p)
	g.fight.motion.point = p
	g.fight.motion.storey = 0
	g.fight.motion.velocity = Vector2.ZERO

# The world's own step for these, without all the rest of it.
func step(seconds: float,each:=Callable(),folk:=true):
	for i in roundi(seconds/DT):
		w.tick += 1
		if each:
			each.call()
		var near := []
		for g in w.people.values():
			if g.peer:
				near.append(g.fight.motion.point)
		if folk:
			w.folk.step(DT,w.clock.hour,near,{})
		w.ailing.step(DT,w.clock.day,near,w.healers)
		w.beckon.step(DT,near,w.book_of)
	w.folk.said.clear()

# Somebody steers there, as a pointer does (motion.gd), walls and all.
func walk(g,p: Vector2):
	g.fight.motion.step(g.fight.motion.point.direction_to(p),true,DT)

func halt(g):
	g.fight.motion.step(Vector2.ZERO,false,DT)

func falls(id: String,which:=0):
	var one: Dictionary = Ailing.row(id)
	return w.ailing.lay(one,one.falls[which],w.clock.day)

# Nobody lies anywhere, and there is no light.
func calm():
	for b in w.ailing.beds.duplicate():
		w.ailing.up(b,[],w.clock.day)
	w.beckon.lights.clear()
	w.ailing.tales.clear()
	for who in NAMES:
		w.people[who].peer = NAMES.find(who)+1
		healer(who)

func light():
	return w.beckon.lights[0] if w.beckon.lights else null

# In front of it, where it can be asked.
func beside(g):
	stand(g,Beckon.font())
	step(1.0)
	stand(g,light().at+Vector2(1,0))

# One of them lies there, and this one follows their light.
func fresh(g,id:="dunstan",which:=0):
	calm()
	falls(id,which)
	beside(g)
	act(g,"follow")

# ------------------------------------------------------------ being there

func there():
	for g in w.people.values():
		stand(g,Vector2(1440,6000))
	var bed = falls("dunstan")
	step(1.0)
	check(not w.beckon.out(),"with nobody in the village there is no light")
	stand(w.people.Mara,Beckon.font())
	step(1.0)
	check(w.beckon.out() and w.beckon.lights.size()==1 and light().bed==bed,"somebody comes, and it is there for whoever lies in the fields")
	var far := 0.0
	var fast := 0.0
	var went := 0.0
	for i in 60:
		var was: Vector2 = light().at
		step(1.0)
		far = maxf(far,light().at.distance_to(Beckon.font()))
		fast = maxf(fast,light().at.distance_to(was))
		went += light().at.distance_to(was)
	check(far<=D.round+1.0 and fast<2.0 and went>15.0,"it drifts about the font, slowly enough to walk up to (%.1f m off, %.1f m in a second, %.0f m in a minute)" % [far,fast,went])
	# Nothing for it to fetch anybody for.
	w.ailing.up(bed,[],w.clock.day)
	step(1.0)
	check(not w.beckon.out() and w.beckon.lights.is_empty(),"and with nobody hurt it isn’t")
	falls("pask")
	step(1.0)
	check(w.beckon.out(),"until somebody is again")
	stand(w.people.Mara,Vector2(1440,6000))
	step(1.0)
	check(not w.beckon.out() and w.beckon.lights.size()==1,"with nobody left to see it, it isn’t there either")
	calm()

func whom():
	var g = w.people.Mara
	falls("dunstan")
	beside(g)
	check(light().may("Mara",g.book,w.today()),"a Healer with an ember can ask it")
	for how in [["Fighter",false,"a Fighter"],["Fighter",true,"a Fighter with an ember"],["Traveller",false,"a Traveller"]]:
		g.book.profession = how[0]
		if how[1]:
			g.book.visits.append(Coal.LIT)
		g.book.apply_training()
		check(g.book.has_ember()==how[1] and not light().may("Mara",g.book,w.today()),"%s can’t" % how[2])
		act(g,"follow")
		check(light().who=="","and it goes with nobody of the kind")
		g.book.visits.erase(Coal.LIT)
	g.book.profession = "Healer"
	g.book.apply_training()
	g.book.dark = true
	act(g,"follow")
	check(light().who=="","nor does it want a Healer whose ember is out")
	g.book.dark = false
	g.fight.player.health = 0
	act(g,"follow")
	check(light().who=="","nor one who has fallen")
	g.fight.player.health = 50
	stand(g,light().at+Vector2(6,0))
	act(g,"follow")
	check(light().who=="","nor from over there, whatever a client says")
	stand(g,light().at+Vector2(1,0))
	for bad in ["","on","leave","follow "]:
		act(g,bad)
	check(light().who=="" and light().mode==Beckon.DRIFTS,"nor in any other words. Leaving it be changes nothing")
	# Nor anybody who has brought somebody back today.
	g.book.errands.asked[Ailing.DONE] = w.today()
	act(g,"follow")
	check(light().who=="" and not Beckon.wants(g.book,w.today()),"nor one who has raised somebody today")
	check(Beckon.wants(g.book,w.today()+1),"though it will tomorrow")
	g.book.errands = Needs.blank()

# The same row as anybody who is a light: a number and how far off.
func told():
	calm()
	falls("dunstan")
	var g = w.people.Mara
	var t = w.people.Thorn
	stand(w.people.Corin,Vector2(1440,6000))
	beside(g)
	stand(t,light().at+Vector2(0,3))
	var sees := func(one) -> Array:
		return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(one),w.habitat.actors),w.habitat.actors)[14].get("lights",[])
	check(sees.call(g).size()==1 and Beckon.says(sees.call(g)[0][0])==Beckon.FREE and sees.call(g)[0][0]>=Wisp.OURS and sees.call(g)[0][0]<Wisp.LOST,"it is told of as any light is, and drawn as one: %s" % [sees.call(g)])
	check(sees.call(g)[0][1].distance_to(light().at-g.fight.motion.point)<.1,"where it is")
	# What the server sends in pieces (picture.gd) says the same, near and far.
	var places: Dictionary = w.habitat.roster.places
	for one in [g,t]:
		for off: Vector2 in [Vector2(0,3),Vector2(0,900)]:
			stand(one,light().at+off)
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
	stand(g,light().at+Vector2(1,0))
	stand(t,light().at+Vector2(0,3))
	act(g,"follow")
	check(Beckon.says(sees.call(g)[0][0])==Beckon.YOURS and Beckon.says(sees.call(t)[0][0])==Beckon.TAKEN,"whoever it leads knows, and everybody else that it is busy")
	act(t,"follow")
	check(light().who=="Mara","nobody takes it from them")
	act(t,"leave")
	check(light().who=="Mara","or sends it off")
	act(g,"leave")
	check(light().who=="" and light().mode==Beckon.DRIFTS and Beckon.says(sees.call(t)[0][0])==Beckon.FREE,"they can let it go, and then it is there for the next")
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

# Three lie there, and three Healers go, each after a light of their own.
func several():
	calm()
	var beds := [falls("dunstan"),falls("colm"),falls("mirel",1)]
	var g: Array = NAMES.map(func(who): return w.people[who])
	for one in g:
		stand(one,Beckon.font())
	step(2.0)
	check(w.beckon.lights.size()==3 and w.beckon.about("Mara",Beckon.font(),80).size()==3,"a light for each of them")
	var numbers: Array = w.beckon.about("Mara",Beckon.font(),80).map(func(l): return l[0])
	check(numbers.map(Beckon.which).filter(func(k): return numbers.map(Beckon.which).count(k)==1).size()==3 and numbers.all(func(k): return Beckon.says(k)==Beckon.FREE),"that can be told from each other: %s" % [numbers])
	# They stand in one place, all three of them: each is given the nearest, and not the same.
	for i in 3:
		w.beckon.lights[i].at = Beckon.font()+Vector2(3+i*.4,0)
		stand(g[i],Beckon.font()+Vector2(3.4,1.0))
	for one in g:
		act(one,"follow")
	var who_has: Array = w.beckon.lights.map(func(l): return l.who)
	check(NAMES.all(func(who): return who in who_has),"each Healer has one: %s" % [who_has])
	for one in g:
		act(one,"follow")
	check(w.beckon.lights.map(func(l): return l.who)==who_has,"and nobody has two")
	check(beds.all(func(b): return b.led!=""),"so nobody else is sent for those")
	for i in 3:
		var seen: Array = w.beckon.about(NAMES[i],Beckon.font(),80).map(func(l): return Beckon.says(l[0]))
		check(seen.count(Beckon.YOURS)==1 and seen.count(Beckon.TAKEN)==2,"%s knows which is theirs: %s" % [NAMES[i],seen])
	# One lets theirs go, and it is there for the next who asks.
	var second = w.beckon.leads(NAMES[1])
	act(g[1],"leave")
	check(w.beckon.leads(NAMES[1])==null and second.mode==Beckon.DRIFTS and second.bed.led=="","one of them lets theirs go")
	act(g[1],"follow")
	check(w.beckon.leads(NAMES[1])==second,"and asks it again")
	# All the way at once.
	var t := 0.0
	var far := 0.0
	while w.beckon.lights.any(func(l): return l.mode==Beckon.LEADS) and t<150:
		step(DT,func():
			for one in g:
				var l = w.beckon.leads(one.who)
				if l and one.fight.motion.point.distance_to(l.at)>.25:
					walk(one,l.at)
				else:
					halt(one),false)
		for one in g:
			var l = w.beckon.leads(one.who)
			if l:
				far = maxf(far,l.at.distance_to(one.fight.motion.point))
		t += DT
	check(w.beckon.lights.all(func(l): return l.mode==Beckon.STAYS and w.people[l.who].fight.motion.point.distance_to(l.bed.at)<=D.there+.2) and far<=D.most+.1,"and each is where somebody lies (%.0f s, %.1f m off at most)" % [t,far])
	# As many as can be told from each other.
	calm()
	stand(g[0],Beckon.font())
	for row in Ailing.DATA.people.slice(0,Ailing.DATA.when.most):
		falls(row.who)
	step(1.0)
	var all: Array = w.beckon.about("Mara",Beckon.font(),80).map(func(l): return l[0])
	check(all.size()==Ailing.DATA.when.most and all.max()<Wisp.LOST and all.min()>=Wisp.OURS,"and as many as may lie there have one each: %s" % [all])
	var frame: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(g[0]),w.habitat.actors),w.habitat.actors)[14].get("lights",[])
	check(frame.map(func(l): return l[0])==all,"which is what a client is told")
	calm()

# ------------------------------------------------------------ leading

# Follows it from where they are to whoever lies there, at a run, and always at the light itself.
func follow(g,limit:=170.0) -> Dictionary:
	var out := {"far":0.0,"time":0.0,"stuck":0.0}
	var it = w.beckon.leads(g.who)
	while it and it.mode==Beckon.LEADS and out.time<limit:
		step(DT,func():
			var goal: Vector2 = it.at
			# They see where it is and go there, and stop a step short of it.
			if g.fight.motion.point.distance_to(goal)>.25:
				walk(g,goal)
			else:
				halt(g),out.time<20.0)
		if g.fight.motion.velocity.length()<.3:
			out.stuck += DT
		out.far = maxf(out.far,it.at.distance_to(g.fight.motion.point))
		out.time += DT
	return out

func leading():
	var g = w.people.Mara
	for who in ["Thorn","Corin"]:
		stand(w.people[who],Vector2(1440,6000))
	fresh(g,"colm",1)
	var it = light()
	check(it.mode==Beckon.LEADS and g.fight.events.has(D.joined),"they follow it")
	check(Ailing.told(g.book,"colm"),"and have it among their key items whose it is")
	var went := follow(g)
	check(it.mode==Beckon.STAYS and g.fight.motion.point.distance_to(it.bed.at)<=D.there+.2,"it brings them to Colm (%.0f s, %.1f m off at most)" % [went.time,went.far])
	check(went.far<=D.most+.1,"and was never further ahead than can be seen")
	check(g.fight.events.any(func(line): return "Colm" in line),"which the log says")
	step(4.0)
	check(it.at.distance_to(it.bed.at)<1.5,"and stays over him")
	check(Beckon.says(w.beckon.about("Mara",g.fight.motion.point,100.0)[0][0])==Beckon.TAKEN,"and there is nothing more to ask it")
	# Raised: it goes home.
	stand(g,it.bed.at+Vector2(.84,0))
	var t := 0.0
	while t<20 and not it.bed.up:
		t += DT
		step(DT)
		g.direction = g.fight.motion.point.direction_to(it.bed.at)
		g.active = true
		w.helpers()
		w.offer(g)
	g.active = false
	w.offer(g)
	check(it.bed.up and it.bed.by==["Mara"],"a hand raises him")
	step(.3)
	check(it.mode==Beckon.SINKS,"when he gets up it goes home to him")
	check(not g.fight.events.has(D.gone) and not g.fight.events.has(D.before.format({"who":"Colm"})),"and that is all there is to say")
	step(D.sinks+.5)
	check(not w.beckon.out() and w.beckon.lights.is_empty(),"and is gone")

# Somebody else was there before them.
func quicker():
	var g = w.people.Mara
	fresh(g)
	follow(g,10.0)
	var it = light()
	w.ailing.raised(it.bed,{"Thorn":w.people.Thorn.book},w.clock.day)
	step(.5)
	check(not w.beckon.out() and g.fight.events.has(D.before.format({"who":"Dunstan"})),"somebody else was quicker, and they are told so")
	check(Ailing.waits(g.book,w.today()),"and they have theirs still to do")

func waiting():
	var g = w.people.Mara
	fresh(g)
	stand(g,Beckon.font()+Vector2(-2,-16))
	# It drifts anywhere about the font, and from the far side would be too far off to go on leading.
	light().at = g.fight.motion.point
	var here: Vector2 = g.fight.motion.point
	step(8.0)
	var off: float = light().at.distance_to(here)
	var was: Vector2 = light().at
	check(light().mode==Beckon.LEADS and off>1.0 and off<=D.ahead+.2,"it goes ahead by a few steps and no more (%.1f m)" % off)
	step(20.0)
	check(light().at.distance_to(was)<.3 and light().mode==Beckon.LEADS,"and waits there for as long as they stand")
	# They go on very slowly: it keeps to them and doesn't run off.
	var far := 0.0
	for i in 300:
		step(DT,func():
			g.fight.motion.velocity = here.direction_to(light().at)*.8
			g.fight.motion.point = g.fight.motion.point.move_toward(light().at,.8*DT))
		far = maxf(far,light().at.distance_to(g.fight.motion.point))
	check(far<=D.most and light().at.distance_to(was)>1.0,"it goes as they go (%.1f m)" % far)

# Hard by a wall with its corner at arm's length, where there is next to nowhere to wait.
func corner():
	var g = w.people.Mara
	for from: Vector2 in [Vector2(1425.638,3975.38),Vector2(1425.054,3975.856),Vector2(1424.507,3976.001),Vector2(1424.348,3976.925)]:
		fresh(g)
		stand(g,from)
		light().at = from+Vector2(.5,0)
		var went := follow(g)
		check(light() and light().mode==Beckon.STAYS,"out from behind the corner at %s (%.0f s)" % [from,went.time])

func astray():
	var g = w.people.Mara
	for turn: float in [PI,PI*.75,-PI*.75]:
		fresh(g)
		stand(g,Beckon.font()+Vector2(-2,-16))
		light().at = g.fight.motion.point
		step(6.0)
		var m = g.fight.motion
		var ahead: float = light().at.distance_to(m.point)
		var right: Vector2 = m.point.direction_to(Strays.place(light().way,Strays.along(light().way,m.point)+2.0))
		var way := right.rotated(turn)
		var near := INF
		var far := 0.0
		for i in roundi(2.5/DT):
			step(DT,func():
				m.step(way,true,DT))
			far = maxf(far,light().at.distance_to(m.point))
			if i*DT>1.6:
				near = minf(near,light().at.distance_to(m.point))
		check(near<=D.beside+.6,"they go another way (%.0f°), and it comes back to their side (%.1f m, %.1f m before)" % [rad_to_deg(turn),near,ahead])
		check(far<=D.most+.2,"and is in sight all the while (%.1f m)" % far)
		step(4.0,func(): halt(g))
		check(light().at.distance_to(m.point)>D.beside+.5 and light().at.distance_to(m.point)<=D.most,"they stop, and it sets off again")
		var went := follow(g)
		check(light().mode==Beckon.STAYS,"and from there it still brings them (%.0f s)" % went.time)

func ends():
	var g = w.people.Mara
	for how in ["far","fallen","dark","in","gone"]:
		fresh(g)
		check(light().mode==Beckon.LEADS,"it leads them")
		match how:
			"far": stand(g,Vector2(1440,4100))
			"fallen": g.fight.player.health = 0
			"dark": g.book.dark = true
			"in": g.fight.motion.storey = 1
			"gone": g.peer = 0
		step(DT*2)
		check(light().who=="" and light().mode!=Beckon.LEADS,"%s: it waits no longer" % how)
		g.peer = 1
		healer("Mara")
		stand(g,Beckon.font())
	# It drifts home from wherever that was.
	fresh(g)
	follow(g,4.0)
	act(g,"leave")
	stand(g,Beckon.font())
	step(60.0)
	check(light().at.distance_to(Beckon.font())<=D.round+1.0,"and it is back by the font for the next")

# To every place where somebody falls, from the font, on foot all the way.
func everywhere():
	var g = w.people.Mara
	for who in ["Thorn","Corin"]:
		stand(w.people[who],Vector2(1440,6000))
	var longest := 0.0
	var most := 0.0
	var halted := 0.0
	for row in Ailing.DATA.people:
		for which in row.falls.size():
			fresh(g,row.who,which)
			var it = light()
			if it.mode!=Beckon.LEADS:
				check(false,"%s %d: it can be asked" % [row.who,which])
				continue
			var went := follow(g)
			longest = maxf(longest,went.time)
			check(it.mode==Beckon.STAYS and went.far<=D.most+.1 and went.stuck<4.0,"%s %d: %.0f s, %.1f m off at most, stuck for %.1f s" % [row.who,which,went.time,went.far,went.stuck])
			most = maxf(most,went.far)
			halted = maxf(halted,went.stuck)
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
	calm()
	scene.ailing.wait = 1e9
	scene.ailing.lay(Ailing.row("dunstan"),Ailing.row("dunstan").falls[0],scene.clock.day)
	var it := func(): return scene.beckon.lights[0]
	scene.motion.ensure_at(Beckon.font())
	scene.motion.point = Beckon.font()
	turn.call()
	check(scene.beckon.out() and scene.drift.others.has(Wisp.OURS),"solo: it is there, and drawn")
	scene.motion.point = it.call().at+Vector2(.6,0)
	check(not scene.light_here(),"solo: it wants nothing of a Traveller")
	b.profession = "Healer"
	b.stone = true
	check(scene.light_here(),"solo: a Healer can ask it")
	scene.update_actions(0.0)
	check(D.title in scene.action.text and scene.action.visible,"solo: which the screen says: "+scene.action.text)
	scene.interact()
	check(scene.talk.visible and scene.talk.message==D.says and scene.talk.groups()[0][1].map(func(r): return r.label)==[D.follow] and scene.talk.parting==D.leave,"solo: E asks whether to follow it or leave it be")
	await process_frame
	scene.talk.choose.emit("leave")
	check(not scene.talk.visible and it.call().who=="","solo: left be, it stays")
	scene.interact()
	await process_frame
	scene.talk.pick(1)
	check(not scene.talk.visible and it.call().who=="you","solo: followed, it leads")
	turn.call()
	scene.motion.point = it.call().at+Vector2(.6,0)
	for i in 6:
		scene.steps += 1
		scene.bring_home(DT)
		scene.drift.follow(DT)
	check(scene.light_here() and Beckon.says(scene.small_light(3.0).number)==Beckon.YOURS,"solo: and can be asked again on the way")
	scene.interact()
	check(scene.talk.message==D.waits and scene.talk.parting==D.on,"solo: where it waits")
	scene.talk.choose.emit("leave")
	check(it.call().who=="you","solo: E again and it goes on")
	scene.interact()
	await process_frame
	scene.talk.pick(1)
	check(it.call().who=="","solo: and can still be let go")
	b.errands.asked[Ailing.DONE] = scene.today()
	check(not scene.light_here(),"solo: and wants nothing of them once they have done theirs today")
	scene.queue_free()
	await process_frame
