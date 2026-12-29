@tool
extends "res://world/pieces/walk_in.gd"

# The Overdue in Sinners Refuge, where everybody eats: one long low room under turf, a
# hearth one could roast a grudge in, and one table. The south side has no wall, since
# somebody was always holding the door. What there is inside shows from the green; from
# within, the roof goes as every other house's does (walk_in.gd).

const Shell = preload("res://world/pieces/overdue_shell.gd")
const Refuge = preload("res://world/pieces/refuge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const Forge = preload("res://world/pieces/forge.gd")
const HALF := Vector2(6.2,2.5)
const OPEN := Vector2(-3.4,1.8)
const TABLE := Vector3(-2.9,3.1,-.45)      # from, to, and how far back
const HEARTH := Vector2(-5.75,-.35)
static var _shell := []
static var lifted := false                  # the roof is off just now, for whoever sits on it (neighbors.gd)
var skin: Material

func automatic() -> Array:
	var out := []
	row(out,Vector2(-HALF.x,-HALF.y),Vector2(HALF.x,-HALF.y),.14)
	for s in [-1,1]:
		row(out,Vector2(s*HALF.x,-HALF.y),Vector2(s*HALF.x,HALF.y),.14)
	row(out,Vector2(-HALF.x,HALF.y),Vector2(OPEN.x,HALF.y),.14)
	row(out,Vector2(OPEN.y,HALF.y),Vector2(HALF.x,HALF.y),.14)
	for x in [-1.67,.07]:
		out.append(Vector3(x,HALF.y,.13))
	row(out,Vector2(TABLE.x,TABLE.z),Vector2(TABLE.y,TABLE.z),.36)
	row(out,Vector2(HEARTH.x,HEARTH.y-.75),Vector2(HEARTH.x,HEARTH.y+.75),.45)
	row(out,Vector2(5.45,-1.9),Vector2(5.45,1.5),.42)
	row(out,Vector2(-3.5,-2.2),Vector2(-1.9,-2.2),.22)
	out.append(Vector3(4.0,3.55,.2))
	return out

func _ready():
	if _shell.is_empty():
		var s = Shell.new()
		s.half = Vector2(HALF.y,HALF.x)
		s.rows = 8
		s.over = .5
		s.arms = false
		s.number = 19
		_shell = [s.build(),s.grass(),s.pipe_top()]
		s.free()
	$Model.mesh = _shell[0]
	$Model.rotation.y = -PI*.5
	$_Grass.rotation.y = -PI*.5
	$_Grass.multimesh = _shell[1]
	$_Grass.material_override = Shell.green()
	$_Grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$_Grass.visibility_range_end = 90.0
	$_Smoke.position = $Model.basis*_shell[2]
	doors = [[Vector2(OPEN.x+.1,HALF.y),Vector2(OPEN.y-.1,HALF.y)]]
	low = 1.0
	lintel = 1.7
	thick = Vector3(.2,.2,1.7)
	# walk_in.gd asks the first surface for its paint, and this has none of that kind.
	$Model.set_surface_override_material(0,Forge.paint())
	prepare(HALF,4.0)
	$Model.set_surface_override_material(0,null)
	if room:
		room.mesh = interior()
		skin = shell.material_override
		dress()

func _process(dt: float):
	if not stream or not skin:
		super(dt)
		return
	shell.material_override = skin
	super(dt)
	dress()

# The wood and the turf as they are, until the roof begins to go.
func dress():
	room.visible = true
	$_Grass.visible = reveal<=0
	$_Smoke.visible = reveal<=0
	lifted = reveal>.3
	if reveal<=0:
		shell.material_override = null
	else:
		shell.material_overlay = null

func _exit_tree():
	super()
	lifted = false

func on_porch(local: Vector3,margin: float) -> bool:
	return local.x>OPEN.x-margin and local.x<OPEN.y+margin and local.z>0 and local.z<3.1+margin

func interior() -> ArrayMesh:
	var b = Refuge.new()
	b.f = Forge.new(41)
	b.f.grain = 1.0
	var f = b.f
	# Boards, worn pale along the way everybody takes.
	for i in 20:
		var z := -2.4+i*.25
		var x := -6.1
		while x<6.0:
			var to := minf(6.1,x+f.rng.randf_range(2.2,4.0))
			b.beam(Vector3((x+to)*.5,.0,z),Vector3(to-x-.012,.05,.242),b.LOG.lerp(b.PALE,.25+f.rng.randf()*.35 if i>12 else f.rng.randf()*.3))
			x = to
	b.beam(Vector3((OPEN.x+OPEN.y)*.5,-.02,2.72),Vector3(OPEN.y-OPEN.x,.10,.5),b.SHAKE)
	# Walls: whole behind and at the hearth's end, and to the knee where the eye comes in.
	for i in 5:
		var y := .12+i*.27
		b.timber(Vector3(-6.2,y,-2.5),Vector3(6.2,y,-2.5),.145,.14)
		b.timber(Vector3(-6.2,y+.13,-2.5),Vector3(-6.2,y+.13,2.5),.145,.14)
	for i in 2:
		b.timber(Vector3(6.2,.02+i*.13,-2.5),Vector3(6.2,.02+i*.13,2.5),.13,.12)
		b.timber(Vector3(-6.2,.02+i*.13,2.5),Vector3(OPEN.x,.02+i*.13,2.5),.13,.12)
		b.timber(Vector3(OPEN.y,.02+i*.13,2.5),Vector3(6.2,.02+i*.13,2.5),.13,.12)
	b.beam(Vector3(0,.66,-2.42),Vector3(12.3,1.3,.12),b.LOG.darkened(.12))
	b.beam(Vector3(-6.12,.7,0),Vector3(.12,1.3,4.9),b.LOG.darkened(.12))
	for x in [-1.67,.07]:
		b.timber(Vector3(x,-.1,2.5),Vector3(x,.42,2.5),.12,.12)
	# The hearth: field stone, as wide as a cart, with a pot over it that has never been empty.
	for s in [-1,1]:
		for k in 5:
			f.box(Vector3(-5.72,.12+k*.25,HEARTH.y+s*.98),Vector3(.86,.25,.36)*f.rng.randf_range(.95,1.05),Color(b.STONE.darkened(f.rng.randf()*.4),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.07,.07)))
	for k in 6:
		f.box(Vector3(-6.0,.12+k*.22,HEARTH.y),Vector3(.24,.22,1.7),Color(Color("4a4440").darkened(f.rng.randf()*.3),f.rng.randf()))
	for k in 7:
		f.box(Vector3(-5.22,.05,HEARTH.y-.9+k*.3),Vector3(.42,.14,.28),Color(b.STONE.darkened(f.rng.randf()*.3),f.rng.randf()))
	b.beam(Vector3(-5.62,1.42,HEARTH.y),Vector3(.62,.2,2.6),b.DARK)
	for i in 4:
		b.timber(Vector3(-5.95+i*.13,.16+.05*(i%2),HEARTH.y-.5),Vector3(-5.9+i*.13,.18+.05*(i%2),HEARTH.y+.45),.075,.07,Color("4a3326"),7)
	b.timber(Vector3(-5.7,1.3,HEARTH.y+.05),Vector3(-5.7,.92,HEARTH.y+.05),.015,.015,b.IRON,5)
	f.stick(Vector3(-5.7,.60,HEARTH.y+.05),Vector3(-5.7,.92,HEARTH.y+.05),.20,.26,Color(b.IRON,.3),12)
	f.stick(Vector3(-5.7,.90,HEARTH.y+.05),Vector3(-5.7,.925,HEARTH.y+.05),.22,.22,Color(Color("a8743a"),.3),12)
	for k in 4:
		f.stick(Vector3(-5.5,1.52,HEARTH.y-.9+k*.5),Vector3(-5.5,1.66,HEARTH.y-.9+k*.5),.06,.07,Color([Color("8d5a3c"),Color("5c7a78"),Color("b89a5c"),Color("7d4a4a")][k],.4),8)
	# One table. It was three until people would sit at the wrong one.
	for k in 4:
		var x := TABLE.x
		while x<TABLE.y-.1:
			var to := minf(TABLE.y,x+f.rng.randf_range(1.9,3.2))
			b.beam(Vector3((x+to)*.5,.47,TABLE.z-.30+k*.20),Vector3(to-x-.01,.06,.193),b.PALE.lerp(b.LOG,.35+f.rng.randf()*.4))
			x = to
	for i in 5:
		var x := lerpf(TABLE.x+.3,TABLE.y-.3,i/4.0)
		for s in [-1,1]:
			b.timber(Vector3(x,.0,TABLE.z+s*.30),Vector3(x,.45,TABLE.z-s*.12),.04,.04,b.DARK,6)
	for s in [-1,1]:
		b.beam(Vector3((TABLE.x+TABLE.y)*.5,.27,TABLE.z+s*.72),Vector3(TABLE.y-TABLE.x-.1,.05,.24),b.PALE.lerp(b.LOG,.6))
		for i in 4:
			b.beam(Vector3(lerpf(TABLE.x+.35,TABLE.y-.35,i/3.0),.13,TABLE.z+s*.72),Vector3(.07,.26,.2),b.DARK)
	# Laid for everybody, and one more.
	for i in 6:
		for s in [-1,1]:
			var at := Vector3(TABLE.x+.45+i*1.02,.505,TABLE.z+s*.24)
			f.stick(at,at+Vector3(0,.055,0),.055,.095,Color([Color("9c6b45"),Color("7f5637"),Color("b28a58")][(i+s)%3],.4),9)
			f.stick(at+Vector3(0,.045,0),at+Vector3(0,.05,0),.08,.08,Color(Color("a86f35"),.4),9)
			b.timber(at+Vector3(.12,.012,-.05),at+Vector3(.14,.012,.10),.010,.012,b.PALE,4)
			if (i+s)%2:
				f.stick(at+Vector3(.2,0,-s*.08),at+Vector3(.2,.11,-s*.08),.04,.045,Color(Color("6f6a5e"),.4),8)
	for x in [-1.6,.6,2.4]:
		f.stick(Vector3(x,.505,TABLE.z),Vector3(x,.52,TABLE.z),.07,.07,Color(b.IRON,.3),8)
		f.stick(Vector3(x,.52,TABLE.z),Vector3(x,.68,TABLE.z),.025,.022,Color("fff0c0"),6)
	f.box(Vector3(-.4,.55,TABLE.z),Vector3(.36,.12,.18),Color(Color("b07a3e"),.3),Basis(Vector3.UP,.3))
	f.box(Vector3(-.12,.53,TABLE.z+.05),Vector3(.10,.08,.17),Color(Color("d9b678"),.3),Basis(Vector3.UP,.5))
	# Shelves, a dresser that came by canoe, and barrels.
	b.beam(Vector3(-2.7,.42,-2.2),Vector3(1.8,.84,.36),b.LOG)
	b.beam(Vector3(-2.7,.86,-2.18),Vector3(1.95,.06,.46),b.PALE)
	for i in 7:
		f.stick(Vector3(-3.4+i*.23,.89,-2.2),Vector3(-3.4+i*.23,1.02+.05*(i%3),-2.2),.07,.055,Color([Color("5c7a78"),Color("9c6b45"),Color("8d8776"),Color("7a4c3c")][i%4],.3),8)
	b.beam(Vector3(1.2,1.0,-2.32),Vector3(3.4,.05,.24),b.PALE.lerp(b.LOG,.4))
	for i in 11:
		f.stick(Vector3(-.3+i*.29,1.03,-2.3),Vector3(-.3+i*.29,1.10+.04*(i%2),-2.3),.05,.085,Color([Color("9c6b45"),Color("7f5637"),Color("b28a58")][i%3],.4),8)
	for i in 3:
		var at := Vector3(3.55+i*.42,0,-2.1+.05*(i%2))
		f.u_axis = Vector3.UP
		f.stick(at,at+Vector3(0,.28,0),.15,.19,Color(b.LOG,.2*i),10)
		f.stick(at+Vector3(0,.28,0),at+Vector3(0,.56,0),.19,.15,Color(b.LOG,.2*i),10)
	# Two box beds at the far end for whoever has only just come, and nobody asks how long.
	for q in [-1.25,.75]:
		b.beam(Vector3(5.45,.17,q),Vector3(.95,.34,1.75),b.LOG)
		b.beam(Vector3(5.45,.44,q-.92),Vector3(1.0,.62,.06),b.DARK)
		b.beam(Vector3(5.45,.44,q+.92),Vector3(1.0,.5,.06),b.DARK)
		var top := func(u: float,v: float) -> Vector3: return Vector3(5.0+u*.94,.40+.05*sin(u*PI)+.02*sin(v*9.0+q),q-.45+v*1.28)
		b.quilt(top,4,5,int(q*10)+30)
		f.box(Vector3(5.45,.41,q-.66),Vector3(.62,.13,.32),Color(Color("e4dac2"),.3),Basis(Vector3.UP,.08))
	# A mat somebody plaited out of what the Late Risers had on when they came.
	for k in 5:
		f.box(Vector3(-4.35,.03,HEARTH.y-.44+k*.22),Vector3(1.0,.012,.20),Color(Color("d9d2c0") if k%2 else Color("b9a06a"),.3))
	var mesh: ArrayMesh = f.finish(Jetty.look())
	b.f = null
	b.free()
	var fire := preload("res://world/pieces/flame.gd").new()
	fire.name = "_Flame"
	fire.position = Vector3(-5.72,.26,HEARTH.y)
	fire.bed = .26
	fire.smoke = 0
	fire.embers = 7
	room.add_child(fire)
	return mesh

# He is on the roof, not at the wall under him.
func shows(at: Vector2) -> bool:
	var p := to_local(Vector3(at.x,global_position.y,-at.y))
	if p.z>HALF.y-.25 and p.x>OPEN.y+.3 and p.z<HALF.y+.8:
		return false
	return super(at)
