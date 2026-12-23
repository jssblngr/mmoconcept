# M1 Fishing (docs/crafting/fishing.md): the rules, the fish, the takes, the
# old one, company, what is sent, and simulated anglers against every kind.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd
# Name parts to run only those: -- place loan quiet takes hands friend feet old wire measure cheats
# measure and cheats take kinds=, styles=, delays= and seeds=, and print a table.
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
const Protocol = preload("res://protocol.gd")
const PIER := Vector2(1300,3926.6)
const BEACH := Vector2(1315,3944)
const RIVER := Vector2(2015.2,3764)
const KINDS := ["chub","mackerel","flounder","pollock","trout","eel"]

var failures := 0
var given := {"kinds":",".join(KINDS),"seeds":"3","delays":"0,.15","styles":""}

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
	for part in ["place","loan","quiet","takes","hands","friend","feet","old","wire","measure","cheats"]:
		if wanted.is_empty() or part in wanted:
			var start := Time.get_ticks_msec()
			call(part)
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
	fish.state = Fish.TAKING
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

func loan():
	var bench := water()
	var p = bench.player("Ann",BEACH,still)
	bench.run(.5)
	bench.making.ask("Ann","west_water","begin")
	bench.run(.2)
	check(not bench.making.busy("Ann") and p.log.any(func(l): return "Tarn" in l),"without a rod they are told who lends one: %s" % [p.log])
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

# Fish that nobody disturbs stay. Running, wading and torches empty the water.
func quiet():
	for how in ["creep","run","torch"]:
		var bench := water("chub",5)
		bench.hour = 23.0
		var on := {"way":1.0}
		var walker = angler(bench,"Ann",Vector2(2015,3750),func(sees):
			if sees.point.y>3764: on.way = -1.0
			if sees.point.y<3748: on.way = 1.0
			return [Vector2(0,on.way)*(1.0 if how=="run" else .3),how!="torch",false])
		if how=="torch":
			walker.book.worn.Right = walker.book.TORCH
			walker.fight.motion.point = Vector2(2015.5,3757)
		var w = bench.work("aroo_rocks")
		var fled := 0
		for i in 60*20:
			bench.step()
			fled = maxi(fled,w.shoal.filter(func(f): return f.state==Fish.FLED).size())
		check(fled==0 if how=="creep" else fled>=(2 if how=="run" else 1),"%s: %d of 4 fled" % [how,fled])
	# On their heads they scatter.
	var bench := water("chub",5)
	angler(bench,"Ann",Vector2(2015,3755),still)
	bench.run(6)
	var w = bench.work("aroo_rocks")
	bench.making.ask("Ann","aroo_rocks","begin")
	var line = w.lines.values()[0]
	var fish = w.shoal.filter(func(f): return f.state==Fish.HOME)[0]
	line.to = fish.spot
	line.from = line.hand.point
	w.splash(line)
	check(fish.state==Fish.FLED,"a float on its head frightens a chub")

