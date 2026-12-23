extends RefCounted

# The packet Marigold (0.57): her decks as somewhere to walk. It answers the
# questions motion.gd asks of a map (world/map.gd), so walking, floors and
# walls aboard work as they do ashore.
#
# Places are metres east and north from the middle of the ship. She always
# points north, at sea and in port. Floor 0 is below decks, where creatures can
# be (they keep to a map's lowest floor), and floor 1 the deck.
# Only the player's own machine keeps this: nobody else is aboard.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const FloorPlan = preload("res://world/floor_plan.gd")

const BODY := Map.BODY
const BELOW := 0
const ABOVE := 1
const LOWER := .62           # above the highest swell, so no water shows inside
const DECK := 3.32
const RISE := DECK-LOWER
const POOP := .92            # how far the quarterdeck stands above the deck

# Open water, on tiles that hold nothing else, and alongside the West Pier.
const AT_SEA := Vector2(1056,3936)
const IN_PORT := Vector2(1280.9,3929.2)
const GANGWAY := -1.2        # how far north of her middle the rail opens
const ASHORE := Vector2(1289.4,3928)

const STERN := -14.0
const BOW := 15.4
const BEAM := 4.3            # half her width inside, amidships

# The walls below, from stern to bow.
const AFT := -13.1
const CABINS := -9.0         # cabin and washrooms end, the lobby begins
const SIDES := [-.95,1.35]   # the walls between the cabin, the men's and the women's
const LOBBY := -6.9          # the lobby ends, the mess begins
const MESS := 1.9            # the mess ends, the passage begins
const SHOP := Vector2(.75,6.9)   # the barber's west wall, and north wall
const STORES := 7.4          # the stores begin
const FORE := 13.4
const STAIR := Rect2(-3.72,2.9,1.56,3.6)
const BREAK := -7.2          # where the quarterdeck begins
const STEPS := 1.5           # how long the way up to it is
const LADDERS := [-2.75,2.75]    # its two flights, by how far east
const LADDER := .72          # half as wide

# Doors: middle, and half the opening. Which room each leads to.
const DOORS := {
	"cabin": [Vector2(-2.25,CABINS),.60],
	"men": [Vector2(.20,CABINS),.60],
	"women": [Vector2(2.50,CABINS),.60],
	"mess": [Vector2(0,LOBBY),.72],
	"passage": [Vector2(-.6,MESS),.72],
	"barber": [Vector2(SHOP.x,4.5),.62],
	"stores": [Vector2(-.7,STORES),.66],
	"stair": [Vector2(-2.94,2.8),.78],
	"gangway": [Vector2(4.3,GANGWAY),.85],
}
const MASTS := [Vector2(0,-.9),Vector2(0,9.2)]
const HELM := Vector2(0,-9.55)

var at := AT_SEA
var decks: FloorPlan
# The doors that are shut to this traveller for now.
var shut := {}

# The world she sails in. Whatever draws the sea and the shore asks this map
# about places off the ship, and is answered from there.
var shore = Map.shared()
var lazy := false
var seams := []
var gates := []
var ways := []
var open_sites := {}

func _get(property: StringName) -> Variant:
	return shore.get(property) if shore else null

func _init(where:=AT_SEA):
	moor(where)

# Half her width inside at a point along her length.
static func half(n: float) -> float:
	if n<-6:
		return lerpf(3.55,BEAM,clampf((n-STERN)/(-6-STERN),0,1))
	if n<4:
		return BEAM
	var t := (n-4)/(BOW+.6-4)
	return BEAM*sqrt(maxf(0,1-t*t))

func moor(where: Vector2):
	at = where
	lay()

func shut_only(doors: Array):
	var now := {}
	for id in doors:
		now[id] = true
	if now!=shut:
		shut = now
		lay()

