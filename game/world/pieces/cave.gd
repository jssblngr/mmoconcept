@tool
extends "res://world/prop.gd"

# A cave in a rocky knoll (0.46). From outside it is a hill with a dark mouth.
# Step under the arch and the hill opens like a house does (walk_in.gd): what
# is left is the rock cut away as far as it can be without hiding the floor
# from the fixed camera, and no daylight at all. daylight.gd takes the sun, the
# moon and the haze away with depth (stream.roofs), so past the first bend a
# traveller has a torch or a few faint steps of their own.
#
# One shape says everything. Rooms, passages and the knoll's outline make a
# field (solid below 0), and the walls, the floor, the hill and the circles
# that stop a traveller are all drawn from it, so they cannot disagree. The
# floor is the tile's own ground, so creatures, residents and gathering work
# in here as they do anywhere. Lengths are metres: x east, z south.

const Forge = preload("res://world/pieces/forge.gd")
const Crags = preload("res://world/pieces/crags.gd")
const Ground = preload("res://world/ground.gd")
const GRAIN := preload("res://world/grain.tres")
#
# Since 0.49 there is more than one: a plan says what is dug and how it looks.
# The Wickless is the first and the default everywhere below; the mouth of the
# Redjaw Hive in the North Farms is the second. That one goes nowhere by
# itself: at its end a seam leads down (world/markers/seam.gd).

const ROOMS := [[3.5,4.6,4.1],[-10.2,3.8,3.5],[10.4,-6.4,3.3],[-8.2,-7.6,4.3]]
# From, to, half the width. The first is the way in.
const PASSAGES := [[3.5,4.6,9.0,20.1,1.75],[.5,3.6,-5.5,5.4,1.4],[-5.5,5.4,-10.2,3.8,1.4],
	[4.4,2.0,9.4,-3.4,1.35],[9.0,-8.0,1.0,-9.6,1.35],[1.0,-9.6,-6.0,-8.0,1.4],[-11.4,1.0,-10.0,-5.0,1.25]]
# Standing stone inside: x, z, thickness, height.
const PILLARS := [[1.3,3.0,.50,2.3],[5.9,6.2,.34,1.1],[-11.9,5.0,.40,1.5],[-8.8,2.0,.30,.9],
	[11.9,-5.2,.42,1.8],[-10.4,-9.4,.62,2.6],[-6.0,-6.4,.42,1.4],[-7.4,-10.6,.30,.9],[8.9,-7.9,.26,.8]]
# The only thing that shines in here: x, z, size.
const CAPS := [[-11.6,-6.7,1.0],[-11.2,-6.0,.6],[-11.9,-7.7,.7],[-9.0,-11.2,.8],[-8.2,-11.4,.5],[12.9,-7.6,.6]]
const MOUTH := Vector2(6.34,12.6)       # under the arch
const OUT := Vector2(.334,.9426)        # and out of it
const HALF := Vector2(19.0,17.2)        # the knoll
const WICKLESS := {"id":"wickless","rooms":ROOMS,"passages":PASSAGES,"pillars":PILLARS,"caps":CAPS,"clay":false}
const BURROW := {"id":"burrow","clay":true,
	"rooms":[[3.5,4.6,4.0],[-5.4,-1.2,3.2],[10.6,-5.4,2.9]],
	"passages":[[3.5,4.6,9.0,20.1,1.8],[1.2,3.4,-5.4,-1.2,1.6],[-5.4,-1.2,-4.0,-4.4,1.7],[-4.0,-4.4,-4.0,-14.2,1.9],[4.6,2.4,10.6,-5.4,1.4]],
	"pillars":[[1.2,6.4,.36,1.4],[12.0,-6.8,.42,1.6]],
	"caps":[[-7.7,-2.4,.7],[11.9,-3.6,.6],[-6.6,-3.6,.5]]}
# The Fallow (0.105, fallow.gd): dug by hand under a field nobody sows. A low green hump
# with a door from outside, and within a hall and two rooms with beds cut in their walls.
# beds: x, z, and which way the foot of it looks, in degrees (0 is south). roots: where
# one hangs across a room, from, to.
const FALLOW := {"id":"fallow","clay":true,"green":true,"caps":[],
	"rooms":[[2.6,3.2,4.4],[-8.8,.8,4.3],[8.8,-6.6,4.2]],
	"passages":[[3.5,4.6,9.0,20.1,1.45],[-1.0,2.4,-6.4,1.2,1.35],[4.4,.4,7.6,-4.0,1.35]],
	"pillars":[],
	"beds":[[-.2,-.35,0.0],[2.9,-.55,0.0],[-12.3,-1.2,35.0],[-9.9,-2.75,0.0],[-7.3,-2.6,-20.0],[-12.4,2.6,90.0],[6.0,-9.2,40.0],[8.6,-10.0,0.0],[11.3,-9.0,-35.0],[12.4,-6.2,-90.0]],
	"roots":[[-1.6,1.0,6.6,2.2],[-1.0,3.7,4.8,-1.0],[-12.6,1.6,-5.4,-.8],[-10.6,-3.0,-7.4,4.4],[5.2,-7.6,12.4,-5.4],[8.0,-10.4,10.6,-3.0]]}
const CELL := .8
const COLS := 53
const ROWS := 48
const ARCH := 2.5
# How far in the last of the daylight reaches.
const DUSK := [.8,8.0]
# Rock on the camera's side of a floor may rise this much for each metre back.
const SIGHT := .58
const VIEWS := [0.0,30.0,45.0]          # coast.gd

static var _shapes := {}
static var _shaping := Mutex.new()     # the rock may be cut on another thread
static var _rocks := {}
static var _glow: StandardMaterial3D
static var _outlines := {}
const SPAN := 44.0                      # metres the curtain's outline covers
@export_enum("wickless","burrow","fallow") var dug := "wickless"
var stream: Node
var shell: MeshInstance3D
var room: MeshInstance3D
var curtain: MeshInstance3D
var grass: MultiMeshInstance3D      # on the Fallow's hump only,
var eyes: OmniLight3D               # and in it
const EYES := 4.4
var reveal := 0.0
var opened := false
var door = null             # seen through a doorway of the hive (doorway.gd)

