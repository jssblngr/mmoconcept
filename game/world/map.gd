@tool
extends RefCounted

# The authored world: 64 m tiles the creator builds in world/tiles, read
# from the plain data the bake writes in world/baked. Solo play, clients and
# the server all read the same files; the server reads nothing else for
# tiles and builds no visuals for them. The tiles are the whole world:
# nothing lies beyond them. One of them holds the font marker.

const Ground = preload("res://world/ground.gd")
const TILE := Ground.TILE
const BAKED := "res://world/baked/"
const SOURCES := "res://world/tiles/"
const BODY := .28
# A shore circle covers one blocked half-metre pixel (half its diagonal).
const SHORE := .36
const FORMAT := 1
# Travellers rest at the font within this distance (as at the old well).
const REST := 2.75

class Tile:
	var key: Vector2i
	var kinds: PackedByteArray
	var open: PackedInt64Array   # open pixels as bits (Ground.decode)
	var posts: PackedFloat32Array
	var data := {}

var tiles := {}          # Vector2i -> Tile
var circles: Array[Vector3] = []  # east, north, radius including body
# What movement actually pushes against (motion.gd). A straight row of equal
# circles (the side of a house, a wall, a fence, a straight shore or a pier
# edge) becomes one segment with that radius, a capsule, so walking into it
# at any angle short of head-on slides along it as along a real wall instead
# of catching in the dips between circles. Worked out from the circles when
# the tiles load, the same on every client and the server, so the tile check
# already covers it. Each segment is AABB(position (a.x, a.y, radius),
# size (b.x, b.y, kind)) for its two end points a and b; kind is PROP (0, a
# row of a prop's circles) or EDGE (1, a straight run of the shore circles
# that line painted water and cliff). A way (0.40) is walked over the ground
# edge, so inside one only PROP runs and prop circles hold (motion.gd).
var segments: Array[AABB] = []
const PROP := 0.0
const EDGE := 1.0
var loose: Array[Vector3] = []    # circles that are not part of a straight run
var loose_props: Array[Vector3] = []  # those of them that come from props (not shore)
var prop_circles := 0             # circles[0 .. prop_circles) come from the bakes
var circle_groups := PackedInt32Array()  # how many of those each prop (or marker) gave, in order
var dens := []           # {tile, name, creature, count, variant, at}
var residents := {}      # resident id -> {tile, name, at}
var ways := []           # concealed ways (0.40): {tile, name, rank, a, b, r, site}
var sites := []          # parts of shared discoveries (0.40): {tile, name, site, part, at}
# Shared discoveries open now (world/site.gd), shared by every motion on
# this map: the server's world and each client's own copy of the map.
var open_sites := {}
# Discoveries the code has rules for (world/site.gd).
const SITES := ["lagoon"]
var regions := []        # {tile, name, region, at}
var arrivals := []       # {tile, name, at}
var fonts := []          # {tile, name, at}
var extent := Rect2()
var digest := ""
var problems: Array[String] = []

static var _shared

static func shared():
	if _shared==null:
		_shared = load_from(BAKED)
	return _shared

# After a bake rewrites the files, read them again.
static func reread():
	_shared = null
	return shared()

static func key_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/TILE),floori(p.y/TILE))

static func origin(key: Vector2i) -> Vector2:
	return Vector2(key)*TILE

static func tile_name(key: Vector2i) -> String:
	return "%d_%d" % [key.x,key.y]

static func scene_path(key: Vector2i) -> String:
	return SOURCES+tile_name(key)+".tscn"

static func label(key: Vector2i) -> String:
	return "world/tiles/%s.tscn" % tile_name(key)

static func parse_name(file: String) -> Variant:
	var stem := file.get_basename()
	var parts := stem.split("_")
	if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	return Vector2i(int(parts[0]),int(parts[1]))

