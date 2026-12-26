extends Node3D

# The inside of an underground tile (0.49): floor, walls and the cut tops of
# the earth between, all drawn from the tile's own ground picture, so what
# stops a traveller and what they see cannot disagree. Cliff is solid earth.
# As in a cave (pieces/cave.gd), earth on the camera's side of a floor is cut
# away to where it hides nothing from any of the three views, and what is
# further in than a couple of metres is left black.
#
# The mesh is worked out on another thread, in patches, while the tile is
# still well out of sight. What shines (GLOWS) is worked into its colours, and
# which way it shines from, so a hundred glowing caps pick out every lump in
# the walls for the price of none. Along the foot and the head of the walls
# goes what gathers there (LITTER): spurs of clay, fallen lumps, roots, resin
# and stray comb. That is looks only, set back into the earth, and no more
# than a few draws to a patch. Client only.

const Tone = preload("res://tone.gd")
const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Cave = preload("res://world/pieces/cave.gd")
const GRAIN := preload("res://world/grain.tres")
const FLOOR := preload("res://art/hive/floor.png")
const RUBBLE := preload("res://art/hive/rubble.png")
const WALL := preload("res://art/hive/wall.png")
const TILE := 192
const PAD := 12                 # pixels of the neighbours read as well
const SIDE := TILE+PAD*2
const CELL := .8
const NODES := 241
const PATCH := 60               # cells to a mesh: 48 m
const DEEPEST := 2.6            # metres of cut earth shown behind a wall
const TALL := 3.5
const HIDES := 1.3              # metres from a wall that floor must lie to be cleared for
const COURSES := 6
# How far back into the earth a wall goes at each course, from foot to head.
const HOLLOWED := [0.0,.13,.27,.34,.31,.20,.04]
const GATHERS := 3.6            # metres from a wall that its foot is felt
# Colour, reach in metres and strength of what each prop gives the earth.
const GLOWS := {
	"glowworms":["e4d880",11.0,1.05],"glowcaps":["66d4c8",10.5,1.0],"fungus_bed":["8fe6cc",7.0,.6],"resin":["ff6a44",11.0,1.0],
	"amber":["ffb450",12.0,1.15],"eggs":["f0a850",5.0,.5],"throne":["ffbc58",26.0,1.5],"lantern":["ffc070",10.0,1.0]}
# By deck: clay, dark earth, and the light that hangs about in it, colour and
# strength. It comes from everything that glows, out of sight as well as in,
# and is enough to fight by; a torch shows more. It is cooler than what glows,
# so that what glows looks warm. The Old Cut has none.
const EARTHS := {"runs":["d2965c","5e4334","c0b6c0",.90],"gardens":["a58f70","42423a","90bccc",.90],"warrens":["c4765a","542c28","cca8a6",.88],
	"brood":["d49c5e","5e3a28","d2b6a8",.86],"cut":["80664c","382a20","a0a8b8",.10]}
# What lies along the walls of each deck: which model, how likely in every
# metre of wall, the least wall it needs above it, how high it sits (measured
# down from the head of the wall below nought), and its size, least and most.
const LITTER := {
	"runs":[["rubble",.26,0.0,0.0,.7,1.25],["spur",.13,1.3,0.0,.85,1.2],["rootfall",.17,3.0,-.02,.8,1.25]],
	"gardens":[["rubble",.20,0.0,0.0,.7,1.2],["spur",.10,1.3,0.0,.85,1.2],["sprig",.30,0.0,0.0,.7,1.5],["rootfall",.06,3.0,-.02,.7,1.1]],
	"warrens":[["rubble",.22,0.0,0.0,.7,1.2],["spur",.16,1.3,0.0,.85,1.25],["drip",.17,2.9,-.75,.9,1.5],["shards",.10,0.0,0.0,.7,1.2]],
	"brood":[["rubble",.16,0.0,0.0,.7,1.1],["spur",.10,1.3,0.0,.85,1.2],["patch",.12,3.0,-1.75,.6,1.0],["shards",.04,0.0,0.0,.7,1.0]],
	"cut":[["rubble",.30,0.0,0.0,.7,1.3],["spur",.14,1.3,0.0,.85,1.2]]}
