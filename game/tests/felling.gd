# Felling and splitting: docs/crafting/felling.md.
#   godot --headless -s tests/felling.gd                          the suite
#   godot --headless -s tests/felling.gd -- 32 careful:0 blind:0  only the table, so many trees each
#   godot --headless -s tests/felling.gd -- falls hangs           only these parts
# Plans: careful, middling, pair, careless, hammering, one spot, one side, blind. The number is milliseconds there and back.
extends SceneTree
const Bench = preload("res://tests/making/bench.gd")
const Felling = preload("res://making/felling.gd")
const Fellers = preload("res://tests/making/fellers.gd")
const Hands = preload("res://making/hands.gd")
const Protocol = preload("res://protocol.gd")
const IDS := ["ash_west","ash_left","ash_right","ash_east"]

# Kept here, because a bench holds only their minds.
var crew := []
func feller(plan: String,id: String,want:=Vector2.ZERO) -> Fellers:
	crew.append(Fellers.new(plan,id,want))
	return crew[-1]

func round_(plan: String,seeded: int,ms: float,options:={}) -> Dictionary:
	var b = Bench.new(seeded)
	b.hour = fposmod(seeded*5.3,24)
	var id: String = IDS[seeded%4]
	var w = b.work(id)
	var people := []
	for i in (2 if plan=="pair" else 1):
		var f := feller(plan,id)
		f.side = 1.0 if i==0 else -1.0
		f.follow = seeded%2==0 or plan=="middling"
		f.rng.seed = seeded*31+i
		f.fell_only = options.get("fell",false)
		people.append([f,b.player(["Ann","Bo"][i],w.stand+Vector2(i*.8,0),f.mind,ms/1000.0)])
	var out := {"hung":false,"off":180.0,"time":0.0,"blows":0,"health":100.0,"whole":-1,"bed":false,"billets":0,"feel":0,"split":0.0}
	var limit: float = options.get("limit",150.0)
	out.time = b.run(limit,func():
		out.hung = out.hung or w.state==Felling.HUNG
		return w.state==Felling.LYING)
	out.blows = w.blows
	out.done = w.state==Felling.LYING
	if out.done:
		out.off = absf(rad_to_deg(w.way.angle_to(people[0][0].want)))
		out.whole = w.whole
		out.bed = w.bedded
		b.run(1)
		out.health = people[0][1].fight.player.health
		if not options.get("fell",false):
			out.split = b.run(50,func(): return w.state==Felling.SPLIT)
			out.billets = w.billets
			out.feel = w.feel
	out.log = people[0][1].log
	out.most = people[0][1].most
	return out

# WELL is a sound log within fifteen degrees of where it was meant to lie.
func table(plans: Array,n: int) -> Dictionary:
	var all := {}
	for plan in plans:
		var part: PackedStringArray = plan.split(":")
		var t := {"done":0,"time":0.0,"off":0.0,"hung":0,"sound":0,"bed":0,"billets":0,"blows":0,"hurt":0,"halved":0,"some":0,"torn":0,"times":[],"offs":[],"split":0.0,"most":0,"well":0,"all":0.0}
		var feels := [0,0,0]
		for i in n:
			var r := round_(part[0],i+1,float(part[1]) if part.size()>1 else 0.0)
			t.most = maxi(t.most,r.most)
			if not r.done:
				t.all += 150
				continue
			t.well += int(r.whole==2 and r.off<=15); t.all += r.time+r.split
			t.done += 1; t.time += r.time; t.off += r.off; t.hung += int(r.hung); t.sound += int(r.whole==2); t.bed += int(r.bed); t.billets += r.billets; t.halved += int(r.billets==2); t.some += int(r.billets>0); t.torn += int(r.whole==0); t.times.append(r.time); t.offs.append(r.off); t.blows += r.blows; t.hurt += int(r.health<100); t.split += r.split
			if r.billets: feels[r.feel] += 1
		var d := maxf(t.done,1)
		print("%-14s WELL %d  per 10 min %.1f  billets/10 %.1f | done %d/%d  %.0fs  %.1f blows  off %.0f°  hung %d  sound %d  bed %d  both true %d  feel %s split %.0fs hurt %d  bytes %d" % [plan,t.well,t.well/t.all*600,t.billets/t.all*600,t.done,n,t.time/d,t.blows/d,t.off/d,t.hung,t.sound,t.bed,t.halved,feels,t.split/d,t.hurt,t.most])
		t.times.sort()
		t.offs.sort()
		if t.times:
			print("               torn %d  at least one billet %d  seconds: middle %.0f, slowest %.0f  degrees: middle %.0f, worst %.0f" % [t.torn,t.some,t.times[t.times.size()/2],t.times[-1],t.offs[t.offs.size()/2],t.offs[-1]])
		all[plan] = t
	return all

