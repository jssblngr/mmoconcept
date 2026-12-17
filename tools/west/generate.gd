extends SceneTree

# One-off generator for the west region (0.38c, "The west in grey").
#
# It drew the first version of the 19 x 19 workshop tiles in game/world/tiles
# (0_0 in the south-west corner to 18_18 in the north-east, 64 m each) and
# the grey building blocks in game/props/grey. From then on the committed
# tiles are the source of truth: open them in the editor, move things, paint
# the pictures. This script is kept so the plan behind the first layout can
# be read and, if ever needed, a missing tile drawn again.
#
# It never overwrites a tile or prop preset that already exists unless told
# to with --force, so it cannot destroy hand edits by accident.
#
#   sh tools/west.sh                  draw only what is missing
#   sh tools/west.sh --only=4_9,5_9   only these tiles (when missing)
#   sh tools/west.sh --force          redraw everything (destroys hand edits)
#   sh tools/west.sh --uids           add stable uid lines to scenes lacking them
#
# Afterwards bake the tiles: cd game && godot --headless -s world/rebake.gd
#
# The plan (all of it prototype tuning, see docs/decisions.md):
#   x runs east and y north in metres from the south-west corner, as F3 shows.
#   Sea along the west, cliffs along the north and south edges and a cliff
#   band under thick forest along the east, so the edge is always closed.
#   Tallowquay, the town, sits on the coast around the font at (300, 608):
#   Brassring (the square) in the middle, the Netting (harbour, pier, sheds,
#   crooked lanes) to the west, Bellward (temple yard, bell tower, grid of
#   lanes) to the north, Threadmarket (market place, drill yard) to the
#   south and Kilnside (malt yard with rats, workshops, the town wall and
#   East Gate) to the east. Farms on three sides: Ryebarrow (hedged strips,
#   granary rats) north, Lowfold (fenced paddocks) east, Sorrelmead (walled
#   fields, mill tower, orchard) south. Beyond them the open east field, dry
#   and high to the north (the Highsward), low and wet to the south (the
#   Reedsward), split by the East Road and a hedged dyke. Then the river
#   Wend, crossed by Tollboard Bridge on the East Road, Shingle Ford in the
#   south and Heron Steps, stepping stones behind a thorn bank in the north.
#   Gloamholt forest beyond it, with Iri's clearing. Unnamed things off the
#   paths: a ruin with an arch, a stone ring, a hidden cove, a hollow and a
#   stub of tower on an islet beyond the pier. The lagoon on the north shore
#   (tile 2_15) is kept empty for the first shared encounter (0.40).

const Ground = preload("res://world/ground.gd")
const N := 19
const TILE := 64.0
const PX := .5
const W := N*128
const SIZE := N*64.0
const GRASS := 0
const EARTH := 1
const COBBLES := 2
const SAND := 3
const WATER := 4
const CLIFF := 5
const ROOT := "res://"
const TILES := "res://world/tiles/"
const GREY := "res://props/grey/"

const FONT := Vector2(300,608)
const ARRIVAL := Vector2(301.6,608)
const LAGOON := Vector2(162,990)
const COVE := Vector2(186,150)
const ISLET := Vector2(100,600)
const HOLLOW := Vector2(690,330)
const RING := Vector2(790,940)
const RUIN := Vector2(578,1068)
const CLEARING := Vector2(1010,650)
const FORD_Y := 290.0
const STEPS_Y := 780.0
const BRIDGE_Y := 608.0

# Grey building blocks: scene name -> script and the values the scene keeps.
# A tile writes only what differs from these.
const PRESETS := {
	"house_small":{"script":"block","style":"house","width":6.0,"depth":5.0,"height":4.5},
	"house_medium":{"script":"block","style":"house","width":8.0,"depth":6.0,"height":5.5},
	"house_large":{"script":"block","style":"house","width":11.0,"depth":8.0,"height":7.0},
	"hall":{"script":"block","style":"hall","width":18.0,"depth":10.0,"height":9.0},
	"tower":{"script":"block","style":"tower","width":5.0,"depth":5.0,"height":14.0},
	"shed":{"script":"block","style":"shed","width":10.0,"depth":5.0,"height":3.5},
	"wall":{"script":"block","style":"wall","width":8.0,"depth":0.8,"height":2.4},
	"hedge":{"script":"block","style":"hedge","width":8.0,"depth":1.2,"height":1.6},
	"fence":{"script":"block","style":"fence","width":6.0,"depth":0.2,"height":1.1},
	"stall":{"script":"block","style":"stall","width":3.0,"depth":2.5,"height":2.6},
	"standing_stone":{"script":"block","style":"stone","width":1.1,"depth":0.8,"height":2.4},
	"crops":{"script":"block","style":"crops","width":12.0,"depth":8.0,"height":0.7,"walk_through":true},
	"reeds":{"script":"block","style":"reeds","width":6.0,"depth":4.0,"height":1.2,"walk_through":true},
	"pier":{"script":"deck","style":"pier","length":20.0,"width":4.0},
	"bridge":{"script":"deck","style":"bridge","length":20.0,"width":5.0},
	"stepping_stones":{"script":"deck","style":"stones","length":10.0,"width":2.6},
	"log":{"script":"deck","style":"log","length":10.0,"width":1.6},
	"grove":{"script":"grove","kind":"mixed","radius":6.0,"count":12,"spacing":2.2,"seed":1},
}
const SCRIPTS := {"block":"res://world/pieces/block.gd","deck":"res://world/pieces/deck.gd","grove":"res://world/pieces/grove.gd"}
const ORDER := ["walk_through","style","kind","width","depth","height","length","radius","count","spacing","shade","seed"]
const PEOPLE := {"care":"Sella","master":"Bram","guard":"Kest","captain":"Orla","spring":"Ena","hospice":"Tovin",
	"host":"Orris","factor":"Nib","loom":"Vey","reed":"Ula","quay":"Tarn","ash":"Iri","warden":"Wenna"}
const MARKER_SCENES := {"font":"res://world/markers/font.tscn","arrival":"res://world/markers/arrival.tscn",
	"resident":"res://world/markers/resident.tscn","den":"res://world/markers/den.tscn","region":"res://world/markers/region.tscn"}

var kinds := PackedByteArray()
var heights := PackedFloat32Array()
var occupied := PackedByteArray()      # 1 m cells, 1 where something stands
var objects := []                      # {scene, at, rot, props, name, lift}
var markers := []                      # {kind, at, name, props}
var rng := RandomNumberGenerator.new()
var force := false
var only := []
var written := 0
var kept := 0

func _initialize():
	var args := OS.get_cmdline_user_args()
	force = "--force" in args
	for a in args:
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",",false)
	if "--uids" in args:
		stamp_uids()
		quit(0)
		return
	var started := Time.get_ticks_msec()
	write_presets()
	plan()
	write_tiles()
	print("West region: %d tiles written, %d kept as they were, %.1f s. Now bake: cd game && godot --headless -s world/rebake.gd" % [written,kept,(Time.get_ticks_msec()-started)/1000.0])
	quit(0)

# ------------------------------------------------------------ the shape of the land

func coast_x(y: float) -> float:
	var natural := 147.0+11.0*sin(y/61.0)+6.0*sin(y/19.0+2.0)-24.0*exp(-pow((y-930.0)/120.0,2))+10.0*exp(-pow((y-330.0)/90.0,2))
	var harbour := smooth(500.0,530.0,y)*(1.0-smooth(690.0,720.0,y))
	return lerpf(natural,172.0,harbour)

func north_edge(x: float) -> float:
	return 1110.0+9.0*sin(x/43.0)+5.0*sin(x/17.0+1.0)

func south_edge(x: float) -> float:
	return 106.0+8.0*sin(x/39.0)+5.0*sin(x/13.0+2.0)

func east_edge(y: float) -> float:
	return 1108.0+7.0*sin(y/41.0)+5.0*sin(y/15.0)

func river_x(y: float) -> float:
	return 930.0+16.0*sin((y-608.0)/150.0)+6.0*sin(y/47.0)

func river_half(y: float) -> float:
	return 7.0+1.5*sin(y/90.0)+4.0*exp(-pow((y-FORD_Y)/22.0,2))

