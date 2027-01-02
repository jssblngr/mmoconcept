# Things that live there (0.39): every habit behaves as creatures.json
# describes it, variants are what the data says, dens raise the same
# variants on every peer and in every replay, creatures far from everyone
# sleep without losing their respawn clocks, and what a kill teaches fades
# with hidden combat standing, in words only.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/creatures.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Map = preload("res://world/map.gd")
const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
const Book = preload("res://wardrobe.gd")
const Protocol = preload("res://protocol.gd")
const DT := 1.0/60

var failures := 0
var motion: Motion
var map
var digits := RegEx.create_from_string("[0-9]")

# Alike on purpose: a light in the Blackspruce looks like one in the marsh.
const TWINS := {"far_wisp":"marsh_wisp","lost_wisp":"marsh_wisp"}

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	map = Map.shared()
	motion = Motion.new()
	skittish()
	territorial()
	pack()
	ambusher()
	roamer()
	long_chase()
	along_the_pier()
	sentinel()
	danger()
	variants()
	mixes()
	sleeping()
	fading()
	kill_lines()
	shared()
	payloads()
	print("Creature failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ helpers

# Only these creatures take part; the rest stay down for the whole test.
func alone(e: Encounter,keep: Array):
	e.only(keep)

# One tick with the traveller standing at p.
func tick(e: Encounter,p: Vector2):
	e.motion.point = p
	e.motion.velocity = Vector2.ZERO
	e.contact(Vector2.ZERO,DT,true)

# Numbers from JSON are floats; the game keeps whole numbers whole.
func same(a,b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a),float(b))
	return str(a)==str(b)

func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/64.0),floori(p.y/64.0))

# Back at its home and calm, within this many seconds.
func settles(e: Encounter,s,p: Vector2,seconds: float) -> bool:
	for i in int(seconds*60):
		tick(e,p)
		if not s.alert and not s.returning and s.point.distance_to(s.home)<.5:
			return true
	return false

# The open direction from a point with the longest clear run (up to reach).
func open_way(e: Encounter,from: Vector2,reach: float,crossing:=false) -> Vector2:
	var best := Vector2.ZERO
	var longest := 0.0
	for n in 16:
		var dir := Vector2.from_angle(n*TAU/16)
		var run := 0.0
		while run<reach and motion.clear_spot(from+dir*(run+1)):
			run += 1
		if crossing and tile_of(from+dir*run)==tile_of(from):
			continue
		if run>longest:
			longest = run
			best = dir
	return best

# ------------------------------------------------------------ habits

func skittish():
	var e := Encounter.new(motion)
	# A barn rat runs from a traveller who comes near...
	var s = e.at_den("RyeBarnRats")
	check(s.definition.id=="barn_rat" and s.definition.flee_radius>0,"RyeBarnRats raises barn rats, which flee")
	alone(e,[s])
	var p: Vector2 = s.point+Vector2(s.definition.flee_radius-.8,0)
	var before: float = s.point.distance_to(p)
	for i in 20:
		tick(e,p)
	check(s.point.distance_to(p)>before+.3 and not s.alert,"a barn rat runs from a traveller who comes near")
	# ...but never further than its den allows, and cornered there it turns.
	var turned := false
	for i in 900:
		var out: Vector2 = s.den.direction_to(s.point)
		if out.is_zero_approx():
			out = Vector2.RIGHT
		tick(e,s.point-out*.7)
		check(s.point.distance_to(s.den)<=s.definition.flee_leash+.25,"a barn rat stays within its flee leash")
		if s.alert:
			turned = true
			break
	check(turned and e.events.has("The barn rat turns on you."),"a cornered barn rat turns and fights")
	# The granary rat of 0.38 stays itself: it neither runs nor bites.
	var r = e.at_den("MaltYardRats")
	r.health = r.definition.health
	r.dead_time = 0
	check(r.definition.id=="rat","the malt yard keeps the plain rat")
	var spot: Vector2 = r.point+Vector2(.9,0)
	var wandered := 0.0
	for i in 240:
		tick(e,spot)
		wandered = maxf(wandered,r.point.distance_to(r.den))
	check(not r.alert and wandered<=r.definition.forage_reach+.3,"the granary rat forages on and never runs (%.2f m)" % wandered)

