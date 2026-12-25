extends SceneTree

# No two alike (0.75): dens that move while nobody is near, tempers and what each does,
# running and running out of breath. temper.gd, country.gd and encounter.gd.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/tempers.gd

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Country = preload("res://country.gd")
const Temper = preload("res://temper.gd")
const Content = preload("res://content.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const DT := 1.0/60
const RUN := 6.5
var failures := 0
var motion: Motion
var field := Vector2.INF       # open ground, a good way across

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	motion = Motion.new()
	field = open_field()
	check(field.is_finite(),"open ground to try things on")
	natures()
	moving()
	same_again()
	spread_out()
	breath()
	lurker()
	skulker()
	darter()
	caller()
	wily()
	cutter()
	charge()
	one_mind()
	print("Temper failures ",failures)
	quit(1 if failures else 0)

func open_field() -> Vector2:
	var map = motion.map
	for den in map.dens:
		if den.tile.x>50 or Country.quiet(den.at)<110:
			continue
		var clear := true
		for a in 16:
			for r in [4.0,9.0,15.0,22.0,30.0,38.0]:
				clear = clear and motion.clear_spot(den.at+Vector2.from_angle(a*TAU/16)*r,0)
			if not clear:
				break
		if clear:
			return den.at
	return Vector2.INF

# One creature of a form with a temper, by itself in the field, and a traveller out of
# its way. Some: as many of them.
func alone(id: String,temper: String,some:=1) -> Array:
	var e := Encounter.new(motion,false)
	e.rng.seed = 7
	e.spawn_rng.seed = 7
	e.player.health = e.player.vitality
	e.invincible = true
	var out := []
	for i in some:
		var form: Dictionary = Encounter.FORMS[id]
		var s := Encounter.Creature.new(Temper.of(form,temper),field+Vector2(i*3.0,0))
		s.id = 1000+i
		s.marker = s.home
		s.shared_mind = 1000
		e.add(s)
		out.append(s)
	for s in out:
		s.mates = PackedInt32Array(range(some))
	motion.point = field+Vector2(0,44)
	motion.velocity = Vector2.ZERO
	return [e]+out

# A tick with the traveller at p, going as fast as they came there.
func tick(e: Encounter,p: Vector2):
	motion.velocity = (p-motion.point)/DT
	motion.point = p
	e.contact(Vector2.ZERO,DT,true)
	e.roster.clock += DT
	e.retaliate()

# ---------------------------------------------------------------- the data

func natures():
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/creatures.json"))
	var hunters := 0
	for form in Encounter.FORMS.values():
		check(form.range>=0 and form.range<=60,"%s's dens stay in their own country" % form.id)
		if not form.has("nature"):
			continue
		hunters += 1
		# Lynx, gulons and some recolours always have a manner of their own.
		check(form.nature.has("steady") or form.nature.size()>1,"no two %s need be alike" % form.id)
		for name in form.nature:
			var k: Dictionary = Temper.of(form,name)
			for key in Content.NOTICING:
				check(k.get(key,0.0)<50.0,"%s %s: %s under fifty metres" % [name,form.id,key])
			check(k.id==form.id and k.damage==form.damage and k.health==form.health and k.xp==form.xp,"a %s %s bites, lasts and teaches as any other" % [name,form.id])
			check(is_same(Temper.of(form,name),k),"and is made once")
		if form.has("run_speed"):
			# Small newts are slow on land. The least a newcomer can do is outrun one.
			var slow: bool = form.id in ["pond_newt","spotted_newt"]
			check((form.run_speed<RUN)==slow and form.run_speed<8.6,"a %s runs a little faster than you (%.1f)" % [form.id,form.run_speed])
	check(hunters>=15,"most of what bites has a temper (%d)" % hunters)
	for name in told.tempers:
		check(Encounter.FORMS.values().any(func(f): return f.get("nature",{}).has(name)),"somebody is %s" % name)
	for id in ["rat","mill_rat","redjaw_warrior","elder_mossback"]:
		check(not Encounter.FORMS[id].has("nature"),"not the %s" % id)

# ---------------------------------------------------------------- dens

func hunter(s) -> bool:
	return s.definition.bites and s.definition.habit in ["territorial","pack","roamer","stalker","guardian","lunger"]

func world(roll: int) -> Encounter:
	var e := Encounter.new(motion)
	e.spawn_rng.seed = roll
	e.populate()
	return e

func moving():
	var e := world(3)
	var before: int = motion.map.dens.size()
	var far := 0
	var moved := 0
	var count := 0
	var seen := {}
	for s in e.actors:
		if s.place%7 or not s.definition.range or not s.fresh or seen.has(s.mates[0]):
			continue
		seen[s.mates[0]] = true
		# Somebody comes up from sixty metres off.
		var eye: Vector2 = s.marker+Vector2.from_angle(s.id%63*.1)*70
		motion.point = eye
		e.waken([eye])
		if s.unplaced:
			continue
		count += 1
		var mates: Array = Array(s.mates).map(func(i): return e.actors[i])
		check(mates.all(func(m): return not m.fresh and not m.unplaced),"a den is placed all at once")
		var at: Vector2 = s.habitat-s.seat if s.habitat!=s.marker else s.marker
		var off: float = at.distance_to(s.marker)
		var most := 0.0
		for f in s.forms: most = maxf(most,f.range)
		if off>most+s.seat.length()+.5: far += 1
		if off>5: moved += 1
		if off>8:
			check(at.distance_to(eye)>=Country.UNSEEN-s.seat.length()-1,"never under anybody's nose (%.0f m)" % at.distance_to(eye))
			check(motion.map.kind_at(at) in [Ground.GRASS,Ground.EARTH,Ground.SAND],"on dry land")
		for m in mates:
			check(motion.clear_spot(m.point,0),"on open ground")
	check(count>150 and far==0,"no den leaves its own country (%d of %d)" % [far,count])
	check(moved>count*.6,"most of them live somewhere else today (%d of %d)" % [moved,count])
	check(motion.map.dens.size()==before,"the markers stay where they are")
	# Asleep for a good while, it may move again. Not sooner, and not while one of it is up.
	var s = null
	for c in e.actors:
		if hunter(c) and c.mates.size()>=2 and c.bedded and not c.unplaced and Country.quiet(c.marker)>=Country.HEARD:
			s = c
			break
	var home: Vector2 = s.habitat
	var visit := func():
		e.waken([s.point+Vector2(61,0)])
		e.waken([Vector2(9000,9000)])
		e.waken([Vector2(9000,9000)])
	visit.call()
	check(s.habitat==home,"a den stays where it is while somebody comes and goes")
	var changes := 0
	for i in 6:
		var was: Vector2 = s.habitat
		e.roster.clock += Encounter.MOVES_ON+5
		visit.call()
		changes += int(s.habitat!=was)
	check(changes>=4,"but not for ever (%d of 6)" % changes)
	# The fallen come back with the rest of their den.
	var lost = e.actors[s.mates[1]]
	lost.health = 0
	e.roster.clock += Encounter.MOVES_ON+5
	visit.call()
	check(lost.habitat.distance_to(s.habitat)<s.definition.spread*4,"one that fell belongs with the others still")
	check(lost.health==0,"and is no less fallen")

func same_again():
	var a := world(11)
	var b := world(11)
	var c := world(12)
	var same := true
	var other := 0
	var few: Array = range(0,a.actors.size(),211)
	motion.point = Vector2(-9000,-9000)
	for i in few:
		# A den only moves over land that has been read, as it is around a traveller.
		for x in [-64,0,64]:
			for y in [-64,0,64]:
				motion.ensure_at(a.actors[i].marker+Vector2(x,y))
		for e in [a,b,c]:
			e.settle(e.actors[i])
		same = same and a.actors[i].point==b.actors[i].point and a.actors[i].definition==b.actors[i].definition
		other += int(a.actors[i].habitat!=c.actors[i].habitat)
	check(same,"the same roll gives the same world")
	check(other>few.size()*.5,"another gives another (%d of %d)" % [other,few.size()])
	var bare := Encounter.new(motion)
	for i in few:
		bare.settle(bare.actors[i])
		check(bare.actors[i].habitat.distance_to(bare.actors[i].marker)<=bare.actors[i].seat.length()+.01 and not bare.actors[i].definition.has("temper"),"a bare encounter has every den at its marker")

# How the markers lie: hardly a square of the open country without a hunter's den, and
# none by the supply road, which Barrow goes along.
func spread_out():
	var e := world(5)
	var squares := {}
	var near := 0
	for s in e.actors:
		if s.point.x>7000 or not hunter(s):
			continue
		if Country.quiet(s.marker)>=100:
			squares[Vector2i((s.marker/200).floor())] = true
		if s.id%3==0:
			e.settle(s)
			var need := Country.room(Encounter.FORMS[s.definition.id])
			near += int(Country.quiet(s.home)<need-Country.CELL and s.home.distance_to(s.marker)>1 and Country.quiet(s.home)<Country.quiet(s.marker)-Country.CELL)
	check(near==0,"no den moves toward the supply road or people when that brings them within earshot (%d)" % near)
	var land := 0
	var empty := 0
	for den in motion.map.dens:
		var cell := Vector2i((den.at/200).floor())
		if den.tile.x<50 and Country.quiet(den.at)>=100:
			land += 1
			var any := false
			for dx in range(-1,2):
				for dy in range(-1,2):
					any = any or squares.has(cell+Vector2i(dx,dy))
			empty += int(not any)
	check(empty<=land*.02,"hunters live within a few hundred metres of nearly everywhere (%d of %d)" % [empty,land])
	print("Hunters in %d squares of 200 m" % squares.size())

# ---------------------------------------------------------------- running

func breath():
	var made := alone("reed_stoat","steady")
	var e: Encounter = made[0]
	var s = made[1]
	var k: Dictionary = s.definition
	# Running away from it in a straight line, it comes nearer until it tires.
	var p: Vector2 = s.point+Vector2(0,k.aggro_radius-1)
	tick(e,p)
	check(s.alert,"it notices a runner")
	var pace := []
	var last: Vector2 = s.point
	for i in 60*9:
		p = p.move_toward(field+Vector2(0,300),RUN*DT)
		if not motion.clear_spot(p,0): break
		tick(e,p)
		pace.append(last.distance_to(s.point)/DT)
		last = s.point
	var fast: float = pace.slice(20,60*3).max()
	check(fast>k.run_speed*.93 and fast<k.run_speed*1.12,"it runs (%.1f)" % fast)
	check(pace.size()<60*6 or pace.slice(60*5,60*6).max()<RUN,"and gets out of breath")
	# Close to somebody who stands, it moves as it always did.
	made = alone("reed_stoat","steady")
	e = made[0]; s = made[1]
	p = s.point+Vector2(0,3)
	tick(e,p)
	last = s.point
	tick(e,p)
	check(last.distance_to(s.point)/DT<=k.chase_speed*1.1,"in a fight it is no faster than it was (%.1f)" % (last.distance_to(s.point)/DT))
	# One that tracks never quite stops.
	check(Temper.of(Encounter.FORMS.grey_strider,"dogged").give_up_distance>Encounter.FORMS.grey_strider.give_up_distance,"a dogged one follows further")

func lurker():
	var made := alone("bristleback","lurker")
	var e: Encounter = made[0]
	var s = made[1]
	for i in 60*5: tick(e,field+Vector2(0,30))
	check(s.pose==Pose.HIDE and s.point==s.home,"it lies flat and keeps still")
	check(not Wild.out_of_reach(s),"where a blade can find it")
	var p: Vector2 = s.point+Vector2(0,s.definition.aggro_radius-.2)
	for i in 30: tick(e,p)
	check(s.alert and s.pose==Pose.EASY,"until you are nearly on it")
	check(s.definition.aggro_radius<Encounter.FORMS.bristleback.aggro_radius,"which is nearer than the others wait for")

func skulker():
	var made := alone("grey_strider","skulker")
	var e: Encounter = made[0]
	var s = made[1]
	var p: Vector2 = s.point+Vector2(0,20)
	var way := Vector2(0,1)
	var low := 0
	var near := INF
	for i in 60*3:
		p += way*4.0*DT
		if p.distance_to(field)>34: way = -way
		tick(e,p)
		low += int(s.pose==Pose.STALK)
		near = minf(near,s.point.distance_to(p))
	check(low>120 and not s.alert,"it goes along beside you, low (%d ticks)" % low)
	check(near>4.0,"out of reach (%.1f)" % near)
	check(Encounter.heeds(s,p),"and minds you still")
	for i in 60*14: tick(e,p)
	check(s.alert or s.lunge>0,"stand about, and it comes")
	made = alone("grey_strider","skulker")
	e = made[0]; s = made[1]
	p = s.point+Vector2(0,20)
	for i in 30: tick(e,p)
	check(Temper.is_after(s),"it is about somebody")
	for i in 60: tick(e,field+Vector2(0,5000))
	check(not Temper.is_after(s) and not s.alert,"and forgets them when they are gone")

func darter():
	var made := alone("reed_stoat","darter")
	var e: Encounter = made[0]
	var s = made[1]
	var p: Vector2 = s.point+Vector2(0,5)
	var bites := 0
	var was := 0.0
	var out := 0.0
	for i in 60*12:
		tick(e,p)
		if s.lunge>was: bites += 1
		was = s.lunge
		if bites: out = maxf(out,s.point.distance_to(p))
	check(bites>=3,"it bites and comes back (%d)" % bites)
	check(out>2.4,"and springs away between (%.1f m)" % out)

func caller():
	var made := alone("holt_hound","caller",3)
	var e: Encounter = made[0]
	var s = made[1]
	# The other two are of another den, and too far off to have noticed anybody.
	for m in [made[2],made[3]]:
		m.mates = PackedInt32Array([m.place])
		m.definition = Temper.of(Encounter.FORMS.bristleback,"steady")
		m.home = field+Vector2(-30,0)*(1 if m==made[2] else -1)
		m.den = m.home; m.habitat = m.home; m.point = m.home
	s.mates = PackedInt32Array([s.place])
	var p: Vector2 = field+Vector2(0,14)
	tick(e,p)
	check(s.alert and s.pose==Pose.CALL or made[2].alert,"it calls first")
	check(made[2].alert and made[3].alert,"and whatever hunts and hears it comes")
	check(e.events.any(func(l): return "calls" in l),"and you hear it too: %s" % [e.events])

func wily():
	var made := alone("dusk_stoat","wily")
	var e: Encounter = made[0]
	var s = made[1]
	var p: Vector2 = s.point+Vector2(0,2)
	for i in 60: tick(e,p)
	s.health = 1
	var out := 0.0
	for i in 60*3:
		tick(e,p)
		out = maxf(out,s.point.distance_to(p))
	check(out>8,"badly hurt it runs (%.0f m)" % out)
	var back := false
	for i in 60*9:
		tick(e,p)
		back = back or s.alert and s.point.distance_to(p)<2
	check(back or not s.alert,"and comes back, or has had enough")

func cutter():
	# Past it from left to right. Who runs at you ends up behind, who runs to where you
	# will be is there.
	var least := {}
	for name in ["steady","cutter"]:
		var made := alone("reed_stoat",name)
		var e: Encounter = made[0]
		var s = made[1]
		s.definition = s.definition.duplicate()
		s.definition.aggro_radius = 14.0       # both of them from the same place
		s.definition.run_speed = 6.6
		var p: Vector2 = field+Vector2(-12,10)
		var near := INF
		for i in 60*4:
			p.x += RUN*DT
			tick(e,p)
			near = minf(near,s.point.distance_to(p))
		least[name] = near
	check(least.cutter<least.steady-.4,"one that cuts you off gets nearer (%.1f, %.1f)" % [least.cutter,least.steady])

func charge():
	var aims := {}
	for name in ["steady","cutter"]:
		var made := alone("tusker",name)
		var e: Encounter = made[0]
		var s = made[1]
		s.patrol_goal = s.home
		var p: Vector2 = field+Vector2(-6,9)
		Wild.turn_to(s,Wild.WIND)
		s.alert = true
		for i in 60*2:
			p.x += 5*DT
			tick(e,p)
			if s.mood==Wild.CHARGE:
				break
		check(s.mood==Wild.CHARGE,"it charges")
		aims[name] = s.aim.x-p.x
	check(aims.cutter>aims.steady+1,"where you will be, not where you are (%.1f, %.1f)" % [aims.cutter,aims.steady])

# Everybody has a temper in a world that is lived in, and a pack of wolves shares one.
func one_mind():
	var e := world(21)
	motion.point = Vector2(-9000,-9000)
	var had := {}
	for s in e.actors:
		if not s.definition.has("nature") or s.id%4 and s.definition.habit!="stalker":
			continue
		e.settle(s)
		var name: String = s.definition.get("temper","steady")
		had[name] = had.get(name,0)+1
		if s.definition.habit=="stalker":
			var first = e.actors[s.mates[0]]
			check(first.definition.get("temper","steady")==name,"wolves of one mind")
	check(had.size()==JSON.parse_string(FileAccess.get_file_as_string("res://data/creatures.json")).tempers.size(),"every temper is about: %s" % had)
	print("Tempers ",had)
