# The west region (0.38c): the whole world is workshop tiles. Everyone and
# every den can be reached on foot from the font, the outer edge is closed,
# each crossing of the Wend carries travellers and creatures both ways,
# markers stand on open ground, roads meet across tile edges, the shared
# encounter site is left empty, and travellers saved on the retired map wake
# at the font with everything they own.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/west.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Residents = preload("res://residents.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Places = preload("res://tests/places.gd")
const DT := 1.0/60
const CELL := .5
# The first shared encounter (0.40) is kept for this tile; nothing is built there.
const ENCOUNTER_SITE := Vector2i(2,15)
const BEYOND := {"unweaver":"LowTide","tidekeeper":"Causeway"}

var failures := 0
var map
var motion: Motion
var size := 0          # cells along each side
var origin := Vector2.ZERO
var open := PackedByteArray()
var reached := PackedByteArray()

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
	motion.index_map()
	check(map.tiled() and map.tiles.size()==361,"the world is the 19 × 19 west region (%d tiles)" % map.tiles.size())
	check(motion.obstacles.is_empty() and motion.walls.is_empty(),"nothing of the old map takes part")
	check(map.check().is_empty(),"the region passes the content check")
	var started := Time.get_ticks_msec()
	flood()
	print("Flood fill over %d × %d cells in %.1f s" % [size,size,(Time.get_ticks_msec()-started)/1000.0])
	closed()
	everyone_reachable()
	markers_on_open_ground()
	crossings()
	roads()
	encounter_site()
	danger()
	borrowed()
	migration()
	print("West failures %d" % failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ flood fill

func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x-origin.x)/CELL),floori((p.y-origin.y)/CELL))

func centre(c: Vector2i) -> Vector2:
	return origin+(Vector2(c)+Vector2(.5,.5))*CELL

# Every half-metre cell whose centre a traveller could stand on (the same
# rule as Motion.clear_spot: open ground, outside every circle and straight
# run), then every
# cell joined to the arrival point by such cells.
func flood():
	origin = map.extent.position
	size = int(map.extent.size.x/CELL)
	open.resize(size*size)
	for key in map.tiles:
		var tile = map.tiles[key]
		var base := Vector2i(key.x*128,key.y*128)-Vector2i(origin/CELL)
		for r in 128:
			var j: int = base.y+127-r
			for c in 128:
				if not Ground.blocking(tile.kinds[r*128+c]):
					open[j*size+base.x+c] = 1
	for circle in map.circles:
		var lo := cell_of(Vector2(circle.x,circle.y)-Vector2.ONE*circle.z)
		var hi := cell_of(Vector2(circle.x,circle.y)+Vector2.ONE*circle.z)
		for j in range(maxi(lo.y,0),mini(hi.y,size-1)+1):
			for i in range(maxi(lo.x,0),mini(hi.x,size-1)+1):
				if centre(Vector2i(i,j)).distance_to(Vector2(circle.x,circle.y))<circle.z-.001:
					open[j*size+i] = 0
	# Straight runs (0.39): the capsules joining rows of circles.
	for run in map.segments:
		var a := Vector2(run.position.x,run.position.y)
		var b := Vector2(run.size.x,run.size.y)
		var r: float = run.position.z
		var lo := cell_of(a.min(b)-Vector2.ONE*r)
		var hi := cell_of(a.max(b)+Vector2.ONE*r)
		for j in range(maxi(lo.y,0),mini(hi.y,size-1)+1):
			for i in range(maxi(lo.x,0),mini(hi.x,size-1)+1):
				var c := centre(Vector2i(i,j))
				if c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b))<r-.001:
					open[j*size+i] = 0
	reached.resize(size*size)
	var start := cell_of(map.start_point())
	var queue := PackedInt32Array()
	queue.resize(size*size)
	var head := 0
	var tail := 0
	var first: int = start.y*size+start.x
	check(open[first]==1,"the arrival point is open")
	reached[first] = 1
	queue[tail] = first
	tail += 1
	while head<tail:
		var k := queue[head]
		head += 1
		var x := k%size
		if x>0 and open[k-1] and not reached[k-1]:
			reached[k-1] = 1; queue[tail] = k-1; tail += 1
		if x<size-1 and open[k+1] and not reached[k+1]:
			reached[k+1] = 1; queue[tail] = k+1; tail += 1
		if k>=size and open[k-size] and not reached[k-size]:
			reached[k-size] = 1; queue[tail] = k-size; tail += 1
		if k<size*(size-1) and open[k+size] and not reached[k+size]:
			reached[k+size] = 1; queue[tail] = k+size; tail += 1
	print("Reachable on foot: %.2f km² of %.2f km²" % [tail*CELL*CELL/1e6,map.extent.get_area()/1e6])

