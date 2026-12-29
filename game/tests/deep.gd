# SPOILERS. The deep Blackspruce (tools/penobay/deep.py): that one gets in and out of every
# corner of it, that the curtains hold and nothing goes round them, that nobody who falls
# there is out of a friend's reach, that nothing lives beyond the last bird but what should,
# and that the picture, the sounds and the land agree on how far in one is.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/deep.gd [-- walk]
# walk: walks the three lanes there and back with a traveller's own feet, and times them.
extends SceneTree

const Motion = preload("res://motion.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Deep = preload("res://deep.gd")
const World = preload("res://world.gd")
const Dragged = preload("res://dragged.gd")
const Shun = preload("res://shun.gd")
const Country = preload("res://country.gd")
const STEP := 1.6
const LAND := Rect2(5480,3160,2130,1960)
const YARD := Vector2(5540,4186)
# Before each curtain, and behind it.
const CURTAINS := [[Vector2(7348,4884),Vector2(7347,4902)],[Vector2(7384,4217),Vector2(7386,4242)],[Vector2(7432,3645),Vector2(7433,3668)]]
const PLACES := {"supper":Vector2(5958,4330),"kneeling":Vector2(6324,4287),"noon":Vector2(6446,4481),"row":Vector2(6262,3563),"washing":Vector2(6560,3692),
	"listening":Vector2(6772,4470),"west":Vector2(6905,3864),"lanterns":Vector2(6290,3948),"stones north":Vector2(6330,4950),"tent":Vector2(6110,3549),
	"log":Vector2(6559,3384),"stool":Vector2(6622,4410),"beds":Vector2(6196,4043),"sledge":Vector2(7040,4946),"supper again":Vector2(6990,3691)}
var failures := 0
var motion := Motion.new()
var seen := {}
var from_ := {}

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	motion.index_map()
	flood()
	reach()
	if "walk" in OS.get_cmdline_user_args():
		walk()
	else:
		beasts()
		packs()
		agree()
		dragged()
	print("Deep failures ",failures)
	quit(1 if failures else 0)

static func square(p: Vector2) -> Vector2i:
	return Vector2i((p/STEP).round())

# Everywhere somebody can stand, from the fort's yard on, never through more than their own width.
func flood():
	var next := [square(YARD)]
	seen[next[0]] = true
	var at := 0
	while at<next.size():
		var s: Vector2i = next[at]
		at += 1
		for way in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var to: Vector2i = s+way
			var p := Vector2(to)*STEP
			if seen.has(to) or not LAND.has_point(p) or not motion.clear_spot(p,0) or not motion.clear_spot((p+Vector2(s)*STEP)*.5,0):
				continue
			seen[to] = true
			from_[to] = s
			next.append(to)

func been(p: Vector2,near:=2) -> bool:
	for y in range(-near,near+1):
		for x in range(-near,near+1):
			if seen.has(square(p)+Vector2i(x,y)):
				return true
	return false

func reach():
	for id in PLACES:
		check(been(PLACES[id]),"one gets to the place called %s" % id)
	for c in CURTAINS:
		check(been(c[0]),"and to the curtain at %s" % c[0])
		check(not been(c[1]),"and not behind it (%s)" % c[1])
	var out := []
	var deep := 0
	for s in seen:
		var p := Vector2(s)*STEP
		if p.x>5960 and p.y>3200:
			deep += 1
		if p.x>7470 or p.x>5960 and (p.y>5060 or p.y<3230):
			out.append(p)
	check(out.is_empty(),"nobody gets out at the far side (%s)" % [out.slice(0,3)])
	check(deep*STEP*STEP>1.0e6,"%.2f square kilometres to be lost in" % (deep*STEP*STEP/1e6))
	# One way in and out: the hollow behind the fort. Shut it, and the forest is by itself.
	var from_fort := {}
	var edge := [square(YARD)]
	from_fort[edge[0]] = true
	while edge:
		var s: Vector2i = edge.pop_back()
		for way in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var to: Vector2i = s+way
			var p := Vector2(to)*STEP
			if seen.has(to) and not from_fort.has(to) and not (absf(p.x-5740)<STEP and p.y>4090 and p.y<4290):
				from_fort[to] = true
				edge.append(to)
	check(from_fort.keys().all(func(s): return s.x*STEP<5960 or s.y*STEP<3200),"there is no other way in")
	# Whatever ground there is there that can be stood on belongs to it: nobody is ever set down,
	# dragged or left lying where no friend can come.
	var lost := []
	for x in range(5900,7560,7):
		for y in range(3260,5050,7):
			var p := Vector2(x,y)
			if motion.map.kind_at(p)!=Ground.CLIFF and motion.clear_spot(p,0) and not been(p):
				lost.append(p)
	lost = lost.filter(func(p): return not CURTAINS.any(func(c): return c[1].distance_to(p)<90.0))
	# (A gap of a step or two among trunks that nobody can get into is no harm.)
	check(lost.size()<=2,"no ground there is cut off (%d: %s)" % [lost.size(),lost.slice(0,4)])

func beasts():
	var kinds: Dictionary = preload("res://content.gd").data("creatures").kinds
	var stones := 0
	var lights := 0
	for d in motion.map.dens:
		var far := Deep.depth(d.at)
		if far<=0:
			continue
		if d.creature=="grafted":
			stones += 1
			check(been(d.at,3),d.name+" can be walked to")
			check(PLACES.keys().all(func(id): return id=="noon" or PLACES[id].distance_to(d.at)>30),d.name+" keeps clear of the places")
		elif d.creature=="wisp":
			lights += 1
		else:
			check(far+kinds[d.creature].forms[0].range<560,"%s stays where the birds are (%d m in, and ranges %d)" % [d.name,far,kinds[d.creature].forms[0].range])
	check(stones>=30 and lights>=30,"%d lots of stones, %d of lights" % [stones,lights])
	print(stones," lots of stones · ",lights," of lights")

# The creator's word, 28 December: 3 to 5 at a time as by the fort, and 5 to 7 from 900 metres in.
func packs():
	var all: Array = motion.map.dens
	var seen_ := {9:[99,0],12:[99,0]}
	for d in all.filter(func(q): return q.creature=="grafted"):
		check(int(d.count)==(12 if Deep.depth(d.at)>=900.0 else 9),"%s has as many stones as it should (%d)" % [d.name,d.count])
	var some: Array = all.filter(func(q): return q.name.begins_with("DeepStones"))
	for many in [9,12]:
		motion.map.dens = some.filter(func(q): return int(q.count)==many).slice(0,3)
		check(motion.map.dens.size()==3,"there are some of %d" % many)
		for morning in 14:
			var w := World.new(motion,"user://packs")
			w.habitat.rng.seed = morning
			w.habitat.spawn_rng.seed = morning
			w.habitat.roster.secret = morning
			w.habitat.populate()
			for s in w.habitat.actors:
				if s.mates and s.mates[0]==s.place:
					Shun.draw_lots(w.habitat,s)
					var n := Shun.pack(w.habitat,s).size()
					seen_[many] = [mini(seen_[many][0],n),maxi(seen_[many][1],n)]
	motion.map.dens = all
	print("awake among nine: ",seen_[9]," · among twelve: ",seen_[12])
	check(seen_[9][0]>=3 and seen_[9][1]<=4 and seen_[12]==[5,7],"as many wake as the creator said")

# deep.gd, art/deep.gdshaderinc and tools/penobay/deep.py each have the sums.
func agree():
	var ground := FileAccess.get_file_as_string("res://art/deep.gdshaderinc")
	for words in ["xz.x < 5960.","xz.y > -3250.","xz.y < -5100.","vec2(5566., -4197.)","smoothstep(430., 540., far)","smoothstep(5960., 6040., xz.x)","vec2(6446., -4486.)"]:
		check(words in ground,"the ground says "+words)
	check(Deep.GATE==Vector2(5566,4197) and Deep.HUSH==[430.0,540.0] and Deep.WEST==[5960.0,6040.0] and Deep.NORTHS==[3250.0,5100.0],"as deep.gd does")
	var tool := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/penobay/deep.py"))
	check("GATE = (5566.,4197.)" in tool and "np.asarray(x)>5960" in tool and "np.asarray(n)>3250" in tool and "np.asarray(n)<5100" in tool,"and the tool that made the land")
	for p in [Vector2(1440,3936),Vector2(5520,4180),Vector2(5700,3560),Vector2(5850,3700),Vector2(5700,4190),Vector2(13000,3500)]:
		check(Deep.closed(p)==0 and Deep.hush(p)==0 and Deep.pale(p)==0,"nothing changes at %s" % p)
	check(Deep.hush(Vector2(5985,4260))<.3 and Deep.hush(Vector2(6200,4100))==1.0,"the birds stop on the way")
	check(Deep.closed(Vector2(6500,3700))>.95 and Deep.closed(Vector2(6446,4486))<.2,"it is dusk at noon, but for one place")
	check(Deep.pale(Vector2(6700,4100))==0 and Deep.pale(Vector2(7000,4100))==1.0,"and pale among the dead trees")

# Somebody falls by night in front of a curtain, and in the thick of it. What drags them never
# takes them through one, nor anywhere a friend can't walk to.
func dragged():
	var dens: Array = motion.map.dens.filter(func(d): return d.name.begins_with("DeepStones"))
	dens.sort_custom(func(a,b): return a.at.x>b.at.x)
	var all: Array = motion.map.dens
	var taken := 0
	for d in [dens[0],dens[dens.size()/3],dens[dens.size()/2],dens[-1]]:
		motion.map.dens = [d]
		seed(4)
		var w := World.new(motion,"user://deep")
		w.clock.running = false
		w.clock.hour = 23.5
		w.clock.moon = 0.0
		w.habitat.rng.seed = 4
		w.habitat.spawn_rng.seed = 4
		w.habitat.roster.secret = 4
		w.habitat.populate()
		w.join("Ada",2)
		var g = w.people["Ada"]
		g.fight.motion.point = motion.resume(d.at+Vector2(3,-3))
		var lay: Vector2 = g.fight.motion.point
		g.fight.player.health = 0
		for t in 60*110:
			w.step()
			if t%60==0 and not been(g.fight.motion.point,1):
				check(false,"%s: a body lies at %s, out of reach" % [d.name,g.fight.motion.point])
				break
		if g.fight.motion.point.distance_to(lay)>3:
			taken += 1
	motion.map.dens = all
	check(taken>=2,"and they do get dragged (%d of 4)" % taken)

# ------------------------------------------------------------ on foot

const FEET := 1.0/30
func walk():
	for c in CURTAINS:
		var way := []
		var s := nearest(c[0])
		while from_.has(s):
			way.append(Vector2(s)*STEP)
			s = from_[s]
		way.reverse()
		var there := follow(way,c[0])
		way.reverse()
		var back := follow(way,YARD)
		print("to the curtain at %s: %.0f m by the shortest way, %.1f minutes at a run, %.1f back" % [c[0],way.size()*STEP*.82,there/60,back/60])
	var roads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/roads.json"))
	for name in ["DeepMiddle","DeepNorth","DeepSouth"]:
		var line: Array = roads.get(name,[]).map(func(p): return Vector2(p[0],p[1]))
		if line:
			print("%s: %.1f minutes at a run along the lane" % [name,follow(line,line[-1])/60])
		else:
			check(false,name+" is written down")

func nearest(p: Vector2) -> Vector2i:
	for r in 6:
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if seen.has(square(p)+Vector2i(x,y)):
					return square(p)+Vector2i(x,y)
	return square(p)

func follow(line: Array,to: Vector2) -> float:
	var m := motion
	m.point = m.free_spot(line[0]) if m.has_method("free_spot") else line[0]
	m.velocity = Vector2.ZERO
	var seconds := 0.0
	for i in range(1,line.size()):
		var goal: Vector2 = line[i]
		var waited := 0.0
		while m.point.distance_to(goal)>2.0:
			waited += FEET
			seconds += FEET
			if waited>12.0:
				check(false,"stuck at %s on the way to %s" % [m.point.snappedf(.1),goal])
				m.point = goal
				break
			var side := 0.0 if waited<.8 else sin(waited*2.4)*1.35
			m.step(m.point.direction_to(goal).rotated(side),true,FEET)
	check(m.point.distance_to(to)<9,"and one arrives (%s)" % m.point)
	return seconds
