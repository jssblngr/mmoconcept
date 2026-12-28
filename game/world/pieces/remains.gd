@tool
extends "res://world/prop.gd"

# SPOILERS. What was left behind in the deep Blackspruce (tools/penobay/deep_places.py
# says where). Nothing here is explained anywhere, has a word on it, or is a body: the
# armour is empty. All made here in code but for the suits, which are the game's own
# armour in a pose (tools/penobay/knights.gd).

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const Threads = preload("res://world/pieces/threads.gd")

@export_enum("suit","table","bench","coats","saw","cairn","lantern","grave","heap","spade","sword","dial","washing","sleeper","swallowed","furrow","boots","sledge","roll","hearth","post","stump","pole","log","roots","litter") var kind := "suit":
	set(value):
		kind = value
		set_up()
## For a suit: which pose. For others a small choice of their own.
@export var pose := "":
	set(value):
		pose = value
		set_up()
## Metres: how high a lantern hangs, how long a line or a furrow is.
@export var size := 1.0:
	set(value):
		size = value
		set_up()
@export var number := 0:
	set(value):
		number = value
		set_up()

const WOOD := Color("6d5d49")
const PLANK := Color("a59580")
const GREY := Color("77736a")
const IRON := Color("4b4a48")
const STEEL := Color("aab1b3")
const GOLD := Color("a48a48")
const EARTH := Color("54402c")
const STONE := Color("605d54")
const LINEN := Color("a9a48f")
const WAX := Color("cfc6a6")
const COATS := [Color("4d3f30"),Color("3f4738"),Color("5a4632"),Color("45403c"),Color("38424a"),Color("5b3a2e")]

static var _made := {}
static var _suit: ShaderMaterial
static var _matt: StandardMaterial3D

func _ready():
	set_up()
	super()

# What stops somebody. The rest can be stepped over.
func automatic() -> Array:
	match kind:
		"suit":
			return [Vector3(0,0,.34)] if pose.begins_with("kneel") or pose.begins_with("sit") else [Vector3(0,-.35,.30),Vector3(0,.25,.30)]
		"table":
			return range(9).map(func(i): return Vector3(-2.4+i*.6,0,.46))
		"bench":
			return range(8).map(func(i): return Vector3(-2.1+i*.6,0,.17))
		"coats":
			return range(9).map(func(i): return Vector3(-2.6+i*.65,0,.16))
		"saw":
			return [Vector3(0,0,.12)]
		"cairn","sword","hearth","post","stump":
			return [Vector3(0,0,{"cairn":.34,"sword":.08,"hearth":.7,"post":.1,"stump":.44}[kind])]
		"dial":
			var out := [Vector3(0,0,.95)]
			for i in 12:
				var a := i*TAU/12
				out.append(Vector3(sin(a)*DIAL,-cos(a)*DIAL,.09))
			return out
		"heap":
			return [Vector3(-.35,0,.45),Vector3(.35,0,.45)]
		"pole":
			return [Vector3(0,0,.22)]
		"log":
			return range(int(size/.5)+1).map(func(i): return Vector3(-size*.5+i*.5,0,.24))
		"washing":
			return [Vector3(-size*.5,0,.10),Vector3(size*.5,0,.10)]
		"sleeper","swallowed":
			return [Vector3(0,0,.40)]
		"sledge":
			return [Vector3(0,-.6,.45),Vector3(0,.1,.45),Vector3(0,.7,.45)]
	return []

func set_up():
	if not is_inside_tree():
		return
	var key := "%s %s %.2f %d" % [kind,pose,size,number]
	# These lie on the very ground they are on.
	if kind in ["grave","furrow","heap"]:
		key += " %s" % global_transform
	if not _made.has(key):
		_made[key] = suit() if kind=="suit" else call(kind)
	var parts: Array = _made[key]
	for i in 2:
		var part: MeshInstance3D = get_node_or_null("Part%d" % i)
		if not part:
			part = MeshInstance3D.new()
			part.name = "Part%d" % i
			add_child(part)
		part.visible = i<parts.size() and parts[i]!=null
		if part.visible:
			part.mesh = parts[i][0]
			part.material_override = parts[i][1]

static func matt() -> StandardMaterial3D:
	if not _matt:
		_matt = Forge.paint().duplicate()
		_matt.cull_mode = BaseMaterial3D.CULL_DISABLED
		_matt.roughness = 1.0
	return _matt

static var _earth: ShaderMaterial
static func earth() -> ShaderMaterial:
	if not _earth:
		_earth = ShaderMaterial.new()
		_earth.shader = preload("res://art/earth.gdshader")
		_earth.set_shader_parameter("grain",preload("res://world/grain.tres"))
	return _earth

static var _bark: ShaderMaterial
static func skin() -> ShaderMaterial:
	if not _bark:
		_bark = ShaderMaterial.new()
		_bark.shader = preload("res://art/sleeper.gdshader")
		_bark.set_shader_parameter("atlas",load("res://art/flora/trees.png"))
		_bark.set_shader_parameter("grain",preload("res://world/grain.tres"))
	return _bark

# How the ground lies at a place beside this one, against where this one stands.
func ground(x: float,z: float) -> float:
	if Engine.is_editor_hint() or DisplayServer.get_name()=="headless":
		return 0.0
	var p := global_transform*Vector3(x,0,z)
	var map = load("res://world/map.gd").shared()
	return (map.height(Vector2(p.x,-p.z))-global_position.y)/global_transform.basis.get_scale().y

# A piece of it, points counted across and then down, each [x, z, above the ground, colour with how much].
func spread(points: Array,cols: int) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		st.set_color(p[3])
		st.set_smooth_group(0)
		st.add_vertex(Vector3(p[0],ground(p[0],p[1])+p[2],p[1]))
	for j in points.size()/(cols+1)-1:
		for i in cols:
			var a := j*(cols+1)+i
			for k in [a,a+1,a+cols+2,a,a+cols+2,a+cols+1]:
				st.add_index(k)
	st.generate_normals()
	return [st.commit(),earth()]

static func timber(f) -> Array:
	return [f.finish(Jetty.look()),Jetty.look()]

