# The native part of a big battle (native/src/lib.rs) against the scripts it stands in for:
# the same creatures and travellers, thrown together at random hundreds of times, once with
# it and once without. Every place has to come out the same to the last bit.
# tools/melee.sh runs this, and then whole battles both ways.
#   godot --headless -s tests/melee.gd -- rounds=300 seed=1
extends SceneTree

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Melee = preload("res://server/melee.gd")
const Pose = preload("res://pose.gd")
const FIELD := "HoltEast"
const TOUCH := 10.0          # world.gd
const CROWD := 90            # above 60 look_round goes by squares
const PEOPLE := 14
var given := {"rounds":"300","seed":"1"}
var dice := RandomNumberGenerator.new()
var checks := 0
var failures := 0

func check(ok: bool,what: String):
	checks += 1
	if not ok:
		failures += 1
		if failures<20:
			printerr("ERROR: FAIL "+what)

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	var found := Melee.find()
	if not found[0]:
		print("Melee: no native part to compare. %s" % (found[1] if found[1] else "sh tools/native.sh builds it."))
		quit(3)
		return
	dice.seed = int(given.seed)
	var motion := Motion.new()
	motion.index_map()
	var ground := Vector2.ZERO
	for d in motion.map.dens:
		if d.name==FIELD:
			ground = d.at
	motion.map.dens = []
	var plain = habitat(motion)
	var native = habitat(motion)
	native.rely_on(found[0])
	var seen := {"moved":0,"shoved":0,"fights":0,"bites":0,"near":0}
	for i in int(given.rounds):
		scatter(plain,native,ground)
		look(plain,native,seen)
		walk(plain,native,ground,seen)
		meet(plain,native,found[0],motion,ground,seen)
	# It would prove little if hardly anything had happened.
	for what in seen:
		check(seen[what]>int(given.rounds),"enough %s to tell (%d)" % [what,seen[what]])
	wrong(found[0])
	print("Melee: %d checks, failures %d. %s" % [checks,failures,", ".join(seen.keys().map(func(k): return "%s %d" % [k,seen[k]]))])
	quit(1 if failures else 0)

# One of every kind there is, and again until there is a crowd.
func habitat(motion):
	var f := Encounter.new(motion,false)
	f.only([])
	f.actors.clear()
	var forms: Array = Encounter.FORMS.values()
	for i in CROWD:
		var s := Encounter.Creature.new(forms[i%forms.size()],Vector2.ZERO)
		s.id = i+1
		f.add(s)
	return f

# Everybody somewhere else: often on top of one another, now and then exactly.
func scatter(plain,native,ground: Vector2):
	var wide := dice.randf_range(3,25)
	var forms: Array = Encounter.FORMS.values()
	for i in CROWD:
		var kind = forms[dice.randi()%forms.size()]
		var at := ground+Vector2.from_angle(dice.randf()*TAU)*sqrt(dice.randf())*wide
		if i and dice.randf()<.05:
			at = plain.actors[dice.randi()%i].point
		var health: int = 0 if dice.randf()<.15 else kind.health
		var pose: int = [0,0,0,Pose.FLY,Pose.HIDE][dice.randi()%5]
		for f in [plain,native]:
			var s = f.actors[i]
			s.definition = kind
			s.point = at
			s.health = health
			s.pose = pose
	for f in [plain,native]:
		f.roster.listed = -1.0

func look(plain,native,seen):
	for i in CROWD:
		plain.look_round(plain.actors[i])
		native.look_round(native.actors[i])
		check(plain.actors[i].near==native.actors[i].near,"whom %d could bump into" % i)
		seen.near += plain.actors[i].near.size()

func walk(plain,native,ground: Vector2,seen):
	for i in CROWD:
		var goal := ground+Vector2(dice.randf_range(-20,20),dice.randf_range(-20,20))
		var step := dice.randf_range(0,.2)
		var before: Vector2 = plain.actors[i].point
		plain.move_creature(plain.actors[i],goal,step)
		native.move_creature(native.actors[i],goal,step)
		check(plain.actors[i].point==native.actors[i].point,"where %d has gone, %s and %s" % [i,plain.actors[i].point,native.actors[i].point])
		seen.moved += int(before.distance_to(plain.actors[i].point)>step+.001)

