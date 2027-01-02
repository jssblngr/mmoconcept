extends RefCounted

# Map coordinates are east and north. Obstacles are circles expanded by body radius.
const Weather = preload("res://weather.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Trails = preload("res://trails.gd")
const Fallow = preload("res://fallow.gd")
const PITCH := 34.0
# Where a fresh or departing traveller appears: the arrival marker beside the
# font (world/map.gd).
static var START: Vector2 = Map.shared().start_point()
var point := START
var storey := 0  # signed, street level is zero
var velocity := Vector2.ZERO
var walls: Array[Rect2] = []
var obstacles: Array[Vector3] = []
var max_speed := 6.5
var acceleration := 24.0
var friction := 13.0
var brake := 46.0

# Immutable after landscape and resident placement. Cells retain original
# collision order, including neighbors a contact correction could push into.
# The lists in these three are shared with the tiles they come from, and with other
# walkers: to add to one, put a new one in its place.
const CELL := Map.CELL
var circles := {}
# Straight runs (map.gd segments: capsules) by cell, pushed against before
# circles, so a wall or the side of a house slides instead of catching.
var lines := {}
# Prop circles alone (not the shore circles that line painted water and
# cliff), by cell: what still holds inside a way (constrain).
var props := {}
# Chunks (192 m tiles) currently indexed into circles/props/lines (0.42).
var indexed_chunks := {}
# What stands on a chunk may reach over its edge, by 8.74 m at most (a house at Sinners
# Refuge), and a push may carry somebody 3 m on. So whoever asks about a place has every
# chunk this near to it laid out first (lay_out). tests/edges.gd holds the tiles to it.
const OVER := 12.0
# What there is on each plot of ground four metres square, by chunk. Most of the
# land has nothing on it, and nobody need ask there after walls, doorways,
# causeways, gates and ice at every step. Looked at when somebody first comes
# there. Only a way to be quicker: with it or without, a step ends in the same
# place to the last bit.
var plots := {}
const PLOT := 4.0
const ROW := 48              # plots along a chunk
const SEEN := 1              # it has been looked at, and there is
const SOLID := 2             # something to push against
const WET := 4               # water or a cliff, or either close by
const SEAM := 8              # a doorway to somewhere else close by
const WAY := 16              # a concealed or shared way
const GATE := 32             # a barred gate close by
const BUILT := 64            # a house, or one close by
const RAISED := 128          # a bridge, a pier or a stair
const ANYTHING := 254        # not known, so all of it
class Plots:
	var tile
	var marks := PackedByteArray()
	var cold := PackedFloat32Array()   # and how cold it gets at most (weather.gd)
	var turn := 0            # how often it had to be looked at afresh

	func _init(of):
		tile = of
		marks.resize(ROW*ROW)
		cold.resize(ROW*ROW)
# The authored tile world (world/map.gd). Its edges and painted water hold
# for every motion; its circles join the cell index in index_map or index_chunk.
var map = Map.shared()
var fallback: Array = []
# Residents standing about, as circles (folk.gd keeps this list; it changes
# as they come and go, so it is never baked or indexed). One list is shared
# by everyone in the world, and a client holds the same one for prediction.
var bodies: Array = []
# What works put in the way (making/solids.gd), by cell: a standing tree, a
# log. Shared by everyone in the world, like bodies.
var made := {}
# The snow and ice underfoot (weather.gd), one for everyone in the world. null
# or a bare one changes nothing about walking.
var weather

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func index_map():
	circles.clear()
	lines.clear()
	props.clear()
	indexed_chunks.clear()
	plots.clear()
	for o in obstacles:
		index_circle(o)
		index_circle(o,props)
	map = Map.shared()
	fallback = []
	if map.lazy:
		# Boot fast: index only the 3x3 chunk neighbourhood around start_point.
		var home: Vector2i = map.key_at(map.start_point())
		for dy in [-1,0,1]:
			for dx in [-1,0,1]:
				var k := home+Vector2i(dx,dy)
				if map.has_chunk(k):
					index_chunk(k)
	elif map.circles:
		fallback = obstacles+map.loose
		for o in map.loose:
			index_circle(o)
		for o in map.loose_props:
			index_circle(o,props)
		for s in map.segments:
			index_line(s)

func index_chunk(key: Vector2i):
	if indexed_chunks.has(key) or not map.has_chunk(key):
		return
	var tile = map.ensure_chunk(key)
	if tile==null:
		return
	indexed_chunks[key] = tile
	if tile.cells.is_empty():
		tile.cells = Map.by_cell(tile)    # unless it was done ahead (world/ahead.gd)
	take_in(tile.cells[0],circles)
	take_in(tile.cells[1],props)
	take_in(tile.cells[2],lines)
	plots[key] = Plots.new(tile)
	look_again(key)

func evict_chunk(key: Vector2i):
	var tile = indexed_chunks.get(key)
	if tile==null:
		return
	indexed_chunks.erase(key)
	take_out(tile.cells[0],circles)
	take_out(tile.cells[1],props)
	take_out(tile.cells[2],lines)
	plots.erase(key)
	look_again(key)

# What stands on the edge of a chunk reaches into the next.
func look_again(key: Vector2i):
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var there: Plots = plots.get(key+Vector2i(dx,dy))
			if there:
				there.marks.fill(0)
				there.turn += 1

# What there is about p, and ANYTHING where that is not known.
func marks_at(p: Vector2) -> int:
	var there: Plots = plots.get(Vector2i(floori(p.x/Ground.TILE),floori(p.y/Ground.TILE)))
	if not there:
		return ANYTHING
	var at := int(p.y/PLOT)%ROW*ROW+int(p.x/PLOT)%ROW
	var marks := there.marks[at]
	return marks if marks else survey(there,at)

# Look a plot over. Generous everywhere: it is enough that something might matter
# to a step of a metre that ends here.
const STRIDE := 1.0
const HALF_DIAGONAL := PLOT*.7072
func survey(there: Plots,at: int) -> int:
	var tile = there.tile
	var corner: Vector2 = map.origin(tile.key)+Vector2(at%ROW,at/ROW)*PLOT
	var middle := corner+Vector2.ONE*PLOT*.5
	var area := Rect2(corner,Vector2.ONE*PLOT)
	# Once it is known there is nothing here, nobody asks again. So first whatever might
	# reach in from the next chunk.
	if map.lazy:
		lay_out(area)
	var wide := area.grow(2.5)
	var marks := SEEN
	if not walls.is_empty() or not map.lazy:
		marks |= SOLID
	for o: Vector3 in circles.get(cell_at(middle),[]):
		var spot := Vector2(o.x,o.y)
		if spot.distance_to(spot.clamp(corner,area.end))<o.z+.01:
			marks |= SOLID
			break
	for s: AABB in lines.get(cell_at(middle),[]):
		if middle.distance_to(Geometry2D.get_closest_point_to_segment(middle,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y)))<s.position.z+HALF_DIAGONAL+.01:
			marks |= SOLID
			break
	# The chunks it touches, or nearly.
	var about := {}
	for p: Vector2 in [wide.position,Vector2(wide.end.x,wide.position.y),Vector2(wide.position.x,wide.end.y),wide.end]:
		var key: Vector2i = map.key_at(p)
		if about.has(key):
			continue
		if not map.tiles.has(key):
			return ANYTHING      # beyond the edge of the land
		about[key] = map.tiles[key]
	for y in range(-2,int(PLOT)+3):
		for x in range(-2,int(PLOT)+3):
			var kind: int = map.kind_at(corner+Vector2(x,y))
			if kind==Ground.DECK:
				marks |= RAISED
			elif Ground.blocking(kind):
				marks |= WET
	for other in about.values():
		for plan in other.buildings:
			if plan.bounds.intersects(wide,true):
				marks |= BUILT
		for which in ["decks","ramps"]:
			for d in other.data.get(which,[]):
				if middle.distance_to(Vector2(d[0],d[1]))<Vector2(d[6],d[7]).length()+HALF_DIAGONAL+.5:
					marks |= RAISED
	for seam in map.seams:
		if absf(middle.x-seam.at.x)<5.0+seam.r+PLOT and absf(middle.y-seam.at.y)<5.0+seam.r+PLOT:
			marks |= SEAM
	for way in map.ways:
		if middle.distance_to(Geometry2D.get_closest_point_to_segment(middle,way.a,way.b))<way.r+HALF_DIAGONAL+STRIDE:
			marks |= WAY
	for gate in map.gates:
		if middle.distance_to(gate.at)<gate.half+BAR+HALF_DIAGONAL+2*STRIDE:
			marks |= GATE
	# The ground hardly rises or falls four metres on so small a square.
	var most := 0.0
	for p: Vector2 in [corner,area.end,middle,Vector2(corner.x,area.end.y),Vector2(area.end.x,corner.y)]:
		most = maxf(most,Weather.coldness(p,map.height(p)))
	there.cold[at] = most+.3
	there.marks[at] = marks
	return marks

