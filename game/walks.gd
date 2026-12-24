extends RefCounted

# Where a traveller has walked, alive (docs/technical-architecture.md). The land
# is marked off in squares of 32 metres and each one they set foot in is ticked.
# Kept with the traveller and by whoever keeps the traveller: the server online,
# solo play in its own save. Nobody is told of it, and no message can change it.
#
# The squares are kept by the tile, 36 to one of 192 m, so that somebody who has
# been nowhere much takes up next to nothing.

const SIDE := 32.0
const ACROSS := 6            # squares along one side of a tile
const TILE := SIDE*ACROSS
const EVERY := (1<<(ACROSS*ACROSS))-1
const BYTES := 7             # a tile: where it is (2) and its squares (5)
const MOST := 4096           # tiles read from a save, several times the world

# SPOILERS (data/wisp.json unfound). A square may reach from ground everybody
# knows into a place that has to be found. Which of those they have stood in.
static var UNFOUND: Array = preload("res://content.gd").data("wisp").unfound
const WELL_IN := 13.0        # metres past its edge
var found := 0               # a bit for each
var _close := []             # those that reach into the square they are in

var tiles := {}              # Vector2i -> its squares, one bit each
var _at := Vector2i(1<<30,0) # the square they are in, so that a step inside it costs one comparison
static var _plain := RegEx.create_from_string("\\A[A-Za-z0-9+/]*={0,2}\\z")
var _text := ""              # as it is saved, until another square is ticked

static func square(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/SIDE),floori(p.y/SIDE))

static func tile_of(s: Vector2i) -> Vector2i:
	return Vector2i(floori(s.x/float(ACROSS)),floori(s.y/float(ACROSS)))

static func bit(s: Vector2i) -> int:
	return 1<<(posmod(s.y,ACROSS)*ACROSS+posmod(s.x,ACROSS))

# Somebody alive has just moved here. True if they had never been.
func tread(p: Vector2) -> bool:
	var s := square(p)
	if s==_at:
		if _close:
			find(p)
		return false
	_at = s
	_close = range(UNFOUND.size()).filter(func(i): return found>>i&1==0 and touches(s,UNFOUND[i]))
	find(p)
	return add(s)

func find(p: Vector2):
	for i in _close.duplicate():
		var o: Vector3 = UNFOUND[i]
		if p.distance_to(Vector2(o.x,o.y))<o.z-WELL_IN:
			found |= 1<<i
			_close.erase(i)

static func touches(s: Vector2i,o: Vector3) -> bool:
	var near := Vector2(clampf(o.x,s.x*SIDE,(s.x+1)*SIDE),clampf(o.y,s.y*SIDE,(s.y+1)*SIDE))
	return near.distance_to(Vector2(o.x,o.y))<o.z

func add(s: Vector2i) -> bool:
	var key := tile_of(s)
	if absi(key.x)>127 or absi(key.y)>127:
		return false
	var before: int = tiles.get(key,0)
	var now := before|bit(s)
	if now==before:
		return false
	tiles[key] = now
	_text = ""
	return true

func knows(p: Vector2) -> bool:
	return knows_square(square(p))

func knows_square(s: Vector2i) -> bool:
	return tiles.get(tile_of(s),0)&bit(s)!=0

func count() -> int:
	var n := 0
	for squares: int in tiles.values():
		while squares:
			squares &= squares-1
			n += 1
	return n

func text() -> String:
	if _text=="" and tiles:
		var bytes := PackedByteArray()
		bytes.resize(tiles.size()*BYTES)
		var i := 0
		for key: Vector2i in tiles:
			bytes.encode_s8(i,key.x)
			bytes.encode_s8(i+1,key.y)
			bytes.encode_u32(i+2,tiles[key]&0xFFFFFFFF)
			bytes.encode_u8(i+6,tiles[key]>>32)
			i += BYTES
		_text = Marshalls.raw_to_base64(bytes)
	return _text

# From a save, read with care: what makes no sense is left out, and a spoilt
# one costs the traveller their memory of the land and nothing else.
func read(saved,places = 0):
	tiles = {}
	_close = []
	found = int(places)&((1<<UNFOUND.size())-1) if (places is float or places is int) and is_finite(places) and places>=0 and places<1<<31 else 0
	_text = ""
	_at = Vector2i(1<<30,0)
	if not saved is String or saved.length()>MOST*BYTES*4/3+4 or saved.length()%4!=0:
		return
	if not _plain.search(saved):
		return
	var bytes := Marshalls.base64_to_raw(saved) if saved else PackedByteArray()
	if bytes.size()%BYTES!=0:
		return
	for i in range(0,bytes.size(),BYTES):
		var squares := (bytes.decode_u32(i+2)|bytes.decode_u8(i+6)<<32)&EVERY
		if squares:
			var key := Vector2i(bytes.decode_s8(i),bytes.decode_s8(i+1))
			tiles[key] = tiles.get(key,0)|squares
