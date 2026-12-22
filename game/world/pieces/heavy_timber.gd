@tool
extends "res://world/prop.gd"

# What Cedarhearth's trees became (0.46). The logs are floated down Saint
# Jonn's River and Aroo's River, hauled out at the landing by Chum's Toll,
# sawn at the mill there and carted to Fort Rostock: blockhouses with an
# overhanging upper floor, and a stockade half again as high as a tall
# traveller can reach. Each kind is one coloured mesh, shared by all of its
# size. The front of everything, and the outside of a wall, is +z.

@export_enum("blockhouse","stockade","gate","mill","landing","raft","stack","boards","rack") var kind := "blockhouse":
	set(value):
		kind = value
		raise_timber()
## How long a stockade is.
@export_range(2.0,40.0,0.1,"suffix:m") var length := 8.0:
	set(value):
		length = value
		raise_timber()
## A different number gives different logs.
@export var number := 1:
	set(value):
		number = value
		raise_timber()

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const LOG := Color("ab8e69")
const PALE := Color("d0b080")        # fresh cut
const DARK := Color("7b634a")
const SHAKE := Color("a09482")
const IRON := Color("3b3937")
const HOLE := Color("120e0b")
const CHINK := Color("b3a58c")
const DUST := Color("cfae78")
const CLOTH := Color("8d2f28")
const TALL := 4.7
static var _made := {}
var f

func _ready():
	raise_timber()
	super()

func raise_timber():
	var part: MeshInstance3D = get_node_or_null("Timber")
	if not is_inside_tree() or not part:
		return
	var key := "%s %.2f %d" % [kind,length if kind=="stockade" else 0.0,number]
	if not _made.has(key):
		f = Forge.new(kind.hash()%9973+number*131)
		f.grain = 1.0
		call(kind)
		_made[key] = f.finish(Jetty.look())
		f = null
	part.mesh = _made[key]

# ------------------------------------------------------------ where nobody walks

func automatic() -> Array:
	var out := []
	match kind:
		"blockhouse":
			square(out,3.35,3.35,.45)
		"stockade":
			line(out,Vector2(-length*.5+.25,0),Vector2(length*.5-.25,0),.34)
		"gate":
			for s in [-1,1]:
				line(out,Vector2(s*2.75,0),Vector2(s*5.6,0),.38)
				line(out,Vector2(s*2.7,-.4),Vector2(s*2.9,-2.5),.22)
		"mill":
			# The closed end, the posts of the open bay, the saw and its log.
			for z in [-3.2,3.2]:
				line(out,Vector2(-7.2,z),Vector2(-2.6,z),.4)
			for x in [-7.2,-2.6]:
				line(out,Vector2(x,-3.2),Vector2(x,3.2),.4)
			for x in [1.2,4.6,7.6]:
				for z in [-3.3,3.3]:
					out.append(Vector3(x,z,.25))
			line(out,Vector2(-1.4,-.2),Vector2(12.4,-.2),.62)
		"landing":
			for x in [-1.5,1.5]:
				line(out,Vector2(x,-8.0),Vector2(x,3.0),.3)
			line(out,Vector2(-1.9,-10.2),Vector2(1.9,-10.2),.7)
			for x in [-4.4,4.4]:
				out.append(Vector3(x,-3.0,.35))
		"stack":
			for z in [-.75,0.0,.75]:
				line(out,Vector2(-2.1,z),Vector2(2.1,z),.55)
		"boards":
			for z in [-.35,.35]:
				line(out,Vector2(-1.6,z),Vector2(1.6,z),.42)
		"rack":
			line(out,Vector2(-1.2,0),Vector2(1.2,0),.28)
	return out

func line(out: Array,a: Vector2,b: Vector2,r: float):
	var steps := maxi(1,ceili(a.distance_to(b)/maxf(.42,r)))
	for i in steps+1:
		var p := a.lerp(b,float(i)/steps)
		out.append(Vector3(p.x,p.y,r))

func square(out: Array,x: float,z: float,r: float):
	for s in [-1,1]:
		line(out,Vector2(-x+r,s*(z-r)),Vector2(x-r,s*(z-r)),r)
		line(out,Vector2(s*(x-r),-z+r),Vector2(s*(x-r),z-r),r)

# ------------------------------------------------------------ making

