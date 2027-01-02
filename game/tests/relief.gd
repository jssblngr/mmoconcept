# The lie of the land (0.41, on today's Penobay Reach since 28 December): the
# height picture, where the ground lies high and low, that water lies lowest,
# slower climbs and quicker descents, and what a height shows. That every place
# can be walked to is tests/reach.gd; stairs in houses and in the tower are
# tests/indoors.gd and tests/lighthouse.gd.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/relief.gd
extends SceneTree

const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Encounter = preload("res://encounter.gd")
const Vista = preload("res://vista.gd")
const Stream = preload("res://world/stream.gd")
const Places = preload("res://tests/places.gd")

# A steady hillside south-west of Pebblewick, 30 m long: straight up it the
# ground rises 26 to 28 m in every 100.
const FOOT := Vector2(1164,3288)
const UP := Vector2(.606043,-.795432)
const LENGTH := 30.0
const DT := 1.0/60

# Houses with one door: the middle of the floor, and of the doorway (tests/school.gd goes round inside).
const ONE_DOOR := {Vector2(1363,3949.5):Vector2(1363,3945.5),Vector2(1377.5,3951):Vector2(1379.25,3948.2)}

var failures := 0
var map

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
	map = Map.shared()
	map.ensure_all()
	picture()
	land()
	water()
	pace()
	steps()
	creatures()
	vista()
	print("Relief failures %d" % failures)
	quit(1 if failures else 0)

# A motion on the world as the server and every client have it.
func walker(at: Vector2) -> Motion:
	var m := Motion.new()
	m.index_map()
	m.point = at
	m.ensure_at(at)
	return m

# Steer straight to a point. Returns [seconds, largest change of height in one
# step, arrived].
func follow(m: Motion,to: Vector2,limit:=60.0) -> Array:
	var ticks := 0
	var jolt := 0.0
	while m.point.distance_to(to)>.35:
		var before: float = map.height(m.point)
		m.step(m.point.direction_to(to),true,DT)
		jolt = maxf(jolt,absf(map.height(m.point)-before))
		ticks += 1
		if ticks>limit*60:
			return [ticks*DT,jolt,false]
	return [ticks*DT,jolt,true]

# ------------------------------------------------------------ the picture

func picture():
	check(FileAccess.file_exists(Ground.RELIEF),"world/relief.png is there")
	var grey := Image.create(2,1,false,Image.FORMAT_RGB8)
	grey.set_pixel(0,0,Color8(51,51,51))
	grey.set_pixel(1,0,Color8(255,255,255))
	var read := Ground.relief_heights(grey)
	check(absf(read[0]-12.8)<.001 and absf(read[1]-64.0)<.001,"a picture painted in plain grey reads as grey/255 of 64 m (%.3f, %.3f)" % [read[0],read[1]])
	var fine := Ground.relief_bytes(20.123)
	var back := Image.create(1,1,false,Image.FORMAT_RGB8)
	back.set_pixel(0,0,Color8(fine.x,fine.y,fine.z))
	check(absf(Ground.relief_heights(back)[0]-20.123)<.001,"tools write heights to the millimetre")
	# Between its pixels the picture is read smoothly: never above or below the
	# sixteen about a place, and without a step from one place to the next.
	Ground.relief_reset()
	Ground.load_relief()
	var size := Ground.relief_size()
	check(size==Vector2i(960,1344),"the picture covers the region (%s)" % size)
	var outside := 0
	var step := 0.0
	for k in 4000:
		var p := Vector2(900.0+k*1.1,2100.0+k*.9)
		var h := Ground.relief_at(p.x,p.y)
		var ix := floori(p.x/Ground.RELIEF_STEP-.5)
		var iy := floori((size.y*Ground.RELIEF_STEP-p.y)/Ground.RELIEF_STEP-.5)
		var lowest := INF
		var highest := -INF
		for b in range(iy-1,iy+3):
			for a in range(ix-1,ix+3):
				lowest = minf(lowest,Ground._relief[b*size.x+a])
				highest = maxf(highest,Ground._relief[b*size.x+a])
		if h<lowest-.001 or h>highest+.001:
			outside += 1
		step = maxf(step,absf(Ground.relief_at(p.x+.05,p.y)-h))
	check(outside==0 and step<.12,"the relief is smooth between its pixels (%d outside them, %.3f m in 5 cm)" % [outside,step])