func reachable_near(p: Vector2,within: float) -> bool:
	var lo := cell_of(p-Vector2.ONE*within)
	var hi := cell_of(p+Vector2.ONE*within)
	for j in range(maxi(lo.y,0),mini(hi.y,size-1)+1):
		for i in range(maxi(lo.x,0),mini(hi.x,size-1)+1):
			if reached[j*size+i] and centre(Vector2i(i,j)).distance_to(p)<=within:
				return true
	return false

# Nobody walking from the font ever reaches the last cells of the region:
# sea, cliff and forest close it all round.
func closed():
	var leaks := 0
	for i in size:
		for k in [i,(size-1)*size+i,i*size,i*size+size-1]:
			if reached[k]:
				leaks += 1
	# Nor within 40 m of the edge, so the plain floor beyond is never in reach.
	var near_edge := 0
	var band := int(40.0/CELL)
	for j in size:
		for i in size:
			if (i<band or j<band or i>=size-band or j>=size-band) and reached[j*size+i]:
				near_edge += 1
	check(leaks==0,"the outer edge is closed (%d cells reached on the edge)" % leaks)
	check(near_edge==0,"no one comes within 40 m of the edge (%d cells)" % near_edge)
	# The flood agrees with the motion code at the arrival and at the sea.
	check(motion.clear_spot(map.start_point()),"motion agrees the arrival is clear")
	check(not motion.clear_spot(Vector2(40,600)),"motion agrees the sea is not")

func everyone_reachable():
	for id in map.residents:
		var at: Vector2 = map.residents[id].at
		# 0.40: two residents stand beyond ways only some can walk (the
		# low-tide path needs Pathfinding, the causeway the lagoon's shared
		# discovery). Its shore end is reachable on foot and they stand by
		# its far end; tests/ways.gd and tests/lagoon.gd walk them.
		if BEYOND.has(id):
			var way: Dictionary = map.ways.filter(func(w): return w.name==BEYOND[id])[0]
			# Either end may be the shore end of a plain way.
			var near: Vector2 = way.a if reachable_near(way.a,.5) else way.b
			var far: Vector2 = way.b if near==way.a else way.a
			check(reachable_near(near,.5) and at.distance_to(far)<8 and motion.clear_spot(far),"resident %s stands beyond the %s, which starts on foot from the font" % [id,way.name])
			continue
		check(reachable_near(at,Residents.REACH-.25),"resident %s can be reached on foot from the font" % id)
		check(Residents.PEOPLE[id].place==at,"resident %s stands at their marker" % id)
	for id in Residents.PEOPLE:
		check(map.residents.has(id),"resident %s has a marker" % id)
	for d in map.dens:
		# The hive's own suite walks down there (tests/hive.gd).
		if d.at.x>=64*192:
			continue
		check(reachable_near(d.at,.5),"den %s in %s can be reached on foot" % [d.name,Map.label(d.tile)])
	check(reachable_near(map.font_point(),1.0),"the font can be reached")