# Lay out all there is about a place, over the edge of its chunk as well. Cheap where
# that is done already, and that is nearly always: a client does it ahead of its
# traveller (world/ahead.gd) and the server round everybody (world.gd wake_chunks).
func ensure_at(p: Vector2):
	if not map.lazy:
		return
	var there: Plots = plots.get(Vector2i(floori(p.x/Ground.TILE),floori(p.y/Ground.TILE)))
	if there and there.marks[int(p.y/PLOT)%ROW*ROW+int(p.x/PLOT)%ROW]:
		return                   # looked over, and so laid out first (survey)
	lay_out(Rect2(p,Vector2.ZERO))

func lay_out(area: Rect2):
	var from: Vector2i = map.key_at(area.position-Vector2.ONE*OVER)
	var to: Vector2i = map.key_at(area.end+Vector2.ONE*OVER)
	for y in range(from.y,to.y+1):
		for x in range(from.x,to.x+1):
			var key := Vector2i(x,y)
			if not indexed_chunks.has(key):
				index_chunk(key)

func take_in(theirs: Dictionary,into: Dictionary):
	for cell in theirs:
		var here = into.get(cell)
		into[cell] = theirs[cell] if here==null else here+theirs[cell]

func take_out(theirs: Dictionary,from: Dictionary):
	for cell in theirs:
		var here = from.get(cell)
		if here==null:
			continue
		if is_same(here,theirs[cell]):
			from.erase(cell)
			continue
		var left: Array = here.duplicate()
		for o in theirs[cell]:
			left.erase(o)
		if left.is_empty():
			from.erase(cell)
		else:
			from[cell] = left

# One thing by itself, not from a chunk.
func index_circle(o: Vector3,into:=circles):
	var its := {}
	Map.spread(o,its)
	take_in(its,into)

func _unindex_circle(o: Vector3,from: Dictionary):
	var its := {}
	Map.spread(o,its)
	take_out(its,from)

func index_line(s: AABB):
	for cell in Map.cells_of_run(s):
		lines[cell] = lines.get(cell,[])+[s]