# Striking at the wrong moment never hooks, at the right one always does.
func takes():
	for kind in KINDS:
		var manner: String = Content.data("making").kinds.fishing.tuning.kinds[kind].take
		var right := 0
		var wrong := 0
		var tries := 0
		var least := INF
		var waits := []
		for k in 24:
			var bench := water(kind,k+1)
			bench.hour = 14.0
			var id := "aroo_rocks" if kind in ["chub","trout","eel"] else "west_water"
			angler(bench,"Ann",RIVER if id=="aroo_rocks" else BEACH,still)
			bench.run(1)
			bench.making.ask("Ann",id,"begin")
			var w = bench.work(id)
			var line = w.lines.values()[0]
			var fish = w.shoal[0]
			line.to = line.hand.point+w.deep(line.hand.point)*7
			line.from = line.hand.point
			w.splash(line)
			fish.arrive(line.spot,line.spot)
			line.fish = fish
			fish.state = Fish.CURIOUS
			fish.clock = 12
			# Early: at the first false sign, or before anything at all.
			var early: bool = k%2==0
			var opened := 0.0
			for i in 60*25:
				bench.step()
				if line.fish!=fish or fish.state!=Fish.TAKING:
					if fish.state!=Fish.CURIOUS:
						break
					continue
				if line.open>0:
					opened += 1.0/60
				if early and line.open<=0 and (line.dips+line.rocks>0 or line.wait<.1):
					tries += 1
					w.strike(line)
					wrong += int(line.phase==Fishing.FIGHT)
					break
				if not early and opened>.95:
					w.strike(line)
					right += int(line.phase==Fishing.FIGHT)
					waits.append(i/60.0)
					break
		check(wrong==0,"%s: struck too early %d times, hooked %d" % [kind,tries,wrong])
		check(right==12,"%s: a second after the %s a strike still hooks it (%d of 12)" % [kind,manner,right])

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
				w.land(line,line.hand)
			elif phase!=Fishing.FIGHT:
				line.fish = null
				fish.leave(1)
				w.go(line,phase)
				line.to = Vector2(1307,3944)
				line.from = BEACH
				line.spot = line.to
				line.tether = 12
			bench.making.stop("Ann",why)
			bench.run(.5)
			check(w.lines.is_empty() and not bench.making.busy("Ann"),"nothing is left behind after %s in %d" % [why,phase])
			check(p.goods.get("mackerel",0)==int(phase==Fishing.HOLDING),"and only a landed fish is kept")
			check(fish.state!=Fish.HOOKED,"and the fish is off the hook")
	# Somebody who really leaves loses it, by the beach or by the pier's foot.
	for way in [Vector2(1,.2),Vector2(.2,-1)]:
		var leaving := water("",3)
		var p = angler(leaving,"Ann",BEACH if way.x>.5 else Vector2(1322,3899),func(_sees): return [way,true,false])
		leaving.run(.1)
		var line = hooked(leaving,"Ann","west_water","mackerel",p.fight.motion.point+Vector2(-7,0))
		line.fish.pounds = 1.0
		leaving.run(12,func(): return not leaving.making.busy("Ann"))
		check(not leaving.making.busy("Ann") and leaving.work("west_water").lines.is_empty(),"walking away ends a catch (they got to %s)" % p.fight.motion.point)
	# Nonsense from a client.
	var bench := water("",4)
	var n := {"i":0}
	var p = angler(bench,"Ann",BEACH,func(_sees):
		n.i += 1
		return [[Vector2(-1,1),Vector2(-9e9,0),Vector2(900,-900),Vector2.ZERO][n.i%4],n.i%7==0,true])
	bench.run(60)
	check(p.fight.motion.point.is_finite() and p.goods.size()<=2,"nonsense catches nothing much")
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

func friend():
	var bench := water("",6)
	var ann = angler(bench,"Ann",Vector2(1312,3926.4),still)
	var ben = bench.player("Ben",Vector2(1318.5,3922.5),still)
	bench.hour = 15.0
	bench.run(1)
	var line = hooked(bench,"Ann","west_water","pollock",Vector2(1316.6,3921.8))
	var w = bench.work("west_water")
	line.fish.pounds = 7.0
	bench.run(.3)
	check(w.offer(bench.making.people.Ben)=="Fish here","nothing to lift while it is fresh")
	line.fish.life = 0.0
	line.fish.begin(Fish.SPENT,9)
	line.fish.saw = true
	bench.run(.4)
	check(ben.sees.words=="Lift out Ann’s fish","a friend below is offered it: %s" % ben.sees.words)
	line.spot = Vector2(1312.5,3924.8)
	line.fish.spot = line.spot
	line.strain = 0
	w.press(bench.making.people.Ann)
	check(line.phase==Fishing.FIGHT and line.strain>.3,"nobody swings seven pounds up onto the pier")
	line.strain = 0
	line.spot = Vector2(1317,3921.8)
	line.fish.spot = line.spot
	bench.making.ask("Ben","west_water","begin")
	bench.run(.05)
	check(line.phase==Fishing.HOLDING and not bench.making.busy("Ben"),"Ben lifts it out, without a rod, and is free again")
	line.clock = 2
	w.press(bench.making.people.Ann)
	bench.run(.3)
	check(ann.goods.get("pollock",0)==1 and ben.goods.get("pollock",0)==0,"and it is Ann's")