const SPURS := [2.0,1.45,2.45,1.05]     # how tall each is

static var _looks := {}

static func deck(at: Vector2i) -> String:
	return "cut" if at.y<20 else ["runs","gardens","warrens","brood"][clampi((at.x-Ground.DEEP)/3,0,3)]

var key: Vector2i
var made: Dictionary             # how many of each piece there are
var _task := -1
var _made := []
var _lock := Mutex.new()

func _ready():
	key = get_parent().key
	name = "Ground"
	set_process(false)
	# The server never places tiles, and headless tests need no mesh.
	if DisplayServer.get_name()=="headless":
		return
	# It takes the best part of a second. Until 0.63 it went with the work that
	# only a third of the threads take, and every model and tile that had to be
	# loaded meanwhile waited behind it.
	_task = WorkerThreadPool.add_task(dig.bind(survey()),true,"hollow")
	set_process(true)

# What the digging needs to know, read here because the map is this thread's.
func survey() -> Dictionary:
	made = load("res://world/pieces/hive.gd").MADE
	var map = Map.shared()
	var own = map.ensure_chunk(key)
	var about := {}
	var unread := []
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var there := key+Vector2i(dx,dy)
			if map.tiles.has(there):
				about[Vector2i(dx,dy)] = map.tiles[there].kinds
			elif map.has_chunk(there):
				unread.append(Vector2i(dx,dy))
	Ground.prime()
	var corner := Map.origin(key)
	var ways: Array = map.ways.filter(func(way): return not (way.a.x<corner.x-PAD or way.a.x>corner.x+TILE+PAD or way.a.y<corner.y-PAD or way.a.y>corner.y+TILE+PAD)).map(func(way): return [way.a-corner,way.b-corner])
	var glows := []
	for tile in get_parent().get_parent().get_children() if get_parent().get_parent() else [get_parent()]:
		if tile.has_method("props"):
			# By the map, not where it is drawn just now (doorway.gd).
			var by := Vector3(tile.key.x-key.x,0,key.y-tile.key.y)*TILE
			for prop in tile.props():
				var glow = GLOWS.get(prop.scene_file_path.get_file().get_basename())
				if glow:
					var at: Vector3 = by+prop.position
					glows.append([Vector2(at.x,at.z),glow[1],Color(glow[0]).srgb_to_linear()*glow[2]])
	return {"about":about,"unread":unread,"folder":map.folder,"key":key,"ways":ways,"posts":own.posts,"glows":glows}

# What is earth and what is open, on the digging thread (0.63).
static func mark_out(work: Dictionary):
	for way in work.unread:
		var beside = Map.read_chunk(work.folder,work.key+way,[] as Array[String])
		if beside:
			work.about[way] = beside.kinds
	var solid := PackedByteArray()
	solid.resize(SIDE*SIDE)
	solid.fill(1)
	var kinds := PackedByteArray()
	kinds.resize(SIDE*SIDE)
	kinds.fill(Ground.CLIFF)
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			if not work.about.has(Vector2i(dx,dy)):
				continue
			var theirs: PackedByteArray = work.about[Vector2i(dx,dy)]
			# Rows run north to south here, as in the pictures.
			var x0 := maxi(PAD+dx*TILE,0)
			var x1 := mini(PAD+dx*TILE+TILE,SIDE)
			var y0 := maxi(PAD-dy*TILE,0)
			var y1 := mini(PAD-dy*TILE+TILE,SIDE)
			for y in range(y0,y1):
				for x in range(x0,x1):
					var k: int = theirs[(y-PAD+dy*TILE)*TILE+x-PAD-dx*TILE]
					kinds[y*SIDE+x] = k
					solid[y*SIDE+x] = int(k==Ground.CLIFF)
	# A concealed way shows as a crack no wider than a hand's reach.
	for way in work.ways:
		var steps := ceili(way[0].distance_to(way[1])*2)
		for i in steps+1:
			var p: Vector2 = way[0].lerp(way[1],float(i)/steps)
			var q := Vector2i(int(p.x)+PAD,TILE-1-int(p.y)+PAD)
			if Rect2i(0,0,SIDE,SIDE).has_point(q) and solid[q.y*SIDE+q.x]==1:
				solid[q.y*SIDE+q.x] = 2
	work.solid = solid
	work.kinds = kinds

