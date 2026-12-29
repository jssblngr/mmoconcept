# Can everything be got to on foot? (0.38c as tests/west.gd, on today's land
# since 0.91). The whole Reach and the hive are flooded from the arrival point
# in half-metre squares, by the rule a traveller's own feet follow
# (Motion.clear_spot): every den, creature, resident, font, gate and shared
# place must be joined to it, those that lie beyond a hidden way only by that
# way. The outer edge is closed all round, markers stand on open ground, roads
# meet across tile edges, creatures cross the bridges as travellers do, nobody
# is set upon where they wake, and travellers saved on the retired map wake at
# the font with everything they own.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/reach.gd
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

# The land as bits, one for each square half a metre wide: for every tile 384
# rows from the south, each of eight words with 48 squares, the westernmost
# lowest. Whole words are filled at once, or this would take many minutes.
const CELL := .5
const ROWS := 384
const WORDS := 8
const BITS := 48
const NEXT := [Vector2i(0,-1),Vector2i(0,1),Vector2i(-1,0),Vector2i(1,0)]

# Where only some can go, and the way there. Anything anywhere else has to be
# reachable by a newcomer on their first day. tests/ways.gd, tests/lagoon.gd
# and tests/hive.gd walk these ways themselves.
const BEYOND := {
	"LowTide": Rect2(660,1940,200,200),              # Ebbrock, off Smuggler's Rest
	"Causeway": Rect2(1340,6042,200,260),            # the islet in the Moonpool
	"HiveCrack": Rect2(12864,3456,192,192),          # the Old Cut, under the ground
}

var failures := 0
var map
var motion: Motion
var open := {}          # tile -> its squares a traveller could stand on
var reached := {}       # tile -> its squares joined to the arrival point
var touched := {}       # tiles to look at again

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
	var started := Time.get_ticks_msec()
	read_land()
	motion = Motion.new()
	motion.index_map()
	for key in map.tiles:
		motion.index_chunk(key)
	lay_out()
	feet_agree()
	print("The land laid out in %.1f s" % [(Time.get_ticks_msec()-started)/1000.0])
	started = Time.get_ticks_msec()
	first_day()
	print("Walked over in %.1f s" % [(Time.get_ticks_msec()-started)/1000.0])
	beyond()
	closed()
	markers()
	roads()
	bridges()
	borrowed()
	old_saves()
	print("Reach failures %d" % failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ the land

# Every tile from its file and what blocks on it, on all the threads there are.
func read_land():
	Ground.prime()
	var keys: Array = map.tile_keys.keys()
	var said := []
	var got := []
	got.resize(keys.size())
	for key in keys:
		var list: Array[String] = []
		said.append(list)
	side_by_side(keys.size(),func(i): got[i] = Map.read_chunk(map.folder,keys[i],said[i]))
	for i in keys.size():
		check(got[i]!=null and said[i].is_empty(),"tile %s is read %s" % [Map.tile_name(keys[i]),said[i]])
		map.tiles[keys[i]] = got[i]
	side_by_side(keys.size(),func(i): Map.collide(got[i],map.tiles))

func side_by_side(count: int,work: Callable):
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work,count))

func lay_out():
	var keys: Array = map.tiles.keys()
	var got := []
	got.resize(keys.size())
	var twice := PackedInt64Array()      # twelve bits, each written twice
	for k in 4096:
		var wide := 0
		for b in 12:
			if k>>b&1:
				wide |= 3<<(b*2)
		twice.append(wide)
	side_by_side(keys.size(),func(i): got[i] = squares(keys[i],twice))
	for i in keys.size():
		open[keys[i]] = got[i]
	# Inside a house its own walls count.
	for key in map.tiles:
		for plan in map.tiles[key].buildings:
			var lo := cell_of(plan.bounds.position)
			var hi := cell_of(plan.bounds.end)
			for j in range(lo.y,hi.y+1):
				for i in range(lo.x,hi.x+1):
					if plan.bounds.has_point(centre(Vector2i(i,j))):
						put(open,Vector2i(i,j),motion.clear_spot(centre(Vector2i(i,j)),0))