# Words that say pull must be true: a fish within reach is landed or bolts, and
# one that can't come nearer says so. And pulling for nothing is no work.
func feet():
	for kind in KINDS:
		var most := 0.0          # seconds within reach, unlanded, told it is coming
		var held := 0.0          # seconds of pulling at what can't come, told the same
		var wasted := 0.0        # Balance that cost
		var fights := 0
		var leapt := 0.0         # metres in one tick
		var under := 0           # ticks beneath the boards
		for style in ["careful","careless","steady"]:
			for k in 3:
				var bench := water(kind,k*5+2)
				bench.hour = {"eel":22.0,"mackerel":6.0}.get(kind,14.0)
				var river: bool = kind in ["chub","trout","eel"]
				var id := "aroo_rocks" if river else "west_water"
				var w = bench.work(id)
				var who := Anglers.new(style,id,w.at,k)
				who.still_water = not river
				who.sea = Vector2.RIGHT if river else Vector2.LEFT
				# From the water's edge, from up the sand and from the pier.
				var spot: Vector2 = RIVER if river else (PIER if kind=="pollock" else BEACH+Vector2(k*2.0,0))
				angler(bench,"Ann",spot,who.mind)
				bench.run(1)
				var near := 0.0
				var stuck := 0.0
				var before := 100.0
				var was := Vector2.INF
				for i in 60*70:
					bench.step()
					var line = w.lines.values()[0] if w.lines else null
					if line and line.phase==Fishing.FIGHT:
						if was.is_finite():
							leapt = maxf(leapt,was.distance_to(line.spot))
						was = line.spot
						if w.on_deck(line.spot):
							under += 1
					else:
						was = Vector2.INF
					var told: bool = line!=null and line.phase==Fishing.FIGHT and line.word in [Fishing.COMING,Fishing.TIRED]
					near = near+1.0/60 if told and w.near_enough(line) else 0.0
					stuck = stuck+1.0/60 if told and line.stalled>0 else 0.0
					most = maxf(most,near)
					held = maxf(held,stuck)
					if line:
						if line.phase==Fishing.FIGHT and line.stalled>.5:
							wasted += maxf(0,before-line.hand.player.balance)
						before = line.hand.player.balance
				fights += who.hooked
		print("    %s: %d fights, told it's coming for %.1f s within reach at most, %.1f s while it couldn't" % [kind,fights,most,held])
		check(fights>2 and most<2.0,"%s: within reach something happens" % kind)
		check(leapt<.35 and under==0,"%s: it swims, never jumps (%.2f m in a tick) nor goes under the boards" % [kind,leapt])
		check(held<1.0 and wasted<1.0,"%s: pulling for nothing is neither asked for nor paid for (%.1f s, %.1f Balance)" % [kind,held,wasted])

func old():
	# It takes the small fish somebody already has.
	var stolen := 0
	var landed := 0
	var lengths := []
	for k in 3:
		var bench := water("",20+k)
		bench.hour = 15.0
		var who := Anglers.new("careful","west_water",bench.work("west_water").at,k)
		who.sea = Vector2.LEFT
		var p = angler(bench,"Ann",Vector2(1288,3930),who.mind)
		var w = bench.work("west_water")
		bench.run(3)
		var beast = w.shoal.filter(func(f): return f.kind=="old")[0]
		check(beast.state!=Fish.AWAY,"it is there at high water")
		var line = hooked(bench,"Ann","west_water","mackerel",Vector2(1281,3934))
		line.fish.pounds = 1.0
		who.ashore = Vector2(1321,3928)
		var from := bench.tick
		bench.run(12,func(): return line.fish and line.fish.kind=="old")
		stolen += int(line.fish!=null and line.fish.kind=="old")
		from = bench.tick
		var far := 0
		var farthest := 0.0
		var set_out := Vector2.INF
		while line.phase==Fishing.FIGHT and bench.tick-from<60*400:
			bench.step()
			if line.phase!=Fishing.FIGHT:
				break
			check(line.word!=Fishing.BEATEN or not w.on_deck(line.hand.point),"nothing too heavy to lift is called beaten up on the boards")
			if beast.far and beast.mode==Fish.RUN and not set_out.is_finite():
				set_out = beast.spot
				far += 1
			elif not beast.far and set_out.is_finite():
				farthest = maxf(farthest,set_out.distance_to(beast.spot))
				set_out = Vector2.INF
		if line.phase==Fishing.HOLDING:
			landed += 1
			lengths.append((bench.tick-from)/60)
			check(far>=1 and farthest>7,"it goes for open water: %d long runs, %.0f m" % [far,farthest])
			check(w.says(line.hand)=="Let it go","it can only be let go")
			line.clock = 2
			w.press(line.hand)
			bench.run(1)
			check(p.goods.is_empty() or not p.goods.has("old"),"and never goes in a satchel")
			check(p.news.any(func(n): return n[0]=="landed" and n[1].who=="Ann" and n[1].fish=="Old Arrears"),"the village hears of it")
		else:
			print("    old one lost: ",p.log.slice(-2))
	print("    Old Arrears: took the mackerel %d of 3, landed %d, in %s s" % [stolen,landed,lengths])
	check(stolen==3,"it takes a small fish on a line near the pier head")
	check(landed>=1,"and can be landed by careful hands")
	var bench := water("",9)
	bench.hour = 21.0
	angler(bench,"Ann",Vector2(1290,3930),still)
	bench.run(4)
	check(bench.work("west_water").shoal.filter(func(f): return f.kind=="old")[0].state==Fish.AWAY,"gone when the tide is out")