func _exit_tree():
	if _task>=0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

# One finished patch a frame.
func _process(_dt: float):
	_lock.lock()
	var part = _made.pop_front() if _made else null
	_lock.unlock()
	if part is Dictionary:
		scatter(part)
	elif part:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part,[],{},Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = look(key)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(node)
	elif _task>=0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	elif _task<0:
		set_process(false)

# What lies about in one patch, each kind of it one draw.
func scatter(laid: Dictionary):
	var Piece = load("res://world/pieces/hive.gd")
	for id in laid:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = Piece.model(id[0],id[1]+1)
		many.instance_count = laid[id].size()/20
		many.buffer = laid[id]
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Piece.skin(id[0],deck(key))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# Whether all of it is there to be seen.
func dug() -> bool:
	return _task<0 and _made.is_empty()

# Everything at once, for tests and pictures.
func finish():
	if _task>=0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	while _made:
		_process(0)

static func look(at: Vector2i) -> ShaderMaterial:
	var which := deck(at)
	if not _looks.has(which):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/hive.gdshader")
		mat.set_shader_parameter("grain",GRAIN)
		mat.set_shader_parameter("trodden",FLOOR)
		mat.set_shader_parameter("rubble",RUBBLE)
		mat.set_shader_parameter("chewed",WALL)
		mat.set_shader_parameter("embers",1.0 if which=="warrens" else 0.0)
		var earth: Array = EARTHS[which]
		mat.set_shader_parameter("clay_here",Tone.ink(Color(earth[0])))
		mat.set_shader_parameter("dark_here",Tone.ink(Color(earth[1])))
		mat.set_shader_parameter("about_here",Tone.ink(Color(earth[2])*earth[3]))
		_looks[which] = mat
	return _looks[which]

# ------------------------------------------------------------ the digging

# Half on the edge, more in the earth, less in the open: a pixel's own and
# its neighbours' share.
static func soften(solid: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDE*SIDE)
	out.fill(1.0)
	for y in range(1,SIDE-1):
		for x in range(1,SIDE-1):
			var k := y*SIDE+x
			var here := solid[k]
			if here==1 and solid[k-1]==1 and solid[k+1]==1 and solid[k-SIDE]==1 and solid[k+SIDE]==1 and solid[k-SIDE-1]==1 and solid[k+SIDE+1]==1 and solid[k-SIDE+1]==1 and solid[k+SIDE-1]==1:
				continue
			var total := 0.0
			for j in 3:
				for i in 3:
					if solid[k+(j-1)*SIDE+i-1]==1:
						total += [1.0,2.0,1.0,2.0,4.0,2.0,1.0,2.0,1.0][j*3+i]
			out[k] = total/16.0
	return out

# Metres from every pixel of earth to open ground, near enough, or from every
# open one to the earth.
static func inwards(solid: PackedByteArray,open:=false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDE*SIDE)
	for k in out.size():
		out[k] = 0.0 if (solid[k]!=1)!=open else 99.0
	for y in range(1,SIDE-1):
		for x in range(1,SIDE-1):
			var k := y*SIDE+x
			if out[k]>0:
				out[k] = minf(minf(out[k],out[k-1]+1.0),minf(out[k-SIDE]+1.0,minf(out[k-SIDE-1],out[k-SIDE+1])+1.414))
	for y in range(SIDE-2,0,-1):
		for x in range(SIDE-2,0,-1):
			var k := y*SIDE+x
			if out[k]>0:
				out[k] = minf(minf(out[k],out[k+1]+1.0),minf(out[k+SIDE]+1.0,minf(out[k+SIDE+1],out[k+SIDE-1])+1.414))
	return out