# The rule of Motion.clear_spot for a whole tile at once: open ground, outside
# every circle and straight run, those of the tiles about it too.
func squares(key: Vector2i,twice: PackedInt64Array) -> PackedInt64Array:
	var tile = map.tiles[key]
	var out := PackedInt64Array()
	out.resize(ROWS*WORDS)
	for r in Ground.PIXELS:
		var j := (Ground.PIXELS-1-r)*2
		for w in Ground.WORDS:
			var bits: int = tile.open[r*Ground.WORDS+w]
			var low: int = twice[bits&4095]|twice[bits>>12&4095]<<24
			var high: int = twice[bits>>24&4095]|twice[bits>>36&4095]<<24
			for up in 2:
				out[(j+up)*WORDS+w*2] = low
				out[(j+up)*WORDS+w*2+1] = high
	var corner := Map.origin(key)
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var other = map.tiles.get(key+Vector2i(dx,dy))
			if not other:
				continue
			for o: Vector3 in other.loose:
				var at := Vector2(o.x,o.y)-corner
				if at.x+o.z>0 and at.y+o.z>0 and at.x-o.z<Map.TILE and at.y-o.z<Map.TILE:
					cut(out,at,at,o.z-.001)
			for run: AABB in other.segments:
				var a := Vector2(run.position.x,run.position.y)-corner
				var b := Vector2(run.size.x,run.size.y)-corner
				var r: float = run.position.z
				if maxf(a.x,b.x)+r>0 and maxf(a.y,b.y)+r>0 and minf(a.x,b.x)-r<Map.TILE and minf(a.y,b.y)-r<Map.TILE:
					cut(out,a,b,r-.001)
	return out

# Close (or open) every square of a tile whose middle lies within r of the line
# from a to b, both measured from the tile's corner.
func cut(cells: PackedInt64Array,a: Vector2,b: Vector2,r: float,shut:=true):
	var along := b-a
	var length := along.length()
	for j in range(maxi(ceili((minf(a.y,b.y)-r)/CELL-.5),0),mini(floori((maxf(a.y,b.y)+r)/CELL-.5),ROWS-1)+1):
		var y := (j+.5)*CELL
		var west := INF
		var east := -INF
		# The round ends, then the straight part between them.
		for end: Vector2 in [a,b]:
			var left := r*r-(y-end.y)*(y-end.y)
			if left>0:
				west = minf(west,end.x-sqrt(left))
				east = maxf(east,end.x+sqrt(left))
		if length>0:
			var from := -INF
			var to := INF
			var t := along/length
			# Along the run from none to all of it, and at most r to the side.
			for bound in [[t.x,(y-a.y)*t.y,0.0,length],[t.y,-(y-a.y)*t.x,-r,r]]:
				if absf(bound[0])<1e-6:
					if bound[1]<=bound[2] or bound[1]>=bound[3]:
						to = -INF
				else:
					var p: float = (bound[2]-bound[1])/bound[0]
					var q: float = (bound[3]-bound[1])/bound[0]
					from = maxf(from,minf(p,q))
					to = minf(to,maxf(p,q))
			if from<to:
				west = minf(west,a.x+from)
				east = maxf(east,a.x+to)
		var i0 := maxi(ceili(west/CELL-.5),0) if west<INF else 1
		var i1 := mini(floori(east/CELL-.5),WORDS*BITS-1) if west<INF else 0
		while i0<=i1:
			var w := i0/BITS
			var last := mini(i1,w*BITS+BITS-1)
			var mask := ((1<<(last-i0+1))-1)<<(i0-w*BITS)
			if shut:
				cells[j*WORDS+w] &= ~mask
			else:
				cells[j*WORDS+w] |= mask
			i0 = last+1

func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func centre(c: Vector2i) -> Vector2:
	return (Vector2(c)+Vector2(.5,.5))*CELL