# ------------------------------------------------------------ the shape

static func hashed(x: int,y: int) -> float:
	return fposmod(sin(x*127.1+y*311.7)*43758.5453,1.0)

# Smooth noise, -1 to 1, wide metres across.
static func rough(p: Vector2,wide: float) -> float:
	var q := p/wide
	var i := q.floor()
	var f := q-i
	f = f*f*(Vector2(3,3)-2.0*f)
	var x := int(i.x)
	var y := int(i.y)
	return lerpf(lerpf(hashed(x,y),hashed(x+1,y),f.x),lerpf(hashed(x,y+1),hashed(x+1,y+1),f.x),f.y)*2.0-1.0

func plan() -> Dictionary:
	return FALLOW if dug=="fallow" else BURROW if dug=="burrow" else WICKLESS

# Dry all through (roofs.gd): a square about each room, and a strip along each
# passage. The way in only from under the arch.
func dry_boxes() -> Array:
	var out := []
	for r in plan().rooms:
		out.append([r[0],r[1],r[2],r[2],12.0])
	for i in plan().passages.size():
		var w: Array = plan().passages[i]
		var a := Vector2(w[0],w[1])
		var b: Vector2 = MOUTH if i==0 else Vector2(w[2],w[3])
		var mid := (a+b)*.5
		out.append([mid.x,mid.y,a.distance_to(b)*.5,w[4],12.0,-(b-a).angle()])
	return out

# Below 0 in the open space inside: how far from its walls.
static func open_space(p: Vector2,plan_:=WICKLESS) -> float:
	var near := 1e6
	for r in plan_.rooms:
		near = blend(near,p.distance_to(Vector2(r[0],r[1]))-r[2])
	for w in plan_.passages:
		var a := Vector2(w[0],w[1])
		var b := Vector2(w[2],w[3])
		near = blend(near,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-w[4])
	return near+(.16 if plan_.clay else .28)*rough(p,1.9)

static func blend(a: float,b: float) -> float:
	var h := clampf(.5+.5*(b-a)/.9,0,1)
	return lerpf(b,a,h)-.9*h*(1.0-h)

# Below 0 within the knoll's outline.
static func outline_at(p: Vector2) -> float:
	return ((p/HALF).length()-1.0)*16.0+1.3*rough(p+Vector2(40,7),4.2)

# How far outside the arch, below 0 going in.
static func beyond(p: Vector2) -> float:
	return (p-MOUTH).dot(OUT)

# The posts everything is drawn between, nudged so no rows show.
static func shape(plan_:=WICKLESS) -> Dictionary:
	_shaping.lock()
	if not _shapes.has(plan_.id):
		_shapes[plan_.id] = shaped(plan_)
	var out: Dictionary = _shapes[plan_.id]
	_shaping.unlock()
	return out

static func shaped(plan_: Dictionary) -> Dictionary:
	var at := PackedVector2Array()
	var solid := PackedFloat32Array()
	var hill := PackedFloat32Array()
	var open := PackedFloat32Array()
	var rim := PackedFloat32Array()
	var under := PackedFloat32Array()
	for j in ROWS:
		for i in COLS:
			var p := Vector2(i-(COLS-1)*.5+(hashed(i,j)-.5)*.5,j-(ROWS-1)*.5+(hashed(i+90,j+50)-.5)*.5)*CELL
			var o := open_space(p,plan_)
			var e := outline_at(p)
			at.append(p)
			open.append(o)
			rim.append(e)
			under.append(o-.6)
			solid.append(maxf(e,-o))
			# Open a little past the arch, so the dark in it stands clear.
			hill.append(maxf(e,-maxf(o,-beyond(p)-1.1)))
	return {"at":at,"solid":solid,"hill":hill,"open":open,"rim":rim,"floor":under}

static func sampled(field: PackedFloat32Array,p: Vector2) -> float:
	var q := p/CELL+Vector2((COLS-1)*.5,(ROWS-1)*.5)
	var i := clampi(roundi(q.x),0,COLS-1)
	var j := clampi(roundi(q.y),0,ROWS-1)
	return field[j*COLS+i]

# The solid part of every cell as a polygon, and the edges where it meets the
# open: {"faces":[[points]],"edges":[[from,to]]}, solid on the left of an edge.
static func carve(field: PackedFloat32Array,inside:=true) -> Dictionary:
	var s := shape()
	var at: PackedVector2Array = s.at
	var faces := []
	var edges := []
	var way := 1.0 if inside else -1.0
	for j in ROWS-1:
		for i in COLS-1:
			var k := j*COLS+i
			var ring := [k,k+1,k+COLS+1,k+COLS]
			var points := []
			var leaving = null
			var entering = null
			for n in 4:
				var a: int = ring[n]
				var b: int = ring[(n+1)%4]
				var fa: float = field[a]*way
				var fb: float = field[b]*way
				if fa<0:
					points.append(at[a])
				if (fa<0)!=(fb<0):
					var low := mini(a,b)
					var high := maxi(a,b)
					var cut := at[low].lerp(at[high],field[low]/(field[low]-field[high]))
					points.append(cut)
					if fa<0:
						leaving = cut
					else:
						entering = cut
			if points.size()>2:
				faces.append(points)
			if leaving!=null and entering!=null:
				edges.append([leaving,entering])
	return {"faces":faces,"edges":edges}

# What stops a traveller: circles in the rock along every wall, in order round
# each one so the map can slide along straight runs, then the pillars.
func automatic() -> Array:
	return ring_circles(plan())

