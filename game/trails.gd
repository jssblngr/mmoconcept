extends RefCounted

# Paths trodden into the snow (0.59). Whoever walks through deep snow packs it
# a little, and the next to come that way wades through less of it (motion.gd
# underfoot). A few crossings make a path; new snow and drifting fill it again.
#
# They belong to the weather (weather.gd), so everyone in the world has the same
# ones. In solo play the game lays them. Online only the server does, and tells
# each client the ones about them (protocol.gd S_TRAILS). They are not saved:
# like whatever lies on the ground, they are gone when the world restarts.
# Prototype tuning (docs/decisions.md).

const Ground = preload("res://world/ground.gd")
const SIDE := 16                     # metres to the side of a patch, one cell to a metre
const PACKS := .32                   # of what is still loose, for each metre walked on it
const FIRMS := .5                    # how much of the depth is gone where it is packed hard
const STRIDE := .5                   # metres between one mark and the next
const LEAPS := 3.0                   # further than this at once is no walking
const SHALLOW := 3.0                 # centimetres: less than this holds no path
const BURIES := 4.0                  # centimetres of new snow that fill a path to a third
const DRIFTS := BURIES/9000.0        # and what blows into it every second in any weather
const MOST := 3000                   # patches in the world; the oldest go first
const NEAR := 2                      # patches told about on each side of a traveller

class Patch:
	var key: Vector2i
	var cells := PackedByteArray()
	var cold := 0.0                  # weather.gd coldness, at its middle
	var due := 0.0                   # new snow that has yet to fill it, in centimetres
	var changed := 0

var patches := {}                    # by key
var told := 0                        # counts up whenever any of them changes
var _order: Array[Patch] = []
var _last := {}                      # where each walker last left a mark

func clear():
	patches.clear()
	_order.clear()
	_last.clear()
	told += 1

static func key_at(cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x>>4,cell.y>>4)

static func place_in(cell: Vector2i) -> int:
	return (cell.y&15)*SIDE+(cell.x&15)

func value(cell: Vector2i) -> int:
	var patch: Patch = patches.get(key_at(cell))
	return patch.cells[place_in(cell)] if patch else 0

# How hard the snow is packed at p: 0 as it fell, 1 as hard as it gets.
func at(p: Vector2) -> float:
	if patches.is_empty():
		return 0.0
	var q := p-Vector2(.5,.5)
	var cell := Vector2i(floori(q.x),floori(q.y))
	var f := q-Vector2(cell)
	if (cell.x&15)!=15 and (cell.y&15)!=15:
		var patch: Patch = patches.get(key_at(cell))
		if patch==null:
			return 0.0
		var i := place_in(cell)
		return lerpf(lerpf(patch.cells[i],patch.cells[i+1],f.x),lerpf(patch.cells[i+SIDE],patch.cells[i+SIDE+1],f.x),f.y)/255.0
	var right := Vector2i(1,0)
	var up := Vector2i(0,1)
	return lerpf(lerpf(value(cell),value(cell+right),f.x),lerpf(value(cell+up),value(cell+right+up),f.x),f.y)/255.0

# Somebody is at p now. motion is theirs: it knows what lies there. Called every
# step, and marks the snow only once they have gone a stride.
func walk(who,p: Vector2,motion):
	if not _last.has(who):
		_last[who] = p
		return
	var gone: float = p.distance_to(_last[who])
	if gone<STRIDE:
		return
	_last[who] = p
	if gone<LEAPS and motion.holds_trail(p):
		press(p,gone,motion.weather)

func forget(who):
	_last.erase(who)

# Shared among the four cells about the place, so a path is where people walk
# and not where the squares happen to lie.
func press(p: Vector2,metres: float,weather):
	var q := p-Vector2(.5,.5)
	var cell := Vector2i(floori(q.x),floori(q.y))
	var f := q-Vector2(cell)
	for k in 4:
		var by := Vector2i(k&1,k>>1)
		var part := (f.x if by.x else 1.0-f.x)*(f.y if by.y else 1.0-f.y)
		if part<.04:
			continue
		var patch := patch_for(cell+by,weather)
		var i := place_in(cell+by)
		var now: int = patch.cells[i]
		var more := roundi((255-now)*(1.0-exp(-PACKS*metres*part)))
		if more>0:
			patch.cells[i] = now+more
			told += 1
			patch.changed = told

