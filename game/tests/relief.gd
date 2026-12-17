# 0.41 Verticality: the lie of the land, slower climbs and quicker
# descents, stairs, the Lookout and what its height shows.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/relief.gd
extends SceneTree

const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Encounter = preload("res://encounter.gd")
const Vista = preload("res://vista.gd")
const Stream = preload("res://world/stream.gd")

const LOOKOUT := Vector2(800,800)
const DT := 1.0/60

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
	picture()
	land()
	water()
	pace()
	trail()
	stairs()
	creatures()
	vista()
	print("Relief failures %d" % failures)
	quit(1 if failures else 0)

# A motion on the world as the server and every client have it.
func walker(at: Vector2) -> Motion:
	var m := Motion.new()
	m.index_map()
	m.point = at
	return m

# Steer toward each point in turn. Returns [seconds, largest change of
# height in one step, arrived].
func follow(m: Motion,points: Array,limit:=120.0) -> Array:
	var ticks := 0
	var jolt := 0.0
	for to in points:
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
	# The smooth reading never leaves the range of the pixels around it.
	Ground.relief_reset()
	var worst := 0.0
	for k in 400:
		var p := Vector2(37.0+k*2.9,1180.0-k*2.7)
		var around := []
		for dy in [-8,-4,0,4,8]:
			for dx in [-8,-4,0,4,8]:
				around.append(Ground.relief_at(floorf((p.x+dx)/4)*4+2,floorf((p.y+dy)/4)*4+2))
		var h := Ground.relief_at(p.x,p.y)
		worst = maxf(worst,maxf(h-around.max(),around.min()-h))
	check(worst<.6,"the relief is smooth between its pixels (overshoot %.3f m)" % worst)

# ------------------------------------------------------------ the land

func land():
	var lowest := INF
	var highest := -INF
	var steepest := 0.0
	var steep_at := Vector2.ZERO
	var open := 0
	var steep := 0
	for y in range(8,1216,8):
		for x in range(8,1216,8):
			var p := Vector2(x,y)
			var h: float = map.height(p)
			lowest = minf(lowest,h)
			highest = maxf(highest,h)
			if map.blocked(p) or map.blocked(p+Vector2(2,0)) or map.blocked(p+Vector2(0,2)) or map.kind_at(p+Vector2(2,0))==Ground.DECK:
				continue
			var slope := Vector2(map.height(p+Vector2(2,0))-h,map.height(p+Vector2(0,2))-h).length()/2.0
			open += 1
			if slope>.4:
				steep += 1
			if slope>steepest and p.distance_to(LOOKOUT)>14:
				steepest = slope
				steep_at = p
	check(lowest>-1.0 and lowest<0.0,"the sea is the lowest ground (%.2f m)" % lowest)
	check(highest>40.0 and highest<=Ground.RELIEF_HIGHEST+Ground.HIGHEST+Ground.CLIFF_RISE,"the land is not flat (highest %.1f m)" % highest)
	check(steepest<.85,"no open ground is too steep to read (steepest %.0f%% at %s)" % [steepest*100,steep_at])
	check(float(steep)/open<.03,"steep ground is rare (%.1f%% of open ground climbs more than 40%%)" % [100.0*steep/open])
	var square: float = map.height(Vector2(300,608))
	var gate: float = map.height(Vector2(470,608))
	var farms: float = map.height(Vector2(560,608))
	var reeds: float = map.height(Vector2(800,352))
	var sward: float = map.height(Vector2(736,864))
	var top: float = map.height(LOOKOUT+Vector2(-9,-9))
	var forest: float = map.height(Vector2(1064,613))
	var river: float = map.height(Vector2(932,500))
	check(square>2.0 and square<gate and gate<farms,"the town climbs from the quay: square %.1f, East Gate %.1f, Lowfold %.1f" % [square,gate,farms])
	check(sward>reeds+7.0,"the Highsward stands above the Reedsward (%.1f over %.1f)" % [sward,reeds])
	check(top>sward+15.0,"the Lookout stands above the Highsward (%.1f over %.1f)" % [top,sward])
	# North of the road the Wend runs between the Highsward and the
	# Gloamholt; south of it the Reedsward is its flood plain.
	var gorge: float = map.height(Vector2(942,700))
	var west: float = map.height(Vector2(865,700))
	var east: float = map.height(Vector2(1020,700))
	check(forest>river+8.0 and west>gorge+8.0 and east>gorge+4.0,"the Wend runs in a valley (river %.1f between %.1f and %.1f; Gloamholt %.1f)" % [gorge,west,east,forest])
	check(absf(reeds-river)<2.0,"the Reedsward is the river's flood plain (%.1f beside %.1f)" % [reeds,river])
	print("Land: %.1f to %.1f m; square %.1f, East Gate %.1f, Lowfold %.1f, Reedsward %.1f, Highsward %.1f, Lookout %.1f, Wend %.1f, Gloamholt %.1f; steepest open ground %.0f%% at %s, %.1f%% over 40%%" % [lowest,highest,square,gate,farms,reeds,sward,top,river,forest,steepest*100,steep_at,100.0*steep/open])