# How much of something the ground is, run together at the edges. Under earth
# it is as whatever lies beside it.
static func spread(kinds: PackedByteArray,worth: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDE*SIDE)
	var each := PackedFloat32Array()
	each.resize(256)
	for kind in worth:
		each[kind] = worth[kind]
	for y in range(1,SIDE-1):
		for x in range(1,SIDE-1):
			var k := y*SIDE+x
			var here := kinds[k]
			if here==kinds[k-1] and here==kinds[k+1] and here==kinds[k-SIDE] and here==kinds[k+SIDE]:
				out[k] = each[here]
				continue
			var total := 0.0
			var of := 0
			for n in [k,k,k-1,k+1,k-SIDE,k+SIDE,k-SIDE-1,k-SIDE+1,k+SIDE-1,k+SIDE+1]:
				if kinds[n]!=Ground.CLIFF:
					total += each[kinds[n]]
					of += 1
			out[k] = total/of if of else 0.0
	return out

# A picture's value at a place in the tile: x east, z south from its
# north-west corner.
static func at(field: PackedFloat32Array,x: float,z: float) -> float:
	var u := clampf(x+PAD-.5,0,SIDE-1.001)
	var v := clampf(z+PAD-.5,0,SIDE-1.001)
	var i := int(u)
	var j := int(v)
	var k := j*SIDE+i
	u -= i
	v -= j
	return (field[k]*(1-u)+field[k+1]*u)*(1-v)+(field[k+SIDE]*(1-u)+field[k+SIDE+1]*u)*v

func dig(work: Dictionary):
	mark_out(work)
	var solid: PackedByteArray = work.solid
	var soft := soften(solid)
	var within := inwards(solid)
	var away := inwards(solid,true)
	var kinds: PackedByteArray = work.kinds
	work.mould = spread(kinds,{Ground.GRASS:1.0})
	work.wax = spread(kinds,{Ground.SAND:1.0,Ground.COBBLES:.5,Ground.WATER:-1.0})
	var spots := PackedVector2Array()
	var field := PackedFloat32Array()
	spots.resize(NODES*NODES)
	field.resize(NODES*NODES)
	for j in NODES:
		for i in NODES:
			var k := j*NODES+i
			var p := Vector2(i,j)*CELL
			# Nudged so no rows show, but not where two tiles meet.
			if i>0 and j>0 and i<NODES-1 and j<NODES-1:
				p += Vector2(Cave.hashed(i,j)-.5,Cave.hashed(i+90,j+50)-.5)*.34
			spots[k] = p
			field[k] = at(soft,p.x,p.y)-.5
	var patches := ceili((NODES-1.0)/PATCH)
	for pj in patches:
		for pi in patches:
			var laid := {}
			var part := patch(work,soft,within,away,spots,field,pi*PATCH,pj*PATCH,laid)
			if part:
				_lock.lock()
				_made.append(part)
				if laid:
					_made.append(laid)
				_lock.unlock()

# Vertices are gathered here: place, normal, colour (what glows on it, and in
# alpha how far it is from black), two pairs: what it is (0 floor, 1 wall,
# 2 cut top) with how near a wall or how many metres up one, and how much
# fungus and how much wax; and which way what glows on it is, the shorter the
# more it comes from all sides.
class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var what := PackedVector2Array()
	var kinds := PackedVector2Array()
	var ways := PackedFloat32Array()
	func add(p: Vector3,n: Vector3,c: Color,w: Vector2,k: Vector2,from: Vector3):
		points.append(p)
		normals.append(n)
		colours.append(c)
		what.append(w)
		kinds.append(k)
		ways.append(from.x)
		ways.append(from.y)
		ways.append(from.z)