static func baked_files(folder: String) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension()!="json":
			continue
		var key = parse_name(file)
		if key!=null:
			keys.append(key)
	keys.sort_custom(func(a,b): return a.y<b.y or (a.y==b.y and a.x<b.x))
	return keys

static func load_from(folder: String):
	var map = new()
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for key in baked_files(folder):
		var path := folder+tile_name(key)+".json"
		var parser := JSON.new()
		var text := FileAccess.get_file_as_string(path)
		if parser.parse(text)!=OK or not parser.data is Dictionary:
			map.problems.append("world/baked/%s.json could not be read (line %d). Press F5 in the editor to bake it again." % [tile_name(key),parser.get_error_line()+1])
			continue
		hashing.update(tile_name(key).to_utf8_buffer())
		# The file as written (it holds nothing but the bake), with line
		# endings made alike, as Git may change them on Windows.
		hashing.update(text.replace("\r\n","\n").to_utf8_buffer())
		map.add(key,parser.data)
	map.shores()
	map.straighten()
	map.digest = hashing.finish().hex_encode()
	return map

# What client and server must agree on. Excludes notes and input hashes.
static func gameplay(data: Dictionary) -> Dictionary:
	var out := {}
	for key in ["format","tile","ground","heights","circles","groups","dens","residents","regions","arrivals","fonts","decks","ramps","ways","sites"]:
		out[key] = data.get(key,[])
	return out

static func point(v) -> Vector2:
	if v is Array and v.size()==2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		return Vector2(v[0],v[1])
	return Vector2(INF,INF)

func say(key: Vector2i,line: String):
	problems.append("%s, %s" % [label(key),line])