static var _circled := {}
static func ring_circles(plan_:=WICKLESS) -> Array:
	if _circled.has(plan_.id):
		return _circled[plan_.id]
	var _circles := []
	_circled[plan_.id] = _circles
	const R := .42
	for loop in loops(plan_):
		var last := Vector2.INF
		for k in loop.size():
			var a: Vector2 = loop[k]
			var b: Vector2 = loop[(k+1)%loop.size()]
			var along := (b-a).normalized()
			# Solid lies to the right of the way the edges run, seen from above.
			var into := Vector2(-along.y,along.x)
			var steps := maxi(1,ceili(a.distance_to(b)/.4))
			for n in steps:
				var p := a.lerp(b,float(n)/steps)+into*R
				if last.is_finite() and p.distance_to(last)<.40:
					continue
				last = p
				_circles.append(Vector3(p.x,p.y,R))
	for c in plan_.pillars:
		_circles.append(Vector3(c[0],c[1],c[2]))
	for bed in plan_.get("beds",[]):
		for k in [-.72,-.24,.24,.72]:
			var p := lying(bed)*Vector3(k,0,.05)
			_circles.append(Vector3(p.x,p.z,.46))
	return _circles

# Where a bed stands: x along it, z out into the room.
static func lying(bed: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(bed[2])),Vector3(bed[0],0,bed[1]))

static func loops(plan_:=WICKLESS) -> Array:
	var next := {}
	for e in carve(shape(plan_).solid).edges:
		next[(e[0]*1000).round()] = [e[0],(e[1]*1000).round()]
	var out := []
	while next:
		var key: Vector2 = next.keys()[0]
		var loop := []
		while next.has(key):
			loop.append(next[key][0])
			var after: Vector2 = next[key][1]
			next.erase(key)
			key = after
		if loop.size()>5:
			out.append(loop)
	return out

# ------------------------------------------------------------ on the client

func _ready():
	super()
	set_process(false)
	if Engine.is_editor_hint():
		show_hill(func(_p): return 0.0)
		return
	# Only streamed client tiles have a viewer. The server and the footprint
	# bake never need a mesh.
	stream = get_parent()
	while stream and not stream.has_method("focus"):
		stream = stream.get_parent()
	if not stream:
		return
	show_hill(lay_of_the_land)
	room = MeshInstance3D.new()
	room.name = "_Room"
	room.visible = false
	add_child(room)
	if plan().get("green",false):
		# No flame burns down here, but eyes get used to the dark.
		eyes = OmniLight3D.new()
		eyes.light_color = Color(.86,.74,.60)
		eyes.light_energy = EYES
		eyes.omni_range = 10.5
		eyes.omni_attenuation = .7
		eyes.light_specular = 0.0
		room.add_child(eyes)
	curtain = MeshInstance3D.new()
	curtain.name = "_Curtain"
	curtain.visible = false
	curtain.mesh = QuadMesh.new()
	curtain.mesh.size = Vector2(2,2)
	curtain.custom_aabb = AABB(Vector3.ONE*-200,Vector3.ONE*400)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://art/cave_curtain.gdshader")
	cloth.render_priority = 127
	cloth.set_shader_parameter("outline",outline_map())
	cloth.set_shader_parameter("span",SPAN)
	cloth.set_shader_parameter("mouth",MOUTH)
	cloth.set_shader_parameter("way_out",OUT)
	cloth.set_shader_parameter("to_cave",Projection(global_transform.affine_inverse()))
	curtain.material_override = cloth
	add_child(curtain)
	set_process(true)
	_process(1.0)

# The knoll's outline as a small picture for the curtain: half grey on the
# line, lighter within, an eighth of the range a metre.
static func outline_map() -> ImageTexture:
	var _outline: ImageTexture = _outlines.get(0)
	if not _outline:
		const SIDE := 88
		var image := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_R8)
		for y in SIDE:
			for x in SIDE:
				var e := outline_at((Vector2(x+.5,y+.5)/SIDE-Vector2(.5,.5))*SPAN)
				image.set_pixel(x,y,Color(clampf(.5-e/8.0,0,1),0,0))
		_outline = ImageTexture.create_from_image(image)
		_outlines[0] = _outline
	return _outline

func show_hill(ground: Callable):
	shell = MeshInstance3D.new()
	shell.name = "_Hill"
	shell.mesh = cut.hill if cut else hill_mesh(ground,hill_look(plan()),plan())
	add_child(shell)
	if plan().get("green",false):
		grass = MultiMeshInstance3D.new()
		grass.name = "_Grass"
		grass.multimesh = cut.grass if cut else hill_grass(ground,plan())
		grass.material_override = ShaderMaterial.new()
		grass.material_override.shader = preload("res://art/turf.gdshader")
		grass.material_override.set_shader_parameter("atlas",preload("res://art/flora/undergrowth.png"))
		grass.material_override.set_shader_parameter("mound",Vector4(global_position.x,global_position.z,HALF.x,HALF.y))
		grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grass.visibility_range_end = 105.0
		add_child(grass)

static func hill_look(plan_: Dictionary) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://art/cave_hill.gdshader")
	skin.set_shader_parameter("grain",GRAIN)
	if plan_.get("green",false):
		skin.set_shader_parameter("green",1.0)
		skin.set_shader_parameter("sward",preload("res://art/textures/meadow-grass/color.jpg"))
	elif plan_.clay:
		skin.set_shader_parameter("clay",1.0)
	return skin

# The hill and the room in it, cut beforehand on another thread
# (world/tile_maker.gd, 0.63), or empty.
var cut := {}

# What quarry() needs to know, gathered on the main thread before the cave is
# in the tree. posts are the heights of its own tile, so {} if the hill runs on
# into the next one: then it is cut when it is shown.
func order(tile: Node3D,posts: PackedFloat32Array) -> Dictionary:
	var here := preload("res://world/shape.gd").relative(self,tile)
	var half := HALF*1.1+Vector2(.5,.5)
	var hill := here*AABB(Vector3(-half.x,0,-half.y),Vector3(half.x*2,1,half.y*2))
	if hill.position.x<0 or hill.end.x>Ground.TILE or hill.position.z<-Ground.TILE or hill.end.z>0:
		return {}
	rock_look(plan())
	glow()
	return {"cave":self,"plan":plan(),"skin":hill_look(plan()),"here":here,"posts":posts}