var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		print("FAIL: ",what)

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	if args.size()>1 and args[0].is_valid_int():
		table(args.slice(1),int(args[0]))
		quit()
		return
	# All of them, or those named.
	for part in ["stand_in_place","falls","hangs","comes_down_on_things","behaves","company","bench","middling","seen"]:
		if args.is_empty() or part in args:
			await call(part)
	print("Felling failures ",failures)
	quit(failures)

const STILL := Vector2.ZERO
func idle(_sees): return [STILL,false,false]

# A tree cut as somebody would have: front, back, and nothing left to chance.
func cut_for(w,way: float,front:=.62,back:=.42):
	w.lean = Vector2.ZERO
	w.hollow = -1
	w.cut(way,front)
	if back:
		w.cut(way+PI,back)

func fell(b,w,way: float,front:=.70,back:=.42) -> float:
	cut_for(w,way,front,back)
	b.run(1.0,func(): return w.state==Felling.FALLING)
	check(w.state==Felling.FALLING,"cut through, it falls (load %.2f)" % w.load_)
	return b.run(20,func(): return w.state!=Felling.FALLING)

func stand_in_place():
	var b = Bench.new(1)
	for id in IDS:
		var w = b.work(id)
		check(b.motion.clear_spot(w.at,0) and b.motion.clear_spot(w.stand,0),id+" stands on open ground")
		var ways := 0
		for i in 48:
			var way := Vector2.from_angle(TAU*i/48)
			var clear: bool = w.in_the_way(way)==""
			for k in 18:
				clear = clear and b.motion.clear_spot(w.at+way*(1.0+k*.5),0)
			ways += int(clear)
		check(ways>=20,"%s has several good answers (%d of 48 ways are open)" % [id,ways])
		var bed: Vector2 = Vector2(w.tuning.bed[0],w.tuning.bed[1])-w.at
		check(w.in_the_way(bed.normalized())=="" and bed.length()<6.4,id+" can reach its bed")

func falls():
	var b = Bench.new(2)
	var w = b.work("ash_west")
	var under = b.player("Under",w.at+Vector2(0,-4),idle)
	var weak = b.player("Weak",w.at+Vector2(.3,-3),idle)
	weak.fight.player.health = 8
	var beside = b.player("Beside",w.at+Vector2(3,-4),idle)
	# Somebody who only starts to run when it is already going.
	var runner = b.player("Runner",w.at+Vector2(.2,-7),func(_s): return [Vector2.LEFT,w.state==Felling.FALLING and w.clock>1.5,false])
	b.run(1)
	var took := fell(b,w,-PI*.5)
	check(took>2.8 and took<5.5,"it takes its time (%.1f s)" % took)
	b.run(.2)
	check(under.fight.player.health<80 and under.fight.player.health>=10,"it hurts whoever is under it, and doesn't kill (%d)" % under.fight.player.health)
	check(weak.fight.player.health<=0,"somebody nearly done for can fall to it")
	check(beside.fight.player.health==100,"three metres to the side is safe")
	check(runner.fight.player.health==100,"a second and a half late is soon enough to run")
	check(under.log.any(func(l): return "Timber" in l),"those near are warned in words")
	check(w.whole==2,"cut front and back, it is sound")
	# It blocks the way, and lets out whoever it came down on.
	b.run(2)
	check(b.making.solids.coming("ash_west").size()>5,"the log is in the way")
	var from: Vector2 = under.fight.motion.point
	under.mind = func(_s): return [Vector2.RIGHT,true,false]
	b.run(1.5)
	check(under.fight.motion.point.distance_to(from)>2,"nobody is held under it")
	# Nothing cut behind it: it tears.
	var c = Bench.new(3)
	var v = c.work("ash_east")
	c.player("Ann",v.at+Vector2(8,0),idle)
	c.run(.5)
	fell(c,v,-PI*.5,1.04,0)
	check(v.whole==0,"cut from one side only, it tears")

