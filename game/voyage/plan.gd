extends RefCounted

# The packet Marigold (0.58): her decks as somewhere to walk. It answers the
# questions motion.gd asks of a map (world/map.gd), so walking, floors and
# walls aboard work as they do ashore.
#
# Places are metres east and north from the middle of the ship. She always
# points north, at sea and in port. Floor 0 is the hold, where creatures can be
# (they keep to a map's lowest floor), floor 1 where people live and floor 2 the
# deck. The rooms are big for a ship: this is where somebody first learns to
# walk with a mouse (creator).
# Only the player's own machine keeps this: nobody else is aboard.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const FloorPlan = preload("res://world/floor_plan.gd")

const BODY := Map.BODY
const HOLD := 0
const BELOW := 1
const ABOVE := 2
const RISE := 2.7
const BILGE := .62           # the hold's floor: above the highest swell, so no water shows inside
const LOWER := BILGE+RISE
const DECK := LOWER+RISE
const POOP := .92            # how far the quarterdeck stands above the deck

# Open water, on tiles that hold nothing else, and alongside the West Pier. Out
# there the last of the sun goes down beside her sails, with the first of the
# islands off the bow, and the edge of the world is out of sight.
const AT_SEA := Vector2(1040,3990)
const IN_PORT := Vector2(1280.2,3929.2)
const GANGWAY := -6.2        # how far north of her middle the rail opens
const ASHORE := Vector2(1289.4,3928)

const STERN := -21.0
const BOW := 23.6
const BEAM := 6.2            # half her width inside, amidships

# The walls on the middle floor, from stern to bow.
const AFT := -20.0
const CABINS := -12.2        # cabin and washrooms end, the lobby begins
const SIDES := [-1.0,2.2]    # the walls between the cabin, the men's and the women's
const LOBBY := -8.2          # the lobby ends, the mess begins
const MESS := 3.2            # the mess ends, the passage begins
const SHOP := Vector2(1.2,9.6)   # the barber's west wall, and north wall
const FORE := 18.6
const HOLD_AFT := -10.0      # the hold is one open space from here to FORE
const STAIR := Rect2(-5.75,5.7,2.1,4.6)    # up to the deck, from its south end
const HATCH := Rect2(1.5,10.5,2.3,4.6)     # down to the hold, from its north end
const BREAK := -10.5         # where the quarterdeck begins
const STEPS := 1.6           # how long the way up to it is
const LADDERS := [-4.1,4.1]  # its two flights, by how far east
const LADDER := .85          # half as wide

