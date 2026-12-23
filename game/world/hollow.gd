extends Node3D

# The inside of an underground tile (0.49): floor, walls and the cut tops of
# the earth between, all drawn from the tile's own ground picture, so what
# stops a traveller and what they see cannot disagree. Cliff is solid earth.
# As in a cave (pieces/cave.gd), earth on the camera's side of a floor is cut
# away to where it hides nothing from any of the three views, and what is
# further in than a couple of metres is left black.
#
# The mesh is worked out on another thread, in patches, while the tile is
# still well out of sight. What shines (GLOWS) is worked into its colours, so
# a hundred glowing caps light the walls for the price of none. Client only.

const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Cave = preload("res://world/pieces/cave.gd")
const GRAIN := preload("res://world/grain.tres")
const TILE := 192
const PAD := 12                 # pixels of the neighbours read as well
const SIDE := TILE+PAD*2
const CELL := .8
const NODES := 241
const PATCH := 60               # cells to a mesh: 48 m
const DEEPEST := 2.6            # metres of cut earth shown behind a wall
const TALL := 3.5
const COURSES := 3
# Colour, reach in metres and strength of what each prop gives the earth.
const GLOWS := {
	"glowworms":["d2dc84",11.0,1.05],"glowcaps":["66d4c8",10.5,1.0],"fungus_bed":["8fe6cc",7.0,.6],"resin":["ff6a44",11.0,1.0],
	"amber":["ffb450",12.0,1.15],"eggs":["f0a850",5.0,.5],"throne":["ffbc58",26.0,1.5],"lantern":["ffc070",10.0,1.0]}
# By deck: clay, dark earth, and the light that hangs about in it, colour and
# strength. It comes from everything that glows, out of sight as well as in,
# and is enough to fight by; a torch shows more. The Old Cut has none.
const EARTHS := {"runs":["b0703f","5a3420","d8b48c",.54],"gardens":["8c6644","3c2c1e","8fc8c0",.50],"warrens":["9c4c34","441c14","e09a84",.48],
	"brood":["a8683c","482218","e8b070",.52],"cut":["80664c","382a20","a0a8b8",.10]}
static var _looks := {}

static func deck(at: Vector2i) -> String:
	return "cut" if at.y<20 else ["runs","gardens","warrens","brood"][clampi((at.x-Ground.DEEP)/3,0,3)]

var key: Vector2i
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
	var map = Map.shared()
	var solid := PackedByteArray()
	solid.resize(SIDE*SIDE)
	solid.fill(1)
	var kinds := PackedByteArray()
	kinds.resize(SIDE*SIDE)
	kinds.fill(Ground.CLIFF)
	for dy in [-1,0,1]:
		for dx in [-1,0,1]:
			var there := key+Vector2i(dx,dy)
			var tile = map.ensure_chunk(there) if map.has_chunk(there) else null
			if tile==null:
				continue
			# Rows run north to south here, as in the pictures.
			var x0 := maxi(PAD+dx*TILE,0)
			var x1 := mini(PAD+dx*TILE+TILE,SIDE)
			var y0 := maxi(PAD-dy*TILE,0)
			var y1 := mini(PAD-dy*TILE+TILE,SIDE)
			for y in range(y0,y1):
				for x in range(x0,x1):
					var k: int = tile.kinds[(y-PAD+dy*TILE)*TILE+x-PAD-dx*TILE]
					kinds[y*SIDE+x] = k
					solid[y*SIDE+x] = int(k==Ground.CLIFF)
	# A concealed way shows as a crack no wider than a hand's reach.
	var corner := Map.origin(key)
	for way in map.ways:
		if way.a.x<corner.x-PAD or way.a.x>corner.x+TILE+PAD or way.a.y<corner.y-PAD or way.a.y>corner.y+TILE+PAD:
			continue
		var steps := ceili(way.a.distance_to(way.b)*2)
		for i in steps+1:
			var p: Vector2 = way.a.lerp(way.b,float(i)/steps)-corner
			var q := Vector2i(int(p.x)+PAD,TILE-1-int(p.y)+PAD)
			if Rect2i(0,0,SIDE,SIDE).has_point(q) and solid[q.y*SIDE+q.x]==1:
				solid[q.y*SIDE+q.x] = 2
	var glows := []
	for tile in get_parent().get_parent().get_children() if get_parent().get_parent() else [get_parent()]:
		if tile.has_node("Props"):
			var by: Vector3 = tile.position-get_parent().position
			for prop in tile.get_node("Props").get_children():
				var glow = GLOWS.get(prop.scene_file_path.get_file().get_basename())
				if glow:
					var at: Vector3 = by+prop.position
					glows.append([Vector2(at.x,at.z),glow[1],Color(glow[0]).srgb_to_linear()*glow[2]])
	var work := {"solid":solid,"kinds":kinds,"posts":map.ensure_chunk(key).posts,"glows":glows}
	_task = WorkerThreadPool.add_task(dig.bind(work),false,"hollow")
	set_process(true)