# Walls as [floor, a, b, how thick]. Furniture stands among them.
func lay():
	var walls := []
	for side in [-1,1]:
		var last := Vector2(side*half(STERN+.3),STERN+.3)
		for i in range(1,24):
			var n := lerpf(STERN+.3,BOW-.5,i/23.0)
			var next := Vector2(side*half(n),n)
			walls.append([ABOVE,last,next,.02])
			walls.append([BELOW,last,next,.04])
			last = next
	walls.append([ABOVE,Vector2(-half(STERN),STERN+.3),Vector2(half(STERN),STERN+.3),.05])
	walls.append([ABOVE,Vector2(-half(BOW-.5),BOW-.5),Vector2(half(BOW-.5),BOW-.5),.05])
	# Below: across at each partition, open where there is a door.
	across(walls,AFT,-4,4,[])
	across(walls,CABINS,-4.3,4.3,["cabin","men","women"])
	across(walls,LOBBY,-4.4,4.4,["mess"])
	across(walls,MESS,-4.4,4.4,["passage"])
	across(walls,STORES,-4.4,4.4,["stores"])
	across(walls,FORE,-3,3,[])
	for side in SIDES:
		walls.append([BELOW,Vector2(side,AFT),Vector2(side,CABINS),.07])
	var shop: Array = DOORS.barber
	walls.append([BELOW,Vector2(SHOP.x,MESS),Vector2(SHOP.x,shop[0].y-shop[1]-.07),.07])
	walls.append([BELOW,Vector2(SHOP.x,shop[0].y+shop[1]+.07),Vector2(SHOP.x,SHOP.y),.07])
	walls.append([BELOW,Vector2(SHOP.x,SHOP.y),Vector2(4.4,SHOP.y),.07])
	for mast in MASTS:
		walls.append([BELOW,mast,mast+Vector2(0,.01),.24])
		walls.append([ABOVE,mast,mast+Vector2(0,.01),.30])
	for f in furniture():
		walls.append(f)
	# On deck: the front of the quarterdeck, and the rails of its ladders.
	var x := -half(BREAK)
	for ladder in LADDERS:
		walls.append([ABOVE,Vector2(x,BREAK),Vector2(ladder-LADDER,BREAK),.06])
		for side in [-1,1]:
			walls.append([ABOVE,Vector2(ladder+side*LADDER,BREAK),Vector2(ladder+side*LADDER,BREAK+STEPS),.04])
		x = ladder+LADDER
	walls.append([ABOVE,Vector2(x,BREAK),Vector2(half(BREAK),BREAK),.06])
	for id in shut:
		var door: Array = DOORS[id]
		var along := Vector2(0,1) if id in ["barber","gangway"] else Vector2(1,0)
		walls.append([ABOVE if id=="gangway" else BELOW,door[0]-along*door[1],door[0]+along*door[1],.02])
	var data := {"at":[at.x,at.y,LOWER],"half":[5.4,16.4],"rise":RISE,"bottom":BELOW,"top":ABOVE,
		"walls":walls.map(func(w): return [w[0],w[1].x,w[1].y,w[2].x,w[2].y,maxf(w[3],.01)]),
		"stairs":[[BELOW,STAIR.get_center().x,STAIR.position.y,STAIR.get_center().x,STAIR.end.y,STAIR.size.x]]}
	decks = FloorPlan.new(data,BODY)
	# The street-level doors a building shuts to creatures mean nothing here.
	decks.entrances.clear()

func across(walls: Array,n: float,from: float,to: float,doors: Array):
	var x := from
	for id in doors:
		var door: Array = DOORS[id]
		walls.append([BELOW,Vector2(x,n),Vector2(door[0].x-door[1]-.07,n),.07])
		x = door[0].x+door[1]+.07
	walls.append([BELOW,Vector2(x,n),Vector2(to,n),.07])

# Where things stand: [floor, a, b, half as thick]. ship.gd draws them there.
const BUNK := Rect2(-3.75,-12.7,1.15,2.15)
const TABLES := [Rect2(-2.95,-5.3,.95,3.1),Rect2(2.0,-5.3,.95,3.1)]
const COUNTER := Rect2(1.7,.55,2.4,.62)
const CHAIR := Vector2(2.55,4.6)
const DESK := Rect2(-2.35,-12.95,.95,.5)
const CLOSET := Rect2(-3.86,-9.58,.88,.50)     # where a cloak hangs
# Which washroom somebody uses is who they are (creator, 0.57): the same things
# in each, this far along from its west wall.
const WASHROOMS := {"men": "m", "women": "f"}
const SHELVES := Rect2(1.35,6.33,2.3,.45)   # the barber's

static func west_of(id: String) -> float:
	return SIDES[0 if id=="men" else 1]

static func washstand(id: String) -> Rect2:
	return Rect2(west_of(id)+.09,-12.45,.52,1.7)

# Where you stand to wash.
static func basin(id: String) -> Vector2:
	return Vector2(west_of(id)+1.05,-11.5)

static func closet_seat(id: String) -> Rect2:
	return Rect2(west_of(id)+(1.42 if id=="men" else 1.36),-12.95,.78,.62)