# Doors: middle, and half the opening. Which room each leads to.
const DOORS := {
	"cabin": [Vector2(-3.0,CABINS),.75],
	"men": [Vector2(.60,CABINS),.72],
	"women": [Vector2(3.80,CABINS),.72],
	"mess": [Vector2(0,LOBBY),.85],
	"passage": [Vector2(-1.6,MESS),.85],
	"barber": [Vector2(SHOP.x,6.4),.75],
	"stores": [Vector2(2.65,15.2),1.15],
	"stair": [Vector2(-4.70,5.6),1.05],
	"gangway": [Vector2(BEAM,GANGWAY),.85],
}
const MASTS := [Vector2(0,-2.2),Vector2(0,12.8)]
const HELM := Vector2(0,-14.4)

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
	if n<-9:
		return lerpf(5.1,BEAM,clampf((n-STERN)/(-9-STERN),0,1))
	if n<6:
		return BEAM
	var t := (n-6)/(BOW+.6-6)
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
		for i in range(1,31):
			var n := lerpf(STERN+.3,BOW-.5,i/30.0)
			var next := Vector2(side*half(n),n)
			walls.append([ABOVE,last,next,.02])
			# Finer forward, the further down.
			walls.append([BELOW,last,next,.04+.22*smoothstep(8,19,n)])
			walls.append([HOLD,last,next,.04+.48*smoothstep(8,19,n)])
			last = next
	walls.append([ABOVE,Vector2(-half(STERN),STERN+.3),Vector2(half(STERN),STERN+.3),.05])
	walls.append([ABOVE,Vector2(-half(BOW-.5),BOW-.5),Vector2(half(BOW-.5),BOW-.5),.05])
	# Below: across at each partition, open where there is a door.
	across(walls,AFT,[])
	across(walls,CABINS,["cabin","men","women"])
	across(walls,LOBBY,["mess"])
	across(walls,MESS,["passage"])
	across(walls,FORE,[])
	across(walls,HOLD_AFT,[],HOLD)
	across(walls,FORE,[],HOLD)
	for side in SIDES:
		walls.append([BELOW,Vector2(side,AFT),Vector2(side,CABINS),.07])
	var shop: Array = DOORS.barber
	walls.append([BELOW,Vector2(SHOP.x,MESS),Vector2(SHOP.x,shop[0].y-shop[1]-.07),.07])
	walls.append([BELOW,Vector2(SHOP.x,shop[0].y+shop[1]+.07),Vector2(SHOP.x,SHOP.y),.07])
	walls.append([BELOW,Vector2(SHOP.x,SHOP.y),Vector2(BEAM+.1,SHOP.y),.07])
	for mast in MASTS:
		walls.append([HOLD,mast,mast+Vector2(0,.01),.26])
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
	var data := {"at":[at.x,at.y,BILGE],"half":[7.4,25.0],"rise":RISE,"bottom":HOLD,"top":ABOVE,
		"walls":walls.map(func(w): return [w[0],w[1].x,w[1].y,w[2].x,w[2].y,maxf(w[3],.01)]),
		"stairs":[[BELOW,STAIR.get_center().x,STAIR.position.y,STAIR.get_center().x,STAIR.end.y,STAIR.size.x],
			[HOLD,HATCH.get_center().x,HATCH.position.y,HATCH.get_center().x,HATCH.end.y,HATCH.size.x]]}
	decks = FloorPlan.new(data,BODY)
	# The street-level doors a building shuts to creatures mean nothing here.
	decks.entrances.clear()

func across(walls: Array,n: float,doors: Array,level:=BELOW):
	var x := -half(n)-.1
	for id in doors:
		var door: Array = DOORS[id]
		walls.append([level,Vector2(x,n),Vector2(door[0].x-door[1]-.07,n),.07])
		x = door[0].x+door[1]+.07
	walls.append([level,Vector2(x,n),Vector2(half(n)+.1,n),.07])

# Where things stand: [floor, a, b, half as thick]. ship.gd draws them there.
const BUNK := Rect2(-5.05,-19.5,1.35,2.4)
const TABLES := [Rect2(-4.75,-6.0,1.05,4.6),Rect2(3.7,-6.0,1.05,4.6)]
const COUNTER := Rect2(2.4,1.75,3.4,.70)
const CHAIR := Vector2(3.9,6.2)
const DESK := Rect2(-2.9,-19.85,1.15,.60)
const CLOSET := Rect2(-5.60,-12.88,1.05,.56)     # where a cloak hangs
const HAMMOCKS := [Rect2(-4.95,11.5,.8,2.5),Rect2(-4.25,14.6,.8,2.4)]    # the crew's
const CHEST := Vector2(-1.55,-13.3)
const STOOD := [Vector3(-5.4,2.5,.45),Vector3(-4.45,2.62,.42),Vector3(5.6,-.35,.30)]     # in the mess
const TRUNKS := [Vector3(-3.35,17.5,.42),Vector3(4.05,17.3,.42)]     # the crew's
const MAIN_HATCH := Rect2(-1.8,2.4,3.6,3.3)
const WINDLASS := Rect2(-.7,18.9,1.4,.8)
# Which washroom somebody uses is who they are (creator, 0.58): the same things
# in each, this far along from its west wall.
const WASHROOMS := {"men": "m", "women": "f"}
const SHELVES := Rect2(2.5,9.03,3.0,.45)   # the barber's

static func west_of(id: String) -> float:
	return SIDES[0 if id=="men" else 1]

static func washstand(id: String) -> Rect2:
	return Rect2(west_of(id)+.09,-17.6,.56,2.0)