func hangs():
	var times := {}
	for many in [1,2]:
		var b = Bench.new(4)
		var w = b.work("ash_left")
		var to: Vector2 = b.work("ash_right").at-w.at
		var people := []
		for i in many:
			var f := feller("careful","ash_left",to.normalized())
			f.fell_only = true
			people.append(b.player(["Ann","Bo"][i],w.at+Vector2(-1.8,1.4-2.8*i),f.mind,.15))
		b.run(.3)
		fell(b,w,to.angle())
		check(w.state==Felling.HUNG,"it hangs in the next tree")
		times[many] = b.run(100,func(): return w.state!=Felling.HUNG)
		check(w.state==Felling.FALLING and times[many]<60,"and is worked free (%.0f s)" % times[many])
		b.run(10,func(): return w.state!=Felling.FALLING)
		check(w.state==Felling.LYING,"and comes down beside it")
	print("Hung up: alone %.1f s, two %.1f s" % [times[1],times[2]])
	check(times[2]<times[1]*.75,"easier with two")
	# Only leaning on it does nothing.
	var c = Bench.new(4)
	var v = c.work("ash_left")
	var way: Vector2 = c.work("ash_right").at-v.at
	var f := feller("hammering","ash_left",way.normalized())
	f.fell_only = true
	c.player("Ann",v.at+Vector2(-1.8,1.4),f.mind)
	c.run(.3)
	fell(c,v,way.angle())
	c.run(30)
	check(v.state==Felling.HUNG,"leaning flat out doesn't free it")
	# Felling the tree that holds it does.
	fell(c,c.work("ash_right"),-PI*.5)
	c.run(8)
	check(v.state==Felling.LYING,"without its neighbour it comes down")
	# A half cut neighbour goes over with it.
	var d = Bench.new(5)
	var first = d.work("ash_left")
	var next = d.work("ash_right")
	d.player("Ann",first.at+Vector2(-3,3),idle)
	d.run(.3)
	var on: Vector2 = next.at-first.at
	cut_for(next,on.angle(),.6,.15)
	fell(d,first,on.angle())
	d.run(12)
	check(first.state==Felling.LYING and next.state in [Felling.LYING,Felling.HUNG],"one tree can bring down another (%d, %d)" % [first.state,next.state])

func comes_down_on_things():
	var b = Bench.new(6)
	b.player("Ann",Vector2(1476,4003),idle)
	b.run(.3)
	var w = b.work("ash_left")
	var rock: Array = w.tuning.rocks[0]
	fell(b,w,(Vector2(rock[0],rock[1])-w.at).angle())
	check(w.whole==1,"across a rock it cracks")
	var c = Bench.new(7)
	c.player("Ann",Vector2(1476,4003),idle)
	c.run(.3)
	var a = c.work("ash_west")
	var bed: Vector2 = Vector2(a.tuning.bed[0],a.tuning.bed[1])
	fell(c,a,(bed-a.at).angle())
	check(a.bedded and a.whole==2,"on the brushwood it lies soft")
	var z = c.work("ash_left")
	fell(c,z,(bed-z.at).angle())
	check(z.whole==1,"across another log it cracks")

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
			if wild.randf()<.1:
				w.cut(wild.randf()*TAU,wild.randf_range(.4,1))
			check(w.tilt.is_finite() and w.pull.is_finite() and is_finite(w.off) and is_finite(w.angle) and ann.fight.motion.point.is_finite(),"everything stays a number")
		check(ann.most<700,"messages stay small (%d bytes)" % ann.most)
	# It grows back, watched or not.
	var c = Bench.new(9)
	var v = c.work("ash_east")
	var eve = c.player("Eve",v.at+Vector2(8,0),idle)
	c.run(.3)
	fell(c,v,-PI*.5)
	v.since = v.tuning.regrow-1.5
	v.set_state(Felling.GROWING)
	c.run(2)
	check(v.state==Felling.STANDING and v.blows>=0 and v.deepest(0,12)==0,"it grows back")
	fell(c,v,-PI*.5)
	v.wake(300)
	check(v.state==Felling.GROWING,"a log left lying is carted off")
	v.wake(400)
	check(v.state==Felling.STANDING,"and grows with nobody looking")
	# Somebody standing in the trunk when it does can walk out.
	eve.fight.motion.point = v.at+Vector2(.1,0)
	eve.mind = func(_s): return [Vector2.RIGHT,true,false]
	c.run(2)
	check(eve.fight.motion.point.distance_to(v.at)>2,"and shuts nobody in")

	# Up to the log and E, still walking: once is enough.
	var g = Bench.new(10)
	var x = g.work("ash_east")
	var pressed := [0.0]
	var gus = g.player("Gus",x.stand,func(sees):
		if x.state==Felling.STANDING:
			return [STILL,false,not sees.get("at_it",false) and fmod(sees.time,.5)<.02]
		var to: Vector2 = x.log_from().lerp(x.log_to(),.4)-sees.point
		if x.state==Felling.LYING and to.length()<1.6 and pressed[0]==0:
			pressed[0] = sees.time
			return [to.normalized(),true,true]
		return [to.normalized()*.8,pressed[0]==0 or sees.time<pressed[0]+.3,false])
	g.run(2)
	fell(g,x,0.0)
	g.run(12,func(): return x.along>.1)
	check(x.along>.1 and gus.log.filter(func(l): return "thinner side" in l).size()==1,"walking up and pressing E once opens the log (%s)" % [gus.log])
	for line in FileAccess.get_file_as_string("res://making/felling.gd").split('"'):
		check(line.length()<90 or "\n" in line,"short enough for the message box: "+line)

