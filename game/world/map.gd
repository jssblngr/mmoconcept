@tool
extends RefCounted

# The authored world: 192 m tiles (0.42 Penobay Reach) built in world/tiles,
# read from the compact bakes in world/baked. Supports on-demand chunking:
# when world/baked/index.json exists, the server and clients boot from the
# lightweight index and load/evict individual 192 m chunks as travellers move.

const Ground = preload("res://world/ground.gd")
const FloorPlan = preload("res://world/floor_plan.gd")
const Roofs = preload("res://world/roofs.gd")
const TILE := Ground.TILE
const BAKED := "res://world/baked/"
const SOURCES := "res://world/tiles/"
const INDEX := "index.json"
const BODY := .28
# A shore circle covers one blocked 1.0 m pixel (half its diagonal = 0.707 m).
const SHORE := .71
const FORMAT := 2
# Travellers rest at the font within this distance.
const REST := 2.75
# Fonts stand in settlements, and settlements are a real walk apart (0.48).
const FONTS_APART := 600.0

class Tile:
	var key: Vector2i
	var kinds: PackedByteArray
	var open: PackedInt64Array   # open pixels as bits (Ground.decode)
	var posts: PackedFloat32Array
	var data := {}
	var buildings: Array[FloorPlan] = []
	# Per-chunk collision geometry for on-demand server chunking.
	var prop_circles: Array[Vector3] = []
	var prop_groups := PackedInt32Array()
	var shore_circles: Array[Vector3] = []
	var segments: Array[AABB] = []
	var loose: Array[Vector3] = []
	var loose_props: Array[Vector3] = []
	var collision_ready := false
	# The same by cell, once somebody walks here (by_cell): circles, props, runs.
	var cells := []
	# Client only: its four edges, to meet the distant land with (vista.gd).
	var rims := {}

var folder := BAKED
var lazy := false
var tile_keys := {}      # Vector2i -> true (all authored tiles)
var tiles := {}          # Vector2i -> Tile (currently loaded chunks)
var circles: Array[Vector3] = []  # east, north, radius including body (eager/all mode)
var segments: Array[AABB] = []
const PROP := 0.0
const EDGE := 1.0
var loose: Array[Vector3] = []
var loose_props: Array[Vector3] = []
var prop_circles := 0
var circle_groups := PackedInt32Array()
var dens := []           # {tile, name, creature, count, variant, at}
var residents := {}      # resident id -> {tile, name, at}
var ways := []           # concealed ways: {tile, name, rank, a, b, r, site}
var sites := []          # parts of shared discoveries: {tile, name, site, part, at}
var seams := []          # ways down and back up: {tile, name, to, at, in, r, shift}
var open_sites := {}
var bearers := []        # whose own moonlight falls on the ground: [where, how far] (lagoon.gd)
var gates := []          # guarded gates (toll.gd): {tile, name, gate, at, along, half}
var targets := []        # training targets (archery.gd): {tile, name, at}
var books := []          # what can be read, and where (well_read.gd): {tile, book, at, storey}
const SITES := ["lagoon","lighthouse"]
var regions := []        # {tile, name, region, at}
var arrivals := []       # {tile, name, at}
var fonts := []          # {tile, name, at}
var extent := Rect2()
var digest := ""
var problems: Array[String] = []

static var _shared

static func shared():
	if _shared==null:
		_shared = load_from(BAKED,true)
	return _shared

static func reread():
	_shared = null
	load("res://world/scent.gd").forget()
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

static func baked_files(dir_path: String) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.get_extension()!="json" or file==INDEX:
			continue
		var key = parse_name(file)
		if key!=null:
			keys.append(key)
	keys.sort_custom(func(a,b): return a.y<b.y or (a.y==b.y and a.x<b.x))
	return keys

static func load_from(dir_path: String,use_lazy:=false):
	var map = new()
	map.folder = dir_path if dir_path.ends_with("/") else dir_path+"/"
	var index_path: String = map.folder+INDEX
	if use_lazy and FileAccess.file_exists(index_path):
		if map._load_index(index_path):
			map.lazy = true
			return map
	map.lazy = false
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for key in baked_files(map.folder):
		var path: String = map.folder+tile_name(key)+".json"
		var parser := JSON.new()
		var text := FileAccess.get_file_as_string(path)
		if parser.parse(text)!=OK or not parser.data is Dictionary:
			map.problems.append("world/baked/%s.json could not be read (line %d). Press F5 in the editor to bake it again." % [tile_name(key),parser.get_error_line()+1])
			continue
		hashing.update(tile_name(key).to_utf8_buffer())
		hashing.update(text.replace("\r\n","\n").to_utf8_buffer())
		map.tile_keys[key] = true
		map.add(key,parser.data)
	map.join_seams()
	map.shores()
	map.straighten()
	map.digest = hashing.finish().hex_encode()
	return map