# ------------------------------------------------------------ water lies low

func water():
	var shores := 0
	var below := 0
	var worst := 0.0
	var worst_at := Vector2.ZERO
	# (Not the last metres under the cliffs that close the region, where
	# the tiles' own pictures lift the river's ends.)
	for y in range(143,1080,5):
		for x in range(3,1216,5):
			var p := Vector2(x,y)
			if map.kind_at(p)!=Ground.WATER:
				continue
			var level: float = map.height(p)+Ground.WATER_DIP
			for k in 8:
				for reach in [6.0,14.0,30.0]:
					var q: Vector2 = p+Vector2.from_angle(k*TAU/8)*reach
					if not map.covers(q) or map.kind_at(q)==Ground.WATER or map.kind_at(q)==Ground.DECK or map.kind_at(q)==Ground.CLIFF:
						continue
					shores += 1
					var under: float = level-map.height(q)
					# (The river falls about 2 m in 100, so the water
					# upstream of a bank stands a little above it.)
					if under>.35+reach*.025:
						below += 1
						if under>worst:
							worst = under
							worst_at = q
	check(shores>2000,"shores were looked at (%d)" % shores)
	# (A sample or two at a stream's mouth on the beach is let pass.)
	check(below<=3 and worst<1.0,"no shore lies below its water (%d of %d; worst %.2f m at %s)" % [below,shores,worst,worst_at])
	# The Wend runs downhill southward, gently, and never steps.
	var levels := []
	for y in range(150,1080,10):
		var low := INF
		for x in range(900,965):
			var p := Vector2(x,y)
			if map.kind_at(p)==Ground.WATER and map.kind_at(p+Vector2(1.5,0))==Ground.WATER and map.kind_at(p-Vector2(1.5,0))==Ground.WATER:
				low = minf(low,map.height(p))
		if low<INF:
			levels.append(low)
	var uphill := 0.0
	var step := 0.0
	for k in levels.size()-1:
		uphill = maxf(uphill,levels[k]-levels[k+1])
		step = maxf(step,absf(levels[k+1]-levels[k]))
	check(levels.size()>60 and uphill<.3 and step<.6 and levels[-1]-levels[0]<8.0,"the Wend runs gently downhill to the south (%.2f m in the north, %.2f m in the south; largest step %.2f m)" % [levels[-1],levels[0],step])
	# The bridge still meets its banks.
	var deck: float = map.height(Vector2(932,608))
	check(absf(deck-map.height(Vector2(918,608)))<.2 and absf(deck-map.height(Vector2(946,608)))<.2,"Tollboard Bridge meets both banks")

# ------------------------------------------------------------ pace

func pace():
	check(Motion.pace(0.0)==1.0 and Motion.pace(.025)==1.0 and Motion.pace(-.025)==1.0,"level ground and gentle rises are walked at full speed")
	check(Motion.pace(.1)<.9 and Motion.pace(.2)<Motion.pace(.1) and Motion.pace(.3)<Motion.pace(.2),"steeper is slower uphill (%.2f, %.2f, %.2f)" % [Motion.pace(.1),Motion.pace(.2),Motion.pace(.3)])
	check(Motion.pace(2.0)==Motion.CLIMB and Motion.STAIR>Motion.CLIMB,"no climb is slower than %.2f, and no built stair slower than %.2f" % [Motion.CLIMB,Motion.STAIR])
	check(Motion.pace(-.1)>1.0 and Motion.pace(-.1)<1.06 and Motion.pace(-2.0)==Motion.DESCENT,"downhill is a little faster, up to %.2f" % Motion.DESCENT)
	# On the Lookout's west side: straight up, straight down, and across.
	var side := LOOKOUT+Vector2(60,0)
	var up := walker(side)
	var steepness: float = up.grade(side,Vector2.LEFT)
	for i in 90:
		up.step(Vector2.LEFT,true,DT)
	var down := walker(LOOKOUT+Vector2(40,0))
	for i in 90:
		down.step(Vector2.RIGHT,true,DT)
	var flat := walker(Vector2(300,600))
	for i in 90:
		flat.step(Vector2.RIGHT,true,DT)
	check(steepness>.15,"the hillside is steep there (%.0f%%)" % [steepness*100])
	check(absf(flat.velocity.length()-flat.max_speed)<.25,"full speed on the square (%.2f m/s)" % flat.velocity.length())
	check(up.velocity.length()<flat.max_speed*.8 and up.velocity.length()>flat.max_speed*Motion.CLIMB-.01,"slower straight up the hill (%.2f m/s)" % up.velocity.length())
	check(down.velocity.length()>flat.max_speed*1.03 and down.velocity.length()<=flat.max_speed*Motion.DESCENT+.01,"a little faster straight down (%.2f m/s)" % down.velocity.length())
	# The same step twice gives the same place: nothing but the map decides.
	var again := walker(side)
	for i in 90:
		again.step(Vector2.LEFT,true,DT)
	check(again.point==up.point and again.velocity==up.velocity,"the same climb twice ends in the same place")
	# Releasing still coasts to rest on a slope.
	for i in 120:
		up.step(Vector2.ZERO,false,DT)
	check(up.velocity==Vector2.ZERO,"a traveller on a slope stays where they stop")
	print("Pace: hillside %.0f%%, up %.2f m/s, down %.2f m/s, level %.2f m/s" % [steepness*100,again.velocity.length(),down.velocity.length(),flat.velocity.length()])