func add(key: Vector2i,data: Dictionary):
	var where := "world/baked/%s.json" % tile_name(key)
	if data.get("format")!=float(FORMAT) and data.get("format")!=FORMAT:
		problems.append("%s was written by a different version of the game. Press F5 in the editor to bake it again." % where)
		return
	var rows = data.get("ground")
	var heights = data.get("heights")
	if not rows is Array or rows.size()!=Ground.PIXELS or rows.any(func(r): return not r is String or r.length()!=Ground.PIXELS):
		problems.append("%s: the ground rows are damaged. Press F5 in the editor to bake it again." % where)
		return
	if not heights is Array or heights.size()!=Ground.POSTS or heights.any(func(r): return not r is Array or r.size()!=Ground.POSTS):
		problems.append("%s: the heights are damaged. Press F5 in the editor to bake it again." % where)
		return
	var tile := Tile.new()
	tile.key = key
	# Keep the markers; ground and heights live on in kinds and posts, the
	# prop circles in circles below.
	for k in data:
		if not k in ["ground","heights","about","inputs","circles"]:
			tile.data[k] = data[k]
	var decoded := Ground.decode(rows)
	tile.kinds = decoded[0]
	tile.open = decoded[1]
	tile.posts.resize(Ground.POSTS*Ground.POSTS)
	for j in Ground.POSTS:
		for i in Ground.POSTS:
			tile.posts[j*Ground.POSTS+i] = float(heights[j][i])/100.0
	tiles[key] = tile
	var corner := origin(key)
	var area := Rect2(corner,Vector2.ONE*TILE)
	extent = area if tiles.size()==1 else extent.merge(area)
	var before := circles.size()
	for c in data.get("circles",[]):
		if c is Array and c.size()==3:
			circles.append(Vector3(c[0],c[1],c[2]))
	# Each prop's circles, in order (bake.gd). A bake without them counts as
	# one group, so rows are still found, just never closed outlines.
	var given = data.get("groups")
	var total := 0
	if given is Array:
		for g in given:
			total += int(g) if (g is float or g is int) else 0
	if given is Array and total==circles.size()-before:
		for g in given:
			circle_groups.append(int(g))
	elif circles.size()>before:
		circle_groups.append(circles.size()-before)
	for d in data.get("dens",[]):
		dens.append({"tile":key,"name":str(d.get("name","")),"creature":str(d.get("creature","")),"count":int(d.get("count",1)),"variant":str(d.get("variant","")),"at":point(d.get("at"))})
	for d in data.get("residents",[]):
		var id := str(d.get("resident",""))
		var entry := {"tile":key,"name":str(d.get("name","")),"at":point(d.get("at"))}
		if residents.has(id):
			say(key,'resident marker "%s": %s is already placed by "%s" in %s. A resident can stand in one place only.' % [entry.name,id,residents[id].name,label(residents[id].tile)])
			continue
		residents[id] = entry
	for d in data.get("regions",[]):
		regions.append({"tile":key,"name":str(d.get("name","")),"region":str(d.get("region","")),"at":point(d.get("at"))})
	for d in data.get("arrivals",[]):
		arrivals.append({"tile":key,"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in data.get("fonts",[]):
		fonts.append({"tile":key,"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in data.get("ways",[]):
		var way := {"tile":key,"name":str(d.get("name","")),"rank":int(d.get("rank",1)),"a":point(d.get("a")),"b":point(d.get("b")),"r":float(d.get("r",1.0)),"site":str(d.get("site",""))}
		if ways.any(func(w): return w.name==way.name):
			say(key,'concealed way "%s": another way already has this name. Give each its own.' % way.name)
			continue
		ways.append(way)
	for d in data.get("sites",[]):
		sites.append({"tile":key,"name":str(d.get("name","")),"site":str(d.get("site","")),"part":str(d.get("part","")),"at":point(d.get("at"))})

# Once every tile is added: the shore circles of all of them.
func shores():
	prop_circles = circles.size()
	for key in tiles:
		shore(tiles[key])

# Blocked pixels next to open ground become circles, like the rocks that
# line the old coast. Across a tile edge the neighbouring tile's pixel
# counts; beyond the last tile nothing can be reached, so it counts as
# blocked. Only shores that can be touched get a circle. Worked on whole
# rows of bits (Ground.decode), in the same order as pixel by pixel.
func shore(tile: Tile):
	var o := tile.open
	var n := Ground.PIXELS
	var corner := origin(tile.key)
	var full: Array = Ground.FULL
	var north: Tile = tiles.get(tile.key+Vector2i(0,1))
	var south: Tile = tiles.get(tile.key+Vector2i(0,-1))
	var west: Tile = tiles.get(tile.key+Vector2i(-1,0))
	var east: Tile = tiles.get(tile.key+Vector2i(1,0))
	var nw: Tile = tiles.get(tile.key+Vector2i(-1,1))
	var ne: Tile = tiles.get(tile.key+Vector2i(1,1))
	var sw: Tile = tiles.get(tile.key+Vector2i(-1,-1))
	var se: Tile = tiles.get(tile.key+Vector2i(1,-1))
	# Dilated open rows for rows -1 .. 128 (index +1), worked out once.
	var near := PackedInt64Array()
	near.resize((n+2)*3)
	for r in range(-1,n+1):
		var w0 := 0
		var w1 := 0
		var w2 := 0
		var wb := 0
		var eb := 0
		if r==-1:
			if north: w0 = north.open[(n-1)*3]; w1 = north.open[(n-1)*3+1]; w2 = north.open[(n-1)*3+2]
			if nw: wb = (nw.open[(n-1)*3+2]>>41)&1
			if ne: eb = ne.open[(n-1)*3]&1
		elif r==n:
			if south: w0 = south.open[0]; w1 = south.open[1]; w2 = south.open[2]
			if sw: wb = (sw.open[2]>>41)&1
			if se: eb = se.open[0]&1
		else:
			w0 = o[r*3]; w1 = o[r*3+1]; w2 = o[r*3+2]
			if west: wb = (west.open[r*3+2]>>41)&1
			if east: eb = east.open[r*3]&1
		var i := (r+1)*3
		near[i] = (w0|(w0<<1)|(w0>>1)|((w1&1)<<42)|wb)&full[0]
		near[i+1] = (w1|(w1<<1)|(w1>>1)|((w0>>42)&1)|((w2&1)<<42))&full[1]
		near[i+2] = (w2|(w2<<1)|(w2>>1)|((w1>>42)&1)|(eb<<41))&full[2]
	for r in n:
		for w in 3:
			var blocked_bits: int = ~o[r*3+w]&full[w]
			if blocked_bits==0:
				continue
			var edge: int = blocked_bits&(near[r*3+w]|near[(r+1)*3+w]|near[(r+2)*3+w])
			if edge==0:
				continue
			for b in (Ground.WORD if w<2 else n-2*Ground.WORD):
				if (edge>>b)&1:
					var col := w*Ground.WORD+b
					circles.append(Vector3(corner.x+(col+.5)*Ground.PIXEL,corner.y+TILE-(r+.5)*Ground.PIXEL,SHORE+BODY))

# ------------------------------------------------------------ straight runs

# Two circles in a row are neighbours when they have the same radius and lie
# at most this many radii apart (closer than that, the dip between them is
# shallow and filling it changes nothing a traveller could squeeze through).
const RUN := 1.2
# A straight shore needs at least this many pixels in a line (1 m).
const SHORE_RUN := 3

func straighten():
	segments.clear()
	loose.clear()
	loose_props.clear()
	var covered := PackedByteArray()
	covered.resize(circles.size())
	rows(covered)
	shore_runs(covered)
	merge_segments()
	for i in circles.size():
		if not covered[i]:
			loose.append(circles[i])
			if i<prop_circles:
				loose_props.append(circles[i])

static func linked(a: Vector3,b: Vector3) -> bool:
	if absf(a.z-b.z)>.011:
		return false
	var d := Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))
	return d>.02 and d<=a.z*RUN

static func segment(a: Vector2,b: Vector2,r: float,kind:=PROP) -> AABB:
	return AABB(Vector3(a.x,a.y,r),Vector3(b.x,b.y,kind))

static func flat(c: Vector3) -> Vector2:
	return Vector2(c.x,c.y)

# c lies further along the line from a in direction dir.
static func straight(a: Vector2,dir: Vector2,c: Vector2) -> bool:
	var v := c-a
	return v.dot(dir)>.01 and absf(dir.cross(v))<.03

# A bake lists each prop's circles together and in order (a house's outline
# runs side by side, a wall's row end to end), so rows are found among
# neighbours in each prop's list.
func rows(covered: PackedByteArray):
	var start := 0
	for count in circle_groups:
		var end := start+count
		var i := start
		while i<end:
			var j := i
			while j+1<end and linked(circles[j],circles[j+1]):
				j += 1
			if j>i:
				# The whole outline in one chain: it may close on itself.
				chain(range(i,j+1),covered,i==start and j==end-1)
			i = j+1
		start = end

# Circles in a chain, each a neighbour of the next: one segment per straight
# run. A chain whose last circle is a neighbour of its first is a closed
# outline, like a house: it is walked from a corner, all the way round.
func chain(order: Array,covered: PackedByteArray,whole:=false):
	var n := order.size()
	if whole and n>=3 and linked(circles[order[n-1]],circles[order[0]]):
		for k in n:
			var before := flat(circles[order[(k-1+n)%n]])
			var here := flat(circles[order[k]])
			var after := flat(circles[order[(k+1)%n]])
			if not straight(here,before.direction_to(here),after):
				order = order.slice(k)+order.slice(0,k)
				order.append(order[0])
				break
	var s := 0
	while s<order.size()-1:
		var a := flat(circles[order[s]])
		var dir := a.direction_to(flat(circles[order[s+1]]))
		var e := s+1
		while e+1<order.size() and straight(a,dir,flat(circles[order[e+1]])) and flat(circles[order[e+1]]).distance_to(a)>flat(circles[order[e]]).distance_to(a):
			e += 1
		segments.append(segment(a,flat(circles[order[e]]),circles[order[s]].z))
		for k in range(s,e+1):
			covered[order[k]] = 1
		s = e

static func pixel_key(x: int,y: int) -> int:
	return x+(y<<24)

# Shore circles sit on the half-metre pixel grid: straight lines of them
# (across, up, and both diagonals) become segments, across tile edges too.
func shore_runs(covered: PackedByteArray):
	var at := {}
	for i in range(prop_circles,circles.size()):
		var c := circles[i]
		at[pixel_key(roundi(c.x/Ground.PIXEL-.5),roundi(c.y/Ground.PIXEL-.5))] = i
	for i in range(prop_circles,circles.size()):
		var c := circles[i]
		var gx := roundi(c.x/Ground.PIXEL-.5)
		var gy := roundi(c.y/Ground.PIXEL-.5)
		for d: Vector2i in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,-1)]:
			if at.has(pixel_key(gx-d.x,gy-d.y)):
				continue
			var n := 1
			while at.has(pixel_key(gx+d.x*n,gy+d.y*n)):
				n += 1
			if n<SHORE_RUN:
				continue
			var end := circles[at[pixel_key(gx+d.x*(n-1),gy+d.y*(n-1))]]
			segments.append(segment(flat(c),flat(end),c.z,EDGE))
			for m in n:
				covered[at[pixel_key(gx+d.x*m,gy+d.y*m)]] = 1