func markers_on_open_ground():
	for d in map.dens:
		check(motion.clear_spot(d.at),"den %s stands on open ground" % d.name)
	for f in map.fonts+map.arrivals:
		check(motion.clear_spot(f.at),"%s stands on open ground" % f.name)
	for id in map.residents:
		check(not map.blocked(map.residents[id].at),"resident %s is not on water or cliff" % id)
	var stray := 0
	for r in map.regions:
		if map.blocked(r.at):
			stray += 1
			printerr("  region marker %s in %s is on water or cliff" % [r.name,Map.label(r.tile)])
	check(stray==0,"no region marker on water or cliff (%d)" % stray)
	# Creatures start beside their dens, on ground they can move on.
	var e := Encounter.new(motion)
	for s in e.actors:
		check(motion.clear_spot(s.point) or s.point.distance_to(s.habitat)<s.definition.spread+.01,"creature %d starts near its den" % s.id)

# ------------------------------------------------------------ crossings

func walk(e: Encounter,from: Vector2,to: Vector2,seconds: float) -> Dictionary:
	e.motion.point = from
	e.motion.velocity = Vector2.ZERO
	e.engaged = null
	var wet := false
	for i in int(seconds*60):
		var heading := e.motion.point.direction_to(to)
		e.step(heading,true,DT)
		wet = wet or map.blocked(e.motion.point)
		if e.motion.point.distance_to(to)<1.0:
			break
	return {"at":e.motion.point,"wet":wet}

func creature_walk(e: Encounter,s,from: Vector2,to: Vector2) -> Vector2:
	s.point = from
	for i in 3000:
		e.move_creature(s,to,s.definition.chase_speed*DT)
		if s.point.distance_to(to)<.5:
			break
	return s.point

func crossings():
	var rx := func(y: float) -> Vector2:
		# The open water across the river at this latitude: [west bank, east bank].
		var west := 900.0
		while not map.blocked(Vector2(west,y)) and west<990: west += .25
		var east := west
		while map.blocked(Vector2(east,y)) or map.kind_at(Vector2(east,y))==Ground.DECK: east += .25
		return Vector2(west,east)
	var e := Encounter.new(motion)
	for s in e.actors:
		s.health = 0
	# A plain bristleback, found by its den (0.39).
	var beast = e.at_den("ReedSouth")
	beast.health = beast.definition.health
	# Bridge (Tollboard, on the East Road), ford (Shingle, south) and stones
	# (Heron Steps, north, through a gap in the thorn bank).
	var list := {}
	var bridge_y := 608.0
	var bank: Vector2 = rx.call(bridge_y-6.0)
	list["Tollboard Bridge"] = [Vector2(bank.x-16,bridge_y),Vector2(bank.y+16,bridge_y)]
	var ford_y := 290.0
	var ford_water: Vector2 = rx.call(ford_y-12.0)
	list["Shingle Ford"] = [Vector2(ford_water.x-8,ford_y),Vector2(ford_water.y+6,ford_y)]
	var steps_y := 780.0
	var steps_water: Vector2 = rx.call(steps_y-4.0)
	list["Heron Steps"] = [Vector2(steps_water.x-16,steps_y),Vector2(steps_water.y+5,steps_y)]
	for name in list:
		var a: Vector2 = list[name][0]
		var b: Vector2 = list[name][1]
		check(motion.clear_spot(a) and motion.clear_spot(b),"%s: both banks open" % name)
		var there := walk(e,a,b,40.0)
		check(there.at.distance_to(b)<1.0 and not there.wet,"%s: a traveller crosses east (%s)" % [name,there.at])
		var back := walk(e,b,a,40.0)
		check(back.at.distance_to(a)<1.0 and not back.wet,"%s: and back west (%s)" % [name,back.at])
		var went := creature_walk(e,beast,a,b)
		check(went.distance_to(b)<.6,"%s: a creature crosses east (%s)" % [name,went])
		var came := creature_walk(e,beast,b,a)
		check(came.distance_to(a)<.6,"%s: and back west (%s)" % [name,came])
		# Without a crossing the same walk stops at the water.
		var dry := walk(e,a+Vector2(0,40),b+Vector2(0,40),20.0)
		check(dry.at.distance_to(b+Vector2(0,40))>5.0,"%s: 40 m north of it the river blocks" % name)
		# A bristleback whose den is on the west bank chases a traveller
		# across onto the crossing and back home again.
		for direction in [1,-1]:
			var home: Vector2 = a if direction==1 else b
			var away: Vector2 = b if direction==1 else a
			var chaser = e.at_den("ReedSouth")
			chaser.home = home
			chaser.den = home
			chaser.habitat = home
			chaser.point = home
			chaser.health = chaser.definition.health
			chaser.alert = false
			chaser.returning = false
			e.player.health = e.player.vitality
			e.motion.point = home+home.direction_to(away)*3.0
			e.motion.velocity = Vector2.ZERO
			var farthest := 0.0
			for i in 600:
				# Slower than a bristleback, so it keeps up until its leash.
				e.step(e.motion.point.direction_to(away)*.3,true,DT)
				e.player.health = e.player.vitality
				farthest = maxf(farthest,chaser.point.distance_to(home))
				check(not map.blocked(chaser.point),"%s: the chaser stays out of the water" % name)
			check(farthest>6.0,"%s: a bristleback follows onto the crossing (%s, %.1f m)" % [name,"east" if direction==1 else "west",farthest])

