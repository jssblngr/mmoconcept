# 0.55 signposts: every arm in the tiles leads where it says. The way there
# is measured over the open ground of the baked land, not from the roads
# tools/penobay/signs.py used, so a moved road or a blocked one shows here.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/signs.gd
extends SceneTree

const Post = preload("res://world/pieces/fingerpost.gd")
const Motion = preload("res://motion.gd")
const Content = preload("res://content.gd")
const POST := "res://props/village/fingerpost.tscn"
# Where the sign means, and how near counts.
const GOALS := {
	"pebblewick":Vector2(1440,3916),"netting":Vector2(1345,3928),"kilnside":Vector2(1471,3963),"threadmarket":Vector2(1480,3928),
	"ryebarrow":Vector2(1680,4560),"sorrelmead":Vector2(1560,3480),"north_beach":Vector2(1101,4598),"south_beach":Vector2(1200,3420),
	"moonpool":Vector2(1412,5844),"lighthouse":Vector2(1076,4272),
	# Past the old roadblocks (0.56).
	"heron_steps":Vector2(3090,5176),"cedarhearth":Vector2(3860,6700),
	"tollboard":Vector2(4636,3850),"fort_rostock":Vector2(5476,4180),"tamarak":Vector2(4400,1764),
	# Up the lakes (0.100).
	"sinners_refuge":Vector2(6090,9632),"longreach":Vector2(6250,9985)}
# Found, never signed.
const SECRET := ["smugglers","ebbrock","hive","wend","shingle_ford","gloamholt","highsward","reedsward","moonpool_isle"]
const CELL := 6.0
const LOW := Vector2(540,1600)
const ACROSS := 1000   # to 6540 east and 10060 north, past the last sign of all
const UP := 1410
var failures := 0
var motion
var open := PackedByteArray()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run()
	print("Sign failures ",failures)
	quit(1 if failures else 0)

func cell(p: Vector2) -> int:
	var g := (p-LOW)/CELL
	return clampi(int(g.y),0,UP-1)*ACROSS+clampi(int(g.x),0,ACROSS-1)

func middle(i: int) -> Vector2:
	return LOW+Vector2(i%ACROSS+.5,i/ACROSS+.5)*CELL

# Steps from a goal to everywhere, straight ones 10 and slanting ones 14.
func field(goal: Vector2) -> PackedInt32Array:
	var far := PackedInt32Array()
	far.resize(open.size())
	far.fill(1<<28)
	var start := cell(goal)
	far[start] = 0
	var rings := {0:[start]}
	var at := 0
	var last := 0
	while at<=last:
		for i in rings.get(at,[]):
			if far[i]!=at:
				continue
			for dy in [-ACROSS,0,ACROSS]:
				for dx in [-1,0,1]:
					var j: int = i+dx+dy
					if j==i or j<0 or j>=open.size() or not open[j]:
						continue
					var d: int = at+(10 if dx==0 or dy==0 else 14)
					if d<far[j]:
						far[j] = d
						if not rings.has(d):
							rings[d] = []
						rings[d].append(j)
						last = maxi(last,d)
		rings.erase(at)
		at += 1
	return far

func run():
	motion = Motion.new()
	open.resize(ACROSS*UP)
	for i in open.size():
		open[i] = 1 if motion.map.covers(middle(i)) and not motion.map.blocked(middle(i)) else 0
	var posts := []
	for file in DirAccess.get_files_at("res://world/tiles"):
		if file.get_extension()!="tscn" or not POST in FileAccess.get_file_as_string("res://world/tiles/"+file):
			continue
		var key: PackedStringArray = file.get_basename().split("_")
		var tile = load("res://world/tiles/"+file).instantiate()
		for node in tile.find_children("*","Node3D",true,false):
			if node.scene_file_path==POST:
				posts.append([String(node.name),Vector2(int(key[0])*192+node.position.x,int(key[1])*192-node.position.z),node.arms.duplicate(),node.position.y])
		tile.free()
	check(posts.size()>=20,"signposts stand about the land (%d)" % posts.size())
	var fields := {}
	var places: Dictionary = Content.names().places
	for post in posts:
		var at: Vector2 = post[1]
		check(absf(motion.height_at(at)-post[3])<.25,"%s stands on the ground (%.2f, ground %.2f)" % [post[0],post[3],motion.height_at(at)])
		var arms := Post.read(post[2])
		check(arms.size()==post[2].size() and arms.size()>=2,"%s: every arm can be read" % post[0])
		for arm in arms:
			var name := "%s to %s" % [post[0],arm.place]
			check(places.has(arm.place) and GOALS.has(arm.place) and arm.place not in SECRET,name+": a place that may be signed")
			if not GOALS.has(arm.place):
				continue
			if not fields.has(arm.place):
				fields[arm.place] = field(GOALS[arm.place])
			var far: PackedInt32Array = fields[arm.place]
			var here := far[cell(at)]*CELL*.1
			check(here<9000,name+": there is a way")
			# A few strides along the arm should bring it nearer.
			var ahead: Vector2 = at+Post.heading(arm.turn)*minf(24,here)
			var there := far[cell(ahead)]*CELL*.1
			# To somewhere far off the road may set out a little aside from the
			# straightest way over open country (0.56).
			check(here<20 or there<here-4 or here>600 and there<here+12,name+": the arm leads there (%d m, then %d m)" % [here,there])
			if not arm.shut:
				var run_for: float = here/motion.max_speed/60
				# By road can be the long way round, but never twice as long.
				check(arm.minutes>=run_for*.65-.6 and arm.minutes<=run_for*2+.6,name+": %d min, not %.1f" % [arm.minutes,run_for])
	# Nobody is far from one on the way anywhere.
	var lonely := []
	for road in [[Vector2(1440,4000),Vector2(1560,4340),Vector2(1748,4669),Vector2(2080,4940),Vector2(2280,5040)],
			[Vector2(1500,3950),Vector2(2000,3915),Vector2(2380,3900)],
			[Vector2(1440,3900),Vector2(1560,3480),Vector2(1840,2980),Vector2(2320,2690)],
			[Vector2(1250,4200),Vector2(1130,4475),Vector2(945,5008),Vector2(997,5380),Vector2(1340,5700)],
			[Vector2(1310,3760),Vector2(1200,3420),Vector2(947,3020),Vector2(1036,2460)]]:
		for spot in road:
			var best := INF
			for post in posts:
				best = minf(best,post[1].distance_to(spot))
			if best>520:
				lonely.append([spot,roundi(best)])
	check(lonely.is_empty(),"a sign within a minute and a half of every road %s" % [lonely])