func at_cell(cells: Dictionary,c: Vector2i) -> bool:
	var key := Vector2i(floori(c.x/float(ROWS)),floori(c.y/float(ROWS)))
	if not cells.has(key):
		return false
	var i := c.x-key.x*ROWS
	return cells[key][(c.y-key.y*ROWS)*WORDS+i/BITS]>>(i%BITS)&1

func put(cells: Dictionary,c: Vector2i,on: bool):
	var key := Vector2i(floori(c.x/float(ROWS)),floori(c.y/float(ROWS)))
	if not cells.has(key):
		return
	var i := c.x-key.x*ROWS
	var k := (c.y-key.y*ROWS)*WORDS+i/BITS
	if on:
		cells[key][k] |= 1<<(i%BITS)
	else:
		cells[key][k] &= ~(1<<(i%BITS))
	touched[key] = true

# All this is worth nothing unless it says of a place what the feet say.
func feet_agree():
	var dice := RandomNumberGenerator.new()
	dice.seed = 91
	var keys: Array = map.tiles.keys()
	var differ := 0
	var shut := 0
	for n in 24000:
		var key: Vector2i = keys[dice.randi_range(0,keys.size()-1)]
		var c := key*ROWS+Vector2i(dice.randi_range(0,ROWS-1),dice.randi_range(0,ROWS-1))
		# Half of them beside something that stands there, where it matters.
		var about: Array = map.tiles[key].loose
		if n%2 and about:
			var o: Vector3 = about[dice.randi_range(0,about.size()-1)]
			c = cell_of(Vector2(o.x,o.y)+Vector2.from_angle(dice.randf()*TAU)*o.z*dice.randf_range(.8,1.3))
		var feet: bool = motion.clear_spot(centre(c),0)
		shut += 0 if feet else 1
		# (A place on the very rim may round either way: two millimetres.)
		if at_cell(open,c)!=feet and not range(8).any(func(k): return motion.clear_spot(centre(c)+Vector2.from_angle(k*TAU/8)*.002,0)!=feet):
			differ += 1
			if differ<=5:
				printerr("  at %s the feet say %s" % [centre(c),"open" if feet else "shut"])
	check(differ==0,"the squares agree with the traveller's feet (%d of 24000 differ)" % differ)
	check(shut>4000 and shut<20000,"open and shut places were both asked about (%d shut)" % shut)

# ------------------------------------------------------------ walking over it

# From every square reached so far on, until nothing is added.
func flood():
	while touched:
		var key: Vector2i = touched.keys()[0]
		touched.erase(key)
		if not open.has(key):
			continue
		var before: PackedInt64Array = reached[key].duplicate()
		var cells: PackedInt64Array = reached[key]
		fill(cells,open[key],NEXT.map(func(d): return reached.get(key+d,PackedInt64Array())))
		reached[key] = cells
		# Whoever lies beside an edge that gained something looks again.
		var gained := [false,false,false,false]
		for w in WORDS:
			gained[0] = gained[0] or cells[w]!=before[w]
			gained[1] = gained[1] or cells[(ROWS-1)*WORDS+w]!=before[(ROWS-1)*WORDS+w]
		for j in ROWS:
			gained[2] = gained[2] or (cells[j*WORDS]^before[j*WORDS])&1
			gained[3] = gained[3] or (cells[j*WORDS+WORDS-1]^before[j*WORDS+WORDS-1])>>(BITS-1)
		for d in 4:
			if gained[d] and open.has(key+NEXT[d]):
				touched[key+NEXT[d]] = true

