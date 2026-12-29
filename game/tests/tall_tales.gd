# What the loggers tell of (tall_tales.gd): each creature by itself, then what it is
# like to meet, with bots in the real fight. SPOILERS.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tall_tales.gd
# After "--", names of parts run only those.
extends SceneTree

const Duel = preload("res://tests/duel.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Training = preload("res://training.gd")
const Tales = preload("res://tall_tales.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Balance = preload("res://tests/balance.gd")
const DT := 1.0/60
var failures := 0
var dens := []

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
	dens = Motion.new().map.dens
	var only := OS.get_cmdline_user_args()
	for part in [slantback,trick,moth,torch,sorry,bailiff,company]:
		if only and part.get_method() not in only:
			continue
		var began := Time.get_ticks_msec()
		part.call()
		if dens:
			Motion.new().map.dens = dens         # one map for everybody
		print("%-10s %6d ms  %d failures so far" % [part.get_method(),Time.get_ticks_msec()-began,failures])
	print("Tall tales failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ helpers

# A round hill with nothing on it, its top at the middle.
class Hill extends Duel.Arena:
	var steep := .3
	func slope_at(p: Vector2) -> Vector2:
		return -p.normalized()*steep

func hill(at: Vector2) -> Hill:
	var m := Hill.new()
	m.point = at
	m.storey = 0
	return m

func alone(id: String,m: Motion,at: Vector2) -> Array:
	var e := Encounter.new(m,false)
	var form: Dictionary = Encounter.FORMS[id]
	var s := Encounter.Creature.new(form,Vector2.ZERO)
	s.health = form.health
	s.felt = s.health
	s.id = 77
	e.add(s)
	s.mates = PackedInt32Array([0])
	s.point = at
	return [e,s]

# Somebody of so many ranks, all of them for fighting.
func grown(e: Encounter,ranks: int,seed: int,role:="Fighter"):
	Training.apply(e.player,role,Duel.experience(Balance.spread(role,"even",ranks)))
	e.player.health = e.player.vitality
	e.player.balance = e.player.capacity
	e.rng.seed = seed*7919+17

func said(e: Encounter,part: String) -> bool:
	return e.events.any(func(l): return part in l)

# ------------------------------------------------------------ the slantback

func slantback():
	var m := hill(Vector2(200,0))
	var got := alone("slantback",m,Vector2(16,0))
	var e: Encounter = got[0]
	var s = got[1]
	# Round and round, and always one way.
	var turned := 0.0
	var before: float = s.point.angle()
	var back := 0
	for i in 60*90:
		e.advance_creature(s,DT)
		var step := angle_difference(before,s.point.angle())
		turned += step
		back += int(step<-1e-6)
		before = s.point.angle()
	check(turned>TAU and back==0,"it goes round its hill, always one way (%.1f times, %d steps back)" % [turned/TAU,back])
	check(absf(s.point.length()-16)<2.5,"on its own path (%.1f)" % s.point.length())
	# In front of it: warned, then charged.
	m.point = s.point+Tales.way(e,s)*10
	var moods := {}
	for i in 60*8:
		e.advance_creature(s,DT)
		moods[s.mood] = true
		if s.mood==Tales.STAND: break
	check(moods.has(Tales.WARN) and moods.has(Tales.CHARGE) and not moods.has(Tales.DOWN),"ahead of it, it warns and charges (%s)" % [moods.keys()])
	# Behind it and a little way off: all the way round.
	got = alone("slantback",m,Vector2(16,0))
	e = got[0]
	s = got[1]
	m.point = s.point-Tales.way(e,s)*9
	s.health -= 1
	moods = {}
	var least := 0.0
	before = s.point.angle()
	turned = 0
	for i in 60*14:
		m.point = Vector2(16,0)+Vector2(0,-9)
		e.advance_creature(s,DT)
		moods[s.mood] = true
		turned += angle_difference(before,s.point.angle())
		before = s.point.angle()
		if s.mood==Tales.CHARGE: break
	check(moods.has(Tales.HURRY) and moods.has(Tales.CHARGE) and not moods.has(Tales.DOWN) and turned>3.0,"behind it, it comes the long way round (%.1f, %s)" % [turned,moods.keys()])
	# Below it and near: it tries.
	for leaves in [false,true]:
		got = alone("slantback",m,Vector2(16,0))
		e = got[0]
		s = got[1]
		m.point = s.point+Vector2(3,0)
		s.health -= 1
		var order := []
		for i in 60*4:
			if leaves and s.mood==Tales.TOTTER:
				m.point = s.point+Vector2(9,-2)
			e.advance_creature(s,DT)
			if s.mood not in order:
				order.append(s.mood)
			if s.mood==Tales.DOWN and s.since>.1:
				check(s.pose==Pose.REST and not s.alert and Tales.open(s)>1,"there it lies, and bites nobody")
		if leaves:
			check(Tales.TOTTER in order and Tales.DOWN not in order,"whoever goes away spoils it (%s)" % [order])
		else:
			check(order.find(Tales.TOTTER)>=0 and order.find(Tales.TOTTER)<order.find(Tales.DOWN),"from below it totters, and over it goes (%s)" % [order])
			var long := 0
			while s.mood==Tales.DOWN and long<1000:
				e.advance_creature(s,DT)
				long += 1
			check(s.mood!=Tales.TOTTER and s.tale.wise>s.clock,"and is wiser when it is up again")
	# Walking by below it at a distance is nobody's business.
	got = alone("slantback",m,Vector2(16,0))
	s = got[1]
	for i in 60*6:
		m.point = s.point+Tales.downhill(got[0],s)*11
		got[0].advance_creature(s,DT)
	check(s.mood==Tales.ROUND and not s.alert,"it minds nobody it can't see")

# Bots. "plain" walks at it and hits. "nerve" stands ahead, steps downhill out of the
# charge, runs in below it and hits only what lies there. "two" has one of each side.
func bout(id: String,ranks: int,how: String,seed: int,limit:=240.0) -> Dictionary:
	var m := hill(Vector2(14,14))
	var got := alone(id,m,Vector2(16,0))
	var e: Encounter = got[0]
	var s = got[1]
	grown(e,ranks,seed)
	var second = null
	if how=="two":
		second = Encounter.new(hill(Vector2(24,4)),false)
		second.roster = e.roster
		second.actors = e.actors
		grown(second,ranks,seed+500)
	var falls := 0
	var was: int = s.mood
	var t := 0.0
	var hurt := 0.0
	while t<limit and s.health>0:
		e.roster.clock += DT
		var people := [e] if not second else [e,second]
		var minds = e
		if second:
			minds = second if s.quarry=="b" else e
			if not s.alert:
				# As the server chooses: the nearest it heeds (world.gd advance).
				var near := INF
				for f: Encounter in people:
					var d: float = f.motion.point.distance_to(s.point)
					if d<near and f.player.health>0 and Tales.heeds(s,f.motion.point,5.0):
						near = d
						minds = f
			s.quarry = "b" if minds==second else "a"
		minds.advance_creature(s,DT)
		falls += int(s.mood==Tales.DOWN and was!=Tales.DOWN)
		was = s.mood
		for k in people.size():
			var f: Encounter = people[k]
			var who: String = "" if not second else ["a","b"][k]
			if f.player.health<=0:
				continue
			var goal := order(f,s,how,k,minds==f)
			var there: Vector2 = goal-f.motion.point
			var heading := there.normalized() if there.length()>.35 else Vector2.ZERO
			if s.mood==Tales.DOWN or how=="plain":
				heading = f.motion.point.direction_to(s.point)
			var hp: float = f.player.health
			var intent := f.prepare(heading,true,DT)
			f.contact(intent,DT,false,[s])
			f.strike(who)
			f.retaliate(who,0,[s])
			hurt += maxf(0,hp-f.player.health)
		if people.all(func(f): return f.player.health<=0):
			break
		t += DT
	return {"won":s.health<=0,"seconds":t,"falls":falls,"hurt":hurt/(2 if second else 1),"left":s.health}

const REACTS := .3           # seconds until anybody has seen that it comes
func order(f: Encounter,s,how: String,k: int,mine: bool) -> Vector2:
	var here: Vector2 = f.motion.point
	var out: Vector2 = Tales.downhill(f,s)
	var on: Vector2 = Tales.way(f,s)
	if s.mood==Tales.DOWN:
		return s.point
	if how=="two" and k==1 and s.tale.get("wise",0.0)<=s.clock and not mine:
		return s.point           # and has a go at it from below
	if how=="two" and k==0:
		# In front of it, a few steps off, and out of the way of the charge.
		if s.mood==Tales.CHARGE and mine and s.since>REACTS:
			return here-out*4
		return s.point+on*8
	if s.mood==Tales.CHARGE and mine:
		return here+out*5 if s.since>REACTS else here
	var wise: bool = s.tale.get("wise",0.0)>s.clock
	if wise and mine:
		return s.point+on*9+out*2
	# Below it, and a little behind.
	return s.point+out*3.2-on*.6

func trick():
	var got := {}
	print("              won   seconds  falls  hurt  (of 8)")
	for row in [["slantback",300,"plain"],["slantback",300,"nerve"],["slantback",300,"two"],["old_slantback",300,"nerve"],["old_slantback",500,"nerve"],["slantback",150,"nerve"],["slantback",150,"two"],["slantback",700,"plain"]]:
		var sum := {"won":0,"seconds":0.0,"falls":0.0,"hurt":0.0}
		for i in 8:
			var r := bout(row[0],row[1],row[2],i+1)
			for key in sum:
				sum[key] += (int(r[key]) if r[key] is bool else r[key])/(1.0 if key=="won" else 8.0)
		got[" ".join(PackedStringArray([row[0],str(row[1]),row[2]]))] = sum
		print("  %-26s %2d   %5.0f   %4.1f  %4.0f" % [" ".join(PackedStringArray([row[0],str(row[1]),row[2]])),sum.won,sum.seconds,sum.falls,sum.hurt])
	check(got["slantback 300 plain"].won<=1,"plain hitting is a bad idea at 300 ranks")
	check(got["slantback 300 nerve"].won>=6,"one with nerve does it")
	check(got["slantback 300 two"].won>=7 and got["slantback 300 two"].seconds<got["slantback 300 nerve"].seconds,"and two do it easily")

# ------------------------------------------------------------ the candle moth

const Torch = preload("res://torch.gd")
const World = preload("res://world.gd")

# One light and whoever holds it, as world.gd look_about tells it.
func light(e: Encounter,p: Vector2,gives: float,facing:=Vector2.UP):
	e.roster.sight.look(e.roster.hour,0.0,e.roster.clock,[[p,facing,gives,false,0.0,0.0]])

func moths(m: Motion,many: int) -> Encounter:
	var e := Encounter.new(m,false)
	for i in many:
		var s := Encounter.Creature.new(Encounter.FORMS.candle_moth,Vector2.from_angle(i*2.4)*(6.0+i))
		s.id = 300+i*41
		s.sight = e.roster.sight
		e.add(s)
	return e

func pass_time(e: Encounter,seconds: float,p: Vector2,gives: float):
	e.motion.point = p
	for i in roundi(seconds/DT):
		e.roster.clock += DT
		light(e,p,gives)
		for s in e.actors:
			if s.health>0:
				e.advance_creature(s,DT)

func moth():
	var m := hill(Vector2(200,0))
	var e := moths(m,7)
	e.roster.hour = 12.0
	pass_time(e,4,Vector2(3,0),1.0)
	check(e.actors.all(func(s): return s.pose==Pose.REST) and Tales.thirst(e.roster,Vector2(3,0))==1.0,"by day they sleep, torch or no torch")
	e.roster.hour = 23.0
	pass_time(e,6,Vector2(200,0),0.0)
	check(e.actors.all(func(s): return s.pose==Pose.EASY and s.point.distance_to(s.den)<8),"by night they are up, about their own trunks")
	var at := Vector2(12,4)
	pass_time(e,14,at,1.0)
	var here := e.actors.filter(func(s): return s.pose==Pose.FEED)
	check(here.size()==7 and here.all(func(s): return s.point.distance_to(at)<1.7 and not s.alert),"they come to a torch and settle (%d)" % here.size())
	check(is_equal_approx(Tales.thirst(e.roster,at),1+4*.75),"four drink as much as seven: %.2f" % Tales.thirst(e.roster,at))
	check(Tales.thirst(e.roster,at+Vector2(6,0))==1.0,"and only from the one they are at")
	check(said(e,"settles by your torch"),"it is said once")
	# A low torch is seen from less far.
	check(Tales.heeds(e.actors[0],at,0) and Tales.flame(e.actors[0],e.roster.sight)==at,"it minds whoever holds it")
	light(e,e.actors[0].point+Vector2(12,0),.4)
	check(Tales.flame(e.actors[0],e.roster.sight)==Vector2.INF,"a low torch calls from less far")
	# Most of them out of the way of a sword held forward.
	pass_time(e,3,at,1.0)
	var before := e.actors.filter(func(s): return Vector2.UP.dot(at.direction_to(s.point))>.55).size()
	check(before==0,"they keep to the back of whoever holds it (%d in front)" % before)
	pass_time(e,12,at,0.0)
	check(e.actors.all(func(s): return s.pose==Pose.EASY and s.point.distance_to(at)>1.9),"put it out and they go")
	# Somebody who walks on.
	pass_time(e,12,at,1.0)
	var p := at
	for i in 60*6:
		p += Vector2(4.5,0)*DT
		pass_time(e,DT,p,1.0)
	check(Tales.thirst(e.roster,p)==1.0,"whoever walks on is rid of them")
	# They die at a touch, of anybody's.
	e = moths(m,1)
	e.roster.hour = 23.0
	grown(e,0,3)
	pass_time(e,9,Vector2(8,0),1.0)
	var s = e.actors[0]
	m.point = Vector2(8,0)
	for i in 60*8:
		if s.health<=0: break
		var intent := e.prepare(m.point.direction_to(s.point),true,DT)
		e.contact(intent,DT,false,[s])
		e.strike()
	check(s.health==0,"a newcomer's first or second blow is enough")
	for i in 60*41:
		if s.health<=0: e.advance_respawn(s,DT)
	check(s.health==1,"and soon there is another")

# In a world, where the torch is.
func torch():
	var motion := Motion.new()
	motion.index_map()
	var at := Vector2.ZERO
	for d in motion.map.dens:
		if d.name=="HoltEast":
			at = d.at
	var burned := []
	for many in [0,6]:
		motion.map.dens = [{"tile":motion.map.key_at(at),"name":"Trial","creature":"candle_moth","count":many,"variant":"candle_moth","at":at}] if many else []
		var w := World.new(motion,"user://moths")
		w.habitat.populate()
		w.clock.hour = 23.5
		w.join("Wren",2)
		var g = w.people["Wren"]
		g.book.file = ""
		g.book.worn.Left = "torch"
		g.book.burned = 60.0
		g.fight.motion.point = motion.resume(at+Vector2(3,3))
		for i in 60*40:
			g.fight.player.health = g.fight.player.vitality
			w.step()
		burned.append(g.book.burned-60.0)
		if many:
			check(is_equal_approx(g.book.torch_gives(),Torch.gives(g.book.burned)),"what it gives is what is left of it, for everything that asks")
			check(w.habitat.roster.sight.fires.any(func(f): return is_equal_approx(f[3],Torch.gives(g.book.burned))),"and the wood is told the same")
	print("  forty seconds of a torch: %.0f s burned alone, %.0f s with six moths" % burned)
	check(absf(burned[0]-40)<2 and burned[1]>90,"the server burns it down faster")

# ------------------------------------------------------------ the sorry

# people: [where, facing], each a Callable of the time or a plain pair.
func evening(e: Encounter,seconds: float,people: Callable):
	for i in roundi(seconds/DT):
		e.roster.clock += DT
		var rows := []
		for p in people.call(i*DT):
			rows.append([p[0],p[1],0.0,false,0.0,0.0])
		e.roster.sight.look(e.roster.hour,0.0,e.roster.clock,rows)
		e.motion.point = rows[0][0] if rows else Vector2(300,0)
		for s in e.actors:
			e.advance_creature(s,DT)
			s.set_meta("seen",s.get_meta("seen",[])+([s.pose] if s.pose not in s.get_meta("seen",[]) else []))

func one_night() -> Array:
	var got := alone("sorry",hill(Vector2(300,0)),Vector2.ZERO)
	got[0].roster.hour = 23.0
	evening(got[0],1,func(_t): return [])
	return got

func sorry():
	var got := one_night()
	var e: Encounter = got[0]
	var s = got[1]
	check(s.pose==Pose.CALL,"by night it weeps")
	# Come at it.
	evening(e,4,func(t): return [[Vector2(12-3.5*t,0),Vector2.LEFT]])
	check(s.pose==Pose.HIDE and s.tale.gone,"come at it and it goes to pieces")
	evening(e,120,func(_t): return [])
	check(s.pose==Pose.HIDE,"and that was that for tonight")
	e.roster.hour = 12.0
	evening(e,1,func(_t): return [])
	check(s.pose==Pose.REST,"by day there is nothing there")
	e.roster.hour = 23.0
	evening(e,1,func(_t): return [])
	check(s.pose==Pose.CALL,"it is back another night")
	check(Wild.out_of_reach(s) and s.definition.xp==0 and s.definition.drops.is_empty(),"nothing can strike it, and there's nothing in it for anybody")
	# To listen from a little way off does it no harm, but it doesn't come either.
	got = one_night()
	evening(got[0],60,func(_t): return [[Vector2(10,0),Vector2.LEFT]])
	check(got[1].pose==Pose.CALL and got[1].point.length()<1,"it can be listened to from a little way off")
	# Turn your back and stand still.
	got = one_night()
	e = got[0]
	s = got[1]
	var away := func(_t): return [[Vector2(7,0),Vector2.RIGHT]]
	evening(e,6,away)
	check(s.mood==Tales.ROUND and s.pose==Pose.CALL,"not at once")
	evening(e,24,away)
	check(s.mood==Tales.SITS and s.pose==Pose.FEED and s.point.distance_to(Vector2(7,0))<2.0 and s.point.x<7,"it comes, and sits down behind them, and stops (%s, mood %d)" % [s.point,s.mood])
	evening(e,60,away)
	check(s.mood==Tales.SITS and s.facing.dot(Vector2.RIGHT)>.9,"and stays, looking where they look")
	# After that long it can bear a look, for a moment.
	evening(e,1.5,func(_t): return [[Vector2(7,0),Vector2.LEFT]])
	check(not s.tale.gone and s.pose==Pose.WATCH,"by then it can bear to be glanced at")
	evening(e,8,func(t): return [[Vector2(7+4*t,0),Vector2.RIGHT]])
	check(not s.tale.gone,"whoever walks off does it no harm")
	evening(e,70,func(_t): return [])
	check(s.point.distance_to(s.den)<1 and s.pose==Pose.FEED,"it goes home, and doesn't weep again that night (%s %d)" % [s.point,s.pose])
	# Everybody has to.
	got = one_night()
	evening(got[0],40,func(_t): return [[Vector2(7,0),Vector2.RIGHT],[Vector2(9,3),Vector2.LEFT]])
	check(got[1].mood==Tales.ROUND and got[1].pose==Pose.CALL,"with one of two looking it stays where it is")
	got = one_night()
	evening(got[0],30,func(_t): return [[Vector2(7,0),Vector2.RIGHT],[Vector2(8,3),Vector2.DOWN]])
	check(got[1].mood==Tales.SITS,"with both looking away it comes")
	# Whoever peeks when it is nearly there.
	got = one_night()
	e = got[0]
	s = got[1]
	for i in 60*40:
		evening(e,DT,away)
		if s.point.distance_to(Vector2(7,0))<3: break
	evening(e,1.0,func(_t): return [[Vector2(7,0),Vector2.LEFT]])
	check(s.tale.gone,"whoever peeks spoils it")

# ------------------------------------------------------------ the Bailiff

const Named = preload("res://named.gd")
const Party = preload("res://tests/party.gd")

func bailiff():
	var him: Dictionary = Named.CREATURES.bailiff
	var kept := [him.road,him.waits]
	him.road = PackedVector2Array([Vector2(0,0),Vector2(60,0),Vector2(60,60)])
	him.waits = 10.0
	var m := hill(Vector2(900,0))
	var got := alone("bailiff",m,Vector2.ZERO)
	var e: Encounter = got[0]
	var s = got[1]
	e.roster.hour = 10.0
	var go := func(seconds: float):
		for i in roundi(seconds/DT):
			e.roster.clock += DT
			e.advance_creature(s,DT)
	var takes: float = 120/s.definition.patrol_speed
	go.call(takes*.25)
	check(s.point.distance_to(Vector2(30,0))<1.5 and s.facing.dot(Vector2.RIGHT)>.9,"it walks up its road (%s)" % s.point)
	go.call(takes*.75+4)
	check(s.point.distance_to(Vector2(60,60))<1.0 and s.pose==Pose.WATCH,"and stands at the end of it (%s)" % s.point)
	go.call(6+takes*.5)
	check(s.point.distance_to(Vector2(60,0))<2.0,"and comes back (%s)" % s.point)
	# Beside it, and then in its way.
	m.point = s.point+Vector2(-6,3.2)
	go.call(3.0)
	check(s.mood==Tales.ROUND and not s.alert,"it minds nobody who stands aside")
	m.point = s.point+s.facing*6
	go.call(1.0)
	check(s.mood==Tales.WARN and said(e,"come past"),"whoever stands in its way is told")
	m.point = s.point+s.facing*6+s.facing.orthogonal()*3.5
	go.call(.5)
	check(s.mood==Tales.ROUND and not s.alert,"and may still stand aside")
	m.point = s.point+s.facing*6
	var ran := false
	for i in 60*8:
		m.point = s.point+s.facing*6 if s.mood==Tales.WARN else m.point
		go.call(DT)
		ran = ran or s.mood==Wild.CHARGE
	check(ran,"or be run down")
	# Hard blows bring the washing off, soft ones don't.
	got = alone("bailiff",m,Vector2.ZERO)
	e = got[0]
	s = got[1]
	m.point = Vector2(0,-3)
	for i in 12:
		s.health -= 1
		go_on(e,s,1.5)
	check(s.mood!=Tales.PICKS and Tales.open(s)==1.0,"a few small blows are nothing to it")
	for i in 5:
		s.health -= 2
		go_on(e,s,.4)
	check(s.mood==Tales.PICKS and s.pose==Pose.FEED and Tales.open(s)>1 and s.cooldown>0,"struck hard, it stops to pick something up")
	go_on(e,s,5.0)
	check(s.mood!=Tales.PICKS,"and then has it")
	for i in 5:
		s.health -= 2
		go_on(e,s,.4)
	check(s.mood!=Tales.PICKS,"not again at once")
	him.road = kept[0]
	him.waits = kept[1]
	# Its day goes on where nobody is, and the night doesn't.
	var motion := Motion.new()
	motion.index_map()
	var road := PackedVector2Array()
	for d in motion.map.dens:
		if d.name=="HoltEast":
			road = PackedVector2Array([d.at,d.at+Vector2(400,0)])
	him.road = road
	him.waits = 45.0
	motion.map.dens = [{"tile":motion.map.key_at(road[0]),"name":"Road","creature":"bailiff","count":1,"variant":"bailiff","at":road[0]}]
	var w := World.new(motion,"user://bailiff")
	w.habitat.populate()
	w.clock.hour = 9.0
	var b = w.habitat.actors[0]
	w.join("Wren",2)
	w.people["Wren"].fight.motion.point = motion.resume(road[0]+Vector2(0,-600))
	for i in 60*60: w.step()
	check(b.bedded and absf(b.point.distance_to(road[0])-60*b.definition.patrol_speed)<4,"nobody near, and it has gone on all the same (%.0f m)" % b.point.distance_to(road[0]))
	w.people["Wren"].fight.motion.point = motion.resume(b.point+Vector2(0,-20))
	for i in 60*5: w.step()
	check(not b.bedded and absf(b.point.distance_to(road[0])-65*b.definition.patrol_speed)<6,"whoever comes by finds it where it should be")
	w.clock.hour = 23.0
	for i in 60*3: Tales.goes_on(b,23.0,1.0)
	check(Tales.on_the_road(b,b.tale.t)[2],"by night it goes no further than the end")
	him.road = kept[0]
	him.waits = kept[1]

func go_on(e: Encounter,s,seconds: float):
	for i in roundi(seconds/DT):
		e.roster.clock += DT
		e.player.health = e.player.vitality
		e.advance_creature(s,DT)

# Beside Old Marrow, with the party the balance is measured with.
func company():
	var party := Party.new()
	var him: Dictionary = Named.CREATURES.bailiff
	var kept: PackedVector2Array = him.road
	him.road = PackedVector2Array()
	print("              won  seconds  raises  fell   (of 6)")
	var got := {}
	for row in [["three",500,2,1],["four",500,3,1],["five",500,3,2],["three",900,2,1]]:
		var people := []
		for i in row[2]: people.append(["Fighter",Balance.spread("Fighter","even",row[1])])
		for i in row[3]: people.append(["Healer",Balance.spread("Healer","even",row[1])])
		for foe in ["old_marrow","bailiff"] if row[0]=="four" else ["bailiff"]:
			var r := party.many(people,[foe,1],6)
			got["%s %d %s" % [row[0],row[1],foe]] = r
			print("  %-5s of %d, %-10s %2.0f  %5.0f   %5.1f  %5.1f" % [row[0],row[1],foe,r.won*6,r.seconds,r.raises,r.fell])
	him.road = kept
	check(got["three 500 bailiff"].won<=.35,"three of 500 are too few")
	check(got["four 500 bailiff"].won>=.5 and got["five 500 bailiff"].won>=.8,"four of 500 can do it, and five should")
	check(got["three 900 bailiff"].won>=.8,"or three who have been at it for long")