func timber(a: Vector3,b: Vector3,ra: float,rb: float,colour:=LOG,sides:=8):
	f.u_axis = (b-a).normalized()
	f.v_axis = Vector3.UP if absf(f.u_axis.y)<.7 else Vector3(.7,0,.7)
	f.stick(a,b,ra,rb,Jetty.tone(f,colour),sides)

func beam(at: Vector3,size: Vector3,colour:=DARK,turn:=Basis.IDENTITY):
	var axis := size.max_axis_index()
	f.u_axis = turn*[Vector3.RIGHT,Vector3.UP,Vector3.BACK][axis]
	f.v_axis = Vector3.UP if axis!=1 else Vector3(.7,0,.7)
	f.box(at,size,Jetty.tone(f,colour),turn)

# Four walls of logs laid up in turn, their ends crossing at the corners.
func cabin(x: float,z: float,from: float,rows: int,r: float,skip:=-1):
	for i in rows:
		var y := from+r+i*r*1.86
		var over: float = r*1.7+f.rng.randf()*.12
		for s in [-1,1]:
			if not (skip==1 and s==1 and i<6):
				timber(Vector3(-x-over,y,s*z),Vector3(x+over,y,s*z),r*f.rng.randf_range(.94,1.05),r*f.rng.randf_range(.9,1.02))
			else:
				# A doorway in the front.
				timber(Vector3(-x-over,y,z),Vector3(-.75,y,z),r,r*.97)
				timber(Vector3(.75,y,z),Vector3(x+over,y,z),r*.97,r)
			timber(Vector3(s*x,y+r*.93,-z-over),Vector3(s*x,y+r*.93,z+over),r*f.rng.randf_range(.94,1.05),r*f.rng.randf_range(.9,1.02))
	# Moss and clay between them, and no daylight through.
	var h := rows*r*1.86
	for s in [-1,1]:
		if skip==1 and s==1:
			for q in [-1,1]:
				beam(Vector3(q*(x+.75)*.5,from+h*.5,z),Vector3(x-.75,h,r*.9),CHINK.darkened(.35))
			beam(Vector3(0,from+h-.35,z),Vector3(1.5,.7,r*.9),CHINK.darkened(.35))
		else:
			beam(Vector3(0,from+h*.5,s*z),Vector3(x*2,h,r*.9),CHINK.darkened(.35))
		beam(Vector3(s*x,from+h*.5,0),Vector3(r*.9,h,z*2),CHINK.darkened(.35))

# A slit to shoot from.
func loophole(at: Vector3,out: Vector3):
	var turn := Basis(Vector3.UP,atan2(out.x,out.z))
	beam(at+out*.10,Vector3(.52,.66,.26),DARK.lightened(.1),turn)
	f.box(at+out*.20,Vector3(.17,.42,.10),Color(HOLE,.5),turn)

# One slope of split shakes from the eave (a to b) up to the ridge (c to d).
func shakes(a: Vector3,b: Vector3,c: Vector3,d: Vector3,courses: int):
	var up := (c-a+d-b).normalized()
	var out := (b-a).cross(c-a).normalized()
	if out.y<0:
		out = -out
	f.u_axis = up
	f.v_axis = (b-a).normalized()
	for i in courses:
		var t := float(i)/courses
		var l := a.lerp(c,t)
		var r := b.lerp(d,t)
		var l2 := a.lerp(c,minf(1,t+1.28/courses))
		var r2 := b.lerp(d,minf(1,t+1.28/courses))
		var wide := l.distance_to(r)
		var n := maxi(1,roundi(wide/.42))
		for k in n:
			var u0 := float(k)/n
			var u1 := (k+.94)/n
			var lift: Vector3 = out*(.07+f.rng.randf()*.035)
			var drop: Vector3 = -up*f.rng.randf()*.09
			var p := l.lerp(r,u0)+lift+drop
			var q := l.lerp(r,u1)+lift+drop
			var colour := Jetty.tone(f,SHAKE,.30)
			f.plate(p,q,l2.lerp(r2,u1)+out*.012,l2.lerp(r2,u0)+out*.012,out,colour)
			f.plate(p,q,q-out*.075,p-out*.075,-up,Color(colour.darkened(.45),colour.a))
	f.plate(a,b,d,c,-out,Color(DARK.darkened(.4),.3))

