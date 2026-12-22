extends SceneTree

# How wild things live (0.48): one scene for each habit in wild.gd, then all
# of them beside a wandering traveller. godot --headless -s tests/wild.gd
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Ground = preload("res://world/ground.gd")
const DT := 1.0/60
var motion: Motion
var failures := 0

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	motion = Motion.new()
	for part in [deer,grouse,marmot,fox,boar,bear,wolves,toad,redjaw,wisp,night,places,soak]:
		var began := Time.get_ticks_msec()
		part.call()
		print("%-8s %5d ms  %d failures so far" % [part.get_method(),Time.get_ticks_msec()-began,failures])
	print("Wild failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ helpers

# The first den of this kind (and number living there) with open ground round it.
func pack_of(e: Encounter,kind: String,least:=1,room:=12.0) -> Array:
	var seen := {}
	for s in e.actors:
		if s.definition.kind!=kind or seen.has(s.marker) or s.mates.size()<least:
			continue
		seen[s.marker] = true
		var clear := 0
		for i in 12:
			clear += int(motion.clear_spot(s.marker+Vector2.from_angle(i*TAU/12)*room,0))
		if clear>=11:
			return Array(s.mates).map(func(i): return e.actors[i])
	check(false,"a den of %d %s on open ground" % [least,kind])
	return []

func scene(kind: String,least:=1,others:=[],room:=12.0) -> Array:
	var e := Encounter.new(motion)
	var pack := pack_of(e,kind,least,room)
	if pack.is_empty():
		return []
	e.only(pack+others.map(func(o): return o))
	e.roster.hour = 11.0
	for s in pack:
		s.cooldown = 0
	return [e,pack]

# Stand still at p, or walk toward goal at the given share of full speed.
func tick(e: Encounter,p: Vector2,pace:=0.0):
	motion.point = p
	motion.velocity = Vector2.RIGHT*pace
	e.roster.clock += DT
	for s in e.rouse([p]):
		e.motion.velocity = Vector2.RIGHT*pace
		if s.health<=0:
			e.advance_respawn(s,DT)
			continue
		s.asleep = Encounter.sleeps(s,s.point.distance_to(p))
		if not s.asleep:
			e.advance_creature(s,DT)
	motion.point = p

func beside(s,far: float) -> Vector2:
	for i in 24:
		var p: Vector2 = s.point+Vector2.from_angle(i*TAU/24)*far
		if motion.clear_spot(p,0):
			return p
	return s.point+Vector2(far,0)

# ------------------------------------------------------------ one by one

func deer():
	var got := scene("deer",3)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var herd: Array = got[1]
	var d = herd[0]
	# Soft feet come nearer before a head goes up.
	check(Wild.heeds(d,d.point+Vector2(15,0),6.5) and not Wild.heeds(d,d.point+Vector2(15,0),1.0),"deer hear a runner before a walker")
	for i in 60: tick(e,beside(d,40))
	check(herd.all(func(s): return s.mood==Wild.CALM),"a herd grazes when nobody is near")
	var from: Vector2 = beside(d,7)
	for i in 50: tick(e,from,6.5)
	check(herd.all(func(s): return s.mood==Wild.BOLT),"one bolts and all bolt")
	for i in 300: tick(e,from)
	check(herd.all(func(s): return s.point.distance_to(from)>16),"and they get well away (%s)" % [herd.map(func(s): return roundi(s.point.distance_to(from)))])
	check(herd.all(func(s): return motion.clear_spot(s.point,0)),"on open ground")

func grouse():
	var got := scene("grouse",2)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var covey: Array = got[1]
	var from: Vector2 = beside(covey[0],2.0)
	var flew := false
	for i in 80:
		tick(e,from,6.5)
		for s in covey:
			if s.pose==Pose.FLY:
				flew = true
				check(Wild.out_of_reach(s),"nothing reaches a bird in the air")
				motion.point = s.point+Vector2(.6,0)
				e.player.facing = Vector2.LEFT
				e.engaged = null
				e.contact(Vector2.LEFT,DT,false)
				check(e.engaged!=s,"nor can a blade")
	check(flew,"grouse burst up from underfoot")
	for i in 420: tick(e,from)
	check(covey.all(func(s): return s.pose!=Pose.FLY and motion.clear_spot(s.point,0)),"and come down on open ground")
	check(covey.all(func(s): return s.point.distance_to(from)>8),"some way off")

func marmot():
	var got := scene("marmot",2)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var colony: Array = got[1]
	var called := false
	var far: Vector2 = beside(colony[0],16)
	for i in 300:
		tick(e,far,4.0)
		called = called or colony.any(func(s): return s.pose==Pose.CALL)
	check(called,"the one on watch whistles")
	var near: Vector2 = beside(colony[0],6)
	for i in 420: tick(e,near,6.5)
	check(colony.all(func(s): return s.pose==Pose.HIDE and Wild.out_of_reach(s)),"and all of them go to ground")
	for i in 60*26: tick(e,beside(colony[0],45))
	check(colony.all(func(s): return s.pose!=Pose.HIDE),"to come up again when it is quiet")

func fox():
	var e := Encounter.new(motion)
	var f = pack_of(e,"fox",1)
	if f.is_empty(): return
	f = f[0]
	e.settle(f)
	# A hare in its way, and the traveller far enough not to matter.
	var hare := Encounter.Creature.new(Encounter.KINDS.hare.forms[0],beside(f,11))
	hare.id = 999999
	e.only([f])
	e.add(hare)
	e.roster.hour = 11.0
	var stalked := false
	var caught := false
	for i in 60*70:
		tick(e,f.den+Vector2(48,0))
		stalked = stalked or f.pose==Pose.STALK
		if hare.health<=0 and not caught:
			caught = true
			check(hare.contributors.is_empty() and f.mood==Wild.EAT,"the fox eats, and nobody is paid for it")
	check(stalked,"a fox stalks a hare with nobody's help")
	print("         the fox %s the hare" % ["caught" if caught else "missed"])
	hare.health = 0
	hare.dead_time = -1e9
	for i in 900: tick(e,f.den+Vector2(48,0))
	var near: Vector2 = beside(f,4.5)
	for i in 30: tick(e,near,6.5)
	check(f.mood==Wild.BOLT,"and runs from a traveller who comes near")

func boar():
	var got := scene("boar",1)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var b = got[1][0]
	e.only([b])
	b.definition = Encounter.FORMS.sow
	b.health = b.definition.health
	b.felt = b.health
	# Keep off and it lets you go.
	var edge: Vector2 = beside(b,7.0)
	for i in 70: tick(e,edge)
	check(b.pose==Pose.WARN and b.mood==Wild.WARN,"a boar warns first")
	for i in 40: tick(e,beside(b,18))
	check(b.mood!=Wild.WARN and not b.alert and e.player.health==e.player.vitality,"and lets you go")
	# Stay, step aside at the last moment: it cannot turn, and stands dazed.
	for i in 300: tick(e,beside(b,30))
	edge = beside(b,6.5)
	var charged := false
	var dazed := false
	for i in 900:
		var at := edge
		if b.mood==Wild.CHARGE:
			charged = true
			at = edge+b.facing.orthogonal()*3.2
		tick(e,at)
		if b.pose==Pose.DAZED:
			dazed = true
			break
	check(charged and dazed,"stay and it charges; step aside and it is dazed")
	check(b.point.distance_to(edge)<14,"it runs past, not through the world")

func bear():
	var got := scene("bear",1)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var b = got[1][0]
	e.only([b])
	b.definition = Encounter.FORMS.brown_bear
	b.health = b.definition.health
	b.felt = b.health
	var at: Vector2 = beside(b,9)
	var bluffed := false
	var real := false
	for i in 60*25:
		tick(e,at)
		if b.nerve>0 and b.mood==Wild.WARN: bluffed = true
		if bluffed and b.mood==Wild.CHARGE: real = true
		if real: break
	check(bluffed,"a brown bear's first charge is a bluff")
	check(real,"its second is not")

func wolves():
	var got := scene("wolf",3,[],16.0)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var pack: Array = got[1]
	var at: Vector2 = pack[0].point+Vector2(20,0) if motion.clear_spot(pack[0].point+Vector2(20,0),0) else beside(pack[0],20)
	var shadowed := false
	var most := 0
	var ring := false
	for i in 60*30:
		tick(e,at,5.0)
		shadowed = shadowed or pack.any(func(s): return s.mood==Wild.SHADOW and s.point.distance_to(at)>6)
		if pack.any(func(s): return s.mood==Wild.RING):
			ring = true
			most = maxi(most,pack.filter(func(s): return s.pose==Pose.CHARGE).size())
	check(shadowed,"wolves follow before they close")
	check(ring,"then they close in")
	check(most>=1 and most<=2,"one or two at a time (%d)" % most)
	# Most of the pack down: the rest lose heart.
	for i in range(1,pack.size()):
		pack[i].health = 0
		pack[i].dead_time = 0
	for i in 40: tick(e,at)
	check(pack[0].mood==Wild.ROUT and not pack[0].alert,"the last one loses heart")

func toad():
	var got := scene("toad",1,[],6.0)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var t = got[1][0]
	e.only([t])
	for i in 30: tick(e,beside(t,30))
	check(t.pose==Pose.HIDE,"a toad lies in the mud")
	check(not Wild.out_of_reach(t),"where a blade can find it")
	var at: Vector2 = beside(t,2.6)
	var leapt := false
	for i in 60: tick(e,at)
	check(t.mood==Wild.CALM,"it lets one who stands quite still be")
	for i in 240:
		tick(e,at,4.0)
		leapt = leapt or t.mood==Wild.CHARGE
	check(leapt,"and leaps at whoever treads near")

func redjaw():
	var got := scene("redjaw",3,[],8.0)
	if got.is_empty(): return
	for silent in [false,true]:
		var e := Encounter.new(motion)
		var nest := pack_of(e,"redjaw",3,8.0)
		e.only(nest)
		e.roster.hour = 11.0
		var scout = nest[0]
		scout.definition = Encounter.FORMS.redjaw_scout
		for s in nest.slice(1):
			s.definition = Encounter.FORMS.redjaw_warrior
			s.health = s.definition.health
			s.felt = s.health
		scout.health = scout.definition.health
		scout.felt = scout.health
		var spot: Vector2 = beside(scout,20)
		scout.point = spot
		var at: Vector2 = spot+scout.den.direction_to(spot)*7
		var fetched := false
		var raised := false
		for i in 60*14:
			tick(e,at,5.0)
			if scout.mood==Wild.FETCH and not fetched:
				fetched = true
				if silent:
					scout.health = 0
					scout.dead_time = -1e9
			raised = raised or nest.slice(1).any(func(s): return s.mood==Wild.SEEK)
		check(fetched,"a scout runs home when it sees you")
		check(raised!=silent,"cut it off and nobody comes" if silent else "and the nest comes out")

func wisp():
	var got := scene("wisp",1,[],5.0)
	if got.is_empty(): return
	var e: Encounter = got[0]
	var w = got[1][0]
	e.only([w])
	for i in 60: tick(e,beside(w,30))
	check(w.pose==Pose.HIDE,"no lights by day")
	e.roster.hour = 23.0
	for i in 120: tick(e,beside(w,30))
	check(w.pose!=Pose.HIDE,"at night they come out")
	# Bad ground forty metres off, and somebody who follows the light there.
	w.settled_shore = true
	w.shore = w.den+Vector2(40,0)
	w.point = w.den
	var began: Vector2 = w.point
	var p: Vector2 = w.den+Vector2(-5,0)
	var least := INF
	for i in 60*8:
		p += p.direction_to(w.point)*3.2*DT
		tick(e,p,3.2)
		if i>60: least = minf(least,p.distance_to(w.point))
	check(w.point.distance_to(began)>12,"and lead whoever follows (%.1f m)" % w.point.distance_to(began))
	check(least>2.0,"always just ahead (%.1f m)" % least)

func night():
	var got := scene("deer",3)
	if got.is_empty(): return
	var e: Encounter = got[0]
	e.roster.hour = 0.5
	# Near enough that the whole herd is awake to be seen (nobody is sent a
	# creature past 50 m, and those stand still where they are).
	for i in 600: tick(e,beside(got[1][0],34))
	check(got[1].all(func(s): return s.pose==Pose.REST),"deer lie down at night (%s at %s m)" % [got[1].map(func(s): return s.pose),got[1].map(func(s): return roundi(s.point.distance_to(motion.point)))])

# ------------------------------------------------------------ where they live

func near_water(p: Vector2,far: float) -> bool:
	for r in range(0,int(far)+1,3):
		for i in 16:
			if motion.map.kind_at(p+Vector2.from_angle(i*TAU/16)*r)==Ground.WATER:
				return true
	return false

func places():
	var e := Encounter.new(motion)
	var count := {}
	var stray := {}
	for s in e.actors:
		count[s.definition.kind] = count.get(s.definition.kind,0)+1
	# Every eleventh is plenty, and reads the map in minutes no longer.
	for i in range(0,e.actors.size(),11):
		var s = e.actors[i]
		if s.definition.kind in ["seal","piper","gull","heron"] and not near_water(s.marker,44 if s.definition.kind!="heron" else 90):
			stray[s.definition.kind] = s.marker
	check(stray.is_empty(),"shore animals live by water %s" % [stray])
	print("         ",count)
	for kind in ["deer","fox","grouse","piper","gull","heron","marmot","seal","boar","bear","moose","wolf","toad","redjaw","wisp"]:
		check(count.get(kind,0)>0,"%s live somewhere" % kind)
	check(e.actors.size()>4500,"the region is full of life (%d)" % e.actors.size())

# Everyone at once: two dens of every kind, each beside a traveller who walks
# about for a while. Nobody ends in a wall, off their ground or nowhere.
func soak():
	for kind in Encounter.KINDS:
		if not Wild.handles(Encounter.KINDS[kind].habit):
			continue
		var e := Encounter.new(motion)
		var dens := {}
		for s in e.actors:
			if s.definition.kind==kind and dens.size()<2 and not dens.has(s.marker):
				dens[s.marker] = s.place
		for marker in dens:
			var p: Vector2 = motion.free_spot(marker+Vector2(14,4))
			var worst := 0.0
			var bad := 0
			for i in 60*24:
				var goal: Vector2 = marker+Vector2.from_angle(i*.004)*(16.0-10.0*sin(i*.003))
				var next := p+p.direction_to(goal)*4.0*DT
				p = next if motion.clear_spot(next,0) else p
				if i==700: e.roster.hour = 23.0
				tick(e,p,4.0)
				if i%20==0:
					for j in e.actors[dens[marker]].mates:
						var s = e.actors[j]
						if not s.point.is_finite() or not s.facing.is_finite():
							bad += 1
						elif s.health>0:
							worst = maxf(worst,s.point.distance_to(s.marker))
							# A light drifts over water and bog alike.
							if not Wild.out_of_reach(s) and s.definition.get("shore",0.0)==0 and s.definition.habit!="lure" and not motion.clear_spot(s.point,0):
								bad += 1
			var k: Dictionary = Encounter.KINDS[kind].forms[0]
			var bound: float = maxf(maxf(k.get("flee_leash",0.0),k.get("leash",0.0)),k.get("patrol_reach",0.0)*1.6)+k.get("charge_reach",0.0)+22
			check(bad==0,"%s at %s: %d bad places" % [kind,marker,bad])
			check(worst<=bound,"%s stay within %.0f m of home (%.0f)" % [kind,bound,worst])