func territorial():
	var e := Encounter.new(motion)
	var s = e.at_den("FarmEdge")
	alone(e,[s])
	var home: Vector2 = s.home
	var way := open_way(e,home,20.0)
	tick(e,home+way*(s.definition.aggro_radius-1.5))
	check(s.alert,"a bristleback wakes for a traveller near its den")
	var start: float = s.point.distance_to(home+way*(s.definition.aggro_radius-1.5))
	for i in 30:
		tick(e,home+way*(s.definition.aggro_radius-1.5))
	check(s.point.distance_to(home+way*(s.definition.aggro_radius-1.5))<start-.5,"and chases")
	var far: Vector2 = home+way*(s.definition.leash+6)
	tick(e,far)
	check(not s.alert and s.returning,"it gives up once its quarry is beyond its leash")
	check(settles(e,s,far,20.0),"and walks home")

func pack():
	var e := Encounter.new(motion)
	var stoats: Array = e.den("SouthFarmStoats")
	check(stoats.size()==3 and stoats.all(func(x): return x.definition.habit=="pack"),"SouthFarmStoats is a pack of three")
	alone(e,stoats)
	var centre := Vector2.ZERO
	for x in stoats:
		centre += x.point/stoats.size()
	var first = stoats[0]
	var p: Vector2 = first.point+centre.direction_to(first.point)*(first.definition.aggro_radius-1.5)
	var others: Array = stoats.slice(1)
	check(others.all(func(x): return x.point.distance_to(p)>x.definition.aggro_radius),"only the first stoat is close enough to notice")
	tick(e,p)
	tick(e,p)
	check(stoats.all(func(x): return x.alert),"its den-mates join the chase")
	# A territorial den does not.
	var e2 := Encounter.new(motion)
	var pair: Array = e2.den("EastMillRats")
	alone(e2,pair)
	var mid: Vector2 = (pair[0].point+pair[1].point)/2
	var q: Vector2 = pair[0].point+mid.direction_to(pair[0].point)*(pair[0].definition.aggro_radius-.2)
	check(pair[1].point.distance_to(q)>pair[1].definition.aggro_radius,"the second mill rat is out of noticing range")
	for i in 60:
		tick(e2,q)
	check(pair[0].alert and not pair[1].alert,"territorial den-mates leave each other to it")

func ambusher():
	var e := Encounter.new(motion)
	var s = e.at_den("ShingleCrabs")
	alone(e,[s])
	var home: Vector2 = s.home
	var way := open_way(e,home,12.0)
	var start: Vector2 = s.point
	for i in 300:
		tick(e,home+way*12)
	check(s.point.distance_to(start)<.01,"a crab keeps perfectly still at its den")
	for i in 30:
		tick(e,home+way*3.0)
	check(not s.alert and Encounter.FORMS.bristleback.aggro_radius>3.0,"a crab does not notice a traveller 3 m away (a bristleback would)")
	tick(e,home+way*(s.definition.aggro_radius-.4))
	check(s.alert,"it rushes out at close range")
	var far: Vector2 = home+way*(s.definition.leash+2)
	var chased := 0.0
	for i in 20:
		tick(e,far)
		chased = maxf(chased,s.point.distance_to(home))
	check(not s.alert and chased<s.definition.leash,"its chase is short")
	check(settles(e,s,far,15.0),"and it goes back to hiding")

func roamer():
	var e := Encounter.new(motion)
	var s = e.at_den("HighStriders")
	alone(e,[s])
	check(s.round_points.size()>=5,"a strider plans a round of several stops (%d)" % s.round_points.size())
	var tiles := {}
	var farthest := 0.0
	var back := false
	for i in 60*900:
		# Someone keeps it company, near enough to keep it awake and far
		# enough not to be noticed.
		tick(e,s.point+Vector2(20,0))
		if s.alert:
			break
		tiles[tile_of(s.point)] = true
		farthest = maxf(farthest,s.point.distance_to(s.den))
		if farthest>s.definition.loop_radius*.5 and s.point.distance_to(s.den)<3:
			back = true
			break
	check(tiles.size()>=3,"a strider's round crosses several tiles (%d)" % tiles.size())
	check(farthest>=s.definition.loop_radius*.5,"it goes a long way from its den (%.0f m)" % farthest)
	check(back,"and comes back round to it")