func patch(work: Dictionary,soft: PackedFloat32Array,within: PackedFloat32Array,away: PackedFloat32Array,spots: PackedVector2Array,field: PackedFloat32Array,i0: int,j0: int,laid: Dictionary) -> Array:
	var posts: PackedFloat32Array = work.posts
	var area := Rect2(Vector2(i0,j0)*CELL,Vector2.ONE*PATCH*CELL).grow(3)
	var glows: Array = work.glows.filter(func(g): return area.grow(g[1]).has_point(g[0]))
	var out := Batch.new()
	var lies := {}      # node -> the ground's height
	var tops := {}      # place -> the top of the earth
	var shone := {}
	var standing := {}  # place -> the wall there, foot to head
	var lie := func(p: Vector2) -> float: return Ground.height(posts,p.x,TILE-p.y)
	# [what glows here, which way it is]
	var glow := func(p: Vector2,up: float) -> Array:
		var id := Vector3(p.x,p.y,up)
		if shone.has(id):
			return shone[id]
		var light := Color(0,0,0,1)
		var from := Vector3.ZERO
		var sum := 1e-4
		for g in glows:
			var way: Vector2 = g[0]-p
			var far := way.length()
			var d: float = far/g[1]
			if d<1:
				d = (1-d)*(1-d)*(1.0-.12*up)
				light.r += g[2].r*d
				light.g += g[2].g*d
				light.b += g[2].b*d
				d *= g[2].get_luminance()
				sum += d
				from += Vector3(way.x,1.3-up,way.y)*(d/maxf(far,1.0))
		var here := [light,from/sum]
		shone[id] = here
		return here
	var mould: PackedFloat32Array = work.mould
	var wax: PackedFloat32Array = work.wax
	var kind_at := func(p: Vector2) -> Vector2:
		return Vector2(at(mould,p.x,p.y),at(wax,p.x,p.y))
	# A wall that runs along the line of sight hides only what lies behind its
	# own bulges, and is left standing for that: cut at every one of them it
	# would be all teeth. HIDES says how much floor is worth a cut there; one
	# that stands before a floor is cut for the first step of it.
	var top := func(p: Vector2) -> float:
		if tops.has(p):
			return tops[p]
		var there := p+Vector2(key)*TILE*Vector2(1,-1)
		var most := TALL+.5*Cave.rough(there,2.7)+.12*Cave.rough(there+Vector2(31,7),.9)
		var into := Vector2(at(within,p.x+.8,p.y)-at(within,p.x-.8,p.y),at(within,p.x,p.y+.8)-at(within,p.x,p.y-.8)).normalized()
		for v in Cave.VIEWS:
			var back := Vector2(-sin(deg_to_rad(v)),-cos(deg_to_rad(v)))
			var hides := HIDES*Cave.along(into,back)
			var d := .3
			while .25+d*Cave.SIGHT<most:
				if at(away,p.x+back.x*d,p.y+back.y*d)>maxf(hides,.01):
					most = .25+d*Cave.SIGHT
					break
				d += .5
		tops[p] = most
		return most
	for j in range(j0,mini(j0+PATCH,NODES-1)):
		for i in range(i0,mini(i0+PATCH,NODES-1)):
			var k := j*NODES+i
			var centre := spots[k]
			if at(within,centre.x,centre.y)>DEEPEST+1.0:
				continue
			var ring := [k,k+1,k+NODES+1,k+NODES]
			var full := 0
			for n in ring:
				full += int(field[n]>0)
			var earth := []
			var clear := []
			var leaving := Vector2.INF
			var entering := Vector2.INF
			if full==4:
				earth = [spots[ring[0]],spots[ring[1]],spots[ring[2]],spots[ring[3]]]
			elif full==0:
				clear = [spots[ring[0]],spots[ring[1]],spots[ring[2]],spots[ring[3]]]
			else:
				for n in 4:
					var a: int = ring[n]
					var b: int = ring[(n+1)%4]
					var fa := field[a]
					var fb := field[b]
					if fa>0:
						earth.append(spots[a])
					else:
						clear.append(spots[a])
					if (fa>0)!=(fb>0):
						var low := mini(a,b)
						var high := maxi(a,b)
						var cut := spots[low].lerp(spots[high],field[low]/(field[low]-field[high]))
						earth.append(cut)
						clear.append(cut)
						if fa>0:
							leaving = cut
						else:
							entering = cut
			if clear.size()>2:
				var h := []
				for p in clear:
					h.append(Vector3(p.x,lie.call(p),p.y-TILE))
				for n in range(1,clear.size()-1):
					var a: Vector3 = h[0]
					var b: Vector3 = h[n]
					var c: Vector3 = h[n+1]
					var up := (c-a).cross(b-a)
					if up.y<0:
						up = -up
					up = up.normalized() if up.length_squared()>1e-12 else Vector3.UP
					for q in ([0,n,n+1] if (b.x-a.x)*(c.z-a.z)-(b.z-a.z)*(c.x-a.x)>0 else [0,n+1,n]):
						var p: Vector2 = clear[q]
						# Earth gathers in the angle of the wall.
						var tone: Array = glow.call(p,0.0)
						out.add(h[q],up,tone[0],Vector2(0,1.0-clampf(at(away,p.x,p.y)/GATHERS,0,1)),kind_at.call(p),tone[1])
				# A few small stones, and more of them near the walls.
				var odds := Cave.hashed(i+key.x*241,j+key.y*241+900)
				if full==0 and odds<(.05 if at(away,centre.x,centre.y)<GATHERS else .010):
					lay(laid,"pebbles",int(odds*1e5)%2,h[0],Vector2.from_angle(odds*1e4),.8+odds*8,glow.call(centre,0.0)[0])
			if earth.size()>2:
				var h := []
				var fade := []
				for p in earth:
					h.append(Vector3(p.x,lie.call(p)+top.call(p),p.y-TILE))
					fade.append(1.0-smoothstep(.35,DEEPEST,at(within,p.x,p.y)))
				if fade.max()>0:
					for n in range(1,earth.size()-1):
						var a: Vector3 = h[0]
						var b: Vector3 = h[n]
						var c: Vector3 = h[n+1]
						var up := (c-a).cross(b-a)
						if up.y<0:
							up = -up
						up = up.normalized() if up.length_squared()>1e-12 else Vector3.UP
						for q in ([0,n,n+1] if (b.x-a.x)*(c.z-a.z)-(b.z-a.z)*(c.x-a.x)>0 else [0,n+1,n]):
							var shine: Array = glow.call(earth[q],1.0)
							var tone: Color = shine[0]
							tone.a = fade[q]
							out.add(h[q],up,tone,Vector2(2,top.call(earth[q])),Vector2.ZERO,shine[1])
			if leaving.is_finite() and entering.is_finite() and leaving.distance_squared_to(entering)>1e-6:
				wall(out,standing,leaving,entering,soft,lie,top,glow,kind_at)
				litter(laid,leaving,entering,soft,lie,top,glow,kind_at)
	if out.points.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out.points
	arrays[Mesh.ARRAY_NORMAL] = out.normals
	arrays[Mesh.ARRAY_COLOR] = out.colours
	arrays[Mesh.ARRAY_TEX_UV] = out.what
	arrays[Mesh.ARRAY_TEX_UV2] = out.kinds
	arrays[Mesh.ARRAY_CUSTOM0] = out.ways
	return arrays

