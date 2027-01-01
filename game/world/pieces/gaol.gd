@tool
extends "res://world/pieces/walk_in.gd"

# The gaol at Fort Rostock, which the fort calls the Long Think (0.112). One long low house
# of logs on a stone footing, the door at the east end toward the yard. First the guard
# room; then bars from wall to wall with a gate in them; and behind those a passage with
# four open cells on the north side and four shut ones on the south.
#
# The open cells never lock, so that nobody can shut anybody in. The shut ones have no
# way in or out on foot at all: the host or a game master puts people in and lets them out
# (server/gaol.gd). Everything here is in the house's own metres, x east and z south,
# and the camera looks in from the south-east: what is near it is kept low.

const Heavy = preload("res://world/pieces/heavy_timber.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Flame = preload("res://world/pieces/flame.gd")
const HALF := Vector2(9.8,5.0)
const DOOR := Vector2(-.5,1.3)            # along z, in the east wall
const BARS := 3.1                         # where the guard room ends, along x
const GATE := Vector2(-.3,1.0)            # along z, in those bars
const CELLS := [-9.8,-6.575,-3.35,-.125,3.1]   # the open cells lie between these, along x
const FRONT := -1.3                       # and behind this, along z
const WAY := [1.75,2.85]                  # the gap in the front of each, from its west side
const SHUT := [-9.8,-7.25,-4.7,-2.15,.4]  # the shut cells, likewise
const BACK := 2.0                         # before which they lie
const HEARTH := Vector2(7.9,-4.5)
const TABLE := Vector2(5.5,-2.3)
const STONE := Color("b0aaa0")
const FLAG := Color("bdb5a8")
const STRAW := Color("d3b56c")
const BLANKET := [Color("8a7f72"),Color("6f7a80"),Color("8d6a5a")]
static var _shell: ArrayMesh
var skin: Material

# Where somebody put into a shut cell stands.
static func cell(which: int) -> Vector2:
	return Vector2((SHUT[which]+SHUT[which+1])*.5+.28,3.55)

static func cells() -> int:
	return SHUT.size()-1

func automatic() -> Array:
	var out := []
	for s in [-1,1]:
		row(out,Vector2(-HALF.x,s*HALF.y),Vector2(HALF.x,s*HALF.y),.16)
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(-HALF.x,HALF.y),.16)
	row(out,Vector2(HALF.x,-HALF.y),Vector2(HALF.x,DOOR.x),.16)
	row(out,Vector2(HALF.x,DOOR.y),Vector2(HALF.x,HALF.y),.16)
	# The bars, and the fronts and sides of the open cells.
	row(out,Vector2(BARS,-HALF.y),Vector2(BARS,GATE.x),.10)
	row(out,Vector2(BARS,GATE.y),Vector2(BARS,HALF.y),.10)
	for i in CELLS.size()-1:
		var west: float = CELLS[i]
		row(out,Vector2(west,FRONT),Vector2(west+WAY[0],FRONT),.10)
		row(out,Vector2(west+WAY[1],FRONT),Vector2(CELLS[i+1],FRONT),.10)
		if i>0:
			row(out,Vector2(west,-HALF.y),Vector2(west,FRONT),.10)
		row(out,Vector2(west+.62,-4.45),Vector2(west+.62,-3.15),.40)
	# The shut ones have no gap anywhere.
	row(out,Vector2(-HALF.x,BACK),Vector2(SHUT[-1],BACK),.18)
	for i in range(1,SHUT.size()):
		row(out,Vector2(SHUT[i],BACK),Vector2(SHUT[i],HALF.y),.18)
	# What stands in the guard room, and in the warder's corner.
	row(out,HEARTH-Vector2(.75,0),HEARTH+Vector2(.75,0),.44)
	row(out,TABLE-Vector2(.75,0),TABLE+Vector2(.75,0),.44)
	row(out,Vector2(3.75,-4.6),Vector2(4.35,-4.6),.26)
	row(out,Vector2(4.1,4.55),Vector2(6.3,4.55),.28)
	row(out,Vector2(7.5,4.45),Vector2(8.9,4.45),.36)
	out.append(Vector3(2.55,4.45,.36))
	return out

func _ready():
	if not _shell:
		_shell = exterior()
	$Model.mesh = _shell
	doors = [[Vector2(HALF.x,DOOR.x),Vector2(HALF.x,DOOR.y)]]
	low = 1.0
	lintel = 1.75
	thick = Vector3(.2,.2,2.4)
	# walk_in.gd asks the first surface for its paint, and this has none of that kind.
	$Model.set_surface_override_material(0,Forge.paint())
	prepare(HALF,5.0)
	$Model.set_surface_override_material(0,null)
	if room:
		skin = shell.material_override
		room.position.y = .012
		dress()

func _process(dt: float):
	if not stream or not skin:
		super(dt)
		return
	shell.material_override = skin
	super(dt)
	dress()

# The logs as they are, until the roof begins to go.
func dress():
	$_Smoke.visible = reveal<=0
	if reveal<=0:
		shell.material_override = null

func on_porch(local: Vector3,margin: float) -> bool:
	return local.x>0 and local.x<HALF.x+1.7+margin and local.z>DOOR.x-.6-margin and local.z<DOOR.y+.6+margin

# ------------------------------------------------------------ from outside

const R := .17
const ROWS := 7
const SILL := .28          # the top of the stone

func course(i: int) -> float:
	return SILL+R+i*R*1.86