func share_map(other):
	obstacles = other.obstacles
	walls = other.walls
	circles = other.circles
	lines = other.lines
	props = other.props
	indexed_chunks = other.indexed_chunks
	plots = other.plots
	map = other.map
	fallback = other.fallback
	bodies = other.bodies
	made = other.made
	weather = other.weather

func near(p: Vector2) -> Array:
	ensure_at(p)
	return obstacles if (circles.is_empty() and not map.lazy) else circles.get(cell_at(p),[])

func steer(offset: Vector2, height: float) -> Vector2:
	var distance := offset.length()/height
	var heading := Vector2(offset.x, -offset.y/sin(deg_to_rad(PITCH))).normalized()
	return heading * clampf((distance-0.027)/0.21,0,1)

# Slopes (0.41). Walking uphill is slower and downhill a little faster, by
# how steep the ground is along the way you are heading: the rise over the
# next PROBE metres. Gentle ground (under LEVEL) counts as flat, so a kerb
# or the lip of a bridge does not catch. The same for travellers and
# creatures, on the server and in each client's prediction. Prototype
# tuning (docs/decisions.md): a 10% climb is walked at about 0.86 of full
# speed, 20% at 0.66, 30% at 0.51, 40% at 0.39 and nothing slower than
# CLIMB; downhill gains up to DESCENT. A built stair (world/pieces/stair.gd)
# is made for climbing: never slower than STAIR, however steep.
const PROBE := 1.5
const LEVEL := .03
const CLIMB := .3
const STAIR := .6
const DESCENT := 1.12

static func pace(grade: float) -> float:
	var g := maxf(absf(grade)-LEVEL,0.0)
	if grade>0:
		return maxf(CLIMB,1.0/(1.0+2.0*g+6.0*g*g))
	return minf(1.0+.6*g,DESCENT)

# Rise per metre from p toward direction (positive uphill).
func grade(p: Vector2,direction: Vector2,level:=0) -> float:
	if direction.is_zero_approx():
		return 0.0
	var probe := p+direction.normalized()*PROBE
	if (marks_at(p)|marks_at(probe))&(BUILT|RAISED)==0:
		return (height_on(probe)-height_on(p))/PROBE
	var plan = map.building_at(p)
	if plan:
		# Do not sample through a rail or over a drop at the end of a ramp.
		var flight = plan.flight_at(p,level)
		if flight:
			return direction.normalized().dot(flight.run.normalized())*plan.rise/flight.run.length()
		if not plan.bounds.has_point(probe) or plan.flight_at(probe,level):
			return 0.0
	return (map.height(probe,level)-map.height(p,level))/PROBE

# Whether it is known of a place that no snow lies there now, and no water either.
func clear_of_snow(p: Vector2) -> bool:
	if marks_at(p)&WET:
		return false
	var there: Plots = plots.get(Vector2i(floori(p.x/Ground.TILE),floori(p.y/Ground.TILE)))
	return there!=null and there.cold[int(p.y/PLOT)%ROW*ROW+int(p.x/PLOT)%ROW]<weather.least()

# As map.height, where marks_at knows of nothing but the ground.
func height_on(p: Vector2) -> float:
	var key := Vector2i(floori(p.x/Ground.TILE),floori(p.y/Ground.TILE))
	var corner := Vector2(key)*Ground.TILE
	return Ground.height(plots[key].tile.posts,p.x-corner.x,p.y-corner.y)

# Snow and ice (0.59). Deep snow drags at every step, and what little of it
# hides the ground is slippery: whoever walks there gathers speed, turns and
# stops slowly. A slope as steep as SLIPS gives no foothold under snow, so
# nobody climbs it, and whoever stands on one slides down until it eases.
# Roads are trodden: thinner snow and a better hold, so none is ever closed.
# Boards, stairs and floors are swept. The same for travellers and creatures,
# on the server and in each client's prediction. Prototype tuning
# (docs/decisions.md): 10 cm is walked at .9 of the pace, 30 cm at .74 and
# 60 cm at .59.
const DRAG := .0115          # for each centimetre
const SLICK := .5            # how slippery snow is, once COVERS centimetres deep
const COVERS := 12.0
const GLASS := .93           # and bare ice
const ICED := .6             # and snow with ice under it
const LEAST := .13           # of the usual hold is left on the worst of it
const SLIPS := Vector2(.15,.21)  # a slope this steep is hard to climb, and cannot be
const KEEPS := .04           # and by so much steeper before it carries off whoever stands
const SLIDE := 2.6           # metres a second down such a slope
const TRODDEN := .4          # how much of the snow is left lying on a road
const TRACK := 10.0          # and the most there ever is, in centimetres
const HOLDS := .35           # a road's slope counts for this much less
const BANK := 4.0            # and so does a bank this close to water: nobody is kept out on the ice

# What is underfoot at p: x centimetres of snow to wade through, y how slippery
# it is, 0 to 1. Where others have trodden it down there is less of it, but it
# holds no better, so a path never opens a slope that snow has closed.
func underfoot(p: Vector2,level:=0) -> Vector2:
	var under := snowed(p,level)
	if under.x>0 and not weather.trails.patches.is_empty():
		under.x *= 1.0-Trails.FIRMS*weather.trails.at(p)
	return under

# Whether steps at p leave a path: snow deep enough, and no road.
func holds_trail(p: Vector2) -> bool:
	return map.covers(p) and not map.kind_at(p) in [Ground.EARTH,Ground.COBBLES] and snowed(p,storey).x>=Trails.SHALLOW