# What is sent, and how much of it.
func wire():
	for count in [1,2,3,4]:
		size_with(count)
	# The time it takes, beside the example post with as many at it (hands.md).
	var spent := {}
	for kind in ["fishing","post"]:
		if kind=="post":
			Bench.use({"post":preload("res://tests/making/post.gd").BLOCK})
		var bench: Bench = water("",8) if kind=="fishing" else Bench.new(8)
		var id := "west_water" if kind=="fishing" else "near_post"
		for i in 2:
			angler(bench,"A%d" % i,BEACH+Vector2(0,i*1.5) if kind=="fishing" else Vector2(1654,3940+i),still)
		bench.run(1)
		var w = bench.work(id)
		for i in 2:
			if kind=="fishing":
				hooked(bench,"A%d" % i,id,"mackerel",BEACH+Vector2(-7,i*1.5))
			else:
				bench.making.ask("A%d" % i,id,"begin")
		var took := []
		for i in 1200:
			var start := Time.get_ticks_usec()
			w.step(1.0/60,w.hands.duplicate(),bench.making.weather)
			took.append(Time.get_ticks_usec()-start)
		took.sort()
		spent[kind] = [took[600],took[1140]]
	print("    a tick with two at it, us in the middle and at the 95th: fishing %s, the example post %s" % [spent.fishing,spent.post])

func size_with(count: int):
	var bench := water("",8)
	bench.hour = 17.5
	var most := 0
	var minds := []
	for i in count:
		var who := Anglers.new("careful","west_water",bench.work("west_water").at,i)
		minds.append(who)
		who.ashore = Vector2(1321,3928)
		angler(bench,["Ann","Benedict","Cleo","Dorothea"][i],[BEACH,PIER,BEACH+Vector2(-1,7),Vector2(1290,3931)][i],who.mind)
	var w = bench.work("west_water")
	var sizes := []
	var shown := 0
	for i in 60*90:
		bench.step()
		if i%30==0:
			bench.making._blocks_tick = -1
			var size: int = bench.making.block(w).size()
			sizes.append(size)
			most = maxi(most,size)
			var told := Fishing.read(w.shown(),w.at)
			shown = maxi(shown,told.fish.size())
			for f in told.fish:
				check(w.shoal[f.id-1].up and w.shoal[f.id-1].state!=Fish.AWAY,"only fish that show are sent")
				check(f.spot.distance_to(w.shoal[f.id-1].spot)<.35,"and they are where they are said to be")
			var kinds: Array = told.lines.filter(func(l): return l.phase==Fishing.FIGHT and l.mode not in [Fish.LEAP,Fish.SPENT] and l.kind!=Fishing.NOTHING)
			check(kinds.is_empty(),"nobody is told what is on the line before it is seen")
	sizes.sort()
	print("    %d out: %d bytes in the middle, %d at most, %d fish showing" % [count,sizes[sizes.size()/2],most,shown])
	check(sizes[sizes.size()/2]<200 if count<4 else most<=300,"%d lines out stay small" % count)
	# Every packed number comes back.
	var line = w.lines.values()[0]
	var back: Dictionary = Fishing.read(w.shown(),w.at).lines[0]
	check(back.slot==line.slot and back.phase==line.phase and absf(back.tension-clampf(line.tension,0,2))<.04,"a line reads back as it was")
	if count<4:
		return
	# The time it takes, with six people fighting.
	var spent := []
	bench = water("",8)
	for i in 6:
		angler(bench,"A%d" % i,BEACH+Vector2(0,i*1.5),still)
	bench.run(1)
	w = bench.work("west_water")
	for i in 6:
		hooked(bench,"A%d" % i,"west_water","mackerel",BEACH+Vector2(-7,i*1.5))
	for i in 1200:
		var start := Time.get_ticks_usec()
		w.step(1.0/60,w.hands.duplicate(),bench.making.weather)
		spent.append(Time.get_ticks_usec()-start)
	spent.sort()
	print("    a tick with six lines out: %d us in the middle, %d at the 95th" % [spent[600],spent[1140]])
	check(spent[600]<900,"a full pier is cheap")