# One tile: up it and down it again, each row taking what the last one had.
func fill(cells: PackedInt64Array,ground: PackedInt64Array,about: Array):
	var south: PackedInt64Array = about[0]
	var north: PackedInt64Array = about[1]
	var west: PackedInt64Array = about[2]
	var east: PackedInt64Array = about[3]
	var more := true
	var up := true
	var still := 0
	while still<2:
		more = false
		for n in ROWS:
			var j := n if up else ROWS-1-n
			var k := j*WORDS
			# Twice along the row, so that what comes in at one end gets to the other.
			for pass_ in 2:
				var added := false
				for m in WORDS:
					var w := m if pass_==0 else WORDS-1-m
					var free := ground[k+w]
					var have := cells[k+w]
					if have==free:
						continue
					var x := have
					if j>0:
						x |= cells[k+w-WORDS]
					elif south:
						x |= south[(ROWS-1)*WORDS+w]
					if j<ROWS-1:
						x |= cells[k+w+WORDS]
					elif north:
						x |= north[w]
					if w>0:
						x |= cells[k+w-1]>>(BITS-1)
					elif west:
						x |= west[k+WORDS-1]>>(BITS-1)
					if w<WORDS-1:
						x |= (cells[k+w+1]&1)<<(BITS-1)
					elif east:
						x |= (east[k]&1)<<(BITS-1)
					x &= free
					if x==0:
						continue
					# Along the open squares to either side, in doubling steps.
					var a := free
					var b := free
					for s in [1,2,4,8,16,32]:
						x |= a&(x<<s)
						a &= a<<s
						x |= b&(x>>s)
						b &= b>>s
					if x==have:
						continue
					cells[k+w] = x
					added = true
				if not added:
					break
				more = true
		up = not up
		still = 0 if more else still+1

func area() -> Array:
	var land := 0
	var below := 0
	for key in reached:
		var n := 0
		for word in reached[key]:
			while word:
				word &= word-1
				n += 1
		if Ground.deep(key):
			below += n
		else:
			land += n
	return [land*CELL*CELL/1e6,below*CELL*CELL/1e6]

func near(p: Vector2,within: float) -> bool:
	var lo := cell_of(p-Vector2.ONE*within)
	var hi := cell_of(p+Vector2.ONE*within)
	for j in range(lo.y,hi.y+1):
		for i in range(lo.x,hi.x+1):
			if at_cell(reached,Vector2i(i,j)) and centre(Vector2i(i,j)).distance_to(p)<=within:
				return true
	return false

# What a newcomer can walk to: no hidden way, no toll paid.
func first_day():
	for key in open:
		var none := PackedInt64Array()
		none.resize(ROWS*WORDS)
		reached[key] = none
	touched.clear()
	for gate in map.gates:
		var side: Vector2 = gate.along.orthogonal()*gate.half
		stamp(gate.at-side,gate.at+side,.6,true)
	touched.clear()
	check(at_cell(open,cell_of(map.start_point())),"the arrival point is open")
	put(reached,cell_of(map.start_point()),true)
	explore()
	var size := area()
	print("On the first day %.2f km² above ground and %.2f below" % size)
	check(size[0]>20 and size[1]>.02,"the land and the hive open up (%.2f and %.2f km²)" % size)

# Close or open what lies along a line, in every tile it touches.
func stamp(a: Vector2,b: Vector2,r: float,shut: bool):
	var lo := Map.key_at(a.min(b)-Vector2.ONE*r)
	var hi := Map.key_at(a.max(b)+Vector2.ONE*r)
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key := Vector2i(x,y)
			if open.has(key):
				var cells: PackedInt64Array = open[key]
				cut(cells,a-Map.origin(key),b-Map.origin(key),r,shut)
				open[key] = cells
				touched[key] = true

# The flood, and on through every doorway it comes to.
func explore():
	flood()
	var more := true
	while more:
		more = false
		for s in map.seams:
			var there: Vector2 = s.at+s.shift
			for seam in map.seams:
				if seam.name==s.to and near(s.at-s["in"]*1.5,.6) and not near(there-seam["in"]*1.5,.6):
					put(reached,cell_of(there-seam["in"]*1.5),true)
					more = true
		flood()

