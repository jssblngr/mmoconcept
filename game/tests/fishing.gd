# M1 Fishing (docs/crafting/fishing.md): the rules, the bite, the pulls, the
# old one, skill and rods, what is sent, and simulated anglers against every kind.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fishing.gd
# Name parts to run only those: -- place loan bite pulls hands old skill reach kept sold tackle wire solo measure evening
# bands, evening and waters are not run unless named. bands: how often a pollock is landed by
# people below it, with both rods. evening: minutes=60 of fishing by somebody new (or able=85), and what comes of it.
# waters: what comes to bread, bait and a lure, and what it earns and teaches: place=pier or river, hour=, able=, hook=, minutes=.
# measure takes kinds=, styles=, delays= and seeds=, and prints a table.
extends SceneTree

const Bench = preload("res://tests/making/bench.gd")
const Anglers = preload("res://tests/making/anglers.gd")
const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")
const Hands = preload("res://making/hands.gd")
const Content = preload("res://content.gd")
const Services = preload("res://services.gd")
const Angling = preload("res://angling.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const PIER := Vector2(1300,3926.6)
const BEACH := Vector2(1315,3944)
const RIVER := Vector2(2015.2,3764)
const KINDS := ["chub","mackerel","flounder","pollock","trout","eel"]
const DT := 1.0/60

var failures := 0
var given := {"kinds":",".join(KINDS),"seeds":"2","delays":"0,.15","styles":"","minutes":"60","rod":"","able":"0","place":"pier","hour":"3","hook":""}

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
	for part in ["place","loan","bite","pulls","hands","old","skill","reach","kept","sold","tackle","wire","solo","measure","bands","evening","waters"]:
		if wanted.is_empty() and part not in ["bands","evening","waters"] or part in wanted:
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

# A cursor that is wherever a test puts it: cursor.to, off themselves.
func led(cursor: Dictionary) -> Callable:
	return func(_sees): return [cursor.to,false,false]

# able: how good they are, 0 to 100.
func angler(bench: Bench,who: String,at: Vector2,mind: Callable,delay:=0.0,able:=0.0):
	var p = bench.player(who,at,mind,delay)
	p.book.add(Fishing.ROD)
	p.book.practise(Angling.CRAFT,taught(able))
	return p

# What makes somebody just this good, and no better.
func taught(able: float) -> int:
	var s: Dictionary = Angling.numbers().skill
	return ceili((exp(able/s.slope)-1.0)/s.step*Angling.FISH) if able>0 else 0

func spec_of(kind: String) -> Dictionary:
	return Angling.numbers().kinds[kind]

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
	check(book.bag.get(Fishing.ROD,0)==1 and book.visits.filter(func(v): return "rod" in v).is_empty(),"the loan is a thing in the satchel, and no mark (0.113)")
	check("cry" in said.message,"and Tarn says so")
	Services.answer(book,"quay",Services.ROD_TOPIC,true)
	check(book.bag.get(Fishing.ROD,0)==1,"once")
	for kind in KINDS:
		var item: String = Content.data("making").kinds.fishing.tuning.kinds[kind].item
		check(Wardrobe.PRICES.has(item),"Nib buys %s" % item)

# While the float is under, the cursor on themselves hooks it, a second late as well.
# E does nothing for it and no harm. Too late, and the float is still out.
func bite():
	for kind in KINDS:
		var river: bool = kind in ["chub","trout","eel"]
		var id := "aroo_rocks" if river else "west_water"
		var right := 0
		for k in 8:
			var bench := water(kind,k+1)
			bench.hour = 14.0
			var cursor := {"to":Vector2.LEFT}
			var p = angler(bench,"Ann",RIVER if river else BEACH,led(cursor))
			bench.run(1)
			bench.making.ask("Ann",id,"begin")
			var w = bench.work(id)
			var line = w.lines.values()[0]
			w.cast(line)
			# On themselves before there is a bite counts for nothing.
			cursor.to = Vector2.ZERO
			bench.run(30,func(): return line.fish!=null and line.fish.state==Fish.TAKING)
			w.press(line.hand)
			check(line.phase==Fishing.WAITING and line.fish!=null and line.ring==0,"%s: E too early does no harm" % kind)
			cursor.to = Vector2.LEFT
			bench.run(9,func(): return line.open>0)
			check(line.word==Fishing.BITE and w.says(line.hand)=="","%s: and is told when, and nothing of E" % kind)
			w.press(line.hand)
			bench.run(1.0)
			check(line.phase==Fishing.WAITING and line.ring==0 and p.log.any(func(l): return "cursor on yourself" in l),"%s: E doesn't hook it, and they are told what does" % kind)
			if k%2:
				cursor.to = Vector2.ZERO
				var took: float = bench.run(3,func(): return line.phase==Fishing.FIGHT)
				right += int(line.phase==Fishing.FIGHT)
				check(absf(took-w.tuning.fills)<.1 and line.ring==1,"%s: the ring fills in its time (%.2f s)" % [kind,took])
			else:
				bench.run(3)
				check(line.phase==Fishing.WAITING and line.open<=0 and line.ring==0,"%s: too late, and the float is still out" % kind)
		check(right==4,"%s: a second after the float goes under it is still hooked (%d of 4)" % [kind,right])
	# A hand that slips.
	var bench := water("mackerel",3)
	var cursor := {"to":Vector2.LEFT}
	angler(bench,"Ann",BEACH,led(cursor))
	bench.run(1)
	bench.making.ask("Ann","west_water","begin")
	var w = bench.work("west_water")
	var line = w.lines.values()[0]
	w.cast(line)
	bench.run(30,func(): return line.open>0)
	cursor.to = Vector2.ZERO
	bench.run(.6)
	var full: float = line.ring
	var open: float = line.open
	check(full>.5 and full<1,"it fills as it goes (%.2f)" % full)
	check(open>w.tuning.stays-.1,"and the fish waits meanwhile (%.2f s left)" % open)
	cursor.to = Vector2.UP
	bench.run(.3)
	check(line.ring<full and line.ring>0 and line.open<open,"off it, the ring runs back and the time runs out (%.2f)" % line.ring)
	cursor.to = Vector2(.17,0)
	check(bench.run(3,func(): return line.phase==Fishing.FIGHT)<w.tuning.fills,"and near enough to the middle goes on from there")

# One fish on, answered by hand.
func pulls():
	# Which way the cursor has to be, and how nearly.
	for pull in range(1,Fishing.WAYS+1):
		var way := Fishing.course(pull)
		for aside in [-30,-22.5,0,22.5,30]:
			check(Fishing.answers(way.rotated(deg_to_rad(aside)),pull),"%d is answered from %.1f degrees beside it" % [pull,aside])
		for aside in [-40,40,90,180]:
			check(not Fishing.answers(way.rotated(deg_to_rad(aside)),pull),"%d isn't from %d" % [pull,aside])
		check(not Fishing.answers(way*.2,pull) and not Fishing.answers(Vector2.ZERO,pull),"nor from the middle")
	check(not Fishing.answers(Vector2.RIGHT,0),"and a lull has no answer")
	var every := {}
	for kind in KINDS+["old"]:
		var bench := water(kind,3)
		var id := "aroo_rocks" if kind in ["chub","trout","eel"] else "west_water"
		var cursor := {"to":Vector2.ZERO}
		var p = angler(bench,"Ann",RIVER if id=="aroo_rocks" else BEACH,led(cursor),0.0,spec_of(kind).level)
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
			var side: int = line.pull
			cursor.to = Fishing.course(side)
			bench.step()
			if line.phase!=Fishing.FIGHT:
				break
			if line.pull and line.pull!=side:
				sides.append(line.pull)
				every[line.pull] = true
			leapt = maxf(leapt,was.distance_to(line.spot))
			dry += int(not w.water(line.spot))
			was = line.spot
			nearest = minf(nearest,was.distance_to(p.fight.motion.point))
		check(line.phase==Fishing.HOLDING and sides.size()==int(spec.pulls),"%s: %d right answers land it (%d)" % [kind,spec.pulls,sides.size()])
		check(range(1,sides.size()).all(func(i): return sides[i]!=sides[i-1]),"%s: and every one is another way than the last: %s" % [kind,sides])
		check(leapt<.4 and dry==0,"%s: it swims, never jumps (%.2f m in a tick), and stays in the water (%d)" % [kind,leapt,dry])
		check(nearest<first-2,"%s: and comes nearer, %.1f to %.1f m" % [kind,first,nearest])
		bench.run(5)
		var item: String = spec.item
		check(line.phase==Fishing.READY and (p.goods.get(item,0)==1 if item else not p.goods.has("old")),"%s: then into the satchel by itself, and the rod is ready" % kind)
		# Nothing done, or always the wrong way, loses it.
		for wrong in [0,-1,1]:
			line = again(w,line,kind)
			var went := 0
			while line.phase==Fishing.FIGHT and went<60*60:
				# Nowhere, right across from it, or an eighth beside it.
				cursor.to = Fishing.course(line.pull)*wrong if wrong<1 else Fishing.course(line.pull).rotated(TAU/8)
				bench.step()
				went += 1
			check(line.phase==Fishing.READY and line.done==0,"%s: %s loses it" % [kind,["doing nothing","the next way to it","the wrong way"][wrong]])
	check(every.size()==Fishing.WAYS,"all eight ways come up: %s" % [every.keys()])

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
		var p = angler(bench,"Ann",Vector2(1288,3930),who.mind,0.0,85)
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
			check(Angling.SEEN in p.book.visits and p.book.visits.count(Angling.SEEN)==1,"and whoever had it out of the water has seen the purse")
	print("    Old Arrears: took the mackerel %d of 4, landed %d" % [stolen,landed])
	check(stolen>=3,"it takes a small fish on a line near the pier head")
	check(landed>=stolen-1 and landed>0,"and can be landed")
	var bench := water("",9)
	bench.hour = 21.0
	angler(bench,"Ann",Vector2(1290,3930),still)
	bench.run(4)
	check(bench.work("west_water").shoal.filter(func(f): return f.kind=="old")[0].state==Fish.AWAY,"gone when the tide is out")

# The numbers: what skill and a rod do to a fight.
func skill():
	var tuning: Dictionary = Angling.numbers()
	check(Angling.skill(0)==0 and Angling.skill(1e9)==100,"from nothing to a hundred")
	for able in [0.0,8.0,20.0,45.0,85.0]:
		check(absf(Angling.skill(taught(able))-able)<.05,"skill %.0f is reached and no more" % able)
	print("    What a beginner's fish take:")
	for spec in Angling.ladder():
		var row := []
		var last := 1e9
		for able in range(0,101,5):
			var bare := Angling.fight(spec,able,0)
			var helped := Angling.fight(spec,able,1)
			check(bare.wear<=last and helped.wear==bare.wear,"%s: more skill never makes it harder" % spec.title)
			last = bare.wear
			check(bare.needs>=mini(2,spec.pulls) and bare.needs<=spec.pulls and bare.wear<=1,"%s: %d pulls at %d" % [spec.title,bare.needs,able])
			check(not (helped.beyond and not bare.beyond),"%s: a better rod never hurts" % spec.title)
			if able>=spec.level:
				check(bare.wear==0 and not bare.beyond,"%s: an even fight wears nothing" % spec.title)
			row.append("%s%d" % ["x" if bare.beyond and helped.beyond else "r" if bare.beyond else "." if not Angling.ready(spec,able,0) else "",bare.needs])
		print("    %-12s %s" % [spec.title," ".join(row)])
	check(["chub","mackerel","flounder"].all(func(k): return Angling.ready(spec_of(k),0)),"somebody new is ready for three of them")
	check(["trout","eel","pollock","old"].all(func(k): return Angling.fight(spec_of(k),0).beyond),"and for none of the others")
	check(not Angling.fight(spec_of("trout"),0,1).beyond and Angling.fight(spec_of("eel"),0,1).beyond,"a better rod brings a trout within reach, and not an eel")
	for kind in KINDS:
		var spec := spec_of(kind)
		check(Angling.lesson(spec,spec.level)==Angling.FISH and Angling.lesson(spec,100)<Angling.lesson(spec,spec.level)*.6,"%s: teaches less to whoever is past it" % kind)
	# What is said.
	var p = angler(water(),"Ann",BEACH,still)
	var said := []
	for able in [0,1,9,19,34,74]:
		p.book.crafts = {}
		p.book.practise(Angling.CRAFT,taught(able))
		p.book.bag = {Fishing.ROD:1}
		var line: String = Services.answer(p.book,"quay",Angling.CRAFT,true).message
		check((line.ends_with(tuning.tarn.rod) or able==0) and line not in said,"Tarn has something to say at %d, and mentions the rod: %s" % [able,line])
		check(line.length()<=Content.SAID,"and it fits in the window (%d letters)" % line.length())
		check(not line.contains("%") and not RegEx.create_from_string("[0-9]").search(line),"and never a number")
		said.append(line)
		p.book.add("ash_rod")
		check(not tuning.tarn.rod in Services.answer(p.book,"quay",Angling.CRAFT,true).message,"nor the rod, once it is theirs")
	# Once they have seen the purse (0.122), he asks about it, and has somewhere else for them.
	check(Angling.purse(p.book)=="","he knows who hasn’t")
	p.book.visits.append(Angling.SEEN)
	check(Services.answer(p.book,"quay",Angling.CRAFT,true).message==tuning.tarn.after or not Angling.ready(Angling.ladder()[-1],Angling.skill_of(p.book),Angling.spare(Angling.rod(p.book,true))),"the last thing he says is another one then")
	check(Angling.purse(p.book)==tuning.tarn.purse and Angling.purse(p.book)=="","he asks once")
	check(Angling.news(7.9,8.1,0)==[spec_of("trout").ready] and Angling.news(8.1,9,0).is_empty(),"they hear when they are ready for a trout, once")
	p.book.bag = {}
	check(Services.answer(p.book,"quay",Angling.CRAFT,true).get("message","")!=tuning.tarn.dry,"nobody without a rod is told how they fish")

# Fights by somebody who makes no mistake, against fish above them.
func reach():
	for row in [["trout",0,"",false],["trout",0,"ash_rod",true],["trout",4,"",true],["eel",8,"",false],["eel",11,"",true],["pollock",0,"",false],["pollock",0,"ash_rod",false],
			["pollock",20,"",false],["pollock",20,"ash_rod",true],["pollock",26,"",true],["old",0,"",false],["old",64,"",false],["old",66,"",true],["old",62,"ash_rod",true],["chub",30,"",true]]:
		var kind: String = row[0]
		var cursor := {"to":Vector2.ZERO}
		var id := "aroo_rocks" if kind in ["chub","trout","eel"] else "west_water"
		var bench := water(kind,5)
		bench.hour = 15.0
		var p = angler(bench,"Ann",RIVER if id=="aroo_rocks" else BEACH,led(cursor),0.0,row[1])
		if row[2]:
			p.book.add(row[2])
		var had: int = p.book.craft(Angling.CRAFT)
		bench.run(1)
		var line = hooked(bench,"Ann",id,kind,p.fight.motion.point+offing(id))
		var where := "%s at %d with %s" % [kind,row[1],row[2] if row[2] else "the loan"]
		check(line.beyond!=row[3] and (line.word==Fishing.HEAVY)==line.beyond,"%s: they are told at once whether it is too much" % where)
		var worn := 0.0
		var good := 0
		var time := 0.0
		while line.phase==Fishing.FIGHT and time<60:
			cursor.to = Fishing.course(line.pull)
			bench.step()
			time += DT
			if line.phase==Fishing.FIGHT:
				good = line.done
				check(line.strain>=worn and line.strain<line.limit,"%s: the line only ever wears" % where)
				worn = line.strain
				var told: Dictionary = Fishing.read(bench.work(id).shown(),bench.work(id).at).lines[0]
				check(absf(told.strain-line.strain/line.limit)<.05,"%s: and everybody can see how far" % where)
		var landed: bool = line.phase==Fishing.HOLDING
		check(landed==row[3],"%s: %s" % [where,"is brought in" if row[3] else "parts the line"])
		if landed and kind=="chub":
			check(line.needs==2,"%s: an easy one is soon out (%d)" % [where,line.needs])
		bench.run(.2)
		var gained: int = p.book.craft(Angling.CRAFT)-had
		check(gained>0,"%s: and either way they learn (%d)" % [where,gained])
		if not landed:
			check(gained<Angling.FISH*.4,"%s: but less than from a catch (%d)" % [where,gained])
			check(kind=="old" or p.log.any(func(l): return "too strong for you yet" in l),"%s: and know why it is gone: %s" % [where,p.log])
			check(p.log.any(func(l): return "better rod" in l)==(kind!="old" and not Angling.fight(spec_of(kind),row[1],1).beyond and not row[2]),"%s: a better rod is mentioned only if it would have done: %s" % [where,p.log])
		print("    %-32s %s after %d of %d pulls, %.0f s, +%d" % [where,"landed" if landed else "lost",good+int(landed),line.needs if landed else int(spec_of(kind).pulls),time,gained])
	# Doing nothing teaches nothing.
	var bench := water("mackerel",6)
	var p = angler(bench,"Ann",BEACH,still)
	bench.run(1)
	var line = hooked(bench,"Ann","west_water","mackerel",BEACH+Vector2(-8,0))
	bench.run(30,func(): return line.phase!=Fishing.FIGHT)
	bench.run(.2)
	check(p.book.crafts.is_empty(),"and nothing is learnt by doing nothing")

# The rod bought, and skill and rod saved with the traveller.
func kept():
	var fight := Encounter.new(Motion.new(),false)
	var book := Wardrobe.new()
	book.bind(fight)
	var price: int = Wardrobe.RODS.ash_rod.price
	book.glints = price-1
	Services.answer(book,"quay","ash_rod",true)
	check(not book.owns("ash_rod") and book.glints==price-1,"nobody buys what they can't pay for")
	book.glints = price+5
	Services.answer(book,"host","ash_rod",true)
	check(not book.owns("ash_rod"),"nor from anybody else")
	Services.answer(book,"quay","ash_rod",true)
	Services.answer(book,"quay","ash_rod",true)
	check(book.bag.get("ash_rod",0)==1 and book.glints==5,"one rod, paid for once")
	check(Angling.has_rod(book) and Angling.rod(book)=="ash_rod" and not book.owns(Fishing.ROD),"it is enough to fish with")
	book.practise(Angling.CRAFT,1234)
	check(not JSON.stringify(book.view()).contains("craft") and not JSON.stringify(book.view()).contains("1234"),"and no client is told how good they are")
	var path := "user://angler.json"
	book.file = path
	check(book.save(),"saved")
	var back := Wardrobe.new()
	back.bind(Encounter.new(Motion.new(),false))
	check(back.restore(path) and back.craft(Angling.CRAFT)==1234 and Angling.rod(back)=="ash_rod","and read again")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(d.version==float(preload("res://archive.gd").NEWEST),"the newest archive")
	for spoilt in [null,5,"x",{"fishing":-4},{"fishing":"many"},{"fishing":[1]},{"fishing":1e99}]:
		var bad := d.duplicate(true)
		bad.crafts = spoilt
		FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(bad))
		var other := Wardrobe.new()
		other.bind(Encounter.new(Motion.new(),false))
		check(other.restore(path) and other.craft(Angling.CRAFT)>=0 and other.craft(Angling.CRAFT)<=Wardrobe.MOST_CRAFT and other.glints==5,"a spoiled craft never loses the traveller: %s" % [spoilt])
	# Somebody saved by 0.83.
	d.erase("crafts")
	d.version = 26
	preload("res://tests/places.gd").before_burning(d)
	d.worn.erase("Gloves")        # which nobody had a place for before 30
	d.visits = ["rod"]
	d.bag.erase("ash_rod")
	d.erase("hook")
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(d))
	var older := Wardrobe.new()
	older.bind(Encounter.new(Motion.new(),false))
	check(older.restore(path) and older.crafts.is_empty() and Angling.rod(older)==Fishing.ROD and "rod" not in older.visits,"whoever fished before 0.84 has the rod and everything to learn")