static func smooth(a: float,b: float,x: float) -> float:
	return smoothstep(a,b,x) if a<b else 1.0-smoothstep(b,a,x)

# Ground height in metres (0 to 4) before water dips and cliffs rise.
func height_at(x: float,y: float) -> float:
	var h := .9+.45*smooth(170.0,460.0,x)
	h += .25*sin(x/53.0)*sin(y/71.0)*smooth(420.0,520.0,x+absf(y-608.0)*.6)
	var rx := river_x(y)
	var east := smooth(640.0,720.0,x)*(1.0-smooth(rx-70.0,rx-25.0,x))
	h += 1.3*smooth(600.0,700.0,y)*east
	h -= .45*(1.0-smooth(520.0,600.0,y))*east
	h += .6*(1.0-smooth(0.0,26.0,Vector2(x,y).distance_to(RING)))
	h -= 1.1*(1.0-smooth(4.0,18.0,Vector2(x,y).distance_to(HOLLOW)))
	if x>rx:
		h = lerpf(h,1.7+.35*sin(y/60.0)+.2*sin(x/23.0),smooth(rx+10.0,rx+60.0,x))
	var d := absf(x-rx)
	h = lerpf(h,.45,1.0-smooth(river_half(y),river_half(y)+36.0,d))
	var cx := coast_x(y)
	h = lerpf(.15,h,smooth(cx-6.0,cx+40.0,x))
	if y>north_edge(x)-4.0 or y<south_edge(x)+4.0 or x>east_edge(y)-4.0:
		h = maxf(h,2.2)
	return clampf(h,0.0,3.95)

# ------------------------------------------------------------ pixels

func col_of(x: float) -> int:
	return clampi(floori(x/PX),0,W-1)

# The same pixel the game reads for a point (world/map.gd kind_at).
func row_of(y: float) -> int:
	return clampi(floori((SIZE-y)/PX),0,W-1)

func centre(col: int,row: int) -> Vector2:
	return Vector2((col+.5)*PX,(W-row-.5)*PX)

func kind_at(p: Vector2) -> int:
	if p.x<0 or p.y<0 or p.x>=SIZE or p.y>=SIZE:
		return CLIFF
	return kinds[row_of(p.y)*W+col_of(p.x)]

func put(col: int,row: int,k: int,protect: bool):
	var i := row*W+col
	if protect and (kinds[i]==WATER or kinds[i]==CLIFF):
		return
	kinds[i] = k

# Every pixel whose centre lies in area, given to test(p) -> bool.
func paint(k: int,area: Rect2,test: Callable,protect:=true):
	var c0 := col_of(area.position.x)
	var c1 := col_of(area.end.x)
	var r0 := row_of(area.end.y)
	var r1 := row_of(area.position.y)
	for row in range(r0,r1+1):
		for col in range(c0,c1+1):
			var p := centre(col,row)
			if test.call(p):
				put(col,row,k,protect)

func rect(k: int,area: Rect2,protect:=true):
	paint(k,area,func(p): return area.has_point(p),protect)

func disc(k: int,c: Vector2,r: float,protect:=true):
	paint(k,Rect2(c-Vector2(r,r),Vector2(r,r)*2),func(p): return p.distance_to(c)<=r,protect)

func stroke(k: int,points: Array,width: float,protect:=true):
	var half := width*.5
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var area := Rect2(a,Vector2.ZERO).expand(b).grow(half+.5)
		paint(k,area,func(p): return Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<=half,protect)

# Strips across a field: every `every` metres a band `wide` metres of earth.
func strips(area: Rect2,along_x: bool,every: float,wide: float):
	paint(EARTH,area,func(p):
		var v: float = p.y if along_x else p.x
		# Offset so no strip starts exactly on a tile edge.
		return area.has_point(p) and fposmod(v+.75,every)<wide)

# ------------------------------------------------------------ the plan

func plan():
	rng.seed = 3802
	kinds.resize(W*W)
	heights.resize(W*W)
	occupied.resize(1216*1216)
	paint_land()
	paint_water()
	paint_edges()
	paint_fields()
	paint_roads()
	meet_at_edges()
	raise_heights()
	place_town()
	place_farms()
	place_field()
	place_river()
	place_forest()
	place_secrets()
	place_markers()

func paint_land():
	pass  # all grass to begin with (kind 0)

func paint_water():
	# The sea, beaches and the quay's straight edge.
	for row in W:
		var y := centre(0,row).y
		var cx := coast_x(y)
		var beach := 0.0 if (y>526.0 and y<694.0) else 6.0+3.0*sin(y/37.0)
		for col in W:
			var x := (col+.5)*PX
			if x<cx:
				kinds[row*W+col] = WATER
			elif x<cx+beach:
				kinds[row*W+col] = SAND
			else:
				break
	# The north-shore lagoon, kept empty for the first shared encounter.
	disc(SAND,LAGOON,27.0,false)
	disc(WATER,LAGOON,16.0,false)
	stroke(WATER,[LAGOON+Vector2(-12,-3),Vector2(coast_x(987.0)-3.0,986.0)],3.0,false)
	# A rock in the sea beyond the pier.
	disc(SAND,ISLET,6.0,false)
	disc(CLIFF,ISLET,3.5,false)
	# The river Wend and Shingle Ford.
	for row in W:
		var y := centre(0,row).y
		var rx := river_x(y)
		var hw := river_half(y)
		for col in range(col_of(rx-hw-6.0),col_of(rx+hw+6.0)+1):
			var x := (col+.5)*PX
			var d := absf(x-rx)
			if d<hw:
				kinds[row*W+col] = WATER
			elif d<hw+1.5+1.5*sin(y/13.0+x) and kinds[row*W+col]==GRASS:
				kinds[row*W+col] = SAND
			if absf(y-FORD_Y)<5.0 and d<hw+3.0:
				kinds[row*W+col] = SAND
	# Ponds in the Reedsward.
	for p in [[Vector2(705,455),10.0],[Vector2(785,250),13.0],[Vector2(862,385),9.0],[Vector2(725,195),8.0],[Vector2(820,520),7.0]]:
		disc(SAND,p[0],p[1]+2.5)
		disc(WATER,p[0],p[1],false)

func paint_edges():
	for row in W:
		var y := centre(0,row).y
		for col in W:
			var x := (col+.5)*PX
			var i := row*W+col
			if kinds[i]==WATER:
				continue
			if y>north_edge(x) or y<south_edge(x) or x>east_edge(y):
				kinds[i] = CLIFF
	# The hidden cove: a sand pocket in a ring of rock, open to the sea, with
	# one narrow cleft in from the fields.
	paint(CLIFF,Rect2(COVE-Vector2(60,44),Vector2(100,88)),func(p):
		var d: float = p.distance_to(COVE)
		var dy: float = absf(p.y-COVE.y)
		var mouth: bool = p.x<COVE.x-12.0 and dy<12.0
		if d>19.0 and d<33.0 and not mouth:
			return true
		return p.x<COVE.x-8.0 and dy>=12.0 and dy<40.0 and d>=19.0)
	disc(SAND,COVE,19.0)
	rect(SAND,Rect2(COVE.x-50,COVE.y-12,40,24))
	stroke(SAND,[COVE+Vector2(16,3),COVE+Vector2(32,6),COVE+Vector2(46,4)],2.6,false)

func paint_fields():
	# Ryebarrow: hedged strips north of town.
	for f in ryebarrow_fields():
		strips(f[0],f[1],7.0,2.5)
	# Sorrelmead: walled fields south of town (the orchard and yards stay grass).
	for f in sorrelmead_fields():
		if f[2]=="strips":
			strips(f[0],f[1],8.0,3.0)

func ryebarrow_fields() -> Array:
	return [[Rect2(192,762,100,90),true,"crops"],[Rect2(308,762,110,90),false,"strips"],[Rect2(432,762,196,90),true,"crops"],
		[Rect2(208,868,84,104),false,"strips"],[Rect2(384,868,76,104),true,"strips"],[Rect2(482,868,146,104),false,"crops"],
		[Rect2(218,988,74,100),true,"strips"],[Rect2(308,988,180,96),false,"strips"]]