func long_chase():
	var e := Encounter.new(motion)
	var s = e.at_den("HighStriders")
	alone(e,[s])
	var home: Vector2 = s.point
	var way := open_way(e,home,60.0,true)
	check(way!=Vector2.ZERO,"an open way out of the strider's tile")
	var p: Vector2 = home+way*3.5
	tick(e,p)
	check(s.alert,"the strider notices")
	var farthest := 0.0
	var gave_up := false
	var crossed := false
	for i in 60*30:
		# Slower than it runs, so it keeps up until its leash.
		p += way*4.6*DT
		tick(e,p)
		farthest = maxf(farthest,s.point.distance_to(s.home))
		crossed = crossed or tile_of(s.point)!=tile_of(home)
		if not s.alert:
			gave_up = true
			break
	check(farthest>30.0,"a strider chases a long way (%.0f m)" % farthest)
	check(gave_up and farthest<=s.definition.leash+2,"but not forever (%.0f m, leash %.0f)" % [farthest,s.definition.leash])
	check(crossed,"the chase crosses a tile edge")
	check(settles(e,s,p,60.0),"and it walks back home")
	# A bristleback's chase is short by comparison.
	var e2 := Encounter.new(motion)
	var b = e2.at_den("FarmEdge")
	alone(e2,[b])
	var bway := open_way(e2,b.home,30.0)
	var q: Vector2 = b.home+bway*3.0
	var reach := 0.0
	for i in 60*20:
		q += bway*2.2*DT
		tick(e2,q)
		reach = maxf(reach,b.point.distance_to(b.home))
		if i>10 and not b.alert:
			break
	check(reach<=b.definition.leash+1 and reach<farthest/2,"a bristleback gives up far sooner (%.0f m)" % reach)

# The original Tollboard Bridge has gone. Use the West Pier to test the
# pursuit and return along a narrow deck, with water on both sides.
func along_the_pier():
	var e := Encounter.new(motion)
	var h = e.at_den("HoltEast")
	check(h.definition.habit=="pack","HoltEast raises hounds")
	alone(e,[h])
	var home := Vector2(1332,3928)
	check(motion.clear_spot(home),"open pier approach")
	h.home = home
	h.den = home
	h.habitat = home
	h.point = home
	h.reset_patrol()
	var p: Vector2 = home+Vector2.LEFT*3
	tick(e,p)
	check(h.alert,"the hound notices")
	var offshore := false
	var wet := false
	for i in 60*12:
		p = p.move_toward(Vector2(1295,3928),4.4*DT)
		tick(e,p)
		offshore = offshore or h.point.x<1318
		wet = wet or map.blocked(h.point)
		if not h.alert:
			break
	check(offshore,"the hound follows onto the pier")
	# Gone by boat: it follows nobody it cannot see (0.77, it used to tire sooner).
	p = home+Vector2.LEFT*200
	for i in 60*90:
		tick(e,p)
		wet = wet or map.blocked(h.point)
		if not h.alert and not h.returning and h.point.distance_to(home)<.5:
			break
	check(not wet,"it never walks through the water")
	check(h.point.distance_to(home)<.5,"and finds its way home (%s, home %s)" % [h.point,home])

func sentinel():
	var e := Encounter.new(motion)
	var s = e.at_den("FordGuard")
	check(s.definition.habit=="sentinel","FordGuard is a sentinel")
	alone(e,[s])
	var home: Vector2 = s.home
	var way := open_way(e,home,12.0)
	var watcher: Vector2 = home+way*(s.definition.watch_radius-2)
	var start: Vector2 = s.point
	for i in 60:
		tick(e,watcher)
	check(not s.alert and s.point.distance_to(start)<.01,"a mossback does not move for a traveller watching it")
	check(s.facing.dot(s.point.direction_to(watcher))>.95,"but turns to face them")
	tick(e,home+way*(s.definition.aggro_radius-.5))
	check(s.alert,"it wakes up close")
	var far: Vector2 = home+way*(s.definition.leash+3)
	var strayed := 0.0
	for i in 600:
		tick(e,far)
		strayed = maxf(strayed,s.point.distance_to(home))
	check(strayed<=s.definition.leash+.5,"it guards its spot and does not chase far (%.1f m)" % strayed)
	check(settles(e,s,far,20.0),"and settles back")

# ------------------------------------------------------------ danger