# Straight runs that continue one another (wall pieces laid end to end, a
# fence across a tile edge) become one, so their joints do not catch either.
# Only runs on (nearly) the same line can join, so they are sorted into
# buckets by radius, direction and distance of the line from the origin.
const TURNS := 90   # direction buckets over half a turn (2 degrees each)
func merge_segments():
	var merged := true
	while merged:
		merged = false
		var buckets := {}
		var keys := []
		for i in segments.size():
			var k := line_key(segments[i])
			keys.append(k)
			if not buckets.has(k):
				buckets[k] = []
			buckets[k].append(i)
		var gone := {}
		for i in segments.size():
			if gone.has(i):
				continue
			var k: Vector3i = keys[i]
			for dt in [-1,0,1]:
				var turn: int = k.y+dt
				var flip := 1
				if turn<0 or turn>=TURNS:
					turn = posmod(turn,TURNS)
					flip = -1
				for dr in [-1,0,1]:
					for j in buckets.get(Vector3i(k.x,turn,(k.z+dr)*flip),[]):
						if j==i or gone.has(j):
							continue
						var joined = join(segments[i],segments[j])
						if joined!=null:
							segments[i] = joined
							gone[j] = true
							merged = true
		if merged:
			var kept: Array[AABB] = []
			for i in segments.size():
				if not gone.has(i):
					kept.append(segments[i])
			segments = kept