func company():
	# Two on one notch strike by turns, and meet the chip oftener than one can.
	var b = Bench.new(12)
	var w = b.work("ash_east")
	var together := 0
	for i in 2:
		var f := feller("pair","ash_east")
		f.side = 1.0-2.0*i
		f.fell_only = true
		b.player(["Ann","Bo"][i],w.stand+Vector2(i*.8,0),f.mind,.1)
	var seen_ := [0,0]
	b.run(60,func():
		if w.blows!=seen_[0]:
			seen_[0] = w.blows
			seen_[1] += int(w.blow_kind==Felling.TOGETHER)
		return w.state!=Felling.STANDING)
	together = seen_[1]
	check(together>=3,"two people fall into time (%d blows of %d)" % [together,w.blows])
	# A shoulder on the far side holds the cut open.
	check(w.shouldered(0)==0,"no shoulder, no help")

func bench():
	var t := table(["careful:0","careful:150","careless:0","hammering:0","blind:0"],24)
	var rate := func(p): return t[p].well/t[p].all
	check(rate.call("careful:0")>=1.5*maxf(rate.call("careless:0"),rate.call("hammering:0")),"careful hands lay a tree where they mean to")
	check(rate.call("careful:0")>=1.5*rate.call("blind:0"),"and better than those who never look")
	check(rate.call("careful:150")>=.9*rate.call("careful:0"),"a slow connection costs little")
	check(t["careful:0"].halved>=1.5*maxi(t["careless:0"].halved,t["hammering:0"].halved),"careful hands split true")
	check(t["careful:150"].halved>=.9*t["careful:0"].halved,"on a slow connection too")
	check(t["hammering:0"].done>0,"standing still and swinging works, badly")

func middling():
	# The right idea with slow hands is worth something too.
	var m: Dictionary = table(["middling:0"],24)["middling:0"]
	check(m.done==24 and m.times[12]<=70,"middling hands fell a tree in about a minute (%.0f s)" % m.times[12])
	check(m.offs[12]<=20,"roughly where they meant to (%.0f degrees)" % m.offs[12])
	check(m.hurt==0 and m.torn<=2,"and who reads the warnings gets clear of it")
	check(m.some>=16,"and mostly get a billet out of it (%d of 24)" % m.some)
	check(m.halved<=18,"though careful hands split better (%d of 24 in two)" % m.halved)

# The view, fed what a client is told, through everything a tree can do.
func seen():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.visit("ash_left")
	for i in 40:
		scene._physics_process(1.0/60)
	check(scene.stage.offered() and "Fell" in scene.stage.words,"E offers the tree in play (%s)" % scene.stage.words)
	var states := {}
	for plan in ["careful","one side"]:
		var b = Bench.new(4)
		var w = b.work("ash_left")
		var f := feller(plan,"ash_left")
		var p = b.player("",w.stand,f.mind)
		scene.stage.clear()
		var hung := [false,false]
		b.run(75,func():
			if w.state==Felling.STANDING and plan=="one side" and not hung[0] and b.tick>30:
				hung[0] = true
				w.deep.fill(0)
				cut_for(w,(b.work("ash_right").at-w.at).angle(),.7,.42)
			if b.tick%6==0:
				scene.stage.receive(Protocol.decode_work(b.making.message(""),b.spots))
			scene.motion.point = p.fight.motion.point
			scene.stage.advance(1.0/60)
			states[w.state] = true
			if w.state==Felling.SPLIT and w.clock>1:
				w.since = w.tuning.regrow-3
				w.set_state(Felling.GROWING)
				hung[1] = true
			return w.state==Felling.STANDING and hung[1])
	check(states.size()==6,"the view has been through every state (%s)" % [states.keys()])
	scene.queue_free()
	await process_frame
	await process_frame