# Fight the nearest of these until one side is down or time runs out.
# Returns seconds until the traveller fell (INF if they did not).
func brawl(e: Encounter,foes: Array,seconds: float) -> float:
	for i in int(seconds*60):
		var target = null
		for f in foes:
			if f.health>0 and (target==null or f.point.distance_to(e.motion.point)<target.point.distance_to(e.motion.point)):
				target = f
		if target==null:
			return INF
		e.step(e.motion.point.direction_to(target.point),true,DT)
		if e.player.health<=0:
			return i/60.0
	return INF

func danger():
	# Town: a new traveller alone clears a rat yard without coming to harm.
	var e := Encounter.new(motion)
	var book := Book.new()
	book.bind(e)
	var rats: Array = e.den("MaltYardRats")
	alone(e,rats)
	e.motion.point = motion.resume(rats[0].home+Vector2(-2,0))
	check(brawl(e,rats,90.0)==INF and rats.all(func(r): return r.health==0) and e.player.health==e.player.vitality,"a new traveller clears the malt yard unharmed")
	# The forest: a lone new traveller falls quickly to a pack of hounds.
	e = Encounter.new(motion)
	book = Book.new()
	book.bind(e)
	var hounds: Array = e.den("HoltEast")
	alone(e,hounds)
	e.motion.point = motion.resume(hounds[0].home+Vector2(-6,0))
	var fell := brawl(e,hounds,90.0)
	check(fell<45.0 and hounds.any(func(h): return h.health>0),"a lone new traveller falls quickly in Gloamholt (%.0f s)" % fell)
	print("A new traveller alone against the Holt hounds falls after %.1f s, %d of 3 still standing" % [fell,hounds.filter(func(h): return h.health>0).size()])
	# The elder mossback is beyond anyone today: even a traveller at 0.38's
	# old cap, alone, falls before it does.
	e = Encounter.new(motion)
	book = Book.new()
	book.profession = "Fighter"
	book.lessons["Fitness"] = Training.threshold(7)
	book.lessons["Vanguard"] = Training.threshold(7)
	book.bind(e)
	e.player.health = e.player.vitality
	var elder = e.at_den("ElderMossback")
	alone(e,[elder])
	e.motion.point = motion.resume(elder.home+Vector2(-3,0))
	fell = brawl(e,[elder],180.0)
	check(fell<INF and elder.health>0,"the elder mossback outlasts a veteran alone (fell after %.0f s, %d of %d left)" % [fell,elder.health,elder.definition.health])
	print("A veteran alone against the elder mossback falls after %.1f s with %d of its %d hits left" % [fell,elder.health,elder.definition.health])

# ------------------------------------------------------------ variants

# The small animals of the Upper Lakes come in one coat each (lake_life.gd).
const ALIKE := ["loon","beaver","otter","camp_jay"]

func variants():
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/creatures.json"))
	var names: Dictionary = Content.names().creatures
	var habits: Dictionary = raw.habits
	var total := 0
	check(raw.creatures.size()==38,"thirty-eight kinds (%d)" % raw.creatures.size())
	for kind_id in raw.creatures:
		var kind: Dictionary = raw.creatures[kind_id]
		var ids: Array = kind.variants.keys()
		# A hive is a people of its own: nine castes of redjaw (0.49).
		# One look for what passes for a stone: two would be a way to tell them apart (shun.gd).
		check(ids.size()==9 if kind_id=="redjaw" else ids.size()>=2 and ids.size()<=5 or kind.habit in ["shunner","torchmoth","ashamed","bailiff"] or kind_id in ALIKE,"%s has two to five variants" % kind_id)
		var first: Dictionary = Encounter.FORMS[ids[0]]
		for v in ids:
			total += 1
			var data: Dictionary = kind.variants[v]
			var f: Dictionary = Encounter.FORMS[v]
			check(f.kind==kind_id and f.name==names[v],"%s is a %s called %s" % [v,kind_id,names[v]])
			check(not digits.search(f.name),"%s's name has no numbers" % v)
			for key in data:
				if key in ["weight","tint","scale","tempers"]:
					continue
				check(same(f[key],data[key]),"%s: %s is %s as the data says" % [v,key,data[key]])
			for key in kind:
				if key in ["variants","radius","hold_off","tempers"] or data.has(key):
					continue
				check(same(f[key],kind[key]),"%s keeps its kind's %s" % [v,key])
			check(is_equal_approx(f.radius,kind.radius*data.scale) and is_equal_approx(f.hold_off,kind.hold_off*data.scale),"%s's size scales its body" % v)
			if TWINS.has(v):
				var twin: Dictionary = kind.variants[TWINS[v]]
				check(data.tint==twin.tint and data.scale==twin.scale and f.lesson==first.lesson and f.xp==first.xp,"nobody can tell %s from %s by eye" % [v,TWINS[v]])
			elif v!=ids[0]:
				# Learnable by eye: a different coat or a clearly different size,
				check(Color(data.tint).to_rgba32()!=Color(kind.variants[ids[0]].tint).to_rgba32() or absf(data.scale-kind.variants[ids[0]].scale)>=.15,"%s looks different from the %s" % [v,ids[0]])
				# and one behavioural tell beyond how hard it hits.
				var tells: Array = habits[kind.habit].settings.keys().filter(func(k): return not k in ["damage","guard_reduction"] and data.has(k) and not same(data[k],first[k]))
				check(not tells.is_empty(),"%s behaves differently from the %s in a way you can see" % [v,ids[0]])
				check(f.lesson>first.lesson and f.xp>first.xp,"%s teaches more than the %s" % [v,ids[0]])
		for a in ids:
			for b in ids:
				if a<b and TWINS.get(a,a)!=TWINS.get(b,b):
					var ca := Color(kind.variants[a].tint)
					var cb := Color(kind.variants[b].tint)
					var apart: float = Vector3(ca.r-cb.r,ca.g-cb.g,ca.b-cb.b).length()
					check(apart>.15 or absf(kind.variants[a].scale-kind.variants[b].scale)>=.15,"%s and %s are told apart by eye" % [a,b])
	check(total==98,"98 distinct creatures (%d)" % total)