# Which way the earth goes from here.
static func inward(soft: PackedFloat32Array,p: Vector2) -> Vector2:
	var into := Vector2(at(soft,p.x+.9,p.y)-at(soft,p.x-.9,p.y),at(soft,p.x,p.y+.9)-at(soft,p.x,p.y-.9))
	return into.normalized() if into.length_squared()>1e-6 else Vector2.ZERO

# A stretch of wall in a few courses, hollowed at the waist and lumpy, leaning
# back into the earth and never out over the floor. It is smooth to the light:
# the small of it is drawn by its skin.
func wall(out: Batch,posts: Dictionary,a: Vector2,b: Vector2,soft: PackedFloat32Array,lie: Callable,top: Callable,glow: Callable,kind_at: Callable):
	var rows := []
	for p in [a,b]:
		# Two stretches meet at every post.
		if posts.has(p):
			rows.append(posts[p])
			continue
		var into := inward(soft,p)
		var ground: float = lie.call(p)
		var foot := ground-.3
		var head: float = ground+top.call(p)
		var there: Vector2 = p+Vector2(key)*TILE*Vector2(1,-1)
		var low: float = clampf((head-foot)/TALL,0,1)
		var line := []
		var backs := PackedFloat32Array()
		for r in COURSES+1:
			var lump := .5+.5*Cave.rough(there+Vector2(r*5.3,r*2.9),1.9)
			var deep: float = (HOLLOWED[r]*(.5+lump)+(.16*lump if r>0 and r<COURSES else 0.0))*low
			backs.append(deep)
			line.append(Vector3(p.x+into.x*deep,lerpf(foot,head,float(r)/COURSES),p.y+into.y*deep-TILE))
		var normals := []
		var step := maxf((head-foot)/COURSES,.05)
		for r in COURSES+1:
			var lean := (backs[mini(r+1,COURSES)]-backs[maxi(r-1,0)])/(step*(2 if r>0 and r<COURSES else 1))
			normals.append(Vector3(-into.x,clampf(lean,-1.2,1.2),-into.y).normalized() if into!=Vector2.ZERO else Vector3.UP)
		var tones := []
		for spot in line:
			tones.append(glow.call(p,snappedf(clampf((spot.y-ground)*.6,0,2.2),.55)))
		posts[p] = [line,normals,tones,kind_at.call(p-into*.9),ground,into]
		rows.append(posts[p])
	var face: Vector2 = -(rows[0][5]+rows[1][5])
	for r in COURSES:
		var corners := [[0,r],[1,r],[1,r+1],[0,r+1]]
		for t in [[0,1,2],[0,2,3]]:
			var p0: Vector3 = rows[corners[t[0]][0]][0][corners[t[0]][1]]
			var p1: Vector3 = rows[corners[t[1]][0]][0][corners[t[1]][1]]
			var p2: Vector3 = rows[corners[t[2]][0]][0][corners[t[2]][1]]
			var order: Array = t if (p1-p0).cross(p2-p0).dot(Vector3(face.x,.1,face.y))<0 else [t[0],t[2],t[1]]
			for q in order:
				var end: Array = rows[corners[q][0]]
				var up: int = corners[q][1]
				var place: Vector3 = end[0][up]
				var high: float = place.y-end[4]
				var tone: Array = end[2][up]
				out.add(place,end[1][up],tone[0],Vector2(1,high),end[3],tone[1])