func sorrelmead_fields() -> Array:
	return [[Rect2(192,392,100,72),true,"strips"],[Rect2(308,392,150,72),false,"strips"],[Rect2(482,392,146,72),true,"crops"],
		[Rect2(208,262,84,110),false,"strips"],[Rect2(308,262,150,110),true,"strips"],[Rect2(482,262,146,110),false,"strips"],
		[Rect2(244,134,48,108),true,"strips"],[Rect2(308,134,150,108),true,"orchard"],[Rect2(482,134,146,108),false,"crops"]]

func paint_roads():
	# Earth first, cobbles over it.
	var east_road := [Vector2(452,608),Vector2(540,612),Vector2(640,606),Vector2(720,611),Vector2(800,606),Vector2(880,609),Vector2(921,608)]
	stroke(EARTH,east_road,5.0)
	stroke(EARTH,[Vector2(944,608),Vector2(975,612),Vector2(998,628),CLEARING],3.5)
	disc(EARTH,CLEARING,9.0)
	# Lowfold lanes, Ryebarrow and Sorrelmead tracks.
	stroke(EARTH,[Vector2(540,612),Vector2(540,748)],3.5)
	stroke(EARTH,[Vector2(560,606),Vector2(560,474)],3.5)
	stroke(EARTH,[Vector2(300,750),Vector2(300,860),Vector2(296,980),Vector2(303,1086)],4.0)
	stroke(EARTH,[Vector2(186,860),Vector2(640,860)],3.5)
	stroke(EARTH,[Vector2(204,980),Vector2(560,980),Vector2(562,1012)],3.5)
	stroke(EARTH,[Vector2(470,860),Vector2(470,980)],3.0)
	stroke(EARTH,[Vector2(300,474),Vector2(300,380),Vector2(296,250),Vector2(300,128)],4.0)
	stroke(EARTH,[Vector2(186,382),Vector2(640,382)],3.5)
	stroke(EARTH,[Vector2(200,252),Vector2(640,252),Vector2(700,268),Vector2(780,284),Vector2(840,288),Vector2(river_x(FORD_Y)-river_half(FORD_Y)-2.0,FORD_Y)],3.5)
	stroke(EARTH,[Vector2(470,382),Vector2(470,318)],3.0)
	stroke(EARTH,[Vector2(470,252),Vector2(470,136)],3.0)
	# Forest paths beyond the river.
	var fx := river_x(FORD_Y)+river_half(FORD_Y)+2.0
	stroke(EARTH,[Vector2(fx,FORD_Y),Vector2(975,318),Vector2(1004,400),Vector2(996,520),Vector2(1004,600),Vector2(CLEARING.x,CLEARING.y-6)],2.6)
	var sx := river_x(STEPS_Y)+river_half(STEPS_Y)+2.0
	stroke(EARTH,[CLEARING+Vector2(0,6),Vector2(1004,712),Vector2(984,760),Vector2(sx,STEPS_Y)],2.2)
	stroke(EARTH,[Vector2(1004,712),Vector2(1040,800),Vector2(1030,920),Vector2(990,1010)],2.2)
	# Town: drill yard, square, streets, quay, market.
	rect(EARTH,Rect2(246,562,34,26))
	disc(COBBLES,FONT,12.0)
	stroke(COBBLES,[Vector2(176,608),Vector2(289,608)],7.0)
	stroke(COBBLES,[Vector2(311,608),Vector2(452,608)],7.0)
	stroke(COBBLES,[Vector2(300,619),Vector2(300,752)],6.0)
	stroke(COBBLES,[Vector2(300,597),Vector2(300,474)],6.0)
	rect(COBBLES,Rect2(172,528,16,164))
	rect(COBBLES,Rect2(262,498,76,58))
	# The Netting's crooked alleys.
	stroke(COBBLES,[Vector2(238,611),Vector2(216,648),Vector2(206,676),Vector2(188,690)],4.0)
	stroke(COBBLES,[Vector2(240,605),Vector2(222,570),Vector2(208,548),Vector2(188,532)],4.0)
	stroke(COBBLES,[Vector2(216,648),Vector2(188,650)],3.0)
	# Bellward's grid.
	for y in [664.0,706.0,744.0]:
		stroke(COBBLES,[Vector2(303,y),Vector2(437,y)],4.0)
	for x in [350.0,396.0]:
		stroke(COBBLES,[Vector2(x,611),Vector2(x,744)],4.0)
	rect(SAND,Rect2(224,648,62,72))
	stroke(SAND,[Vector2(285,683),Vector2(297,683)],5.0)
	# Threadmarket and Kilnside lanes.
	stroke(COBBLES,[Vector2(190,530),Vector2(262,530)],4.0)
	stroke(COBBLES,[Vector2(338,530),Vector2(437,530)],4.0)
	stroke(COBBLES,[Vector2(196,486),Vector2(437,486)],4.0)
	stroke(COBBLES,[Vector2(236,486),Vector2(236,604)],4.0)
	stroke(COBBLES,[Vector2(420,486),Vector2(420,604)],4.0)
	# Malt yard floor.
	rect(EARTH,Rect2(373,567,42,31))
	# Farmyards.
	for y_ in farmyards():
		rect(EARTH,y_)

# A road whose side runs along a tile edge would end there in one picture
# and not the other: widen it by the one pixel across, so every road meets
# itself at the edge (tests/west.gd checks this).
func meet_at_edges():
	var road := func(k: int) -> bool: return k==EARTH or k==COBBLES
	for seam in range(128,W,128):
		for i in W:
			for pair in [[(seam-1)*W+i,seam*W+i],[i*W+seam-1,i*W+seam]]:
				var a: int = pair[0]
				var b: int = pair[1]
				if road.call(kinds[a]) and not road.call(kinds[b]) and kinds[b]!=WATER and kinds[b]!=CLIFF:
					kinds[b] = kinds[a]
				elif road.call(kinds[b]) and not road.call(kinds[a]) and kinds[a]!=WATER and kinds[a]!=CLIFF:
					kinds[a] = kinds[b]

func farmyards() -> Array:
	return [Rect2(306,868,72,52),Rect2(498,990,44,30),Rect2(222,1040,40,40),Rect2(470,708,54,40),Rect2(572,708,54,40),
		Rect2(578,476,52,12),Rect2(360,300,44,36),Rect2(530,180,44,36),Rect2(220,300,40,36)]

func raise_heights():
	# Worked out on a 2 m grid and spread smoothly over the pixels.
	var step := 2.0
	var n := int(SIZE/step)+1
	var grid := PackedFloat32Array()
	grid.resize(n*n)
	for j in n:
		for i in n:
			grid[j*n+i] = height_at(i*step,j*step)
	for row in W:
		var y := centre(0,row).y
		var fj := y/step
		var j0 := mini(int(fj),n-2)
		var ty := fj-j0
		for col in W:
			var fi := (col+.5)*PX/step
			var i0 := mini(int(fi),n-2)
			var tx := fi-i0
			var a := lerpf(grid[j0*n+i0],grid[j0*n+i0+1],tx)
			var b := lerpf(grid[(j0+1)*n+i0],grid[(j0+1)*n+i0+1],tx)
			heights[row*W+col] = lerpf(a,b,ty)

# Ground height a prop stands on: the four pixels around the point, with the
# same dips and rises the game gives water and cliff.
func ground_y(p: Vector2) -> float:
	var col := clampi(roundi(p.x/PX),1,W-1)
	var row := clampi(W-roundi(p.y/PX),1,W-1)
	var total := 0.0
	for r in [row-1,row]:
		for c in [col-1,col]:
			var i: int = r*W+c
			var h := snappedf(heights[i]/Ground.HIGHEST*255.0,1.0)/255.0*Ground.HIGHEST
			if kinds[i]==WATER: h -= Ground.WATER_DIP
			elif kinds[i]==CLIFF: h += Ground.CLIFF_RISE
			total += h
	return total*.25

# A bridge, pier or stones sits level with the higher of its two ends, so
# its top is just above the bank.
func deck_y(at: Vector2,rot: float,length: float) -> float:
	var along := Vector2(sin(rot),-cos(rot))*length*.5
	return snappedf(maxf(ground_y(at+along),ground_y(at-along))-.2,.01)