# The snow as it fell.
func snowed(p: Vector2,level:=0) -> Vector2:
	if weather==null or weather.bare or level!=0 or p.y<=Weather.BRIDGE or Ground.under(p):
		return Vector2.ZERO
	var kind: int = map.kind_at(p)
	if kind==Ground.DECK or map.building_at(p) or map.on_stair(p) or map.roofed(p):
		return Vector2.ZERO
	var c: float = Weather.coldness(p,map.height(p))
	if kind==Ground.WATER:
		var on := Weather.look(weather.drifts,c)
		return Vector2(on,lerpf(GLASS,ICED,smoothstep(0.0,COVERS,on)))
	var deep := Weather.look(weather.snow,c)*Weather.bare_ground(p)
	if kind==Ground.EARTH or kind==Ground.COBBLES:
		deep = minf(deep*TRODDEN,TRACK)
	return Vector2(deep,SLICK*smoothstep(0.0,COVERS,deep))

static func wade(deep: float) -> float:
	return 1.0/(1.0+deep*DRAG)

# How surely a slope this steep slides, when it is this slippery.
static func slides(steep: float,slip: float) -> float:
	return smoothstep(SLIPS.x,SLIPS.y,steep)*minf(slip/SLICK,1.0)

# Rise per metre at p, and the way it rises.
func slope_at(p: Vector2) -> Vector2:
	const REACH := 1.0
	return Vector2(map.height(p+Vector2(REACH,0))-map.height(p-Vector2(REACH,0)),
		map.height(p+Vector2(0,REACH))-map.height(p-Vector2(0,REACH)))/(2.0*REACH)

# The part of a step that snow leaves, and what it adds of its own: x how much
# of the pace is kept, y how slippery, and in the second the slide downhill.
func footing(p: Vector2,heading: Vector2,rising: float,level:=0) -> Array:
	if p.y<=Weather.BRIDGE or clear_of_snow(p):
		return []                # no snow lies south of it (snowed)
	var under := underfoot(p,level)
	if under.y<=0 and under.x<=0:
		return []
	var kind: int = map.kind_at(p)
	var road := kind==Ground.EARTH or kind==Ground.COBBLES or absf(Ground.from_shore(p.x,p.y))<BANK
	var ease := wade(under.x)
	var slip := Vector2.ZERO
	var tilt := slope_at(p)
	var steep := tilt.length()-(HOLDS if road else 0.0)
	var loose := slides(steep-KEEPS,under.y)
	if loose>0:
		slip = -tilt.normalized()*SLIDE*loose
	if rising>0 and not heading.is_zero_approx():
		ease *= 1.0-slides(rising-(HOLDS if road else 0.0),under.y)
	return [Vector2(ease,under.y),slip]

# A step on open ground, where most are taken: the same sums as step, and none
# of the questions. False, and nothing done, wherever there is anything to ask.
func step_in_the_open(heading: Vector2,active: bool,dt: float) -> bool:
	var here := point
	var key := Vector2i(floori(here.x/Ground.TILE),floori(here.y/Ground.TILE))
	var there: Plots = plots.get(key)
	if there==null:
		return false
	var marks := there.marks
	var at := int(here.y/PLOT)%ROW*ROW+int(here.x/PLOT)%ROW
	if marks[at]!=SEEN or (here.y>Weather.BRIDGE and weather!=null and not weather.bare and there.cold[at]>=weather.least()):
		return false
	var rate := friction
	var goal := Vector2.ZERO
	if active:
		if heading.is_zero_approx():
			rate = brake
		else:
			rate = acceleration
			var probe := here+heading.normalized()*PROBE
			if floori(probe.x/Ground.TILE)!=key.x or floori(probe.y/Ground.TILE)!=key.y or marks[int(probe.y/PLOT)%ROW*ROW+int(probe.x/PLOT)%ROW]!=SEEN:
				return false
			var posts: PackedFloat32Array = there.tile.posts
			var corner := Vector2(key)*Ground.TILE
			goal = heading*max_speed*pace((Ground.height(posts,probe.x-corner.x,probe.y-corner.y)-Ground.height(posts,here.x-corner.x,here.y-corner.y))/PROBE)
	var speed := velocity.move_toward(goal,rate*dt)
	var next := here+speed*dt
	if floori(next.x/Ground.TILE)!=key.x or floori(next.y/Ground.TILE)!=key.y or marks[int(next.y/PLOT)%ROW*ROW+int(next.x/PLOT)%ROW]!=SEEN:
		return false
	if not (absf(next.x-here.x)<STRIDE and absf(next.y-here.y)<STRIDE):
		return false
	for o: Vector3 in bodies:
		if absf(next.x-o.x)<o.z and absf(next.y-o.y)<o.z:
			return false
	if not made.is_empty() and made.has(cell_at(next)):
		return false
	velocity = speed
	point = next
	return true

func step(heading: Vector2, active: bool, dt: float):
	if storey==0 and step_in_the_open(heading,active,dt):
		return
	var rate := acceleration if active else friction
	if active and heading.is_zero_approx():
		rate = brake
	var goal := Vector2.ZERO
	var rising := grade(point,heading,storey) if active else 0.0
	if active:
		var ease := pace(rising)
		if ease<STAIR and (map.on_stair(point) or map.building_at(point)!=null):
			ease = STAIR
		goal = heading*max_speed*ease
	if weather!=null and not weather.bare:
		var foot := footing(point,heading,rising,storey)
		if foot:
			crossed = crossed or (map.kind_at(point)==Ground.WATER and frozen(point))
			goal = goal*foot[0].x+foot[1]
			# Letting go and stopping short lose the most to it.
			rate *= maxf(1.0-foot[0].y*(.9 if rate==acceleration else 1.1 if rate==brake else 1.25),LEAST)
	velocity = velocity.move_toward(goal, rate*dt)
	move_to(constrain(point, point + velocity*dt))

