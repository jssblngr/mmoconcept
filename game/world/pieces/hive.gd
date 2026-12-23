@tool
extends "res://world/prop.gd"

# What stands about in the Redjaw Hive (0.49), made in code like the other
# pieces. kind says which; number turns one into another of the same. What
# shines lights the walls round it for nothing (world/hollow.gd GLOWS) and is
# a lamp for whoever walks by (lamps.gd KINDS).

const Forge = preload("res://world/pieces/forge.gd")
const KINDS := ["glowworms","glowcaps","fungus_bed","resin","amber","eggs","larder","husk","spoil","pillar","roots","timbers","throne"]
@export_enum("glowworms","glowcaps","fungus_bed","resin","amber","eggs","larder","husk","spoil","pillar","roots","timbers","throne") var kind := "glowcaps":
	set(value):
		kind = value
		make()
@export var number := 1:
	set(value):
		number = value
		make()

# x, z, radius, for the kinds that stand in the way.
const FEET := {"eggs":[Vector3(0,0,.62)],"larder":[Vector3(0,0,.8)],"spoil":[Vector3(0,0,.75)],"pillar":[Vector3(0,0,.95)],
	"throne":[Vector3(0,-1.2,2.4),Vector3(-3.4,-.6,1.5),Vector3(3.4,-.6,1.5)]}
static var _meshes := {}
static var _shine: StandardMaterial3D

func automatic() -> Array:
	return FEET.get(kind,[])

func _ready():
	make()
	super()

func make():
	if not is_inside_tree() or DisplayServer.get_name()=="headless" and not Engine.is_editor_hint():
		return
	var body: MeshInstance3D = get_node_or_null("_Body")
	if not body:
		body = MeshInstance3D.new()
		body.name = "_Body"
		add_child(body)
	body.mesh = model(kind,number)

static func shine() -> StandardMaterial3D:
	if not _shine:
		_shine = StandardMaterial3D.new()
		_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shine.vertex_color_use_as_albedo = true
		_shine.vertex_color_is_srgb = true
	return _shine

