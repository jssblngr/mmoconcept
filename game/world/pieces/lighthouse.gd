@tool
extends "res://world/pieces/stacked.gd"

# Pebblewick's lighthouse (0.62). Six floors one above the other: the hall,
# the store, the keeper's room, the glass room, the works and the gallery,
# which is out in the open. A stair winds up the wall and changes sides on
# every floor. Down the middle of them all goes a well, wider the lower it
# gets, so that whatever the glass on top lets in comes down to the hall.
#
# Round, so the plan (floor_plan.gd) is rings of short walls. Everything is
# made in code. A way is an angle in degrees from north, going round by east,
# as on a compass.
#
# What moves and shines (the glass, the light by day and by night) is
# lighthouse_view.gd's, which also draws the tower from afar.

const RISE := 4.6            # from one floor to the next
const GALLERY := 5
const HALF := 6.6            # the terrace it stands on, from its middle
const IN := [5.6,5.2,4.9,4.65,4.5]      # how wide each room is, from the middle
const WALL := .8
const ROUND := 6.35          # its wall at the foot, from the middle
const DECK := 6.12           # the gallery's edge
const RAIL := 5.9
const WELL := [0.0,1.7,1.4,1.1,.8]      # the hole in each floor
const DRUM := 1.7            # what the glass stands on
const WIDE := 1.6            # a stair, and how far it runs
const RUN := 4.6
const DOOR := 1.2
const STAIRS := [45.0,285.0]            # which side the even and the odd ones are on
# Firewood along the wall, on either side of the door: from, to, how high.
const PILES := [[200.0,254.0,2.0],[106.0,160.0,1.55]]
const TALL := RISE*GALLERY+4.9          # to the top of everything

const LIME := Color("e9dfc9")
const ROCK := Color("b3a58c")
const FLAG := Color("b9ac96")
const OAK_ := Color("8b6a4c")
const DEAL := Color("ad8a63")
const DARK_ := Color("55433a")
const IRON := Color("565a5c")
const BRASS_ := Color("cfa65a")
const GREEN := Color("7da596")          # old copper
const BLUE := Color("56818a")           # the door, once
const RED := Color("8c4035")
const SOOT := Color("25211e")
const RUST := Color("7a4a30")
const LINEN := Color("d9ccae")

# What a face is made of (lighthouse.gdshader).
const PLAIN := 0.0
const LIMED := 1.0
const STONE_ := 2.0
const WOOD := 3.0
const PANE := 4.0
const METAL := 5.0
const FLAGS := 6.0

static func way(degrees: float,out:=1.0) -> Vector2:       # east, north
	return Vector2(sin(deg_to_rad(degrees)),cos(deg_to_rad(degrees)))*out

static func spot(degrees: float,out: float,y:=0.0) -> Vector3:
	var p := way(degrees,out)
	return Vector3(p.x,y,-p.y)

# How far out the wall stands at a height.
static func girth(y: float) -> float:
	return 5.3+1.1*pow(clampf(1.0-y/(RISE*GALLERY),0.0,1.0),1.7)

# The stair from floor k to the next: [foot, head] east and north. It climbs
# against the clock, close along the wall.
static func flight(k: int) -> Array:
	var r: float = IN[mini(k+1,GALLERY-1)]
	var c := sqrt(r*r-RUN*RUN*.25)-WIDE*.5-.06
	var middle := way(STAIRS[k%2],c)
	var along := way(STAIRS[k%2]+90.0,RUN*.5)
	return [middle+along,middle-along]

static func ring(level: int,r: float,sides: int,thick: float,from:=0.0,to:=360.0) -> Array:
	var out := []
	for i in sides:
		var a := way(lerpf(from,to,float(i)/sides),r)
		var b := way(lerpf(from,to,float(i+1)/sides),r)
		out.append([level,snappedf(a.x,.001),snappedf(a.y,.001),snappedf(b.x,.001),snappedf(b.y,.001),thick])
	return out

func floor_plan() -> Dictionary:
	var stairs_ := []
	var walls := []
	for k in GALLERY:
		var f := flight(k)
		stairs_.append([k,snappedf(f[0].x,.001),snappedf(f[0].y,.001),snappedf(f[1].x,.001),snappedf(f[1].y,.001),WIDE])
		var r: float = IN[k]+.1
		if k==0:
			var gap := rad_to_deg(asin((DOOR+.1)/r))
			walls.append_array(ring(0,r,22,.1,180.0+gap,540.0-gap))
			for side in [-1.0,1.0]:
				walls.append([0,side*(DOOR+.1),-r+.1,side*(DOOR+.1),-6.35,.1])
		else:
			walls.append_array(ring(k,r,22,.1))
			walls.append_array(ring(k,WELL[k]+.06,10,.1))
	walls.append_array(ring(GALLERY,RAIL,26,.1))
	walls.append_array(ring(GALLERY,DRUM-.1,10,.1))
	walls.append_array(furniture())
	return {"half":[HALF,HALF],"rise":RISE,"bottom":0,"top":GALLERY,"open":GALLERY,"stairs":stairs_,"walls":walls}

# What stands about, as [floor, from, to, how thick], where nobody walks.
func furniture() -> Array:
	var out := []
	for item in [[0,232.0,5.0,292.0,5.0,.32],[0,318.0,4.95,336.0,4.95,.4],
			[1,196.0,4.35,222.0,4.35,.5],[1,106.0,4.45,106.0,4.45,.5],[1,126.0,4.55,152.0,4.55,.42],
			[2,160.0,4.05,188.0,4.05,.5],[2,340.0,4.0,341.0,4.0,.55],[2,118.0,3.75,118.0,3.75,.55],
			[3,152.0,3.95,196.0,3.95,.42],[3,104.0,4.0,128.0,4.0,.32],
			[4,152.0,3.45,178.0,3.45,.55],[4,336.0,3.7,336.0,3.7,.4],[4,214.0,3.6,214.0,3.6,.55]]:
		var a := way(item[1],item[2])
		var b := way(item[3],item[4])
		out.append([item[0],snappedf(a.x,.001),snappedf(a.y,.001),snappedf(b.x+(.02 if a==b else 0.0),.001),snappedf(b.y,.001),item[5]])
	return out

# The one step up to the terrace, all along its south side.
func ramps() -> Array:
	return [[Transform3D(Basis.IDENTITY,Vector3(0,-.16,HALF+.45)),Vector3(2.2,.45,.16)]]

# The wall from outside, with the door on the south side.
func automatic() -> Array:
	var out := []
	var gap := rad_to_deg(asin((DOOR+.1)/6.35))
	var last := way(180.0+gap,6.35)
	for i in range(1,25):
		var next := way(lerpf(180.0+gap,540.0-gap,i/24.0),6.35)
		row(out,Vector2(last.x,-last.y),Vector2(next.x,-next.y))
		last = next
	# And the wood stacked along it.
	for part in PILES:
		last = way(part[0]+1.5,6.80)
		for i in range(1,7):
			var next := way(lerpf(part[0]+1.5,part[1]-1.5,i/6.0),6.80)
			row(out,Vector2(last.x,-last.y),Vector2(next.x,-next.y))
			last = next
	return out