# Where you stand to wash.
static func basin(id: String) -> Vector2:
	return Vector2(west_of(id)+1.12,-16.6)

static func closet_seat(id: String) -> Rect2:
	return Rect2(west_of(id)+2.05,-19.85,.85,.70)

static func tub(id: String) -> Vector2:
	return Vector2(west_of(id)+2.56,-14.6)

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
		out.append([BELOW,tub(id),tub(id)+Vector2(0,.01),.52])
	for bed in HAMMOCKS:
		slab.call(bed,BELOW)
	out.append([BELOW,CHEST-Vector2(0,.2),CHEST+Vector2(0,.2),.32])
	for c in STOOD+TRUNKS:
		out.append([BELOW,Vector2(c.x,c.y),Vector2(c.x,c.y+.01),c.z])
	out.append([BELOW,CHAIR,CHAIR+Vector2(0,.01),.36])
	slab.call(SHELVES,BELOW)
	for c in CARGO:
		out.append([HOLD,Vector2(c.x,c.y),Vector2(c.x,c.y+.01),c.z])
	for p in POSTS:
		out.append([HOLD,p,p+Vector2(0,.01),.13])
	out.append([ABOVE,HELM,HELM+Vector2(.01,0),.42])
	slab.call(MAIN_HATCH,ABOVE)
	slab.call(WINDLASS,ABOVE)
	for level in [BELOW,ABOVE]:      # no squeezing past the stair
		out.append([level,Vector2(-6.0,STAIR.position.y+.1),Vector2(-6.0,STAIR.end.y-.1),.25])
	for c in LASHED:
		out.append([ABOVE,Vector2(c.x,c.y),Vector2(c.x,c.y+.01),c.z])
	return out

# Barrels, crates and wine in the hold, along the sides and in two islands with
# plenty of floor between, and what is lashed on deck: east, north, radius.
const CARGO := [Vector3(-5.35,-8.7,.45),Vector3(-4.3,-9.0,.42),Vector3(-5.45,-7.5,.42),Vector3(-5.5,-1.7,.45),Vector3(-5.45,-.6,.42),
	Vector3(-5.5,5.4,.45),Vector3(-4.55,5.9,.42),Vector3(-5.4,6.5,.45),Vector3(-4.9,13.2,.45),Vector3(-4.6,14.3,.42),Vector3(-3.3,17.3,.45),
	Vector3(5.35,-8.8,.45),Vector3(4.3,-9.1,.42),Vector3(5.5,-4.0,.45),Vector3(5.45,-2.9,.42),Vector3(5.5,3.2,.45),Vector3(5.45,4.3,.42),
	Vector3(5.35,9.5,.45),Vector3(5.1,10.6,.42),Vector3(-2.3,10.2,.45),Vector3(-1.35,10.7,.42),Vector3(1.4,-6.9,.45),Vector3(2.3,-6.5,.42)]
const POSTS := [Vector2(-3.1,-5.0),Vector2(3.1,-5.0),Vector2(-3.1,1.4),Vector2(3.1,1.4),Vector2(-3.1,7.8),Vector2(3.1,7.8)]
const LASHED := [Vector3(5.35,3.4,.40),Vector3(5.35,4.4,.40),Vector3(4.95,12.4,.45),Vector3(-5.35,-4.9,.42),Vector3(-5.4,-5.9,.40)]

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

# Her decks are not the shore's. What is shut in below, ship.gd knows.
func roofed(p: Vector2) -> bool:
	return not covers(p) and shore.roofed(p)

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

# All of her is timber underfoot.
func on_boards(p: Vector2) -> bool:
	return covers(p) or shore.on_boards(p)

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
	if storey==HOLD:
		return "stores"
	if q.y<CABINS:
		return "cabin" if q.x<SIDES[0] else "men" if q.x<SIDES[1] else "women"
	if q.y<LOBBY:
		return "lobby"
	if q.y<MESS:
		return "mess"
	return "barber" if q.x>SHOP.x and q.y<SHOP.y else "passage"

func beside(p: Vector2,door: String,reach:=1.1) -> bool:
	return local(p).distance_to(DOORS[door][0])<reach