# One after another the hidden ways are opened. Each brings what lives beyond it
# within reach, and nothing else in the world had been out of it.
func beyond():
	var e := Encounter.new(motion)
	var kept := lost(e)
	for name in BEYOND:
		var land: Rect2 = BEYOND[name]
		var there := kept.filter(func(one): return land.has_point(one[1]))
		check(not there.is_empty(),"something is kept from whoever doesn't know %s" % name)
		kept = kept.filter(func(one): return not land.has_point(one[1]))
	for one in kept.slice(0,20):
		check(false,"%s at %s can be reached on foot on the first day" % one)
	check(kept.is_empty(),"nothing else is out of a newcomer's reach (%d)" % kept.size())
	for way in map.ways:
		check(near(way.a,1.0) or near(way.b,1.0) or BEYOND.has(way.name),"%s begins where a traveller can get to" % way.name)
		stamp(way.a,way.b,way.r,false)
		explore()
		if BEYOND.has(way.name):
			var still := lost(e).filter(func(one): return BEYOND[way.name].has_point(one[1]))
			check(still.is_empty(),"%s leads to all that lies beyond it %s" % [way.name,still.slice(0,5)])
	kept = lost(e)
	check(kept.is_empty(),"with every way open all the world can be walked to %s" % [kept.slice(0,5)])
	print("With every hidden way %.2f km² above ground and %.2f below, %d dens, %d residents, %d creatures" % (area()+[map.dens.size(),Residents.PEOPLE.size(),e.actors.size()]))

# What nobody can get to now, as [what it is, where].
func lost(e) -> Array:
	var out := []
	for d in map.dens:
		if not near(d.at,.5):
			out.append(["den "+d.name,d.at])
	for id in Residents.PEOPLE:
		if not near(Residents.PEOPLE[id].home,Residents.REACH-.25):
			out.append(["resident "+id,Residents.PEOPLE[id].home])
	for list in [map.fonts,map.arrivals,map.gates,map.targets,map.sites]:
		for d in list:
			if not near(d.at,1.0):
				out.append([d.name,d.at])
	# Birds stand and seals lie in the shallows, where only the eye follows. So do the animals
	# of the lakes (0.100), and a candle moth sleeps on a trunk. Their dens are looked at above.
	for s in e.actors:
		if s.definition.habit not in ["flock","wary","diver","builder","romp","torchmoth"] and not near(s.point,3.0):
			out.append([s.definition.id+" of "+str(s.den),s.point])
	return out

# The land ends in cliff, water or thick wood, never in an invisible wall:
# nobody gets to the outermost squares of what is built.
func closed():
	var leaks := 0
	for key in reached:
		var cells: PackedInt64Array = reached[key]
		for d in 4:
			if open.has(key+NEXT[d]):
				continue
			for k in ROWS:
				var i: int = [k,k,0,ROWS-1][d]
				var j: int = [0,ROWS-1,k,k][d]
				if cells[j*WORDS+i/BITS]>>(i%BITS)&1:
					leaks += 1
					if leaks<=5:
						printerr("  the edge is open at %s" % centre(key*ROWS+Vector2i(i,j)))
	check(leaks==0,"the outer edge is closed (%d squares reached on it)" % leaks)

# ------------------------------------------------------------ markers

func markers():
	for d in map.dens:
		# (Gulls and herons may stand in the shallows.)
		check(motion.clear_spot(d.at,0) or Encounter.KINDS[d.creature].habit=="flock","den %s stands on open ground" % d.name)
	for f in map.fonts+map.arrivals:
		check(motion.clear_spot(f.at,0),"%s stands on open ground" % f.name)
	for id in map.residents:
		check(Residents.PEOPLE.has(id) and Residents.PEOPLE[id].home==map.residents[id].at,"resident %s stands at their marker" % id)
	for id in Residents.PEOPLE:
		check(not map.blocked(Residents.PEOPLE[id].home),"resident %s is not on water or cliff" % id)
	# Whoever wakes at a font is left alone there: nothing that lives anywhere
	# comes, or even looks, within forty metres of one.
	var e := Encounter.new(motion)
	for f in map.fonts+[{"name":"the green the suites borrow","at":Places.AREA.get_center()}]:
		var spare := INF
		var whose := ""
		for s in e.actors:
			if not s.definition.get("damage",0.0):
				continue
			var reach: float = s.definition.get("patrol_reach",0.0)+s.definition.get("aggro_radius",0.0)+s.definition.spread*1.6
			for p in [s.den]+Array(s.round_points):
				if f.at.distance_to(p)-reach<spare:
					spare = f.at.distance_to(p)-reach
					whose = "%s of %s" % [s.definition.id,s.den]
		check(spare>40,"%s is quiet: the nearest danger is %.0f m off (%s)" % [f.name,spare,whose])
	# The further from Pebblewick, the harder it bites (0.39).
	var rings := [300.0,1000.0,2200.0,INF]
	var bites := [0.0,0.0,0.0,0.0]
	var count := [0,0,0,0]
	for s in e.actors:
		if s.den.x>=Map.TILE*Ground.DEEP or not s.definition.get("damage",0.0):
			continue
		var far: float = s.den.distance_to(map.font_point())
		var ring: int = rings.find_custom(func(r): return far<r)
		bites[ring] += s.definition.damage/s.definition.bite_interval*s.definition.health
		count[ring] += 1
	for k in 4:
		bites[k] = snappedf(bites[k]/maxi(count[k],1),.1)
	check(bites[0]<bites[1] and bites[1]<bites[2] and bites[2]<bites[3],"danger grows with the distance from Pebblewick %s" % [bites])
	print("Danger within 300 m, 1000 m, 2200 m of Pebblewick and beyond: %s, of %s that bite" % [bites,count])