# ------------------------------------------------------------ who sees what

var look: ShaderMaterial       # the outside
var inside: ShaderMaterial     # and the room the viewer is in

func _ready():
	$Model.mesh = exterior()
	doors = [[Vector2(-DOOR*.5,6.0),Vector2(DOOR*.5,6.0)]]
	prepare_levels(Vector2(HALF,HALF),TALL,RISE)
	if not room:
		return
	# A landmark: it never goes with distance (prop.gd apply_lod).
	shell.visibility_range_end = 0
	look = skin()
	shell.material_override = look
	inside = skin()
	inside.set_shader_parameter("inside",1.0)
	room.material_override = inside

static func skin() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://art/lighthouse.gdshader")
	out.set_shader_parameter("grain",preload("res://world/grain.tres"))
	out.set_shader_parameter("top",TALL+1.0)
	return out

# Round, and only for whoever is in it. Someone behind it is seen through a
# hole in the wall about them instead (lighthouse.gdshader), so that a tower
# this high never goes away for a passer-by.
func within(local: Vector3,margin: float) -> bool:
	return Vector2(local.x,local.z).length()<6.35+margin

func hides(_local: Vector3,_margin: float) -> bool:
	return false

# Its rooms are shut in like any house's (walk_in.gd), but round, and the
# gallery isn't one of them. The rooms keep the light they are built with, so
# there is no roof to throw a shadow and no beams from the windows: the one
# beam here is the glass's.
func enclose():
	curtain = MeshInstance3D.new()
	curtain.name = "_Curtain"
	curtain.mesh = QuadMesh.new()
	curtain.mesh.size = Vector2(2,2)
	curtain.custom_aabb = AABB(Vector3.ONE*-200,Vector3.ONE*400)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit = global_basis.x.length()
	curtain.material_override = made("res://world/pieces/house_curtain.gdshader",{"to_house":Projection(global_transform.affine_inverse()),"inside":extent,"ring":ROUND,"unit":unit,"doors":ends(),"door_count":doors.size(),"street":Vector2(STREET[0],STREET[1]),"level":outside()})
	curtain.material_override.render_priority = 127
	curtain.visible = false
	add_child(curtain)

func light_from(storey: int):
	curtain.material_override.set_shader_parameter("base",maxi(storey,0)*spacing)

func holds(at: Vector3) -> bool:
	var p := to_local(at)
	return Vector2(p.x,p.z).length()<ROUND+.2

func way_in(p: Vector2) -> float:
	return to_door(p) if p.length()<ROUND else -to_door(p)

# Out on the stair to the gallery the dark lifts, once the stair is half done.
func close_in(p: Vector2):
	var open := ajar()
	var sky := smoothstep(GALLERY-.5,GALLERY-.1,climbed()/spacing)
	amount = reveal*maxf(smoothstep(NEAR_DOOR[0],NEAR_DOOR[1],way_in(p)),1.0-open)*(1.0-sky)
	curtain.visible = amount>0
	if inside:
		inside.set_shader_parameter("shut",amount)
	curtain.material_override.set_shader_parameter("amount",amount)
	curtain.material_override.set_shader_parameter("ajar",open)
	curtain.material_override.set_shader_parameter("feet",climbed()/unit)
	clear_view(amount>=1.0)
	if amount>0:
		stream.house = self
	elif is_same(stream.house,self):
		stream.house = null

func on_porch(local: Vector3,margin: float) -> bool:
	return absf(local.x)<1.5+margin and local.z>5.0 and local.z<7.4+margin

func _process(dt: float):
	super(dt)
	if not look:
		return
	var p: Vector2 = stream.steps_in()
	var level: int = stream.focus_storey() if opened else 0
	var feet := Vector3(p.x,stream.map.height(p,level),-p.y)
	look.set_shader_parameter("feet",feet)
	inside.set_shader_parameter("feet",feet)
	var out := to_local(feet)
	# At the rail the glass is behind you, and lowered out of the view.
	inside.set_shader_parameter("lowered",lowered(level,Vector2(out.x,out.z).length()))
	var glow: float = stream.coast.lamps.dark if stream.get("coast") and stream.coast.get("lamps") else 0.0
	look.set_shader_parameter("lit",glow)
	inside.set_shader_parameter("lit",glow)

static func lowered(level: int,out: float) -> float:
	return smoothstep(3.7,4.3,out) if level==GALLERY else 0.0

# ------------------------------------------------------------ making things

var rng := RandomNumberGenerator.new()

func begin(seed_: int):
	start_mesh()
	rng.seed = seed_

func corner(p: Vector3,n: Vector3,uv: Vector2,tone: Color,kind: float):
	batch.set_color(tone)
	batch.set_normal(n)
	batch.set_uv(uv)
	batch.set_uv2(Vector2(kind,0))
	batch.add_vertex(p)

# a, b, c, d round the face as seen from the side it looks to, against the clock.
func face(p: Array,n: Array,uv: Array,tone: Color,kind: float):
	for i in [0,2,1,0,3,2]:
		corner(p[i],n[i],uv[i],tone,kind)

func shade(tone: Color,most:=.10) -> Color:
	return tone.darkened(rng.randf()*most)

# A box about its middle. The grain runs along its longest side.
func block(at: Vector3,size: Vector3,tone: Color,kind:=PLAIN,turn:=Basis.IDENTITY,vary:=.10):
	var lot := Vector2(rng.randf(),rng.randf())*19.0
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for way_ in [-1.0,1.0]:
			var n := Vector3.ZERO
			n[axis] = way_
			var points := []
			var uvs := []
			for q in [[-1,-1],[1,-1],[1,1],[-1,1]] if way_>0 else [[-1,-1],[-1,1],[1,1],[1,-1]]:
				var p := Vector3.ZERO
				p[axis] = way_*size[axis]*.5
				p[u] = q[0]*size[u]*.5
				p[v] = q[1]*size[v]*.5
				points.append(at+turn*p)
				var flat_ := Vector2(p[u],p[v]) if size[u]>=size[v] else Vector2(p[v],p[u])
				uvs.append(flat_+lot)
			var m := turn*n
			face(points,[m,m,m,m],uvs,shade(tone,vary),kind)

# Part of a wall going round, from one height to another. out -1 looks inward.
func curve(r0: float,r1: float,y0: float,y1: float,from: float,to: float,tone: Color,kind: float,out:=1.0,step:=7.5,vary:=.0):
	var n := maxi(1,ceili(absf(to-from)/step))
	var lean := (r0-r1)/maxf(y1-y0,.001)
	for i in n:
		var a := lerpf(from,to,float(i)/n)
		var b := lerpf(from,to,float(i+1)/n)
		var na := (spot(a,1.0)+Vector3.UP*lean).normalized()*out
		var nb := (spot(b,1.0)+Vector3.UP*lean).normalized()*out
		var ua := deg_to_rad(a)*r0
		var ub := deg_to_rad(b)*r0
		var p := [spot(b,r0,y0),spot(a,r0,y0),spot(a,r1,y1),spot(b,r1,y1)]
		var m := [nb,na,na,nb]
		var uv := [Vector2(ub,y0),Vector2(ua,y0),Vector2(ua,y1),Vector2(ub,y1)]
		if out<0:
			p.reverse(); m.reverse(); uv.reverse()
		face(p,m,uv,shade(tone,vary),kind)