# Any thread. The same rock as show_hill() and _process() would cut.
static func quarry(job: Dictionary) -> Dictionary:
	var here: Transform3D = job.here
	var posts: PackedFloat32Array = job.posts
	var ground := func(p: Vector2) -> float:
		var there := here*Vector3(p.x,0,p.y)
		return Ground.height(posts,there.x,-there.z)-here.origin.y
	var out := {"hill":hill_mesh(ground,job.skin,job.plan),"room":inside_mesh(ground,job.plan)}
	if job.plan.get("green",false):
		out["grass"] = hill_grass(ground,job.plan)
	return out

# The tile's ground under a point of ours, against our own foot.
func lay_of_the_land(p: Vector2) -> float:
	var there := global_transform*Vector3(p.x,0,p.y)
	return stream.map.height(Vector2(there.x,-there.z))-global_position.y

func _exit_tree():
	if stream and is_instance_valid(stream):
		stream.roofs.erase(get_instance_id())

# While the way on into the hive is near, on either side of it, the hill is
# open and what is past the line is not hidden: {} when it no longer is.
func show_through(line: Dictionary):
	door = line if line else null
	curtain.material_override.set_shader_parameter("door",Vector4(line.at.x,line.at.y,line["in"].x,line["in"].y) if line else Vector4.ZERO)
	curtain.material_override.set_shader_parameter("to_cave",Projection(global_transform.affine_inverse()))
	if line:
		_process(1.0)

# Whether somebody drawn at this place stands in under the rock.
func holds(at: Vector3) -> bool:
	var from := to_local(Vector3(at.x,global_position.y,at.z))
	var local := Vector2(from.x,from.z)
	return absf(local.x)<HALF.x+4 and absf(local.y)<HALF.y+4 and beyond(local)<(.9 if opened else .35) and open_space(local,plan())<.8 and outline_at(local)<1.5

func _process(dt: float):
	var p: Vector2 = stream.focus()
	var from := to_local(Vector3(p.x,global_position.y,-p.y))
	var local := Vector2(from.x,from.z)
	var within := absf(local.x)<HALF.x+4 and absf(local.y)<HALF.y+4
	opened = door!=null or holds(Vector3(p.x,0,-p.y))
	# How much rock is overhead, for whoever is looking.
	stream.roofs[get_instance_id()] = smoothstep(DUSK[0],DUSK[1],local.distance_to(MOUTH)) if opened else 0.0
	if within or reveal>0:
		shell.mesh.surface_get_material(0).set_shader_parameter("feet",Vector3(p.x,stream.map.height(p),-p.y))
		if grass:
			grass.material_override.set_shader_parameter("feet",Vector3(p.x,stream.map.height(p),-p.y))
	curtain.material_override.set_shader_parameter("feet",local)
	if opened and shown!=asleep and room.mesh:
		lay_down()
	if eyes and opened:
		eyes.position = Vector3(local.x,lay_of_the_land(local)+3.4,local.y+.6)
	var next := move_toward(reveal,1.0 if opened else 0.0,dt*4.0)
	if next==reveal:
		return
	reveal = next
	if reveal>0 and not room.mesh:
		room.mesh = cut.room if cut else inside_mesh(lay_of_the_land,plan())
		var _rock: ShaderMaterial = _rocks[dug]
		_rock.set_shader_parameter("mouth",global_transform*Vector3(MOUTH.x,0,MOUTH.y))
		var out := global_transform.basis*Vector3(OUT.x,0,OUT.y)
		_rock.set_shader_parameter("way_out",Vector2(out.x,out.z).normalized())
	room.visible = reveal>0
	shell.visible = reveal<1
	if grass:
		grass.visible = reveal<1
		grass.material_override.set_shader_parameter("reveal",reveal)
	# From the first step under the arch there is nothing to see outside.
	curtain.visible = reveal>0
	curtain.material_override.set_shader_parameter("amount",smoothstep(0,1,reveal))
	shell.mesh.surface_get_material(0).set_shader_parameter("reveal",reveal)

# ------------------------------------------------------------ the hill

static func hill_height(p: Vector2,e: float,plan_:=WICKLESS) -> float:
	if plan_.get("green",false):
		# A barrow: smooth, steep at the foot and nearly level on top.
		return .02+3.25*smoothstep(0.0,4.3,-e)+.95*smoothstep(3.0,13.0,-e)+.22*rough(p,4.3)*smoothstep(0.0,3.0,-e)
	var h := 1.5+2.5*smoothstep(0.0,1.7,-e)+2.5*smoothstep(2.4,10.0,-e)+.8*rough(p,3.1)*smoothstep(0.0,3.0,-e)
	# Ledges, as weather leaves them.
	return lerpf(h,roundf(h/1.15)*1.15,.62)