func _exit_tree():
	if _task>=0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

# One finished patch a frame.
func _process(_dt: float):
	_lock.lock()
	var part = _made.pop_front() if _made else null
	_lock.unlock()
	if part:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part)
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
		var earth: Array = EARTHS[which]
		mat.set_shader_parameter("clay",Color(earth[0]))
		mat.set_shader_parameter("dark",Color(earth[1]))
		mat.set_shader_parameter("about",Color(earth[2])*earth[3])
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

# Metres from every pixel to open ground, near enough.
static func inwards(solid: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDE*SIDE)
	for k in out.size():
		out[k] = 0.0 if solid[k]!=1 else 99.0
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
	var solid: PackedByteArray = work.solid
	var soft := soften(solid)
	var within := inwards(solid)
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
			var part := patch(work,soft,within,spots,field,pi*PATCH,pj*PATCH)
			if part:
				_lock.lock()
				_made.append(part)
				_lock.unlock()

# Vertices are gathered here: place, normal, colour (what glows on it, and in
# alpha how far it is from black), and two pairs: what it is (0 floor, 1 wall,
# 2 cut top) with how far up the wall, and how much fungus and how much wax.
class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var what := PackedVector2Array()
	var kinds := PackedVector2Array()
	func add(p: Vector3,n: Vector3,c: Color,w: Vector2,k: Vector2):
		points.append(p)
		normals.append(n)
		colours.append(c)
		what.append(w)
		kinds.append(k)