func _load_index(path: String) -> bool:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		return false
	var idx: Dictionary = parser.data
	if int(idx.get("format",0))!=FORMAT:
		return false
	digest = str(idx.get("digest",""))
	var ext = idx.get("extent",[])
	if ext is Array and ext.size()==4:
		extent = Rect2(float(ext[0]),float(ext[1]),float(ext[2]),float(ext[3]))
	for t in idx.get("tiles",[]):
		if t is Array and t.size()==2:
			tile_keys[Vector2i(int(t[0]),int(t[1]))] = true
	for d in idx.get("dens",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		dens.append({"tile":k,"name":str(d.get("name","")),"creature":str(d.get("creature","")),"count":int(d.get("count",1)),"variant":str(d.get("variant","")),"at":point(d.get("at"))})
	for d in idx.get("residents",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		var id := str(d.get("resident",""))
		var entry := {"tile":k,"name":str(d.get("name","")),"at":point(d.get("at"))}
		if residents.has(id):
			say(k,'resident marker "%s": %s is already placed by "%s" in %s. A resident can stand in one place only.' % [entry.name,id,residents[id].name,label(residents[id].tile)])
			continue
		residents[id] = entry
	for d in idx.get("regions",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		regions.append({"tile":k,"name":str(d.get("name","")),"region":str(d.get("region","")),"at":point(d.get("at"))})
	for d in idx.get("arrivals",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		arrivals.append({"tile":k,"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in idx.get("fonts",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		fonts.append({"tile":k,"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in idx.get("ways",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		var way := {"tile":k,"name":str(d.get("name","")),"rank":int(d.get("rank",1)),"a":point(d.get("a")),"b":point(d.get("b")),"r":float(d.get("r",1.0)),"site":str(d.get("site",""))}
		if ways.any(func(w): return w.name==way.name):
			say(k,'concealed way "%s": another way already has this name. Give each its own.' % way.name)
			continue
		ways.append(way)
	for d in idx.get("sites",[]):
		var k := Vector2i(int(d.tile[0]),int(d.tile[1]))
		sites.append({"tile":k,"name":str(d.get("name","")),"site":str(d.get("site","")),"part":str(d.get("part","")),"at":point(d.get("at"))})
	for d in idx.get("seams",[]):
		seams.append(read_seam(Vector2i(int(d.tile[0]),int(d.tile[1])),d))
	join_seams()
	for d in idx.get("gates",[]):
		gates.append(gate_from(Vector2i(int(d.tile[0]),int(d.tile[1])),d))
	for d in idx.get("targets",[]):
		targets.append({"tile":Vector2i(int(d.tile[0]),int(d.tile[1])),"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in idx.get("books",[]):
		books.append(book_from(Vector2i(int(d.tile[0]),int(d.tile[1])),d))
	return true

# ------------------------------------------------------------ under the ground

static func read_seam(key: Vector2i,d: Dictionary) -> Dictionary:
	return {"tile":key,"name":str(d.get("name","")),"to":str(d.get("to","")),"at":point(d.get("at")),"in":point(d.get("in")),"r":float(d.get("r",1.0)),"shift":Vector2.ZERO}

# Each seam and the one it leads to are the same doorway seen from its two
# sides. shift is what crossing adds to where a traveller stands.
func join_seams():
	for seam in seams:
		var other := seams.filter(func(o): return o.name==seam.to)
		seam.shift = other[0].at-seam.at if other else Vector2.ZERO

# Where a step from one place to another comes out: usually where it went, or
# past a seam it crossed. Walking back over the line brings a traveller back.
# Only a walker's step counts, never being set down somewhere.
func through(from: Vector2,to: Vector2) -> Vector2:
	for seam in seams:
		if absf(to.x-seam.at.x)>4.0+seam.r or absf(to.y-seam.at.y)>4.0+seam.r or from.distance_squared_to(to)>9.0:
			continue
		var after: float = (to-seam.at).dot(seam["in"])
		if after<=0 or (from-seam.at).dot(seam["in"])>0 or absf((to-seam.at).cross(seam["in"]))>seam.r:
			continue
		return to+seam.shift
	return to

# The same place seen from the far side of every seam within reach. Few places
# are near one, so they are looked up by squares.
const DOORS := 48.0
var _doors := {}             # square -> the seams that may be within DOORS of it
var _doors_of := -1          # how many there were when that was made
func beyond_seams(p: Vector2,reach: float) -> Array:
	var out := []
	var by := seams
	if reach<=DOORS:
		if _doors_of!=seams.size():
			_doors.clear()
			_doors_of = seams.size()
			for seam in seams:
				var middle := Vector2i((seam.at/DOORS).floor())
				for x in [-1,0,1]:
					for y in [-1,0,1]:
						_doors.get_or_add(middle+Vector2i(x,y),[]).append(seam)
		by = _doors.get(Vector2i((p/DOORS).floor()),NO_DOORS)
	for seam in by:
		if seam.shift!=Vector2.ZERO and p.distance_squared_to(seam.at)<reach*reach:
			out.append(p+seam.shift)
	return out
const NO_DOORS := []

func has_chunk(key: Vector2i) -> bool:
	return tile_keys.has(key) or tiles.has(key)

func has_any_chunks() -> bool:
	return not tile_keys.is_empty() or not tiles.is_empty()

# Load one 192 m chunk on demand (server chunking & client streaming).
func ensure_chunk(key: Vector2i) -> Tile:
	var existing: Tile = tiles.get(key)
	if existing:
		if not existing.collision_ready:
			collide(existing,tiles)
		return existing
	if not tile_keys.has(key):
		return null
	var tile := read_chunk(folder,key,problems)
	if tile==null:
		return null
	tiles[key] = tile
	collide(tile,tiles)
	return tile

# One chunk from its file, on any thread (0.63): nothing of the map is touched.
# What is wrong with it is said in the list. Ground.prime() must have been
# called, on the main thread.
static func read_chunk(from: String,key: Vector2i,said: Array[String]) -> Tile:
	var path := from+tile_name(key)+".json"
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	var text := FileAccess.get_file_as_string(path)
	if parser.parse(text)!=OK or not parser.data is Dictionary:
		said.append("world/baked/%s.json could not be read (line %d). Press F5 in the editor to bake it again." % [tile_name(key),parser.get_error_line()+1])
		return null
	return _parse_tile(key,parser.data,said)

# The chunks about this one that are here now. A shore on the edge is only
# known by the open ground beyond it, so what blocks there goes by them.
func about(key: Vector2i) -> Dictionary:
	var out := {}
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var k := key+Vector2i(dx,dy)
			if k!=key and tiles.has(k):
				out[k] = tiles[k]
	return out

# Take in a chunk that was read and collided elsewhere, with these about it.
# If others have come or gone since, what blocks is worked out again, so it
# comes out as if it had been read here and now.
func adopt(tile: Tile,around: Dictionary) -> Tile:
	if tiles.has(tile.key):
		return tiles[tile.key]
	if about(tile.key)!=around:
		collide(tile,tiles)
	tiles[tile.key] = tile
	return tile

# Evict an idle 192 m chunk from memory (server chunking).
func evict_chunk(key: Vector2i):
	tiles.erase(key)

# Load every authored chunk (used by check() and full-world tests).
func ensure_all():
	for key in tile_keys:
		ensure_chunk(key)
	if lazy and circles.is_empty():
		_rebuild_global_collision()

func _rebuild_global_collision():
	circles.clear()
	circle_groups.clear()
	for key in tiles:
		var t: Tile = tiles[key]
		for c in t.prop_circles:
			circles.append(c)
		for g in t.prop_groups:
			circle_groups.append(g)
	shores()
	straighten()

# What client and server must agree on. Excludes notes and input hashes.
static func gameplay(data: Dictionary) -> Dictionary:
	var out := {}
	for key in ["format","tile","ground","heights","circles","groups","dens","residents","regions","arrivals","fonts","decks","ramps","buildings","ways","sites","seams","gates","targets","books","roofs"]:
		out[key] = data.get(key,[])
	return out

static func point(v) -> Vector2:
	if v is Array and v.size()==2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		return Vector2(v[0],v[1])
	return Vector2(INF,INF)

static func gate_from(key: Vector2i,d: Dictionary) -> Dictionary:
	return {"tile":key,"name":str(d.get("name","")),"gate":str(d.get("gate","")),"at":point(d.get("at")),"along":point(d.get("along")),"half":float(d.get("half",4.0))}

static func book_from(key: Vector2i,d: Dictionary) -> Dictionary:
	return {"tile":key,"book":str(d.get("book","")),"at":point(d.get("at")),"storey":int(d.get("storey",0))}

func say(key: Vector2i,line: String):
	problems.append("%s, %s" % [label(key),line])

static func _parse_tile(key: Vector2i,data: Dictionary,said: Array[String]) -> Tile:
	var where := "world/baked/%s.json" % tile_name(key)
	if int(data.get("format",0))!=FORMAT:
		said.append("%s was written by a different version of the game. Press F5 in the editor to bake it again." % where)
		return null
	var rows = data.get("ground")
	var heights = data.get("heights")
	if not rows is Array or rows.size()!=Ground.PIXELS or rows.any(func(r): return not r is String or r.is_empty()):
		said.append("%s: the ground rows are damaged. Press F5 in the editor to bake it again." % where)
		return null
	if not heights is Array or heights.size()!=Ground.POSTS:
		said.append("%s: the heights are damaged. Press F5 in the editor to bake it again." % where)
		return null
	var tile := Tile.new()
	tile.key = key
	for k in data:
		if not k in ["ground","heights","about","inputs","circles"]:
			tile.data[k] = data[k]
	for plan in data.get("buildings",[]):
		tile.buildings.append(FloorPlan.new(plan,BODY))
	var decoded := Ground.decode(rows)
	tile.kinds = decoded[0]
	tile.open = decoded[1]
	tile.posts = Ground.decode_heights(heights)
	for c in data.get("circles",[]):
		if c is Array and c.size()==3:
			tile.prop_circles.append(Vector3(c[0],c[1],c[2]))
	var given = data.get("groups")
	var total := 0
	if given is Array:
		for g in given:
			total += int(g) if (g is float or g is int) else 0
	if given is Array and total==tile.prop_circles.size():
		for g in given:
			tile.prop_groups.append(int(g))
	elif tile.prop_circles.size()>0:
		tile.prop_groups.append(tile.prop_circles.size())
	return tile

func add(key: Vector2i,data: Dictionary):
	var tile := _parse_tile(key,data,problems)
	if tile==null:
		return
	tiles[key] = tile
	var corner := origin(key)
	if not Ground.deep(key):
		var area := Rect2(corner,Vector2.ONE*TILE)
		extent = extent.merge(area) if extent.has_area() else area
	for c in tile.prop_circles:
		circles.append(c)
	for g in tile.prop_groups:
		circle_groups.append(g)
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
	for d in data.get("seams",[]):
		seams.append(read_seam(key,d))
	for d in data.get("gates",[]):
		gates.append(gate_from(key,d))
	for d in data.get("targets",[]):
		targets.append({"tile":key,"name":str(d.get("name","")),"at":point(d.get("at"))})
	for d in data.get("books",[]):
		books.append(book_from(key,d))

# Build per-tile shore circles and straight segments for on-demand chunking.
# around holds the chunks about it, by key. Any thread, if they stay as they are.
static func collide(tile: Tile,around: Dictionary):
	tile.shore_circles.clear()
	tile.segments.clear()
	tile.loose.clear()
	tile.loose_props.clear()
	tile.cells = []
	_shore_into(tile,tile.shore_circles,around)
	var all_c: Array[Vector3] = []
	all_c.append_array(tile.prop_circles)
	var pcount := all_c.size()
	all_c.append_array(tile.shore_circles)
	var covered := PackedByteArray()
	covered.resize(all_c.size())
	_rows_for(all_c,tile.prop_groups,covered,tile.segments)
	_shore_runs_for(all_c,pcount,covered,tile.segments)
	tile.segments = _merge_segments_list(tile.segments)
	for i in all_c.size():
		if not covered[i]:
			tile.loose.append(all_c[i])
			if i<pcount:
				tile.loose_props.append(all_c[i])
	tile.collision_ready = true

# What blocks on a tile, sorted by cell for motion.gd to take in whole: circles, props,
# runs. A cell knows of everything within MARGIN of it. Any thread.
const CELL := 12.0
const MARGIN := 3.0
static func by_cell(tile: Tile) -> Array:
	var circles_ := {}
	var props := {}
	var runs := {}
	for o in tile.loose:
		spread(o,circles_)
	for o in tile.loose_props:
		spread(o,props)
	for s in tile.segments:
		for cell in cells_of_run(s):
			runs.get_or_add(cell,[]).append(s)
	return [circles_,props,runs]

static func spread(o: Vector3,into: Dictionary):
	var reach := o.z+MARGIN
	var last := floori((o.y+reach)/CELL)
	for x in range(floori((o.x-reach)/CELL),floori((o.x+reach)/CELL)+1):
		for y in range(floori((o.y-reach)/CELL),last+1):
			var cell := Vector2i(x,y)
			var here = into.get(cell)
			if here==null:
				into[cell] = [o]
			else:
				here.append(o)

static func cells_of_run(s: AABB) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var reach := Vector2.ONE*(s.position.z+MARGIN)
	var a := Vector2(s.position.x,s.position.y)
	var b := Vector2(s.size.x,s.size.y)
	var lo := Vector2i(((a.min(b)-reach)/CELL).floor())
	var hi := Vector2i(((a.max(b)+reach)/CELL).floor())
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			out.append(Vector2i(x,y))
	return out

# Once every tile is added (eager mode): the shore circles of all of them.
func shores():
	prop_circles = circles.size()
	for key in tiles:
		_shore_into(tiles[key],circles,tiles)

# Blocked pixels next to open ground become circles (4 words of 48 bits per row).
static func _shore_into(tile: Tile,out: Array[Vector3],around: Dictionary):
	var o := tile.open
	var n := Ground.PIXELS
	var W := Ground.WORDS
	var corner := origin(tile.key)
	var full: Array = Ground.FULL
	var north: Tile = around.get(tile.key+Vector2i(0,1))
	var south: Tile = around.get(tile.key+Vector2i(0,-1))
	var west: Tile = around.get(tile.key+Vector2i(-1,0))
	var east: Tile = around.get(tile.key+Vector2i(1,0))
	var nw: Tile = around.get(tile.key+Vector2i(-1,1))
	var ne: Tile = around.get(tile.key+Vector2i(1,1))
	var sw: Tile = around.get(tile.key+Vector2i(-1,-1))
	var se: Tile = around.get(tile.key+Vector2i(1,-1))
	var near := PackedInt64Array()
	near.resize((n+2)*W)
	var rw := [0,0,0,0]
	for r in range(-1,n+1):
		rw[0] = 0; rw[1] = 0; rw[2] = 0; rw[3] = 0
		var wb := 0
		var eb := 0
		if r==-1:
			if north:
				for w in W: rw[w] = north.open[(n-1)*W+w]
			if nw: wb = (nw.open[(n-1)*W+W-1]>>(Ground.WORD-1))&1
			if ne: eb = ne.open[(n-1)*W]&1
		elif r==n:
			if south:
				for w in W: rw[w] = south.open[w]
			if sw: wb = (sw.open[W-1]>>(Ground.WORD-1))&1
			if se: eb = se.open[0]&1
		else:
			for w in W: rw[w] = o[r*W+w]
			if west: wb = (west.open[r*W+W-1]>>(Ground.WORD-1))&1
			if east: eb = east.open[r*W]&1
		var base := (r+1)*W
		for w in W:
			var left_bit: int = wb if w==0 else ((rw[w-1]>>(Ground.WORD-1))&1)
			var right_bit: int = eb if w==W-1 else (rw[w+1]&1)
			near[base+w] = (rw[w]|(rw[w]<<1)|(rw[w]>>1)|left_bit|(right_bit<<(Ground.WORD-1)))&full[w]
	for r in n:
		for w in W:
			var blocked_bits: int = ~o[r*W+w]&full[w]
			if blocked_bits==0:
				continue
			var edge: int = blocked_bits&(near[r*W+w]|near[(r+1)*W+w]|near[(r+2)*W+w])
			if edge==0:
				continue
			for b in Ground.WORD:
				if (edge>>b)&1:
					var col := w*Ground.WORD+b
					out.append(Vector3(corner.x+(col+.5)*Ground.PIXEL,corner.y+TILE-(r+.5)*Ground.PIXEL,SHORE+BODY))

# ------------------------------------------------------------ straight runs

const RUN := 1.2
const SHORE_RUN := 3

func straighten():
	segments.clear()
	loose.clear()
	loose_props.clear()
	var covered := PackedByteArray()
	covered.resize(circles.size())
	_rows_for(circles,circle_groups,covered,segments)
	_shore_runs_for(circles,prop_circles,covered,segments)
	segments = _merge_segments_list(segments)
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

static func straight(a: Vector2,dir: Vector2,c: Vector2) -> bool:
	var v := c-a
	return v.dot(dir)>.01 and absf(dir.cross(v))<.03

static func _rows_for(clist: Array[Vector3],groups: PackedInt32Array,covered: PackedByteArray,out_segs: Array[AABB]):
	var start := 0
	for count in groups:
		var end := start+count
		var i := start
		while i<end:
			var j := i
			while j+1<end and linked(clist[j],clist[j+1]):
				j += 1
			if j>i:
				_chain_for(clist,range(i,j+1),covered,out_segs,i==start and j==end-1)
			i = j+1
		start = end

static func _chain_for(clist: Array[Vector3],order: Array,covered: PackedByteArray,out_segs: Array[AABB],whole:=false):
	var n := order.size()
	if whole and n>=3 and linked(clist[order[n-1]],clist[order[0]]):
		for k in n:
			var before := flat(clist[order[(k-1+n)%n]])
			var here := flat(clist[order[k]])
			var after := flat(clist[order[(k+1)%n]])
			if not straight(here,before.direction_to(here),after):
				order = order.slice(k)+order.slice(0,k)
				order.append(order[0])
				break
	var s := 0
	while s<order.size()-1:
		var a := flat(clist[order[s]])
		var dir := a.direction_to(flat(clist[order[s+1]]))
		var e := s+1
		while e+1<order.size() and straight(a,dir,flat(clist[order[e+1]])) and flat(clist[order[e+1]]).distance_to(a)>flat(clist[order[e]]).distance_to(a):
			e += 1
		out_segs.append(segment(a,flat(clist[order[e]]),clist[order[s]].z))
		for k in range(s,e+1):
			covered[order[k]] = 1
		s = e

static func pixel_key(x: int,y: int) -> int:
	return x+(y<<24)

static func _shore_runs_for(clist: Array[Vector3],start_idx: int,covered: PackedByteArray,out_segs: Array[AABB]):
	var at := {}
	for i in range(start_idx,clist.size()):
		var c := clist[i]
		at[pixel_key(roundi(c.x/Ground.PIXEL-.5),roundi(c.y/Ground.PIXEL-.5))] = i
	for i in range(start_idx,clist.size()):
		var c := clist[i]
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
			var end := clist[at[pixel_key(gx+d.x*(n-1),gy+d.y*(n-1))]]
			out_segs.append(segment(flat(c),flat(end),c.z,EDGE))
			for m in n:
				covered[at[pixel_key(gx+d.x*m,gy+d.y*m)]] = 1

const TURNS := 90
static func _merge_segments_list(segs: Array[AABB]) -> Array[AABB]:
	var merged := true
	while merged:
		merged = false
		var buckets := {}
		var keys := []
		for i in segs.size():
			var k := line_key(segs[i])
			keys.append(k)
			if not buckets.has(k):
				buckets[k] = []
			buckets[k].append(i)
		var gone := {}
		for i in segs.size():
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
						var joined = join(segs[i],segs[j])
						if joined!=null:
							segs[i] = joined
							gone[j] = true
							merged = true
		if merged:
			var kept: Array[AABB] = []
			for i in segs.size():
				if not gone.has(i):
					kept.append(segs[i])
			segs = kept
	return segs

static func line_key(s: AABB) -> Vector3i:
	var a := Vector2(s.position.x,s.position.y)
	var dir := a.direction_to(Vector2(s.size.x,s.size.y))
	var angle := fposmod(dir.angle(),PI)
	var turn := clampi(floori(angle/PI*TURNS),0,TURNS-1)
	var normal := Vector2.from_angle(angle).orthogonal()
	return Vector3i(roundi(s.position.z*100),turn,roundi(normal.dot(a)/.1))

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

func open_pixel(key: Vector2i,row: int,col: int) -> bool:
	var n := Ground.PIXELS
	var other := key+Vector2i(floori(float(col)/n),-floori(float(row)/n))
	var tile: Tile = ensure_chunk(other)
	if not tile:
		return false
	return not Ground.blocking(tile.kinds[posmod(row,n)*n+posmod(col,n)])

func covers(p: Vector2) -> bool:
	return has_chunk(key_at(p))

func kind_at(p: Vector2) -> int:
	var tile: Tile = ensure_chunk(key_at(p))
	if not tile:
		return -1
	var corner := origin(tile.key)
	var col := clampi(floori((p.x-corner.x)/Ground.PIXEL),0,Ground.PIXELS-1)
	var row := clampi(floori((corner.y+TILE-p.y)/Ground.PIXEL),0,Ground.PIXELS-1)
	return tile.kinds[row*Ground.PIXELS+col]

func blocked(p: Vector2) -> bool:
	return Ground.blocking(kind_at(p)) if covers(p) else false

func building_at(p: Vector2) -> FloorPlan:
	var tile: Tile = ensure_chunk(key_at(p))
	if tile:
		for plan in tile.buildings:
			if plan.bounds.has_point(p):
				return plan
	return null

# Travellers on opposite halves of the same staircase still meet.
func connected(a: Vector2,level_a: int,b: Vector2,level_b: int) -> bool:
	if level_a==level_b:
		return true
	if absi(level_a-level_b)!=1:
		return false
	var plan := building_at(a)
	if not plan:
		return false
	var flight := plan.flight_at(a,level_a)
	return flight!=null and flight.contains(b,level_b)

func height(p: Vector2,storey:=0) -> float:
	var tile: Tile = ensure_chunk(key_at(p))
	if not tile:
		return 0.0 if Ground.under(p) else Ground.relief_at(p.x,p.y)
	for plan in tile.buildings:
		if plan.bounds.has_point(p):
			return plan.height(p,storey)
	if tile.data.has("ramps"):
		for d in tile.data.ramps:
			var offset := p-Vector2(d[0],d[1])
			var along: float = offset.dot(Vector2(d[4],d[5]))
			if absf(offset.dot(Vector2(d[2],d[3])))<=d[6] and absf(along)<=d[7]:
				return d[8]+d[9]*(d[7]-along)/(2.0*d[7])
	# A little past the edge as well, where the water under it is deck.
	var deck := deck_at(tile,p,.25 if tile.data.has("decks") and kind_at(p)==Ground.DECK else 0.0)
	if deck:
		return deck[8]
	var corner := origin(tile.key)
	return Ground.height(tile.posts,p.x-corner.x,p.y-corner.y)

# Whether there is a roof over p: no rain and no snow (0.59.2, roofs.gd).
func roofed(p: Vector2) -> bool:
	var tile: Tile = ensure_chunk(key_at(p))
	return tile!=null and tile.data.has("roofs") and Roofs.over(tile.data.roofs,p)

# The bridge or pier whose boards are under p, over water or land.
func deck_at(tile: Tile,p: Vector2,margin:=0.0) -> Array:
	for d in tile.data.get("decks",[]):
		var offset := p-Vector2(d[0],d[1])
		if absf(offset.dot(Vector2(d[2],d[3])))<=d[6]+margin and absf(offset.dot(Vector2(d[4],d[5])))<=d[7]+margin:
			return d
	return []

func on_boards(p: Vector2) -> bool:
	var tile: Tile = ensure_chunk(key_at(p))
	return tile!=null and not deck_at(tile,p).is_empty()

func on_stair(p: Vector2) -> bool:
	var tile: Tile = ensure_chunk(key_at(p))
	if not tile or not tile.data.has("ramps"):
		return false
	for d in tile.data.ramps:
		var offset := p-Vector2(d[0],d[1])
		if absf(offset.dot(Vector2(d[2],d[3])))<=d[6] and absf(offset.dot(Vector2(d[4],d[5])))<=d[7]:
			return true
	return false

func keep(origin_point: Vector2,next: Vector2) -> Vector2:
	if not covers(origin_point):
		return next
	if not covers(next):
		var corner := origin(key_at(origin_point))
		next = next.clamp(corner,corner+Vector2.ONE*(TILE-.001))
	if blocked(next):
		return origin_point
	return next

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

func tiled() -> bool:
	return not fonts.is_empty()

# Since 0.48 there are several fonts. Home is the one beside the arrival
# marker: where a new traveller wakes.
func font_point() -> Vector2:
	if fonts:
		return near_font(arrivals[0].at if arrivals else fonts[0].at)
	if arrivals:
		return arrivals[0].at
	return extent.get_center()

# The font nearest a place: where someone who falls there comes back to.
func near_font(p: Vector2) -> Vector2:
	var best := font_point() if fonts.is_empty() else Vector2.ZERO
	var least := INF
	for f in fonts:
		var d: float = p.distance_squared_to(f.at)
		if d<least:
			least = d
			best = f.at
	return best

func start_point() -> Vector2:
	return arrivals[0].at if arrivals else font_point()

func guest_point(i: int) -> Vector2:
	return start_point()+Vector2(i%5*1.35-2.7,-1.3)

func region_list() -> Array:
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

func check() -> Array[String]:
	var found: Array[String] = problems.duplicate()
	if not has_any_chunks():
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
	for i in fonts.size():
		for j in i:
			if fonts[i].at.distance_to(fonts[j].at)<FONTS_APART:
				found.append('world/tiles: font markers "%s" in %s and "%s" in %s are %.0f m apart. Give each settlement one font, at least %d m from the next.' % [fonts[j].name,label(fonts[j].tile),fonts[i].name,label(fonts[i].tile),fonts[i].at.distance_to(fonts[j].at),FONTS_APART])
	for f in fonts:
		if blocked(f.at):
			found.append('%s, font marker "%s" stands on water or cliff. Move it onto open ground.' % [label(f.tile),f.name])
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
	for seam in seams:
		var where := 'seam "%s"' % seam.name
		var other := seams.filter(func(o): return o.name==seam.to)
		if other.size()!=1 or other[0].to!=seam.name:
			found.append('%s, %s leads to "%s", but there should be exactly one seam of that name and it should lead back.%s' % [label(seam.tile),where,seam.to,guess(Checker,seam.to,seams.map(func(o): return o.name))])
		elif seam["in"].dot(other[0]["in"])>-.999 or not is_equal_approx(seam.r,other[0].r):
			found.append('%s, %s and "%s" should be as wide as each other and turned opposite ways, so whoever walks through keeps walking straight on.' % [label(seam.tile),where,seam.to])
	var known: Dictionary = preload("res://content.gd").data("gates")
	for g in gates:
		var where := '%s, guarded gate "%s"' % [label(g.tile),g.name]
		if not known.has(g.gate):
			found.append('%s: "%s" is not in data/gates.json. Use one of %s.' % [where,g.gate,", ".join(known.keys())])
		if blocked(g.at):
			found.append('%s stands on water or cliff. Put it on the road it guards.' % where)
		var across: Vector2 = g.along.orthogonal()
		for side in [-1,1]:
			if not blocked(g.at+across*side*g.half):
				found.append('%s can be walked round: its %s end is on open ground. Make it wider, or move it to where the road is narrow.' % [where,"left" if side>0 else "right"])
	for d in targets:
		if blocked(d.at):
			found.append('%s, training target "%s" stands on water or cliff. Move it onto open ground.' % [label(d.tile),d.name])
	var shelf: Dictionary = preload("res://content.gd").data("books")
	for d in books:
		if not shelf.has(d.book):
			found.append('%s: a book called "%s" lies there, and data/books.json has none. Use one of %s.' % [label(d.tile),d.book,", ".join(shelf.keys())])
	if not tiled():
		found.append("world/tiles: no tile has a font marker, so there is nowhere to rest or return to. Put one font marker in the town square.")
	else:
		if arrivals.is_empty():
			found.append('world/tiles: there is a font marker ("%s" in %s) but no arrival marker, so nobody would know where to appear. Put one arrival marker beside the font.' % [fonts[0].name,label(fonts[0].tile)])
		elif arrivals[0].at.distance_to(font_point())>REST-.25:
			found.append('%s, arrival marker "%s" is %.1f m from the font. Travellers who return to the font appear there, so put it within %.1f m of the font marker, where they can rest at once.' % [label(arrivals[0].tile),arrivals[0].name,arrivals[0].at.distance_to(font_point()),REST-.25])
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