func exterior() -> ArrayMesh:
	var b = Heavy.new()
	b.f = Forge.new(108)
	b.f.grain = 1.0
	var f = b.f
	var x := HALF.x
	var z := HALF.y
	var high := ROWS*R*1.86
	# Field stone under it all, since the last one was dug out of with a spoon.
	for s in [-1,1]:
		var at := -x
		while at<x+.1:
			rock(f,Vector3(at,-.02,s*z),Vector3(.62,.66,.52))
			at += .58
		at = -z+.5
		while at<z-.2:
			if s<0 or at<DOOR.x-.1 or at>DOOR.y+.1:
				rock(f,Vector3(s*x,-.02,at),Vector3(.52,.66,.62),PI*.5)
			at += .58
	# The long walls in three lengths, the ends of the cross walls showing between.
	var joints := [-x,-3.35,BARS,x]
	for i in ROWS:
		var y := course(i)
		for s in [-1,1]:
			for k in 3:
				var from: float = joints[k]-(.30+f.rng.randf()*.12 if k==0 else 0.0)
				var to: float = joints[k+1]+(.30+f.rng.randf()*.12 if k==2 else 0.0)
				b.timber(Vector3(from,y,s*z),Vector3(to,y,s*z),R*f.rng.randf_range(.94,1.05),R*f.rng.randf_range(.92,1.03),weathered(b,i))
			for k in [1,2]:
				b.timber(Vector3(joints[k],y+R*.93,s*(z-.2)),Vector3(joints[k],y+R*.93,s*(z+.30+f.rng.randf()*.12)),R,R*.96,weathered(b,i))
		var over: float = .30+f.rng.randf()*.12
		b.timber(Vector3(-x,y+R*.93,-z-over),Vector3(-x,y+R*.93,z+over),R*f.rng.randf_range(.94,1.05),R,weathered(b,i))
		if y+R*.93>lintel_at():
			b.timber(Vector3(x,y+R*.93,-z-over),Vector3(x,y+R*.93,z+over),R*1.02,R,weathered(b,i))
		else:
			b.timber(Vector3(x,y+R*.93,-z-over),Vector3(x,y+R*.93,DOOR.x),R*1.02,R,weathered(b,i))
			b.timber(Vector3(x,y+R*.93,DOOR.y),Vector3(x,y+R*.93,z+over),R*1.02,R,weathered(b,i))
	# Clay between them, and no daylight through.
	for s in [-1,1]:
		b.beam(Vector3(0,SILL+high*.5,s*z),Vector3(x*2,high,R*.9),b.CHINK.darkened(.38))
	b.beam(Vector3(-x,SILL+high*.5,0),Vector3(R*.9,high,z*2),b.CHINK.darkened(.38))
	for q in [[-z,DOOR.x],[DOOR.y,z]]:
		b.beam(Vector3(x,SILL+high*.5,(q[0]+q[1])*.5),Vector3(R*.9,high,q[1]-q[0]),b.CHINK.darkened(.38))
	var middle := (DOOR.x+DOOR.y)*.5
	b.beam(Vector3(x,SILL+high-.25,middle),Vector3(R*.9,.5,DOOR.y-DOOR.x),b.CHINK.darkened(.38))
	f.box(Vector3(x-.35,.85,middle),Vector3(.04,1.8,DOOR.y-DOOR.x+.2),Color(b.HOLE,.4))
	# Barred windows, high and small, one to every cell (lamps.gd has the same places).
	for i in CELLS.size()-1:
		barred(b,Vector3((CELLS[i]+CELLS[i+1])*.5+.3,1.55,-z),Vector3.FORWARD,.48,.56)
	for i in cells():
		barred(b,Vector3((SHUT[i]+SHUT[i+1])*.5+.1,1.55,z),Vector3.BACK,.48,.56)
	barred(b,Vector3(-x,1.55,.35),Vector3.LEFT,.48,.56)
	for at in [5.2,7.8]:
		barred(b,Vector3(at,1.45,z),Vector3.BACK,.48,.56)
	for at in [-2.9,3.2]:
		barred(b,Vector3(x,1.45,at),Vector3.RIGHT,.48,.56)
	front(b,middle)
	hipped(b,SILL+high+.10)
	chimney(b)
	var mesh: ArrayMesh = f.finish(Jetty.look())
	b.f = null
	b.free()
	return mesh

func lintel_at() -> float:
	return 1.74

# Grey where the weather gets at it, browner low down.
func weathered(b,i: int) -> Color:
	return b.LOG.lerp(b.SHAKE,.25+.06*i).darkened(.10)

func rock(f,at: Vector3,size: Vector3,turn:=0.0):
	f.box(at,size*f.rng.randf_range(.93,1.06),Color(STONE.darkened(f.rng.randf()*.34),f.rng.randf()),Basis(Vector3.UP,(0.0 if turn==0 else turn)+f.rng.randf_range(-.06,.06)) if turn==0 else Basis(Vector3.UP,f.rng.randf_range(-.06,.06)))

func barred(b,at: Vector3,out: Vector3,wide: float,tall: float):
	var turn := Basis(Vector3.UP,atan2(out.x,out.z))
	b.f.box(at+out*.15,Vector3(wide,tall,.10),Color(b.HOLE,.4),turn)
	for s in [-1,1]:
		b.beam(at+out*.18+turn*Vector3(s*(wide*.5+.06),0,0),Vector3(.13,tall+.26,.18),b.DARK,turn)
		b.beam(at+out*.18+turn*Vector3(0,s*(tall*.5+.06),0),Vector3(wide+.30,.13,.20),b.DARK,turn)
	var n := roundi(wide/.14)
	for i in n:
		var u := (i+.5)/n*wide-wide*.5
		b.f.stick(at+out*.23+turn*Vector3(u,-tall*.5,0),at+out*.23+turn*Vector3(u,tall*.5,0),.018,.018,Color(b.IRON.lightened(.12),.3),5)

