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
var dens := []           # {tile, name, creature, count, at}
var residents := {}      # resident id -> {tile, name, at}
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
	map.digest = hashing.finish().hex_encode()
	return map

# What client and server must agree on. Excludes notes and input hashes.
static func gameplay(data: Dictionary) -> Dictionary:
	var out := {}
	for key in ["format","tile","ground","heights","circles","dens","residents","regions","arrivals","fonts","decks"]:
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
	for c in data.get("circles",[]):
		if c is Array and c.size()==3:
			circles.append(Vector3(c[0],c[1],c[2]))
	for d in data.get("dens",[]):
		dens.append({"tile":key,"name":str(d.get("name","")),"creature":str(d.get("creature","")),"count":int(d.get("count",1)),"at":point(d.get("at"))})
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

# Once every tile is added: the shore circles of all of them.
func shores():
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
	var corner := origin(tile.key)
	return Ground.height(tile.posts,p.x-corner.x,p.y-corner.y)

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