static func hill_mesh(ground: Callable,skin: Material,plan_:=WICKLESS) -> ArrayMesh:
	var s := shape(plan_)
	var forge = Forge.new(23)
	var cut := carve(s.hill)
	var top := func(p: Vector2) -> Vector3: return Vector3(p.x,ground.call(p)+hill_height(p,outline_at(p),plan_),p.y)
	for face in cut.faces:
		cover(forge,face,top,Color.WHITE)
	for e in cut.edges:
		wall(forge,e,top,ground,Color.WHITE,.45,plan_)
	# Broken rock about the rim, and a stack either side of the way in. About a
	# burrow, chimneys of baked clay.
	var side := Vector2(-OUT.y,OUT.x)
	for c in [] if plan_.clay else [[MOUTH+OUT*.9-side*3.5,1.5,1.7,4.6,10.0],[MOUTH+OUT*1.0+side*3.3,1.35,1.5,5.1,40.0],
			[Vector2(-14.2,5.0),1.7,1.9,3.6,20.0],[Vector2(-12.6,-9.6),2.0,1.6,4.6,75.0],[Vector2(13.6,-8.8),1.7,2.0,4.4,130.0],
			[Vector2(15.4,1.4),1.6,2.2,3.7,15.0],[Vector2(-4.0,13.2),2.1,1.4,3.4,5.0],[Vector2(-2.0,-3.0),2.6,2.2,7.6,35.0],[Vector2(6.0,-1.0),2.0,2.3,7.2,80.0]]:
		var foot: Vector2 = c[0]
		Crags.crag(forge,Vector3(foot.x,ground.call(foot)-.6,foot.y),Vector3(c[1],c[3]+.6,c[2]),deg_to_rad(c[4]))
	for c in CHIMNEYS if plan_.clay and not plan_.get("green",false) else []:
		var foot: Vector2 = Vector2(c[0],c[1])
		chimney(forge,Vector3(foot.x,ground.call(foot)+(hill_height(foot,outline_at(foot))-.6 if outline_at(foot)<-.8 else -.3),foot.y),c[2],c[3])
	# The arch: a long slab over two posts, and the dark behind it.
	var foot_: float = ground.call(MOUTH)
	var turn := Basis(Vector3.UP,atan2(OUT.x,OUT.y))
	var at := func(x: float,y: float,z: float) -> Vector3: return Vector3(MOUTH.x,foot_,MOUTH.y)+turn*Vector3(x,y,z)
	if plan_.get("green",false):
		doorway(forge,at,turn)
	elif plan_.clay:
		# A lip of trodden clay instead, thick at the foot.
		var last := []
		for i in 13:
			var t := i*PI/12
			var wide := 2.25+.12*sin(i*2.7)
			var p: Vector3 = at.call(-cos(t)*wide,.55+sin(t)*(ARCH-.05),.35+.10*sin(i*1.9))
			if last:
				forge.stick(last[0],p,.62-.17*sin(t-PI/12),.62-.17*sin(t),Color("e6d6c4") if i%2 else Color("cfb9a4"),7)
			last = [p]
		for way in [-1.0,1.0]:
			forge.stick(at.call(way*2.3,-.6,.35),at.call(way*2.25,.6,.35),.85,.62,Color("d8c4b0"),8)
	else:
		slabs(forge,at,turn)
	var dark := Color(0,0,0,0)
	if plan_.get("green",false):
		forge.plate(at.call(-1.5,-.7,.1),at.call(1.5,-.7,.1),at.call(1.5,DOOR,.1),at.call(-1.5,DOOR,.1),Vector3(OUT.x,0,OUT.y),dark)
		return forge.finish(skin)
	var steps := 7
	for i in steps:
		var a := i*PI/steps
		var b := (i+1)*PI/steps
		var rise := func(t: float) -> Vector3: return at.call(-cos(t)*1.95,1.0+sin(t)*(ARCH-.6),.12)
		var low := func(t: float) -> Vector3: return at.call(-cos(t)*1.95,-.7,.12)
		forge.plate(low.call(a),low.call(b),rise.call(b),rise.call(a),Vector3(OUT.x,0,OUT.y),dark)
	return forge.finish(skin)

# Old timbers let into the bank, a lintel, and the door, which stands open. The steps are
# logs, trodden round. An alpha of .75 is wood to the shader (cave_hill.gdshader).
const DOOR := 2.3
const OAK := Color(.40,.29,.19)
static func doorway(forge,at: Callable,turn: Basis):
	for way in [-1.0,1.0]:
		timber(forge,at.call(way*1.42,-.6,.42),at.call(way*1.36,DOOR+.12,.36),.17,.15)
		# Short posts hold the bank up on the way in.
		for k in 4:
			var tall: float = [1.95,1.45,.95,.55][k]
			timber(forge,at.call(way*(1.62+.10*k),-.6,1.15+k*1.0),at.call(way*(1.66+.13*k),tall,1.12+k*1.0),.13,.11)
	timber(forge,at.call(-1.95,DOOR+.16,.36),at.call(1.98,DOOR+.27,.40),.19,.17)
	timber(forge,at.call(-1.7,DOOR+.50,.22),at.call(1.62,DOOR+.54,.20),.14,.15)
	# Five boards, hung on the left and pushed back against the posts.
	var hinge: Vector3 = at.call(-1.26,0,.50)
	var leaf := turn*Basis(Vector3.UP,deg_to_rad(-74.0))
	for i in 5:
		forge.box(hinge+leaf*Vector3(.13+i*.245,.06+DOOR*.48,0),Vector3(.23,DOOR*.93-.05*(i%2),.06),wood(forge,OAK.lightened(.10)),leaf)
	for y in [.45,1.75]:
		forge.box(hinge+leaf*Vector3(.62,y,.05),Vector3(1.2,.13,.05),wood(forge,OAK.darkened(.15)),leaf)
	for k in 3:
		timber(forge,at.call(-1.3,.03,.75+k*.95),at.call(1.3,.03,.72+k*.95),.10,.11)

static func timber(forge,a: Vector3,b: Vector3,ra: float,rb: float):
	forge.stick(a,b,ra,rb,wood(forge,OAK),8)

static func wood(forge,tone: Color) -> Color:
	var c: Color = tone.darkened(forge.rng.randf()*.22)
	c.a = .75              # wood (cave_hill.gdshader)
	return c

static func slabs(forge,at: Callable,turn: Basis):
	forge.box(at.call(.1,ARCH+.55,.55),Vector3(5.6,.95,1.9),Color("e8e2d8"),turn*Basis(Vector3.FORWARD,.05))
	forge.box(at.call(-.5,ARCH+1.35,.35),Vector3(3.9,.75,1.7),Color("d6cfc2"),turn*Basis(Vector3.FORWARD,-.07))
	for way in [-1.0,1.0]:
		forge.box(at.call(way*2.15,ARCH*.45,.45),Vector3(.8,ARCH*1.1+.5,1.3),Color("ded7ca"),turn*Basis(Vector3.FORWARD,way*.05))

# x, z, height, thickness.
const CHIMNEYS := [[-1.4,14.6,3.6,1.0],[12.4,11.2,4.4,1.15],[-8.0,8.0,2.6,.9],[-12.6,1.6,3.8,1.1],[14.6,-1.0,3.2,1.0],[-3.0,-1.0,5.2,1.2],
	[5.4,-6.4,4.4,1.1],[-9.6,-8.8,3.0,.9],[16.8,6.0,1.9,.7],[-16.4,7.2,1.7,.7]]

