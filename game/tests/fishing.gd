# M1 Fishing (docs/crafting/fishing.md): the rules, the bite, the pulls, the
# old one, what is sent, and simulated anglers against every kind.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd
# Name parts to run only those: -- place loan bite pulls hands old wire solo measure
# measure takes kinds=, styles=, delays= and seeds=, and prints a table.
extends SceneTree

const Bench = preload("res://tests/making/bench.gd")
const Anglers = preload("res://tests/making/anglers.gd")
const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")
const Hands = preload("res://making/hands.gd")
const Content = preload("res://content.gd")
const Services = preload("res://services.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const PIER := Vector2(1300,3926.6)
const BEACH := Vector2(1315,3944)
const RIVER := Vector2(2015.2,3764)
const KINDS := ["chub","mackerel","flounder","pollock","trout","eel"]
const DT := 1.0/60

var failures := 0
var given := {"kinds":",".join(KINDS),"seeds":"2","delays":"0,.15","styles":""}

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
	var wanted := []
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
		else:
			wanted.append(arg)
	for part in ["place","loan","bite","pulls","hands","old","wire","solo","measure"]:
		if wanted.is_empty() or part in wanted:
			var start := Time.get_ticks_msec()
			await call(part)
			print("  ",part," ",Time.get_ticks_msec()-start," ms")
	print("Fishing failures ",failures)
	quit(1 if failures else 0)

# The water as it is in the game, or with one kind in it at any hour.
func water(kind:="",seeded:=1) -> Bench:
	var block: Dictionary = Content.data("making").kinds.fishing.duplicate(true)
	if kind:
		for w in block.works.values():
			w.tuning.stock = w.tuning.stock.filter(func(r): return r.kind==kind)
			for r in w.tuning.stock:
				r.always = r.n
	Hands.KINDS = {"fishing":block}
	return Bench.new(seeded)

func still(_sees) -> Array:
	return [Vector2.ZERO,false,false]

func angler(bench: Bench,who: String,at: Vector2,mind: Callable,delay:=0.0):
	var p = bench.player(who,at,mind,delay)
	p.book.visits.append(Fishing.ROD)
	return p

# Put a line in somebody's hands with this fish already on it.
func hooked(bench: Bench,who: String,id: String,kind: String,spot: Vector2):
	var w = bench.work(id)
	bench.making.ask(who,id,"begin")
	var line = w.lines[bench.making.people[who]]
	var fish = w.shoal.filter(func(f): return f.kind==kind)[0]
	fish.arrive(spot,spot)
	line.to = spot
	w.splash(line)
	w.hooked(line,fish)
	return line

# ------------------------------------------------------------- the parts

func place():
	check(Content.check().is_empty(),"the data is sound: %s" % [Content.check()])
	var bench := water()
	var ground: Motion = bench.motion
	for id in ["west_water","aroo_rocks"]:
		var w = bench.work(id)
		check(ground.clear_spot(w.stand,0),"somebody can stand at %s" % id)
		check(w.away(w.stand)<=w.reach,"and begin there")
		check(w.shoal.size()<=15,"a message has room for %d fish" % w.shoal.size())
		for row in w.tuning.stock:
			for i in int(row.n):
				var p: Vector2 = w.place_of(row,i,5.0)
				check(absf(p.x-w.at.x)<Fishing.NEAR.x-2 and absf(p.y-w.at.y)<Fishing.NEAR.y-2,"%s %d of %s is near enough to be shown" % [row.kind,i,id])
	# On foot from where everybody starts.
	var start: Vector2 = ground.map.start_point()
	var seen := {}
	var queue := [Vector2i((start/2).round())]
	seen[queue[0]] = true
	var goals := {"the pier":Vector2(1300,3928),"the beach":Vector2(1322,3944),"the river":Vector2(2014,3764)}
	var i := 0
	while i<queue.size() and not goals.values().all(func(g): return seen.has(Vector2i((g/2).round()))):
		var cell: Vector2i = queue[i]
		i += 1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if not seen.has(cell+d) and ground.clear_spot(Vector2(cell+d)*2,0):
				seen[cell+d] = true
				queue.append(cell+d)
	for g in goals:
		check(seen.has(Vector2i((goals[g]/2).round())),"%s can be walked to" % g)
	check(Fishing.fished(BEACH) and Fishing.fished(RIVER) and not Fishing.fished(start),"other fish can tell where these live")
	# E always casts, wherever the cursor is and wherever they stand.
	bench = water()
	bench.hour = 21.0        # low water, when it is hardest
	angler(bench,"Ann",BEACH,still)
	angler(bench,"Ben",RIVER,still)
	bench.run(1)
	for id in ["west_water","aroo_rocks"]:
		var w = bench.work(id)
		var stands := [RIVER,Vector2(2016,3778)] if id=="aroo_rocks" else [BEACH,PIER,Vector2(1310,3928),Vector2(1288.9,3928),Vector2(1319,3910)]
		for from in stands:
			for k in 17:
				var heading := Vector2.ZERO if k==16 else Vector2.from_angle(k*TAU/16)*.6
				check(w.water(Fishing.lands(from,heading,w.tuning,w.water)),"a cast from %s toward %s finds water" % [from,heading])

func loan():
	var bench := water()
	var p = bench.player("Ann",BEACH,still)
	bench.run(.5)
	bench.making.ask("Ann","west_water","begin")
	bench.run(.2)
	check(not bench.making.busy("Ann") and p.log.any(func(l): return "Tarn" in l and "tavern" in l),"without a rod they are told who lends one, and where: %s" % [p.log])
	var fight := Encounter.new(Motion.new(),false)
	var book := Wardrobe.new()
	book.bind(fight)
	check(Services.ROD_TOPIC in preload("res://residents.gd").PEOPLE.quay.topics,"Tarn can be asked")
	var said: Dictionary = Services.answer(book,"quay",Services.ROD_TOPIC,true)
	check(Fishing.ROD in book.visits and "rod" not in book.bag,"the loan is a mark, not a thing in the satchel")
	check("cry" in said.message,"and Tarn says so")
	Services.answer(book,"quay",Services.ROD_TOPIC,true)
	check(book.visits.count(Fishing.ROD)==1,"once")
	for kind in KINDS:
		var item: String = Content.data("making").kinds.fishing.tuning.kinds[kind].item
		check(Wardrobe.PRICES.has(item),"Nib buys %s" % item)

# While the float is under E hooks it, a second late as well. Before that it
# does no harm, and after that the bait is still out.
func bite():
	for kind in KINDS:
		var river: bool = kind in ["chub","trout","eel"]
		var id := "aroo_rocks" if river else "west_water"
		var right := 0
		for k in 8:
			var bench := water(kind,k+1)
			bench.hour = 14.0
			angler(bench,"Ann",RIVER if river else BEACH,still)
			bench.run(1)
			bench.making.ask("Ann",id,"begin")
			var w = bench.work(id)
			var line = w.lines.values()[0]
			w.cast(line)
			bench.run(30,func(): return line.fish!=null and line.fish.state==Fish.TAKING)
			w.press(line.hand)
			check(line.phase==Fishing.WAITING and line.fish!=null,"%s: E too early does no harm" % kind)
			bench.run(9,func(): return line.open>0)
			check(line.word==Fishing.BITE and w.says(line.hand)=="Hook it","%s: and is told when" % kind)
			bench.run(1.0)
			if k%2:
				w.press(line.hand)
				right += int(line.phase==Fishing.FIGHT)
			else:
				bench.run(2)
				check(line.phase==Fishing.WAITING and line.fish==null or line.fish!=null,"%s: too late, and the float is still out" % kind)
		check(right==4,"%s: a second after the float goes under it is still hooked (%d of 4)" % [kind,right])

# One fish on, answered by hand.
func pulls():
	for kind in KINDS+["old"]:
		var bench := water(kind,3)
		var id := "aroo_rocks" if kind in ["chub","trout","eel"] else "west_water"
		var turn := {"to":0.0}
		var p = angler(bench,"Ann",RIVER if id=="aroo_rocks" else BEACH,func(_sees): return [Vector2(turn.to,0),false,false])
		bench.hour = 15.0
		bench.run(1)
		var w = bench.work(id)
		var line = hooked(bench,"Ann",id,kind,p.fight.motion.point+offing(id))
		var spec: Dictionary = line.fish.spec
		var first: float = line.spot.distance_to(p.fight.motion.point)
		var leapt := 0.0
		var dry := 0
		var was: Vector2 = line.spot
		var sides := []
		var nearest := first
		while line.phase==Fishing.FIGHT and sides.size()<40:
			var side: int = line.side
			turn.to = side
			bench.step()
			if line.phase!=Fishing.FIGHT:
				break
			if line.side and line.side!=side:
				sides.append(line.side)
			leapt = maxf(leapt,was.distance_to(line.spot))
			dry += int(not w.water(line.spot))
			was = line.spot
			nearest = minf(nearest,was.distance_to(p.fight.motion.point))
		check(line.phase==Fishing.HOLDING and sides.size()==int(spec.pulls),"%s: %d right answers land it (%d)" % [kind,spec.pulls,sides.size()])
		check(-1 in sides and 1 in sides,"%s: it goes both ways" % kind)
		check(leapt<.4 and dry==0,"%s: it swims, never jumps (%.2f m in a tick), and stays in the water (%d)" % [kind,leapt,dry])
		check(nearest<first-2,"%s: and comes nearer, %.1f to %.1f m" % [kind,first,nearest])
		bench.run(5)
		var item: String = spec.item
		check(line.phase==Fishing.READY and (p.goods.get(item,0)==1 if item else not p.goods.has("old")),"%s: then into the satchel by itself, and the rod is ready" % kind)
		# Nothing done, or always the wrong way, loses it.
		for wrong in [0,-1]:
			line = again(w,line,kind)
			var went := 0
			while line.phase==Fishing.FIGHT and went<60*60:
				turn.to = line.side*wrong
				bench.step()
				went += 1
			check(line.phase==Fishing.READY and line.done==0,"%s: %s loses it" % [kind,"doing nothing" if wrong==0 else "the wrong way"])

# Eight metres out.
func offing(id: String) -> Vector2:
	return (Vector2.RIGHT if id=="aroo_rocks" else Vector2.LEFT)*8

func again(w,line,kind: String):
	var fish = w.shoal.filter(func(f): return f.kind==kind)[0]
	var spot: Vector2 = line.hand.point+offing(w.id)
	fish.arrive(spot,spot)
	line.to = spot
	w.splash(line)
	w.hooked(line,fish)
	return line

# Walking off, quitting and pressing like a fool, in every phase.
func hands():
	for phase in [Fishing.READY,Fishing.FLYING,Fishing.WAITING,Fishing.FIGHT,Fishing.HOLDING]:
		for why in ["left","walked","threatened","fell","gone"]:
			var bench := water("",3)
			var p = angler(bench,"Ann",BEACH,still)
			bench.run(1)
			var line = hooked(bench,"Ann","west_water","mackerel",Vector2(1307,3944))
			var w = bench.work("west_water")
			var fish = line.fish
			if phase==Fishing.HOLDING:
				w.land(line)
			elif phase!=Fishing.FIGHT:
				fish.leave(1)
				w.go(line,phase)
				line.fish = null
			bench.making.stop("Ann",why)
			bench.run(.5)
			check(w.lines.is_empty() and not bench.making.busy("Ann"),"nothing is left behind after %s in %d" % [why,phase])
			check(p.goods.get("mackerel",0)==int(phase==Fishing.HOLDING),"and only a landed fish is kept")
			check(fish.state!=Fish.HOOKED,"and the fish is off the hook")
	# Somebody who really leaves loses it.
	var leaving := water("",3)
	var walker = angler(leaving,"Ann",BEACH,func(_sees): return [Vector2(1,.2),true,false])
	leaving.run(.1)
	hooked(leaving,"Ann","west_water","mackerel",walker.fight.motion.point+Vector2(-7,0))
	leaving.run(12,func(): return not leaving.making.busy("Ann"))
	check(not leaving.making.busy("Ann") and leaving.work("west_water").lines.is_empty(),"walking away ends a catch (they got to %s)" % walker.fight.motion.point)
	# Nonsense from a client.
	var bench := water("",4)
	var n := {"i":0}
	var p = angler(bench,"Ann",BEACH,func(_sees):
		n.i += 1
		return [[Vector2(-1,1),Vector2(-9e9,0),Vector2(900,-900),Vector2.ZERO][n.i%4],n.i%7==0,true])
	bench.run(60)
	check(p.fight.motion.point.is_finite(),"nonsense moves nobody anywhere strange")
	for l in bench.work("west_water").lines.values():
		check(l.spot.is_finite(),"and the line is still somewhere")
	# The seventh has no room.
	bench = water("",4)
	for i in 7:
		angler(bench,"A%d" % i,BEACH+Vector2(0,i),still)
	bench.run(1)
	for i in 7:
		bench.making.ask("A%d" % i,"west_water","begin")
	check(bench.work("west_water").hands.size()==6 and not bench.making.busy("A6"),"six rods and no more")

func old():
	# It takes the small fish somebody already has.
	var stolen := 0
	var landed := 0
	for k in 4:
		var bench := water("",20+k)
		bench.hour = 15.0
		var who := Anglers.new("plain","west_water",bench.work("west_water").at,k)
		var p = angler(bench,"Ann",Vector2(1288,3930),who.mind)
		var w = bench.work("west_water")
		bench.run(3)
		var beast = w.shoal.filter(func(f): return f.kind=="old")[0]
		check(beast.state!=Fish.AWAY,"it is there at high water")
		if bench.making.busy("Ann"):
			bench.making.stop("Ann","left")
		var line = hooked(bench,"Ann","west_water","mackerel",Vector2(1281,3934))
		line.fish.pounds = 1.0
		bench.run(12,func(): return line.fish==beast or line.phase!=Fishing.FIGHT)
		stolen += int(line.fish==beast)
		bench.run(60,func(): return line.phase!=Fishing.FIGHT)
		if line.phase==Fishing.HOLDING:
			landed += 1
			bench.run(5)
			check(not p.goods.has("old") and not p.goods.has(""),"and never goes in a satchel")
			check(p.news.any(func(n): return n[0]=="landed" and n[1].who=="Ann" and n[1].fish=="Old Arrears"),"the village hears of it")
	print("    Old Arrears: took the mackerel %d of 4, landed %d" % [stolen,landed])
	check(stolen>=3,"it takes a small fish on a line near the pier head")
	check(landed>=stolen-1 and landed>0,"and can be landed")
	var bench := water("",9)
	bench.hour = 21.0
	angler(bench,"Ann",Vector2(1290,3930),still)
	bench.run(4)
	check(bench.work("west_water").shoal.filter(func(f): return f.kind=="old")[0].state==Fish.AWAY,"gone when the tide is out")

# What is sent, and how much of it.
func wire():
	for count in [1,2,3,4]:
		size_with(count)
	# The time it takes with six people fighting.
	var spent := []
	var bench := water("",8)
	for i in 6:
		angler(bench,"A%d" % i,BEACH+Vector2(0,i*1.5),still)
	bench.run(1)
	var w = bench.work("west_water")
	for i in 6:
		hooked(bench,"A%d" % i,"west_water","mackerel",BEACH+Vector2(-7,i*1.5))
	for i in 240:
		var start := Time.get_ticks_usec()
		w.step(DT,w.hands.duplicate(),bench.making.weather)
		spent.append(Time.get_ticks_usec()-start)
	spent.sort()
	print("    a tick with six lines out: %d us in the middle, %d at the 95th" % [spent[120],spent[228]])
	check(spent[120]<900,"a full pier is cheap")

func size_with(count: int):
	var bench := water("",8)
	bench.hour = 17.5
	var minds := []          # kept, or they are freed
	for i in count:
		var who := Anglers.new("plain","west_water",bench.work("west_water").at,i)
		minds.append(who)
		angler(bench,["Ann","Benedict","Cleo","Dorothea"][i],[BEACH,PIER,BEACH+Vector2(-1,7),Vector2(1290,3931)][i],who.mind)
	var w = bench.work("west_water")
	var sizes := []
	var shown := 0
	for i in 60*60:
		bench.step()
		if i%30==0:
			bench.making._blocks_tick = -1
			sizes.append(bench.making.block(w).size())
			var told := Fishing.read(w.shown(),w.at)
			shown = maxi(shown,told.fish.size())
			for f in told.fish:
				check(w.shoal[f.id-1].up and w.shoal[f.id-1].state!=Fish.AWAY,"only fish that show are sent")
				check(f.spot.distance_to(w.shoal[f.id-1].spot)<.35,"and they are where they are said to be")
			check(told.lines.all(func(l): return l.phase==Fishing.HOLDING or l.kind==Fishing.NOTHING),"nobody is told what is on the line before it is out")
	sizes.sort()
	print("    %d out: %d bytes in the middle, %d at most, %d fish showing" % [count,sizes[sizes.size()/2],sizes[-1],shown])
	check(sizes[sizes.size()/2]<200 if count<4 else sizes[-1]<=300,"%d lines out stay small" % count)
	# Every packed number comes back.
	var line = w.lines.values()[0]
	line.side = -1
	line.done = 3
	var back: Dictionary = Fishing.read(w.shown(),w.at).lines[0]
	check(back.slot==line.slot and back.phase==line.phase and back.side==-1 and back.done==3 and back.needs==line.needs,"a line reads back as it was")

# The real game: the arrow keys and the cursor answer a pull, whichever way the
# view is turned, and a person who walks steers as ever.
func solo():
	Hands.KINDS = {"fishing":Content.data("making").kinds.fishing}
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.visit("west_water")
	scene.motion.point = BEACH
	scene.motion.velocity = Vector2.ZERO
	scene.clock.hour = 12.0
	if Fishing.ROD not in scene.book.visits:
		scene.book.visits.append(Fishing.ROD)
	var go := func(count: int,heading:=Vector2.ZERO):
		for i in count:
			scene.steps += 1
			scene.making.settle(scene.steps)
			scene.fight.step(heading,scene.following,DT)
			scene.make(heading)
			scene.present(Vector2.ZERO,DT)
	go.call(60)
	check(scene.stage.offered() and scene.stage.words=="Fish here","offered the water: "+scene.stage.words)
	scene.interact()
	go.call(30)
	check(scene.stage.at_it,"at it")
	var w = scene.making.works.west_water
	var line = w.lines.values()[0]
	var size: Vector2 = scene.get_viewport().get_visible_rect().size
	var off := Vector2(size.y*.2,size.y*.12)
	check(scene.stage.steer(Vector2(.3,.4),off)==Vector2(.3,.4),"with nothing on, the cursor means what it always did")
	var fish = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
	fish.arrive(BEACH+Vector2(-8,0),BEACH+Vector2(-8,0))
	line.to = fish.spot
	w.splash(line)
	w.hooked(line,fish)
	go.call(24)
	for view in scene.VIEWS.size():
		scene.view_index = view
		for side in [-1,1]:
			var aimed: Vector2 = scene.screen_heading(Vector2(side*off.x,off.y),size.y)
			check(Fishing.answer(scene.stage.steer(aimed,Vector2(side*off.x,off.y)))==side,"cursor %d in view %d" % [side,view])
			var key := InputEventKey.new()
			key.keycode = KEY_LEFT if side<0 else KEY_RIGHT
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			check(Fishing.answer(scene.stage.steer(aimed,Vector2(-side*off.x,0)))==side,"arrow key %d in view %d, over the cursor" % [side,view])
			key = key.duplicate()
			key.pressed = false
			Input.parse_input_event(key)
			Input.flush_buffered_events()
	check(scene.stage.steer(Vector2(.1,.4),Vector2(0,off.y))==Vector2.ZERO,"above or below them is neither")
	scene.view_index = 0
	# And one is caught that way, from the arrow they are shown to the satchel.
	var view_ = scene.stage.views.values().filter(func(v): return v[0].id=="west_water")[0][0]
	var had: int = scene.book.bag.get("mackerel",0)
	for i in 60*25:
		var mine: Array = scene.stage.mine[-1][1]
		var told: Array = Fishing.read(view_.latest,view_.at).lines
		var side: int = told[0].side if told else 0
		go.call(1,scene.stage.steer(Vector2.ZERO,Vector2(side*off.x,0)))
		check(mine.size()==2,"the angler is told their own")
		if line.phase==Fishing.READY:
			break
	check(scene.book.bag.get("mackerel",0)==had+1,"caught, and in the satchel (%s)" % [scene.book.bag])
	root.remove_child(scene)
	scene.free()

# ------------------------------------------------------------- the anglers

func fish_for(kind: String,style: String,delay: float) -> Dictionary:
	var out := {"casts":0,"hooked":0,"landed":0,"lost":0,"bites":[],"fights":[],"bag":0}
	for k in int(given.seeds):
		var bench := water(kind,k*7+3)
		bench.hour = {"eel":22.0,"mackerel":6.0}.get(kind,14.0)
		var river: bool = kind in ["chub","trout","eel"]
		var id := "aroo_rocks" if river else "west_water"
		var who := Anglers.new(style,id,bench.work(id).at,k+1)
		who.sea = Vector2.RIGHT if river else (Vector2.DOWN if kind=="pollock" else Vector2.LEFT)
		var p = angler(bench,"Ann",RIVER if river else (PIER if kind=="pollock" else BEACH),who.mind,delay)
		# Fish that were kept are missed for a while, so not for ever.
		bench.run(120)
		for key in ["casts","hooked","landed","lost","bites","fights"]:
			out[key] += who.get(key)
		out.bag += p.goods.values().reduce(func(a,b): return a+b,0)
	out.bites.sort()
	out.fights.sort()
	return out

func measure():
	print("    | Fish | Angler | ms | Casts | Hooked | Landed | of hooked | s to bite | s to land |")
	var middle := func(a: Array) -> float: return a[a.size()/2] if a else 0.0
	for style in (given.styles.split(",") if given.styles else ["plain","newcomer","mashing","leaning","asleep"]):
		var landed := 0
		var lost := 0
		for kind in given.kinds.split(","):
			for delay in given.delays.split_floats(",") if style in ["plain","newcomer"] else PackedFloat64Array([0.0]):
				var t := fish_for(kind,style,delay)
				print("    | %s | %s | %d | %d | %d | %d | %d%% | %.0f | %.0f |" % [kind,style,roundi(delay*1000),t.casts,t.hooked,t.landed,roundi(100.0*t.landed/maxi(1,t.landed+t.lost)),middle.call(t.bites),middle.call(t.fights)])
				landed += t.landed
				lost += t.lost
				if style=="plain":
					check(t.landed>=2 and t.lost==0,"%s: watching and answering lands every one (%d, lost %d)" % [kind,t.landed,t.lost])
					check(middle.call(t.bites)<10,"%s: something bites before anyone is bored (%.0f s)" % [kind,middle.call(t.bites)])
					check(middle.call(t.fights)<14,"%s: and is soon out (%.0f s)" % [kind,middle.call(t.fights)])
		var share := float(landed)/maxi(1,landed+lost)
		print("    %s: %d landed, %d%% of those hooked" % [style,landed,roundi(share*100)])
		if style=="newcomer":
			check(share>.6,"somebody new and slow lands most of them")
		elif style=="mashing":
			check(share>.95,"pressing E all the time does no harm")
		elif style=="leaning":
			check(share<.3,"one side for ever is no way to fish")
		elif style=="asleep":
			check(landed==0,"and neither is doing nothing")
