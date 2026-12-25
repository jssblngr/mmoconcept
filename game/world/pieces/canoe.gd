@tool
extends "res://world/prop.gd"

# SPOILERS (docs/teachers.md). A narrow canoe: sheets of bark sewn over bent ribs,
# the seams blacked with pitch. Both ends are alike and stand up a little. It lies
# along z, the right way up. Turn it over in the tile for one that has been put
# away. How long, how wide and how weathered are its own.

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const FRESH := [Color("b98f5f"),Color("c9a878"),Color("a97c4e")]
const GREY := [Color("c4bcaf"),Color("d8d0c1"),Color("aaa397"),Color("cdc2ae")]
const WOOD := Color("9c7f5c")
const PITCH := Color("2a2522")
const DEPTH := .30
static var _made := {}

@export_range(2.5,7.0,.1,"suffix:m") var length := 3.9:
	set(value):
		length = value
		sew()
@export_range(.5,1.2,.02,"suffix:m") var beam := .64:
	set(value):
		beam = value
		sew()
## 0 as it came from the tree, 1 after years in the dry.
@export_range(0.0,1.0) var aged := 1.0:
	set(value):
		aged = value
		sew()
@export var number := 1:
	set(value):
		number = value
		sew()

var f

func automatic() -> Array:
	var out := []
	var n := ceili(length/.5)
	for i in n+1:
		out.append(Vector3(0,lerpf(-length*.5+.2,length*.5-.2,float(i)/n),beam*.45))
	return out

func _ready():
	sew()
	super()

func sew():
	if not is_inside_tree():
		return
	var part: MeshInstance3D = get_node_or_null("Bark")
	if not part:
		return
	var key := [length,beam,aged,number]
	if not _made.has(key):
		_made[key] = build()
	part.mesh = _made[key]

# t runs from one end (-1) to the other, s from one side (-1) over the keel.
func skin(t: float,s: float) -> Vector3:
	var a := absf(t)
	var half := beam*.5*pow(maxf(0.0,1.0-pow(a,2.3)),.75)+.012
	var keel := .11*pow(smoothstep(.72,1.0,a),1.6)
	var side := DEPTH+.17*pow(a,4.0)
	var x := half*sin(clampf(s,-1,1)*PI*.5)
	# Full in the middle, sharp at the ends.
	var y := lerpf(keel,side,pow(absf(s),lerpf(2.7,1.3,a)))
	# The stems curve back over themselves.
	var z := length*.5*(t-signf(t)*.055*pow(a,14.0)*pow(maxf(0.0,(y-keel)/(side-keel)),2.0)*1.6)
	return Vector3(x,y,z)

func build() -> ArrayMesh:
	f = Forge.new(900+number)
	f.grain = 1.0
	var along := 30
	var around := 10
	var sheet: Color
	var lot := 0.0
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.RIGHT
	for i in along:
		if i%5==0:
			sheet = FRESH[f.rng.randi()%FRESH.size()].lerp(GREY[f.rng.randi()%GREY.size()],aged)
			lot = f.rng.randf()
		var t0 := ends(float(i)/along)
		var t1 := ends(float(i+1)/along)
		for k in around:
			var s0 := float(k)/around*2-1
			var s1 := float(k+1)/around*2-1
			var a := skin(t0,s0)
			var b := skin(t1,s0)
			var c := skin(t1,s1)
			var d := skin(t0,s1)
			var mid := (a+c)*.5
			var out := (mid-Vector3(0,DEPTH*1.1,mid.z)).normalized()
			var tone: Color = sheet.darkened(f.rng.randf()*.09)
			tone.a = lot
			f.plate(a,b,c,d,out,tone)
			var in_ := out*.014
			f.plate(a-in_,b-in_,c-in_,d-in_,-out,Color(WOOD.lerp(GREY[2],aged*.6).darkened(.30+f.rng.randf()*.1),lot))
	# Seams across, and along each side where the bark was cut and lapped.
	for i in range(5,along,5):
		var t := ends(float(i)/along)
		for k in around:
			var a := skin(t,float(k)/around*2-1)
			var b := skin(t,float(k+1)/around*2-1)
			var lift := Vector3(signf(a.x+b.x)*.004,-.006,0)
			f.stick(a+lift,b+lift,.017,.017,Color(PITCH,.2),5)
	for s in [-1,1]:
		for i in range(4,along-4):
			var a := skin(ends(float(i)/along),s*.62)
			var b := skin(ends(float(i+1)/along),s*.62)
			var lift := Vector3(s*.006,-.004,0)
			if i%5<3:
				f.stick(a+lift,b+lift,.010,.010,Color(PITCH.lightened(.12),.2),4)
	# The gunwales, lashed with root, and the stems.
	for s in [-1,1]:
		for i in along:
			var a := skin(ends(float(i)/along),s)
			var b := skin(ends(float(i+1)/along),s)
			f.stick(a,b,.022,.022,Jetty.tone(f,WOOD.lerp(GREY[1],aged*.7),.08),5)
			if i%2==0:
				var m := a.lerp(b,.5)
				f.stick(m-Vector3(0,.045,0),m+Vector3(0,.028,0),.029,.029,Color(PITCH.lightened(.25),.3),5)
	for q in [-1,1]:
		var last := skin(q*1.0,0)
		for k in range(1,6):
			var p := skin(q*1.0,k/5.0)
			p.x = 0
			f.stick(last,p,.026,.024,Color(PITCH.lightened(.06),.2),5)
			last = p
	# Ribs and three thwarts, for whoever looks into one the right way up.
	var ribs := int(length/.26)
	for i in ribs:
		var t := lerpf(-.80,.80,float(i)/(ribs-1))
		for k in 8:
			var a := skin(t,k/4.0-1)*Vector3(.95,1,1)+Vector3(0,.022,0)
			var b := skin(t,(k+1)/4.0-1)*Vector3(.95,1,1)+Vector3(0,.022,0)
			f.stick(a,b,.014,.014,Jetty.tone(f,WOOD.lerp(GREY[1],aged*.5)),4)
	for t in [-.46,0.0,.46]:
		var a := skin(t,-1)
		var b := skin(t,1)
		f.box((a+b)*.5-Vector3(0,.02,0),Vector3(a.distance_to(b),.025,.07),Jetty.tone(f,WOOD.lerp(GREY[1],aged*.6)))
	return f.finish(Jetty.look())

# Closer together toward the ends, where it curves most.
func ends(u: float) -> float:
	return sin((u*2-1)*PI*.5)
