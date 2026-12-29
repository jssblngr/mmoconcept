extends SceneTree

# How dangerous the country is to cross (0.77). A new traveller runs from Pebblewick to
# each of the other places, along the roads and straight across the land, and never
# stops to fight. Counted: how many dens come after them, how long the longest quiet
# stretch is, and where they would have fallen. On the supply road it should be quiet.
#   godot --headless -s tests/crossings.gd -- [route ...] [seeds=N] [measure] [who] [ranks=N]
# Every wound is healed at once so that one run measures the whole of the way: fell is
# where the wounds had added up to all the Health they set out with.

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Toll = preload("res://toll.gd")
const Training = preload("res://training.gd")
const Pose = preload("res://pose.gd")
const DT := 1.0/60
const HOME := Vector2(1460,3950)
const CEDARHEARTH := Vector2(3860,6690)
const TAMARAK := Vector2(4400,1764)
const TOLL := 4594.0         # east of here the supply road is on the fort's side
const SIGHT := 26.0          # how far off somebody careful steers round what they see

var failures := 0
var roads: Dictionary

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	roads = JSON.parse_string(FileAccess.get_file_as_string("res://tests/roads.json"))
	var only := []
	var seeds := 3
	var measure := false
	var ranks := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="): seeds = int(arg.trim_prefix("seeds="))
		elif arg.begins_with("ranks="): ranks = int(arg.trim_prefix("ranks="))
		elif arg=="measure": measure = true
		elif arg=="who": pass       # every bite: whose, and where
		else: only.append(arg)
	var m := Motion.new()
	m.index_map()
	for gate in m.map.gates:
		m.passes[Toll.key(gate.gate)] = true
	var all := routes(m)
	for name in all:
		if only and name not in only:
			continue
		var way: Array = all[name]
		var sum := {"dens":0,"bites":0,"fell":0,"wounds":0.0,"quiet":0.0,"seen":0,"minutes":0.0}
		var falls := []
		# A short way with few dens on it: three goes are too few to judge it by. Of twelve
		# newcomers ten fall there, and of the first three only one did.
		var goes := maxi(seeds,12) if name=="North wood, wild" else seeds
		for n in goes:
			var got := cross(m,way,31+n*17,n%2==1,ranks)
			for key in sum:
				if key=="fell":
					sum.fell += int(got.fell>0)
				elif key=="quiet":
					sum.quiet = maxf(sum.quiet,got.quiet)
				else:
					sum[key] += got[key]
			falls.append("%.1f" % (got.fell/60) if got.fell>0 else "-")
		var minutes: float = sum.minutes
		print("%-18s %4.1f min  %4.1f set upon per 10 min  %4.1f dangerous dens seen  %5.1f bites  %4.0f Health lost  quiet at most %3.0f s  fell %d of %d at %s" % [name,minutes/goes,sum.dens/minutes*10,sum.seen/minutes*10,float(sum.bites)/goes,sum.wounds/goes,sum.quiet,sum.fell,goes,falls])
		if measure:
			continue
		if name.begins_with("Supply"):
			check(sum.fell<=seeds/3,"%s: a new traveller mostly gets through (fell %d of %d)" % [name,sum.fell,seeds])
		else:
			check(sum.dens/minutes*10>=8,"%s: something comes for them at least every minute or so (%.1f in ten)" % [name,sum.dens/minutes*10])
			check(sum.fell*3>=goes*2,"%s: few new travellers get through (fell %d of %d)" % [name,sum.fell,goes])
	print("Crossing failures ",failures)
	quit(1 if failures else 0)

func routes(m: Motion) -> Dictionary:
	var line := func(name: String) -> Array: return roads[name].map(func(p): return Vector2(p[0],p[1]))
	var east: Array = line.call("EastRoad")
	return {
		"Cedarhearth, road":line.call("NorthRoad"),
		"Tamarak, road":line.call("SouthRoad"),
		"Cedarhearth, wild":overland(m,HOME,CEDARHEARTH),
		"Tamarak, wild":overland(m,HOME,TAMARAK),
		"North wood, wild":overland(m,Vector2(1680,4560),Vector2(3040,4470)),
		# Up the lakes and back down the other side (0.100, docs/upper-lakes.md).
		"Long Carry":line.call("LongCarry"),
		"Dark Shore":line.call("DarkShore"),
		"Bald Downs":line.call("DownsWay"),
		"Supply, to toll":east.filter(func(p): return p.x<=TOLL),
		"Supply, to fort":east.filter(func(p): return p.x>=TOLL),
	}