# ------------------------------------------------------------- the anglers

func fish_for(kind: String,style: String,delay: float) -> Dictionary:
	var out := {"casts":0,"hooked":0,"landed":0,"lost":0,"bites":[],"fights":[]}
	for k in int(given.seeds):
		var bench := water(kind,k*7+3)
		bench.hour = {"eel":22.0,"mackerel":6.0}.get(kind,14.0)
		var river: bool = kind in ["chub","trout","eel"]
		var id := "aroo_rocks" if river else "west_water"
		var who := Anglers.new(style,id,bench.work(id).at,k+1)
		who.still_water = not river
		who.sea = Vector2.RIGHT if river else (Vector2.DOWN if kind=="pollock" else Vector2.LEFT)
		if kind=="pollock":
			who.ashore = Vector2(1321,3928)
		angler(bench,"Ann",RIVER if river else (PIER if kind=="pollock" else BEACH),who.mind,delay)
		bench.run(200)
		for key in ["casts","hooked","landed","lost"]:
			out[key] += who.get(key)
		out.bites += who.bites
		out.fights += who.fights
	out.bites.sort()
	out.fights.sort()
	return out

func table(style: String,kind: String,delay: float,t: Dictionary):
	var middle := func(a: Array) -> String: return "%.0f" % a[a.size()/2] if a else "-"
	print("    | %s | %s | %d | %d | %d | %d | %d%% | %s | %s |" % [kind,style,roundi(delay*1000),t.casts,t.hooked,t.landed,roundi(100.0*t.landed/maxi(1,t.landed+t.lost)),middle.call(t.bites),middle.call(t.fights)])

func measure():
	print("    | Fish | Angler | ms | Casts | Hooked | Landed | of hooked | s to bite | s to land |")
	var all := {}
	for kind in given.kinds.split(","):
		var got := {}
		for style in (given.styles.split(",") if given.styles else ["careful","middling","careless","hammering"]):
			for delay in given.delays.split_floats(","):
				var t := fish_for(kind,style,delay)
				table(style,kind,delay,t)
				got[[style,delay]] = t.landed
				all[[style,delay]] = all.get([style,delay],0)+t.landed
				if style=="middling" and kind in ["chub","mackerel","flounder"]:
					check(t.landed>.55*(t.landed+t.lost),"%s: somebody on a first evening lands most of what they hook" % kind)
				if style=="careful":
					check(t.bites and t.bites[t.bites.size()/2]<20,"%s: something bites before anyone is bored" % kind)
	if given.styles:
		return
	var slow: float = given.delays.split_floats(",")[-1]
	var good: int = all[["careful",0.0]]
	check(good>=1.5*all[["careless",0.0]] and good>=1.5*all[["hammering",0.0]],"careful hands beat careless and hammering ones")
	check(all[["careful",slow]]>=.9*good-1,"and lose no more than a tenth at %d ms: %d of %d" % [slow*1000,all[["careful",slow]],good])

func cheats():
	print("    | Fish | Cheat | ms | Casts | Hooked | Landed | of hooked | s to bite | s to land |")
	for style in (given.styles.split(",") if given.styles else ["careful","across","never","steady","seesaw","slant","twitchy"]):
		var sum := 0
		for kind in given.kinds.split(","):
			var t := fish_for(kind,style,0.0)
			table(style,kind,0,t)
			sum += t.landed
		print("    %s: %d landed" % [style,sum])