# One more thing lying about: which, where in the tile, which way it faces
# (x east, z south), its size, and what glows on it.
static func lay(laid: Dictionary,what: String,which: int,place: Vector3,out: Vector2,size: float,light: Color):
	var id := [what,which]
	if not laid.has(id):
		laid[id] = PackedFloat32Array()
	laid[id].append_array(PackedFloat32Array([out.y*size,0,out.x*size,place.x,0,size,0,place.y,-out.x*size,0,out.y*size,place.z,1,1,1,1,light.r,light.g,light.b,0]))

# What has gathered along this stretch of wall.
func litter(laid: Dictionary,a: Vector2,b: Vector2,soft: PackedFloat32Array,lie: Callable,top: Callable,glow: Callable,kind_at: Callable):
	var p := (a+b)*.5
	var into := inward(soft,p)
	var wet: bool = kind_at.call(p-into*.9).y<0
	if into==Vector2.ZERO:
		return
	var tall: float = minf(top.call(a),top.call(b))
	var from := Vector2i((p+Vector2(key)*TILE*Vector2(1,-1))*8.0)
	var n := 0
	for kind in LITTER[deck(key)]:
		n += 1
		var odds: float = Cave.hashed(from.x+n*37,from.y+n*91)/maxf(kind[1]*a.distance_to(b),1e-4)
		if odds>=1 or tall<kind[2] or wet and kind[3]>=0 and kind[0]!="spur":
			continue
		var more: float = Cave.hashed(from.x+n*53,from.y+n*17)
		var size: float = lerpf(kind[4],kind[5],odds)
		var which: int = int(more*97)%int(made[kind[0]])
		var up := 0.0
		if kind[0]=="spur":
			while which<4 and SPURS[which]*size>tall-.1:
				which += 1
			if which>3:
				continue
		elif kind[3]<0:
			up = tall+kind[3]-more*(.9 if kind[3]<-.1 else 0.0)
		var place := p+into*(.10 if kind[0] in ["rubble","sprig","shards"] else .22)
		if kind[0] in ["sprig","shards"]:
			place = p-into*(.18+.3*more)
		if kind[0]=="rubble" and tall<1.0:
			# Before a wall cut low, not through the top of it.
			place = p-into*(.42*size+.1)
		var facing := (-into).rotated((more-.5)*(1.2 if up==0 else .3))
		lay(laid,kind[0],which,Vector3(place.x,lie.call(p)+up,place.y-TILE),facing,size,glow.call(p,snappedf(clampf(up*.6,0,2.2),.55))[0])