# A flat ring, or part of one.
func flat(r0: float,r1: float,y: float,from: float,to: float,tone: Color,kind: float,up:=1.0,step:=7.5,vary:=.0):
	var n := maxi(1,ceili(absf(to-from)/step))
	for i in n:
		var a := lerpf(from,to,float(i)/n)
		var b := lerpf(from,to,float(i+1)/n)
		var p := [spot(a,r0,y),spot(b,r0,y),spot(b,r1,y),spot(a,r1,y)]
		var uv := p.map(func(q): return Vector2(q.x,q.z))
		if up<0:
			p.reverse(); uv.reverse()
		var m := Vector3.UP*up
		face(p,[m,m,m,m],uv,shade(tone,vary),kind)

# A ring with a square section: a kerb, a hoop, a wall with its top.
func hoop(r0: float,r1: float,y0: float,y1: float,tone: Color,kind: float,from:=0.0,to:=360.0,step:=7.5,vary:=.0):
	curve(r1,r1,y0,y1,from,to,tone,kind,1.0,step,vary)
	curve(r0,r0,y0,y1,from,to,tone,kind,-1.0,step,vary)
	flat(r0,r1,y1,from,to,tone,kind,1.0,step,vary)
	flat(r0,r1,y0,from,to,tone,kind,-1.0,step,vary)
	if to-from<359.0:
		for end in [[from,-1.0],[to,1.0]]:
			var side := spot(end[0]+90.0,end[1])
			var p := [spot(end[0],r0,y0),spot(end[0],r1,y0),spot(end[0],r1,y1),spot(end[0],r0,y1)]
			if end[1]>0:
				p.reverse()
			face(p,[side,side,side,side],[Vector2(r0,y0),Vector2(r1,y0),Vector2(r1,y1),Vector2(r0,y1)],tone,kind)

# A round bar from a to b.
func rod(a: Vector3,b: Vector3,ra: float,rb: float,tone: Color,kind:=METAL,sides:=6):
	var along := (b-a).normalized()
	var side := along.cross(Vector3.RIGHT if absf(along.x)<.8 else Vector3.UP).normalized()
	var other := along.cross(side)
	var length := a.distance_to(b)
	for i in sides:
		var p := side*cos(i*TAU/sides)+other*sin(i*TAU/sides)
		var q := side*cos((i+1)*TAU/sides)+other*sin((i+1)*TAU/sides)
		face([a+q*ra,a+p*ra,b+p*rb,b+q*rb],[q,p,p,q],[Vector2(0,1),Vector2(0,0),Vector2(length,0),Vector2(length,1)],shade(tone,.08),kind)

func loop(r: float,y: float,thick: float,tone: Color,kind:=METAL,sides:=36):
	for i in sides:
		rod(spot(i*360.0/sides,r,y),spot((i+1)*360.0/sides,r,y),thick,thick,tone,kind,5)

# A tub, a drum, a pot: upright and round, with its lid.
func tub(at: Vector3,r0: float,r1: float,h: float,tone: Color,kind:=WOOD,sides:=10):
	for i in sides:
		var a := i*360.0/sides
		var b := (i+1)*360.0/sides
		var tilt := Vector3.UP*(r0-r1)/maxf(h,.01)
		var na := (spot(a,1.0)+tilt).normalized()
		var nb := (spot(b,1.0)+tilt).normalized()
		var lot := rng.randf()*9.0
		face([at+spot(a,r0),at+spot(b,r0),at+spot(b,r1,h),at+spot(a,r1,h)].map(func(p): return p),[na,nb,nb,na],
			[Vector2(0,lot),Vector2(0,lot+.3),Vector2(h,lot+.3),Vector2(h,lot)],shade(tone,.12),kind)
		var up := Vector3.UP
		for tri in [[at+Vector3.UP*h,at+spot(b,r1,h),at+spot(a,r1,h)]]:
			for p in tri:
				corner(p,up,Vector2(p.x,p.z),tone.lightened(.05),kind)

func barrel(at: Vector3,size:=1.0,tone:=OAK_):
	tub(at,.27*size,.35*size,.45*size,tone)
	tub(at+Vector3.UP*.45*size,.35*size,.28*size,.45*size,tone)
	for y in [.12,.45,.78]:
		var r: float = lerpf(.36,.30,absf(y-.45)/.4)*size
		for i in 10:
			rod(at+spot(i*36.0,r,y*size),at+spot(i*36.0+36.0,r,y*size),.022,.022,IRON,METAL,4)

# Boards laid across a round floor, with the well and the stair left open.
func boards(r: float,y: float,holes: Array,tones: Array,wide:=.34,kind:=WOOD,turn:=0.0):
	var rim := PackedVector2Array()
	for i in 48:
		rim.append(Vector2.from_angle(i*TAU/48)*r)
	var n := ceili(2*r/wide)
	for i in n:
		var z := -r+i*wide
		var strip := PackedVector2Array([Vector2(-r,z),Vector2(r,z),Vector2(r,z+wide-.012),Vector2(-r,z+wide-.012)])
		var spun := PackedVector2Array()
		for p in strip:
			spun.append(p.rotated(turn))
		var parts: Array = Geometry2D.intersect_polygons(rim,spun)
		for hole in holes:
			var left := []
			for part in parts:
				left.append_array(open_up(part,hole))
			parts = left
		var tone: Color = shade(tones[i%tones.size()],.12)
		var lot := rng.randf()*17.0
		for part in parts:
			var order := Geometry2D.triangulate_polygon(part)
			for k in range(0,order.size(),3):
				var tri := [part[order[k]],part[order[k+1]],part[order[k+2]]]
				if (tri[1]-tri[0]).cross(tri[2]-tri[0])<0:
					tri.reverse()
				for p in tri:
					var flat_: Vector2 = p.rotated(-turn)
					corner(Vector3(p.x,y,p.y),Vector3.UP,Vector2(flat_.x+lot,flat_.y),tone,kind)

# A shape with a hole in it can't be cut into triangles, so where the hole lies
# wholly inside the board is halved there first.
func open_up(part: PackedVector2Array,hole: PackedVector2Array) -> Array:
	var cut := Geometry2D.clip_polygons(part,hole)
	if cut.size()==2 and (Geometry2D.is_polygon_clockwise(cut[0])!=Geometry2D.is_polygon_clockwise(cut[1])):
		var middle := Vector2.ZERO
		for p in hole:
			middle += p/hole.size()
		var far := 40.0
		var out := []
		for half in [[Vector2(-far,-far),Vector2(middle.x,-far),Vector2(middle.x,far),Vector2(-far,far)],
				[Vector2(middle.x,-far),Vector2(far,-far),Vector2(far,far),Vector2(middle.x,far)]]:
			for piece in Geometry2D.intersect_polygons(part,PackedVector2Array(half)):
				out.append_array(Geometry2D.clip_polygons(piece,hole))
		return out
	return cut

