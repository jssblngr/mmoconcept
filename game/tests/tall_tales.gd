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
	var only := OS.get_cmdline_user_args()
	for part in [slantback,trick]:
		if only and part.get_method() not in only:
			continue
		var began := Time.get_ticks_msec()
		part.call()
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