# A crooked stack of trodden clay with a dark throat.
static func chimney(forge,foot: Vector3,tall: float,wide: float):
	var rng: RandomNumberGenerator = forge.rng
	var rows := ceili(tall/.55)
	var lean := Vector3(rng.randf()-.5,0,rng.randf()-.5)*.34*tall
	for i in rows:
		var u := float(i)/rows
		var v := float(i+1)/rows
		var fat := wide*(1.25-.75*u)*rng.randf_range(.93,1.07)
		forge.stick(foot+lean*u*u+Vector3(0,tall*u,0),foot+lean*v*v+Vector3(0,tall*v,0),fat,wide*(1.25-.75*v)*(1.06 if i%2 else .96),Color("e0ccb8") if i%2 else Color("c8b09a"),9)
	var head := foot+lean+Vector3(0,tall,0)
	forge.stick(head-Vector3(0,.05,0),head+Vector3(0,.02,0),wide*.34,wide*.32,Color(0,0,0,0),9)

# ------------------------------------------------------------ inside

# 1 for a wall that runs along the line of sight or faces the camera, 0 for
# one that stands before a floor: into is where its earth lies.
static func along(into: Vector2,away: Vector2) -> float:
	return 1.0-smoothstep(.04,.30,-into.dot(away))

# As tall as the rock may stand at a post without covering floor behind it,
# from any of the three ways the camera can be turned.
static func inner_height(p: Vector2,plan_:=WICKLESS) -> float:
	var s := shape(plan_)
	var most := 3.0+.35*rough(p,2.4) if plan_.get("green",false) else 4.0+.7*rough(p,2.4)
	var into := inward(p,plan_) if plan_.clay else Vector2.ZERO
	for v in VIEWS:
		var away := Vector2(-sin(deg_to_rad(v)),-cos(deg_to_rad(v)))
		# A wall that runs along the line of sight is not cut for what lies
		# behind its own bulges (world/hollow.gd).
		var spared := -.9*along(into,away) if plan_.clay else 0.0
		var d := .0
		while .30+d*SIGHT<most:
			if sampled(s.open,p+away*d)<spared and sampled(s.rim,p+away*d)<0:
				most = .30+d*SIGHT
				break
			d += CELL*.5
	return most

static func rock_look(plan_: Dictionary) -> ShaderMaterial:
	if not _rocks.has(plan_.id):
		var look := ShaderMaterial.new()
		look.shader = preload("res://art/cave.gdshader")
		look.set_shader_parameter("grain",GRAIN)
		look.set_shader_parameter("clay",1.0 if plan_.clay else 0.0)
		look.set_shader_parameter("loam",1.0 if plan_.get("green",false) else 0.0)
		if plan_.clay:
			look.set_shader_parameter("trodden",preload("res://art/hive/floor.png"))
			look.set_shader_parameter("chewed",preload("res://art/hive/wall.png"))
		_rocks[plan_.id] = look
	return _rocks[plan_.id]

# Pale caps that shine a little by themselves: the only landmark in here.
static func glow() -> StandardMaterial3D:
	if not _glow:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
	return _glow

static func inside_mesh(ground: Callable,plan_:=WICKLESS) -> ArrayMesh:
	var _rock := rock_look(plan_)
	var s := shape(plan_)
	var forge = Forge.new(31)
	var tops := {}
	var top := func(p: Vector2) -> Vector3:
		if not tops.has(p):
			tops[p] = Vector3(p.x,ground.call(p)+inner_height(p,plan_),p.y)
		return tops[p]
	var cut := carve(s.solid)
	for face in cut.faces:
		cover(forge,face,top,Color(.86,.84,.86))
	for e in cut.edges:
		wall(forge,e,top,ground,Color(.95,.93,.92),.32,plan_)
	# The floor, a hand's breadth over the tile's own, as far as the arch.
	var floor_at := func(p: Vector2) -> Vector3: return Vector3(p.x,ground.call(p)+.05,p.y)
	# It runs on under the walls, which lean back from its edge.
	for face in carve(s.floor).faces:
		if face.all(func(p): return outline_at(p)<1.2):
			cover(forge,face,floor_at,Color(1,1,1,0))
	for c in plan_.pillars:
		pillar(forge,Vector3(c[0],ground.call(Vector2(c[0],c[1])),c[1]),c[2],c[3])
	# Rubble at the feet of the walls.
	var rng: RandomNumberGenerator = forge.rng
	for e in cut.edges:
		if rng.randf()<.42 and outline_at(e[0])<-1.0:
			var along: Vector2 = (e[1]-e[0]).normalized()
			var p: Vector2 = e[0]-Vector2(-along.y,along.x)*rng.randf_range(.0,.16)
			var size := rng.randf_range(.12,.34)
			forge.box(Vector3(p.x,ground.call(p)+size*.2,p.y),Vector3(size*1.5,size,size*1.2),Color(.9,.88,.86),Basis.from_euler(Vector3(rng.randf(),rng.randf()*6.0,rng.randf())))
	for bed in plan_.get("beds",[]):
		made_bed(forge,bed,ground)
	for r in plan_.get("roots",[]):
		root(forge,Vector2(r[0],r[1]),Vector2(r[2],r[3]),ground)
	if plan_.get("roots"):
		# And the ends of others, down the walls one sees the face of.
		for e in cut.edges:
			var into := inward(e[0],plan_)
			if rng.randf()<.34 and into.y<-.3 and outline_at(e[0])<-1.5:
				var head: Vector3 = top.call(e[0])
				var hangs := rng.randf_range(.5,1.5)
				var last := head+Vector3(0,.05,0)
				for k in 3:
					var next := last+Vector3(rng.randf_range(-.14,.14),-hangs/3,-into.y*.05)
					forge.stick(last,next,.055-.014*k,.045-.014*k,rooty(rng),5)
					last = next
	var mesh: ArrayMesh = forge.finish(_rock)
	if not plan_.caps:
		return mesh
	var shine = Forge.new(41)
	for c in plan_.caps:
		for i in 7:
			var way: float = i*2.4+c[0]
			var foot: Vector2 = Vector2(c[0],c[1])+Vector2.from_angle(way)*.17*sqrt(i)*c[2]
			var low := Vector3(foot.x,ground.call(foot),foot.y)
			var tall: float = c[2]*(.34-.035*i)
			var head: Vector3 = low+Vector3(cos(way)*.03,tall,sin(way)*.03)
			shine.stick(low,head,.016*c[2],.012*c[2],Color("2d5f63"),5)
			shine.stick(head-Vector3(0,.015,0),head+Vector3(0,.055*c[2],0),.085*c[2]*(1.0-.07*i),.02*c[2],Color("63cfc6") if i%3 else Color("8fe8d8"),7)
	return shine.finish(glow(),mesh)