func round_hole(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		out.append(Vector2.from_angle(i*TAU/24)*r)
	return out

# The opening over a stair, in the mesh's own x and z.
func stair_hole(k: int) -> PackedVector2Array:
	var f := flight(k)
	var side: Vector2 = (f[1]-f[0]).normalized().orthogonal()*WIDE*.5
	var out := PackedVector2Array()
	for p in [f[0]+side,f[1]+side,f[1]-side,f[0]-side]:
		out.append(Vector2(p.x,-p.y))
	return out

# ------------------------------------------------------------ the outside

# It takes about 50 ms and comes out the same every time, so the game makes it
# once, as the world opens (lighthouse_view.gd), and its tile finds it ready.
static var _outside: ArrayMesh

func exterior() -> ArrayMesh:
	if _outside and not Engine.is_editor_hint():
		return _outside
	begin(61)
	walls_from(RISE*GALLERY)
	door()
	gallery()
	lantern()
	_outside = finish_mesh()
	return _outside

# The terrace, the foot and the wall as far up as asked, with its windows.
func walls_from(height: float,walls:=true):
	terrace()
	for part in PILES:
		firewood(part[0],part[1],6.54,7.08,0.0,part[2])
	# This morning's, not stacked yet, on the corner nearest the chopping block.
	for i in 9:
		var lies := Vector3(-5.75+rng.randf_range(-.55,.55),.10+(.17 if i>5 else 0.0),5.85+rng.randf_range(-.45,.45))
		var along := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*.25
		billet(lies-along,lies+along,rng.randf_range(.085,.105))
	if not walls:
		return
	hoop(5.4,6.52,0,.72,ROCK,STONE_,180+13.5,540-13.5,7.5,.08)
	var rows := ceili(height/1.15)
	for i in rows:
		var y0 := height*i/rows
		var y1 := height*(i+1)/rows
		curve(girth(y0),girth(y1),y0,y1,0,360,LIME,LIMED,1.0,7.5)
	# Once somebody painted a band round it, the colour of butter.
	for band in [[10.3,12.6]]:
		if height>=band[1]:
			curve(girth(band[0])+.012,girth(band[1])+.012,band[0],band[1],0,360,Color("d9b36a"),LIMED)
	for k in GALLERY:
		var y: float = k*RISE+2.0
		if y+1.2>height:
			break
		for a in windows(k):
			window_(a,girth(y),y)

static func windows(k: int) -> Array:
	return [[118.0,236.0],[96.0,158.0,262.0],[136.0,210.0,350.0],[100.0,172.0,244.0],[130.0,196.0,20.0]][k]

func turned(degrees: float) -> Basis:
	return Basis(Vector3.UP,PI-deg_to_rad(degrees))        # its z looks out that way

func window_(degrees: float,r: float,y: float,out:=1.0):
	var turn := turned(degrees)
	var at := spot(degrees,r,y)
	if out<0:
		turn = turn*Basis(Vector3.UP,PI)
	var put := func(x: float,h: float,z: float) -> Vector3: return at+turn*Vector3(x,h,z)
	block(put.call(0,0,.02),Vector3(.62,1.05,.10),Color("2b3438"),PANE,turn,0)
	for s in [-1,1]:
		block(put.call(s*.42,0,.03),Vector3(.22,1.25,.26),ROCK.lightened(.12),PLAIN,turn)
	block(put.call(0,.70,.04),Vector3(1.08,.24,.28),ROCK.lightened(.14),PLAIN,turn)
	block(put.call(0,-.66,.08),Vector3(1.16,.16,.40),ROCK.lightened(.08),PLAIN,turn)
	block(put.call(0,0,.09),Vector3(.06,1.05,.05),OAK_,WOOD,turn)
	block(put.call(0,.10,.09),Vector3(.62,.06,.05),OAK_,WOOD,turn)

# Broad worn flags, a little above the turf, with a step to the south.
func terrace():
	var s := HALF
	for side in 4:
		var turn := Basis(Vector3.UP,side*PI*.5)
		for i in 9:
			var x := lerpf(-s,s,(i+.5)/9)
			block(turn*Vector3(x,-.42,s-.2),Vector3(2*s/9-.03,.84,.46),ROCK,PLAIN,turn)
	var p := [Vector3(-s,0,s),Vector3(s,0,s),Vector3(s,0,-s),Vector3(-s,0,-s)]
	face(p,[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],p.map(func(q): return Vector2(q.x,q.z)),FLAG,FLAGS)
	for i in 4:
		block(Vector3((i-1.5)*1.08,-.22,s+.42),Vector3(1.05,.30,.86),ROCK.lightened(.05),PLAIN,Basis(Vector3.UP,(rng.randf()-.5)*.03))

func door():
	var r := 6.38
	# Two leaves under a round arch, a lamp beside them.
	for s in [-1,1]:
		for i in 3:
			block(Vector3(s*(.19+i*.36),1.28,r-.02),Vector3(.34,2.5-.16*i,.12),BLUE,WOOD)
		for y in [.55,1.75]:
			block(Vector3(s*.56,y,r+.06),Vector3(1.0,.10,.05),IRON,METAL)
		for i in 5:
			block(Vector3(s*1.32,.26+i*.44,r+.06),Vector3(.38+.08*(i%2),.42,.36),ROCK.lightened(.10),PLAIN)
		block(Vector3(s*.12,1.2,r+.10),Vector3(.06,.22,.06),BRASS_,METAL)
	for i in 9:
		var a := lerpf(-84,84,i/8.0)
		var turn := Basis(Vector3.BACK,-deg_to_rad(a))
		block(Vector3(0,2.1,r+.07)+turn*Vector3(0,1.30,0),Vector3(.46,.44,.38),ROCK.lightened(.12 if i%2 else .04),PLAIN,turn)
	block(Vector3(0,2.62,r-.03),Vector3(1.7,.5,.10),BLUE.darkened(.2),WOOD)
	block(Vector3(1.86,2.35,r+.12),Vector3(.07,.07,.5),IRON,METAL)
	block(Vector3(1.86,2.05,r+.32),Vector3(.24,.36,.24),Color("ffcf86"),PANE)
	block(Vector3(1.86,2.27,r+.32),Vector3(.32,.07,.32),IRON,METAL)

# Brackets, boards and a rail. Out in the open, so it is part of the view from
# below and the floor of the last storey.
func gallery():
	var y := RISE*GALLERY
	for i in 18:
		var a := i*20.0+10.0
		var turn := turned(a)
		block(spot(a,5.62,y-.62),Vector3(.30,.50,.62),ROCK.lightened(.10),PLAIN,turn)
		block(spot(a,5.40,y-1.10),Vector3(.26,.50,.30),ROCK.lightened(.04),PLAIN,turn)
	hoop(5.0,DECK,y-.36,y-.02,ROCK.lightened(.16),PLAIN,0,360,10.0,.10)
	for i in 24:
		var a := i*15.0
		rod(spot(a,RAIL+.08,y),spot(a,RAIL+.08,y+1.08),.035,.03,IRON,METAL,5)
	loop(RAIL+.08,y+1.08,.045,IRON,METAL,48)
	loop(RAIL+.08,y+.56,.026,IRON,METAL,48)
	deck_boards(y)

func deck_boards(y: float):
	boards(DECK-.03,y,[stair_hole(GALLERY-1),round_hole(WELL[GALLERY-1])],[Color("b3a78f"),Color("beb29a"),Color("a89c85")],.30,WOOD,.5)
	# The brass ring let into them all round the glass, bright from feet.
	flat(2.62,2.80,y+.012,STAIRS[0]+44.0,STAIRS[0]+360.0-44.0,BRASS_,METAL,1.0,5.0,.06)

# The drum, the cage and the open cap. A cap like any other's from below. Only
# from above can you see that there is nothing in the middle of it.
func lantern():
	var y := RISE*GALLERY
	hoop(DRUM-.22,DRUM,y,y+1.05,LIME.darkened(.05),LIMED,0,360,12.0)
	hoop(DRUM-.30,DRUM+.07,y+1.05,y+1.17,BRASS_,METAL,0,360,12.0)
	for i in 8:
		var a := i*45.0+22.5
		rod(spot(a,DRUM-.06,y+1.1),spot(a,DRUM-.06,y+3.35),.045,.04,IRON,METAL,6)
	loop(DRUM-.06,y+3.35,.06,IRON,METAL,24)
	loop(DRUM-.06,y+2.2,.022,IRON,METAL,24)
	curve(2.22,1.72,y+3.28,y+3.62,0,360,GREEN,PLAIN,1.0,15.0,.10)
	curve(1.72,1.16,y+3.62,y+4.22,0,360,GREEN.darkened(.05),PLAIN,1.0,15.0,.10)
	# Inside it is black yet, from the fire there used to be.
	curve(1.16,1.72,y+4.20,y+3.60,0,360,SOOT,PLAIN,-1.0,15.0,.2)
	curve(1.72,2.22,y+3.60,y+3.26,0,360,SOOT,PLAIN,-1.0,15.0,.2)
	loop(1.16,y+4.22,.06,BRASS_,METAL,20)
	for i in 8:
		rod(spot(i*45.0+22.5,2.24,y+3.29),spot(i*45.0+22.5,1.17,y+4.25),.03,.03,GREEN.lightened(.15),PLAIN,4)
	# What is left of a weathercock.
	rod(spot(22.5,1.16,y+4.2),spot(22.5,1.16,y+5.3),.03,.02,IRON,METAL,5)
	block(spot(22.5,1.16,y+5.35),Vector3(.34,.34,.04),BRASS_,METAL,turned(150.0)*Basis(Vector3.BACK,PI*.25),0)

# ------------------------------------------------------------ the rooms

func floor_mesh(level: int) -> ArrayMesh:
	return super(clampi(level,0,GALLERY))

func build_level(level: int) -> ArrayMesh:
	begin(610+level)
	var y := RISE*level
	if level==0:
		walls_from(0,false)
	else:
		walls_from(y)
		door()
	if level==GALLERY:
		below(level)
		gallery()
		lantern()
		stair(level-1)
		return finish_mesh()
	var r: float = IN[level]
	var holes := []
	if level>0:
		holes = [stair_hole(level-1),round_hole(WELL[level])]
		below(level)
		boards(r+.02,y,holes,[DEAL,DEAL.darkened(.08),DEAL.lightened(.06)] if level!=3 else [Color("8c8378"),Color("968c7f"),Color("837b71")],.34,WOOD,[.0,.0,.9,.35,1.3][level])
		stair(level-1)
		mouth(level)
	round_wall(level,r,y)
	stair(level)
	[hall,store,home_,glass_room,works][level].call(y,r)
	return finish_mesh()

# What is seen down the well and the stairs: the floor of the room below, in the
# dark of it.
func below(level: int):
	var y := RISE*(level-1)
	var r: float = IN[level-1]
	flat(0,r,y+.02,0,360,[FLAG,DEAL,DEAL,Color("8c8378"),DEAL][level-1].darkened(.55),FLAGS if level==1 else WOOD,1.0,15.0,.05)
	if level==1:
		flat(0,2.12,y+.03,0,360,Color("d9cdb2").darkened(.4),PLAIN,1.0,15.0,.03)
	else:
		flat(0,WELL[level-1],y+.03,0,360,Color("171310"),PLAIN,1.0,15.0)
	curve(r,r,y,y+RISE-.3,0,360,LIME.darkened(.6),LIMED,-1.0,15.0)

# The room's wall: high behind, and only a kerb on the side of the viewer.
func round_wall(level: int,r: float,y: float):
	var gap := rad_to_deg(asin(DOOR/r)) if level==0 else 0.0
	var edge := girth(y)+.015
	# The old fire has blackened what is nearest the top.
	var lime := LIME.darkened([0.0,0.0,.04,.12,.28][level])
	for part in [[236.0,436.0,2.75],[180.0+gap,236.0,.5],[76.0,180.0-gap,.5]]:
		var from: float = part[0]
		var to: float = part[1]
		var high: float = part[2]
		curve(r,r,y,y+high,from,to,lime,LIMED,-1.0,6.0)
		flat(r,edge,y+high,from,to,ROCK.lightened(.05),STONE_,1.0,6.0,.05)
		curve(edge,edge,y-.05,y+high,from,to,LIME,LIMED,1.0,6.0)
	for end in [236.0,76.0]:
		var side := spot(end+90.0,-1.0 if end>200 else 1.0)
		var p := [spot(end,r,y+.5),spot(end,edge,y+.5),spot(end,edge,y+2.75),spot(end,r,y+2.75)]
		if end<200:
			p.reverse()
		face(p,[side,side,side,side],[Vector2(0,y),Vector2(WALL,y),Vector2(WALL,y+2.2),Vector2(0,y+2.2)],ROCK,STONE_)
	# A dark skirting ties floor and wall together.
	curve(r-.03,r-.03,y,y+.16,236,436,DARK_,WOOD,-1.0,6.0)
	for a in windows(level)+[312.0,356.0]:
		if a>240 or a<70:
			window_(a,r-.02,y+1.65,-1.0)

# A stair of thick treads on two strings, with a rope for a rail.
func stair(k: int):
	var f := flight(k)
	var y := RISE*k
	var foot := Vector3(f[0].x,y,-f[0].y)
	var head := Vector3(f[1].x,y+RISE,-f[1].y)
	var run := Vector3(head.x-foot.x,0,head.z-foot.z)
	var turn := Basis(Vector3.UP,atan2(run.x,run.z))
	var n := 17
	for i in n:
		var t := (i+.5)/n
		var at := foot.lerp(head,t)
		block(at+Vector3.UP*(RISE/n*.5-.05),Vector3(WIDE,.09,RUN/n+.10),DEAL.lightened(.04),WOOD,turn,.14)
		block(at+Vector3.UP*(-.10)+turn*Vector3(0,0,-RUN/n*.5),Vector3(WIDE-.1,RISE/n,.04),OAK_.darkened(.25),WOOD,turn)
		# Worn pale in the middle by forty years of somebody with an armful.
		block(at+Vector3.UP*(RISE/n*.5-.004)+turn*Vector3((rng.randf()-.5)*.10,0,-.03),Vector3(.66,.012,RUN/n*.80),DEAL.lightened(.19),WOOD,turn,.10)
	var slope := Basis(turn.x,-atan2(RISE,RUN))*turn
	for s in [-1,1]:
		var side: Vector3 = turn*Vector3(s*WIDE*.5,0,0)
		block((foot+head)*.5+side+Vector3.UP*.02,Vector3(.09,.36,Vector2(RUN,RISE).length()),OAK_,WOOD,slope)
		for i in 5:
			var p := foot.lerp(head,(i+.02)/4.0*.98)+side
			block(p+Vector3.UP*.50,Vector3(.10,1.0,.10),OAK_.darkened(.12),WOOD,turn)
		for i in 4:
			var a := foot.lerp(head,i/4.0*.98+.005)+side+Vector3.UP*.94
			var b := foot.lerp(head,(i+1)/4.0*.98+.005)+side+Vector3.UP*.94
			var low := (a+b)*.5-Vector3.UP*.10
			rod(a,low,.03,.03,LINEN.darkened(.25),PLAIN,5)
			rod(low,b,.03,.03,LINEN.darkened(.25),PLAIN,5)

# The kerb and rail round the well, and the lip where the stair comes up.
func mouth(level: int):
	var y := RISE*level
	var r: float = WELL[level]
	hoop(r-.02,r+.14,y-.3,y+.16,ROCK.lightened(.15),PLAIN,0,360,15.0,.08)
	for i in 8:
		rod(spot(i*45.0,r+.06,y+.1),spot(i*45.0,r+.06,y+.92),.03,.03,IRON,METAL,5)
	loop(r+.06,y+.92,.035,BRASS_,METAL,24)
	loop(r+.06,y+.52,.02,IRON,METAL,24)
	for hole in [stair_hole(level-1)]:
		for i in 4:
			var a: Vector2 = hole[i]
			var b: Vector2 = hole[(i+1)%4]
			var m := (a+b)*.5
			block(Vector3(m.x,y-.12,m.y),Vector3(.10,.26,a.distance_to(b)+.1),OAK_.darkened(.2),WOOD,Basis(Vector3.UP,atan2(b.x-a.x,b.y-a.y)))

func shelf(a: float,r: float,y: float,long: float,tone:=OAK_):
	block(spot(a,r-.20,y),Vector3(long,.07,.36),tone,WOOD,turned(a))

# The hall. Old flags, and a pale round in the middle, worn smooth, with brass
# let into it. Nobody remembers what for.
func hall(y: float,r: float):
	flat(2.12,r+.02,y+.006,0,360,FLAG.darkened(.12),FLAGS,1.0,7.5)
	flat(0,2.12,y+.012,0,360,Color("9d8f74"),PLAIN,1.0,7.5,.03)
	hoop(2.06,2.14,y,y+.022,BRASS_,METAL,0,360,7.5,.08)
	var last := Vector3.INF
	for i in 49:
		var p := eight(i/48.0)
		var here := Vector3(p.x,y+.020,-p.y)
		if last.is_finite():
			var m := (last+here)*.5
			block(m,Vector3(.045,.012,last.distance_to(here)+.03),BRASS_,METAL,Basis(Vector3.UP,atan2(here.x-last.x,here.z-last.z)),.05)
		last = here
	block(Vector3(0,y+.016,0),Vector3(.035,.012,4.1),BRASS_.darkened(.1),METAL)
	for i in 7:
		block(Vector3(0,y+.018,(i-3)*.58),Vector3(.24,.012,.035),BRASS_.darkened(.1),METAL)
	# A bench, boots under it, and hooks with somebody's coat.
	for a in [244.0,262.0,280.0]:
		var turn := turned(a)
		block(spot(a,5.05,y+.48),Vector3(1.66,.08,.46),OAK_.lightened(.08),WOOD,turn)
		for s in [-1,1]:
			block(spot(a,5.05,y+.22)+turn*Vector3(s*.6,0,0),Vector3(.09,.44,.38),OAK_.darkened(.2),WOOD,turn)
	for a in [252.0,254.5]:
		block(spot(a,4.95,y+.14),Vector3(.13,.28,.30),DARK_,PLAIN,turned(a))
	block(spot(268.0,r-.06,y+1.95),Vector3(2.4,.12,.06),OAK_,WOOD,turned(268.0))
	for i in 5:
		block(spot(258.0+i*5.0,r-.12,y+1.90),Vector3(.04,.10,.14),BRASS_,METAL,turned(258.0+i*5.0))
	coat(263.0,r-.17,y+1.86,Color("6b5a34"))
	coat(273.0,r-.17,y+1.86,Color("38545c"))
	barrel(spot(321.0,4.95,y),1.05)
	barrel(spot(329.0,5.0,y),.9,DEAL)
	tub(spot(335.5,4.9,y),.24,.28,.34,DEAL)
	coil(spot(300.0,5.05,y),.34)
	lamp(300.0,r,y+2.05)

func coat(a: float,r: float,y: float,tone: Color):
	var turn := turned(a)
	block(spot(a,r,y-.34),Vector3(.46,.62,.16),tone,PLAIN,turn)
	block(spot(a,r,y-.80),Vector3(.60,.44,.19),tone.darkened(.10),PLAIN,turn)
	for s in [-1,1]:
		block(spot(a,r,y-.42)+turn*Vector3(s*.29,0,.02),Vector3(.13,.66,.14),tone.darkened(.06),PLAIN,turn)

func coil(at: Vector3,r: float):
	for k in 4:
		for i in 12:
			rod(at+spot(i*30.0,r-.02*k,.05+k*.075),at+spot(i*30.0+30.0,r-.02*k,.05+k*.075),.045,.045,LINEN.darkened(.18+.05*(k%2)),PLAIN,4)

func lamp(a: float,r: float,y: float):
	var turn := turned(a)
	block(spot(a,r-.16,y+.22),Vector3(.05,.05,.32),IRON,METAL,turn)
	block(spot(a,r-.30,y),Vector3(.20,.30,.20),Color("ffcf86"),PANE,turn,0)
	block(spot(a,r-.30,y+.18),Vector3(.27,.06,.27),IRON,METAL,turn)

# Split logs in rows along a round wall, highest in the middle, with their cut
# ends out (out 1) or into the room (-1). For the day the new lamp goes wrong.
func firewood(from: float,to: float,r0: float,r1: float,y: float,high: float,out:=1.0):
	var each := rad_to_deg(.215/r1)
	var face_r := r1 if out>0 else r0
	for j in ceili(high/.175):
		var a := from+each*(.5 if j%2 else 0.0)
		while a<=to:
			var along := (a-from)/(to-from)
			if j*.175<high*pow(sin(PI*clampf(along,0.0,1.0)),.42)+(rng.randf()-.5)*.12:
				var tone: Color = shade([OAK_.lightened(.12),DEAL,OAK_,Color("a8937a")][rng.randi()%4],.18)
				var thick := rng.randf_range(.082,.104)
				var turn := a+(rng.randf()-.5)*1.2
				var poke := rng.randf()*.07*out
				var middle := y+.10+j*.175
				timber(spot(turn,r0,middle),spot(turn,r1,middle),thick,tone)
				# The cut end, paler.
				var end := spot(turn,face_r+poke,middle)
				var side := turned(turn)
				var cut := Color("cdb084").darkened(rng.randf()*.22)
				if poke*out>0:
					timber(spot(turn,face_r-.02*out,middle),end,thick,tone)
				var n := spot(turn,out)
				for i in 6:
					var p := side*Vector3(cos(i*TAU/6),sin(i*TAU/6),0)*thick
					var q := side*Vector3(cos((i+1)*TAU/6),sin((i+1)*TAU/6),0)*thick
					for v in ([end,end+q,end+p] if out>0 else [end,end+p,end+q]):
						corner(v,n,Vector2((v-end).x,(v-end).y)*3.0,cut,PLAIN)
			a += each

# A round log from a to b, seen from outside. (bar's faces look inward, which
# doesn't show on a rail, and is how the ironwork came to be so dark.)
func timber(a: Vector3,b: Vector3,thick: float,tone: Color):
	var side := Basis.looking_at((b-a).normalized())
	var length := a.distance_to(b)
	var lot := rng.randf()*9.0
	for i in 6:
		var p := side*Vector3(cos(i*TAU/6),sin(i*TAU/6),0)
		var q := side*Vector3(cos((i+1)*TAU/6),sin((i+1)*TAU/6),0)
		face([a+q*thick,a+p*thick,b+p*thick,b+q*thick],[q,p,p,q],[Vector2(0,lot),Vector2(0,lot+.1),Vector2(length,lot+.1),Vector2(length,lot)],shade(tone,.08),WOOD)

# One split log, with both its cut ends.
func billet(a: Vector3,b: Vector3,thick: float):
	timber(a,b,thick,shade([OAK_.lightened(.12),DEAL,OAK_][rng.randi()%3],.18))
	var side := Basis.looking_at((b-a).normalized())
	for end in [[a,1.0],[b,-1.0]]:
		var cut := Color("cdb084").darkened(rng.randf()*.22)
		for i in 6:
			var p: Vector3 = end[0]+side*Vector3(cos(i*TAU/6),sin(i*TAU/6),0)*thick
			var q: Vector3 = end[0]+side*Vector3(cos((i+1)*TAU/6),sin((i+1)*TAU/6),0)*thick
			for v in ([end[0],q,p] if end[1]>0 else [end[0],p,q]):
				corner(v,side.z*end[1],Vector2.ZERO,cut,PLAIN)

# One barrel of lamp oil, full, and everything that gets put upstairs.
func store(y: float,_r: float):
	for i in 3:
		var a := 197.0+i*12.0
		block(spot(a,4.35,y+.40),Vector3(.82,.80,.76),[OAK_,DEAL,OAK_][i],WOOD,turned(a+i*3))
		for s in [-1,1]:
			block(spot(a,4.35,y+.40)+turned(a+i*3)*Vector3(s*.30,0,0),Vector3(.07,.84,.80),DARK_,WOOD,turned(a+i*3))
	block(spot(203.0,4.4,y+1.06),Vector3(.70,.52,.60),DEAL.darkened(.1),WOOD,turned(196.0))
	barrel(spot(106.0,4.45,y),1.3,Color("7d5c40"))
	block(spot(106.0,4.45,y+1.19),Vector3(.34,.03,.34),Color("cdc4b1"),PLAIN,Basis(Vector3.UP,.4))       # dust
	firewood(124.0,154.0,4.74,5.16,y,1.35,-1.0)
	coil(spot(166.0,4.4,y),.34)
	# An oar, a boat hook, a rolled sail.
	for i in 3:
		rod(spot(352.0+i*2.5,4.6,y),spot(350.0+i*2.5,5.05,y+2.5),.035,.03,[DEAL,OAK_,DEAL][i],WOOD,5)
	rod(spot(268.0,4.75,y+.2),spot(286.0,4.75,y+.2),.18,.18,LINEN,PLAIN,8)
	lamp(296.0,IN[1],y+2.05)

func home_(y: float,r: float):
	# A bed with a patched quilt, against the wall.
	var turn := turned(174.0)
	var bed := spot(174.0,4.05,y)
	block(bed+Vector3.UP*.30,Vector3(2.10,.26,1.05),OAK_,WOOD,turn)
	block(bed+Vector3.UP*.48,Vector3(2.0,.16,.98),LINEN,PLAIN,turn)
	for i in 5:
		for j in 3:
			block(bed+turn*Vector3(-.62+i*.34,.575,(j-1)*.32),Vector3(.33,.05,.31),[Color("b07a3c"),RED,BLUE,Color("c9b58a"),Color("66733f")][(i*2+j)%5],PLAIN,turn)
	block(bed+turn*Vector3(.84,.62,0),Vector3(.36,.16,.72),LINEN.lightened(.1),PLAIN,turn)
	block(bed+turn*Vector3(1.05,.55,0),Vector3(.08,.9,1.05),OAK_.darkened(.15),WOOD,turn)
	# The stove, and a kettle on it.
	turn = turned(340.0)
	var stove := spot(340.0,4.0,y)
	block(stove+Vector3.UP*.50,Vector3(.86,.78,.66),IRON,METAL,turn)
	block(stove+turn*Vector3(0,.42,-.34),Vector3(.40,.30,.03),Color("ff9a4c"),PANE,turn,0)
	block(stove+Vector3.UP*.92,Vector3(.96,.07,.76),IRON.lightened(.1),METAL,turn)
	rod(stove+turn*Vector3(.26,.95,.12),stove+turn*Vector3(.26,2.75,.12),.09,.09,IRON,METAL,8)
	tub(stove+turn*Vector3(-.16,.955,0),.17,.13,.20,Color("9c5a3a"),METAL,10)
	rod(stove+turn*Vector3(-.30,1.05,0),stove+turn*Vector3(-.42,1.17,0),.03,.02,Color("9c5a3a"),METAL,5)
	# A table for one, and a second stool all the same.
	var table := spot(118.0,3.75,y)
	tub(table+Vector3.UP*.70,.56,.56,.07,OAK_.lightened(.06),WOOD,12)
	rod(table,table+Vector3.UP*.72,.12,.08,OAK_.darkened(.2),WOOD,7)
	for s in [Vector3(.10,.77,.12),Vector3(-.22,.77,-.10)]:
		tub(table+s,.07,.08,.11,Color("d8cdb8"),PLAIN,8)
	for a in [134.0,103.0]:
		tub(spot(a,3.95,y),.20,.22,.46,DEAL,WOOD,8)
	# Shelves: books, jars, and a row of cups.
	for h in [1.15,1.62]:
		for a in [262.0,302.0]:
			shelf(a,r,y+h,1.5)
	for i in 11:
		block(spot(296.5+i*1.15,r-.20,y+1.33),Vector3(.07,.25+.05*(i*7%3),.22),[RED,BLUE,Color("66733f"),Color("b07a3c"),DARK_][i*3%5],PLAIN,turned(296.5+i*1.15))
	for i in 6:
		tub(spot(257.0+i*2.1,r-.20,y+1.655),.055,.065,.11,[LINEN,BLUE.lightened(.3),LINEN,Color("b98a5a")][i%4],PLAIN,8)
		tub(spot(257.0+i*2.1,r-.20,y+1.185),.06,.05,.17,Color("7f9a86"),PLAIN,8)
	lamp(284.0,r,y+2.15)

# Where the glass is ground and polished.
func glass_room(y: float,r: float):
	for a in [154.0,167.0,180.0,193.0]:
		var turn := turned(a)
		block(spot(a,3.95,y+.86),Vector3(1.06,.10,.80),OAK_.lightened(.05),WOOD,turn)
		for s in [-1,1]:
			block(spot(a,3.95,y+.42)+turn*Vector3(s*.42,0,0),Vector3(.10,.84,.62),OAK_.darkened(.2),WOOD,turn)
	# Round pieces in a rack, a big one half done on the bench, cloths, sand.
	lens(spot(172.0,3.95,y+.96),.36,Vector3(.1,1,.05))
	lens(spot(156.0,3.85,y+.95),.17,Vector3(0,1,0))
	lens(spot(152.0,4.05,y+.95),.13,Vector3(0,1,.1))
	for i in 3:
		block(spot(188.0+i*2.6,3.95,y+.93),Vector3(.30,.04,.24),[LINEN,Color("c98f56"),LINEN][i],PLAIN,turned(180.0+i*9))
	for h in [1.55,2.05]:
		shelf(300.0,r,y+h,2.1)
		for i in 6:
			lens(spot(290.5+i*3.8,r-.20,y+h+.17),.13+.02*(i%3),spot(290.5+i*3.8,-1.0,.25))
	for a in [105.0,116.0,127.0]:
		tub(spot(a,4.0,y),.24,.28,.36,DEAL,WOOD,9)
		tub(spot(a,4.0,y+.30),.25,.02,.10,Color("dcc793") if a<120 else RED.lightened(.1),PLAIN,9)
	# Marks scratched down the wall, one for every so many days.
	for i in 23:
		var h := 1.55+.62*cos(i*.273)
		block(spot(8.0+i*2.1,r-.015,y+h),Vector3(.16,.025,.02),RED,PLAIN,turned(8.0+i*2.1),0)
	block(spot(31.0,r-.012,y+1.55),Vector3(4.0,.02,.015),DARK_,PLAIN,turned(31.0),0)
	lamp(282.0,r,y+2.1)

func lens(at: Vector3,r: float,up: Vector3):
	up = up.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.BACK).normalized()
	var other := side.cross(up)
	for i in 14:
		var p := side*cos(i*TAU/14)+other*sin(i*TAU/14)
		var q := side*cos((i+1)*TAU/14)+other*sin((i+1)*TAU/14)
		for tri in [[at+up*r*.28,at+q*r,at+p*r]]:
			for v in tri:
				corner(v,(up+(v-at)*.9/r).normalized(),Vector2.ZERO,Color("a9d3cd"),METAL)
		rod(at+p*r,at+q*r,r*.07,r*.07,BRASS_,METAL,4)