func mixes():
	var a := Encounter.new(motion)
	var b := Encounter.new(motion)
	check(a.actors.size()==b.actors.size() and range(a.actors.size()).all(func(i): return a.actors[i].form==b.actors[i].form),"every peer raises the same variants")
	for e in [a,b]:
		for round in 5:
			e.populate()
	check(range(a.actors.size()).all(func(i): return a.actors[i].form==b.actors[i].form and a.actors[i].generation==b.actors[i].generation),"and the same again after five returns")
	# A den naming one variant raises only that one.
	var pale = a.at_den("HighNorth")
	var only := true
	for i in 200:
		a.place_creature(pale)
		only = only and pale.definition.id=="pale_bristleback"
	check(only,"HighNorth raises only pale bristlebacks")
	# A weighted den raises its mix in proportion: rat 2, barn rat 1.
	var granary: Array = a.den("MaltYardRats")
	var barn := 0
	var n := 0
	for s in granary:
		s.mix = Encounter.den_mix(Encounter.KINDS.rat,"rat: 2, barn_rat: 1")
		for i in 1000:
			a.place_creature(s)
			n += 1
			if s.definition.id=="barn_rat":
				barn += 1
	var share: float = float(barn)/n
	check(share>.28 and share<.39,"the granary raises about one barn rat in three (%.3f)" % share)
	# The variant roll touches neither the spawn nor the combat dice.
	var spawn_state = a.spawn_rng.state
	var combat_state = a.rng.state
	a.choose_form(pale)
	check(a.spawn_rng.state==spawn_state and a.rng.state==combat_state,"choosing a variant rolls no shared dice")
	# The server's world raises the same as a solo encounter.
	var w := World.new(Motion.new())
	var c := Encounter.new(motion)
	c.spawn_rng.seed = w.habitat.spawn_rng.seed
	check(range(c.actors.size()).all(func(i): return c.actors[i].id==w.habitat.actors[i].id),"server and solo list the same creatures")

# ------------------------------------------------------------ sleeping

