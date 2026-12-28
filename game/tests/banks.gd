# The banks of Saint Jonn's River (0.97, tools/penobay/banks.py): where a canoe can land and
# where it can't, by the canoe's own rule, that nobody is shut in or wakes in a bank, and
# that whoever walks there gets by.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/banks.gd
extends SceneTree

const Glide = preload("res://canoe/glide.gd")
const Trip = preload("res://canoe/trip.gd")
const Ground = preload("res://world/ground.gd")
# As in banks.py, by metres down the river from Talon Bend: right bank, then left.
const PLAN := [[[130,290,"cut"],[320,440,"gravel"],[442,500,"wood"],[502,606,"gravel"],[610,720,"wood"],[740,840,"gravel"]],
	[[80,170,"wood"],[176,264,"gravel"],[270,322,"wood"],[450,610,"cut"],[622,726,"gravel"],[740,860,"cut"]]]
const FROM := Vector2(5130,5780)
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
	var points: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/banks.json"))
	var shut := [0,0]
	var both := 0
	var longest := 0
	var count := 0
	var said := {}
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
			trip.glide.at = p-out*1.15
			trip.glide.heading = way.angle()
			var open: bool = trip.look_for_a_landing().is_finite()
			if not open:
				shut[side] += 1
				closed += 1
				said[trip._refused] = said.get(trip._refused,0)+1
			for part in PLAN[side]:
				if s>part[0]+14 and s<part[1]-14:
					if part[2]=="gravel":
						check(open,"%s bank, %d m: gravel is a landing (%s)" % [["right","left"][side],s,trip._refused])
					elif open:
						said["let in at "+part[2]] = said.get("let in at "+part[2],0)+1
		count += 1
		both = both+1 if closed==2 else 0
		longest = maxi(longest,both)
	print("Of %d places: right bank shut %d, left %d, both at most %d m on end. %s" % [count,shut[0],shut[1],longest*5,said])
	check(shut[0]+shut[1]<count*1.0+1,"at least as much open as shut")
	check(longest*5<=150,"nobody is shut in for more than 150 m")
	check(said.get("let in at cut",0)==0,"nobody lands at a cut bank")
	check(said.get("let in at wood",0)<=6,"and hardly anybody where the trees stand close")
	# Whoever lay or stood there when it was open wakes on open ground close by.
	var far := 0.0
	var moved := 0
	for x in range(4900,5260,3):
		for y in range(4960,5760,3):
			var p := Vector2(x+.5,y+.5)
			motion.ensure_at(p)
			if motion.map.kind_at(p)==Ground.WATER or Ground.from_shore(p.x,p.y)<-14 or motion.clear_spot(p,0):
				continue
			var wakes: Vector2 = motion.resume(p)
			moved += 1
			far = maxf(far,wakes.distance_to(p))
			if wakes.distance_to(p)>8.5 or not motion.clear_spot(wakes,0):
				check(false,"somebody at %s wakes at %s" % [p,wakes])
	print("%d places by the water have something on them. Whoever was there wakes %.1f m off at most" % [moved,far])
	print("Banks failures ",failures)
	quit(1 if failures else 0)