# The shortest dry way between two places, on a grid of eight metres.
func overland(m: Motion,from: Vector2,to: Vector2) -> Array:
	const CELL := 8.0
	var area := Rect2(from,Vector2.ZERO).expand(to).grow(420)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,Vector2i((area.size/CELL).ceil()))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var p := area.position+(Vector2(x,y)+Vector2(.5,.5))*CELL
			if not m.map.covers(p) or m.map.blocked(p) or not m.clear_spot(p,0):
				grid.set_point_solid(Vector2i(x,y))
	var near := func(p: Vector2) -> Vector2i:
		var at := Vector2i(((p-area.position)/CELL).floor())
		for r in 12:
			for dy in range(-r,r+1):
				for dx in range(-r,r+1):
					if grid.is_in_boundsv(at+Vector2i(dx,dy)) and not grid.is_point_solid(at+Vector2i(dx,dy)):
						return at+Vector2i(dx,dy)
		return at
	var cells := grid.get_id_path(near.call(from),near.call(to))
	check(not cells.is_empty(),"a way from %s to %s" % [from,to])
	var out := []
	for i in cells.size():
		if i%3==0 or i==cells.size()-1:
			out.append(area.position+(Vector2(cells[i])+Vector2(.5,.5))*CELL)
	return out

func dangerous(s) -> bool:
	return s.definition.bites and s.definition.habit not in ["skittish","herd","wary","prowler","flock"]

# careful: gives whatever they can see a wide berth, as a player who knows better would.
func cross(m: Motion,way: Array,roll: int,careful: bool,ranks: int) -> Dictionary:
	var e := Encounter.new(m)
	e.spawn_rng.seed = roll
	e.rng.seed = roll
	var book := Book.new()
	if ranks:
		book.profession = "Fighter"
		for skill in ["Fitness","Force","Aim","Vanguard"]:
			book.lessons[skill] = Training.threshold(ranks/4)
	book.bind(e)
	e.player.health = e.player.vitality
	e.populate()
	e.roster.hour = 14.0
	# Another day each time: the wandering ones are somewhere else.
	e.roster.clock = roll*37.0
	m.point = m.free_spot(way[0])
	m.velocity = Vector2.ZERO
	var out := {"dens":0,"bites":0,"fell":0.0,"wounds":0.0,"quiet":0.0,"seen":0,"minutes":0.0}
	var roused := {}
	var seen := {}
	var seconds := 0.0
	var gap := 0.0
	var by := {}
	var since: Vector2 = m.point
	var still := []           # the longest quiet stretch, from and to
	var at := 1
	var best := INF
	var waited := 0.0
	while at<way.size():
		var goal: Vector2 = way[at]
		var away: float = m.point.distance_to(goal)
		if away<5.0:
			at += 1
			best = INF
			waited = 0.0
			continue
		if away<best-.2:
			best = away
			waited = 0.0
		waited += DT
		if waited>14.0:
			m.point = m.free_spot(goal)
			waited = 0.0
			best = INF
		var heading: Vector2 = m.point.direction_to(goal)
		if waited>=.6:
			heading = heading.rotated(sin(waited*2.4)*1.35)
		elif careful:
			var push := Vector2.ZERO
			for s in e.roster.list:
				if s.health>0 and dangerous(s) and s.pose!=Pose.HIDE:
					var d: float = s.point.distance_to(m.point)
					if d<SIGHT and d>.1:
						push += s.point.direction_to(m.point)*(1.0-d/SIGHT)*1.6
			heading = (heading+push.limit_length(1.25)).normalized() if (heading+push.limit_length(1.25)).length()>.1 else heading
		e.step(heading,true,DT)
		seconds += DT
		gap += DT
		for s in e.roster.list:
			if s.health<=0 or not dangerous(s):
				continue
			var den: String = s.origin.get_base_dir()
			if not seen.has(den) and s.point.distance_to(m.point)<30.0:
				seen[den] = true
			if s.alert and not roused.has(den):
				roused[den] = s.definition.id+" "+s.definition.get("temper","")
				if gap>out.quiet:
					out.quiet = gap
					still = [since.round(),m.point.round()]
				since = m.point
				gap = 0.0
		if e.player.health<e.player.vitality:
			for s in e.roster.list:
				if s.lunge>.27:
					by[s.definition.id] = by.get(s.definition.id,0)+1
					if "who" in OS.get_cmdline_user_args():
						print("    %s of %s at %s" % [s.definition.id,s.origin,m.point.round()])
			out.wounds += e.player.vitality-e.player.health
			out.bites += 1
			e.player.health = e.player.vitality
			if out.fell==0.0 and out.wounds>=e.player.vitality:
				out.fell = seconds
	if gap>out.quiet:
		out.quiet = gap
		still = [since.round(),m.point.round()]
	out.dens = roused.size()
	out.seen = seen.size()
	out.minutes = seconds/60
	if OS.get_environment("CROSSING")!="":
		print("   quiet ",still," ",roused.values()," bites ",by)
	return out