func sleeping():
	var w := World.new(Motion.new())
	check(w.join("Ash",2)=="","join")
	var g = w.people.Ash
	var font: Vector2 = map.font_point()
	g.fight.motion.point = font
	w.step()
	var wrong := 0
	for s in w.habitat.actors:
		if s.health>0 and s.asleep!=(s.point.distance_to(font)>Encounter.SLEEP):
			wrong += 1
	check(wrong==0,"creatures sleep exactly when everyone is beyond %d m (%d wrong)" % [Encounter.SLEEP,wrong])
	var sleepers: int = w.habitat.actors.filter(func(s): return s.asleep).size()
	check(sleepers>w.habitat.actors.size()*3/4,"most of the region sleeps around the font (%d of %d)" % [sleepers,w.habitat.actors.size()])
	# Walk up to a far den: its creatures wake on the next tick.
	var far = w.habitat.at_den("GloamHounds")
	check(far.asleep,"the gloam hounds sleep while the traveller is at the font")
	g.fight.motion.point = motion.resume(far.point+Vector2(-20,0))
	w.step()
	check(not far.asleep,"and wake as soon as someone comes within reach")
	# Respawn clocks run the same asleep or awake.
	# Nothing lives within reach of the font itself, so stand by the malt yard.
	var near = w.habitat.at_den("MaltYardRats")
	font = near.point+Vector2(3,0)
	g.fight.motion.point = font
	var away = w.habitat.at_den("CoveCrabs")
	check(near.point.distance_to(font)<Encounter.SLEEP and away.point.distance_to(font)>Encounter.SLEEP,"one creature near the traveller, one far")
	var due := {}
	for s in [near,away]:
		s.health = 0
		s.dead_time = 0
		due[s] = -1
	for i in 60*120:
		w.step()
		for s in [near,away]:
			if due[s]<0 and s.health>0:
				due[s] = i+1
	for s in [near,away]:
		var expected: int = ceili(s.definition.respawn*60-1e-6)
		check(absi(due[s]-expected)<=1,"%s back on time (%d ticks, expected %d)" % [s.definition.id,due[s],expected])
	check(away.asleep,"and the far one goes straight back to sleep")
	# With nobody in the world, everything sleeps.
	w.leave("Ash")
	for i in 3:
		w.step()
	check(w.habitat.actors.all(func(s): return s.health<=0 or s.asleep),"an empty world sleeps")
	# Seeded replays stay reproducible across waking and sleeping.
	check(trace(7)==trace(7),"two seeded runs over the same route agree")

func trace(seed: int) -> String:
	var w := World.new(Motion.new())
	w.habitat.spawn_rng.seed = seed
	w.habitat.populate()
	w.join("Ash",2)
	var g = w.people.Ash
	g.fight.rng.seed = seed
	g.fight.motion.point = map.font_point()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for i in 60*40:
		w.steer(g,i+1,Vector2.RIGHT.rotated(sin(i*.01)*.6),true)
		w.step()
		if i%30==0:
			ctx.update(var_to_bytes(w.snapshot()))
	return ctx.finish().hex_encode()

# ------------------------------------------------------------ teaching

func standing_of(skills: Dictionary) -> Book:
	var book := Book.new()
	for skill in skills:
		book.lessons[skill] = Training.threshold(skills[skill])
	return book