func patch(work: Dictionary,soft: PackedFloat32Array,within: PackedFloat32Array,spots: PackedVector2Array,field: PackedFloat32Array,i0: int,j0: int) -> Array:
	var posts: PackedFloat32Array = work.posts
	var kinds: PackedByteArray = work.kinds
	var area := Rect2(Vector2(i0,j0)*CELL,Vector2.ONE*PATCH*CELL).grow(3)
	var glows: Array = work.glows.filter(func(g): return area.grow(g[1]).has_point(g[0]))
	var out := Batch.new()
	var lies := {}      # node -> the ground's height
	var tops := {}      # place -> the top of the earth
	var shone := {}
	var lie := func(p: Vector2) -> float: return Ground.height(posts,p.x,TILE-p.y)
	var glow := func(p: Vector2,up: float) -> Color:
		var id := Vector3(p.x,p.y,up)
		if shone.has(id):
			return shone[id]
		var light := Color(0,0,0,1)
		for g in glows:
			var d: float = g[0].distance_to(p)/g[1]
			if d<1:
				d = (1-d)*(1-d)*(1.0-.12*up)
				light.r += g[2].r*d
				light.g += g[2].g*d
				light.b += g[2].b*d
		shone[id] = light
		return light
	var kind_at := func(p: Vector2) -> Vector2:
		var k := kinds[clampi(int(p.y)+PAD,0,SIDE-1)*SIDE+clampi(int(p.x)+PAD,0,SIDE-1)]
		return Vector2(float(k==Ground.GRASS),float(k==Ground.SAND)+.5*float(k==Ground.COBBLES)-float(k==Ground.WATER))
	var top := func(p: Vector2) -> float:
		if tops.has(p):
			return tops[p]
		var most := TALL+.5*Cave.rough(p+Vector2(key)*TILE,2.7)
		for v in Cave.VIEWS:
			var away := Vector2(-sin(deg_to_rad(v)),-cos(deg_to_rad(v)))
			var d := .3
			while .25+d*Cave.SIGHT<most:
				if at(soft,p.x+away.x*d,p.y+away.y*d)<.5:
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
						var tone: Color = glow.call(p,0.0)
						tone.a = 1.0
						out.add(h[q],up,tone,Vector2(0,clampf(at(soft,p.x,p.y)*2.0,0,1)),kind_at.call(p))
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
							var tone: Color = glow.call(earth[q],1.0)
							tone.a = fade[q]
							out.add(h[q],up,tone,Vector2(2,0),Vector2.ZERO)
			if leaving.is_finite() and entering.is_finite() and leaving.distance_squared_to(entering)>1e-6:
				wall(out,leaving,entering,soft,lie,top,glow,kind_at)
	if out.points.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out.points
	arrays[Mesh.ARRAY_NORMAL] = out.normals
	arrays[Mesh.ARRAY_COLOR] = out.colours
	arrays[Mesh.ARRAY_TEX_UV] = out.what
	arrays[Mesh.ARRAY_TEX_UV2] = out.kinds
	return arrays

# A stretch of wall in a few courses, bellied and bitten, leaning back into
# the earth and never out over the floor.
func wall(out: Batch,a: Vector2,b: Vector2,soft: PackedFloat32Array,lie: Callable,top: Callable,glow: Callable,kind_at: Callable):
	var rows := []
	for p in [a,b]:
		var into := Vector2(at(soft,p.x+.7,p.y)-at(soft,p.x-.7,p.y),at(soft,p.x,p.y+.7)-at(soft,p.x,p.y-.7))
		into = into.normalized() if into.length_squared()>1e-6 else Vector2.ZERO
		var foot: float = lie.call(p)-.4
		var head: float = lie.call(p)+top.call(p)
		var line := [Vector3(p.x,foot,p.y-TILE)]
		for r in range(1,COURSES):
			var nudge := Cave.hashed(roundi(p.x*40)+r*7,roundi(p.y*40))
			var back := into*.34*nudge
			line.append(Vector3(p.x+back.x,lerpf(foot,head,(r+(nudge-.5)*.3)/COURSES),p.y+back.y-TILE))
		line.append(Vector3(p.x,head,p.y-TILE))
		rows.append([line,into,p,kind_at.call(p-into*.9)])
	var face: Vector2 = -(rows[0][1]+rows[1][1])
	for r in COURSES:
		var corners := [[0,r],[1,r],[1,r+1],[0,r+1]]
		for t in [[0,1,2],[0,2,3]]:
			var p0: Vector3 = rows[corners[t[0]][0]][0][corners[t[0]][1]]
			var p1: Vector3 = rows[corners[t[1]][0]][0][corners[t[1]][1]]
			var p2: Vector3 = rows[corners[t[2]][0]][0][corners[t[2]][1]]
			var n := (p1-p0).cross(p2-p0)
			var order: Array = t
			if n.dot(Vector3(face.x,.1,face.y))<0:
				n = -n
			else:
				order = [t[0],t[2],t[1]]
			n = n.normalized() if n.length_squared()>1e-12 else Vector3(face.x,0,face.y).normalized()
			for q in order:
				var end: Array = rows[corners[q][0]]
				var up: int = corners[q][1]
				var tone: Color = glow.call(end[2],float(up)*.5)
				tone.a = 1.0
				out.add(end[0][up],n,tone,Vector2(1,float(up)/COURSES),end[3])
