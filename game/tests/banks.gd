# The banks of Saint Jonn's River and the Aroostook, and of the way to Keg Lake (tools/penobay/banks.py): where a canoe can land and
# where it can't, by the canoe's own rule, that nobody is shut in or wakes in a bank, and
# that whoever walks there gets by.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/banks.gd
extends SceneTree

const Glide = preload("res://canoe/glide.gd")
const Trip = preload("res://canoe/trip.gd")
const Ground = preload("res://world/ground.gd")
var failures := 0

class Stand extends RefCounted:
	var motion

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
	var motion = load("res://motion.gd").new()
	motion.index_map()
	var trip = Trip.new()
	trip.coast = Stand.new()
	trip.coast.motion = motion
	# Written by banks.py, for each water: a place every five metres down it, and the
	# stretches by metres from Talon Bend: right bank, then left.
	for written: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tests/banks.json")):
		along(motion,trip,written)
	level_water()
	print("Banks failures ",failures)
	quit(1 if failures else 0)

func along(motion,trip,written: Dictionary):
	var points: Array = written.points
	var kilometre := []                      # or all of it, if it is shorter
	var long := mini(200,points.size())
	var shut := [0,0]
	var both := 0
	var longest := 0
	var closest := 0
	var count := 0
	var said := {}
	var wooded := 0
	for row in points:                       # metres down, the middle, the way it goes
		var s: float = row[0]
		var way := Vector2(row[3],row[4])
		var closed := 0
		for side in 2:
			var out := way.orthogonal()*(1.0 if side==0 else -1.0)
			# Straight across to that bank, and along it.
			var p := Vector2(row[1],row[2])
			motion.ensure_at(p)
			while Glide.bears(motion,p):
				p += out*.25
				motion.ensure_at(p)
			# The trunks across a tile's edge count as well. In play that land is always there.
			for c in 4:
				motion.ensure_at(p+Vector2.from_angle(c*TAU/4)*10.0)
			trip.glide.at = p-out*1.15
			trip.glide.heading = way.angle()
			var open: bool = trip.look_for_a_landing().is_finite()
			if not open:
				shut[side] += 1
				closed += 1
				said[trip._refused] = said.get(trip._refused,0)+1
			for part in written.plan[side]:
				if s>part[0]+14 and s<part[1]-14:
					if part[2]=="gravel":
						check(open,"%s bank, %d m: gravel is a landing (%s)" % [["right","left"][side],s,trip._refused])
					elif part[2]=="wood":
						wooded += 1
					if open and part[2]!="gravel":
						said["let in at "+part[2]] = said.get("let in at "+part[2],0)+1
						if points.size()<100:
							print("  let in at %s on the %s bank, %d m, by %s" % [part[2],["right","left"][side],s,p.snappedf(1)])
		count += 1
		kilometre.append(closed)
		if kilometre.size()>long:
			kilometre.pop_front()
		if kilometre.size()==long:
			closest = maxi(closest,kilometre.reduce(func(a,b): return a+b,0))
		both = both+1 if closed==2 else 0
		longest = maxi(longest,both)
	print(written.name,", of %d places: right bank shut %d, left %d, both at most %d m on end. %s" % [count,shut[0],shut[1],longest*5,said])
	print("In the closest kilometre %d of 100 are open" % (100-50*closest/long))
	check(closest<=long,"at least as much open as shut, whichever kilometre one takes")
	check(longest*5<=150,"nobody is shut in for more than 150 m")
	check(said.get("let in at cut",0)==0,"nobody lands at a cut bank")
	check(said.get("let in at wood",0)<=wooded*.07,"and hardly anybody where the trees stand close")
	# Whoever lay or stood there when it was open wakes on open ground close by.
	var far := 0.0
	var moved := 0
	var seen := {}
	for row in points:
		var way := Vector2(row[3],row[4])
		for side in 2:
			var out := way.orthogonal()*(1.0 if side==0 else -1.0)
			var shore := Vector2(row[1],row[2])
			motion.ensure_at(shore)
			while Glide.bears(motion,shore):
				shore += out*.5
				motion.ensure_at(shore)
			for step in range(0,16,2):
				for aside: float in [0.0,2.5]:
					var p := ((shore+out*step+way*aside)*.5).floor()*2.0+Vector2(.5,.5)
					if seen.has(p):
						continue
					seen[p] = true
					motion.ensure_at(p)
					if motion.map.kind_at(p)==Ground.WATER or Ground.from_shore(p.x,p.y)<-14 or motion.clear_spot(p,0):
						continue
					var wakes: Vector2 = motion.resume(p)
					moved += 1
					far = maxf(far,wakes.distance_to(p))
					if wakes.distance_to(p)>8.5 or not motion.clear_spot(wakes,0):
						check(false,"somebody at %s wakes at %s" % [p,wakes])
	print("%d of %d places by the water have something on them. Whoever was there wakes %.1f m off at most" % [moved,seen.size(),far])

# The water's surface runs level into a rock face, and the ground keeps its own shape.
func level_water():
	Ground.prime()
	var side: int = Ground.SUB_POSTS
	var posts := PackedVector3Array()
	var paint := PackedColorArray()
	for b in side:
		for a in side:
			# Water, one post of it lifted by the rock, rock, and flat rock with water beside it.
			var y := -.45 if a<4 else .5 if a==4 else 1.7 if a<8 else -.3
			posts.append(Vector3(a*2,y,b*2))
			paint.append(Color(1,0,0) if a<5 or a>=20 else Color(0,1,0))
	var before := posts.duplicate()
	var level: PackedVector3Array = Ground.level_at_rock(posts,paint)
	var row := side*3
	check(posts==before,"the ground itself stays as it was")
	check(is_equal_approx(level[row+4].y,-.45) and is_equal_approx(level[row+5].y,-.45) and paint[row+5].r>.5,"water runs level into the rock")
	check(level[row+6].y>1.0 and paint[row+6].g>.5,"and no further")
	check(is_equal_approx(level[row+19].y,-.3) and paint[row+19].g>.5,"low flat rock stays dry")