# ------------------------------------------------------------ the Lookout

# As tools/west/relief.gd laid it.
func trail_points() -> Array:
	var points := [Vector2(LOOKOUT.x+10,612),LOOKOUT+Vector2(10,-94)]
	for k in 61:
		var t := k/60.0
		points.append(LOOKOUT+Vector2.from_angle(deg_to_rad(-90.0+130.0*t))*lerpf(86.0,13.0,t))
	return points

func trail():
	var points := trail_points()
	var earth := 0
	for p in points:
		if map.kind_at(p)==Ground.EARTH:
			earth += 1
	check(earth>=points.size()-4,"the trail is painted from the East Road to the top (%d of %d points)" % [earth,points.size()])
	# From the foot of the hill, by the trail and straight up beside it.
	points.remove_at(0)
	var by_trail := walker(points[0])
	var went := follow(by_trail,points)
	check(went[2] and map.height(by_trail.point)>map.height(points[0])+15.0,"the trail climbs the Lookout (%.1f s, from %.1f to %.1f m)" % [went[0],map.height(points[0]),map.height(by_trail.point)])
	check(went[1]<.25,"no step on the trail jolts (%.2f m)" % went[1])
	var straight := walker(points[0])
	var direct := follow(straight,[by_trail.point])
	check(direct[2],"straight up the south side reaches the top (%.1f s)" % direct[0])
	var back := walker(by_trail.point)
	var descent := follow(back,[points[0]])
	check(descent[2] and descent[0]<direct[0]*.75,"coming down is quicker than going up (%.1f s against %.1f s)" % [descent[0],direct[0]])
	print("Lookout: trail %.1f s, straight up %.1f s, straight down %.1f s" % [went[0],direct[0],descent[0]])

func stairs():
	var tile = map.tiles[Map.key_at(LOOKOUT)]
	check(tile.data.has("ramps") and tile.data.ramps.size()==6,"the tower's three flights, two landings and its head are baked")
	var foot := LOOKOUT+Vector2(6,9)
	var ground: float = map.height(foot)
	var route := [LOOKOUT+Vector2(6,4),LOOKOUT+Vector2(6,-6),LOOKOUT+Vector2(-6,-6),LOOKOUT+Vector2(-6,6),LOOKOUT+Vector2(0,6)]
	var m := walker(foot)
	var went := follow(m,route,60.0)
	var head: float = map.height(m.point)
	check(went[2] and absf(head-ground-12.0)<.4,"the stair climbs from the ground to the tower's head (%.1f s, %.1f m up)" % [went[0],head-ground])
	check(went[1]<.3,"no step on the stair jolts (%.2f m)" % went[1])
	# Rails: nobody walks off the side of a flight or the head, and nobody
	# on the ground walks into a flight from outside.
	var held := true
	# East, south (map north is +y), west, then north, east and west off the head.
	for start in [[LOOKOUT+Vector2(6,0),Vector2(1,0)],[LOOKOUT+Vector2(0,-6),Vector2(0,-1)],[LOOKOUT+Vector2(-6,0),Vector2(-1,0)],
			[LOOKOUT+Vector2(0,6),Vector2(0,1)],[LOOKOUT+Vector2(0,6),Vector2(1,0)],[LOOKOUT+Vector2(-6,6),Vector2(-1,0)]]:
		var w := walker(start[0])
		var before: float = map.height(w.point)
		for i in 120:
			w.step(start[1],true,DT)
		if absf(map.height(w.point)-before)>1.0 or w.point.distance_to(start[0])>3.0:
			held = false
			printerr("  off the stair from ",start[0]," to ",w.point)
	check(held,"the rails keep travellers on the stair and its head")
	var outside := true
	for start in [[LOOKOUT+Vector2(12,0),Vector2(-1,0)],[LOOKOUT+Vector2(0,-12),Vector2(0,1)],[LOOKOUT+Vector2(-12,0),Vector2(1,0)],[LOOKOUT+Vector2(0,12),Vector2(0,-1)],
			[LOOKOUT+Vector2(-12,-12),Vector2(1,1).normalized()],[LOOKOUT+Vector2(12,-12),Vector2(-1,1).normalized()],[LOOKOUT+Vector2(-12,12),Vector2(1,-1).normalized()]]:
		var w := walker(start[0])
		for i in 240:
			w.step(start[1],true,DT)
		if absf(map.height(w.point)-map.height(start[0]))>1.0:
			outside = false
			printerr("  onto the stair from ",start[0]," to ",w.point)
	check(outside,"from the ground the stair is entered only at its foot")
	# Down again.
	route.reverse()
	route.remove_at(0)
	route.append(foot)
	var down := follow(m,route,60.0)
	check(down[2] and absf(map.height(m.point)-ground)<.3 and down[0]<went[0],"and back down, quicker (%.1f s)" % down[0])
	print("Tower: up %.1f s, down %.1f s, %.1f m" % [went[0],down[0],head-ground])