# ------------------------------------------------------------ the land

func over_tiles(scan: Callable) -> Array:
	var keys: Array = map.tiles.keys().filter(func(k): return not Ground.deep(k))
	var found := []
	found.resize(keys.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i): found[i] = scan.call(keys[i]),keys.size()))
	return found

# [lowest, highest, places looked at, over 40%, over 85%, steepest, where]
func slopes(key: Vector2i) -> Array:
	var out := [INF,-INF,0,0,0,0.0,Vector2.ZERO]
	for y in range(6,192,12):
		for x in range(6,192,12):
			var p := Map.origin(key)+Vector2(x,y)
			var h: float = map.height(p)
			out[0] = minf(out[0],h)
			out[1] = maxf(out[1],h)
			var open := true
			for q in [p,p+Vector2(2,0),p+Vector2(0,2)]:
				open = open and map.covers(q) and not map.blocked(q) and map.kind_at(q)!=Ground.DECK
			if not open:
				continue
			var slope := Vector2(map.height(p+Vector2(2,0))-h,map.height(p+Vector2(0,2))-h).length()/2.0
			out[2] += 1
			out[3] += int(slope>.4)
			out[4] += int(slope>.85)
			if slope>out[5]:
				out[5] = slope
				out[6] = p
	return out

func land():
	var all := [INF,-INF,0,0,0,0.0,Vector2.ZERO]
	for one in over_tiles(slopes):
		all[0] = minf(all[0],one[0])
		all[1] = maxf(all[1],one[1])
		for k in [2,3,4]:
			all[k] += one[k]
		if one[5]>all[5]:
			all[5] = one[5]
			all[6] = one[6]
	check(all[0]>-1.0 and all[0]<0.0,"the sea is the lowest ground (%.2f m)" % all[0])
	check(all[1]>50.0 and all[1]<=Ground.RELIEF_HIGHEST+Ground.HIGHEST+Ground.CLIFF_RISE,"the land is not flat (highest %.1f m)" % all[1])
	check(all[2]>150000,"the open ground was looked at (%d places)" % all[2])
	check(all[3]<all[2]*.005,"steep ground is rare (%d of %d places climb more than 40%%)" % [all[3],all[2]])
	check(all[4]<all[2]*.0001,"next to none is too steep to read (%d places climb more than 85%%, the steepest %.0f%% at %s)" % [all[4],all[5]*100,all[6]])
	var high := {}
	for one in [["pier",1322.5,3930],["green",1440,3936],["yard",1488,3926],["mill",1530,3990],["north farms",1494,4334],["south farms",1560,3320],
			["hive",1733,4940],["bluff",1460,5260],["lighthouse",1066,4290],["Fort Rostock",5520,4180],["Tamarak",4418,1762],["Cedarhearth",3860,6700],["Moonpool",1440,5994]]:
		high[one[0]] = map.height(Vector2(one[1],one[2]))
	check(high.pier<high.green and high.green<high.yard and high.yard<high.mill,"Pebblewick climbs from the pier to the mill (%.1f, %.1f, %.1f, %.1f)" % [high.pier,high.green,high.yard,high.mill])
	check(high["north farms"]>high.green+3 and high["south farms"]>high.green+3,"the farms lie above the village (%.1f and %.1f over %.1f)" % [high["north farms"],high["south farms"],high.green])
	check(high.bluff>high.hive+15 and high.hive>high["north farms"]+4,"the North Bluff stands over the hive, and the hive over the farms (%.1f, %.1f, %.1f)" % [high.bluff,high.hive,high["north farms"]])
	check(high.lighthouse>25,"the lighthouse stands high over the bay (%.1f)" % high.lighthouse)
	check(high.Cedarhearth>high["Fort Rostock"]+10 and high["Fort Rostock"]>high.Tamarak+8,"Cedarhearth is in the hills, Fort Rostock above its river, Tamarak by the water (%.1f, %.1f, %.1f)" % [high.Cedarhearth,high["Fort Rostock"],high.Tamarak])
	check(high.Moonpool<2,"Moonpool lies low (%.1f)" % high.Moonpool)
	print("Land: %.1f to %.1f m, %d of %d places over 40%%, %d over 85%%; %s" % [all[0],all[1],all[3],all[2],all[4],high])