func blockhouse():
	var x := 3.2
	var r := .175
	cabin(x,x,-.35,10,r,1)
	var floor_ := -.35+10*r*1.86
	# Floor beams carry the upper storey out past the lower one, all round.
	var w := x+.72
	for i in 8:
		var t := lerpf(-x+.1,x-.1,i/7.0)
		timber(Vector3(t,floor_+.06,-w-.12),Vector3(t,floor_+.06,w+.12),.15,.15,DARK)
	for s in [-1,1]:
		beam(Vector3(s*w,floor_+.10,0),Vector3(.3,.3,w*2+.3))
		beam(Vector3(0,floor_+.12,s*w),Vector3(w*2+.3,.3,.3))
	beam(Vector3(0,floor_+.16,0),Vector3(w*2,.12,w*2),DARK)
	cabin(w,w,floor_+.22,8,r)
	var eave := floor_+.22+8*r*1.86+.06
	for s in [-1,1]:
		for t in [-2.1,0.0,2.1]:
			loophole(Vector3(t,floor_+1.35,s*w),Vector3(0,0,s))
			loophole(Vector3(s*w,floor_+1.35,t),Vector3(s,0,0))
		loophole(Vector3(s*2.0,1.35,x),Vector3.BACK)
		for t in [-1.4,1.4]:
			loophole(Vector3(s*x,1.35,t),Vector3(s,0,0))
	# The door: three thick planks and iron.
	beam(Vector3(0,1.80,x+.12),Vector3(2.0,.30,.36))
	for s in [-1,1]:
		beam(Vector3(s*.82,.75,x+.10),Vector3(.24,1.9,.34))
	for i in 3:
		beam(Vector3(-.47+i*.47,.74,x+.02),Vector3(.45,1.8,.12),LOG)
	for y in [.25,1.25]:
		f.box(Vector3(0,y,x+.10),Vector3(1.38,.09,.05),Color(IRON,.2))
	beam(Vector3(0,-.12,x+.75),Vector3(1.9,.22,.9),SHAKE)
	# Hipped roof, with a small louvre at the top to let the smoke go.
	var o := w+.62
	var top := .62
	var high := eave+2.5
	var ring := [Vector3(-o,eave,o),Vector3(o,eave,o),Vector3(o,eave,-o),Vector3(-o,eave,-o)]
	var peak := [Vector3(-top,high,top),Vector3(top,high,top),Vector3(top,high,-top),Vector3(-top,high,-top)]
	for i in 4:
		shakes(ring[i],ring[(i+1)%4],peak[i],peak[(i+1)%4],9)
		timber(ring[i]+Vector3.UP*.12,peak[i]+Vector3.UP*.16,.09,.08,DARK,6)
	for sx in [-1,1]:
		for sz in [-1,1]:
			beam(Vector3(sx*.5,high+.25,sz*.5),Vector3(.12,.7,.12))
	var cap := [Vector3(-.95,high+.55,.95),Vector3(.95,high+.55,.95),Vector3(.95,high+.55,-.95),Vector3(-.95,high+.55,-.95)]
	for i in 4:
		shakes(cap[i],cap[(i+1)%4],Vector3(0,high+1.25,0),Vector3(0,high+1.25,0),3)
	# Butt ends left long, a ladder, and a barrel of water by the door.
	timber(Vector3(-1.9,-.1,x+1.0),Vector3(-1.9,.75,x+1.0),.34,.30,DARK,10)

# A row of sharpened trunks, lashed to rails, with a step behind to fight from.
func pales(from: float,to: float,high:=TALL):
	var x := from+.2
	while x<to-.05:
		var r: float = f.rng.randf_range(.185,.235)
		var h: float = high+f.rng.randf_range(-.28,.30)
		var lean := Vector3(f.rng.randf_range(-.05,.05),0,f.rng.randf_range(-.04,.05))
		var wood: Color = LOG.lerp(SHAKE,f.rng.randf()*.7)
		timber(Vector3(x,-.6,0),Vector3(x,h,0)+lean,r*1.04,r*.92,wood,7)
		timber(Vector3(x,h,0)+lean,Vector3(x,h+.52,0)+lean*1.1,r*.92,.02,PALE.lerp(SHAKE,.4),7)
		x += r*1.93