func fading():
	var rule: Dictionary = Training.STANDING
	var bristle: Dictionary = Encounter.FORMS.bristleback
	var fresh := Book.new()
	var full: int = fresh.gain_for(bristle)
	check(full>=bristle.xp and full<=roundi(bristle.xp*(1+rule.above_most)),"a fresh traveller learns a bristleback's full amount, a little more for one above them (%d)" % full)
	check(is_equal_approx(Training.teaching(5.0,5.0),1.0),"full at its level")
	var mid := Training.teaching(5.0+rule.fade_over/2,5.0)
	check(mid>0 and mid<1,"fading just beyond it (%.2f)" % mid)
	check(Training.teaching(5.0+rule.fade_over,5.0)==0.0 and Training.teaching(30.0,5.0)==0.0,"nothing at a clear gap")
	var last := INF
	var smooth := true
	for i in 200:
		var t := Training.teaching(i*.1,5.0)
		smooth = smooth and t<=last+1e-9 and (last==INF or last-t<.05)
		last = t
	check(smooth,"never rising as standing grows, and without a cliff")
	check(is_equal_approx(Training.teaching(0.0,40.0),1+rule.above_most),"the bonus for a creature far above is capped")
	# Builds outgrow creatures at different rates: attack skills count fully,
	# guarding skills partly, healing little.
	var fighter := standing_of({"Fitness":5})
	var guard := standing_of({"Poise":5})
	var healer := standing_of({"Renewal":5})
	check(fighter.standing()>guard.standing() and guard.standing()>healer.standing(),"standing: fighter %.1f, guard %.1f, healer %.1f" % [fighter.standing(),guard.standing(),healer.standing()])
	var stoat: Dictionary = Encounter.FORMS.reed_stoat
	check(fighter.gain_for(stoat)<guard.gain_for(stoat) and guard.gain_for(stoat)<=healer.gain_for(stoat),"a reed stoat teaches the fighter least and the healer most (%d, %d, %d)" % [fighter.gain_for(stoat),guard.gain_for(stoat),healer.gain_for(stoat)])
	# Saved experience counts too: hoarding cannot dodge the rule.
	var hoarder := Book.new()
	hoarder.reserve = 8*Training.threshold(5)
	check(hoarder.gain_for(Encounter.FORMS.rat)==0,"unspent experience counts toward standing")
	# The old cap of 0.38 (bristlebacks stopped teaching at 2400 practice):
	# a traveller there still has creatures to learn from, and the region's
	# strongest is still beyond them: the practical ceiling until more land.
	var veteran := standing_of({"Fitness":7,"Vanguard":7})
	var teachers: Array = Encounter.FORMS.values().filter(func(f): return veteran.gain_for(f)>=f.xp)
	var learning: Array = Encounter.FORMS.values().filter(func(f): return veteran.gain_for(f)>0)
	check(teachers.size()>=2 and learning.size()>=3,"a traveller at the old cap still learns from %d variants, %d in full" % [learning.size(),teachers.size()])
	var strongest: Dictionary = Encounter.FORMS.values().reduce(func(a,b): return a if a.lesson>=b.lesson else b)
	var queen: Dictionary = Encounter.FORMS.redjaw_queen
	check(queen.lesson>veteran.standing()+rule.fade_over,"the Redjaw Queen stands beyond anyone alone today")
	# The creator raised the four hardest animals to stand with her (0.56).
	check(strongest.id in ["old_marrow","elder_mossback"],"Old Marrow and the elder mossback top the scale, not the "+strongest.id)
	check(Encounter.FORMS.old_bear.lesson==queen.lesson and Encounter.FORMS.bull_moose.lesson==queen.lesson,"an old bear and a bull moose are as hard to hit as the Queen")
	# Experience is never lost or created by the rule: practice still counts it.
	var before: int = fresh.practice
	var got: int = fresh.learn(bristle)
	check(fresh.practice==before+got and got==full,"practice records what was learned")

func kill_lines():
	var lines: Dictionary = Content.data("creatures").kill_lines
	var e := Encounter.new(motion)
	var book := Book.new()
	book.bind(e)
	var s = e.at_den("FarmEdge")
	alone(e,[s])
	var expect := {"defeat":0.0,"little":s.definition.lesson+Training.STANDING.fade_over*.7,"slaughter":s.definition.lesson+Training.STANDING.fade_over+.5}
	for key in expect:
		# Whole ranks of one full-weight skill, the nearest to that standing.
		book.lessons["Force"] = Training.threshold(roundi(Training.STANDING.knee*(exp(expect[key]/Training.STANDING.scale)-1)))
		var want: String = lines[key].format({"name":s.definition.name})
		check(book.kill_line(s.definition)==want,"%s at standing %.1f: %s (got %s)" % [key,book.standing(),want,book.kill_line(s.definition)])
		check(not digits.search(want),"the %s line has no numbers" % key)
		# The real blow says it.
		s.health = 1
		s.dead_time = 0
		e.player.health = 100
		e.player.miss = 0
		e.player.hand = 99
		e.player.cooldown = 0
		e.player.balance = e.player.capacity
		e.player.exhausted = false
		e.engaged = s
		e.strike()
		check(s.health==0 and e.events.back()==want,"the killing blow says: %s" % want)

# ------------------------------------------------------------ sharing

func ready_world() -> World:
	var w := World.new(Motion.new(),"user://creatures-test")
	for who in ["Mara","Kit","Wren","Thorn","Hale"]:
		w.join(who,w.people.size()+2)
	for i in 13:
		w.step()
	return w

