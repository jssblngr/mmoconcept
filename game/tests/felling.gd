# Felling and splitting: docs/crafting/felling.md.
#   godot --headless -s tests/felling.gd                 the suite
#   godot --headless -s tests/felling.gd -- falls wood   only these parts
extends SceneTree
const Bench = preload("res://tests/making/bench.gd")
const Felling = preload("res://making/felling.gd")
const Woodcutter = preload("res://tests/making/woodcutter.gd")
const Protocol = preload("res://protocol.gd")
const IDS := ["ash_west","ash_left","ash_right","ash_east"]
const STILL := Vector2.ZERO

# Kept here, because a bench holds only their minds.
var crew := []
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		print("FAIL: ",what)

func cutter(way: String,seeded:=1) -> Woodcutter:
	crew.append(Woodcutter.new(way,seeded))
	return crew[-1]

func idle(_sees): return [STILL,false,false]

# E once, and never again.
func once() -> Callable:
	var done := [false]
	return func(sees):
		var now: bool = not done[0] and sees.words!="" and sees.time>.3
		done[0] = done[0] or now
		return [STILL,false,now]

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	for part in ["stand_in_place","one_press","falls","company","wood","behaves","seen"]:
		if args.is_empty() or part in args:
			await call(part)
	print("Felling failures ",failures)
	quit(failures)

func stand_in_place():
	var b = Bench.new(1)
	b.player("Ann",Vector2(1476,4003),idle)
	b.run(2)
	for id in IDS:
		var w = b.work(id)
		check(b.motion.clear_spot(w.stand,0),id+" can be walked up to")
		var ways := 0
		for i in 48:
			ways += int(w.clear(Vector2.from_angle(TAU*i/48)))
		check(ways>=16,"%s has room to fall (%d of 48 ways)" % [id,ways])

# The whole of it: E, wait, E, wait.
func one_press():
	for delay in [0.0,.15]:
		for i in 4:
			var b = Bench.new(10+i)
			var w = b.work(IDS[i])
			var ann = b.player("Ann",w.stand,once(),delay)
			var took: float = b.run(40,func(): return w.state==Felling.LYING)
			check(w.state==Felling.LYING and took>8 and took<18,"one press of E brings %s down (%.0f s)" % [IDS[i],took])
			check(not b.making.busy("Ann"),"and they are free to go")
			check(ann.fight.player.balance>40,"hardly out of breath (%.0f)" % ann.fight.player.balance)
			b.run(1)
			ann.mind = once()
			took = b.run(20,func(): return w.state==Felling.SPLIT)
			check(w.state==Felling.SPLIT and took<8,"another splits it from where they stood (%.1f s)" % took)
			b.run(.3)
			check(ann.log.filter(func(l): return "billets" in l).size()==1 and ann.fight.player.health==100,"and they hear so once, unhurt (%s)" % [ann.log])

func falls():
	# From every side, away from whoever cut it, unless something is there.
	var straight := 0
	for i in 16:
		var b = Bench.new(30+i)
		var w = b.work(IDS[i%4])
		var out := Vector2.from_angle(i*TAU/16)
		if not b.motion.clear_spot(w.at+out*1.6,0):
			out = -out
		b.player("Ann",w.at+out*1.6,once())
		b.run(30,func(): return w.state==Felling.FALLING)
		if w.state!=Felling.FALLING:
			check(false,"cut from %d degrees it falls" % (i*22))
			continue
		straight += int(absf((-out).angle_to(w.way))<deg_to_rad(50))
		check(w.clear(w.way),"never into another tree or a rock")
		check(out.angle_to(w.way)>deg_to_rad(40) or out.angle_to(w.way)<-deg_to_rad(40),"nor onto whoever cut it (%.0f degrees)" % rad_to_deg(out.angle_to(w.way)))
	check(straight>=11,"mostly straight away from them (%d of 16)" % straight)
	# It hurts nobody, and shuts nobody in.
	var b = Bench.new(2)
	var w = b.work("ash_west")
	b.player("Ann",w.at+Vector2(0,2),once())
	var under = b.player("Under",w.at+Vector2(0,-4),idle)
	b.run(30,func(): return w.state==Felling.FALLING)
	var took: float = b.run(10,func(): return w.state==Felling.LYING)
	check(took>1.2 and took<3.5,"it takes its time (%.1f s)" % took)
	b.run(2)
	check(under.fight.player.health==100 and under.log.any(func(l): return "Timber" in l),"whoever is under it is warned and not hurt")
	check(b.making.solids.coming("ash_west").size()>5,"the log is in the way")
	var from: Vector2 = under.fight.motion.point
	under.mind = func(_s): return [Vector2.RIGHT,true,false]
	b.run(1.5)
	check(under.fight.motion.point.distance_to(from)>2,"nobody is held under it")