func furniture() -> Array:
	var out := []
	var slab := func(r: Rect2,level: int):
		# A run down the middle of its longer side, as thick as the shorter.
		var thick := minf(r.size.x,r.size.y)*.5
		var c := r.get_center()
		var reach := Vector2(maxf(r.size.x*.5-thick,.01),0) if r.size.x>r.size.y else Vector2(0,maxf(r.size.y*.5-thick,.01))
		out.append([level,c-reach,c+reach,thick])
	slab.call(BUNK,BELOW)
	for table in TABLES:
		slab.call(table,BELOW)
	slab.call(COUNTER,BELOW)
	slab.call(DESK,BELOW)
	slab.call(CLOSET,BELOW)
	for id in WASHROOMS:
		slab.call(washstand(id),BELOW)
		slab.call(closet_seat(id),BELOW)      # the seat of ease
	out.append([BELOW,CHAIR,CHAIR+Vector2(0,.01),.36])
	slab.call(SHELVES,BELOW)
	for c in CARGO:
		out.append([BELOW,Vector2(c.x,c.y),Vector2(c.x,c.y+.01),c.z])
	out.append([ABOVE,HELM,HELM+Vector2(.01,0),.42])
	slab.call(Rect2(-1.25,3.0,2.5,2.2),ABOVE)                 # the cargo hatch
	slab.call(Rect2(-.45,11.6,.9,.7),ABOVE)                   # the windlass
	out.append([ABOVE,Vector2(-4.02,STAIR.position.y+.1),Vector2(-4.02,STAIR.end.y-.1),.25])  # no squeezing past the stairhead
	for c in LASHED:
		out.append([ABOVE,Vector2(c.x,c.y),Vector2(c.x,c.y+.01),c.z])
	return out

# Barrels, crates and sacks in the stores, and lashed on deck: east, north, radius.
const CARGO := [Vector3(-3.35,8.05,.42),Vector3(-3.25,9.0,.42),Vector3(-3.15,10.0,.45),Vector3(3.3,8.1,.45),
	Vector3(3.25,9.1,.42),Vector3(2.95,10.1,.42),Vector3(-2.65,11.0,.42),Vector3(2.4,11.2,.45),Vector3(-1.5,12.6,.45),
	Vector3(.2,12.8,.42),Vector3(1.4,12.5,.4)]
const LASHED := [Vector3(3.55,3.2,.40),Vector3(3.55,4.1,.40),Vector3(3.25,8.4,.45),Vector3(-3.5,-3.4,.42),Vector3(-3.55,-4.4,.40)]

# ---------------------------------------------------------------- what motion.gd asks

func local(p: Vector2) -> Vector2:
	return p-at

func place(p: Vector2) -> Vector2:
	return p+at

func building_at(p: Vector2) -> FloorPlan:
	return decks if covers(p) else shore.building_at(p)

# How far up the quarterdeck: 0 on the main deck, 1 above.
static func climb(p: Vector2) -> float:
	if p.y<=BREAK:
		return 1.0
	for ladder in LADDERS:
		if absf(p.x-ladder)<=LADDER+.1:
			return clampf(1.0-(p.y-BREAK)/STEPS,0,1)
	return 0.0

func height(p: Vector2,storey:=0) -> float:
	if not covers(p):
		return shore.height(p,storey)
	var y := decks.height(p,storey)
	return y+POOP*climb(local(p)) if storey==ABOVE and not decks.flight_at(p,storey) else y

func covers(p: Vector2) -> bool:
	return decks.bounds.has_point(p)

func blocked(p: Vector2) -> bool:
	return not covers(p)

func kind_at(p: Vector2) -> int:
	return Ground.DECK if covers(p) else shore.kind_at(p)

func keep(origin_point: Vector2,next: Vector2) -> Vector2:
	return next if covers(next) else origin_point

func on_stair(_p: Vector2) -> bool:
	return false

func connected(a: Vector2,level_a: int,b: Vector2,level_b: int) -> bool:
	if level_a==level_b:
		return true
	var flight := decks.flight_at(a,level_a)
	return flight!=null and flight.contains(b,level_b)

func near_font(_p: Vector2) -> Vector2:
	return Vector2.INF

func font_point() -> Vector2:
	return Vector2.INF

func beyond_seams(_p: Vector2,_reach: float) -> Array:
	return []

func through(_from: Vector2,to: Vector2) -> Vector2:
	return to

func has_chunk(key: Vector2i) -> bool:
	return shore.has_chunk(key)

func has_any_chunks() -> bool:
	return shore.has_any_chunks()

func ensure_chunk(key: Vector2i):
	return shore.ensure_chunk(key)

static func key_at(p: Vector2) -> Vector2i:
	return Map.key_at(p)

static func origin(key: Vector2i) -> Vector2:
	return Map.origin(key)

func region_at(_p: Vector2) -> String:
	return ""

func region_list() -> Array:
	return []

# ---------------------------------------------------------------- rooms

# Which part of her someone is in, for the light, the talk and what E does.
func room(p: Vector2,storey: int) -> String:
	var q := local(p)
	if storey==ABOVE:
		return "poop" if q.y<BREAK else "deck"
	if q.y<CABINS:
		return "cabin" if q.x<SIDES[0] else "men" if q.x<SIDES[1] else "women"
	if q.y<LOBBY:
		return "lobby"
	if q.y<MESS:
		return "mess"
	if q.y>STORES:
		return "stores"
	return "barber" if q.x>SHOP.x and q.y<SHOP.y else "passage"

func beside(p: Vector2,door: String,reach:=1.1) -> bool:
	return local(p).distance_to(DOORS[door][0])<reach