static func model(what: String,which: int) -> ArrayMesh:
	var id := "%s:%d" % [what,which]
	if _meshes.has(id):
		return _meshes[id]
	var dull = Forge.new(which*31+7)
	var lit = Forge.new(which*17+3)
	var rng: RandomNumberGenerator = dull.rng
	var glows := true
	match what:
		"glowworms":
			# Threads let down from above the light, a bead on each.
			for i in 11:
				var x := rng.randf_range(-.9,.9)
				var z := rng.randf_range(-.5,.1)
				var top := rng.randf_range(2.3,3.1)
				var low := top-rng.randf_range(.5,1.7)
				dull.stick(Vector3(x,top,z),Vector3(x,low,z),.008,.006,Color("6f7f56"),3)
				for k in 3:
					var y := lerpf(low,top,k*.3)
					lit.stick(Vector3(x,y-.05,z),Vector3(x,y+.05,z),.012,.030-.006*k,Color("e8ffb0") if k==0 else Color("a8d870"),5)
		"glowcaps":
			for i in 8:
				var a := i*2.4+which
				var q := .24*sqrt(i)
				var foot := Vector3(cos(a)*q,0,sin(a)*q)
				var tall := rng.randf_range(.28,.72)*(1.2-.09*i)
				var head := foot+Vector3(cos(a)*.08,tall,sin(a)*.08)
				lit.stick(foot,head,.035,.025,Color("2f6a68"),5)
				lit.stick(head-Vector3(0,.03,0),head+Vector3(0,.10,0),.17*(1.1-.06*i),.04,Color("5fd6cc") if i%3 else Color("9af2e0"),8)
		"fungus_bed":
			# A bed of chewed leaf with pale fingers standing in rows.
			for i in 5:
				dull.box(Vector3(rng.randf_range(-.6,.6),.03,rng.randf_range(-.5,.5)),Vector3(1.7,.18,1.3),Color("3a4a30").lightened(rng.randf()*.1),Basis(Vector3.UP,rng.randf()*3))
			for i in 26:
				var p := Vector3(rng.randf_range(-1.2,1.2),.05,rng.randf_range(-.95,.95))
				var tall := rng.randf_range(.16,.52)
				dull.stick(p,p+Vector3(rng.randf_range(-.05,.05),tall,0),.035,.028,Color("b9c4a2"),5)
				lit.stick(p+Vector3(0,tall,0),p+Vector3(0,tall+.09,0),.06,.02,Color("bfeed8") if i%4 else Color("6fe0cc"),6)
		"resin":
			# Red resin welling out of the wall and set hard.
			for i in 6:
				var a := i*1.1+which
				var p := Vector3(cos(a)*.42,0,sin(a)*.25)
				var tall := rng.randf_range(.3,1.25)
				lit.stick(p,p+Vector3(rng.randf_range(-.1,.1),tall*.6,-.05),.24,.18,Color("a8281c"),7)
				lit.stick(p+Vector3(0,tall*.6,-.05),p+Vector3(rng.randf_range(-.1,.1),tall,-.1),.18,.03,Color("ff6a3c") if i%2 else Color("e0442a"),7)
			for i in 5:
				dull.box(Vector3(rng.randf_range(-.8,.8),.08,rng.randf_range(-.2,.4)),Vector3.ONE*rng.randf_range(.18,.36),Color("5a2018"),Basis.from_euler(Vector3(rng.randf(),rng.randf()*6,0)))
		"amber":
			# Comb: six-sided cells of wax, full of light.
			for row in 4:
				for i in 5-row%2:
					var c := Vector3((i-2+.5*(row%2))*.44,.28+row*.38,-.12+rng.randf_range(-.08,.05))
					dull.stick(c+Vector3(0,0,-.35),c+Vector3(0,0,.06),.25,.25,Color("a8702c"),6)
					if rng.randf()<.72:
						lit.stick(c+Vector3(0,0,.05),c+Vector3(0,0,.09),.19,.15,Color("ffc24a") if rng.randf()<.6 else Color("ff9a2c"),6)
			for i in 4:
				var p := Vector3(rng.randf_range(-.9,.9),0,rng.randf_range(.1,.4))
				lit.stick(p,p+Vector3(0,.07,0),.13,.07,Color("ffb23c"),7)
		"eggs":
			for i in 5:
				var a := i*1.257+which*.7
				var q := .40 if i else 0.0
				var foot := Vector3(cos(a)*q,0,sin(a)*q)
				var tall := rng.randf_range(.46,.66)
				var fat := tall*.40
				var last := .0
				for k in 5:
					var from := k/5.0
					var to := (k+1)/5.0
					lit.stick(foot+Vector3(0,tall*from,0),foot+Vector3(0,tall*to,0),fat*sin(PI*clampf(from*.86+.12,0,1)),fat*sin(PI*clampf(to*.86+.12,0,1)) if k<4 else .03,Color("a8642c").lerp(Color("eeb468"),from),9)
			for i in 8:
				var a := i*TAU/8
				dull.stick(Vector3(cos(a)*.72,-.02,sin(a)*.72),Vector3(cos(a)*.5,.16,sin(a)*.5),.12,.04,Color("7a3a24"),5)
		"larder":
			# Seed, leaf and a farmer's lost barley, packed to the wall.
			for i in 34:
				var a := rng.randf()*TAU
				var q := sqrt(rng.randf())*.85
				var y := (1-q)*.85*rng.randf()
				dull.box(Vector3(cos(a)*q,y+.08,sin(a)*q),Vector3(.24,.16,.18)*rng.randf_range(.8,1.5),[Color("d8b054"),Color("8c9a4a"),Color("b8864a"),Color("6c7a3a")][i%4],Basis.from_euler(Vector3(rng.randf()*3,rng.randf()*6,rng.randf()*3)))
			glows = false
		"husk":
			# A shell somebody has grown out of.
			for i in 5:
				var p := Vector3(rng.randf_range(-.6,.6),.10,rng.randf_range(-.4,.4))
				var turn := Basis.from_euler(Vector3(rng.randf_range(-.5,.5),rng.randf()*6,rng.randf_range(-.4,.4)))
				for k in 4:
					var a := -1.1+k*.55
					dull.box(p+turn*Vector3(sin(a)*.24,cos(a)*.16,0),Vector3(.17,.03,.40-.04*i),Color("b4543a").lerp(Color("d89a78"),rng.randf()*.7),turn*Basis(Vector3.FORWARD,a))
			for i in 4:
				var p := Vector3(rng.randf_range(-.8,.8),.03,rng.randf_range(-.6,.6))
				dull.stick(p,p+Vector3(rng.randf_range(-.4,.4),.05,rng.randf_range(-.4,.4)),.03,.015,Color("8a4632"),4)
			glows = false
		"spoil":
			for i in 22:
				var a := rng.randf()*TAU
				var q := sqrt(rng.randf())*.85
				var big := rng.randf_range(.16,.42)
				dull.box(Vector3(cos(a)*q,(1-q)*.55*rng.randf()+big*.2,sin(a)*q),Vector3.ONE*big,Color("7c4a30").lightened(rng.randf()*.14),Basis.from_euler(Vector3(rng.randf()*3,rng.randf()*6,rng.randf()*3)))
			glows = false
		"pillar":
			# Clay left standing, waisted, ribbed by many small jaws.
			var y := -.3
			var lean := Vector3.ZERO
			var last := 0.0
			for i in 13:
				var u := i/12.0
				var wide := .50+.62*pow(absf(u-.52)*2,2.4)+rng.randf_range(-.05,.05)
				var next := y+.30
				var to := lean+Vector3(rng.randf_range(-.05,.05),0,rng.randf_range(-.05,.05))
				dull.stick(lean+Vector3(0,y,0),to+Vector3(0,next,0),last if last else wide,wide,Color("8a5232").lightened(rng.randf()*.10).darkened(.22*u),14)
				last = wide
				lean = to
				y = next
			glows = false
		"roots":
			for i in 7:
				var p := Vector3(rng.randf_range(-1.0,1.0),rng.randf_range(2.4,3.2),-.25)
				for k in 4:
					var q := p+Vector3(rng.randf_range(-.28,.28),-rng.randf_range(.4,.8),rng.randf_range(-.05,.22))
					dull.stick(p,q,.055-.012*k,.043-.012*k,Color("6d5236").lightened(rng.randf()*.12),5)
					p = q
			glows = false
		"timbers":
			# Pit props: two posts and a cap across the way.
			for side in [-1.0,1.0]:
				dull.stick(Vector3(side*1.55,-.3,0),Vector3(side*1.38,2.3,0),.13,.11,Color("7a5c3c"),7)
				dull.stick(Vector3(side*1.45,1.5,0),Vector3(side*.85,2.3,0),.07,.07,Color("6a4e34"),5)
			dull.stick(Vector3(-1.95,2.38,.02),Vector3(1.95,2.30,-.02),.14,.13,Color("83643f"),7)
			glows = false
		"throne":
			# The great comb the Queen lies before.
			for row in 7:
				var across := 9-absi(row-2)
				for i in across:
					var x := (i-(across-1)*.5)*.98
					var c := Vector3(x,.45+row*.82,-1.3-.05*x*x+rng.randf_range(-.15,.1))
					dull.stick(c+Vector3(0,0,-.9),c+Vector3(0,0,.1),.56,.56,Color("9a5e26"),6)
					if rng.randf()<.8:
						lit.stick(c+Vector3(0,0,.09),c+Vector3(0,0,.16),.44,.36,[Color("ffc24a"),Color("ff9a2c"),Color("ffdc86")][rng.randi()%3],6)
			for i in 9:
				var a := PI*i/8.0
				dull.stick(Vector3(cos(a)*4.6,-.2,-.6+sin(a)*1.6),Vector3(cos(a)*5.0,rng.randf_range(1.2,3.2),-1.0+sin(a)*1.4),.42,.05,Color("7c3020"),7)
	var mesh: ArrayMesh = dull.finish()
	if glows:
		mesh = lit.finish(shine(),mesh)
	_meshes[id] = mesh
	return mesh