# Nib takes fish by the so many, and what is too little stays theirs.
func sold():
	for kind in KINDS:
		if kind!="old":
			var id: String = "brook_trout" if kind=="trout" else kind
			check(Wardrobe.lot(id)>1 and Wardrobe.PRICES[id]==1,"%s: several for a glint" % id)
	check(Wardrobe.lot("grain")==1 and Wardrobe.worth("grain",3)==3*Wardrobe.PRICES.grain,"everything else goes one at a time, as ever")
	var book := Wardrobe.new()
	book.bind(Encounter.new(Motion.new(),false))
	var lot := Wardrobe.lot("mackerel")
	book.bag = {"mackerel":lot*2+3,"grain":2}
	book.glints = 0
	for count in [1,lot-1,lot+1,0,-lot,lot*3]:
		check(not book.trade("factor","mackerel",count) and book.glints==0 and book.bag.mackerel==lot*2+3,"he won't take %d" % count)
	var told: Dictionary = Services.answer(book,"factor","mackerel",true)
	check(book.glints==1 and book.bag.mackerel==lot+3 and "those %d" % lot in told.message,"one lot: "+told.message)
	told = Services.answer(book,"factor",Services.ALL+"mackerel",true)
	check(book.glints==2 and book.bag.mackerel==3 and "those %d" % lot in told.message,"all he can take: "+told.message)
	for key in ["mackerel",Services.ALL+"mackerel"]:
		told = Services.answer(book,"factor",key,true)
		check(book.glints==2 and book.bag.mackerel==3 and "%d at a time" % lot in told.message,"too few: "+told.message)
	book.bag.mackerel = lot*4
	told = Services.answer(book,"factor",Services.ALL+"mackerel",true)
	check(book.glints==6 and not book.bag.has("mackerel") and "all %d" % (lot*4) in told.message,"every one: "+told.message)
	told = Services.answer(book,"factor","grain",true)
	check(book.glints==6+Wardrobe.PRICES.grain and book.bag.grain==1 and "take it" in told.message,"and one barley: "+told.message)