# ------------------------------------------------------------ roads

# The paint of a road never stops at a tile edge: wherever one of the roads
# (tests/roads.json) passes from a tile to the next, there is as much of a road
# on the one side as on the other. That they can be walked from end to end is
# tests/roads.gd.
func roads():
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/roads.json"))
	var crossed := 0
	var painted := 0
	for name in lines:
		var line: Array = lines[name].map(func(p): return Vector2(p[0],p[1]))
		var before: Vector2 = line[0]
		for n in line.size()-1:
			var steps := ceili(line[n].distance_to(line[n+1])*2)
			for k in range(1,steps+1):
				var p: Vector2 = line[n].lerp(line[n+1],float(k)/steps)
				if Map.key_at(p)!=Map.key_at(before):
					crossed += 1
					painted += 1 if road_at(p) else 0
					check(road_at(before)==road_at(p),"%s goes on over the tile edge at %s" % [name,p.snappedf(.1)])
				before = p
	check(crossed>150 and painted>crossed*.8,"the roads were followed over their tile edges (%d, %d of them painted)" % [crossed,painted])

func road_at(p: Vector2) -> bool:
	for dy in [-1.5,-.75,0.0,.75,1.5]:
		for dx in [-1.5,-.75,0.0,.75,1.5]:
			var q := p+Vector2(dx,dy)
			if Map.key_at(q)==Map.key_at(p) and map.kind_at(q) in [Ground.EARTH,Ground.COBBLES,Ground.DECK]:
				return true
	return false

# ------------------------------------------------------------ bridges

# Creatures cross a bridge as travellers do, both ways and dry, and beside it
# the river stops them both.
const BRIDGES := {
	"Saint Jonn's Bridge": [Vector2(3078,5176),Vector2(3396,5176)],
	"Chum's Toll": [Vector2(4652,3850),Vector2(4866,3850)],
	"the mill road's bridge": [Vector2(5004,5420),Vector2(5198,5420)],
	"Tamarak's long walk": [Vector2(4112,1764),Vector2(4380,1764)],
}