# ------------------------------------------------------------ placing things

func cell(p: Vector2) -> int:
	var x := clampi(int(p.x),0,1215)
	var y := clampi(int(p.y),0,1215)
	return y*1216+x

# Points over a turned rectangle, every metre or so.
func cover(c: Vector2,hw: float,hd: float,rot: float,margin: float) -> Array:
	var u := Vector2(cos(rot),sin(rot))
	var v := Vector2(sin(rot),-cos(rot))
	var out := []
	var nx := maxi(1,ceili((hw+margin)*2.0/.9))
	var ny := maxi(1,ceili((hd+margin)*2.0/.9))
	for i in nx+1:
		for j in ny+1:
			out.append(c+u*lerpf(-hw-margin,hw+margin,float(i)/nx)+v*lerpf(-hd-margin,hd+margin,float(j)/ny))
	return out

func free_at(c: Vector2,hw: float,hd: float,rot: float,margin:=1.0,ground:=[GRASS]) -> bool:
	for p in cover(c,hw,hd,rot,margin):
		if occupied[cell(p)]!=0 or not kind_at(p) in ground:
			return false
	return true

func occupy(c: Vector2,hw: float,hd: float,rot: float,margin:=.5):
	for p in cover(c,hw,hd,rot,margin):
		occupied[cell(p)] = 1

func reserve(area: Rect2):
	for y in range(int(area.position.y),int(ceil(area.end.y))):
		for x in range(int(area.position.x),int(ceil(area.end.x))):
			occupied[cell(Vector2(x,y))] = 1

func add(scene: String,at: Vector2,rot:=0.0,props:={},name:="",lift=null) -> Dictionary:
	var o := {"scene":scene,"at":at,"rot":rot,"props":props,"name":name,"y":lift}
	objects.append(o)
	return o

# A building facing `facing` (a direction in the world), checked and claimed.
func building(scene: String,at: Vector2,facing: Vector2,size:=Vector2.ZERO,height:=0.0,margin:=1.0,check:=true,ground:=[GRASS]) -> bool:
	var base: Dictionary = PRESETS[scene]
	var w: float = size.x if size.x>0 else base.width
	var d: float = size.y if size.y>0 else base.depth
	var rot := atan2(facing.x,-facing.y)
	if check and not free_at(at,w*.5,d*.5,rot,margin,ground):
		return false
	occupy(at,w*.5,d*.5,rot,.6)
	var props := {"shade":rng.randi_range(0,7)}
	if size.x>0: props.width = snappedf(w,.1)
	if size.y>0: props.depth = snappedf(d,.1)
	if height>0: props.height = snappedf(height,.1)
	add(scene,at,rot,props)
	return true

# Houses along one side of a street from a to b. side 1 is to the left
# walking from a to b. half is half the street's width.
func street(a: Vector2,b: Vector2,side: int,half: float,choice: Array,setback:=1.2,gap:=Vector2(.6,2.4),jitter:=0.0):
	var dir := (b-a).normalized()
	var normal := Vector2(-dir.y,dir.x)*side
	var length := a.distance_to(b)
	var s := rng.randf_range(0.0,2.0)
	while s<length:
		var scene: String = choice[rng.randi()%choice.size()]
		var base: Dictionary = PRESETS[scene]
		var w: float = base.width*rng.randf_range(.85,1.15)
		var d: float = base.depth*rng.randf_range(.9,1.15)
		if s+w>length:
			break
		var at := a+dir*(s+w*.5)+normal*(half+setback+d*.5)
		var facing := (-normal).rotated(rng.randf_range(-jitter,jitter))
		var h: float = base.height*rng.randf_range(.88,1.15)
		if building(scene,at,facing,Vector2(w,d),h,.7):
			s += w+rng.randf_range(gap.x,gap.y)
		else:
			s += 1.5

# A run of wall, hedge or fence along points, cut at tile edges and into
# pieces no longer than `most`, leaving the given gaps (centre, width) open.
func run(scene: String,points: Array,most:=8.0,height:=0.0,gaps:=[],depth:=0.0):
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var length_ := a.distance_to(b)
		var cuts := [0.0,1.0]
		var opens := []
		for k in range(0,N+1):
			var edge := k*TILE
			for axis in 2:
				var av: float = a[axis]
				var bv: float = b[axis]
				if (av-edge)*(bv-edge)<0:
					cuts.append((edge-av)/(bv-av))
		for g in gaps:
			var t := Geometry2D.get_closest_point_to_segment(g[0],a,b)
			if t.distance_to(g[0])<.5:
				var mid := a.distance_to(t)/length_
				var half: float = g[1]*.5/length_
				opens.append(Vector2(mid-half,mid+half))
				cuts.append(clampf(mid-half,0,1))
				cuts.append(clampf(mid+half,0,1))
		cuts.sort()
		for k in cuts.size()-1:
			var t0: float = cuts[k]
			var t1: float = cuts[k+1]
			var mid := (t0+t1)*.5
			if t1-t0<1e-4 or opens.any(func(o): return mid>o.x and mid<o.y):
				continue
			var p0 := a.lerp(b,t0)
			var p1 := a.lerp(b,t1)
			var length := p0.distance_to(p1)
			if length<.6:
				continue
			var pieces := ceili(length/most)
			for n in pieces:
				var q0 := p0.lerp(p1,float(n)/pieces)
				var q1 := p0.lerp(p1,float(n+1)/pieces)
				var props := {"width":snappedf(q0.distance_to(q1),.01),"shade":rng.randi_range(0,7)}
				if height>0: props.height = height
				if depth>0: props.depth = depth
				var at := (q0+q1)*.5
				var rot := atan2(q1.y-q0.y,q1.x-q0.x)
				var base: Dictionary = PRESETS[scene]
				occupy(at,props.width*.5,(depth if depth>0 else base.depth)*.5,rot,.6)
				add(scene,at,rot,props)

func box_run(scene: String,area: Rect2,gaps:=[],height:=0.0,depth:=0.0):
	var a := area.position
	var b := Vector2(area.end.x,area.position.y)
	var c := area.end
	var d := Vector2(area.position.x,area.end.y)
	run(scene,[a,b,c,d,a],8.0,height,gaps,depth)

func grove(at: Vector2,kind: String,radius: float,count: int,spacing: float,walk:=false):
	var props := {"kind":kind,"radius":radius,"count":count,"spacing":spacing,"seed":rng.randi_range(1,9999)}
	if walk:
		props.walk_through = true
	add("grove",at,0.0,props)

func rock(at: Vector2,big:=false):
	var names := ["boulder","shale_round","shale_flat"] if big else ["shale_round","shale_flat"]
	var which: String = names[rng.randi()%names.size()]
	var s := rng.randf_range(.7,1.25)
	add("res://props/rocks/%s.tscn" % which,at,rng.randf()*TAU,{"scale":s})
	occupy(at,1.2*s,1.2*s,0.0,.3)

# ------------------------------------------------------------ Tallowquay