func stockade():
	var h := length*.5
	pales(-h,h)
	for y in [1.15,3.35]:
		timber(Vector3(-h,y,-.30),Vector3(h,y+.04,-.30),.11,.10,DARK,6)
	# The step: boards on brackets, and a slanting prop to every other one.
	var n := maxi(1,roundi(length/2.6))
	for i in n+1:
		var x := lerpf(-h+.25,h-.25,float(i)/n)
		timber(Vector3(x,-.3,-1.45),Vector3(x,2.55,-1.38),.12,.10,DARK,6)
		beam(Vector3(x,2.52,-.86),Vector3(.18,.2,1.35))
		if i%2==0:
			timber(Vector3(x,-.2,-2.5),Vector3(x,3.1,-.36),.11,.09,DARK,6)
	for k in 4:
		var a := -h
		while a<h-.2:
			var b := minf(a+f.rng.randf_range(2.6,4.2),h)
			beam(Vector3((a+b)*.5,2.66+f.rng.randf()*.012,-.46-k*.29),Vector3(b-a-.03,.07,.27),SHAKE)
			a = b

func gate():
	for s in [-1,1]:
		var a := minf(s*2.95,s*5.95)
		pales(a,maxf(s*2.95,s*5.95))
		for y in [1.15,3.35]:
			timber(Vector3(s*2.8,y,-.30),Vector3(s*5.9,y,-.30),.11,.10,DARK,6)
		timber(Vector3(s*2.72,-.7,0),Vector3(s*2.72,6.1,0),.34,.29,LOG,10)
		timber(Vector3(s*2.72,6.1,0),Vector3(s*2.72,6.6,0),.29,.03,PALE,10)
		# A leaf of the gate stands open against the passage wall.
		var hinge := Vector3(s*2.55,0,-.35)
		var turn := Basis(Vector3.UP,-s*1.42)
		for i in 5:
			beam(hinge+turn*Vector3(-s*(.25+i*.46),1.72,0),Vector3(.44,3.3+.1*(i%2),.13),LOG,turn)
		for y in [.6,2.8]:
			beam(hinge+turn*Vector3(-s*1.15,y,-.12),Vector3(2.3,.22,.12),DARK,turn)
			f.box(hinge+turn*Vector3(-s*.7,y,.09),Vector3(1.4,.1,.04),Color(IRON,.4),turn)
		beam(hinge+turn*Vector3(-s*1.15,1.7,-.12),Vector3(2.9,.18,.11),DARK,turn*Basis(Vector3.BACK,s*.74))
		# The fort's colours.
		f.u_axis = Vector3.DOWN
		f.v_axis = Vector3.RIGHT
		f.plate(Vector3(s*2.72-.34,5.0,.36),Vector3(s*2.72+.34,5.0,.36),Vector3(s*2.72+.30,3.2,.40),Vector3(s*2.72-.30,3.2,.40),Vector3.BACK,Color(CLOTH,.6))
		f.plate(Vector3(s*2.72-.30,3.2,.40),Vector3(s*2.72+.30,3.2,.40),Vector3(s*2.72+.02,2.85,.41),Vector3(s*2.72-.02,2.85,.41),Vector3.BACK,Color(CLOTH.darkened(.1),.6))
	timber(Vector3(-3.5,5.25,0),Vector3(3.5,5.32,0),.27,.24,LOG,10)
	timber(Vector3(-3.2,4.75,-.1),Vector3(3.2,4.75,-.1),.12,.12,DARK,7)