# ------------------------------------------------------------ borrowed places

# The mechanics suites borrow the Highsward green (tests/places.gd). Say so
# plainly if a tile edit fills it.
func borrowed():
	var blocked := 0
	var lowest := INF
	var highest := -INF
	for x in range(int(Places.AREA.position.x),int(Places.AREA.end.x)):
		for n in range(int(Places.AREA.position.y),int(Places.AREA.end.y)):
			var p := Vector2(x,n)
			if not motion.clear_spot(p):
				blocked += 1
			lowest = minf(lowest,map.height(p))
			highest = maxf(highest,map.height(p))
	check(blocked==0 and highest-lowest<.5,"the Highsward green the tests borrow (%s) is open and level: %d blocked spots, %.2f m rise. Keep it clear in tile 11_10 or move tests/places.gd" % [Places.AREA,blocked,highest-lowest])
	check(map.dens.all(func(d): return d.at.distance_to(Places.OPEN)>60),"no den within 60 m of the borrowed green")

# ------------------------------------------------------------ roads

# Earth and cobbles never stop at a tile edge: where a road reaches the edge
# of one tile it carries on in the next, unless water or cliff begins there.
func roads():
	var road := func(k: int) -> bool: return k==Ground.EARTH or k==Ground.COBBLES
	var differ := func(a: int,b: int) -> bool: return road.call(a)!=road.call(b) and not Ground.blocking(a) and not Ground.blocking(b)
	var cuts := 0
	var seams := 0
	for key in map.tiles:
		var a = map.tiles[key]
		var east = map.tiles.get(key+Vector2i(1,0))
		if east:
			for r in 128:
				seams += 1
				if differ.call(a.kinds[r*128+127],east.kinds[r*128]):
					cuts += 1
					printerr("  road cut at the east edge of %s, row %d" % [Map.tile_name(key),r])
		var north = map.tiles.get(key+Vector2i(0,1))
		if north:
			for c in 128:
				seams += 1
				if differ.call(a.kinds[c],north.kinds[127*128+c]):
					cuts += 1
					printerr("  road cut at the north edge of %s, column %d" % [Map.tile_name(key),c])
	check(cuts==0,"roads continue across tile edges (%d cuts in %d edge pixels)" % [cuts,seams])
	# The East Road runs unbroken from the font's square to Iri's clearing.
	var from: Vector2 = map.font_point()+Vector2(12,0)
	var ok := true
	var x: float = from.x
	while x<900.0:
		var y := 608.0
		var found := false
		for dy in range(-6,7):
			if road.call(map.kind_at(Vector2(x,y+dy))):
				found = true
				break
		ok = ok and found
		x += 2.0
	check(ok,"the East Road is unbroken from the square to the river")