func place_town():
	# Places kept clear: the square, the drill yard, the market, the yards.
	reserve(Rect2(FONT-Vector2(14,14),Vector2(28,28)))
	reserve(Rect2(244,560,38,30))
	reserve(Rect2(260,496,80,62))
	reserve(Rect2(222,646,66,76))
	reserve(Rect2(371,565,46,35))
	reserve(Rect2(244,586,40,10))
	for r in resident_list():
		reserve(Rect2(r[1]-Vector2(2.5,2.5),Vector2(5,5)))
	# The inn on the square (the Copper Kettle) and Vey's shop.
	building("house_large",Vector2(281,624.5),Vector2(0,-1),Vector2(14,10),7.5,0.0,false)
	building("house_medium",Vector2(226,597.5),Vector2(0,1),Vector2(9,6),5.5,0.0,false)
	# Bellward's temple yard: a wall with a gate facing North Street, a hall and the bell tower.
	box_run("wall",Rect2(222,646,66,76),[[Vector2(288,683),8.0]],2.6,.9)
	add("hall",Vector2(250,684),PI*.5,{"width":26.0,"depth":12.0,"height":10.0,"shade":3})
	add("tower",Vector2(276,710),0.0,{"width":6.0,"depth":6.0,"height":18.0,"shade":1})
	# Kilnside's malt yard (rats) with its sunk malt house and kiln.
	run("wall",[Vector2(372,598),Vector2(372,566),Vector2(416,566),Vector2(416,598)],8.0,1.5,[],.8)
	add("hall",Vector2(388,574),PI,{"width":20.0,"depth":9.0,"height":6.5,"shade":5})
	add("tower",Vector2(409,574),0.0,{"width":4.0,"depth":4.0,"height":6.5,"shade":4})
	# The town wall along the east with the East Gate.
	run("wall",[Vector2(446,482),Vector2(446,595)],8.0,3.6,[],1.6)
	run("wall",[Vector2(446,621),Vector2(446,746)],8.0,3.6,[],1.6)
	run("wall",[Vector2(446,746),Vector2(412,750)],8.0,3.0,[],1.4)
	run("wall",[Vector2(446,482),Vector2(414,478)],8.0,3.0,[],1.4)
	for p in [Vector2(446,597),Vector2(446,619)]:
		add("tower",p,0.0,{"width":5.5,"depth":5.5,"height":9.0,"shade":2})
		occupy(p,3,3,0)
	for p in [Vector2(446,480),Vector2(446,748)]:
		add("tower",p,0.0,{"width":5.0,"depth":5.0,"height":8.0,"shade":6})
		occupy(p,3,3,0)
	# The harbour: pier and jetty (bridges over the sea), net sheds on the quay.
	add("pier",Vector2(157,608),PI*.5,{"length":50.0},"",deck_y(Vector2(157,608),PI*.5,50.0))
	add("pier",Vector2(161,560),PI*.5,{"length":22.0,"width":3.0},"",deck_y(Vector2(161,560),PI*.5,22.0))
	var y := 532.0
	while y<688.0:
		var w := rng.randf_range(11.0,15.0)
		if y+w>600.0 and y<616.0:
			y = 616.0
			continue
		building("shed",Vector2(191.5+2.7,y+w*.5),Vector2(-1,0),Vector2(w,5.4),rng.randf_range(3.2,4.2),.4)
		y += w+rng.randf_range(1.5,3.5)
	# Market stalls in rows.
	for row_y in [508.0,520.0,534.0,546.0]:
		for x in [268.0,273.0,278.0,283.0,288.0,312.0,317.0,322.0,327.0,332.0]:
			if rng.randf()<.82:
				add("stall",Vector2(x,row_y),0.0 if row_y<528 else PI,{"shade":rng.randi_range(0,7)})
	# Nib's barley stall by the square, Ula's dye vats on the beach.
	add("stall",Vector2(321,600.5),PI,{"shade":2})
	occupy(Vector2(321,600.5),2,2,0)
	for x in [164.0,168.0,172.0]:
		add("stall",Vector2(x,505.0),0.0,{"width":2.4,"depth":2.0,"height":1.6,"shade":6})
	# The drill yard's rail.
	run("fence",[Vector2(246,588),Vector2(246,562),Vector2(280,562)],6.0)
	# Houses along every street. The Netting's are small and set crooked.
	var small := ["house_small","house_small","house_medium"]
	var mid := ["house_small","house_medium","house_medium","house_large"]
	var big := ["house_medium","house_large","house_large"]
	var kiln := ["house_medium","shed","house_large","shed"]
	street(Vector2(190,608),Vector2(289,608),1,3.5,small,1.0,Vector2(.4,1.6),.12)
	street(Vector2(190,608),Vector2(289,608),-1,3.5,small,1.0,Vector2(.4,1.6),.12)
	street(Vector2(238,611),Vector2(188,690),1,2.0,small,.8,Vector2(.4,1.4),.14)
	street(Vector2(238,611),Vector2(188,690),-1,2.0,small,.8,Vector2(.4,1.4),.14)
	street(Vector2(240,605),Vector2(188,532),1,2.0,small,.8,Vector2(.4,1.4),.14)
	street(Vector2(240,605),Vector2(188,532),-1,2.0,small,.8,Vector2(.4,1.4),.14)
	street(Vector2(311,608),Vector2(440,608),1,3.5,big,1.2)
	street(Vector2(311,608),Vector2(440,608),-1,3.5,kiln,1.2)
	street(Vector2(300,619),Vector2(300,752),1,3.0,mid,1.2)
	street(Vector2(300,619),Vector2(300,752),-1,3.0,mid,1.2)
	street(Vector2(300,597),Vector2(300,474),1,3.0,mid,1.2)
	street(Vector2(300,597),Vector2(300,474),-1,3.0,mid,1.2)
	for yy in [664.0,706.0,744.0]:
		street(Vector2(303,yy),Vector2(437,yy),1,2.0,big,1.0,Vector2(.3,1.0))
		street(Vector2(303,yy),Vector2(437,yy),-1,2.0,big,1.0,Vector2(.3,1.0))
	for xx in [350.0,396.0]:
		street(Vector2(xx,611),Vector2(xx,744),1,2.0,mid,1.0)
		street(Vector2(xx,611),Vector2(xx,744),-1,2.0,mid,1.0)
	for lane in [[Vector2(190,530),Vector2(262,530)],[Vector2(338,530),Vector2(437,530)],[Vector2(196,486),Vector2(437,486)],
			[Vector2(236,486),Vector2(236,604)],[Vector2(420,486),Vector2(420,604)]]:
		street(lane[0],lane[1],1,2.0,mid if lane[0].x>300 else small,1.0)
		street(lane[0],lane[1],-1,2.0,mid if lane[0].x>300 else small,1.0)
	# Around the market and on the square's edge.
	street(Vector2(262,500),Vector2(262,556),1,0.0,mid,1.5)
	street(Vector2(338,556),Vector2(338,500),1,0.0,mid,1.5)
	# Back lots: sheds and small houses wherever a gap is left inside the town.
	for i in 900:
		var p := Vector2(rng.randf_range(180,440),rng.randf_range(478,750))
		if p.distance_to(FONT)<18.0:
			continue
		var scene := "shed" if rng.randf()<.5 else "house_small"
		var facing := Vector2.from_angle(rng.randi_range(0,3)*PI*.5)
		building(scene,p,facing,Vector2.ZERO,0.0,1.6)

# ------------------------------------------------------------ farms

func farmstead(c: Vector2,facing: Vector2):
	building("house_large",c,facing,Vector2(11,8),6.5,.5,false)
	var side := Vector2(-facing.y,facing.x)
	building("hall",c+side*16.0+facing*-2.0,facing,Vector2(16,9),7.0,.5,true,[GRASS,EARTH])
	building("shed",c-side*13.0+facing*-3.0,facing,Vector2(9,5),3.4,.5,true,[GRASS,EARTH])

