extends Node3D

# The bow in a traveller's left hand (archery.gd): ash limbs, a string that
# comes back with the right hand, and the arrow on it. Made in code, as the
# torch is (carried.gd). It lies in the fist as the sword does, so its length
# is along -z and the string is on the side of the wrist, +y.

const Forge = preload("res://world/pieces/forge.gd")
const HALF := .62            # from the grip to either tip
const BACK := .15            # how far the tips stand behind the grip
const SHAFT := .74
static var _limbs: ArrayMesh
static var _arrow: ArrayMesh

var strings: Array[MeshInstance3D] = []
var nocked := MeshInstance3D.new()

func _ready():
	var limbs := MeshInstance3D.new()
	limbs.name = "Limbs"
	limbs.mesh = wood()
	add_child(limbs)
	var cord := CylinderMesh.new()
	cord.height = 1.0
	cord.top_radius = .005
	cord.bottom_radius = .005
	cord.radial_segments = 4
	cord.rings = 0
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("e4dcc6")
	cord.material = pale
	for i in 2:
		var string := MeshInstance3D.new()
		string.mesh = cord
		add_child(string)
		strings.append(string)
	nocked.mesh = arrow()
	add_child(nocked)
	draw_to(Vector3.ZERO,0.0,false)

# hand: where the fingers on the string are, here. amount: how much they have it.
func draw_to(hand: Vector3,amount: float,loaded: bool):
	var rest := Vector3(0,BACK,0)
	var nock := rest.lerp(Vector3(hand.x,maxf(BACK,hand.y),hand.z).limit_length(SHAFT),amount)
	for i in 2:
		var tip := Vector3(0,BACK,HALF*(1 if i else -1))
		strings[i].transform = between(tip,nock)
	nocked.visible = loaded and amount>.4
	if nocked.visible:
		nocked.transform = Transform3D(Basis.looking_at(Vector3(.02,0,0)-nock,Vector3(0,0,-1)),nock)

static func between(a: Vector3,b: Vector3) -> Transform3D:
	var along := b-a
	var side := along.cross(Vector3.RIGHT).normalized()
	return Transform3D(Basis(side.cross(along.normalized()),along,side),(a+b)*.5)

static func wood() -> ArrayMesh:
	if not _limbs:
		var f := Forge.new(11)
		var last := Vector3(0,BACK,-HALF)
		for i in range(1,13):
			var t := i/12.0*2.0-1.0
			var next := Vector3(0,BACK*t*t,HALF*t)
			var thick := .012+.010*(1.0-absf(t))
			f.stick(last,next,thick,thick,Color("8a5f38"),6)
			last = next
		f.stick(Vector3(0,0,-.075),Vector3(0,0,.075),.028,.028,Color("4a3020"),7)
		_limbs = f.finish()
	return _limbs

# Along -z with its nock at the origin. Stouter than life, to be seen from the
# height the game is played at.
static func arrow() -> ArrayMesh:
	if not _arrow:
		var f := Forge.new(12)
		f.stick(Vector3.ZERO,Vector3(0,0,-SHAFT+.08),.011,.011,Color("c9a878"),5)
		f.stick(Vector3(0,0,-SHAFT+.09),Vector3(0,0,-SHAFT),.026,.002,Color("b9bfc4"),4)
		for i in 3:
			var out := Vector3(cos(i*TAU/3+PI*.5),sin(i*TAU/3+PI*.5),0)
			f.box(out*.030+Vector3(0,0,-.10),Vector3(.008,.052,.15),Color("efe6d2"),Basis(Vector3.BACK,i*TAU/3))
		_arrow = f.finish()
	return _arrow