func meet(plain,native,melee,motion,ground: Vector2,seen):
	var places := PackedInt32Array()
	var hidden := PackedInt32Array()
	for s in native.actors:
		if s.health>0:
			places.append(s.place)
			if s.pose and Encounter.Wild.out_of_reach(s):
				hidden.append(s.place)
	# Most of them in the thick of it, face to face with somebody.
	var eyes := PackedVector2Array()
	var looks := []
	for n in PEOPLE:
		if n<3 or places.is_empty():
			eyes.append(ground+Vector2.from_angle(dice.randf()*TAU)*dice.randf()*22)
			looks.append(Vector2.from_angle(dice.randf()*TAU))
			continue
		var foe = native.actors[places[dice.randi()%places.size()]]
		var way := Vector2.from_angle(dice.randf()*TAU)
		eyes.append(foe.point-way*dice.randf_range(.6,1.25)*foe.definition.reach)
		looks.append(way.rotated(dice.randf_range(-1.1,1.1)))
	var fights := {}
	for n in melee.pair(places,hidden,eyes,TOUCH):
		fights[n] = true
	for n in PEOPLE:
		var near: Array = plain.actors.filter(func(s): return s.health>0 and eyes[n].distance_squared_to(s.point)<=TOUCH*TOUCH)
		check(fights.has(n)==not near.is_empty(),"whether anything is near traveller %d" % n)
		var facing: Vector2 = looks[n]
		var intent := Vector2.ZERO if dice.randf()<.2 else facing*dice.randf_range(.1,6)
		var one = traveller(plain,motion,eyes[n],facing)
		var other = traveller(native,motion,eyes[n],facing)
		if near and dice.randf()<.5:
			var last: int = near[dice.randi()%near.size()].place
			one.engaged = plain.actors[last]
			other.engaged = native.actors[last]
		one.contact(intent,1.0/60,false,near)
		other.jostle(n,intent)
		check(one.motion.point==other.motion.point,"where traveller %d is shoved to, %s and %s" % [n,one.motion.point,other.motion.point])
		check((one.engaged.place if one.engaged else -1)==(other.engaged.place if other.engaged else -1),"whom traveller %d fights" % n)
		check(one.player.exhausted==other.player.exhausted,"whether traveller %d has the breath for it" % n)
		var here: Vector2 = one.motion.point
		var biting := PackedInt32Array()
		for s in near:
			if s.point.distance_to(here)<s.definition.hold_off+.12:
				biting.append(s.place)
		check(biting==melee.biters(n,here),"who can bite traveller %d" % n)
		seen.shoved += int(here!=eyes[n])
		seen.fights += int(one.engaged!=null)
		seen.bites += biting.size()

func traveller(among,motion,at: Vector2,facing: Vector2):
	var f := Encounter.new(Motion.new(),false)
	f.actors = among.actors
	f.roster = among.roster
	f.motion.share_map(motion)
	f.motion.point = at
	f.player.facing = facing
	return f

# Nonsense does no harm: numbers nobody has, and nobody at all.
func wrong(melee):
	melee.stand(-5,Vector2.ONE)
	melee.know(1<<40,1,1,1,false)
	melee.muster(PackedInt32Array([-1,1<<30]))
	check(melee.look(0,14).is_empty() and melee.look(-1,14).is_empty() and melee.look(1<<40,14).is_empty(),"nobody up, nobody near")
	check(melee.settle(1<<40,Vector2.ONE,PackedInt32Array([-7,1<<30]))==Vector2.ONE,"an unknown creature goes where it likes")
	check(melee.pair(PackedInt32Array([-1,1<<30]),PackedInt32Array([-1,1<<30]),PackedVector2Array(),10).is_empty(),"no pairs of nobody")
	melee.face(99,Vector2.UP,Vector2.UP,false,-1)
	check(melee.meet(Vector2.ZERO)==-1 and melee.target()==-1 and melee.biters(99,Vector2.ZERO).is_empty(),"nobody meets a traveller who isn't there")