func encounter_site():
	var data: Dictionary = map.tiles[ENCOUNTER_SITE].data
	var baked = JSON.parse_string(FileAccess.get_file_as_string(Map.BAKED+Map.tile_name(ENCOUNTER_SITE)+".json"))
	# 0.40: the lagoon now holds its shared discovery: the pool's stones, the
	# causeway and the teacher on the islet, and nothing else.
	var markers: int = data.get("dens",[]).size()+data.get("fonts",[]).size()+data.get("arrivals",[]).size()
	var parts: Array = data.get("sites",[]).map(func(d): return d.part)
	check(baked is Dictionary and baked.get("circles",[]).size()==1 and markers==0 and data.get("residents",[]).size()==1,"tile %s holds only the shared discovery" % Map.tile_name(ENCOUNTER_SITE))
	check(parts.count("stone")==2 and parts.count("spring")==1 and parts.count("centre")==1 and data.get("ways",[]).size()==1,"the pool has two stones, a spring, a centre and a causeway")
	var water := 0
	var sand := 0
	for k in map.tiles[ENCOUNTER_SITE].kinds:
		if k==Ground.WATER: water += 1
		elif k==Ground.SAND: sand += 1
	check(water>1000 and sand>1000,"it holds a lagoon and its beach")

# Danger rises with distance from the font (0.39). A den's threat is the
# Health its creatures take per second of biting times how many hits they
# need, averaged over the variants its mix raises; skittish creatures only
# bite when cornered and count a third; a pack comes all at once and counts
# whole, anything else one at a time. These are rough measures for the
# order of the bands: tests/creatures.gd fights the real thing.
const BANDS := [["the town's edge",230.0],["the farms and shore",420.0],["the near field",560.0],["the far field",720.0],["the river and the forest",INF]]

func threat(d: Dictionary) -> float:
	var kind: Dictionary = Encounter.KINDS[d.creature]
	var mix: Array = Encounter.den_mix(kind,d.get("variant",""))
	var total := 0.0
	var weight := 0.0
	for i in kind.forms.size():
		var f: Dictionary = kind.forms[i]
		var bite: float = f.damage/f.bite_interval*f.health*(.33 if f.habit=="skittish" else 1.0)
		total += mix[i]*bite
		weight += mix[i]
	return total/weight*(d.count if kind.habit=="pack" else 1)

func green_distance(r: Rect2,p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position,r.end))

func band_of(far: float) -> int:
	for i in BANDS.size():
		if far<BANDS[i][1]:
			return i
	return BANDS.size()-1

func near_road(p: Vector2,within: float) -> bool:
	for dx in range(-ceili(within),ceili(within)+1):
		for dy in range(-ceili(within),ceili(within)+1):
			var q := p+Vector2(dx,dy)
			if q.distance_to(p)<=within and map.covers(q) and map.kind_at(q) in [Ground.EARTH,Ground.COBBLES]:
				return true
	return false

func danger():
	var font: Vector2 = map.font_point()
	var sums: Array[float] = []
	var counts: Array[int] = []
	var strongest: Array[float] = []
	for b in BANDS:
		sums.append(0.0)
		counts.append(0)
		strongest.append(0.0)
	var creatures := 0
	for d in map.dens:
		var far: float = d.at.distance_to(font)
		var b := band_of(far)
		var t := threat(d)
		sums[b] += t
		counts[b] += 1
		strongest[b] = maxf(strongest[b],t)
		creatures += d.count
		var kind: Dictionary = Encounter.KINDS[d.creature]
		var mix: Array = Encounter.den_mix(kind,d.get("variant",""))
		if b==0:
			# A new traveller alone is safe at the town's edge: only creatures
			# that run, or weak ones that bite lightly, live there.
			for i in kind.forms.size():
				if mix[i]>0:
					check(kind.forms[i].damage<=6.0 and kind.forms[i].health<=3,"%s at the town's edge is harmless or weak (%s)" % [d.name,kind.forms[i].id])
		# Quiet roads near town: nothing that hunts lives beside a road
		# within 330 m of the font.
		if far<330.0 and kind.habit!="skittish":
			check(not near_road(d.at,12.0),"%s keeps away from the roads near town" % d.name)
	var means := []
	for b in BANDS.size():
		check(counts[b]>0,"dens in %s" % BANDS[b][0])
		means.append(snappedf(sums[b]/maxi(1,counts[b]),.1))
	for b in range(1,BANDS.size()):
		check(means[b]>means[b-1],"danger rises from %s to %s (%s)" % [BANDS[b-1][0],BANDS[b][0],str(means)])
		check(strongest[b]>strongest[b-1],"the strongest den grows from %s to %s (%s)" % [BANDS[b-1][0],BANDS[b][0],str(strongest)])
	check(creatures>=60 and creatures<=100,"60 to 100 creatures in the region (%d)" % creatures)
	# At least one road further out is dangerous: a hunting den beside it.
	var risky := []
	for d in map.dens:
		if d.at.distance_to(font)>450.0 and Encounter.KINDS[d.creature].habit in ["pack","territorial","roamer"] and near_road(d.at,6.0):
			risky.append(d.name)
	check(not risky.is_empty(),"a road further out is dangerous")
	# The suites' green on the Highsward (tests/places.gd) stays out of
	# every creature's reach: no den, patrol or roaming round comes near it.
	var green: Rect2 = Places.AREA
	var e := Encounter.new(motion)
	var closest := INF
	for s in e.actors:
		var reach: float = s.definition.get("patrol_reach",0.0)+s.definition.get("aggro_radius",0.0)+s.definition.spread*1.6
		for p in [s.den]+Array(s.round_points):
			closest = minf(closest,green_distance(green,p)-reach)
	check(closest>5.0,"the suites' green is out of every creature's reach (%.1f m to spare)" % closest)
	var beyond := 0
	for d in map.dens:
		if d.at.x>950.0:
			beyond += 1
	check(beyond>=3,"dens beyond the river (%d)" % beyond)
	print("Danger by band %s, strongest %s, risky roads %s, creatures %d" % [str(means),str(strongest),str(risky),creatures])

