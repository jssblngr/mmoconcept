# What lives among the stones (shun.gd) in shared play: a real server and two real
# clients (tools/shun.sh), at night at one of their dens. Mara holds a torch, Thorn
# stands thirty metres off without one. Each goes only by what their own client is
# told: nobody hears of one they couldn't see, and nobody has a name for it.
extends "res://tests/ember_peers.gd"

const Shun = preload("res://shun.gd")
const Pose = preload("res://pose.gd")

func den() -> Vector2:
	for d in coast.motion.map.dens:
		if d.creature=="grafted":
			return d.at
	return Vector2.INF

func told() -> Array:
	return coast.fight.roster.list.filter(func(s): return not s.hidden and s.definition.id=="grafted" and s.health>0)

# Watch for so many seconds: [how many times one was told of, how far the farthest was
# from any light and from us, whether one was up and about, which events came].
func watch(seconds: float,fire: Callable) -> Dictionary:
	var out := {"seen":0,"far":0.0,"up":false,"words":{},"fell":false}
	for i in int(seconds*60):
		await play()
		var flame: Vector2 = fire.call()
		for s in told():
			out.seen += 1
			var d: float = s.point.distance_to(coast.motion.point)
			if flame!=Vector2.INF:
				d = minf(d-Shun.DARK_SIGHT,s.point.distance_to(flame)-Shun.PALE)
			else:
				d -= Shun.DARK_SIGHT
			out.far = maxf(out.far,d)
			if s.pose!=Pose.HIDE:
				out.up = true
		for line in coast.fight.events:
			out.words[line] = true
		if coast.fight.player.health<=0:
			out.fell = true
	return out

func flame() -> Vector2:
	if coast.book.holding("torch")!="":
		return coast.motion.point
	return net.others.Mara.point if net.others.has("Mara") else Vector2.INF

func mara():
	await until(func(): return seen("night") and coast.motion.point.distance_to(den())<30,"at the stones")
	await until(func(): return coast.book.holding("torch")!="","with a torch")
	var got: Dictionary = await watch(40,flame)
	check(got.seen>0,"something is told of (%d)" % got.seen)
	check(got.up,"and it is up and about")
	# A step or so, for what has moved since it was told.
	check(got.far<1.5,"never one beyond the light and the dark round her (%.1f m)" % got.far)
	check(got.words.has(Shun.PATTER) or got.words.has(Shun.RUSTLE),"it was heard first")
	check(not got.words.keys().any(func(l): return "rafted" in l or "The something" in l),"and has no name")
	mark("out")
	await until(func(): return seen("dark") and coast.book.holding("torch")=="","the torch is out")
	got = await watch(25,func(): return Vector2.INF)
	check(got.words.keys().any(func(l): return "Something strikes you" in l or "You fall" in l or "evade" in l),"and they come")

func thorn():
	await until(func(): return seen("night") and coast.motion.point.distance_to(den())>45,"further off")
	var got: Dictionary = await watch(35,flame)
	check(got.far<1.5,"told of none he couldn't see (%.1f m)" % got.far)

func serve():
	var world = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"both are in",3600)
	var at := den()
	world.clock.running = false
	world.clock.hour = 23.0
	world.clock.moon = 0.0
	for who in ["Mara","Thorn"]:
		var g = world.people[who]
		var m = g.fight.motion
		m.ensure_at(at)
		m.storey = 0
		m.point = m.resume(at+(Vector2(0,-25) if who=="Mara" else Vector2(0,-55)))
		g.fight.player.vitality = 400
		g.fight.player.health = 400
	var her = world.people.Mara
	if not her.book.bag.has("torch"):
		her.book.add("torch")
	her.book.hold("torch","Left")
	her.changed = true
	mark("night")
	await until(func(): return seen("out"),"Mara has watched",4800)
	her.book.hold("torch","")
	her.changed = true
	mark("dark")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both are done",4800)
	quit()