# radius in centimetres, direction bucket, offset of the line in 10 cm.
static func line_key(s: AABB) -> Vector3i:
	var a := Vector2(s.position.x,s.position.y)
	var dir := a.direction_to(Vector2(s.size.x,s.size.y))
	var angle := fposmod(dir.angle(),PI)
	var turn := clampi(floori(angle/PI*TURNS),0,TURNS-1)
	var normal := Vector2.from_angle(angle).orthogonal()
	return Vector3i(roundi(s.position.z*100),turn,roundi(normal.dot(a)/.1))

# One segment covering both, or null when they are not in one line. A prop's
# run and a ground edge never join: a way passes one and not the other.
static func join(s: AABB,t: AABB) -> Variant:
	var r := s.position.z
	if absf(r-t.position.z)>.011 or s.size.z!=t.size.z:
		return null
	var a := Vector2(s.position.x,s.position.y)
	var b := Vector2(s.size.x,s.size.y)
	var c := Vector2(t.position.x,t.position.y)
	var d := Vector2(t.size.x,t.size.y)
	var dir := a.direction_to(b)
	if dir.is_zero_approx() or c.is_equal_approx(d):
		return null
	if absf(dir.cross(c.direction_to(d)))>.035 or absf(dir.cross(c-a))>.05 or absf(dir.cross(d-a))>.05:
		return null
	var length := a.distance_to(b)
	var lo := minf(dir.dot(c-a),dir.dot(d-a))
	var hi := maxf(dir.dot(c-a),dir.dot(d-a))
	if lo>length+r*RUN or hi<-r*RUN:
		return null
	return segment(a+dir*minf(0,lo),a+dir*maxf(length,hi),r,s.size.z)