# ------------------------------------------------------------ old saves

func migration():
	var path := "user://west-saves/"
	var w = World.new(Motion.new(),path)
	check(w.join("Hollis",2)=="","join")
	var g = w.people.Hollis
	var book = g.book
	book.glints = 17
	book.add("silk")
	book.collect("master","Fitness")
	book.debt = 9
	var practice: int = book.practice
	var bag: Dictionary = book.bag.duplicate()
	var worn: Dictionary = book.worn.duplicate()
	var lessons: Dictionary = book.lessons.duplicate()
	g.fight.motion.point = map.font_point()+Vector2(40,5)
	g.dirty = true
	w.checkpoint(g)
	w.leave("Hollis")
	# The same traveller as a version 8 archive standing in old Kettlewick.
	var file := ProjectSettings.globalize_path(path+"Hollis.json")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path+"Hollis.json"))
	check(saved.version==10.0,"archives are version 10")
	saved.version = 8.0
	saved.state.x = 50.0
	saved.state.n = 22.0
	var out := FileAccess.open(file,FileAccess.WRITE)
	out.store_string(JSON.stringify(saved))
	out.close()
	var again = World.new(Motion.new(),path)
	check(again.join("Hollis",3)=="","an old archive opens")
	var h = again.people.Hollis
	check(h.fight.motion.point.distance_to(map.start_point())<1.5,"a traveller from the old map wakes at the font (%s)" % h.fight.motion.point)
	check(h.book.glints==17 and h.book.bag==bag and h.book.worn==worn and h.book.lessons==lessons and h.book.practice==practice and h.book.debt==9,"coins, bag, wardrobe, training and debt kept")
	# A current save keeps its place.
	h.fight.motion.point = map.font_point()+Vector2(40,5)
	h.dirty = true
	again.checkpoint(h)
	again.leave("Hollis")
	var third = World.new(Motion.new(),path)
	third.join("Hollis",4)
	check(third.people.Hollis.fight.motion.point.distance_to(map.font_point()+Vector2(40,5))<.01,"a new save keeps its place")
	# Solo: the same rule through the wardrobe.
	var fight := Encounter.new(Motion.new())
	var solo := Wardrobe.new()
	solo.bind(fight)
	saved.state.x = 31.0
	saved.state.n = -170.0
	solo.restore_record(saved.duplicate(true))
	check(fight.motion.point.distance_to(map.start_point())<1.5 and solo.glints==17 and solo.debt==9,"solo: an old save wakes at the font with its coins")