# Bait and lures: bought by the so many, put on with Q, used up as they should be,
# and each brings what it is for.
func tackle():
	var parcel := Wardrobe.parcel("bait")
	var price: int = Wardrobe.STOCK.quay.bait
	var book := Wardrobe.new()
	book.bind(Encounter.new(Motion.new(),false))
	book.bag = {}
	book.glints = price
	var told: Dictionary = Services.answer(book,"quay","bait",true)
	check(parcel>1 and book.bag.get("bait",0)==parcel and book.glints==0 and "Fresh" in told.message,"%d for %d: %s" % [parcel,price,told.message])
	told = Services.answer(book,"quay","bait",true)
	check(book.bag.bait==parcel and "short" in told.message,"no glints, no bait")
	book.glints = 50
	told = Services.answer(book,"quay","lure",true)
	check(not book.bag.has("lure") and book.glints==50 and "Not yet" in told.message,"no lure for a beginner: "+told.message)
	book.practise(Angling.CRAFT,taught(20))
	check("lure" in Angling.remark(book),"until Tarn says so: "+Angling.remark(book))
	check(Services.answer(book,"quay","lure",true).message!=told.message and book.bag.get("lure",0)==1 and book.glints==50-Wardrobe.STOCK.quay.lure,"a lure at a time")
	book.bag = {"grain":Wardrobe.STACK*(book.spaces()-1)+1,"bait":1}
	book.bag.erase("bait")
	told = Services.answer(book,"quay","bait",true)
	check(not book.bag.has("bait") and "nowhere" in told.message and book.glints==50-Wardrobe.STOCK.quay.lure,"nor without room: "+told.message)
	book.bag = {"grain":Wardrobe.STACK*(book.spaces()-1),"bait":Wardrobe.stack("bait")-parcel+1}
	check(book.used()==book.spaces() and Wardrobe.stack("bait")>Wardrobe.STACK,"a tin holds more than ten")
	told = Services.answer(book,"quay","bait",true)
	check(book.bag.bait==Wardrobe.stack("bait")-parcel+1 and "nowhere" in told.message,"nor with room for only some of it")
	# What is on the hook.
	var bench := water("",5)
	var cursor := {"to":Vector2.LEFT}
	var p = angler(bench,"Ann",BEACH,led(cursor),0,40)
	p.book.bag = {Fishing.ROD:1}
	bench.run(1)
	bench.making.ask("Ann","west_water","begin")
	var w = bench.work("west_water")
	var hand = bench.making.people.Ann
	var line = w.lines[hand]
	check(w.says(hand)=="Cast" and w.hook_of(line)=="bread","with nothing else to put on, nobody is asked")
	bench.making.ask("Ann","west_water","swap")
	check(w.hook_of(line)=="bread","and there is nothing to change")
	p.book.bag = {Fishing.ROD:1,"bait":3,"lure":2}
	check("bread" in w.says(hand) and w.says(hand).ends_with("Q    Change"),"bread to begin with: "+w.says(hand))
	var went := []
	for i in 3:
		bench.making.ask("Ann","west_water","swap")
		went.append(w.hook_of(line))
	check(went==["bait","lure","bread"],"round and round: %s" % [went])
	bench.making.ask("Ann","west_water","swap")
	check("3 left" in w.says(hand),"and how many: "+w.says(hand))
	var flounder = w.shoal.filter(func(f): return f.kind=="flounder")[0]
	var out: Vector2 = BEACH+offing("west_water")
	var bite := func(l,fish):
		fish.arrive(out,out)
		l.to = out
		w.splash(l)
		l.fish = fish
		fish.state = Fish.TAKING
		l.wait = 0
		l.left = 0
	var hook := func(l):
		cursor.to = Vector2.ZERO
		bench.run(2,func(): return l.phase==Fishing.FIGHT)
		cursor.to = Vector2.LEFT
	# Reeled in, it is still there.
	line.to = out
	w.splash(line)
	bench.making.ask("Ann","west_water","swap")
	check(w.hook_of(line)=="bait","not while it is in the water")
	w.go(line,Fishing.READY)
	bench.step()
	check(p.book.bag.bait==3,"nothing took it, so it is not gone")
	bite.call(line,flounder)
	bench.step()
	check(line.open>0 and p.book.bag.bait==3,"a bite")
	hook.call(line)
	bench.step()
	check(line.phase==Fishing.FIGHT and p.book.bag.bait==2,"hooked, and one is eaten")
	w.lose(line,"Gone.")
	bench.step()
	check(p.book.bag.bait==2 and p.book.bag.lure==2,"lost, and nothing more is")
	bite.call(line,flounder)
	bench.run(6,func(): return line.word==Fishing.QUIET and line.fish==null)
	bench.step()
	check(p.book.bag.bait==1 and line.phase==Fishing.WAITING,"too late, and that one is eaten too")
	bite.call(line,flounder)
	bench.step()
	hook.call(line)
	bench.step()
	check(not p.book.bag.has("bait") and w.hook_of(line)=="bread" and p.log.any(func(l): return "last of your bait" in l),"and the last: %s" % [p.log.slice(-2)])
	w.land(line)
	w.keep(line)
	bench.step()
	# A lure stays until something gets away with it.
	bench.making.ask("Ann","west_water","swap")
	check(w.hook_of(line)=="lure","a lure")
	var mackerel = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
	bite.call(line,mackerel)
	bench.step()
	hook.call(line)
	w.land(line)
	w.keep(line)
	bench.step()
	check(p.book.bag.lure==2,"it lands one and is as good as before")
	bite.call(line,mackerel)
	bench.step()
	hook.call(line)
	w.lose(line,"The line parts.")
	bench.step()
	check(p.book.bag.lure==1 and w.hook_of(line)=="lure" and "another" in p.log[-1],"one gone, and another tied on: "+p.log[-1])
	bite.call(line,mackerel)
	bench.step()
	hook.call(line)
	bench.making.ask("Ann","west_water","leave")
	bench.step()
	check(not p.book.bag.has("lure") and "bread" in p.log[-1],"left with a fish on, hook and all: "+p.log[-1])
	# Set down while it is out.
	p.book.bag = {Fishing.ROD:1,"lure":1}
	bench.making.ask("Ann","west_water","begin")
	line = w.lines[hand]
	check(w.hook_of(line)=="lure","what they had ready is ready again")
	bite.call(line,mackerel)
	bench.step()
	hook.call(line)
	p.book.bag = {Fishing.ROD:1}
	w.lose(line,"The line parts.")
	bench.step()
	check(p.book.bag=={Fishing.ROD:1} and hand.spent.is_empty() and w.hook_of(line)=="bread","what was set down isn't paid for twice")
	# Each brings what it is for: two fish as far away, one on either side.
	for row in [["bait","flounder","mackerel"],["lure","pollock","flounder"]]:
		var b2 := water("",6)
		var q = angler(b2,"Ann",BEACH,still)
		q.book.bag = {Fishing.ROD:1,row[0]:5}
		b2.run(1)
		b2.making.ask("Ann","west_water","begin")
		b2.making.ask("Ann","west_water","swap")
		var w2 = b2.work("west_water")
		var l2 = w2.lines.values()[0]
		check(w2.hook_of(l2)==row[0],row[0]+" on")
		var liked = w2.shoal.filter(func(f): return f.kind==row[1])[0]
		var other = w2.shoal.filter(func(f): return f.kind==row[2])[0]
		for fish in w2.shoal:
			fish.leave(999)
		liked.arrive(out+Vector2(0,6),out+Vector2(0,6))
		other.arrive(out-Vector2(0,5),out-Vector2(0,5))
		l2.to = out
		w2.splash(l2)
		b2.run(8,func(): return l2.fish!=null)
		check(l2.fish==liked,"%s brings the %s, though a %s is nearer" % row)
	# What everybody near is told of it.
	p.book.bag = {Fishing.ROD:1,"bait":1}
	bench.making.ask("Ann","west_water","swap")
	check(Fishing.read(w.shown(),w.at).lines[0].hook==1,"the float says what is under it")
	check(not Fishing.problems({"hooks":{"bait":{"title":"bait","gone":"stolen","last":"x","draws":{"whale":2,"eel":0}}}}).filter(func(s): return "whale" in s).is_empty(),"and a slip in the file is found")