# The doorway, its leaf laid back along the wall, the fort's colours, and a key as long as
# an arm for those who cannot read.
func front(b,middle: float):
	var f = b.f
	var x := HALF.x
	for z in [DOOR.x-.10,DOOR.y+.10]:
		b.beam(Vector3(x+.06,.84,z),Vector3(.42,2.0,.24),b.DARK)
	b.beam(Vector3(x+.08,1.92,middle),Vector3(.46,.30,DOOR.y-DOOR.x+.9),b.DARK)
	b.beam(Vector3(x+.45,-.03,middle),Vector3(.9,.10,DOOR.y-DOOR.x+.1),b.SHAKE)
	# Open against the wall on the south side.
	for i in 4:
		b.beam(Vector3(x+.30,.92,DOOR.y+.44+i*.41),Vector3(.11,1.66,.395),b.LOG.darkened(.14))
	for y in [.42,1.38]:
		f.box(Vector3(x+.37,y,DOOR.y+1.04),Vector3(.04,.10,1.6),Color(b.IRON,.3))
		for i in 6:
			f.box(Vector3(x+.39,y,DOOR.y+.36+i*.27),Vector3(.04,.05,.05),Color(b.IRON.lightened(.25),.3))
	f.box(Vector3(x+.38,.92,DOOR.y+1.55),Vector3(.05,.26,.20),Color(b.IRON.lightened(.10),.3))
	# The key, on a board hung out past the eaves where it can be seen from the yard.
	var iron := Color(b.IRON.darkened(.2),.3)
	var k := Vector3(x+1.05,1.74,DOOR.y+.50)
	b.timber(Vector3(x+.05,2.14,k.z),Vector3(x+1.62,2.14,k.z),.05,.045,b.DARK,6)
	b.timber(Vector3(x+.16,1.72,k.z),Vector3(x+.62,2.12,k.z),.035,.035,b.DARK,6)
	for q in [-.36,.36]:
		f.stick(k+Vector3(q,.20,0),k+Vector3(q,.38,0),.012,.012,iron,4)
	b.beam(k,Vector3(1.02,.40,.06),b.PALE)
	for side in [-.04,.04]:
		f.box(k+Vector3(.14,0,side),Vector3(.56,.05,.03),iron)
		for i in 8:
			var a := i*TAU/8
			f.box(k+Vector3(-.25+cos(a)*.10,sin(a)*.10,side),Vector3(.09,.045,.03),iron,Basis(Vector3.BACK,a+PI*.5))
		for q in [.27,.38]:
			f.box(k+Vector3(q,-.075,side),Vector3(.055,.12,.03),iron)
	# The fort's red, on either side.
	f.u_axis = Vector3.DOWN
	f.v_axis = Vector3.BACK
	for z in [DOOR.x-.72,DOOR.y+.72]:
		var top := 2.34
		var foot := 1.15 if z<middle else 1.84
		f.plate(Vector3(x+.27,top,z-.24),Vector3(x+.27,top,z+.24),Vector3(x+.33,foot+.2,z+.22),Vector3(x+.33,foot+.2,z-.22),Vector3.RIGHT,Color(b.CLOTH,.6))
		f.plate(Vector3(x+.33,foot+.2,z-.22),Vector3(x+.33,foot+.2,z+.22),Vector3(x+.34,foot,z+.02),Vector3(x+.34,foot,z-.02),Vector3.RIGHT,Color(b.CLOTH.darkened(.1),.6))
		b.timber(Vector3(x+.24,top+.02,z-.32),Vector3(x+.24,top+.02,z+.32),.03,.03,b.DARK,6)
	# A lantern on an iron arm.
	var hook := Vector3(x+.62,1.86,DOOR.x-.28)
	f.stick(Vector3(x+.1,1.98,hook.z),Vector3(hook.x,1.98,hook.z),.018,.018,iron,5)
	f.stick(hook+Vector3(0,.12,0),hook,.008,.008,iron,4)
	f.box(hook+Vector3(0,-.02,0),Vector3(.15,.03,.15),iron)
	f.box(hook+Vector3(0,-.13,0),Vector3(.10,.18,.10),Color(Color("ffd98a"),.3))
	f.box(hook+Vector3(0,-.24,0),Vector3(.15,.03,.15),iron)

# Four slopes of shakes to a long ridge.
func hipped(b,eave: float):
	var o := Vector2(HALF.x+.72,HALF.y+.72)
	var high := eave+2.35
	var ridge := HALF.x-4.6
	var corner := [Vector3(-o.x,eave,o.y),Vector3(o.x,eave,o.y),Vector3(o.x,eave,-o.y),Vector3(-o.x,eave,-o.y)]
	var peak := [Vector3(-ridge,high,0),Vector3(ridge,high,0)]
	b.shakes(corner[0],corner[1],peak[0],peak[1],11)
	b.shakes(corner[2],corner[3],peak[1],peak[0],11)
	b.shakes(corner[1],corner[2],peak[1],peak[1],11)
	b.shakes(corner[3],corner[0],peak[0],peak[0],11)
	for i in 4:
		b.timber(corner[i]+Vector3.UP*.12,peak[1 if i in [1,2] else 0]+Vector3.UP*.17,.10,.09,b.DARK,6)
	b.timber(peak[0]+Vector3(-.35,.14,0),peak[1]+Vector3(.35,.14,0),.13,.12,b.DARK,7)
	# Rafter ends under the eaves, and poles laid on top against the wind.
	var n := 15
	for i in n:
		var at := lerpf(-HALF.x+.3,HALF.x-.3,float(i)/(n-1))
		for s in [-1,1]:
			b.beam(Vector3(at,eave-.07,s*(HALF.y+.36)),Vector3(.13,.13,.74),b.DARK)
	for s in [-1,1]:
		var t := .34
		b.timber(Vector3(lerpf(-o.x,-ridge,t)+.2,lerpf(eave,high,t)+.17,s*lerpf(o.y,0,t)),Vector3(lerpf(o.x,ridge,t)-.2,lerpf(eave,high,t)+.17,s*lerpf(o.y,0,t)),.075,.065,b.DARK,6)