# ------------------------------------------------------------ water lies low

# [shores looked at, those below their water, the worst, where]
func shores(key: Vector2i) -> Array:
	var out := [0,0,0.0,Vector2.ZERO]
	for y in range(4,192,9):
		for x in range(4,192,9):
			var p := Map.origin(key)+Vector2(x+.5,y+.5)
			if map.kind_at(p)!=Ground.WATER:
				continue
			var level: float = map.height(p)+Ground.WATER_DIP
			for k in 8:
				for reach in [6.0,14.0,30.0]:
					var q: Vector2 = p+Vector2.from_angle(k*TAU/8)*reach
					if not map.covers(q) or map.kind_at(q) in [Ground.WATER,Ground.DECK,Ground.CLIFF]:
						continue
					out[0] += 1
					var under: float = level-map.height(q)
					if under>.35+reach*.025:
						out[1] += 1
						if under>out[2]:
							out[2] = under
							out[3] = q
	return out

func water():
	var all := [0,0,0.0,Vector2.ZERO]
	for one in over_tiles(shores):
		all[0] += one[0]
		all[1] += one[1]
		if one[2]>all[2]:
			all[2] = one[2]
			all[3] = one[3]
	check(all[0]>60000,"shores were looked at (%d)" % all[0])
	# (The painted relief laps a few metres out to sea under the cliffs at
	# 788,5234 and by two coves: nobody can stand there and it does not show.)
	check(all[1]<all[0]*.0002,"no shore lies below its water (%d of %d; worst %.2f m at %s)" % [all[1],all[0],all[2],all[3]])
	# The Aroo, the Jonn and the Wend stand level with the sea all the way, and
	# the land rises from either bank. Their courses: tools/penobay/landscape.py.
	var sea: float = map.height(Vector2(1260,3928))
	for river in {"Aroo":[[1600,5920],[1790,5730],[1970,5650],[2150,5480],[2460,5360],[2780,5330],[3070,5280],[3260,5180],[3400,4820],[3650,4550],[4290,4340],[4610,4140],[4750,3840],[4660,3560],[4730,3300],[5040,2920],[5110,2570],[4930,2200],[4650,1750],[4800,1470],[5140,1300],[5460,960]],
			"Jonn":[[5130,5780],[5050,5550],[5130,5290],[4990,5060],[4670,4840],[4510,4600]]}.values():
		for at in river:
			var p := Vector2(at[0],at[1])
			check(map.kind_at(p)==Ground.WATER or not map.covers(p) or map.kind_at(p)==Ground.DECK,"the river still runs at %s" % p)
			if map.kind_at(p)==Ground.WATER:
				check(absf(map.height(p)-sea)<.1,"the river stands level with the sea at %s (%.2f against %.2f)" % [p,map.height(p),sea])
	for banks in [[Vector2(4750,3800),300],[Vector2(5050,5550),200],[Vector2(2039,3700),200]]:
		for side in [-1,1]:
			var bank: float = map.height(banks[0]+Vector2(side*banks[1],0))
			check(bank>sea+3,"the land rises from the river at %s (%.1f m)" % [banks[0],bank-sea])
	print("Shores: %d looked at, %d below their water, the worst %.2f m at %s" % all)

# ------------------------------------------------------------ pace