# A pixel given in a tile's rows and columns that may lie in a neighbour.
func open_pixel(key: Vector2i,row: int,col: int) -> bool:
	var n := Ground.PIXELS
	var other := key+Vector2i(floori(float(col)/n),-floori(float(row)/n))
	var tile: Tile = tiles.get(other)
	if not tile:
		return false
	return not Ground.blocking(tile.kinds[posmod(row,n)*n+posmod(col,n)])

func covers(p: Vector2) -> bool:
	return tiles.has(key_at(p))

func kind_at(p: Vector2) -> int:
	var tile: Tile = tiles.get(key_at(p))
	if not tile:
		return -1
	var corner := origin(tile.key)
	var col := clampi(floori((p.x-corner.x)/Ground.PIXEL),0,Ground.PIXELS-1)
	var row := clampi(floori((corner.y+TILE-p.y)/Ground.PIXEL),0,Ground.PIXELS-1)
	return tile.kinds[row*Ground.PIXELS+col]

func blocked(p: Vector2) -> bool:
	return Ground.blocking(kind_at(p)) if covers(p) else false

func height(p: Vector2) -> float:
	var tile: Tile = tiles.get(key_at(p))
	if not tile:
		return 0.0
	# On a bridge or pier: its planks (bake.gd, "decks").
	if tile.data.has("decks") and kind_at(p)==Ground.DECK:
		for d in tile.data.decks:
			var offset := p-Vector2(d[0],d[1])
			if absf(offset.dot(Vector2(d[2],d[3])))<=d[6]+.25 and absf(offset.dot(Vector2(d[4],d[5])))<=d[7]+.25:
				return d[8]
	# On a stair or platform (0.41): its steps (bake.gd, "ramps").
	if tile.data.has("ramps"):
		for d in tile.data.ramps:
			var offset := p-Vector2(d[0],d[1])
			var along: float = offset.dot(Vector2(d[4],d[5]))
			if absf(offset.dot(Vector2(d[2],d[3])))<=d[6] and absf(along)<=d[7]:
				return d[8]+d[9]*(d[7]-along)/(2.0*d[7])
	var corner := origin(tile.key)
	return Ground.height(tile.posts,p.x-corner.x,p.y-corner.y)

# Whether p is on a stair or platform (motion.gd: a built stair is climbed
# faster than bare ground as steep).
func on_stair(p: Vector2) -> bool:
	var tile: Tile = tiles.get(key_at(p))
	if not tile or not tile.data.has("ramps"):
		return false
	for d in tile.data.ramps:
		var offset := p-Vector2(d[0],d[1])
		if absf(offset.dot(Vector2(d[2],d[3])))<=d[6] and absf(offset.dot(Vector2(d[4],d[5])))<=d[7]:
			return true
	return false

# Keep a step that starts on a tile inside the tile world and off blocked
# ground. Circles have already pushed it off shores, props and residents.
func keep(origin_point: Vector2,next: Vector2) -> Vector2:
	if not covers(origin_point):
		return next
	if not covers(next):
		var corner := origin(key_at(origin_point))
		next = next.clamp(corner,corner+Vector2.ONE*(TILE-.001))
	if blocked(next):
		return origin_point
	return next