func chimney(b):
	var y := 2.2
	while y<5.15:
		for k in 4:
			var turn := Basis(Vector3.UP,k*PI*.5)
			b.f.box(Vector3(HEARTH.x,y+.10,HEARTH.y+.35)+turn*Vector3(.33,0,.06*(1 if k%2 else -1)),Vector3(.30,.22,.74)*b.f.rng.randf_range(.95,1.05),Color(STONE.darkened(b.f.rng.randf()*.35),b.f.rng.randf()),turn)
		y += .21
	b.f.box(Vector3(HEARTH.x,5.14,HEARTH.y+.35),Vector3(.5,.05,.5),Color(b.HOLE,.2))

# ------------------------------------------------------------ from inside

func interior() -> ArrayMesh:
	var b = Heavy.new()
	b.f = Forge.new(77)
	b.f.grain = 1.0
	floors(b)
	walls(b)
	grille(b)
	for i in CELLS.size()-1:
		open_cell(b,i)
	shut_cells(b)
	guard_room(b)
	corner(b)
	var mesh: ArrayMesh = b.f.finish(Jetty.look())
	b.f = null
	b.free()
	var fire := Flame.new()
	fire.name = "_Flame"
	fire.position = Vector3(HEARTH.x,.24,HEARTH.y+.05)
	fire.bed = .28
	fire.smoke = 0
	fire.embers = 7
	room.add_child(fire)
	return mesh

func floors(b):
	var f = b.f
	# Boards where the guards live, worn pale between the door and the gate.
	var n := 27
	for i in n:
		var z := -4.85+i*9.7/(n-1)
		var x := BARS
		while x<9.7:
			var to := minf(9.75,x+f.rng.randf_range(1.8,3.6))
			var worn: float = clampf(1.0-absf(z-.35)/1.5,0,1)
			b.beam(Vector3((x+to)*.5,0,z),Vector3(to-x-.014,.05,.36),b.LOG.darkened(.16).lerp(b.PALE,worn*.45+f.rng.randf()*.14))
			x = to
	b.beam(Vector3(9.95,-.01,(DOOR.x+DOOR.y)*.5),Vector3(.55,.07,DOOR.y-DOOR.x),b.SHAKE)
	# Flags beyond the bars, laid as they came, over dark earth.
	f.box(Vector3((BARS-HALF.x)*.5,-.03,0),Vector3(BARS+HALF.x,.08,9.9),Color(Color("4c463f"),.5))
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.BACK
	var row_ := 0
	var z := -4.9
	while z<4.85:
		var deep: float = f.rng.randf_range(.50,.72)
		if z+deep>4.6:
			deep = 4.9-z
		var x: float = -9.75+(.0 if row_%2 else -.3)
		while x<BARS-.05:
			var to: float = minf(BARS-.02,x+f.rng.randf_range(.52,1.0))
			var a: float = maxf(x,-9.75)
			if to-a>.06:
				var lift: float = .016+f.rng.randf()*.014
				var tone := Color(FLAG.darkened(f.rng.randf()*.20+(.16 if z>BACK else .0)),f.rng.randf())
				f.plate(Vector3(a+.012,lift,z+.012),Vector3(to-.018,lift,z+.02),Vector3(to-.014,lift,z+deep-.016),Vector3(a+.02,lift,z+deep-.012),Vector3.UP,tone)
			x = to
		z += deep
		row_ += 1

# Whole behind, where nothing is hidden by them; to the knee where the eye comes in.
func walls(b):
	var x := HALF.x
	var z := HALF.y
	for i in 6:
		var y := .13+i*.27
		b.timber(Vector3(-x,y,-z),Vector3(BARS,y,-z),.15,.145,b.LOG.darkened(.10))
		b.timber(Vector3(BARS,y,-z),Vector3(x,y,-z),.145,.15,b.LOG)
		b.timber(Vector3(-x,y+.13,-z),Vector3(-x,y+.13,z),.15,.145,b.LOG.darkened(.10))
	b.beam(Vector3(0,.80,-z+.07),Vector3(x*2,1.56,.11),b.CHINK.darkened(.45))
	b.beam(Vector3(-x+.07,.80,0),Vector3(.11,1.56,z*2),b.CHINK.darkened(.45))
	for i in 2:
		var y := .02+i*.15
		b.timber(Vector3(-x,y,z),Vector3(x,y,z),.14,.13,b.LOG.darkened(.05))
		b.timber(Vector3(x,y,-z),Vector3(x,y,DOOR.x),.14,.13)
		b.timber(Vector3(x,y,DOOR.y),Vector3(x,y,z),.14,.13)
	for q in [DOOR.x,DOOR.y]:
		b.timber(Vector3(x,-.1,q),Vector3(x,.52,q),.14,.13,b.DARK)
	# The sky, in small squares.
	for i in CELLS.size()-1:
		window(b,Vector3((CELLS[i]+CELLS[i+1])*.5+.3,1.24,-z+.15))