static func plain(f) -> Array:
	return [f.finish(matt()),matt()]

static func threads() -> ShaderMaterial:
	return Threads.look(.03,.34)

# ------------------------------------------------------------ those who went in

func suit() -> Array:
	if not _suit:
		_suit = ShaderMaterial.new()
		_suit.shader = preload("res://art/relic.gdshader")
		_suit.set_shader_parameter("picture",load("res://art/deep/harness_color.jpg"))
		_suit.set_shader_parameter("look",load("res://art/deep/harness_look.jpg"))
		_suit.set_shader_parameter("grain",preload("res://world/grain.tres"))
	var mesh: ArrayMesh = load("res://art/deep/%s.res" % (pose if pose else "kneel_a"))
	return [[mesh,_suit],[web(mesh.get_aabb(),number),threads()]] if number>0 else [[mesh,_suit]]

# What holds an empty suit up, or down: sheets of thread from it to the ground, thickest to the east.
static func web(box: AABB,seed_: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_*31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := 0
	var top := box.position.y+box.size.y
	for k in 4:
		var a := k*TAU/4+dice.randf_range(-.6,.6)
		var out := Vector3(cos(a),0,sin(a))
		var side := Vector3(-out.z,0,out.x)
		var head := Vector3(0,top*dice.randf_range(.35,.80),0)+out*dice.randf_range(.10,.18)
		var foot := out*dice.randf_range(.60,1.05)
		for j in 5:
			for i in 3:
				var t := j/4.0
				var p := head.lerp(foot,t)-Vector3(0,.35*sin(t*PI)*head.y,0)+side*(i-1)*lerpf(.03,.20,t)
				p.y = maxf(p.y,.02)
				Threads.add(st,p,Threads.uv(3 if k%2 else 0,.1+i*.4,t if k%2 else 1.0-t),.0,.80,(out+Vector3.UP).normalized())
		Threads.weave(st,from,2,4)
		from += 15
	return st.commit()

static func blade(f,at: Vector3,way: Vector3,long:=.92):
	# From the pommel down along way.
	var side := way.cross(Vector3.FORWARD if absf(way.z)<.9 else Vector3.RIGHT).normalized()
	f.stick(at,at+way*.05,.035,.035,GOLD,8)
	f.stick(at+way*.05,at+way*.22,.018,.018,Color("4a3526"),6)
	f.stick(at+way*.23-side*.13,at+way*.23+side*.13,.018,.018,GOLD,6)
	var flat_ := way.cross(side)
	var a := at+way*.24
	var b := at+way*(.24+long)
	for s in [-1.0,1.0]:
		f.quad(a-side*.030,a+flat_*.008*s,b+flat_*.006*s,b-side*.020,f.shade(STEEL,.25))
		f.quad(a+flat_*.008*s,a+side*.030,b+side*.020,b+flat_*.006*s,f.shade(STEEL,.25))

func sword() -> Array:
	var f := Forge.new(20+number)
	var lean := Vector3(sin(number*2.1)*.10,-1,cos(number*1.7)*.10).normalized()
	blade(f,-lean*1.02,lean)
	return [plain(f)]

func spade() -> Array:
	var f := Forge.new(9)
	f.stick(Vector3(-.62,.03,0),Vector3(.32,.03,0),.018,.018,WOOD)
	f.stick(Vector3(-.62,.03,-.07),Vector3(-.62,.03,.07),.017,.017,WOOD)
	f.box(Vector3(.47,.03,0),Vector3(.32,.012,.20),IRON,Basis(Vector3.BACK,.05))
	return [plain(f)]

func boots() -> Array:
	var f := Forge.new(5+number)
	for s in [-1.0,1.0]:
		var at := Vector3(s*.11,0,s*.03)
		f.stick(at+Vector3(0,.02,.02),at+Vector3(0,.34,.04),.062,.075,Color("7a5a3c"),8)
		f.box(at+Vector3(0,.045,-.07),Vector3(.10,.09,.25),Color("7a5a3c"),Basis(Vector3.UP,s*-.12))
	return [plain(f)]

# ------------------------------------------------------------ eleven for supper

func table() -> Array:
	var f := Forge.new(11)
	f.grain = 1.0
	Jetty.grained(f,Vector3.RIGHT)
	for i in 4:
		f.box(Vector3(0,.76,-.315+i*.21),Vector3(5.4,.055,.20),Jetty.tone(f,PLANK,.25))
	for x in [-2.2,0.0,2.2]:
		Jetty.grained(f,Vector3.UP)
		for s in [-1.0,1.0]:
			f.stick(Vector3(x,0,s*.42),Vector3(x,.73,-s*.18),.045,.045,Jetty.tone(f,PLANK.darkened(.2)),6)
		f.box(Vector3(x,.70,0),Vector3(.10,.07,.80),Jetty.tone(f,PLANK.darkened(.2)))
	var g := Forge.new(12)
	# Six on one side and five on the other.
	for i in 11:
		var side := -1.0 if i%2 else 1.0
		var at := Vector3(-2.35+i*.47,.79,side*.26)
		if i in [4,7]:
			at += Vector3(.05,0,side*.06)
		var c: Color = g.shade(Color("8a7355"),.25)
		g.tube(at,at+Vector3(0,.075,0),.065,.115,c,10)
		g.disc(at+Vector3(0,.052,0),Vector3.UP,.10,Color("2b241b") if i%3 else Color("3d4428"),10)
		g.stick(at+Vector3(.15,.012,-.07),at+Vector3(.17,.012,.10),.010,.016,Color("6b5842"),4)
	# The pot, with the ladle still in it.
	var pot := Vector3(.18,.79,0)
	g.tube(pot,pot+Vector3(0,.13,0),.15,.21,IRON,12)
	g.tube(pot+Vector3(0,.13,0),pot+Vector3(0,.26,0),.21,.18,IRON,12)
	g.disc(pot+Vector3(0,.21,0),Vector3.UP,.18,Color("262019"),12)
	g.stick(pot+Vector3(.02,.18,0),pot+Vector3(.24,.50,-.10),.012,.012,GREY,5)
	g.stick(Vector3(-1.4,.79,-.02),Vector3(-1.4,.87,-.02),.022,.030,WAX.darkened(.3),6)
	g.stick(Vector3(1.7,.79,.03),Vector3(1.7,.84,.03),.025,.034,WAX.darkened(.3),6)
	# Needles have been falling on it for a long time.
	for i in 90:
		var p := Vector3(g.rng.randf_range(-2.65,2.65),.791,g.rng.randf_range(-.38,.38))
		var way := Vector3.RIGHT.rotated(Vector3.UP,g.rng.randf()*TAU)*g.rng.randf_range(.05,.13)
		var across := way.cross(Vector3.UP).normalized()*.012
		g.quad(p-across,p+across,p+way+across,p+way-across,g.shade(Color("4a321c"),.4))
	return [timber(f),plain(g)]

func bench() -> Array:
	var f := Forge.new(13+number)
	f.grain = 1.0
	Jetty.grained(f,Vector3.RIGHT)
	f.box(Vector3(0,.44,0),Vector3(5.0,.06,.28),Jetty.tone(f,PLANK,.2))
	Jetty.grained(f,Vector3.UP)
	for x in [-2.0,0.0,2.0]:
		f.box(Vector3(x,.21,0),Vector3(.07,.42,.24),Jetty.tone(f,PLANK.darkened(.2)))
	return [timber(f)]

func coats() -> Array:
	var f := Forge.new(14)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	for x in [-2.75,0.0,2.75]:
		f.stick(Vector3(x,0,0),Vector3(x,1.95,0),.07,.055,Jetty.tone(f,PLANK),7)
	Jetty.grained(f,Vector3.RIGHT)
	f.stick(Vector3(-2.95,1.80,.02),Vector3(2.95,1.80,.02),.05,.045,Jetty.tone(f,PLANK),7)
	f.box(Vector3(0,2.02,.10),Vector3(6.1,.035,.62),Jetty.tone(f,PLANK,.2),Basis(Vector3.RIGHT,.24))
	var g := Forge.new(15)
	for i in 11:
		var x := -2.5+i*.5
		var c: Color = COATS[(i*5)%COATS.size()].darkened(g.rng.randf()*.2)
		var hook := Vector3(x,1.72,.09)
		g.stick(hook+Vector3(0,.05,-.05),hook,.011,.011,IRON,4)
		coat(g,hook,c,g.rng.randf_range(.92,1.10))
	return [timber(f),plain(g)]

# Hung by the collar, heavy, with its sleeves down.
static func coat(g,at: Vector3,c: Color,long: float):
	var rings := [[0.0,.05,.04],[-.10,.17,.07],[-.24,.21,.09],[-.55,.17,.08],[-long,.23,.11]]
	const ROUND := 10
	for r in rings.size()-1:
		for i in ROUND:
			var p := []
			for q in [[r,i],[r,i+1],[r+1,i+1],[r+1,i]]:
				var a: float = q[1]*TAU/ROUND
				var ring: Array = rings[q[0]]
				var fold: float = 1.0+.13*sin(a*4.0+at.x*9.0)*(q[0]/4.0)
				p.append(at+Vector3(cos(a)*ring[1]*fold,ring[0],.05+sin(a)*ring[2]*fold))
			g.quad(p[0],p[1],p[2],p[3],c.darkened(.10*(i%3)+.05*r))
	for s in [-1.0,1.0]:
		g.tube(at+Vector3(s*.17,-.12,.06),at+Vector3(s*.235,-.68,.09),.062,.050,c.darkened(.12),7)

func saw() -> Array:
	# Goes through a trunk that has grown round it: east and west, at knee height.
	var g := Forge.new(16)
	var y := .82
	for i in 26:
		var x := -.95+i*.073
		g.box(Vector3(x,y,0),Vector3(.075,.10,.006),IRON.lightened(.10*float(i%2)),Basis.IDENTITY,.2)
		g.triangle(Vector3(x-.036,y-.05,.0),Vector3(x+.036,y-.05,.0),Vector3(x,y-.085,.0),IRON)
	for s in [-1.0,1.0]:
		g.stick(Vector3(s*.98,y-.10,0),Vector3(s*.98,y+.19,0),.021,.018,WOOD,6)
	# The lips of bark over the cut.
	for i in 14:
		var a := i*TAU/14
		var b := (i+1)*TAU/14
		for s in [-1.0,1.0]:
			g.stick(Vector3(cos(a)*.37,y+s*.060,sin(a)*.37),Vector3(cos(b)*.37,y+s*.060,sin(b)*.37),.058,.058,Color("4a3a2d"),6)
	return [plain(g)]

# ------------------------------------------------------------ the candle road

func cairn() -> Array:
	var g := Forge.new(30+number)
	var y := 0.0
	for layer in 4:
		var many: int = [5,4,3,1][layer]
		var r: float = [.22,.15,.09,0.0][layer]
		for i in many:
			var a: float = i*TAU/many+layer*.6+number
			var s: float = [.21,.18,.15,.20][layer]*g.rng.randf_range(.85,1.1)
			stone(g,Vector3(cos(a)*r,y+s*.42,sin(a)*r),s)
		y += [.15,.13,.11,.10][layer]
	# A sun scratched on the side one comes from.
	var at := Vector3(-.10,.20,.27)
	sun(g,at,Vector3(-.35,.12,1).normalized(),.075,Color("b9b19a"))
	if pose=="candle":
		g.stick(Vector3(0,y+.05,0),Vector3(0,y+.05+.05+.05*(number%3),0),.034,.028,WAX,8)
		for k in 4:
			g.stick(Vector3(.03,y+.07,0).rotated(Vector3.UP,k*1.7),Vector3(.075,y-.03-.02*k,0).rotated(Vector3.UP,k*1.7),.012,.007,WAX,5)
	elif pose=="over":
		# The last one. Over and over.
		for k in 9:
			sun(g,Vector3(-.16+.04*k,.10+.045*((k*5)%7),.285-.008*absf(k-4)),Vector3(-.2+.06*k,.1,1).normalized(),.05+.012*(k%3),Color("c9c1aa"))
	return [plain(g)]

static func stone(g,at: Vector3,s: float,c:=STONE):
	# A lump, no two alike: three rings of six and what closes them.
	var tone: Color = c.darkened(g.rng.randf()*.35)
	var rings := []
	var long: float = g.rng.randf_range(.9,1.35)
	var turn: float = g.rng.randf()*TAU
	for r in 3:
		var ring := []
		for k in 6:
			var a := k*TAU/6+turn+r*.5
			var far: float = s*[.42,.56,.34][r]*g.rng.randf_range(.8,1.12)
			ring.append(at+Vector3(cos(a)*far*long,s*[-.30,-.02,.27][r]*g.rng.randf_range(.85,1.15),sin(a)*far))
		rings.append(ring)
	var top := at+Vector3(0,s*.35,0)
	for k in 6:
		for r in 2:
			g.plate(rings[r][k],rings[r][(k+1)%6],rings[r+1][(k+1)%6],rings[r+1][k],rings[r][k]-at,tone.darkened(g.rng.randf()*.14))
		g.plate(rings[2][k],rings[2][(k+1)%6],top,top,Vector3.UP,tone.lightened(.05))

static func sun(g,at: Vector3,out: Vector3,r: float,c: Color):
	var side := Vector3.UP.cross(out).normalized()
	var up := out.cross(side)
	at += out*.006
	for i in 10:
		var a := i*TAU/10
		var b := (i+1)*TAU/10
		var p := side*cos(a)+up*sin(a)
		var q := side*cos(b)+up*sin(b)
		g.plate(at+p*r*.50,at+q*r*.50,at+q*r*.66,at+p*r*.66,out,c)
		if i%2==0:
			var w := p.cross(out)*r*.07
			g.plate(at+p*r*.84-w,at+p*r*.84+w,at+p*r*1.35+w,at+p*r*1.35-w,out,c)

# ------------------------------------------------------------ the lanterns

func lantern() -> Array:
	# size: how high it hangs. pose "thread": from nothing but a thread.
	var g := Forge.new(40+number)
	var hang := Vector3(0 if pose=="set" else .62,size,0)
	if pose=="thread":
		hang.x = 0
	elif pose!="set":
		# A stub of a branch, or a nail in one.
		g.stick(Vector3(-.05,size+.42,0),Vector3(.72,size+.34,0),.045,.022,Color("4c4036"),6)
		g.stick(hang+Vector3(0,.34,0),hang+Vector3(0,.22,0),.006,.006,IRON,4)
	var sway := Basis(Vector3.BACK,.10*sin(number*2.3))
	g.place = Transform3D(sway,hang)
	g.box(Vector3(0,-.16,0),Vector3(.17,.03,.17),IRON)
	g.box(Vector3(0,.12,0),Vector3(.17,.03,.17),IRON)
	g.box(Vector3(0,.16,0),Vector3(.10,.05,.10),IRON)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			g.stick(Vector3(x*.075,-.15,z*.075),Vector3(x*.075,.12,z*.075),.009,.009,IRON,4)
	g.stick(Vector3(0,-.145,0),Vector3(0,-.10,0),.03,.026,WAX.darkened(.35),6)
	for k in 6:
		g.stick(Vector3(cos(k*PI/5)*.05,.18+sin(k*PI/5)*.05,0),Vector3(cos((k+1)*PI/5)*.05,.18+sin((k+1)*PI/5)*.05,0),.006,.006,IRON,4)
	g.place = Transform3D.IDENTITY
	var out := [plain(g)]
	if pose=="thread":
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2:
			for j in 9:
				for i in 2:
					var way := Vector3.RIGHT.rotated(Vector3.UP,k*PI*.5)
					Threads.add(st,hang+Vector3(0,.18+j*.75,0)+way*(i-.5)*(.05+.03*j),Threads.uv(2,.3+i*.10,fposmod(j*.45,.9)+.05),.2,1.6,Vector3.BACK)
			Threads.weave(st,k*18,1,8)
		out.append([st.commit(),threads()])
	return out

# ------------------------------------------------------------ the digger's row

func grave() -> Array:
	# The ground has gone down of itself (deep.py press): nobody opened it from above. Where it
	# broke away there is a crack all round, and what was laid over it hangs together. North is the head.
	var g := Forge.new(50+number)
	const COLS := 26
	const ROWS := 34
	# No two alike: how wide, how long, how badly it has fallen in, and on which side.
	var wide: float = [.70,.82,.62,.66,.78,.60,.86,.74][number%8]
	var long: float = [1.30,1.10,1.42,1.22,1.02,1.36,1.18,1.12][number%8]
	var bad: float = [.75,.55,1.0,.12,.9,.65,.40,1.0][number%8]
	var side: float = [.4,2.6,-1.2,0.0,3.6,1.3,-2.3,.9][number%8]
	var points := []
	for j in ROWS+1:
		for i in COLS+1:
			var x := (i/float(COLS)*2-1)*1.65
			var z := (j/float(ROWS)*2-1)*2.15
			var a := atan2(z,x)
			# How far out, 1 where it broke away. Where a side has slid in, it reaches further.
			var slid := bad*exp(-pow(angle_difference(a,side)/.75,2))
			var far := pow(pow(absf(x)/wide,2.2)+pow(absf(z)/long,2.2),1/2.2)
			far = far/(1.0+.42*slid)+.11*sin(a*3.0+number*2.1)+.06*sin(a*7.0+number)+.04*sin(a*13.0)
			var crack := exp(-pow((far-1.0)/(.045+.05*slid),2))*smoothstep(-.35,.6,sin(a*2.0+number*1.7)+.5*sin(a*5.0+number)+slid*1.5)*bad
			# Dark where it has gone down, and raw paler earth on the lip where it broke.
			var lip := exp(-pow((far-1.17)/.13,2))*bad*smoothstep(-.2,.9,sin(a-side*2.0+1.0)+.4*sin(a*4.0+number*1.3))
			var keep := lerpf(lerpf(.62,.17,bad),.85,smoothstep(.30,1.10,far))
			var c := EARTH.darkened(1.0-keep).lerp(EARTH.lightened(.15),.85*lip).darkened(crack*.85)
			# Needles have come back over the older ones.
			c.a = (1.50-far*.80 if far>.9 else 1.0)*lerpf(.55,1.0,bad)-.25*maxf(0.0,sin(x*4.1+number)*sin(z*3.3+number*2.0))
			var clod := .05*slid*maxf(0.0,sin(x*9.0+z*7.0))*(1.0 if far<1.0 else 0.0)
			points.append([x,z,.014+clod+(.05*bad if far>1.0 and far<1.18 else 0.0),c])
	var out := [spread(points,COLS)]
	if pose!="open":
		# It leans in toward where the ground gave.
		var at := Vector3(.05*sin(number*1.9),0,-1.62)
		var lean := Vector3(.22*sin(number*2.7),-1,-(.08+.34*bad)).normalized()
		at.y = ground(at.x,at.z)
		blade(g,at-lean*.96,lean)
		out.append(plain(g))
	return out

func heap() -> Array:
	# Loose earth, thrown up in spadefuls, with clods and stones in it that have rolled down.
	var g := Forge.new(60+number)
	const N := 26
	var rough := FastNoiseLite.new()
	rough.seed = 7+number
	rough.frequency = 1.5
	var points := []
	for j in N+1:
		for i in N+1:
			var x := (i/float(N)*2-1)*1.45
			var z := (j/float(N)*2-1)*1.05
			var far := Vector2(x/1.12,z/.80).length()+.16*rough.get_noise_2d(x*1.3,z*1.3)
			var up := .50*pow(maxf(0.0,1.0-far),.85)*(1.0+.7*rough.get_noise_2d(x*2.6+9,z*2.6))+.05*rough.get_noise_2d(x*7,z*7)*smoothstep(1.1,.7,far)
			var c := EARTH.darkened(.18+.35*absf(rough.get_noise_2d(x*5,z*5)))
			c.a = clampf(1.75-far*1.25,0,1)
			points.append([x,z,maxf(up,.012),c])
	for k in 26:
		var a := g.rng.randf()*TAU
		var far := .55+.75*sqrt(g.rng.randf())
		var at := Vector3(cos(a)*1.12*far,0,sin(a)*.80*far)
		var s := g.rng.randf_range(.05,.15)
		at.y = ground(at.x,at.z)+.28*maxf(0.0,1.0-far)+s*.12
		stone(g,at,s,EARTH.lightened(.04) if k%4 else STONE.darkened(.2))
	return [spread(points,N),plain(g)]

# ------------------------------------------------------------ the noon chapel

const DIAL := 3.6
func dial() -> Array:
	var g := Forge.new(70)
	for i in 14:
		var a := i*TAU/14
		var b := (i+1)*TAU/14
		var p := Vector3(cos(a),0,sin(a))*.88*(1+.05*sin(i*2.9))
		var q := Vector3(cos(b),0,sin(b))*.88*(1+.05*sin(((i+1)%14)*2.9))
		g.plate(p,q,q+Vector3(0,.21,0),p+Vector3(0,.21,0),p+q,g.shade(STONE,.2))
		g.plate(p+Vector3(0,.21,0),q+Vector3(0,.21,0),Vector3(0,.23,0),Vector3(0,.23,0),Vector3.UP,g.shade(STONE.lightened(.1),.12))
	sun(g,Vector3(0,.232,0),Vector3(0,1,.001).normalized(),.36,GOLD)
	for i in 12:
		var a := i*TAU/12
		var at := Vector3(sin(a)*DIAL,0,-cos(a)*DIAL)
		blade(g,at+Vector3(0,1.0,0),Vector3(sin(i*1.7)*.03,-1,cos(i*2.9)*.03).normalized())
	return [plain(g)]

# ------------------------------------------------------------ the washing

func washing() -> Array:
	# Hung between two trees size metres apart, on threads. East is +x: they all lean there, and
	# there is no wind. Each is as long as whoever wore it was tall to the knee.
	var g := Forge.new(80+number)
	var slung := func(t: float) -> Vector3:
		return Vector3(lerpf(-size*.5,size*.5,t),2.62-.9*t*(1-t)+.10*sin(number*2.0+t*3.0),0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PARTS := 14
	for strand in 3:
		for i in PARTS+1:
			var t := i/float(PARTS)
			var p: Vector3 = slung.call(t)+Vector3(0,.10*(strand-1)*absf(2*t-1),.03*(strand-1))
			for up in 2:
				Threads.add(st,p+Vector3(0,(up-.5)*(.05+.16*pow(absf(2*t-1),6)),0),Threads.uv(2,t,.02+.10*up+.05*strand),.25,1.5,Vector3.BACK)
		for i in PARTS:
			var a := strand*(PARTS+1)*2+i*2
			for k in [a,a+2,a+3,a,a+3,a+1]:
				st.add_index(k)
	var many := maxi(2,int(size/1.75))
	for k in many:
		var t := (k+.5)/many+.03*sin(k*3.1+number)
		var top: Vector3 = slung.call(t)
		var wide := .37
		var long := 1.42+.10*sin(k*2.0+number)
		var c: Color = LINEN.darkened(.05+.2*g.rng.randf())
		const COLS := 7
		const ROWS := 9
		var spot := func(i: int,j: int) -> Vector3:
			var u := i/float(COLS)*2-1
			var d := j/float(ROWS)
			# Shoulders, a hole for the head, wider below, and drawn out to the east.
			var neck: float = .11*maxf(0.0,1.0-absf(u)/.38) if j==0 else 0.0
			return top+Vector3(u*wide*(.84+.28*d)+.74*d*d+.05*sin(d*5+k),-.02-neck-.07*absf(u)*(1.0-d)-d*long+.22*d*d,(.07*sin(u*5+k)+.05*sin(u*9+d*3))*d+.02)
		for j in ROWS:
			for i in COLS:
				# Torn along the hem.
				if j>=ROWS-2 and (i*7+k*3+number+j)%4==0:
					continue
				var edge := i==0 or i==COLS-1
				g.quad(spot.call(i,j),spot.call(i+1,j),spot.call(i+1,j+1),spot.call(i,j+1),(GOLD.darkened(.35) if edge else c).darkened(.05*((i+j)%2)+.16*float(j)/ROWS))
		var mid: Vector3 = spot.call(3,3).lerp(spot.call(4,3),.5)
		sun(g,mid+Vector3(0,0,.07),Vector3(-.2,.12,1).normalized(),.17,GOLD)
	return [plain(g),[st.commit(),threads()]]

# ------------------------------------------------------------ the listening wood

# How far something under the bark pushes it out: u across the face, v up it, both in heads.
static func sleeping(u: float,v: float) -> float:
	var skull := maxf(0.0,1.0-pow(absf(u)/.86,2.4)-pow(absf(v)/1.12,2.6))
	var out := .16*pow(skull,.55)
	out += .050*exp(-pow((v-.30)/.13,2))*exp(-pow(u/.52,4))                     # brow
	out += .092*exp(-pow(u/.13,2))*smoothstep(-.30,-.16,v)*(1.0-smoothstep(.05,.34,v))   # nose
	out += .028*exp(-pow(u/.20,2)-pow((v+.17)/.08,2))
	for s in [-1.0,1.0]:
		out -= .024*exp(-pow((u-s*.33)/.17,2)-pow((v-.12)/.11,2))             # where the eyes lie
		out += .036*exp(-pow((u-s*.33)/.15,2)-pow((v-.09)/.075,2))             # lids, shut
		out += .026*exp(-pow((u-s*.46)/.22,2)-pow((v+.14)/.19,2))               # cheeks
	out += .032*exp(-pow(u/.24,2)-pow((v+.44)/.055,2))                         # lips
	out += .030*exp(-pow(u/.21,2)-pow((v+.55)/.055,2))
	out -= .030*exp(-pow(u/.25,2)-pow((v+.495)/.020,2))
	out += .036*exp(-pow(u/.24,2)-pow((v+.80)/.13,2))                          # chin
	return out

# r: how thick, bend: how crooked, torn: how deep the break. face: what is under the bark.
func trunk(face: Callable,seed_: int,high: float,torn:=1.3,r_:=.29,bend:=.30,strip:=5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 66
	const ROWS := 60
	var points := []
	var paint_ := []
	for j in ROWS+1:
		var y := high*j/ROWS
		var axis := Vector3(sin(y*1.15+seed_)-sin(float(seed_)),0,.5*(sin(y*.9+seed_*2.0)-sin(seed_*2.0)))*bend
		for i in COLS:
			# Fine where something is under it (south), coarse behind.
			var t := i/float(COLS)*2-1
			var a := PI*.5+PI*(t*.36+.64*t*t*t)
			# Roots run out at the foot, and it draws in upward.
			var r := r_*(1.0-.10*y)+exp(-y/.20)*(.16+.20*pow(absf(sin(a*2.5+seed_)),3))
			r += .016*sin(a*19+3.0*sin(y*1.7+seed_)+seed_)+.010*sin(a*37+y*4.0)+.020*sin(y*3.1+a*2)
			var under: float = face.call(a-PI*.5,y)
			r += under
			var beside: float = .25*(face.call(a-PI*.5+.14,y)+face.call(a-PI*.5-.14,y)+face.call(a-PI*.5,y+.05)+face.call(a-PI*.5,y-.05))
			var stretched := smoothstep(.035,.11,under)
			# How it stands beside what is round it: dark where it goes in, so that it can be made out.
			var own: float = clampf(.70+(under-beside)*9.0,.20,1.0) if stretched>0 else .62+.12*sin(a*19+3.0*sin(y*1.7+seed_)+seed_)
			var up := y
			if j>ROWS*.55:
				# Torn off, in long splinters.
				var bite := torn*(.62*absf(sin(a*2.5+seed_))+.38*absf(sin(a*7.0+seed_*3.0)))
				up = minf(y,high-bite*smoothstep(.55,1.0,float(j)/ROWS))
			points.append(axis+Vector3(cos(a)*r,up,sin(a)*r))
			paint_.append(Color(own,stretched,.5,.30+.55*exp(-y/.4) if stretched<.1 else 0.0))
	for j in ROWS:
		for i in COLS:
			for t in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var k: int = t[1]*COLS+t[0]%COLS
				st.set_color(paint_[k])
				# One strip of the woods' own bark (tools/flora), there and back round the trunk.
				st.set_uv(Vector2(.002+.0625*strip+.058*absf(fposmod(t[0]/float(COLS)*4.0,2.0)-1.0),points[k].y*.55))
				st.set_smooth_group(0)
				st.add_vertex(points[k])
	# Dark within.
	var low: Vector3 = points[int(ROWS*.55)*COLS]*Vector3(0,1,0)
	for i in COLS:
		for t in [points[ROWS*COLS+i],points[ROWS*COLS+(i+1)%COLS],low]:
			st.set_color(Color(.10,0,.5,0))
			st.set_uv(Vector2(.34,t.y))
			st.set_smooth_group(-1)
			st.add_vertex(t)
	st.index()
	st.generate_normals()
	return st.commit()

func sleeper() -> Array:
	var tilt: float = [0.0,.20,-.26,.12][number%4]
	var high: float = [1.36,1.18,1.48,1.28][number%4]
	return [[trunk(func(a: float,y: float) -> float:
		# The wood swells round it, and it stands out of that.
		var u := a*.40/.225
		var v := (y-high)/.265
		var swell := .075*exp(-pow(u/1.5,4)-pow(v/1.6,4))
		return swell+(1.15*sleeping(u*cos(tilt)+v*sin(tilt),v*cos(tilt)-u*sin(tilt)) if absf(u)<1.6 and absf(v)<1.7 else 0.0),
		number*3+1,[3.1,2.6,3.5,2.9][number%4],1.2,.27,[.22,.34,.28,.40][number%4]),skin()]]

func swallowed() -> Array:
	# A bit of a breastplate that the wood has closed over.
	var g := Forge.new(90)
	var at := Vector3(.30*.22*(sin(1.26*1.15+8)-sin(8.0))/.22,1.26,.345+.15*(sin(1.26*.9+16)-sin(16.0)))
	for i in 16:
		for ring in 3:
			var spot := func(k: int,r: int) -> Vector3:
				var a := k*TAU/16
				var far: float = [0.0,.09,.165,.22][r]
				return at+Vector3(cos(a)*far*.85,sin(a)*far,.075*(1.0-pow(far/.23,2))-.03)
			g.plate(spot.call(i,ring),spot.call(i+1,ring),spot.call(i+1,ring+1),spot.call(i,ring+1),Vector3.BACK,g.shade(STEEL.darkened(.55),.2))
	sun(g,at+Vector3(0,0,.052),Vector3.BACK,.085,GOLD)
	return [[trunk(func(a: float,y: float) -> float:
		# Lips of bark all round it.
		var far := Vector2(a*.30/.85,y-1.26).length()
		return .085*exp(-pow((far-.235)/.055,2))+.03*exp(-pow((far-.33)/.07,2)),8,2.8),skin()],plain(g)]

# ------------------------------------------------------------ the one who turned round

func furrow() -> Array:
	# From the east (+x) to where he stopped (0), size metres. Older the further back.
	const ACROSS := 10
	var steps := int(size/.14)
	var points := []
	for i in steps+1:
		var t := float(i)/steps
		var x := size*t+.6
		var mid := .32*sin(x*.8)+.14*sin(x*2.1)
		var fresh := smoothstep(0.0,.05,t)*(1.0-smoothstep(.45,1.0,t))
		for k in ACROSS+1:
			var u := k/float(ACROSS)*2-1
			var wide := .55*(1.0+.14*sin(i*.7+u*2.0)+.08*sin(i*2.3))
			var rim := exp(-pow((absf(u)-.60)/.20,2))
			var c := EARTH.darkened(lerpf(.72,.30,smoothstep(.15,.6,absf(u))))
			c.a = (1.25-absf(u)*.95)*(.30+.70*fresh)
			points.append([x,mid+u*wide,.014+rim*.07*fresh*(1.0+.4*sin(i*1.9)),c])
	return [spread(points,ACROSS)]

# ------------------------------------------------------------ small things

func sledge() -> Array:
	var f := Forge.new(97)
	f.grain = 1.0
	Jetty.grained(f,Vector3.FORWARD)
	for s in [-1.0,1.0]:
		f.box(Vector3(s*.36,.09,0),Vector3(.07,.13,1.9),Jetty.tone(f,PLANK))
		f.stick(Vector3(s*.36,.10,-.92),Vector3(s*.36,.42,-1.18),.045,.03,Jetty.tone(f,PLANK),6)
	Jetty.grained(f,Vector3.RIGHT)
	for i in 6:
		f.box(Vector3(0,.18,-.75+i*.30),Vector3(.86,.035,.20),Jetty.tone(f,PLANK,.3))
	return [timber(f)]

func roll() -> Array:
	# A bed on the ground, laid out and never slept in again.
	var g := Forge.new(98+number)
	var c: Color = COATS[number%COATS.size()]
	for j in 8:
		for i in 4:
			var spot := func(a: int,b: int) -> Vector3:
				return Vector3((a/4.0-.5)*.72,.05+.045*sin(a*1.9+b*.8+number)*(1 if b%8 else 0),(b/8.0-.5)*1.75)
			g.plate(spot.call(i,j),spot.call(i+1,j),spot.call(i+1,j+1),spot.call(i,j+1),Vector3.UP,c.darkened(.08*((i+j)%3)))
	g.stick(Vector3(-.30,.10,-.80),Vector3(.30,.10,-.80),.10,.10,c.lightened(.08),8)
	return [plain(g)]

func hearth() -> Array:
	# A fire that has been out for years.
	var g := Forge.new(99)
	for i in 9:
		var a := i*TAU/9+.2
		stone(g,Vector3(cos(a)*.62,.07,sin(a)*.62),.21)
	for i in 10:
		var a := i*TAU/10
		g.plate(Vector3.UP*.03,Vector3(cos(a)*.52,.02,sin(a)*.52),Vector3(cos(a+TAU/10)*.52,.02,sin(a+TAU/10)*.52),Vector3.UP*.03,Vector3.UP,Color("24221f").lightened(.06*g.rng.randf()))
	for i in 4:
		g.stick(Vector3(.40,.05,0).rotated(Vector3.UP,i*1.4),Vector3(-.10,.12,.05).rotated(Vector3.UP,i*1.4),.045,.03,Color("1c1917"),6)
	return [plain(g)]

func post() -> Array:
	# A line's end where no tree stands handy.
	var f := Forge.new(100)
	f.grain = 1.0
	Jetty.grained(f,Vector3.UP)
	f.stick(Vector3(0,-.2,0),Vector3(.03,2.05,0),.07,.055,Jetty.tone(f,PLANK),7)
	return [timber(f)]

func stump() -> Array:
	# Felled, size metres up. The higher, the more of a hurry they were in.
	var st := trunk(func(_a: float,_y: float) -> float: return 0.0,number,size,.07 if size<1.0 else .16,.36,0.0,3)
	var g := Forge.new(110+number)
	for i in 14:
		var a := i*TAU/14
		var b := (i+1)*TAU/14
		var y := size-.05
		var r_ := .36*(1.0-.10*size)
		g.plate(Vector3(0,y+.03,0),Vector3(cos(a)*r_,y-.02*sin(a*2),sin(a)*r_),Vector3(cos(b)*r_,y-.02*sin(b*2),sin(b)*r_),Vector3(0,y+.03,0),Vector3.UP,Color("8d7a58").darkened(.06*(i%3)+.10))
	return [[st,skin()],plain(g)]

# ------------------------------------------------------------ what makes it close

# A round of bark from one ring to the next, for the woods' own material (art/flora.gdshader).
static func ring(st: SurfaceTool,at: Vector3,along: Vector3,r: float,v: float,sides: int,shade_: float,moss: float,strip: int):
	var side := along.cross(Vector3.RIGHT if absf(along.x)<.8 else Vector3.UP).normalized()
	var other := along.cross(side)
	for i in sides+1:
		var out := side*cos(i*TAU/sides)+other*sin(i*TAU/sides)
		st.set_color(Color(shade_,0,.5,moss))
		st.set_uv(Vector2(.0625*strip+.003+.056*absf(fposmod(i*2.0/sides,2.0)-1.0),v))
		st.set_normal(out)
		st.add_vertex(at+out*r)

static func rounds(st: SurfaceTool,from: int,rings: int,sides: int):
	for j in rings-1:
		for i in sides:
			var a := from+j*(sides+1)+i
			for k in [a,a+sides+1,a+sides+2,a,a+sides+2,a+1]:
				st.add_index(k)

static func limb(st: SurfaceTool,from: int,path: Array,sides: int,shade_: float,moss: float,strip:=3) -> int:
	# path: [where, how thick]
	var long := 0.0
	for i in path.size():
		var along: Vector3 = (path[mini(i+1,path.size()-1)][0]-path[maxi(i-1,0)][0]).normalized()
		if i:
			long += path[i][0].distance_to(path[i-1][0])
		ring(st,path[i][0],along,path[i][1],long*.5,sides,shade_,moss,strip)
	rounds(st,from,path.size(),sides)
	return from+path.size()*(sides+1)

func pole() -> Array:
	# A young spruce that died for want of light, in among the others: all trunk, and below
	# only dead branches. No higher than the camera needs.
	var dice := RandomNumberGenerator.new()
	dice.seed = 300+number
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tall: float = [8.5,7.0,10.0,5.4][number%4]
	var lean := Vector3(dice.randf_range(-.07,.07),0,dice.randf_range(-.07,.07))*(3.0 if number%4==3 else 1.0)
	var stem := []
	for i in 7:
		var t := i/6.0
		stem.append([Vector3(lean.x*t*t*tall,t*tall-.1,lean.z*t*t*tall)+Vector3(sin(t*7+number)*.05,0,cos(t*5)*.05),lerpf(.165,.045,t)+(.07 if i==0 else 0.0)])
	var from := limb(st,0,stem,7,.62,.25)
	for k in 17:
		var t := (k+1.5)/19.0
		var at: Vector3 = stem[int(t*6)][0].lerp(stem[mini(int(t*6)+1,6)][0],fposmod(t*6,1))
		var out := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+dice.randf())
		var long := dice.randf_range(.35,1.5)*(1.0-.4*t)
		from = limb(st,from,[[at,.022],[at+out*long*.55+Vector3(0,-.10*long,0),.013],[at+out*long+Vector3(0,-.34*long,0),.004]],3,.50,0.0)
	return [[st.commit(),load("res://art/flora/trees.tres")]]

func log() -> Array:
	# A spruce that came down, bark and all: size metres of it, along x.
	var dice := RandomNumberGenerator.new()
	dice.seed = 330+number
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := []
	for i in 6:
		var t := i/5.0
		body.append([Vector3((t-.5)*size,.20+.03*sin(t*6+number),.10*sin(t*4+number)),lerpf(.255,.185,t)])
	var from := limb(st,0,body,9,.72,.42)
	for k in 7:
		var t := dice.randf_range(.12,.95)
		var at := Vector3((t-.5)*size,.30,0)
		var out := Vector3(.35,1.0,0).rotated(Vector3.RIGHT,dice.randf_range(-1.4,1.4)).normalized()
		var long := dice.randf_range(.25,1.0)
		from = limb(st,from,[[at,.035],[at+out*long*.6,.022],[at+out*long+Vector3(.1,-.05,0),.007]],4,.55,.05)
	var g := Forge.new(331+number)
	g.disc(body[0][0]-Vector3(.004,0,0),Vector3.LEFT,.25,Color("83704f"),10)
	g.disc(body[5][0]+Vector3(.004,0,0),Vector3.RIGHT,.18,Color("6d5c42"),10)
	return [[st.commit(),load("res://art/flora/trees.tres")],plain(g)]

func roots() -> Array:
	# Roots across the way, out of the ground and into it again.
	var dice := RandomNumberGenerator.new()
	dice.seed = 360+number
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := 0
	for k in 6:
		var at := Vector3(dice.randf_range(-.4,.4),0,dice.randf_range(-.5,.5))
		var way := (0.0 if k%2 else PI)+dice.randf_range(-.6,.6)
		var thick := dice.randf_range(.045,.095)
		var path := []
		var many := 9
		for i in many:
			var t := i/float(many-1)
			path.append([at+Vector3(0,thick*.25+.055*sin(t*PI*2.0+k)-.10*t*t,0),thick*(1.0-.75*t)])
			way += dice.randf_range(-.38,.38)
			at += Vector3(cos(way),0,sin(way))*dice.randf_range(.24,.38)
		from = limb(st,from,path,5,.60,.20)
	return [[st.commit(),load("res://art/flora/trees.tres")]]

func litter() -> Array:
	# Fallen twigs, and cones.
	var g := Forge.new(390+number)
	for k in 15:
		var at := Vector3(g.rng.randf_range(-1.1,1.1),.02,g.rng.randf_range(-1.1,1.1))
		var way := Vector3.RIGHT.rotated(Vector3.UP,g.rng.randf()*TAU)
		var long := g.rng.randf_range(.25,.95)
		var c := Color("3f3226").lightened(.10*g.rng.randf())
		var bend := at+way*long*.5+way.cross(Vector3.UP)*long*.10+Vector3(0,.03,0)
		g.tube(at,bend,.013,.010,c,3)
		g.tube(bend,at+way*long,.010,.003,c,3)
		if k%2:
			g.tube(bend,bend+(way.rotated(Vector3.UP,.8))*long*.35+Vector3(0,.04,0),.007,.002,c,3)
	for k in 7:
		var at := Vector3(g.rng.randf_range(-1.0,1.0),.03,g.rng.randf_range(-1.0,1.0))
		var way := Vector3.RIGHT.rotated(Vector3.UP,g.rng.randf()*TAU)
		g.stick(at-way*.06,at,.012,.030,Color("5e4329"),5)
		g.stick(at,at+way*.08,.030,.006,Color("543a23"),5)
	return [plain(g)]