func mill():
	# A closed end for the wheelwright's stove, and a long open bay for the saw.
	f.place = Transform3D(Basis.IDENTITY,Vector3(-4.9,0,0))
	cabin(2.3,3.2,-.35,11,.17)
	f.place = Transform3D.IDENTITY
	beam(Vector3(-4.9,1.0,3.40),Vector3(1.15,1.9,.12),LOG)
	beam(Vector3(-4.9,2.05,3.42),Vector3(1.5,.24,.2))
	loophole(Vector3(-6.4,1.6,3.2),Vector3.BACK)
	for x in [-2.4,1.2,4.6,7.6]:
		for z in [-3.3,3.3]:
			timber(Vector3(x,-.5,z),Vector3(x,3.5,z),.21,.18,LOG,8)
			for s in [-1,1]:
				if x+s*.9>-2.6 and x+s*.9<7.8:
					timber(Vector3(x,2.55,z),Vector3(x+s*.95,3.4,z),.08,.08,DARK,6)
		timber(Vector3(x,3.45,-3.7),Vector3(x,3.45,3.7),.15,.14,DARK)
		timber(Vector3(x,3.5,0),Vector3(x,5.7,0),.12,.11,DARK,6)
	for z in [-3.3,3.3]:
		timber(Vector3(-7.7,3.55,z),Vector3(8.2,3.55,z),.18,.16)
	timber(Vector3(-8.0,5.75,0),Vector3(8.5,5.75,0),.16,.15)
	for s in [-1,1]:
		shakes(Vector3(-8.1,3.35,s*4.1),Vector3(8.6,3.35,s*4.1),Vector3(-8.1,5.95,0),Vector3(8.6,5.95,0),10)
	# The carriage, its rails and the log half way through the blade.
	for z in [-.62,.22]:
		beam(Vector3(5.6,.42,z),Vector3(15.0,.20,.18))
	for i in 12:
		beam(Vector3(-1.6+i*1.28,.18,-.2),Vector3(.2,.34,1.5))
	timber(Vector3(1.4,1.0,-.2),Vector3(12.6,1.04,-.2),.50,.42,LOG,12)
	timber(Vector3(12.6,1.04,-.2),Vector3(12.63,1.04,-.2),.41,.41,PALE,12)
	beam(Vector3(2.0,1.0,.28),Vector3(1.4,.72,.05),PALE)
	for s in [-1,1]:
		beam(Vector3(2.6,1.65,-.2+s*.78),Vector3(.24,3.3,.22))
	beam(Vector3(2.6,3.1,-.2),Vector3(.24,.26,1.8))
	f.box(Vector3(2.6,1.5,.02),Vector3(.26,2.6,.03),Color("a9aeb0",.5))
	# Boards out of the back of it, and dust drifted underneath.
	for i in 7:
		for k in 3:
			beam(Vector3(5.4+k*.62,.18+i*.15,2.3),Vector3(.56,.08,3.6),PALE.lerp(SHAKE,.12*k))
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.BACK
	for i in 9:
		var a := i*TAU/9
		var b := (i+1)*TAU/9
		f.plate(Vector3(2.4,.62,-1.6),Vector3(2.4+1.9*cos(a),-.04,-1.6+1.2*sin(a)),Vector3(2.4+1.9*cos(b),-.04,-1.6+1.2*sin(b)),Vector3(2.4,.62,-1.6),Vector3.UP,Jetty.tone(f,DUST,.1))

func landing():
	# Greased skids up out of the river, with +z toward the water.
	for x in [-1.5,1.5]:
		timber(Vector3(x,.62,-8.4),Vector3(x,.48,-1.0),.24,.24)
		timber(Vector3(x,.48,-1.0),Vector3(x,-1.5,9.0),.24,.22)
	for i in 13:
		var z := -8.0+i*1.28
		var y := .30 if z<-1 else .30-(z+1)*.198
		timber(Vector3(-2.2,y,z),Vector3(2.2,y,z),.15,.14,DARK,7)
	for k in 3:
		var z := -6.8+k*1.05
		timber(Vector3(-3.2,1.12,z),Vector3(3.3,1.12,z),.42,.37,LOG,10)
	timber(Vector3(-2.7,.55,3.4),Vector3(2.9,.55,3.4),.44,.38,DARK,10)
	# The windlass that walks them up, and its rope.
	for s in [-1,1]:
		for q in [-1,1]:
			timber(Vector3(s*1.7,-.3,-10.2+q*.7),Vector3(s*1.7,1.5,-10.2),.11,.10,DARK,6)
	timber(Vector3(-2.0,1.4,-10.2),Vector3(2.0,1.4,-10.2),.24,.24,LOG,10)
	for i in 5:
		timber(Vector3(-.35+i*.14,1.4,-10.2),Vector3(-.23+i*.14,1.4,-10.2),.30,.30,Jetty.ROPE,10)
	for s in [-1,1]:
		for a in [.4,1.97]:
			var arm := Vector3(0,cos(a),sin(a))*.95
			timber(Vector3(s*2.05,1.4,-10.2)-arm,Vector3(s*2.05,1.4,-10.2)+arm,.05,.05,PALE,5)
	Jetty.rope(f,Vector3(0,1.62,-10.1),Vector3(0,1.0,3.1),.35)
	# Sheer legs over the water's edge for the great ones.
	for s in [-1,1]:
		timber(Vector3(s*4.4,-.4,-3.0),Vector3(0,7.2,-1.2),.20,.15,LOG,8)
	timber(Vector3(-2.3,3.4,-2.2),Vector3(2.3,3.4,-2.2),.11,.11,DARK,6)
	Jetty.rope(f,Vector3(0,7.0,-1.2),Vector3(0,2.6,-.2),.0)
	f.box(Vector3(0,2.45,-.2),Vector3(.2,.34,.2),Color(IRON,.3))
	Jetty.rope(f,Vector3(0,7.1,-1.2),Vector3(0,1.6,-10.0),.4)