func window(b,at: Vector3):
	b.f.box(at,Vector3(.46,.36,.04),Color(Color("8fa9b4"),.3))
	b.beam(at+Vector3(0,.22,.03),Vector3(.66,.10,.12),b.DARK)
	b.beam(at+Vector3(0,-.22,.03),Vector3(.66,.10,.14),b.DARK)
	for s in [-1,1]:
		b.beam(at+Vector3(s*.28,0,.03),Vector3(.10,.5,.12),b.DARK)
	for i in 3:
		b.f.stick(at+Vector3((i-1)*.14,-.2,.06),at+Vector3((i-1)*.14,.2,.06),.018,.018,Color(b.IRON,.3),5)

const TALL := 1.55
# Iron from the floor to a rail, from a to b.
func bars(b,a: Vector2,to: Vector2,high:=TALL):
	var n := maxi(1,roundi(a.distance_to(to)/.175))
	var iron := Color(b.IRON.lightened(.10),.35)
	for i in n+1:
		var p := a.lerp(to,float(i)/n)
		b.f.stick(Vector3(p.x,.0,p.y),Vector3(p.x,high,p.y),.021,.021,iron,5)
	for y in [.16,high-.28]:
		rail(b,a,to,y,Vector2(.055,.035),iron)

func rail(b,a: Vector2,to: Vector2,y: float,thick_: Vector2,tone: Color):
	var turn := Basis(Vector3.UP,-(to-a).angle())
	var at := (a+to)*.5
	b.f.box(Vector3(at.x,y,at.y),Vector3(a.distance_to(to),thick_.y,thick_.x),tone,turn)

func post(b,at: Vector2,high:=TALL+.06):
	b.timber(Vector3(at.x,-.05,at.y),Vector3(at.x,high,at.y),.085,.08,b.DARK,8)

func sill(b,a: Vector2,to: Vector2,high:=TALL):
	b.timber(Vector3(a.x,high,a.y),Vector3(to.x,high,to.y),.075,.075,b.DARK,7)

# A barred leaf, standing open flat against its neighbour.
func leaf(b,a: Vector2,to: Vector2):
	bars(b,a,to,TALL-.10)
	var iron := Color(b.IRON.lightened(.16),.35)
	for p in [a,to]:
		b.f.stick(Vector3(p.x,.05,p.y),Vector3(p.x,TALL-.08,p.y),.035,.035,iron,6)
	rail(b,a,to,TALL-.10,Vector2(.06,.05),iron)
	var lock: Vector2 = to.lerp(a,.10)
	b.f.box(Vector3(lock.x,.80,lock.y),Vector3(.16,.22,.16),Color(b.IRON.lightened(.05),.3))

func grille(b):
	bars(b,Vector2(BARS,-4.85),Vector2(BARS,GATE.x))
	bars(b,Vector2(BARS,GATE.y),Vector2(BARS,4.85))
	for z in [-4.85,-2.6,GATE.x,GATE.y,2.95,4.85]:
		post(b,Vector2(BARS,z))
	sill(b,Vector2(BARS,-4.95),Vector2(BARS,4.95))
	leaf(b,Vector2(BARS+.17,GATE.y+.06),Vector2(BARS+.17,GATE.y+1.34))

func open_cell(b,i: int):
	var f = b.f
	var west: float = CELLS[i]
	var east: float = CELLS[i+1]
	var from := west+(.12 if i==0 else 0.0)
	bars(b,Vector2(from,FRONT),Vector2(west+WAY[0],FRONT))
	bars(b,Vector2(west+WAY[1],FRONT),Vector2(east,FRONT))
	for x in [from,west+WAY[0],west+WAY[1]]:
		post(b,Vector2(x,FRONT))
	sill(b,Vector2(west,FRONT),Vector2(east,FRONT))
	if i>0:
		bars(b,Vector2(west,-4.85),Vector2(west,FRONT))
		sill(b,Vector2(west,-4.9),Vector2(west,FRONT))
	leaf(b,Vector2(west+WAY[0]-.06,FRONT+.15),Vector2(west+WAY[0]-1.14,FRONT+.15))
	# One bed over another, and straw for whoever comes third.
	var x := west+.62
	for s in [-1,1]:
		for z in [-4.72,-2.88]:
			b.beam(Vector3(x+s*.40,.62,z),Vector3(.08,1.24,.08),b.DARK)
	for y in [.30,.92]:
		b.beam(Vector3(x,y-.07,-3.8),Vector3(.84,.07,1.9),b.LOG.darkened(.12))
		f.box(Vector3(x,y+.01,-3.8),Vector3(.72,.10,1.76),Color(STRAW.darkened(.12+f.rng.randf()*.1),.4))
		if (i+int(y*3))%3!=2:
			f.box(Vector3(x+.02,y+.07,-3.55+f.rng.randf()*.2),Vector3(.76,.05,1.05),Color(BLANKET[(i+int(y*2))%3],.4),Basis(Vector3.UP,f.rng.randf_range(-.10,.10)))
		f.box(Vector3(x,y+.09,-4.48),Vector3(.44,.10,.28),Color(Color("cfc6b2"),.4),Basis(Vector3.UP,f.rng.randf_range(-.2,.2)))
	straw(b,Vector3(east-.75,0,-4.2),.52,34)
	bucket(b,Vector3(east-.38,0,-2.0))
	# What people do with a nail and an evening.
	var wall := Vector3(west+1.45,.72+.06*(i%2),-HALF.y+.165)
	if i==2:
		for s in 5:
			f.box(wall+Vector3(s*.07,0,0),Vector3(.010,.28,.02),Color(b.PALE,.3))
			f.box(wall+Vector3(.14,-.14+s*.07,0),Vector3(.28,.010,.02),Color(b.PALE,.3))
	else:
		tally(b,wall,[13,5,0,21][i])