func creatures():
	var fight := Encounter.new(walker(Vector2(300,600)))
	var kind: Dictionary = Encounter.FORMS.bristleback
	var uphill = Encounter.Creature.new(kind,LOOKOUT+Vector2(60,0))
	uphill.point = LOOKOUT+Vector2(60,0)
	var green := Vector2(750,680)       # tests/places.gd: the level green
	var level = Encounter.Creature.new(kind,green)
	level.point = green
	fight.move_creature(uphill,uphill.point+Vector2(-20,0),1.0)
	fight.move_creature(level,level.point+Vector2(20,0),1.0)
	var climbed: float = uphill.point.distance_to(LOOKOUT+Vector2(60,0))
	var walked: float = level.point.distance_to(green)
	check(climbed<walked*.8 and climbed>=Motion.CLIMB-.01 and absf(walked-1.0)<.01,"creatures climb slower too (%.2f m against %.2f m)" % [climbed,walked])

# ------------------------------------------------------------ what height shows

class Fake:
	var motion = Motion.new()
	var net = null
	var stream = null
	var camera = null

func vista():
	var v = Vista.new()
	v.map = map
	var fake := Fake.new()
	v.coast = fake
	var places := {"the square":Vector2(301.6,606),"the East Gate":Vector2(470,608),"the bridge":Vector2(920,612),"the Highsward":Vector2(736,864),"the Reedsward":Vector2(800,352)}
	for name in places:
		var p: float = v.measure(places[name])
		check(p<Vista.RISE_FROM,"the camera stays as it is on %s (%.1f m above the land around)" % [name,p])
	var summit: float = v.measure(LOOKOUT+Vector2(-9,-9))
	var head: float = v.measure(LOOKOUT+Vector2(-2,6))
	check(summit>12.0 and head>Vista.RISE_FULL,"the Lookout stands out (top %.1f m, tower %.1f m above the land around)" % [summit,head])
	for i in 600:
		v.update(LOOKOUT+Vector2(-2,6),DT)
	check(v.lift==1.0 and absf(v.gaze()-Vista.GAZE)<.01 and absf(v.boom()-Vista.BOOM)<.01,"on the tower's head the camera lifts fully")
	check(Vista.GAZE<12.5,"lifted, the horizon is inside the view (gaze %.1f degrees under a %.1f degree half lens)" % [Vista.GAZE,12.5])
	var took := 0
	while v.lift>0.0 and took<3600:
		v.update(Vector2(301.6,606),DT)
		took += 1
	check(v.lift==0.0 and v.gaze()==Vista.REST and took<600,"and settles back on level ground (%.1f s)" % [took*DT])
	# Lifted, tiles further off are asked for; the ones needed at once are not.
	var stream: Node3D = Stream.new()
	stream.coast = fake
	fake.stream = stream
	root.add_child(stream)
	stream.set_process(false)
	fake.motion.point = LOOKOUT
	stream.update(LOOKOUT)
	var near: int = stream.shown.size()
	for i in 600:
		v.update(LOOKOUT+Vector2(-2,6),DT)
	check(stream.far==Vista.REACH,"the lifted camera asks for tiles further off")
	stream.update(LOOKOUT)
	var further := 0
	for key in stream.asked:
		if Stream.reach(LOOKOUT,key)>Stream.LOAD:
			further += 1
	var sudden := 0
	for key in stream.shown:
		if Stream.reach(LOOKOUT,key)>Stream.LOAD:
			sudden += 1
	check(further>0 and sudden==0 and near>0,"they load in the background (%d shown, %d asked for beyond the ordinary reach)" % [stream.shown.size(),further])
	stream.queue_free()
	v.free()
	print("Vista: summit %.1f m, tower head %.1f m above the land around" % [summit,head])
