@tool
extends "res://world/prop.gd"

# SPOILERS (docs/teachers.md). A narrow canoe: sheets of bark sewn over bent ribs,
# the seams blacked with pitch. Both ends are alike and stand up a little. It lies
# along z, the right way up. Turn it over in the tile for one that has been put
# away. How long, how wide and how weathered are its own.

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const FRESH := [Color("b98f5f"),Color("c9a878"),Color("a97c4e")]
const GREY := [Color("cdc4b4"),Color("dad1c1"),Color("b9b0a1"),Color("d0c6b2")]
const WOOD := Color("9c7f5c")
const PITCH := Color("4a3f36")
const DEPTH := .30
static var _made := {}

@export_range(2.5,7.0,.1,"suffix:m") var length := 4.4:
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
	var half := beam*.5*pow(maxf(0.0,1.0-pow(a,1.7)),.85)+.012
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
	var along := 24
	var around := 8
	var sheet: Color
	var lot := 0.0
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.RIGHT
	for i in along:
		if i%6==0:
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
	# Seams across, where one sheet laps the next.
	for i in range(6,along,6):
		var t := ends(float(i)/along)
		for k in around:
			var a := skin(t,float(k)/around*2-1)
			var b := skin(t,float(k+1)/around*2-1)
			var lift := Vector3(signf(a.x+b.x)*.004,-.006,0)
			f.tube(a+lift,b+lift,.011,.011,Color(PITCH,.2),4)
	# The gunwales, lashed with root, and the stems, blacked where the two sides meet:
	# that is what shows from far off that it is a boat.
	for s in [-1,1]:
		for i in along:
			var a := skin(ends(float(i)/along),s)
			var b := skin(ends(float(i+1)/along),s)
			f.tube(a,b,.026,.026,Jetty.tone(f,WOOD.lerp(GREY[2],aged*.35),.08),5)
			if i%4==2:
				var m := a.lerp(b,.5)
				f.tube(m-Vector3(0,.045,0),m+Vector3(0,.028,0),.031,.031,Color(PITCH.lightened(.2),.3),4)
	for q in [-1,1]:
		var last := skin(q*.93,0)
		for k in range(0,6):
			var p := skin(q*1.0,k/5.0)
			p.x = 0
			f.stick(last,p,.030,.028,Color(PITCH.darkened(.25),.2),5)
			last = p
		# And a gore of pitch on either cheek.
		for s in [-1,1]:
			for k in 3:
				var a := skin(q*.86,s*(.30+k*.23))
				var b := skin(q*.86,s*(.53+k*.23))
				var out := Vector3(s*.006,-.002,0)
				f.plate(a+out,b+out,skin(q*.985,s*(.53+k*.23))+out,skin(q*.985,s*(.30+k*.23))+out,Vector3(s,0,0),Color(PITCH.lightened(.05),.4))
	# Ribs and three thwarts, for whoever looks into one the right way up.
	var ribs := int(length/.26)
	for i in ribs:
		var t := lerpf(-.80,.80,float(i)/(ribs-1))
		for k in 6:
			var a := skin(t,k/3.0-1)*Vector3(.95,1,1)+Vector3(0,.022,0)
			var b := skin(t,(k+1)/3.0-1)*Vector3(.95,1,1)+Vector3(0,.022,0)
			f.tube(a,b,.014,.014,Jetty.tone(f,WOOD.lerp(GREY[1],aged*.5)),4)
	for t in [-.46,0.0,.46]:
		var a := skin(t,-1)
		var b := skin(t,1)
		f.box((a+b)*.5-Vector3(0,.02,0),Vector3(a.distance_to(b),.025,.07),Jetty.tone(f,WOOD.lerp(GREY[1],aged*.6)))
	return f.finish(Jetty.look())

# Closer together toward the ends, where it curves most.
func ends(u: float) -> float:
	return sin((u*2-1)*PI*.5)