func tally(b,at: Vector3,days: int):
	for k in days:
		var five := k%5==4
		var p := at+Vector3((k/5%3)*.26+(k%5)*.042,-(k/15)*.18,0)
		b.f.box(p-Vector3(.10 if five else .0,0,0),Vector3(.012,.20 if five else .12,.02),Color(b.PALE.lightened(.1),.3),Basis(Vector3.BACK,1.05 if five else .0))

func straw(b,at: Vector3,r: float,n: int):
	for k in n:
		var a: float = b.f.rng.randf()*TAU
		var d: float = sqrt(b.f.rng.randf())*r
		var p := at+Vector3(cos(a)*d*1.2,.045+.05*(1-d/r)+b.f.rng.randf()*.03,sin(a)*d)
		b.f.box(p,Vector3(.38,.022,.05),Color(STRAW.darkened(b.f.rng.randf()*.25),.4),Basis(Vector3.UP,b.f.rng.randf()*PI)*Basis(Vector3.BACK,b.f.rng.randf_range(-.12,.12)))

func bucket(b,at: Vector3):
	b.f.stick(at+Vector3(0,.02,0),at+Vector3(0,.30,0),.12,.155,Color(b.LOG.darkened(.15),.4),10)
	b.f.stick(at+Vector3(0,.17,0),at+Vector3(0,.205,0),.150,.155,Color(b.IRON,.3),10)
	b.f.disc(at+Vector3(0,.305,0),Vector3.UP,.13,Color(b.HOLE.lightened(.1),.3),10)

# Squared stone to the knee, so that one can see down into them, but the doors at their
# full height, with a hatch for the bread.
func shut_cells(b):
	var f = b.f
	var z := BACK
	var laid := func(a: Vector2,to: Vector2):
		var n := maxi(1,roundi(a.distance_to(to)/.46))
		var along := (to-a)/n
		var turn := Basis(Vector3.UP,-along.angle())
		for row_ in 3:
			for k in n+(row_%2):
				var t0 := clampf(k-(.5 if row_%2 else 0.0),0,n)
				var t1 := clampf(k+1-(.5 if row_%2 else 0.0),0,n)
				var p := a+along*(t0+t1)*.5
				f.box(Vector3(p.x,.09+row_*.19,p.y),Vector3(along.length()*(t1-t0)-.012,.182,.34*f.rng.randf_range(.94,1.05)),Color(STONE.darkened(.06+f.rng.randf()*.26),f.rng.randf()),turn)
	for i in cells():
		var west: float = SHUT[i]
		var middle: float = (west+SHUT[i+1])*.5+.1
		laid.call(Vector2(west+(.15 if i==0 else .17),z),Vector2(middle-.50,z))
		laid.call(Vector2(middle+.50,z),Vector2(SHUT[i+1]+.17,z))
		laid.call(Vector2(SHUT[i+1],z+.17),Vector2(SHUT[i+1],HALF.y-.12))
		shut_door(b,Vector3(middle,0,z),i)
		# A plank on chains, a blanket, a bucket. That is all.
		var bed := Vector3(west+.50,.34,3.75)
		b.beam(bed,Vector3(.52,.06,1.7),b.LOG.darkened(.2))
		f.box(bed+Vector3(0,.05,.28),Vector3(.50,.05,.9),Color(BLANKET[i%3].darkened(.1),.4),Basis(Vector3.UP,.05*(i%3-1)))
		for q in [-.75,.75]:
			b.f.stick(bed+Vector3(.24,.02,q),bed+Vector3(-.24,.26,q),.014,.014,Color(b.IRON,.3),4)
		bucket(b,Vector3(SHUT[i+1]-.40,0,4.55))
		straw(b,Vector3(SHUT[i+1]-.75,0,2.75),.26,9)

func shut_door(b,at: Vector3,i: int):
	var f = b.f
	for s in [-1,1]:
		b.beam(at+Vector3(s*.56,.80,0),Vector3(.14,1.66,.36),b.DARK)
	b.beam(at+Vector3(0,1.66,0),Vector3(1.34,.16,.40),b.DARK)
	for k in 4:
		b.beam(at+Vector3(-.365+k*.243,.55,0),Vector3(.236,1.06,.12),b.LOG.darkened(.22))
		if k in [0,3]:
			b.beam(at+Vector3(-.365+k*.243,1.34,0),Vector3(.236,.50,.12),b.LOG.darkened(.22))
	b.beam(at+Vector3(0,1.52,0),Vector3(.5,.13,.12),b.LOG.darkened(.22))
	for k in 4:
		f.stick(at+Vector3(-.18+k*.12,1.06,0),at+Vector3(-.18+k*.12,1.48,0),.018,.018,Color(b.IRON.lightened(.1),.3),5)
	for side in [-1,1]:
		for y in [.28,.92]:
			f.box(at+Vector3(0,y,side*.07),Vector3(.98,.10,.03),Color(b.IRON,.3))
			for k in 5:
				f.box(at+Vector3(-.40+k*.2,y,side*.085),Vector3(.04,.04,.03),Color(b.IRON.lightened(.3),.3))
	# Two bolts and a lock on the passage side, and a number in white.
	f.box(at+Vector3(.34,.62,-.09),Vector3(.20,.24,.06),Color(b.IRON.lightened(.08),.3))
	f.box(at+Vector3(.34,1.18,-.09),Vector3(.36,.06,.06),Color(b.IRON.lightened(.2),.3))
	for k in i+1:
		f.box(at+Vector3((k-i*.5)*.09,.70,.08),Vector3(.022,.16,.02),Color(Color("d9d3c4"),.3))