func patch_for(cell: Vector2i,weather) -> Patch:
	var key := key_at(cell)
	var patch: Patch = patches.get(key)
	if patch==null:
		patch = Patch.new()
		patch.key = key
		patch.cells.resize(SIDE*SIDE)
		if weather:
			patch.cold = weather.at(Vector2(key*SIDE)+Vector2(8,8))
		patches[key] = patch
		_order.append(patch)
		if _order.size()>MOST:
			drop(_order[0])
	return patch

func drop(patch: Patch):
	patches.erase(patch.key)
	_order.erase(patch)
	told += 1

# Once every sixtieth of a second, a sixtieth of them: snow that has fallen and
# blown fills them in, and a thaw takes them away with the snow. From the last
# to the first, so that one that goes moves none past its turn.
func settle(weather,tick: int):
	var turn := 59-tick%60
	if _order.size()<=turn:
		return
	for i in range(turn+(_order.size()-1-turn)/60*60,-1,-60):
		var patch := _order[i]
		if maxf(weather.look(weather.snow,patch.cold),weather.look(weather.drifts,patch.cold))<1.0:
			drop(patch)
			continue
		patch.due += DRIFTS+weather.fall*weather.white(weather.warmth-patch.cold)*weather.FALLS/6000.0
		if patch.due>=.15:
			fill(patch,exp(-patch.due/BURIES))
			patch.due = 0.0

func fill(patch: Patch,left: float):
	var any := false
	for i in patch.cells.size():
		var now := patch.cells[i]
		if now:
			now = int(now*left)
			patch.cells[i] = now if now>7 else 0
			any = any or now>7
	told += 1
	patch.changed = told
	if not any:
		drop(patch)

# ------------------------------------------------------------ told to clients

# What the server has yet to tell a traveller at p of the patches about them, at
# most AT_ONCE and the nearest first. known is theirs: the changes they have
# been told, by patch. Whatever they leave behind is told as gone, so a client
# never keeps an old one.
const AT_ONCE := 8
func news(p: Vector2,known: Dictionary) -> Array[Patch]:
	var about: Array[Patch] = []
	if patches.is_empty() and known.is_empty():
		return about
	var mid := key_at(Vector2i(floori(p.x),floori(p.y)))
	for key in known.keys():
		if maxi(absi(key.x-mid.x),absi(key.y-mid.y))>NEAR+1:
			known.erase(key)
			about.append(none(key))
			if about.size()==AT_ONCE:
				return about
	for ring in NEAR+1:
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:
					continue
				var key := mid+Vector2i(x,y)
				var patch: Patch = patches.get(key)
				if patch and known.get(key,-1)!=patch.changed:
					known[key] = patch.changed
					about.append(patch)
				elif patch==null and known.has(key):
					known.erase(key)
					about.append(none(key))
				if about.size()==AT_ONCE:
					return about
	return about

static func none(key: Vector2i) -> Patch:
	var patch := Patch.new()
	patch.key = key
	return patch

# u8 patches, then for each: i16 east and north, u16 cells, then for
# each cell its place and how hard it is packed. No cells: the patch is gone.
static func pack(about: Array[Patch]) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u8(about.size())
	for patch in about:
		s.put_16(patch.key.x)
		s.put_16(patch.key.y)
		var on := PackedByteArray()
		for i in patch.cells.size():
			if patch.cells[i]:
				on.append(i)
				on.append(patch.cells[i])
		s.put_u16(on.size()>>1)
		s.put_data(on)
	return s.data_array

# On a client. False, and nothing changed, for bytes that are no such thing.
func take(data: PackedByteArray) -> bool:
	if data.size()<1 or data[0]>AT_ONCE:
		return false
	var found := []
	var from := 1
	for n in data[0]:
		if data.size()<from+6:
			return false
		var key := Vector2i(data.decode_s16(from),data.decode_s16(from+2))
		var count := data.decode_u16(from+4)
		from += 6
		if count>SIDE*SIDE or data.size()<from+count*2:
			return false
		var cells := PackedByteArray()
		cells.resize(SIDE*SIDE)
		for i in count:
			cells[data[from+i*2]] = data[from+i*2+1]
		found.append([key,cells,count])
		from += count*2
	if from!=data.size():
		return false
	for one in found:
		if one[2]==0:
			patches.erase(one[0])
			continue
		var patch: Patch = patches.get(one[0],Patch.new())
		patch.key = one[0]
		patch.cells = one[1]
		patch.changed = told+1
		patches[one[0]] = patch
	told += 1
	return true