# The sharing region for a point on a tile: the nearest region marker.
func region_at(p: Vector2) -> String:
	if not covers(p) or regions.is_empty():
		return ""
	var best := INF
	var found := ""
	for r in regions:
		var d: float = p.distance_squared_to(r.at)
		if d<best:
			best = d
			found = r.region
	return found

func arrival() -> Variant:
	return arrivals[0].at if arrivals else null

# A complete world: one of the tiles holds the font (check() says so
# otherwise, and the game will not start).
func tiled() -> bool:
	return not fonts.is_empty()

# Where travellers rest and are healed. Without a font marker (a mistake
# check() reports) the arrival or the middle of the tiles stands in.
func font_point() -> Vector2:
	if fonts:
		return fonts[0].at
	if arrivals:
		return arrivals[0].at
	return extent.get_center()

# Where a fresh or departing traveller appears.
func start_point() -> Vector2:
	return arrivals[0].at if arrivals else font_point()

# Where the i-th fresh online traveller appears, a step apart so a crowd
# arriving together does not stand in one spot.
func guest_point(i: int) -> Vector2:
	return start_point()+Vector2(i%5*1.35-2.7,-1.3)

# Region markers in a stable order (tile, then name), for the development
# jump. Each is {tile, name, region, at}.
func region_list() -> Array:
	# One stop per named region: its marker nearest the middle of all its
	# markers, nearest the font first.
	var groups := {}
	for r in regions:
		if not groups.has(r.region):
			groups[r.region] = []
		groups[r.region].append(r)
	var out := []
	for id in groups:
		var middle := Vector2.ZERO
		for r in groups[id]:
			middle += r.at
		middle /= groups[id].size()
		var best: Dictionary = groups[id][0]
		for r in groups[id]:
			if r.at.distance_to(middle)<best.at.distance_to(middle):
				best = r
		out.append(best)
	var home := font_point()
	out.sort_custom(func(a,b): return a.at.distance_to(home)<b.at.distance_to(home) or (a.at.distance_to(home)==b.at.distance_to(home) and a.region<b.region))
	return out