# What comes to each hook somewhere, what is spent on it, and what it teaches.
func waters():
	var river: bool = given.place=="river"
	var id := "aroo_rocks" if river else "west_water"
	var at := RIVER if river else PIER if given.place=="pier" else BEACH
	print("    %s, %s o'clock, skill %s, %s min" % [given.place,given.hour,given.able,given.minutes])
	print("    | Hook | Landed | Lost | s to bite | What | Glints | Spent | Left an hour | Taught an hour |")
	for hook in (given.hook.split(",") if given.hook else Fishing.HOOKS):
		var bench := water("",11)
		var who := Anglers.new(given.styles if given.styles else "newcomer",id,bench.work(id).at,4)
		who.sea = Vector2.RIGHT if river else Vector2.DOWN if given.place=="pier" else Vector2.LEFT
		var p = angler(bench,"Ann",at,who.mind,.08,float(given.able))
		p.book.bag = {Fishing.ROD:1}
		if given.rod:
			p.book.add(given.rod)
		p.book.pack = "hide_pack"
		bench.hour = float(given.hour)
		var caught := {}
		var earned := 0.0
		var used := 0
		var before: int = p.book.craft(Angling.CRAFT)
		for i in int(given.minutes)*6:
			if hook!=Fishing.BREAD:
				p.book.bag[hook] = 40
				var hand = bench.making.people.get("Ann")
				if hand:
					p.book.hook = hook
					for l in bench.work(id).lines.values():
						l.hook = hook
			bench.run(10)
			if hook!=Fishing.BREAD:
				used += 40-p.book.bag.get(hook,0)
			for good in p.book.bag.keys():
				if Wardrobe.PRICES.has(good):
					caught[good] = caught.get(good,0)+p.book.bag[good]
					earned += float(p.book.bag[good])*Wardrobe.PRICES[good]/Wardrobe.lot(good)
					p.book.bag.erase(good)
		who.bites.sort()
		var cost: float = 0.0 if hook==Fishing.BREAD else float(used)*Wardrobe.STOCK.quay[hook]/Wardrobe.parcel(hook)
		var hours: float = float(given.minutes)/60
		print("    | %s | %d | %d | %.0f | %s | %.0f | %.0f | %.0f | %d |" % [hook,who.landed,who.lost,who.bites[who.bites.size()/2] if who.bites else 0.0,caught,earned,cost,(earned-cost)/hours,(p.book.craft(Angling.CRAFT)-before)/hours])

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
	line.pull = 8
	line.done = 3
	var back: Dictionary = Fishing.read(w.shown(),w.at).lines[0]
	check(back.slot==line.slot and back.phase==line.phase and back.pull==8 and back.done==3 and back.needs==line.needs,"a line reads back as it was")