func company():
	var alone := 0.0
	for many in [1,2,4]:
		var b = Bench.new(12)
		var w = b.work("ash_east")
		for i in many:
			b.player(["Ann","Bo","Cy","Di"][i],w.at+Vector2(-1.2+i*.8,-2.0),once())
		var took: float = b.run(40,func(): return w.state==Felling.FALLING)
		if many==1:
			alone = took
		else:
			check(took<alone*.8,"%d people are quicker (%.1f s, alone %.1f)" % [many,took,alone])
		check(w.state==Felling.FALLING and w.blows==w.tuning.blows,"and it takes the same blows (%d)" % w.blows)
	# Half cut and left, it waits for the next.
	var c = Bench.new(13)
	var v = c.work("ash_left")
	c.player("Ann",v.stand,once())
	c.run(30,func(): return v.blows>=4)
	c.making.stop("Ann","walked")
	c.run(3)
	check(v.state==Felling.STANDING and v.blows==4,"walk away and it stands, half cut")
	c.player("Bo",v.stand+Vector2(.6,0),once())
	c.run(20,func(): return v.state==Felling.FALLING)
	check(v.state==Felling.FALLING and v.blows==v.tuning.blows,"and somebody else can finish it")

# An evening of it: what the four trees give, and that nobody runs out of them.
func wood():
	for way in ["plain","mashing"]:
		var b = Bench.new(3)
		var c := cutter(way)
		var ann = b.player("Ann",b.work("ash_left").stand,c.act,.08)
		if way=="plain":
			b.run(600)
		else:
			# It never walks, so it is stood by its tree again each time.
			var w = b.work("ash_left")
			for i in 200:
				if w.state==Felling.STANDING and not b.making.busy("Ann"):
					ann.fight.motion.point = w.stand
				b.run(1.5)
		var split: int = ann.log.filter(func(l): return "billets" in l).size()
		print("%-8s %d trees felled and split in ten minutes, E pressed %s times" % [way,split,c.pressed if way=="plain" else "a thousand"])
		if way=="plain":
			check(split>=18,"there is always another tree (%d in ten minutes)" % split)
			check(c.pressed<=split*2+4,"at two presses each (%d)" % c.pressed)
		else:
			check(split>=2,"and mashing E does no harm (%d)" % split)

func behaves():
	# Walking off, leaving, dropping out and hammering E, at every stage.
	for seeded in 6:
		var b = Bench.new(20+seeded)
		var w = b.work(IDS[seeded%4])
		var wild := RandomNumberGenerator.new()
		wild.seed = seeded
		var now := [STILL,false]
		var mind := func(_s):
			if wild.randf()<.05:
				now[0] = [STILL,Vector2.from_angle(wild.randf()*TAU)*wild.randf(),(w.at-_s.point).limit_length()][wild.randi()%3]
				now[1] = wild.randf()<.15
			return [now[0],now[1],wild.randf()<.4]
		var ann = b.player("Ann",w.stand,mind,.15)
		b.player("Bo",w.stand+Vector2(1,0),mind)
		for i in 60:
			b.run(2)
			if wild.randf()<.15:
				b.making.stop("Ann",["left","gone","threatened","fell"][wild.randi()%4])
			check(w.way.is_finite() and is_finite(w.along) and is_finite(w.angle) and ann.fight.motion.point.is_finite(),"everything stays a number")
		check(ann.most<700,"messages stay small (%d bytes)" % ann.most)
	# It grows back, watched or not.
	var c = Bench.new(9)
	var v = c.work("ash_east")
	var eve = c.player("Eve",v.stand,once())
	c.run(30,func(): return v.state==Felling.LYING)
	c.run(v.tuning.lies+1)
	check(v.state==Felling.GROWING,"a log left lying is carted off")
	c.run(v.tuning.regrow-v.tuning.lies)
	check(v.state==Felling.STANDING and v.cut_through==0,"and the tree grows back")
	v.way = Vector2.RIGHT
	v.set_state(Felling.LYING)
	v.since = 0
	v.wake(v.tuning.lies+1)
	check(v.state==Felling.GROWING,"with nobody looking too")
	v.wake(v.tuning.regrow)
	check(v.state==Felling.STANDING,"all the way")
	# Somebody standing in the trunk when it does can walk out.
	eve.fight.motion.point = v.at+Vector2(.1,0)
	eve.mind = func(_s): return [Vector2.RIGHT,true,false]
	c.run(2)
	check(eve.fight.motion.point.distance_to(v.at)>2,"and shuts nobody in")

# The view, fed what a client is told, through everything a tree can do.
func seen():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.visit("ash_left")
	for i in 40:
		scene._physics_process(1.0/60)
	check(scene.stage.offered() and "Chop" in scene.stage.words,"E offers the tree in play (%s)" % scene.stage.words)
	var zoom: float = scene.zoom
	var states := {}
	var b = Bench.new(4)
	var w = b.work("ash_left")
	var c := cutter("plain")
	c.going = "ash_left"
	var p = b.player("",w.stand,c.act)
	scene.stage.clear()
	b.run(130,func():
		if b.tick%6==0:
			scene.stage.receive(Protocol.decode_work(b.making.message(""),b.spots))
		scene.motion.point = p.fight.motion.point
		scene.stage.advance(1.0/60)
		states[w.state] = true
		return w.state==Felling.STANDING and states.size()==5)
	check(states.size()==5,"the view has been through every state (%s)" % [states.keys()])
	check(scene.zoom==zoom,"and the camera stayed where they had it")
	scene.queue_free()
	await process_frame
	await process_frame