# Re-evaluate the landing on every accepted step, including a rollback
# when another traveller is standing across the middle of the flight. A step
# over a seam (0.49) comes out on its other side, with the same heading.
func move_to(p: Vector2):
	var marks := marks_at(p)
	if marks&(SEAM|BUILT)==0:
		point = p
		return
	if marks&SEAM and map.seams:
		var beyond: Vector2 = map.through(point,p)
		if beyond!=p:
			crossed = false     # by a door, which leads back again
		p = beyond
	point = p
	var plan = map.building_at(p)
	if plan:
		storey = plan.level_at(p,storey)

func shares_space(other) -> bool:
	return map.connected(point,storey,other.point,other.storey)

func height_at(p: Vector2) -> float:
	return map.height(p,storey)

# Out of a capsule along its normal: the part of a step along the wall is kept.
# Without edges, the straight runs of shore (map.gd EDGE) are passed over.
static func resolve_lines(next: Vector2,candidates: Array,origin: Vector2,edges:=true) -> Vector2:
	for s: AABB in candidates:
		if not edges and s.size.z!=0.0:
			continue
		var a := Vector2(s.position.x,s.position.y)
		var b := Vector2(s.size.x,s.size.y)
		var r := s.position.z
		var q := Geometry2D.get_closest_point_to_segment(next,a,b)
		var diff := next-q
		var d2 := diff.length_squared()
		if d2<r*r:
			if d2<1e-12:
				# Exactly on the line: back out on the side the step came from.
				diff = (b-a).orthogonal()
				if diff.dot(origin-q)<0:
					diff = -diff
			next = q+diff.normalized()*r
	return next

func resolve_circles(next: Vector2, candidates: Array) -> Vector2:
	var start := next
	for o: Vector3 in candidates:
		var diff := next - Vector2(o.x,o.y)
		if diff.length_squared() < o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
			# Overlapping border rocks can propagate a correction beyond
			# the cell padding when starting inside inaccessible terrain.
			var everything: Array = obstacles if fallback.is_empty() else fallback
			if next.distance_squared_to(start)>9 and not is_same(candidates,everything):
				return resolve_circles(start,everything)
	return next

func resolve_bodies(next: Vector2) -> Vector2:
	# Residents keep to the street: nobody upstairs or below meets them.
	if storey!=0 and map.building_at(next):
		return next
	for o: Vector3 in bodies:
		var diff := next-Vector2(o.x,o.y)
		if diff.length_squared()<o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
	return next

# Round what a work put in the way. Whoever is already inside one, because a
# tree came down on them or grew back, is not held or thrown out: it lets them
# walk any way they like until they are clear. SUNK keeps rounding from
# counting as inside.
const SUNK := .02
func resolve_made(next: Vector2,origin: Vector2) -> Vector2:
	if made.is_empty() or (storey!=0 and map.building_at(next)):
		return next
	var candidates: Array = made.get(cell_at(next),[])
	var met := false
	for o: Vector3 in candidates:
		if next.distance_squared_to(Vector2(o.x,o.y))<o.z*o.z:
			met = true
			break
	if not met:
		return next
	for o: Vector3 in candidates:
		if origin.distance_to(Vector2(o.x,o.y))<o.z-SUNK:
			return next
	for turn in 2:
		for o: Vector3 in candidates:
			var diff := next-Vector2(o.x,o.y)
			if diff.length_squared()<o.z*o.z:
				next += diff.normalized()*(o.z-diff.length())
	# Between two circles there may be no way round: then stay put.
	for o: Vector3 in candidates:
		if next.distance_to(Vector2(o.x,o.y))<o.z-SUNK*.5:
			return origin
	return next

# Dragged along (making/hand.gd tow), as far as the ground allows.
func carry(by: Vector2):
	if by!=Vector2.ZERO:
		move_to(constrain(point,point+by))

# Concealed ways (map.gd ways) this walker knows, by name: set from the
# traveller's Pathfinding by the server (wardrobe.gd apply_training) and
# told to their own client for prediction. Creatures never pass.
var passes := {}

# How far their own moonlight reaches, or 0 (moonlight.gd turn, prediction.gd).
var lit := 0.0
const SHORE := 1.2           # m over which it thins out at its edge

# How well somebody's own moonlight shows what lies under the water there, 0 to 1:
# theirs, or that of anybody they keep close to (lagoon.gd).
func shone_on(p: Vector2) -> float:
	var out := smoothstep(lit,lit-SHORE,p.distance_to(point)) if lit>0 else 0.0
	for b in map.bearers:
		out = maxf(out,smoothstep(b[1],b[1]-SHORE,p.distance_to(b[0])))
	return out

# Whether a step from origin to p may use a way: one this walker knows, one
# a shared discovery holds open, or, on a closed shared way, a step back
# toward its shore end (so it can never trap anyone).
func opening(p: Vector2,origin:=Vector2.INF) -> bool:
	if passes.is_empty() and map.ways.is_empty():
		return false
	for way in map.ways:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,way.a,way.b))>way.r:
			continue
		if way.site:
			if map.open_sites.has(way.site) or way.site=="lagoon" and shone_on(p)>0 or (origin.is_finite() and p.distance_to(way.a)<origin.distance_to(way.a)-1e-6):
				return true
		elif passes.has(way.name):
			return true
	return false

# How close to a barred gate's line anyone comes.
const BAR := .45