# ------------------------------------------------------------ the Fallow's own

# An alpha of .75 is something that has its own colour, and .6 a blanket that rises and
# falls (cave.gdshader).
static func plain(tone: Color,alpha:=.75) -> Color:
	return Color(tone.r,tone.g,tone.b,alpha)

static func rooty(rng: RandomNumberGenerator) -> Color:
	return plain(Color(.47,.37,.25).darkened(rng.randf()*.3))

# A shelf cut in the wall under an arch of clay, with straw on it, a sack for the head
# and a blanket folded at the foot.
static func made_bed(forge,bed: Array,ground: Callable):
	var on := lying(bed)
	on.origin.y = ground.call(Vector2(bed[0],bed[1]))
	forge.place = on
	var clay := Color(.98,.95,.92)
	forge.box(Vector3(0,.10,.02),Vector3(2.30,.74,1.02),clay)
	# One seen from the side has no arch: the wall there is cut low, and it would stand alone.
	var arched := absf(bed[2])<80
	for i in 9 if arched else 0:
		var a := i*PI/9
		var b := (i+1)*PI/9
		var p := Vector3(-cos(a)*1.22,.55+sin(a)*1.02,-.26)
		var q := Vector3(-cos(b)*1.22,.55+sin(b)*1.02,-.26)
		forge.stick(p,q,.17,.17,clay.darkened(.04*(i%2)),7)
		forge.plate(Vector3(p.x,.4,-.34),Vector3(q.x,.4,-.34),q+Vector3(0,0,-.08),p+Vector3(0,0,-.08),Vector3.BACK,clay.darkened(.5))
	for way in [-1.0,1.0] if arched else []:
		forge.stick(Vector3(way*1.22,-.4,-.24),Vector3(way*1.22,.58,-.26),.21,.17,clay,7)
	forge.box(Vector3(0,.50,.04),Vector3(2.12,.11,.88),plain(Color(.66,.55,.31)))
	for i in 16:
		var x: float = forge.rng.randf_range(-1.0,1.0)
		var z: float = forge.rng.randf_range(.30,.52)
		forge.stick(Vector3(x,.55,z),Vector3(x+forge.rng.randf_range(-.16,.16),.50-forge.rng.randf()*.14,z+.10),.012,.008,plain(Color(.76,.65,.38)),3)
	forge.box(Vector3(-.80,.63,0),Vector3(.38,.15,.56),plain(Color(.70,.64,.52)),Basis.from_euler(Vector3(0,.12,.10)))
	forge.box(Vector3(.74,.62,.02),Vector3(.44,.13,.70),plain(Color(.36,.25,.17)),Basis(Vector3.UP,.08))
	forge.box(Vector3(.75,.72,.03),Vector3(.41,.08,.66),plain(Color(.40,.28,.19)),Basis(Vector3.UP,-.05))
	forge.place = Transform3D.IDENTITY

# Somebody asleep, all of them under it. Nobody reads out who.
static func sleeper_mesh(bed: Array,skin: Material) -> ArrayMesh:
	var forge = Forge.new(int(bed[0]*7+bed[1]*13)+400)
	const LONG := 14
	const WIDE := 9
	var big: float = forge.rng.randf_range(.86,1.08)
	var tone := Color(.38,.26,.17).lerp(Color(.44,.31,.19),forge.rng.randf())
	var at := func(i: int,j: int) -> Vector3:
		var u := float(i)/LONG             # from the head to the feet
		var v := float(j)/WIDE*2-1
		var x := lerpf(-1.04,1.05,u)
		# Head, a dip, shoulders, hips with the knees drawn up, feet.
		var high := .25*exp(-pow((u-.10)/.075,2))+.36*exp(-pow((u-.32)/.13,2))+.33*exp(-pow((u-.60)/.15,2))+.17*exp(-pow((u-.90)/.10,2))
		var knees := .16*exp(-pow((u-.62)/.12,2))
		var round_ := pow(maxf(0,1-v*v),.55)
		var y := .56+high*big*round_+.05*round_+.014*sin(u*31+v*5)
		if absf(v)>.99 or i==0 or i==LONG:
			y = .50 if v<.9 else .30+.05*sin(u*17)       # over the edge of the shelf
		return Vector3(x,y,v*(.43+knees*.4)+.05+knees*round_*.4)
	for i in LONG:
		for j in WIDE:
			var shade_: Color = tone.darkened(forge.rng.randf()*.10+(.10 if (i+j)%5==0 else 0.0))
			forge.quad(at.call(i,j),at.call(i,j+1),at.call(i+1,j+1),at.call(i+1,j),plain(shade_,.6))
	return forge.finish(skin)

# A root across the room, as thick as a wrist, with what hangs from it.
static func root(forge,a: Vector2,b: Vector2,ground: Callable):
	var rng: RandomNumberGenerator = forge.rng
	var foot: float = ground.call((a+b)*.5)
	var last := Vector3.INF
	var parts := 9
	var bend := rng.randf_range(-.5,.5)
	var side := (b-a).orthogonal().normalized()
	for i in parts+1:
		var t := float(i)/parts
		var p := a.lerp(b,t)+side*sin(t*PI*1.6)*bend
		var here := Vector3(p.x,foot+3.05-.42*sin(t*PI)+rng.randf_range(-.05,.05),p.y)
		if last.is_finite():
			var thick := lerpf(.12,.055,t)
			forge.stick(last,here,thick*1.05,thick,rooty(rng),7)
			if rng.randf()<.55:
				var end := here+Vector3(rng.randf_range(-.16,.16),-rng.randf_range(.25,.8),rng.randf_range(-.1,.1))
				forge.stick(here,end,.026,.008,rooty(rng),4)
		last = here