# The real game: the cursor in the ring hooks a fish, and then the cursor or the arrow
# keys answer a pull where its arrow stands, however the view is turned.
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
	if not scene.book.owns(Fishing.ROD):
		scene.book.add(Fishing.ROD)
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
	check(not scene.stage.pointing(),"and a click walks away")
	var view_ = scene.stage.views.values().filter(func(v): return v[0].id=="west_water")[0][0]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	# It takes the bait, and the float goes under.
	var fish = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
	fish.arrive(BEACH+Vector2(-8,0),BEACH+Vector2(-8,0))
	line.to = fish.spot
	w.splash(line)
	line.fish = fish
	fish.state = Fish.TAKING
	line.wait = 0
	line.left = 0
	go.call(30,scene.stage.steer(Vector2.LEFT,Vector2(-off.x,0)))
	check(view_.biting() and scene.stage.words=="" and line.ring==0,"a bite, and the ring is there")
	view_._process(DT)
	check(view_.signs.get_surface_count()==1 and view_.label.visible and view_.label.text==Fishing.WORDS[Fishing.BITE],"and is drawn, with what to do")
	scene._unhandled_input(click)
	check(not scene.following,"a click in it walks nobody away")
	for view in scene.VIEWS.size():
		scene.view_index = view
		scene.place_camera(scene.hero.position)
		var round_: float = size.y*view_.ROUND/22.0
		for k in 8:
			var beside := Vector2.from_angle(k*TAU/8)
			check(scene.stage.steer(Vector2.RIGHT,beside*round_*.9)==Vector2.ZERO,"in the ring in view %d" % view)
			check(not Fishing.centred(scene.stage.steer(Vector2.RIGHT,beside*round_*1.12)),"and out of it")
			# For as long as they haven't heard of the bite, or while walking.
			check(Fishing.centred(scene.screen_heading(beside*round_*.9,size.y)),"which the rules see as the middle anyhow")
	go.call(40,scene.stage.steer(Vector2.LEFT,Vector2(4,-6)))
	check(line.ring>.5 and absf(view_.ring-line.ring)<.3 and view_.ring>.3,"it fills, and they see it (%.2f of %.2f)" % [view_.ring,line.ring])
	view_._process(DT)
	go.call(40,scene.stage.steer(Vector2.LEFT,Vector2(4,-6)))
	check(line.phase==Fishing.FIGHT,"and the fish is on")
	line.time = 99.0         # not yet
	line.pull = 0
	scene._unhandled_input(click)
	check(scene.stage.pointing() and not scene.following,"nor does one in a fight")
	var key := func(code: int,down: bool):
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	for view in scene.VIEWS.size():
		scene.view_index = view
		scene.place_camera(scene.hero.position)
		var met := {}
		for k in 8:
			# An eighth of the screen, counted from the right, and the pull whose arrow stands there.
			var there := Vector2.from_angle(k*TAU/8)
			var pull := 1+posmod(k+view_.turned(),8)
			met[pull] = true
			for aside in [-20,0,20]:
				var at_ := there.rotated(deg_to_rad(aside))*size.y*.13
				check(Fishing.answers(scene.stage.steer(Vector2.ZERO,Vector2(at_.x,-at_.y)),pull),"cursor %d, %d beside, in view %d" % [k,aside,view])
			# The fish goes near enough that way for anybody to see.
			var seen: float = rad_to_deg(absf(Fishing.course(pull).rotated(-deg_to_rad(scene.VIEWS[view])).angle_to(there)))
			check(seen<15.1,"the fish goes where the arrow points in view %d, give or take %.0f degrees" % [view,seen])
			var codes := []
			if absf(there.x)>.1:
				codes.append(KEY_RIGHT if there.x>0 else KEY_LEFT)
			if absf(there.y)>.1:
				codes.append(KEY_UP if there.y>0 else KEY_DOWN)
			for code in codes:
				key.call(code,true)
			check(Fishing.answers(scene.stage.steer(Vector2.ZERO,Vector2(-there.x,there.y)*size.y*.2),pull),"arrow keys %d in view %d, over the cursor" % [k,view])
			for code in codes:
				key.call(code,false)
		check(met.size()==8,"every pull has its arrow in view %d" % view)
	check(scene.stage.steer(Vector2(.1,.4),Vector2(0,8))==Vector2.ZERO,"on themselves is no way at all")
	# And one is caught that way, from the arrow they are shown to the satchel.
	line.time = .3
	var had: int = scene.book.bag.get("mackerel",0)
	for i in 60*25:
		var mine: Array = scene.stage.mine[-1][1]
		var told: Array = Fishing.read(view_.latest,view_.at).lines
		var arrow: Vector2 = Fishing.course(told[0].pull if told else 0).rotated(-view_.turned()*TAU/8)*size.y*.15
		go.call(1,scene.stage.steer(Vector2.ZERO,Vector2(arrow.x,-arrow.y)))
		if i%10==0:
			view_._process(DT)
		check(mine.size()==3,"the angler is told their own")
		if line.phase==Fishing.READY:
			break
	check(scene.book.bag.get("mackerel",0)==had+1,"caught, and in the satchel (%s)" % [scene.book.bag])
	check(scene.book.craft(Angling.CRAFT)>0,"and something learnt")
	# With a rod of their own it is another rod they hold, the next time they begin.
	scene.book.add("ash_rod")
	go.call(30)
	check(scene.book.in_hands()==Fishing.ROD and not view_.rods[0].fine,"what is in their hands stays there")
	scene.work("leave")
	scene.book.put_by()
	go.call(30)
	scene.interact()
	go.call(30)
	check(scene.book.in_hands()=="ash_rod","and then they take the better one")
	view_ = scene.stage.views.values().filter(func(v): return v[0].id=="west_water")[0][0]
	check(scene.stage._wielding.values().any(func(t): return t[1]==Fishing.FINE+"0") and view_.rods[0].fine,"the better rod is the one in their hands")
	view_._process(DT)
	# What Tarn has for sale, and to say.
	var talk = scene.talk
	talk.book = scene.book
	talk.speaker = "quay"
	var first := []
	var rows := []
	for page in 8:
		talk.sale_page = page
		for group in talk.groups():
			for r in group[1]:
				rows.append(r.key)
		if page==0:
			first = rows.duplicate()
	check("ash_rod" in rows and Angling.CRAFT in first,"Tarn sells it and can be asked: %s" % [rows])
	check("bait" in first and "lure" in first and "ash_rod" not in first,"what they come back for is first, once the rod is theirs")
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
		var p = angler(bench,"Ann",RIVER if river else (PIER if kind=="pollock" else BEACH),who.mind,delay,spec_of(kind).level)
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
	for style in (given.styles.split(",") if given.styles else ["plain","newcomer","mashing","leaning","circling","circling:.16","asleep"]):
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
		elif style.begins_with("circling"):
			check(share<.2,"nor is going round and round, fast or slow")
		elif style=="asleep":
			check(landed==0,"and neither is doing nothing")