func place_farms():
	# Ryebarrow: hedgerows with gaps where the tracks meet them.
	for f in ryebarrow_fields():
		var area: Rect2 = f[0]
		var gaps := [[Vector2(area.get_center().x,area.position.y),5.0],[Vector2(area.get_center().x,area.end.y),5.0],
			[Vector2(area.position.x,area.get_center().y),5.0],[Vector2(area.end.x,area.get_center().y),5.0]]
		box_run("hedge",area.grow(1.5),gaps)
		if f[2]=="crops":
			var y := area.position.y+6.0
			while y<area.end.y-5.0:
				var x := area.position.x+8.0
				while x<area.end.x-7.0:
					if rng.randf()<.7:
						add("crops",Vector2(x,y),0.0,{"shade":rng.randi_range(0,7)})
					x += 14.0
				y += 10.0
	# The granary farm (rats in the yard), two more farmsteads and a few lone trees.
	add("hall",Vector2(330,906),PI,{"width":14.0,"depth":9.0,"height":8.0,"shade":4})
	occupy(Vector2(330,906),8,6,0)
	farmstead(Vector2(358,898),Vector2(0,-1))
	farmstead(Vector2(520,1010),Vector2(0,-1))
	farmstead(Vector2(242,1066),Vector2(0,-1))
	# Lowfold: fenced paddocks either side of the lanes.
	for p in [Rect2(460,620,72,74),Rect2(548,620,82,74),Rect2(458,494,96,104),Rect2(568,494,62,104)]:
		var gaps := [[Vector2(p.position.x,p.get_center().y),4.0],[Vector2(p.end.x,p.get_center().y),4.0],[Vector2(p.get_center().x,p.position.y),4.0]]
		box_run("fence",p,gaps)
		for k in 3:
			var at := Vector2(rng.randf_range(p.position.x+8,p.end.x-8),rng.randf_range(p.position.y+8,p.end.y-8))
			if free_at(at,3,3,0):
				grove(at,"broadleaf",2.0,rng.randi_range(1,2),3.0)
				occupy(at,3,3,0)
	farmstead(Vector2(497,728),Vector2(0,-1))
	farmstead(Vector2(598,728),Vector2(0,-1))
	# Sorrelmead: dry-stone walls, the mill tower and the orchard.
	for f in sorrelmead_fields():
		var area: Rect2 = f[0]
		var gaps := [[Vector2(area.get_center().x,area.end.y),5.0],[Vector2(area.position.x,area.get_center().y),5.0],
			[Vector2(area.end.x,area.get_center().y),5.0],[Vector2(area.get_center().x,area.position.y),5.0]]
		box_run("wall",area.grow(1.5),gaps,1.3,.7)
		if f[2]=="orchard":
			var y := area.position.y+8.0
			while y<area.end.y-6.0:
				var x := area.position.x+8.0
				while x<area.end.x-6.0:
					grove(Vector2(x,y)+Vector2(rng.randf_range(-1,1),rng.randf_range(-1,1)),"broadleaf",1.5,2,2.6)
					x += 13.0
				y += 12.0
		elif f[2]=="crops":
			var y := area.position.y+6.0
			while y<area.end.y-5.0:
				var x := area.position.x+8.0
				while x<area.end.x-7.0:
					if rng.randf()<.6:
						add("crops",Vector2(x,y),PI*.5,{"shade":rng.randi_range(0,7)})
					x += 12.0
				y += 14.0
	add("tower",Vector2(470,306),0.0,{"width":6.0,"depth":6.0,"height":15.0,"shade":5})
	occupy(Vector2(470,306),4,4,0)
	farmstead(Vector2(382,322),Vector2(0,1))
	farmstead(Vector2(552,202),Vector2(0,1))
	farmstead(Vector2(240,322),Vector2(0,1))

# ------------------------------------------------------------ the east field

func place_field():
	# The dyke between the Highsward and the Reedsward, with gaps.
	var dyke := []
	var x := 646.0
	while x<=900.0:
		dyke.append(Vector2(x,598.0+1.5*sin(x/20.0)))
		x += 16.0
	var gaps := []
	for gx in [700.0,780.0,860.0]:
		gaps.append([Vector2(gx,598.0+1.5*sin(gx/20.0)),5.0])
	run("hedge",dyke,8.0,1.8,gaps,1.6)
	# The Highsward: dry, high, open; a few boulders and two copses. A
	# stretch across a tile edge is kept bare for the workshop's edge test.
	reserve(Rect2(736,656,50,76))
	for i in 60:
		var p := Vector2(rng.randf_range(650,880),rng.randf_range(625,1090))
		if p.distance_to(RING)<20.0 or not free_at(p,2,2,0):
			continue
		rock(p,true)
	for c in [Vector2(700,760),Vector2(850,1050),Vector2(668,980)]:
		grove(c,"pine",8.0,9,3.2)
		occupy(c,9,9,0)
	# The Reedsward: reeds round the ponds, willows, a few stones.
	for p in [[Vector2(705,455),10.0],[Vector2(785,250),13.0],[Vector2(862,385),9.0],[Vector2(725,195),8.0],[Vector2(820,520),7.0]]:
		var steps := 7
		for k in steps:
			var a := TAU*k/steps+rng.randf()*.4
			var at: Vector2 = p[0]+Vector2.from_angle(a)*(p[1]+4.5)
			if kind_at(at)!=WATER:
				add("reeds",at,a+PI*.5,{"shade":rng.randi_range(0,7)})
	for i in 14:
		var p := Vector2(rng.randf_range(650,890),rng.randf_range(130,580))
		if free_at(p,3,3,0) and p.distance_to(HOLLOW)>24.0:
			grove(p,"broadleaf",2.5,rng.randi_range(1,3),3.0)
			occupy(p,4,4,0)
	for i in 30:
		var p := Vector2(rng.randf_range(650,890),rng.randf_range(130,580))
		if free_at(p,2,2,0) and p.distance_to(HOLLOW)>24.0:
			rock(p)

# ------------------------------------------------------------ the Wend

func place_river():
	# Tollboard Bridge on the East Road.
	var bx := river_x(BRIDGE_Y)
	var span := snappedf(river_half(BRIDGE_Y)*2.0+10.0,.5)
	add("bridge",Vector2(bx,BRIDGE_Y),PI*.5,{"length":span},"",deck_y(Vector2(bx,BRIDGE_Y),PI*.5,span))
	# Heron Steps: stepping stones behind a thorn bank, marked by twin white stones.
	var sx := river_x(STEPS_Y)
	var sh := river_half(STEPS_Y)
	var reach := snappedf(sh*2.0+4.0,.5)
	add("stepping_stones",Vector2(sx,STEPS_Y),PI*.5,{"length":reach},"",deck_y(Vector2(sx,STEPS_Y),PI*.5,reach))
	var bank := []
	var y := STEPS_Y-56.0
	while y<=STEPS_Y+56.0:
		bank.append(Vector2(river_x(y)-river_half(y)-7.0,y))
		y += 8.0
	run("hedge",bank,8.0,2.2,[[Vector2(river_x(STEPS_Y)-river_half(STEPS_Y)-7.0,STEPS_Y),3.4]],1.6)
	var gx := sx-sh-9.5
	for dy in [-2.6,2.6]:
		add("standing_stone",Vector2(gx,STEPS_Y+dy),0.0,{"height":1.6,"shade":0})
	# Shingle Ford: a few flat stones in the shallows.
	for i in 5:
		rock(Vector2(river_x(FORD_Y-14.0)+rng.randf_range(-6,6),FORD_Y-14.0+rng.randf_range(-6,4)))

# ------------------------------------------------------------ Gloamholt

func place_forest():
	reserve(Rect2(CLEARING-Vector2(24,22),Vector2(48,44)))
	# Iri's drying frames.
	for k in 4:
		add("fence",CLEARING+Vector2(-12+k*7.0,12),0.0,{"width":5.0,"height":2.0,"shade":k})
	add("shed",CLEARING+Vector2(14,-10),PI*.5,{"width":7.0,"depth":4.0,"height":3.0,"shade":3})
	# Trees: thin by the river, thicker to the east. Paths, the clearing and
	# the dens are left open.
	var y := 112.0
	while y<1110.0:
		var x := 0.0
		while x<1110.0:
			var p := Vector2(x,y)+Vector2(rng.randf_range(-5,5),rng.randf_range(-5,5))
			var rx := river_x(p.y)+river_half(p.y)
			x += 17.0
			if p.x<rx+14.0:
				continue
			if p.x>east_edge(p.y)-4.0:
				continue
			var deep := smooth(rx+20.0,rx+130.0,p.x)
			var r := lerpf(4.0,8.5,deep)
			if not free_at(p,r*.7,r*.7,0,.5,[GRASS]):
				continue
			if forest_open(p,r+3.0):
				continue
			grove(p,"mixed" if deep<.6 else "pine",r,int(lerpf(4,22,deep)),lerpf(3.4,2.3,deep))
			occupy(p,r,r,0,.2)
		y += 15.0
	# Thick forest on the cliff bands at the edge: drawn only, nobody enters.
	edge_forest()

# Paths and dens in the forest stay clear of trees.
func forest_open(p: Vector2,r: float) -> bool:
	for k in 12:
		var q := p+Vector2.from_angle(TAU*k/12.0)*r
		if kind_at(q)!=GRASS:
			return true
	if kind_at(p)!=GRASS:
		return true
	for d in den_list():
		if p.distance_to(d[1])<r+10.0:
			return true
	return false