# How many lie there now. The beds fill in this order. Two are always taken, by people
# from the farms (fallow.gd tells how many others).
const FILLS := [3,7,0,5,9,2,8,4,1,6]
const LOCALS := 2
static var asleep := LOCALS
var beds := []
var shown := -1
func lay_down():
	if not plan().has("beds"):
		return
	if not beds:
		for bed in plan().beds:
			var one := MeshInstance3D.new()
			one.mesh = sleeper_mesh(bed,_rocks[plan().id])
			one.transform = lying(bed)
			one.position.y = lay_of_the_land(Vector2(bed[0],bed[1]))
			room.add_child(one)
			beds.append(one)
	shown = asleep
	for i in beds.size():
		beds[i].visible = FILLS.find(i)<asleep

# The grass on it, which rabbits keep shorter than in the field round it, so that the
# shape of it is to be seen.
static func hill_grass(ground: Callable,plan_: Dictionary) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 105
	var spots := []
	var s := shape(plan_)
	for i in 7600:
		var p := Vector2(rng.randf_range(-HALF.x,HALF.x),rng.randf_range(-HALF.y,HALF.y))
		var e := outline_at(p)
		if e>.6 or sampled(s.hill,p)>-.35 and e<-.5:
			continue
		spots.append(Vector3(p.x,ground.call(p)+(hill_height(p,e,plan_) if e<0 else 0.0)-.06,p.y))
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	field.use_custom_data = true
	field.mesh = load("res://meadow.gd").tuft()
	field.instance_count = spots.size()
	for i in spots.size():
		var kind := Vector2([0,1,1,0,1][i%5],0)
		var high := rng.randf_range(.24,.44)
		var dice := rng.randf()
		if dice<.07:
			kind = [Vector2(4,0),Vector2(7,0),Vector2(2,1)][rng.randi()%3]
		elif dice<.24:
			kind = Vector2(2,0)
		field.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(high*1.25,high,1)),spots[i]))
		field.set_instance_color(i,Color.WHITE.darkened(rng.randf()*.14))
		field.set_instance_custom_data(i,Color(kind.x,kind.y,1,.16))
	return field

static func cover(forge,face: Array,top: Callable,tone: Color):
	var a: Vector3 = top.call(face[0])
	for i in range(1,face.size()-1):
		var shade_: Color = tone.darkened(forge.rng.randf()*.10)
		shade_.a = tone.a
		up(forge,a,top.call(face[i]),top.call(face[i+1]),shade_)

# A face that looks at the sky, whichever way round its corners came.
static func up(forge,a: Vector3,b: Vector3,c: Vector3,tone: Color):
	if (b-a).cross(c-a).y<0:
		forge.triangle(a,c,b,tone)
	else:
		forge.triangle(a,b,c,tone)

# A wall between two points of the outline, in a few broken courses. It only
# ever leans back into the rock, never out over the floor.
static func wall(forge,e: Array,top: Callable,ground: Callable,tone: Color,lean: float,plan_:=WICKLESS):
	var a: Vector2 = e[0]
	var b: Vector2 = e[1]
	if a.distance_squared_to(b)<1e-6:
		return
	var along := (b-a).normalized()
	var into := Vector2(-along.y,along.x)
	var head_a: Vector3 = top.call(a)
	var head_b: Vector3 = top.call(b)
	var foot_a: float = ground.call(a)-.7
	var foot_b: float = ground.call(b)-.7
	# As many as its neighbours have, or daylight shows between them.
	const ROWS_UP := 4
	var out := Vector3(-into.x,.2,-into.y)
	var last := [Vector3(a.x,foot_a,a.y),Vector3(b.x,foot_b,b.y)]
	for r in range(1,ROWS_UP+1):
		var t := float(r)/ROWS_UP
		var now := [head_a,head_b]
		if r<ROWS_UP:
			var ends := [[a,foot_a,head_a.y],[b,foot_b,head_b.y]]
			for k in 2:
				var p: Vector2 = ends[k][0]
				# The same nudge from both walls that share a corner.
				var nudge := hashed(roundi(p.x*40)+r*7,roundi(p.y*40))
				var back := inward(p,plan_)*lean*nudge
				now[k] = Vector3(p.x+back.x,lerpf(ends[k][1],ends[k][2],t+(nudge-.5)*.18/ROWS_UP),p.y+back.y)
		var shade_ := tone.darkened(forge.rng.randf()*.16)
		forge.plate(last[0],last[1],now[1],now[0],out,shade_)
		last = now

# Which way the rock lies from a point on a wall.
static func inward(p: Vector2,plan_:=WICKLESS) -> Vector2:
	var s := shape(plan_)
	var f: PackedFloat32Array = s.solid
	var g := Vector2(sampled(f,p+Vector2(CELL,0))-sampled(f,p-Vector2(CELL,0)),sampled(f,p+Vector2(0,CELL))-sampled(f,p-Vector2(0,CELL)))
	return -g.normalized() if g.length_squared()>1e-9 else Vector2.ZERO

static func pillar(forge,foot: Vector3,wide: float,tall: float):
	var y := -.3
	var last := wide*1.35
	var lean := Vector3(hashed(int(foot.x*10),3)-.5,0,hashed(4,int(foot.z*10))-.5)*.22*tall
	var rows := ceili(tall/.42)
	for i in rows:
		var t := float(i+1)/rows
		var next: float = wide*lerpf(1.1,.16,pow(t,1.25))*forge.rng.randf_range(.85,1.12)
		if i==rows-1:
			next = .03
		var to := lerpf(-.3,tall,t)
		forge.stick(foot+lean*maxf(float(i)/rows,0)+Vector3(0,y,0),foot+lean*t+Vector3(0,to,0),last,next,Color(.98,.95,.92),8)
		last = next*1.06
		y = to