func shared():
	var w := ready_world()
	var s = w.sharing
	var mara = w.people.Mara.book
	var kit = w.people.Kit.book
	var hale = w.people.Hale.book
	# A veteran's share only reaches as far as the creature teaches the
	# companion. Bristlebacks teach a veteran nothing, so nothing is shared.
	mara.reserve = 8*Training.threshold(30)
	s.share("Mara","Kit")
	var bristle: Dictionary = Encounter.FORMS.bristleback
	var kit_before: int = kit.practice
	check(mara.gain_for(bristle)==0 and s.divert("Mara",bristle,mara.gain_for(bristle))==0 and kit.practice==kit_before,"a veteran slaughtering bristlebacks shares nothing")
	# What still teaches the veteran stands far above a newcomer: little or
	# nothing reaches them, so a newcomer cannot be carried.
	var gloam: Dictionary = Encounter.FORMS.gloam_hound
	var gain: int = mara.gain_for(gloam)
	check(gain>0,"a gloam hound still teaches the veteran")
	var kept: int = s.divert("Mara",gloam,gain)
	check(kit.practice==kit_before and kept==gain,"none of it reaches a newcomer (lesson %.1f above them)" % (gloam.lesson-kit.standing()))
	var moss: Dictionary = Encounter.FORMS.mossback
	hale.reserve = 8*Training.threshold(6)
	for i in 13:
		w.step()
	s.share("Mara","Hale")
	check(kit.share_of(moss)<hale.share_of(moss),"a companion nearer the creature gets more of a share than a newcomer (%.2f < %.2f)" % [kit.share_of(moss),hale.share_of(moss)])
	# A Healer who never lands a blow learns in a group through a share, and
	# any departure debt is paid from it first.
	var thorn = w.people.Thorn.book
	var wren = w.people.Wren.book
	wren.profession = "Healer"
	wren.debt = 2
	s.share("Thorn","Wren")
	var fresh_gain: int = thorn.gain_for(bristle)
	var wren_before: int = wren.practice
	kept = s.divert("Thorn",bristle,fresh_gain)
	var given: int = fresh_gain-kept
	check(given>=4 and wren.debt==0 and wren.practice==wren_before+given-2,"a healer's share pays their debt first, then teaches (%d shared)" % given)
	check(thorn.learn(bristle,kept)==kept,"the fighter keeps the rest")

# ------------------------------------------------------------ payloads

# What actually goes to a client after a kill: the record and log (as
# server/host.gd sends them) and the snapshot, encoded as on the wire.
func payloads():
	var w := World.new(Motion.new(),"user://creatures-payloads")
	w.join("Ash",2)
	var g = w.people.Ash
	var s = w.habitat.at_den("FarmEdge")
	g.fight.motion.point = s.point+Vector2.LEFT*1.2
	g.book.reserve = 8*Training.threshold(20)
	s.contributors["Ash"] = w.tick
	s.health = 1
	g.fight.player.miss = 0
	g.fight.player.hand = 99
	g.fight.player.cooldown = 0
	g.fight.engaged = s
	g.fight.player.facing = Vector2.RIGHT
	g.fight.strike("Ash",w.tick)
	w.award(s,g)
	var record: PackedByteArray = Protocol.message(Protocol.S_RECORD,[g.book.view(),g.fight.events,{},""])
	check(record[0]==Protocol.S_RECORD,"a record message")
	var back = Protocol.read_message(record)
	var events: Array = back[1]
	check(events.has("You slaughter the bristleback."),"the client is told it was slaughtered (%s)" % [events])
	check(events.all(func(line): return not digits.search(line)),"no numbers in the log a client receives")
	var sent: Dictionary = back[0]
	for hidden in ["standing","lesson","debt","teaching","threshold"]:
		check(not sent.has(hidden),"the record a client receives has no %s" % hidden)
	# One picture, sent and as it arrives. To take one settles whoever comes into view, so
	# a second can have somebody more in it, at the very edge.
	var seen: Array = w.snapshot(g)
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(seen,w.habitat.actors),w.habitat.actors)
	var beasts: PackedFloat32Array = frame[2]
	var width: int = Encounter.Creature.WIDTH
	var counts := true
	for i in w.habitat.actors.size():
		var alive: float = beasts[i*width+4]
		counts = counts and (alive==0.0 or alive==1.0)
	check(counts,"a snapshot says only whether each creature stands, never how many hits it has left")
	# Packed small (0.56), and still what was seen.
	var near := 0.0
	for i in seen[11]:
		check(beasts[i*width]==seen[2][i*width] and beasts[i*width+1]==seen[2][i*width+1] and beasts[i*width+5]==seen[2][i*width+5],"where it is and what it is about arrive exactly")
		for k in [2,3,6,7,8,9,10]:
			near = maxf(near,absf(beasts[i*width+k]-seen[2][i*width+k]))
	check(seen[11].size()>0 and near<.002,"and the rest to a thousandth (%d creatures, %.4f)" % [seen[11].size(),near])
	check(beasts.size()==w.habitat.actors.size()*width and width==11,"a snapshot carries nothing else about creatures")