func bridges():
	var e := Encounter.new(motion)
	for gate in map.gates:
		motion.passes["gate "+gate.gate] = true
	var beast = e.actors[e.actors.find_custom(func(s): return s.definition.id=="bristleback")]
	for name in BRIDGES:
		var a: Vector2 = BRIDGES[name][0]
		var b: Vector2 = BRIDGES[name][1]
		check(motion.clear_spot(a,0) and motion.clear_spot(b,0),"%s: both banks open" % name)
		var wet := 0
		for k in int(a.distance_to(b)):
			wet += 1 if map.kind_at(a.move_toward(b,k)+Vector2(0,9))==Ground.WATER else 0
		check(wet>20,"%s: there is water to cross (%d m)" % [name,wet])
		for way in [[a,b,"east"],[b,a,"west"]]:
			motion.point = way[0]
			motion.velocity = Vector2.ZERO
			var dry := true
			for i in 60*80:
				motion.step(motion.point.direction_to(way[1]),true,DT)
				dry = dry and not map.blocked(motion.point)
				if motion.point.distance_to(way[1])<1.0:
					break
			check(dry and motion.point.distance_to(way[1])<1.0,"%s: a traveller crosses %s (at %s)" % [name,way[2],motion.point])
			beast.point = way[0]
			for i in 60*160:
				e.move_creature(beast,way[1],beast.definition.chase_speed*DT)
				dry = dry and not map.blocked(beast.point)
				if beast.point.distance_to(way[1])<.5:
					break
			check(dry and beast.point.distance_to(way[1])<.6,"%s: a creature crosses %s (at %s)" % [name,way[2],beast.point])

# ------------------------------------------------------------ borrowed places

# The mechanics suites borrow a green east of Pebblewick (tests/places.gd). Say
# so plainly if a tile edit fills it.
func borrowed():
	var blocked := 0
	var lowest := INF
	var highest := -INF
	for x in range(int(Places.AREA.position.x),int(Places.AREA.end.x)):
		for n in range(int(Places.AREA.position.y),int(Places.AREA.end.y)):
			var p := Vector2(x,n)
			if not motion.clear_spot(p,0):
				blocked += 1
			lowest = minf(lowest,map.height(p))
			highest = maxf(highest,map.height(p))
	check(blocked==0 and highest-lowest<.5,"the green the tests borrow (%s) is open and level: %d blocked spots, %.2f m rise. Keep it clear in tile 8_20 or move tests/places.gd" % [Places.AREA,blocked,highest-lowest])

# ------------------------------------------------------------ old saves

# A traveller of version 8 (0.38), who stood in old Kettlewick. tests/chunking.gd
# does the same for version 10.
func old_saves():
	var path := "user://reach-saves/"
	var w = World.new(Motion.new(),path)
	check(w.join("Hollis",2)=="","join")
	var g = w.people.Hollis
	var book = g.book
	book.glints = 17
	book.add("silk")
	book.collect("master","Fitness")
	book.debt = 9
	var bag: Dictionary = book.bag.duplicate()
	var worn: Dictionary = book.worn.duplicate()
	var lessons: Dictionary = book.lessons.duplicate()
	var practice: float = book.practice
	var spot: Vector2 = map.font_point()+Vector2(40,5)
	g.fight.motion.point = spot
	g.dirty = true
	w.checkpoint(g)
	w.leave("Hollis")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path+"Hollis.json"))
	var again = World.new(Motion.new(),path)
	again.join("Hollis",3)
	check(again.people.Hollis.fight.motion.point.distance_to(spot)<.01,"a save of today keeps its place")
	again.leave("Hollis")
	saved.version = 8.0
	Places.before_hands(saved)
	saved.state.x = 50.0
	saved.state.n = 22.0
	FileAccess.open(path+"Hollis.json",FileAccess.WRITE).store_string(JSON.stringify(saved))
	again = World.new(Motion.new(),path)
	check(again.join("Hollis",4)=="","an old archive opens")
	var h = again.people.Hollis
	check(h.fight.motion.point.distance_to(map.start_point())<1.5,"a traveller from the old map wakes at the font (%s)" % h.fight.motion.point)
	check(h.book.glints==17 and h.book.bag==bag and h.book.worn==worn and h.book.lessons==lessons and h.book.practice==practice and h.book.debt==9,"coins, bag, wardrobe, training and debt are kept")
	# Solo: the same rule through the wardrobe.
	var fight := Encounter.new(Motion.new())
	var solo := Wardrobe.new()
	solo.bind(fight)
	saved.state.x = 31.0
	saved.state.n = -170.0
	solo.restore_record(saved.duplicate(true))
	check(fight.motion.point.distance_to(map.start_point())<1.5 and solo.glints==17 and solo.debt==9,"solo: an old save wakes at the font with its coins")