# walker is false for creatures: they never take a concealed way, and nobody
# asks them for a toll.
func constrain(origin: Vector2, next: Vector2, walker:=true) -> Vector2:
	# No creature goes down into the Fallow.
	if not walker and Fallow.inside(next) and not Fallow.inside(origin):
		return origin
	var marks := marks_at(next)
	if marks==SEEN and absf(next.x-origin.x)<STRIDE and absf(next.y-origin.y)<STRIDE and (storey==0 or not walker):
		# Nothing here but residents, and what a work put down.
		if resolve_made(resolve_bodies(next),origin)==next:
			return next
	var kept := find_way(origin,next,walker,marks)
	return hold_gates(origin,kept) if walker and map.gates else kept

# Guarded gates (toll.gd) stop only a step toward what they guard, by someone
# who may not pass. Stepping back, and coming out from behind one, is always
# free, so a gate can never trap anyone.
func hold_gates(origin: Vector2,next: Vector2) -> Vector2:
	for gate in map.gates:
		var to: float = (next-gate.at).dot(gate.along)
		var from: float = (origin-gate.at).dot(gate.along)
		if from>=0 or to<=-BAR or to<=from or passes.has("gate "+gate.gate):
			continue
		if absf((next-gate.at).dot(gate.along.orthogonal()))<=gate.half:
			next -= gate.along*(to-maxf(from,-BAR))
	return next

# A lake frozen from end to end carries travellers (0.59): still water, neither
# river nor sea, under ice that bears. Creatures stay off it.
func frozen(p: Vector2) -> bool:
	if weather==null or weather.bare or p.y<=Weather.BRIDGE or Ground.under(p):
		return false
	return map.kind_at(p)==Ground.WATER and weather.bears(p,map.height(p)) and still(p)

static func still(p: Vector2) -> bool:
	var w := Ground.water_here(p)
	return w.x*w.x+w.y*w.y<.04 and absf(w.w)<.05

# Out on a lake with nothing left to stand on. A way across it is no ice: on a
# shared one (Penobay's causeway) people wade back to shore after it has shut.
func adrift() -> bool:
	return storey==0 and open_lake(point)

func open_lake(p: Vector2) -> bool:
	return p.y>Weather.BRIDGE and map.covers(p) and map.kind_at(p)==Ground.WATER and not frozen(p) and still(p) and not on_way(p)

func on_way(p: Vector2) -> bool:
	return map.ways.any(func(way): return (way.site or passes.has(way.name)) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,way.a,way.b))<=way.r)

# How hard it rains on this traveller: 0 under a roof, under the ground and
# wherever it falls as snow.
func rain() -> float:
	if weather==null or weather.fall<=0 or not open_sky():
		return 0.0
	return weather.rain_at(point,map.height(point))

func open_sky() -> bool:
	var plan = map.building_at(point)
	if plan:
		return storey==plan.open
	return storey==0 and not Ground.under(point) and not map.roofed(point)

# By such a lake or on it, where its shore is no longer an edge.
func by_ice(p: Vector2) -> bool:
	if weather==null or weather.bare or p.y<=Weather.BRIDGE or not weather.bears(p,map.height(p)):
		return false
	return frozen(p) or frozen(p+Vector2(1,0)) or frozen(p-Vector2(1,0)) or frozen(p+Vector2(0,1)) or frozen(p-Vector2(0,1))

# On an island that was walked to over ice, with none left to walk back on.
# Whoever came by a causeway or a door never crossed, and is left alone.
var crossed := false         # over a frozen lake, and not yet back on the mainland
func marooned(p:=point) -> bool:
	return cut_off(p)==3

# How soon that is, as weather.gd gives(): the ice that will last longest counts.
func cut_off(p: Vector2) -> int:
	if not crossed or storey!=0 or p.y<=Weather.BRIDGE or not map.covers(p) or Ground.from_shore(p.x,p.y)>=0 or mainland(p):
		return 0
	var soon := 3
	for i in 12:
		var way := Vector2.from_angle(i*TAU/12)
		for r in range(4,int(ISLET),4):
			var q := p+way*r
			if Ground.from_shore(q.x,q.y)>=6:
				if frozen(q):
					soon = mini(soon,weather.gives(q,map.height(q)))
				break
		if soon==0:
			break
	return soon

# Once a second as well: what the ice says to whoever is out on it before it
# goes. The line to tell them, once for the groaning and once for the cracks.
const HEED := 45             # seconds of it, and nobody can say they weren't told
var creaking := 0
var warned := 0              # seconds they have stayed out there since
var _hush := 0
func listen() -> String:
	var now := 0
	if weather!=null and not weather.bare and storey==0:
		now = weather.gives(point,map.height(point)) if frozen(point) and not on_way(point) else cut_off(point)
	if now==0 or now==3:
		_hush += 1
		if _hush>30:
			creaking = 0
			warned = 0
		return ""
	_hush = 0
	warned += 1
	if now<=creaking:
		return ""
	creaking = now
	return Weather.GROANS if now==1 else Weather.CRACKS

# Once a second, for whoever may be out there: a lake that no longer bears gives
# them back to its shore. Solo play and the server both come here. The line to
# tell them, or nothing.
var swept := 0.0             # metres of cold water, the last time, or none
var dared := false           # and whether they had been told and stayed
func thaw() -> String:
	swept = 0.0
	dared = false
	if adrift():
		var shore := ashore(point)
		swept = shore.distance_to(point)
		dared = warned>=HEED
		land(shore)
		return Weather.rescue(swept,dared)
	if crossed and (point.y<=Weather.BRIDGE or (storey==0 and map.kind_at(point)!=Ground.WATER and mainland(point))):
		crossed = false
	elif marooned():
		land(ashore(point))
		return Weather.MAROONED
	return ""