func edge_forest():
	var y := 8.0
	while y<SIZE:
		var x := 8.0
		while x<SIZE:
			var p := Vector2(x,y)+Vector2(rng.randf_range(-4,4),rng.randf_range(-4,4))
			x += 22.0
			if kind_at(p)!=CLIFF:
				continue
			var inner := p.y>north_edge(p.x)+12.0 or p.y<south_edge(p.x)-12.0 or p.x>east_edge(p.y)+12.0
			if not inner or p.x<coast_x(p.y)+30.0:
				continue
			grove(p,"pine",10.0,30,2.2,true)
		y += 22.0

# ------------------------------------------------------------ unnamed places

func place_secrets():
	# A ruin with an arch in a copse at the north edge of Ryebarrow.
	add("res://props/ruins/arch.tscn",RUIN,.3)
	occupy(RUIN,4,2,.3)
	run("wall",[RUIN+Vector2(-9,6),RUIN+Vector2(-9,-6),RUIN+Vector2(-2,-6)],8.0,1.4,[],.9)
	run("wall",[RUIN+Vector2(4,-6),RUIN+Vector2(10,-6),RUIN+Vector2(10,2)],8.0,.9,[],.9)
	for k in 6:
		var at := RUIN+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(16,24)
		if free_at(at,4,4,0):
			grove(at,"mixed",4.0,5,2.6)
			occupy(at,5,5,0)
	# A ring of standing stones on a knoll in the Highsward, one fallen.
	for k in 9:
		var a := TAU*k/9.0
		add("standing_stone",RING+Vector2.from_angle(a)*8.5,a,{"height":snappedf(rng.randf_range(1.8,2.9),.1),"shade":rng.randi_range(0,7)})
	add("standing_stone",RING+Vector2(1,-1),.7,{"width":2.6,"depth":1.0,"height":.6,"shade":3})
	occupy(RING,11,11,0)
	# The hollow in the Reedsward: a ring of rocks and one pine.
	for k in 7:
		rock(HOLLOW+Vector2.from_angle(TAU*k/7.0+.3)*13.0)
	add("res://props/trees/pine.tscn",HOLLOW,0.0,{"height":7.5,"seed":38})
	occupy(HOLLOW,2,2,0)
	# The hidden cove: rocks on the sand.
	for k in 4:
		var at := COVE+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(6,14)
		if kind_at(at)==SAND:
			rock(at)
	# A stub of tower on the rock beyond the pier.
	add("tower",ISLET,.4,{"width":3.0,"depth":3.0,"height":4.5,"shade":7})

# ------------------------------------------------------------ markers

func den_list() -> Array:
	# [name, place, creature, count]. Rats by the malt house and the granary;
	# bristlebacks thicker the further east, most beyond the river.
	return [["MaltYardRats",Vector2(394,588),"rat",4],["GranaryRats",Vector2(318,882),"rat",2],
		["FarmEdge",Vector2(636,452),"bristleback",1],
		["ReedPond",Vector2(712,420),"bristleback",1],["ReedSouth",Vector2(800,330),"bristleback",1],["ReedEast",Vector2(856,470),"bristleback",1],
		["HighSouth",Vector2(724,812),"bristleback",1],["HighRing",Vector2(836,900),"bristleback",1],["HighNorth",Vector2(860,1030),"bristleback",1],
		["HoltNests",Vector2(1000,836),"bristleback",2],["HoltEast",Vector2(1064,704),"bristleback",1],["HoltSouth",Vector2(1046,430),"bristleback",1]]

func resident_list() -> Array:
	# [resident id, place]
	return [["care",Vector2(298.4,609.6)],["master",Vector2(268,591)],
		["guard",Vector2(256,580)],["captain",Vector2(261.5,580)],["spring",Vector2(270.5,580)],["hospice",Vector2(276,580)],
		["host",Vector2(283,616.6)],["factor",Vector2(317.5,602.6)],["loom",Vector2(226,602.2)],
		["reed",Vector2(168,509.5)],["quay",Vector2(192,621)],["ash",CLEARING+Vector2(-3,3)],["warden",Vector2(690,603)]]

func zone(p: Vector2) -> String:
	var rx := river_x(p.y)
	var hw := river_half(p.y)
	if p.distance_to(FONT)<30.0:
		return "square"
	if absf(p.x-rx)<hw+26.0:
		return "wend"
	if p.x>rx:
		return "gloamholt"
	if p.x>=640.0:
		return "highsward" if p.y>=602.0 else "reedsward"
	if p.x<coast_x(p.y)+34.0 and (p.y>752.0 or p.y<476.0):
		return "north_shore" if p.y>752.0 else "south_shore"
	if p.y>=752.0:
		return "ryebarrow"
	if p.y<476.0:
		return "sorrelmead"
	if p.x>=448.0:
		return "lowfold"
	if p.y>=608.0:
		return "netting" if p.x<244.0 else "bellward"
	if p.x<238.0:
		return "netting"
	return "threadmarket" if p.x<340.0 else "kilnside"

# The open pixel nearest a spot (walkable ground, nothing standing on it).
func open_near(p: Vector2,most:=30.0) -> Variant:
	var r := 0.0
	while r<=most:
		var steps := maxi(1,int(r*6.0))
		for k in steps:
			var q := p+Vector2.from_angle(TAU*k/steps)*r
			var kd := kind_at(q)
			if kd!=WATER and kd!=CLIFF and occupied[cell(q)]==0 and occupied[cell(q+Vector2(1,0))]==0 and occupied[cell(q-Vector2(1,0))]==0 and occupied[cell(q+Vector2(0,1))]==0 and occupied[cell(q-Vector2(0,1))]==0:
				return q
		r += 1.0
	return null

func place_markers():
	markers.append({"kind":"font","at":FONT,"name":"Font","props":{}})
	markers.append({"kind":"arrival","at":ARRIVAL,"name":"Arrival","props":{}})
	for r in resident_list():
		markers.append({"kind":"resident","at":r[1],"name":PEOPLE[r[0]],"props":{"resident":r[0]}})
	for d in den_list():
		var props := {}
		if d[2]!="rat": props.creature = d[2]
		if d[3]!=1: props.count = d[3]
		markers.append({"kind":"den","at":d[1],"name":d[0],"props":props})
	# One region marker per tile with open ground, four in each town tile.
	for ty in N:
		for tx in N:
			var spots := [Vector2(32,32)]
			if tx>=2 and tx<=6 and ty>=7 and ty<=11:
				spots = [Vector2(16,16),Vector2(48,16),Vector2(16,48),Vector2(48,48)]
			var k := 0
			for s in spots:
				var at = open_near(Vector2(tx,ty)*TILE+s,14.0)
				if at==null:
					continue
				k += 1
				var id := zone(at)
				markers.append({"kind":"region","at":at,"name":"Region%d" % k if spots.size()>1 else "Region","props":{"region":id}})
	markers.append({"kind":"region","at":FONT+Vector2(0,-6),"name":"Square","props":{"region":"square"}})

# ------------------------------------------------------------ writing files

static func hash63(text: String) -> int:
	var bytes := text.sha256_buffer()
	var v := 0
	for i in 8:
		v = (v<<8)|bytes[i]
	return v & 0x7FFFFFFFFFFFFFFF

static func uid_text(path: String) -> String:
	return ResourceUID.id_to_text(hash63("mmoconcept "+path))

static func node_id(text: String) -> int:
	return maxi(1,hash63(text) & 0x7FFFFFFF)

# The uid of a script or scene, or "" when it has none yet.
static func uid_of(path: String) -> String:
	if FileAccess.file_exists(path+".uid"):
		return FileAccess.get_file_as_string(path+".uid").strip_edges()
	if FileAccess.file_exists(path+".import"):
		for line in FileAccess.get_file_as_string(path+".import").split("\n"):
			if line.begins_with("uid="):
				return line.trim_prefix("uid=").replace('"',"")
	if path.get_extension()=="tscn" and FileAccess.file_exists(path):
		var first := FileAccess.get_file_as_string(path).get_slice("\n",0)
		var at := first.find('uid="')
		if at>=0:
			return first.substr(at+5,first.find('"',at+5)-at-5)
	return ""