# Somebody new, an evening long: mackerel and flounder from the beach, and the
# river once they are ready for trout. What they are after a while.
func evening():
	var who := Anglers.new(given.styles if given.styles else "plain","west_water",Vector2(1303,3932),4)
	var bench := water("",11)
	var p = angler(bench,"Ann",BEACH,who.mind,.08,float(given.able))
	if given.rod:
		p.book.add(given.rod)
	bench.hour = 6.0
	var earned := 0
	var kinds := {}
	for minute in int(given.minutes):
		bench.run(60)
		bench.hour = fposmod(bench.hour+.24,24)
		for id in p.book.bag.keys():
			if Wardrobe.PRICES.has(id):
				# What is too little to sell stays in the satchel.
				var sold: int = p.book.sellable(id)
				var had: int = p.book.glints
				if p.book.trade("factor",id,sold):
					earned += p.book.glints-had
					kinds[id] = kinds.get(id,0)+sold
		if minute%5==4:
			var able := Angling.skill_of(p.book)
			print("    %3d min  skill %.1f  landed %d  lost %d  %d glints  ready for %s" % [minute+1,able,who.landed,who.lost,earned,
				", ".join(Angling.ladder().filter(func(s): return Angling.ready(s,able,Angling.spare(Angling.rod(p.book)))).map(func(s): return s.title))])
	print("    sold: %s" % [kinds])
	check(who.landed>int(given.minutes)*.8,"fish come steadily (%d)" % who.landed)