func land(shore: Vector2):
	point = shore
	velocity = Vector2.ZERO
	crossed = false
	creaking = 0
	warned = 0

# The nearest place on land to somebody on a lake, for when its ice is gone.
# Lakes are wide (a quarter of a kilometre to the nearest land, at worst), so
# this looks along lines and leaps as far as the chart says there is water. An
# islet is no rescue: whoever is put there can't leave before next winter.
const LINES := 96
const WIDEST := 900.0
func ashore(p: Vector2) -> Vector2:
	var best := WIDEST
	var found := Vector2.INF
	for i in LINES:
		# All round first and closer together later, so that most lines are short.
		var way := Vector2.from_angle(i*37%LINES*TAU/LINES)
		var r := .5
		while r<best:
			var q := p+way*r
			var out := Ground.from_shore(q.x,q.y)
			if out>=0:
				r += maxf(out-4.0,1.5)
			elif map.covers(q) and mainland(q) and map.kind_at(q)!=Ground.WATER and clear_spot(q,0):
				best = r
				found = q
			else:
				r += clampf(-out*.5,1.5,8.0)
	return found if found.is_finite() else return_point(p)

# Whether the land here goes on for a good way, or is only an islet. By the
# chart, in steps of its own size. What has been found out is kept: it is the
# same land for everyone, and never changes.
const ISLET := 240.0
const PATCH := 4.0
static var _wide := {}
func mainland(p: Vector2) -> bool:
	var start := Vector2i((p/PATCH).floor())
	if _wide.has(start):
		return _wide[start]
	var seen := {start:true}
	var open := [start]
	var wide := false
	while open and not wide:
		var at: Vector2i = open.pop_back()
		for by in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP,Vector2i.RIGHT]:
			var next: Vector2i = at+by
			var centre := (Vector2(next)+Vector2(.5,.5))*PATCH
			if seen.has(next) or not map.covers(centre) or Ground.from_shore(centre.x,centre.y)>=0:
				continue
			seen[next] = true
			open.append(next)
			wide = wide or Vector2(next-start).length()*PATCH>ISLET
	for cell in seen:
		_wide[cell] = wide
	return wide

func find_way(origin: Vector2, next: Vector2, walker:=true,marks:=ANYTHING) -> Vector2:
	if walker and (marks&WAY and opening(next,origin) or marks&WET and by_ice(next)):
		return along_way(origin,next)
	var kept := ground(origin,next)
	var plan = map.building_at(origin)
	var level := storey if walker else 0
	if plan:
		kept = resolve_lines(kept,plan.walls[level],origin)
		if not walker:
			kept = resolve_lines(kept,plan.entrances,origin)
		if level!=0 and not plan.bounds.has_point(kept):
			return origin
	# Stopped dead at the side of a way this walker is on (open water beyond
	# it, with no shore to slide along): slide along the way's side instead,
	# as along a wall, keeping the part of the step along the way.
	if walker and kept==origin and next!=origin:
		for way in ways_at(origin):
			var q := Geometry2D.get_closest_point_to_segment(next,way.a,way.b)
			var side: Vector2 = q+(next-q).limit_length(way.r-.001)
			if side!=origin and opening(side,origin):
				return along_way(origin,side)
	return kept

# Inside a way this walker may use: water, rock and shore (the ground edge's
# circles and runs) do not stop them there. Props (walls, houses, rocks set
# down as props) and residents still do, and nothing lies beyond the tiles.
func along_way(origin: Vector2,next: Vector2) -> Vector2:
	ensure_at(next)
	if not lines.is_empty():
		next = resolve_lines(next,lines.get(cell_at(next),[]),origin,false)
	for o: Vector3 in (obstacles if (circles.is_empty() and not map.lazy) else props.get(cell_at(next),[])):
		var diff := next-Vector2(o.x,o.y)
		if diff.length_squared()<o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
	next = resolve_made(resolve_bodies(next),origin)
	for wall in walls:
		if wall.has_point(next):
			return origin
	if not map.covers(next) or (map.blocked(next) and not opening(next,origin) and not frozen(next)):
		return origin
	return next

# The ways whose strip holds p and that this walker could ever use.
func ways_at(p: Vector2) -> Array:
	var out := []
	for way in map.ways:
		if (way.site or passes.has(way.name)) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,way.a,way.b))<=way.r:
			out.append(way)
	return out

# Everything but a way: runs, circles, old walls, the tiles' edges and ground.
func ground(origin: Vector2, next: Vector2) -> Vector2:
	ensure_at(next)
	if not lines.is_empty():
		next = resolve_lines(next,lines.get(cell_at(next),[]),origin)
	next = resolve_circles(next,near(next))
	next = resolve_made(resolve_bodies(next),origin)
	for wall in walls:
		if wall.has_point(next):
			if origin.x<=wall.position.x:
				next.x = wall.position.x-.001
			elif origin.x>=wall.end.x:
				next.x = wall.end.x
			elif origin.y<=wall.position.y:
				next.y = wall.position.y-.001
			else:
				next.y = wall.end.y
	# Tiles keep their own edges and painted water; nothing lies beyond them.
	return map.keep(origin,next)

