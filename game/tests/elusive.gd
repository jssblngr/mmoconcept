extends SceneTree

# What cannot be hit: the wisps that belong to nobody at the desk (wild.gd lure,
# encounter.gd miss_chance and dodges). First the rules, then how often fighters
# land a blow, then a stretch of a night with three of them after one den, on
# the real server world. Prints the figures for docs/playtesting.md.
# Longer hunts: godot --headless -s tests/elusive.gd -- hunt=300

const Party = preload("res://tests/party.gd")
const Balance = preload("res://tests/balance.gd")
const Archery = preload("res://archery.gd")
const World = preload("res://world.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Duel = preload("res://tests/duel.gd")
const Motion = preload("res://motion.gd")
const DT := 1.0/60

var failures := 0
var checks := 0

func check(ok: bool,label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	odds()
	blades()
	arrows()
	harmless()
	runs()
	places()
	var seconds := 60.0
	var sizes := [100,500,1000]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hunt="):
			seconds = float(arg.trim_prefix("hunt="))
		elif arg.begins_with("ranks="):
			sizes = [int(arg.trim_prefix("ranks="))]
	print("| Three Fighters after one den, %d s of night | swings at it | hits | put out | taught each |" % seconds)
	for ranks in sizes:
		var r := hunt(ranks,seconds)
		print("| %d ranks each | %d | %d | %d | %s |" % [ranks,r.swings,r.hits,r.fell,r.taught])
	print("Elusive checks ",checks," failures ",failures)
	quit(1 if failures else 0)

func fighter(ranks: int,role:="Fighter") -> Encounter:
	var e := Encounter.new()
	Training.apply(e.player,role,Duel.experience(Balance.spread(role,"even" if role=="Fighter" else "wayfarer",ranks)))
	return e

func wisp(kind:="marsh_wisp"):
	return Encounter.Creature.new(Encounter.FORMS[kind],Vector2(0,1.2))

func odds():
	print("| Swings that find it | Fighter | Healer |")
	var last := 0.0
	for ranks in [0,20,100,150,500,600,1000,3000]:
		var f := 1-fighter(ranks).miss_chance(wisp())
		var h := 1-fighter(ranks,"Healer").miss_chance(wisp())
		print("| %d ranks | %.1f%% | %.1f%% |" % [ranks,f*100,h*100])
		check(f>=last and f<=1/6.0+1e-3,"more with every rank, and never better than a die (%d: %.3f)" % [ranks,f])
		check(h<.03,"hardly ever for a Healer (%.3f)" % h)
		last = f
	check(1-fighter(20).miss_chance(wisp())<.03,"next to never for a new Fighter")
	check(1-fighter(1000).miss_chance(wisp())>.15,"about a six for the best")
	for kind in Encounter.KINDS:
		for form in Encounter.KINDS[kind].forms:
			check((form.get("elusive",0.0)>0)==(kind=="wisp"),"only wisps: "+form.id)

func blades():
	for row in [[20,.001,.05],[1000,.13,.20]]:
		var e := fighter(row[0])
		e.rng.seed = 7
		var hits := 0
		for i in 4000:
			var w = wisp()
			e.engaged = w
			e.player.cooldown = 0
			e.player.balance = e.player.capacity
			e.strike("me",i)
			hits += int(w.health<w.definition.health)
		var part := hits/4000.0
		check(part>row[1] and part<row[2],"a blade: %d ranks, %.3f" % [row[0],part])

func arrows():
	for row in [[20,.001,.05],[1000,.13,.20]]:
		var e := fighter(row[0])
		e.archery = Archery.new()
		e.rng.seed = 11
		var hits := 0
		var flown := 0
		for i in 1500:
			var w = wisp()
			w.point = e.motion.point+Vector2(0,3)
			w.health = 50
			w.wild = true
			e.roster.list = [w]
			var shot := {"from":e.motion.point,"way":Vector2(0,1),"asked":8.0,"far":8.0,"reach":8.0,"end":Archery.EARTH,"high":1.0,"low":0.0,"gone":0.0,"id":i}
			e.archery.flights.append(shot)
			e.archery.spent.clear()
			while e.archery.flights:
				e.archery.advance(e,DT,"me",i)
			hits += int(w.pierced>0 or w.health<50)
			flown += int(e.archery.spent.size()>0)
		var part := hits/1500.0
		check(part>row[1] and part<row[2],"an arrow: %d ranks, %.3f" % [row[0],part])
		check(hits+flown==1500,"one that misses flies on to where it was going (%d, %d)" % [hits,flown])

func harmless():
	for form in Encounter.KINDS.wisp.forms:
		check(not form.bites,form.id+" never bites")

# One runner after one light: it keeps ahead, waits for them, and is gone by day.
func runs():
	var motion := Motion.new()
	var e := Encounter.new(motion)
	var w = null
	for s in e.actors:
		if s.origin.contains("Lights29_24"):
			w = s
			break
	check(w!=null,"a light in the Blackspruce")
	e.only([w])
	e.roster.hour = 12.0
	motion.point = w.den+Vector2(9,0)
	e.advance_creature(w,DT)
	check(w.pose==preload("res://pose.gd").HIDE and w.wild,"not by day")
	e.roster.hour = 23.0
	var least := INF
	for i in 600:
		motion.point += motion.point.direction_to(w.point)*motion.max_speed*DT if motion.point.distance_to(w.den)<30 else Vector2.ZERO
		e.advance_creature(w,DT)
		if i>30:
			least = minf(least,motion.point.distance_to(w.point))
	check(least>3.0,"nobody runs one down in the open (%.1f m)" % least)
	check(not w.alert,"and it is never after anybody")
	var stood: Vector2 = w.point
	for i in 300:
		e.advance_creature(w,DT)
	check(w.point.distance_to(stood)<9 and w.point.distance_to(motion.point)<14,"it waits when they do")

# Out of the way, more of them the further in, and some that hum.
func places():
	var motion := Motion.new()
	motion.index_map()
	# The five on the Dark Shore of the upper lakes have a wood of their own (0.100).
	var all: Array = motion.map.dens.filter(func(d): return d.variant=="far_wisp")
	var lakes: Array = all.filter(func(d): return d.name.begins_with("UpperLights"))
	check(lakes.size()==5 and lakes.all(func(d): return d.at.y>7000 and motion.map.region_at(d.at)!="blackspruce" and motion.clear_spot(d.at,0)),"and five round the upper lakes (%d)" % lakes.size())
	var ours: Array = all.filter(func(d): return d not in lakes)
	check(ours.size()==14,"every den of them is there (%d)" % ours.size())
	var homes: Array = motion.map.fonts.map(func(f): return f.at)
	for id in preload("res://residents.gd").PEOPLE:
		homes.append(preload("res://residents.gd").PEOPLE[id].place)
	for d in ours:
		check(motion.map.region_at(d.at)=="blackspruce" and motion.clear_spot(d.at,0),d.name+" stands in the Blackspruce")
		check(homes.all(func(h): return h.distance_to(d.at)>250),d.name+" is near nobody's door")
		var road := false
		for i in 24:
			for r in [20,40,60,80]:
				road = road or motion.map.kind_at(d.at+Vector2.from_angle(i*TAU/24)*r) in [1,2,6]
		check(not road,d.name+" is well off the road")
	var e := Encounter.new(motion)
	var far: Array = e.actors.filter(func(s): return s.definition.id=="far_wisp")
	for s in far:
		s.pose = 0
	var hum: int = far.filter(func(s): return preload("res://wild.gd").hums(s)).size()
	check(hum>2 and hum<far.size()/2.0,"some of them hum (%d of %d)" % [hum,far.size()])
	check(e.actors.filter(func(s): return s.definition.id=="marsh_wisp").all(func(s): return not preload("res://wild.gd").hums(s)),"none in the marsh does")

# Three after one den of the marsh, spread round the light nearest to them.
func hunt(ranks: int,seconds: float) -> Dictionary:
	var motion := Motion.new()
	motion.index_map()
	motion.map.dens = motion.map.dens.filter(func(d): return d.name=="Marsh22_7a")
	seed(ranks)
	var w := World.new(motion,"user://elusive")
	w.habitat.rng.seed = 5
	w.habitat.populate()
	w.clock.hour = 23.0
	var foes: Array = w.habitat.actors
	var people := []
	for i in 3:
		w.join(Party.NAMES[i],i+2)
		var g = w.people[Party.NAMES[i]]
		g.book.file = ""
		g.book.profession = "Fighter"
		var known: Dictionary = Balance.spread("Fighter","even",ranks)
		for skill in known:
			g.book.lessons[skill] = Training.threshold(int(known[skill]))
			g.book.practice += g.book.lessons[skill]
		g.set_meta("initial",g.book.practice)
		g.book.apply_training()
		g.fight.player.health = g.fight.player.vitality
		g.fight.player.balance = g.fight.player.capacity
		g.fight.rng.seed = ranks*31+i
		g.fight.motion.point = motion.resume(foes[0].den+Vector2(-9+3*i,4))
		people.append(g)
	var out := {"swings":0,"hits":0,"fell":0,"hurt":0.0}
	var fastest := 0.0
	var target = null
	for t in int(seconds*60):
		if target==null or target.health<=0 or t%3600==0:
			target = null
			for s in foes:
				if s.health>0 and (target==null or s.point.distance_to(people[0].fight.motion.point)<target.point.distance_to(people[0].fight.motion.point)):
					target = s
		for i in 3:
			var f = people[i].fight
			var to := Vector2.ZERO
			if target:
				# One runs after it. The others cut it off, left and right, and
				# all three close in once they are round it.
				var goal: Vector2 = target.point
				var from: Vector2 = target.point-target.den
				if i and f.motion.point.distance_to(goal)>6 and from.length()>8:
					goal = target.den+from.rotated((1 if i==1 else -1)*7.0/from.length())
				to = f.motion.point.direction_to(goal)
			w.steer(people[i],people[i].sequence+1,to,to!=Vector2.ZERO)
		var stood: Array = foes.map(func(s): return s.health)
		var cool: Array = people.map(func(g): return g.fight.player.cooldown)
		var at: Array = foes.map(func(s): return s.point)
		w.step()
		for i in 3:
			out.swings += int(people[i].fight.player.cooldown>cool[i])
			out.hurt += people[i].fight.player.vitality-people[i].fight.player.health
		for i in foes.size():
			if foes[i].health<stood[i]:
				out.hits += 1
				out.fell += int(foes[i].health<=0)
			if foes[i].health>0 and stood[i]>0 and t>30:
				fastest = maxf(fastest,at[i].distance_to(foes[i].point)*60)
	check(out.hurt==0,"nobody is ever hurt by one (%.1f)" % out.hurt)
	check(fastest<=motion.max_speed+.05,"none is faster than a runner (%.2f)" % fastest)
	out.taught = people.map(func(g): return g.book.practice-g.get_meta("initial"))
	return out
