# Being dragged (dragged.gd) in shared play: a real server and two real clients
# (tools/dragged.sh). Mara lies alone among the stones at night and gets up as a light.
# Thorn, far off, is told nothing. Then Thorn comes with a torch to where she fell, and
# has nothing to go by but the furrow their own client is told of.
extends "res://tests/shun_peers.gd"

const Dragged = preload("res://dragged.gd")

func words() -> Dictionary:
	var out := {}
	for line in coast.fight.events:
		out[line] = true
	return out

func mara():
	await until(func(): return seen("night") and coast.fight.player.health<=0,"fallen at the stones")
	var from: Vector2 = coast.motion.point
	for i in 60*3:
		await play()
	net.send("wisp","","on")
	await until(func(): return coast.drift.out(),"up as a light")
	var beasts := 0
	var last: Vector2 = coast.drift.light.home
	var most := 0.0
	var heard := {}
	for i in 60*55:
		await play()
		if not coast.drift.out():
			break
		beasts += coast.in_sight().size()
		most = maxf(most,last.distance_to(coast.drift.light.home))
		last = coast.drift.light.home
		heard.merge(words())
	check(last.distance_to(from)>15,"the thread follows the body (%.0f m)" % last.distance_to(from))
	check(most<1.0,"without a jump (%.2f m)" % most)
	check(beasts==0,"and in the mist nothing is there that could be pulling")
	check(heard.has(Dragged.HELD),"they are told that something has them")
	mark("far")
	await until(func(): return seen("found"),"found",60*90)

func thorn():
	await until(func(): return seen("night") and coast.motion.point.distance_to(den())>60,"far off")
	var told_ := 0
	while not seen("far"):
		await play()
		told_ += told().size()+coast.furrowed.size()
	check(told_==0,"from afar nothing is told, not even the furrow")
	await until(func(): return coast.book.holding("torch")!="" and coast.motion.point.distance_to(den())<30,"where she fell")
	await until(func(): return coast.furrowed.size()>0,"a furrow in the needles")
	var began: Vector2 = coast.motion.point
	var lies := func():
		return net.others.Mara.point if net.others.has("Mara") else Vector2.INF
	# Along it, toward its younger end.
	await until(func(): return lies.call().distance_to(coast.motion.point)<2.2,"and it leads to her",60*80,func():
		if lies.call().distance_to(coast.motion.point)<7:
			return toward(lies.call())
		var goal := Vector2.INF
		var young := 2.0
		for piece in coast.furrowed:
			for q in piece:
				if q.z<young:
					young = q.z
					goal = Vector2(q.x,q.y)
		return toward(goal) if goal!=Vector2.INF else Vector2.ZERO)
	check(coast.motion.point.distance_to(began)>12,"%.0f m further on" % coast.motion.point.distance_to(began))
	mark("found")

func serve():
	var world = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"both are in",3600)
	var at := den()
	world.clock.running = false
	world.clock.hour = 23.0
	world.clock.moon = 0.0
	for who in ["Mara","Thorn"]:
		var m = world.people[who].fight.motion
		m.ensure_at(at)
		m.storey = 0
		m.point = m.resume(at+(Vector2(3,-7) if who=="Mara" else Vector2(-20,-75)))
	var her = world.people.Mara
	var from: Vector2 = her.fight.motion.point
	her.fight.player.health = 0
	var him = world.people.Thorn
	him.fight.player.vitality = 1e5
	him.fight.player.health = 1e5
	mark("night")
	await until(func(): return seen("far"),"she is far off",60*100)
	check(her.fight.hold and her.fight.motion.clear_spot(her.fight.motion.point,0),"on clear ground (%.0f m)" % her.fight.motion.point.distance_to(from))
	if not him.book.bag.has("torch"):
		him.book.add("torch")
	him.book.hold("torch","Left")
	him.changed = true
	him.fight.motion.point = him.fight.motion.resume(from+Vector2(0,-2))
	await until(func(): return seen("found"),"found",60*100)
	check(her.fight.hold.by==null,"and whatever had her has let go")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both are done",4800)
	quit()