# How often a pollock comes in, by how far it is above whoever has it on the line.
func bands():
	var level: float = spec_of("pollock").level
	var rate := {}
	print("    | Above them by | Rod | Angler | Landed | Seconds |")
	for style in ["plain","newcomer"]:
		for gap in [0,12,18,22,40]:
			for rod in ["","ash_rod"]:
				var bench := water("pollock",21)
				var who := Anglers.new(style,"west_water",bench.work("west_water").at,5)
				var p = angler(bench,"Ann",BEACH,who.mind,.05)
				if rod:
					p.book.add(rod)
				bench.run(1)
				var fights := 10 if style=="plain" else 50
				var landed := 0
				var spent := 0.0
				for i in fights:
					# Just as good every time, whatever the last one taught.
					p.book.crafts = {}
					p.book.practise(Angling.CRAFT,taught(level-gap))
					var line = hooked(bench,"Ann","west_water","pollock",BEACH+offing("west_water")) if i==0 else again(bench.work("west_water"),bench.work("west_water").lines.values()[0],"pollock")
					var ticks := 0
					while line.phase==Fishing.FIGHT and ticks<3600:
						bench.step()
						ticks += 1
					landed += int(line.phase==Fishing.HOLDING)
					spent += ticks*DT
					bench.run(.1)
				var share := 100.0*landed/fights
				rate[[style,gap,rod]] = share
				print("    | %d | %s | %s | %d%% | %.1f |" % [gap,rod if rod else "loan",style,roundi(share),spent/fights])
	for style in ["plain","newcomer"]:
		check(rate[[style,0,""]]>=85 and rate[[style,22,""]]==0 and rate[[style,22,"ash_rod"]]>=30 and rate[[style,40,"ash_rod"]]==0,"%s: an even fight is won, one out of reach takes the better rod, and one far off can't be won" % style)