func pace():
	check(Motion.pace(0.0)==1.0 and Motion.pace(.025)==1.0 and Motion.pace(-.025)==1.0,"level ground and gentle rises are walked at full speed")
	check(Motion.pace(.1)<.9 and Motion.pace(.2)<Motion.pace(.1) and Motion.pace(.3)<Motion.pace(.2),"steeper is slower uphill (%.2f, %.2f, %.2f)" % [Motion.pace(.1),Motion.pace(.2),Motion.pace(.3)])
	check(Motion.pace(2.0)==Motion.CLIMB and Motion.STAIR>Motion.CLIMB,"no climb is slower than %.2f, and no built stair slower than %.2f" % [Motion.CLIMB,Motion.STAIR])
	check(Motion.pace(-.1)>1.0 and Motion.pace(-.1)<1.06 and Motion.pace(-2.0)==Motion.DESCENT,"downhill is a little faster, up to %.2f" % Motion.DESCENT)
	# On the hillside: straight up, straight down, across, and on the level.
	var top := FOOT+UP*LENGTH
	var up := walker(FOOT)
	var steepness: float = up.grade(FOOT+UP*8,UP)
	check(steepness>.2 and steepness<.35,"the hillside is as steep as it was (%.0f%%)" % [steepness*100])
	for i in 90:
		up.step(UP,true,DT)
	var down := walker(top)
	for i in 90:
		down.step(-UP,true,DT)
	var across := walker(FOOT+UP*15)
	for i in 60:
		across.step(UP.orthogonal(),true,DT)
	var flat := walker(Places.OPEN)
	for i in 90:
		flat.step(Vector2.RIGHT,true,DT)
	check(absf(flat.velocity.length()-flat.max_speed)<.25,"full speed on the level (%.2f m/s)" % flat.velocity.length())
	var expected := flat.max_speed*Motion.pace(steepness)
	check(absf(up.velocity.length()-expected)<.25 and up.velocity.length()<flat.max_speed*.65,"slower straight up the hill (%.2f m/s)" % up.velocity.length())
	check(down.velocity.length()>flat.max_speed*1.03 and down.velocity.length()<=flat.max_speed*Motion.DESCENT+.01,"a little faster straight down (%.2f m/s)" % down.velocity.length())
	check(across.velocity.length()>flat.max_speed*.95 and across.velocity.length()<flat.max_speed*1.05,"and as on the level straight across (%.2f m/s)" % across.velocity.length())
	# The same step twice gives the same place: nothing but the map decides.
	var again := walker(FOOT)
	for i in 90:
		again.step(UP,true,DT)
	check(again.point==up.point and again.velocity==up.velocity,"the same climb twice ends in the same place")
	# Releasing still coasts to rest on a slope.
	for i in 120:
		up.step(Vector2.ZERO,false,DT)
	check(up.velocity==Vector2.ZERO,"a traveller on a slope stays where they stop")
	var climb := follow(walker(FOOT),top)
	var descent := follow(walker(top),FOOT)
	check(climb[2] and descent[2] and climb[1]<.06 and descent[1]<.06,"the hill is climbed and come down without a jolt (%.2f m, %.2f m)" % [climb[1],descent[1]])
	check(descent[0]<climb[0]*.6,"coming down is much quicker than going up (%.1f s against %.1f s)" % [descent[0],climb[0]])
	print("Pace: hillside %.0f%%, up %.2f m/s, down %.2f, across %.2f, level %.2f; 30 m up in %.1f s, down in %.1f s" % [steepness*100,again.velocity.length(),down.velocity.length(),across.velocity.length(),flat.velocity.length(),climb[0],descent[0]])

# What is built to be climbed is never slower than STAIR, however steep: a
# flight in the lighthouse. And the ramps outdoors are walked over both ways.
func steps():
	var plan = map.building_at(Vector2(1066,4284))
	var flight = plan.stairs[0]
	var steep: float = plan.rise/flight.run.length()
	check(Motion.pace(steep)<Motion.STAIR,"the tower's stair is steep enough to tell (%.0f%%)" % [steep*100])
	var m := walker(flight.foot+flight.run*.05)
	m.storey = flight.low
	var slowest := INF
	for i in 400:
		if flight.distance_along(m.point)>.9:
			break
		m.step(flight.run.normalized(),true,DT)
		if flight.distance_along(m.point)>.4:
			slowest = minf(slowest,m.velocity.length())
	check(slowest>=m.max_speed*Motion.STAIR-.05 and slowest<m.max_speed*.75,"a stair is climbed at its own pace (%.2f m/s)" % slowest)
	var walked := 0
	for key in map.tiles:
		for d in map.tiles[key].data.get("ramps",[]):
			var middle := Vector2(d[0],d[1])
			var along: Vector2 = Vector2(d[4],d[5])*(d[7]+1.5)
			if middle in ONE_DOOR:
				# Nobody can walk over it, only in at the door and out again.
				middle = ONE_DOOR[middle]
				along = Vector2(0,2.2)
			for way in [1,-1]:
				var went := follow(walker(middle-along*way),middle+along*way,10.0)
				check(went[2] and went[1]<.5,"the ramp at %s is walked over (%s)" % [middle,went])
			walked += 1
	check(walked>=4,"the ramps outdoors were walked (%d)" % walked)