func clear_spot(p: Vector2,level:=storey) -> bool:
	if level==0 and marks_at(p)==SEEN:
		return true
	var plan = map.building_at(p)
	if plan:
		if not plan.clear(p,level):
			return false
	elif level!=0:
		return false
	if level==0 and frozen(p):
		ensure_at(p)
		return not props.get(cell_at(p),[]).any(func(o): return p.distance_to(Vector2(o.x,o.y))<o.z-.001)
	if not map.covers(p) or map.blocked(p):
		return false
	ensure_at(p)
	for wall in walls:
		if wall.has_point(p):
			return false
	for o: Vector3 in near(p):
		if p.distance_to(Vector2(o.x,o.y))<o.z-.001:
			return false
	for s: AABB in lines.get(cell_at(p),[]):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y)))<s.position.z-.001:
			return false
	return true

# Whether the straight way from a to b meets nothing at street level, for two places that
# are clear themselves. Each circle and run is asked how near the way comes to it, so
# nothing slips between two places looked at, and a long way costs hardly more than a
# short one. Painted water needs no asking: along every bank there are circles or runs.
const PIECE := Map.MARGIN    # a cell knows of everything this near to it
func clear_way(a: Vector2,b: Vector2) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/PIECE))
	for i in n:
		if not clear_piece(a.lerp(b,float(i)/n),a.lerp(b,float(i+1)/n)):
			return false
	return true

func clear_piece(a: Vector2,b: Vector2) -> bool:
	# All the plots it can touch, being shorter than one.
	var marks := marks_at(a)|marks_at(b)|marks_at(Vector2(a.x,b.y))|marks_at(Vector2(b.x,a.y))
	if not marks&(SOLID|WET|BUILT):
		return true
	if not walls.is_empty() or (marks&WET and frozen(a)):
		# Out on the ice no bank holds anybody, only what stands there. Nobody comes onto it
		# or off it in a straight line without meeting a bank, so the first place will do.
		var n := maxi(1,ceili(a.distance_to(b)/.03))
		return range(1,n+1).all(func(i): return clear_spot(a.lerp(b,float(i)/n),0))
	var middle := (a+b)*.5
	for o: Vector3 in near(middle):
		var spot := Vector2(o.x,o.y)
		if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot,a,b))<o.z-.001:
			return false
	for s: AABB in lines.get(cell_at(middle),[]):
		if run_from(s,a,b)<s.position.z-.001:
			return false
	if marks&BUILT:
		for key in {map.key_at(a): true,map.key_at(b): true}:
			var tile = map.ensure_chunk(key)
			for plan in (tile.buildings if tile else []):
				# Its walls only count under its roof. A stair can't be crossed without
				# meeting its rails.
				var part := within_rect(plan.bounds,a,b)
				if part and plan.walls.get(0,[]).any(func(s): return run_from(s,part[0],part[1])<s.position.z-.001):
					return false
	return true

# How near the way from a to b comes to the middle line of a run.
static func run_from(s: AABB,a: Vector2,b: Vector2) -> float:
	var two := Geometry2D.get_closest_points_between_segments(a,b,Vector2(s.position.x,s.position.y),Vector2(s.size.x,s.size.y))
	return two[0].distance_to(two[1])

# The part of the way from a to b that lies inside r, or nothing.
static func within_rect(r: Rect2,a: Vector2,b: Vector2) -> PackedVector2Array:
	var first := 0.0
	var last := 1.0
	for axis in 2:
		var go := b[axis]-a[axis]
		if is_zero_approx(go):
			if a[axis]<r.position[axis] or a[axis]>r.end[axis]:
				return PackedVector2Array()
			continue
		var in_at := (r.position[axis]-a[axis])/go
		var out_at := (r.end[axis]-a[axis])/go
		first = maxf(first,minf(in_at,out_at))
		last = minf(last,maxf(in_at,out_at))
	return PackedVector2Array() if first>=last else PackedVector2Array([a.lerp(b,first),a.lerp(b,last)])

# Where somebody is who was last seen at p, and whether they had come there over
# ice. If that has melted since, `rescued` is the line to tell them.
var rescued := ""
func resume(p: Vector2,level:=0,iced:=false) -> Vector2:
	storey = level
	crossed = iced
	rescued = ""
	if storey!=0:
		var plan = map.building_at(p)
		if not plan or not plan.walls.has(storey):
			storey = 0
	# This only answers, and moves nobody: others ask it for a free place too.
	var wet: bool = storey==0 and open_lake(p) and not clear_spot(p,0)
	if wet or marooned(p):
		rescued = Weather.WASHED_UP if wet else Weather.CARRIED
		crossed = false
		return ashore(p)
	var found := free_spot(p,storey)
	if found==START and p.y>Weather.BRIDGE and map.covers(p) and map.kind_at(p)==Ground.WATER and still(p):
		found = ashore(p)       # wading a way that has shut since
	if found==START:
		storey = 0
	return found

# Beside the font nearest a place: the arrival marker at home, or a step
# south of any other font.
func return_point(p: Vector2) -> Vector2:
	var font: Vector2 = map.near_font(p)
	return START if font==map.font_point() else free_spot(font+Vector2(0,-1.9))

# Creature placement always probes the street and never relocates the
# local traveller, even when the two share a Motion instance in solo play.
func free_spot(p: Vector2,level:=0) -> Vector2:
	if clear_spot(p,level):
		return p
	for ring in range(1,33):
		for i in 24:
			var candidate := p+Vector2.from_angle(i*TAU/24)*ring*.25
			if clear_spot(candidate,level):
				return candidate
	return START

# Keep contact solid even at a wall. A blocked step retains forward effort.
const BODY := .78
func block(origin: Vector2,neighbors: Array):
	if point==origin:
		return
	for other in neighbors:
		if point.distance_squared_to(other)<BODY*BODY and point.distance_squared_to(other)<origin.distance_squared_to(other):
			move_to(origin)
			return