func guard_room(b):
	var f = b.f
	# The hearth.
	var h := HEARTH
	for s in [-1,1]:
		for k in 6:
			f.box(Vector3(h.x+s*.86,.12+k*.25,h.y-.02),Vector3(.38,.25,.86)*f.rng.randf_range(.95,1.05),Color(STONE.darkened(f.rng.randf()*.34),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.06,.06)))
	for k in 6:
		f.box(Vector3(h.x,.12+k*.24,h.y-.34),Vector3(1.4,.24,.2),Color(Color("4a4440").darkened(f.rng.randf()*.3),f.rng.randf()))
	for k in 6:
		f.box(Vector3(h.x-.80+k*.32,.05,h.y+.52),Vector3(.30,.13,.40),Color(STONE.darkened(f.rng.randf()*.3),f.rng.randf()))
	b.beam(Vector3(h.x,1.60,h.y+.05),Vector3(2.3,.20,.72),b.DARK)
	for k in 4:
		b.timber(Vector3(h.x-.38,.15+.05*(k%2),h.y-.16+k*.12),Vector3(h.x+.38,.17+.05*(k%2),h.y-.14+k*.12),.07,.065,Color("4a3326"),7)
	for k in 3:
		f.stick(Vector3(h.x-.7+k*.28,1.70,h.y+.05),Vector3(h.x-.7+k*.28,1.84,h.y+.05),.055,.065,Color([Color("8d5a3c"),Color("5c7a78"),Color("b89a5c")][k],.4),8)
	b.timber(Vector3(h.x+1.25,-.02,h.y+.25),Vector3(h.x+1.20,1.05,h.y-.1),.018,.018,b.IRON,5)
	# The table: the ledger, a candle, a mug, the dice nobody admits to, and last week's pie.
	var t := Vector3(TABLE.x,0,TABLE.y)
	for k in 4:
		b.beam(t+Vector3(0,.50,-.33+k*.22),Vector3(2.2,.06,.212),b.PALE.lerp(b.LOG,.35+f.rng.randf()*.4))
	for sx in [-1,1]:
		for sz in [-1,1]:
			b.beam(t+Vector3(sx*.92,.24,sz*.32),Vector3(.10,.48,.10),b.DARK)
	for s in [-1,1]:
		f.box(t+Vector3(s*.15-.1,.555,-.08),Vector3(.29,.03,.38),Color(Color("e9dfc6"),.3),Basis(Vector3.BACK,-s*.06))
	f.box(t+Vector3(-.1,.537,-.08),Vector3(.64,.014,.42),Color(Color("5b2f28"),.3))
	for k in 5:
		for s in [-1,1]:
			f.box(t+Vector3(s*.15-.1,.574,-.20+k*.06),Vector3(.20,.004,.012),Color(Color("57493a"),.3),Basis(Vector3.BACK,-s*.06))
	f.stick(t+Vector3(.48,.53,-.16),t+Vector3(.48,.545,-.16),.075,.075,Color(b.IRON,.3),9)
	f.stick(t+Vector3(.48,.54,-.16),t+Vector3(.48,.70,-.16),.026,.022,Color("fff0c0"),6)
	f.stick(t+Vector3(.80,.53,.12),t+Vector3(.80,.67,.12),.055,.062,Color(Color("7a6a55"),.4),9)
	for k in 2:
		f.box(t+Vector3(-.62+k*.11,.555,.14+k*.06),Vector3(.05,.05,.05),Color(Color("efe6d2"),.3),Basis(Vector3.UP,k*.7+.3))
	f.stick(t+Vector3(-.84,.53,-.12),t+Vector3(-.84,.58,-.12),.11,.15,Color(Color("b07a3e"),.4),10)
	# A stool behind it, and one before for whoever has to answer.
	for q in [Vector3(0,0,-.92),Vector3(.5,0,.95)]:
		f.stick(t+q+Vector3(0,.28,0),t+q+Vector3(0,.33,0),.19,.19,Color(b.LOG,.4),10)
		for k in 3:
			var a := k*TAU/3+.4
			b.timber(t+q+Vector3(cos(a)*.17,0,sin(a)*.17),t+q+Vector3(cos(a)*.10,.29,sin(a)*.10),.025,.025,b.DARK,5)
	# Every key has its peg but one.
	var wall := Vector3(5.5,1.16,-HALF.y+.17)
	b.beam(wall,Vector3(1.7,.62,.05),b.PALE.darkened(.18))
	for k in 12:
		var p := wall+Vector3(-.68+(k%6)*.272,.17-.29*(k/6),.05)
		f.box(p,Vector3(.025,.025,.07),Color(b.DARK,.3))
		if k!=8:
			f.stick(p+Vector3(0,-.02,.02),p+Vector3(0,-.02,.035),.036,.036,Color(b.IRON.lightened(.2),.3),7)
			f.box(p+Vector3(0,-.11,.028),Vector3(.016,.14,.016),Color(b.IRON.lightened(.2),.3))
			f.box(p+Vector3(.022,-.165,.028),Vector3(.045,.03,.016),Color(b.IRON.lightened(.2),.3))
	# Spears where a hand can find them.
	b.beam(Vector3(4.05,.62,-4.62),Vector3(1.0,.08,.10),b.DARK)
	for s in [-1,1]:
		b.timber(Vector3(4.05+s*.48,0,-4.60),Vector3(4.05+s*.48,1.0,-4.72),.045,.04,b.DARK,6)
	for k in 4:
		var x := 3.74+k*.21
		b.timber(Vector3(x,.0,-4.42),Vector3(x+.02,1.85,-4.78),.018,.016,b.LOG,6)
		f.stick(Vector3(x+.02,1.84,-4.78),Vector3(x+.02,1.93,-4.80),.012,.032,b.IRON.lightened(.35),4)
		f.stick(Vector3(x+.02,1.93,-4.80),Vector3(x+.02,2.12,-4.83),.032,.002,b.IRON.lightened(.45),4)
	# A bench along the near wall, with helms on it, and the box of what was taken off people.
	b.beam(Vector3(5.2,.30,4.55),Vector3(2.5,.06,.40),b.PALE.lerp(b.LOG,.6))
	for s in [-1,1]:
		b.beam(Vector3(5.2+s*1.05,.14,4.55),Vector3(.08,.28,.34),b.DARK)
	for k in 2:
		var p := Vector3(4.55+k*.55,.33,4.55)
		f.stick(p,p+Vector3(0,.10,0),.135,.13,Color(b.IRON.lightened(.28),.3),10)
		f.stick(p+Vector3(0,.10,0),p+Vector3(0,.19,0),.13,.04,Color(b.IRON.lightened(.34),.3),10)
	f.box(Vector3(5.95,.37,4.55),Vector3(.5,.08,.30),Color(b.CLOTH,.4),Basis(Vector3.UP,.12))
	var box_at := Vector3(8.2,0,4.42)
	b.beam(box_at+Vector3(0,.05,0),Vector3(1.7,.08,.72),b.LOG.darkened(.2))
	for s in [-1,1]:
		b.beam(box_at+Vector3(0,.24,s*.34),Vector3(1.7,.40,.06),b.LOG)
		b.beam(box_at+Vector3(s*.83,.24,0),Vector3(.06,.40,.72),b.LOG)
		b.beam(box_at+Vector3(s*.45,.24,-.38),Vector3(.10,.42,.03),b.IRON)
	# A trumpet, a fishing rod, a duck on wheels, and a good many spoons.
	f.stick(box_at+Vector3(-.55,.34,.05),box_at+Vector3(-.10,.50,-.05),.02,.025,Color(Color("c9973f"),.3),7)
	f.stick(box_at+Vector3(-.10,.50,-.05),box_at+Vector3(.06,.555,-.085),.025,.10,Color(Color("d8a84c"),.3),9)
	b.timber(box_at+Vector3(-.7,.30,.22),box_at+Vector3(.95,.86,.16),.018,.008,b.PALE,5)
	var duck := box_at+Vector3(.42,.46,-.06)
	f.box(duck,Vector3(.26,.13,.14),Color(Color("d9b24a"),.3))
	f.box(duck+Vector3(.12,.11,0),Vector3(.11,.11,.10),Color(Color("d9b24a"),.3))
	f.box(duck+Vector3(.20,.10,0),Vector3(.08,.03,.07),Color(Color("b5562c"),.3))
	for k in 7:
		var p := box_at+Vector3(-.62+k*.20,.38,-.18+.05*(k%3))
		b.timber(p,p+Vector3(.03,.17,.03),.010,.012,b.PALE,4)
		f.box(p+Vector3(.035,.20,.035),Vector3(.05,.07,.02),Color(b.PALE,.3))