# References to the data files, checked wherever the world starts (server
# included). Mistakes name the tile and the marker.
func check() -> Array[String]:
	var found: Array[String] = problems.duplicate()
	if tiles.is_empty():
		found.append("world/baked holds no tiles, so there is no world to play in. Open the project in the Godot editor and press F5 to bake world/tiles.")
		return found
	var Content = load("res://content.gd")
	var creatures: Dictionary = Content.raw("creatures",{}).get("creatures",{}) if Content.raw("creatures",{}) is Dictionary else {}
	var people: Dictionary = Content.raw("residents",{}).get("residents",{}) if Content.raw("residents",{}) is Dictionary else {}
	var names = Content.raw("names",{})
	var words: Dictionary = names.get("regions",{}) if names is Dictionary and names.get("regions") is Dictionary else {}
	var Checker = Content.Checker
	for d in dens:
		var where := 'den "%s"' % d.name
		if not creatures.has(d.creature):
			found.append('%s, %s: creature "%s" is not in data/creatures.json.%s' % [label(d.tile),where,d.creature,guess(Checker,d.creature,creatures.keys())])
		elif str(d.variant).strip_edges()!="":
			var kinds: Dictionary = Content.data("creatures").get("kinds",{})
			if kinds.has(d.creature) and load("res://encounter.gd").read_mix(kinds[d.creature],d.variant)==null:
				var ids: Array = kinds[d.creature].forms.map(func(f): return f.id)
				var first: String = str(d.variant).split(",")[0].split(":")[0].strip_edges()
				found.append('%s, %s: variant "%s" should be one of %s, or a mix such as "%s: 3, %s: 1".%s' % [label(d.tile),where,d.variant,", ".join(ids),ids[0],ids[-1],guess(Checker,first,ids)])
		if d.count<1 or d.count>12:
			found.append('%s, %s: count should be 1 to 12, not %d.' % [label(d.tile),where,d.count])
		if blocked(d.at):
			found.append('%s, %s stands on water or cliff. Move it onto open ground.' % [label(d.tile),where])
	for id in residents:
		var r: Dictionary = residents[id]
		var where := 'resident marker "%s"' % r.name
		if not people.has(id):
			found.append('%s, %s: "%s" is not in data/residents.json.%s' % [label(r.tile),where,id,guess(Checker,id,people.keys())])
		if blocked(r.at):
			found.append('%s, %s stands on water or cliff. Move it onto open ground.' % [label(r.tile),where])
	for r in regions:
		if not words.has(r.region):
			found.append('%s, region marker "%s": "%s" is not a region in data/names.json.%s' % [label(r.tile),r.name,r.region,guess(Checker,r.region,words.keys())])
	if regions.is_empty():
		found.append("world/tiles: no tile has a region marker, so rescue messages could not name where someone fell. Put one region marker on any tile.")
	if arrivals.size()>1:
		var spots := []
		for a in arrivals:
			spots.append('"%s" in %s' % [a.name,label(a.tile)])
		found.append("world/tiles: there are %d arrival markers (%s). Keep one." % [arrivals.size(),", ".join(spots)])
	for a in arrivals:
		if blocked(a.at):
			found.append('%s, arrival marker "%s" stands on water or cliff. Move it onto open ground.' % [label(a.tile),a.name])
	if fonts.size()>1:
		var spots := []
		for f in fonts:
			spots.append('"%s" in %s' % [f.name,label(f.tile)])
		found.append("world/tiles: there are %d font markers (%s). Keep one: it is where everyone rests and returns." % [fonts.size(),", ".join(spots)])
	for f in fonts:
		if blocked(f.at):
			found.append('%s, font marker "%s" stands on water or cliff. Move it onto open ground.' % [label(f.tile),f.name])
	# Concealed and shared ways (0.40): both ends on ground anyone can stand
	# on, so nobody who walks one ends up where they cannot leave.
	for w in ways:
		var where := 'concealed way "%s"' % w.name
		if blocked(w.a) or blocked(w.b):
			found.append('%s, %s: both ends should be on open ground. Lengthen it or move it so neither end is in water or cliff.' % [label(w.tile),where])
		if w.site and w.site not in SITES:
			found.append('%s, %s: "%s" is not a discovery the game knows (%s).' % [label(w.tile),where,w.site,", ".join(SITES)])
	for d in sites:
		if d.site not in SITES:
			found.append('%s, discovery marker "%s": "%s" is not a discovery the game knows (%s).' % [label(d.tile),d.name,d.site,", ".join(SITES)])
		elif blocked(d.at):
			found.append('%s, discovery marker "%s" stands on water or cliff. Move it onto open ground.' % [label(d.tile),d.name])
	if not tiled():
		found.append("world/tiles: no tile has a font marker, so there is nowhere to rest or return to. Put one font marker in the town square.")
	else:
		if arrivals.is_empty():
			found.append('world/tiles: there is a font marker ("%s" in %s) but no arrival marker, so nobody would know where to appear. Put one arrival marker beside the font.' % [fonts[0].name,label(fonts[0].tile)])
		elif arrivals[0].at.distance_to(fonts[0].at)>REST-.25:
			found.append('%s, arrival marker "%s" is %.1f m from the font. Travellers who return to the font appear there, so put it within %.1f m of the font marker, where they can rest at once.' % [label(arrivals[0].tile),arrivals[0].name,arrivals[0].at.distance_to(fonts[0].at),REST-.25])
	return found

static func guess(Checker,word: String,options: Array) -> String:
	var best := ""
	var nearest := mini(3,maxi(1,word.length()/3)+1)
	for option in options:
		var d: int = Checker.distance(word.to_lower(),String(option).to_lower())
		if d<nearest:
			nearest = d
			best = option
	return ' Did you mean "%s"?' % best if best else ""