# Wheels that once turned what is upstairs, and still would.
func works(y: float,r: float):
	var turn := turned(165.0)
	var at := spot(165.0,3.45,y)
	block(at+Vector3.UP*.10,Vector3(1.9,.2,1.1),OAK_.darkened(.2),WOOD,turn)
	for s in [-1,1]:
		for x in [-.8,.8]:
			block(at+turn*Vector3(x,.85,s*.42),Vector3(.10,1.5,.10),IRON,METAL,turn)
		block(at+turn*Vector3(0,1.56,s*.42),Vector3(1.74,.09,.12),IRON,METAL,turn)
	for g in [[-.34,.95,.52,18],[.42,1.12,.32,12],[.30,.55,.22,9]]:
		wheel(at+turn*Vector3(g[0],g[1],0),g[2],g[3],turn)
	rod(at+turn*Vector3(-.34,.95,-.5),at+turn*Vector3(-.34,.95,.5),.05,.05,IRON,METAL,6)
	# The weight on its chain, down through the floor by the well.
	for i in 10:
		rod(spot(165.0,1.02,y+.2+i*.26),spot(165.0+2.0*(i%2),1.02,y+.44+i*.26),.03,.03,BRASS_.darkened(.1),METAL,4)
	# The basket the old fire burned in, brought down out of the way, with the
	# last of it still in the bottom.
	var basket := spot(214.0,3.6,y)
	for i in 10:
		var d := i*36.0
		rod(basket+spot(d,.26,.12),basket+spot(d,.46,.98),.032,.026,RUST,METAL,5)
	for h in [[.14,.27],[.52,.37],[.96,.46]]:
		for i in 12:
			rod(basket+spot(i*30.0,h[1],h[0]),basket+spot(i*30.0+30.0,h[1],h[0]),.03,.03,RUST.darkened(.15),METAL,4)
	for i in 3:
		rod(basket+spot(i*120.0,.20,0),basket+spot(i*120.0,.24,.16),.04,.04,RUST.darkened(.3),METAL,5)
	for i in 6:
		rod(basket+spot(i*63.0,.18,.20+.05*(i%3)),basket+spot(i*63.0+150.0,.20,.24+.05*(i%2)),.05,.045,SOOT,WOOD,5)
	# A stool, a book of figures on a stand, and a spyglass at the window.
	var stand := spot(336.0,3.7,y)
	rod(stand,stand+Vector3.UP*1.0,.09,.06,OAK_,WOOD,7)
	block(stand+Vector3.UP*1.06,Vector3(.66,.05,.48),OAK_.lightened(.1),WOOD,turned(336.0)*Basis(Vector3.RIGHT,.35))
	for s in [-1,1]:
		block(stand+Vector3.UP*1.11+turned(336.0)*Vector3(s*.145,0,0),Vector3(.28,.05,.38),Color("e6dcc0"),PLAIN,turned(336.0)*Basis(Vector3.RIGHT,.35))
	tub(spot(327.0,4.0,y),.19,.21,.62,DEAL,WOOD,8)
	var eye := spot(352.0,3.7,y+1.45)
	rod(eye,eye+spot(352.0,.75,.10),.055,.085,BRASS_,METAL,9)
	for i in 3:
		rod(eye+spot(352.0,.3,0),spot(352.0+(i-1)*7.0,3.7+(.3 if i==1 else -.12),y),.025,.03,OAK_,WOOD,5)
	lamp(268.0,r,y+2.1)

func wheel(at: Vector3,r: float,teeth: int,turn: Basis):
	for i in teeth:
		var spin := Basis(turn.z,i*TAU/teeth)
		block(at+spin*(turn*Vector3(0,r,0)),Vector3(r*TAU/teeth*.55,r*.20,.09),BRASS_,METAL,spin*turn)
		var next := Basis(turn.z,(i+1)*TAU/teeth)
		rod(at+spin*(turn*Vector3(0,r*.88,0)),at+next*(turn*Vector3(0,r*.88,0)),.035,.035,BRASS_,METAL,4)
	for i in 5:
		rod(at,at+Basis(turn.z,i*TAU/5)*(turn*Vector3(0,r*.9,0)),.03,.025,BRASS_.darkened(.08),METAL,4)

# The line the brass follows on the hall floor, once round for t from 0 to 1:
# east and north of the middle, in metres. The light goes the same way.
static func eight(t: float) -> Vector2:
	var a := t*TAU
	return Vector2(.62*sin(2.0*a)*(1.0+.32*cos(a)),1.42*cos(a))