static func ext_line(type: String,path: String,id: String) -> String:
	var uid := uid_of(path)
	if uid:
		return '[ext_resource type="%s" uid="%s" path="%s" id="%s"]' % [type,uid,path,id]
	return '[ext_resource type="%s" path="%s" id="%s"]' % [type,path,id]

static func short(text: String) -> String:
	return text.md5_text().substr(0,5)

func write_presets():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GREY))
	for name in PRESETS:
		var path: String = GREY+name+".tscn"
		if FileAccess.file_exists(path) and not force:
			continue
		var p: Dictionary = PRESETS[name]
		var script: String = SCRIPTS[p.script]
		var lines := ['[gd_scene format=3 uid="%s"]' % uid_text(path),"",
			ext_line("Script",script,"1_"+short(script)),"",
			'[node name="%s" type="Node3D" unique_id=%d]' % [name.to_pascal_case(),node_id(path)],
			'script = ExtResource("1_%s")' % short(script)]
		for key in ORDER:
			if p.has(key):
				lines.append("%s = %s" % [key,var_to_str(p[key])])
		write(path,"\n".join(lines)+"\n")

func write(path: String,text: String):
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func write_tiles():
	var by_tile := {}
	for o in objects:
		var key := Vector2i(floori(o.at.x/TILE),floori(o.at.y/TILE))
		if not by_tile.has(key): by_tile[key] = [[],[]]
		by_tile[key][0].append(o)
	for m in markers:
		var key := Vector2i(floori(m.at.x/TILE),floori(m.at.y/TILE))
		if not by_tile.has(key): by_tile[key] = [[],[]]
		by_tile[key][1].append(m)
	for ty in N:
		for tx in N:
			var key := Vector2i(tx,ty)
			var name := "%d_%d" % [tx,ty]
			if only and not name in only:
				continue
			var base := TILES+name
			var exists := FileAccess.file_exists(base+".tscn") or FileAccess.file_exists(base+"_ground.png") or FileAccess.file_exists(base+"_height.png")
			if exists and not force:
				kept += 1
				continue
			var parts: Array = by_tile.get(key,[[],[]])
			write_pictures(key,base)
			write(base+".tscn",tile_scene(key,parts[0],parts[1]))
			written += 1

func write_pictures(key: Vector2i,base: String):
	var ground := PackedByteArray()
	ground.resize(128*128*3)
	var high := PackedByteArray()
	high.resize(128*128)
	var palette := []
	for c in Ground.PALETTE:
		palette.append([c.r8,c.g8,c.b8])
	for r in 128:
		var row := (N-1-key.y)*128+r
		for c in 128:
			var col := key.x*128+c
			var i := row*W+col
			var rgb: Array = palette[kinds[i]]
			var o := (r*128+c)*3
			ground[o] = rgb[0]
			ground[o+1] = rgb[1]
			ground[o+2] = rgb[2]
			high[r*128+c] = clampi(roundi(heights[i]/Ground.HIGHEST*255.0),0,255)
	Image.create_from_data(128,128,false,Image.FORMAT_RGB8,ground).save_png(base+"_ground.png")
	Image.create_from_data(128,128,false,Image.FORMAT_L8,high).save_png(base+"_height.png")
	for which in ["_ground.png","_height.png"]:
		if not FileAccess.file_exists(base+which+".import"):
			write(base+which+".import",'[remap]\n\nimporter="keep"\n')

func tile_scene(key: Vector2i,props: Array,marks: Array) -> String:
	var name := "%d_%d" % [key.x,key.y]
	var path := TILES+name+".tscn"
	var corner := Vector2(key)*TILE
	var ext := {}       # path -> id
	var ext_lines := []
	var tile_script := "res://world/tile.gd"
	ext_lines.append(ext_line("Script",tile_script,"1_"+short(tile_script)))
	var nodes := []
	var used_names := {}
	var body := func(o: Dictionary,parent: String,scene: String,props_: Dictionary,base: Dictionary):
		if not ext.has(scene):
			ext[scene] = "%d_%s" % [ext.size()+2,short(scene)]
			ext_lines.append(ext_line("PackedScene",scene,ext[scene]))
		var label: String = o.name if o.name else scene.get_file().get_basename().to_pascal_case()
		var n := 1
		var unique := label if o.name else label+"1"
		while used_names.has(parent+"/"+unique):
			n += 1
			unique = label+str(n)
		used_names[parent+"/"+unique] = true
		var at: Vector2 = o.at
		var y: float = o.y if o.get("y")!=null else ground_y(at)
		var local := Vector3(snappedf(at.x-corner.x,.01),snappedf(y,.01),snappedf(-(at.y-corner.y),.01))
		var s: float = props_.get("scale",1.0)
		var basis := Basis(Vector3.UP,o.get("rot",0.0)).scaled(Vector3(s,s,s))
		for axis in 3:
			for k in 3:
				basis[axis][k] = snappedf(basis[axis][k],.000001)
		var t := Transform3D(basis,local)
		var lines := ['[node name="%s" type="Node3D" parent="%s" unique_id=%d instance=ExtResource("%s")]' % [unique,parent,node_id(path+"/"+parent+"/"+unique),ext[scene]]]
		lines.append("transform = "+var_to_str(t))
		for k in ORDER+["resident","creature","region"]:
			if props_.has(k) and (not base.has(k) or not is_equal_approx_any(base[k],props_[k])):
				lines.append("%s = %s" % [k,var_to_str(props_[k])])
		nodes.append("\n".join(lines))
	for o in props:
		var scene: String = o.scene
		var base := {}
		if not scene.begins_with("res://"):
			base = PRESETS[scene]
			scene = GREY+scene+".tscn"
		elif scene.ends_with("pine.tscn"):
			base = {}
		body.call(o,"Props",scene,o.props,base)
	for m in marks:
		var base := {"creature":"rat","count":1}
		body.call(m,"Markers",MARKER_SCENES[m.kind],m.props,base)
	var lines := ['[gd_scene format=3 uid="%s"]' % uid_text(path),""]
	lines.append_array(ext_lines)
	lines.append("")
	lines.append('[node name="Tile" type="Node3D" unique_id=%d]' % node_id(path))
	lines.append('script = ExtResource("1_%s")' % short(tile_script))
	lines.append("")
	lines.append('[node name="Props" type="Node3D" parent="." unique_id=%d]' % node_id(path+"/Props"))
	for n in nodes:
		if n.contains('parent="Props"'):
			lines.append("")
			lines.append(n)
	lines.append("")
	lines.append('[node name="Markers" type="Node3D" parent="." unique_id=%d]' % node_id(path+"/Markers"))
	for n in nodes:
		if n.contains('parent="Markers"'):
			lines.append("")
			lines.append(n)
	return "\n".join(lines)+"\n"

static func is_equal_approx_any(a,b) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a),float(b))
	return a==b

# ------------------------------------------------------------ uid lines

# Adds a stable uid to every scene under props/ and world/ that has none,
# and the target's uid to each ext_resource line, as the editor would on
# its first save.
func stamp_uids():
	var files := []
	for folder in ["res://props/","res://world/"]:
		collect(folder,files)
	var changed := 0
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var lines := text.split("\n")
		var dirty := false
		if not lines[0].contains("uid="):
			lines[0] = lines[0].trim_suffix("]")+' uid="%s"]' % uid_text(path)
			dirty = true
		for i in lines.size():
			var line: String = lines[i]
			if line.begins_with("[ext_resource") and not line.contains(" uid="):
				var at := line.find('path="')
				var target := line.substr(at+6,line.find('"',at+6)-at-6)
				var uid := uid_of(target)
				if not uid and target.get_extension()=="tscn":
					uid = uid_text(target)
				if uid:
					lines[i] = line.replace(' path="',' uid="%s" path="' % uid)
					dirty = true
		if dirty:
			write(path,"\n".join(lines))
			changed += 1
	print("uid lines added to %d scenes" % changed)

func collect(folder: String,out: Array):
	for dir in DirAccess.get_directories_at(folder):
		collect(folder+dir+"/",out)
	for file in DirAccess.get_files_at(folder):
		if file.get_extension()=="tscn":
			out.append(folder+file)