# Where the warder sits, between the last shut door and the bars.
func corner(b):
	var f = b.f
	var at := Vector3(2.55,0,4.45)
	f.stick(at,at+Vector3(0,.30,0),.24,.29,Color(b.LOG,.2),11)
	f.stick(at+Vector3(0,.30,0),at+Vector3(0,.60,0),.29,.24,Color(b.LOG.darkened(.08),.3),11)
	for y in [.12,.48]:
		f.stick(at+Vector3(0,y,0),at+Vector3(0,y+.04,0),.285,.29,Color(b.IRON,.3),11)
	f.disc(at+Vector3(0,.605,0),Vector3.UP,.23,Color(b.PALE.darkened(.1),.3),11)
	# Bread for six, a jug, and the cards, which is how the duck was lost.
	f.box(at+Vector3(-.06,.65,-.05),Vector3(.24,.09,.14),Color(Color("b07a3e"),.3),Basis(Vector3.UP,.5))
	f.stick(at+Vector3(.11,.61,.08),at+Vector3(.11,.79,.08),.06,.04,Color(Color("7c8a86"),.4),8)
	var seat := Vector3(1.25,0,4.55)
	b.beam(seat+Vector3(0,.30,0),Vector3(1.1,.06,.36),b.PALE.lerp(b.LOG,.5))
	for s in [-1,1]:
		b.beam(seat+Vector3(s*.45,.14,0),Vector3(.07,.28,.30),b.DARK)
	# Two lanterns on posts, for the whole passage.
	var iron := Color(b.IRON,.3)
	for x in [CELLS[1],CELLS[3]]:
		var p := Vector2(x,FRONT)
		var hook := Vector3(x,TALL+.30,FRONT+.26)
		f.stick(Vector3(p.x,TALL,p.y),Vector3(p.x,TALL+.34,p.y),.02,.02,iron,5)
		f.stick(Vector3(p.x,TALL+.33,p.y),hook+Vector3(0,.03,0),.016,.016,iron,5)
		f.box(hook+Vector3(0,-.04,0),Vector3(.15,.03,.15),iron)
		f.box(hook+Vector3(0,-.15,0),Vector3(.10,.18,.10),Color(Color("ffd98a"),.3))
		f.box(hook+Vector3(0,-.26,0),Vector3(.15,.03,.15),iron)