# Logs chained side by side, waiting in the water.
func raft():
	var z := -3.6
	while z<3.6:
		var r: float = f.rng.randf_range(.26,.40)
		var off: float = f.rng.randf_range(-.7,.7)
		var wood: Color = LOG.lerp(DARK,f.rng.randf()*.8)
		timber(Vector3(-3.6+off,-r*.25,z+r),Vector3(3.6+off,-r*.25,z+r),r,r*.9,wood,9)
		z += r*2.04
	for x in [-2.2,2.3]:
		timber(Vector3(x,.30,-3.7),Vector3(x+.1,.30,3.7),.08,.08,DARK,6)

# Logs waiting to be sawn, heaped between stakes on two bearers.
func stack():
	for x in [-1.5,1.5]:
		timber(Vector3(x,.05,-1.35),Vector3(x,.05,1.35),.10,.10,DARK,6)
		for s in [-1,1]:
			timber(Vector3(x,-.3,s*1.36),Vector3(x,1.25,s*1.40),.07,.055,DARK,6)
	var y := .12
	for row in 4:
		var many := 5-row
		var last := 0.0
		for i in many:
			var r: float = f.rng.randf_range(.21,.27)
			var z: float = (i-(many-1)*.5)*.51
			var off: float = f.rng.randf_range(-.22,.22)
			timber(Vector3(-2.2+off,y+r,z),Vector3(2.2+off,y+r*.96,z),r,r*.9,LOG.lerp(DARK,f.rng.randf()*.55),9)
			# Fresh ends, pale against the bark.
			for s in [-1,1]:
				var at := Vector3(s*2.2+off,y+r,z)
				timber(at,at+Vector3(s*.012,0,0),r*.86,r*.84,PALE,9)
			last = maxf(last,r)
		y += last*1.74

# Sawn boards laid crosswise on stickers to dry.
func boards():
	for x in [-1.3,0.0,1.3]:
		beam(Vector3(x,.06,0),Vector3(.14,.14,1.5))
	for row in 6:
		var y := .17+row*.125
		for i in 5:
			var wide: float = f.rng.randf_range(.24,.28)
			beam(Vector3(f.rng.randf_range(-.09,.09),y,(i-2)*.29),Vector3(3.6+f.rng.randf_range(-.2,.1),.055,wide),PALE.lerp(LOG,f.rng.randf()*.7),Basis(Vector3.UP,f.rng.randf_range(-.012,.012)))
		if row<5:
			for x in [-1.3,0.0,1.3]:
				beam(Vector3(x,y+.06,0),Vector3(.06,.05,1.42))

# Spears and shields kept where a hand can find them in the dark.
func rack():
	for s in [-1,1]:
		timber(Vector3(s*1.25,-.3,0),Vector3(s*1.25,1.35,0),.075,.065,DARK,7)
		timber(Vector3(s*1.25,.0,.45),Vector3(s*1.25,.75,.02),.045,.04,DARK,6)
	for y in [.42,1.2]:
		beam(Vector3(0,y,0),Vector3(2.7,.09,.07),LOG)
	for i in 7:
		var x := -1.0+i*.333
		var lean: float = f.rng.randf_range(-.04,.04)
		timber(Vector3(x,.0,.18),Vector3(x+lean,2.15,-.07),.02,.017,LOG,6)
		f.stick(Vector3(x+lean,2.14,-.07),Vector3(x+lean*1.1,2.24,-.08),.012,.034,IRON.lightened(.35),4)
		f.stick(Vector3(x+lean*1.1,2.24,-.08),Vector3(x+lean*1.2,2.46,-.10),.034,.002,IRON.lightened(.45),4)
	for x in [-.7,.55]:
		var at := Vector3(x,.62,.12)
		f.stick(at,at+Vector3(0,0,.05),.36,.36,CLOTH,16)
		f.stick(at-Vector3(0,0,.004),at+Vector3(0,0,.035),.385,.385,IRON,16)
		f.stick(at+Vector3(0,0,.05),at+Vector3(0,0,.12),.09,.03,IRON.lightened(.3),9)