func creatures():
	var fight := Encounter.new(walker(Places.OPEN))
	var kind: Dictionary = Encounter.FORMS.bristleback
	var uphill = Encounter.Creature.new(kind,FOOT)
	uphill.point = FOOT
	var level = Encounter.Creature.new(kind,Places.BEAST)
	level.point = Places.BEAST
	fight.move_creature(uphill,FOOT+UP*20,1.0)
	fight.move_creature(level,Places.BEAST+Vector2(20,0),1.0)
	var climbed: float = uphill.point.distance_to(FOOT)
	var walked: float = level.point.distance_to(Places.BEAST)
	check(climbed<walked*.7 and climbed>=Motion.CLIMB-.01 and absf(walked-1.0)<.01,"creatures climb slower too (%.2f m against %.2f m)" % [climbed,walked])

# ------------------------------------------------------------ what height shows

class Fake:
	var motion = Motion.new()
	var net = null
	var stream = null
	var camera = null
	func usual() -> float:
		return 0.0

func vista():
	var v = Vista.new()
	v.map = map
	var fake := Fake.new()
	v.coast = fake
	for one in {"the village green":Vector2(1440,3934),"the malt yard":Vector2(1488,3926),"the north farms":Vector2(1494,4334),"the south farms":Vector2(1560,3320),
			"Tamarak":Vector2(4418,1762),"Fort Rostock":Vector2(5520,4180),"Cedarhearth":Vector2(3860,6700)}.values():
		var p: float = v.measure(one)
		check(p<Vista.RISE_FROM,"the camera stays as it is at %s (%.1f m above the land around)" % [one,p])
	var hill := Vector2(948,4380)
	var summit: float = v.measure(hill)
	check(summit>12.0,"the hill by the cove stands out (%.1f m above the land around)" % summit)
	fake.motion.point = hill
	for i in 60:
		v.update(hill,DT)
	check(v.lift>.1 and v.lift<1.0,"the camera begins to lift on it (%.2f)" % v.lift)
	# At the lighthouse's rail it lifts fully.
	var plan = map.building_at(Vector2(1066,4284))
	var rail: Vector2 = plan.centre+Vector2(0,-5.3)
	fake.motion.point = rail
	fake.motion.storey = plan.open
	for i in 900:
		v.update(rail,DT)
	check(v.lift==1.0 and absf(v.gaze()-Vista.GAZE)<.01 and absf(v.boom()-Vista.BOOM)<.01,"at the lighthouse's rail the camera lifts fully")
	check(Vista.GAZE<12.5,"lifted, the horizon is inside the view (gaze %.1f degrees under a %.1f degree half lens)" % [Vista.GAZE,12.5])
	# Lifted, tiles further off are asked for; the ones needed at once are not.
	var stream: Node3D = Stream.new()
	stream.coast = fake
	root.add_child(stream)
	stream.set_process(false)
	stream.update(rail)
	var near: int = stream.shown.size()
	check(near>0 and stream.asked.keys().all(func(k): return Stream.reach(rail,k)<=Stream.LOAD),"at first only what is near is loaded (%d)" % near)
	fake.stream = stream
	for i in 60:
		v.update(rail,DT)
	check(stream.far==Vista.REACH,"the lifted camera asks for tiles further off (%.0f m)" % stream.far)
	stream.update(rail)
	var further: int = stream.asked.keys().filter(func(k): return Stream.reach(rail,k)>Stream.LOAD).size()
	var sudden: int = stream.shown.keys().filter(func(k): return Stream.reach(rail,k)>Stream.LOAD).size()
	check(further>0 and sudden==0,"they load in the background (%d asked for beyond the ordinary reach, %d shown at once)" % [further,sudden])
	var took := 0
	fake.motion.storey = 0
	fake.motion.point = Vector2(1440,3934)
	while v.lift>0.0 and took<3600:
		v.update(Vector2(1440,3934),DT)
		took += 1
	check(v.lift==0.0 and v.gaze()==Vista.REST and took<900,"and it settles back in the village (%.1f s)" % [took*DT])
	stream.queue_free()
	v.free()
	print("Vista: the hill %.1f m above the land around, %d tiles near and %d further off" % [summit,near,further])
