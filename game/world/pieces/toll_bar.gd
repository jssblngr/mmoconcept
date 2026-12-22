@tool
extends "res://world/prop.gd"

# A counterweighted pole across a road (0.46). It lifts for whoever may pass
# and comes down behind them: coast.gd says when. Only a picture. What stops
# people is the gate marker beside it and the rule in toll.gd.

@export_range(3.0,12.0,0.1,"suffix:m") var width := 6.0:
	set(value):
		width = value
		build()

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const HIGH := 1.02
const LIFTED := 1.25         # radians
static var _made := {}
var raised := 0.0

func _ready():
	build()
	add_to_group("toll_bars")
	super()

func automatic() -> Array:
	return [Vector3(-width*.5,0,.14),Vector3(width*.5,0,.12)]

func build():
	var stand: MeshInstance3D = get_node_or_null("Posts")
	var pole: MeshInstance3D = get_node_or_null("Pole")
	if not is_inside_tree() or not stand or not pole:
		return
	if not _made.has(width):
		_made[width] = [posts(width),bar(width)]
	stand.mesh = _made[width][0]
	pole.mesh = _made[width][1]
	pole.position = Vector3(-width*.5,HIGH,0)

# wanted: whether it should be up. Goes up quickly, comes down slowly.
func lift(wanted: bool,dt: float):
	raised = move_toward(raised,1.0 if wanted else 0.0,dt*(1.5 if wanted else .8))
	get_node("Pole").rotation.z = smoothstep(0.0,1.0,raised)*LIFTED

static func wood(f,a: Vector3,b: Vector3,ra: float,rb: float,colour: Color,sides:=8):
	f.u_axis = (b-a).normalized()
	f.v_axis = Vector3.UP if absf(f.u_axis.y)<.7 else Vector3(.7,0,.7)
	f.stick(a,b,ra,rb,Jetty.tone(f,colour),sides)

static func posts(w: float) -> ArrayMesh:
	var f := Forge.new(41)
	f.grain = 1.0
	for z in [-.13,.13]:
		wood(f,Vector3(-w*.5,-.3,z),Vector3(-w*.5,HIGH+.28,z),.085,.075,Color("8d7354"))
	wood(f,Vector3(-w*.5,HIGH,-.2),Vector3(-w*.5,HIGH,.2),.03,.03,Color("3b3937"),6)
	# The far post has a fork for the pole to rest in.
	wood(f,Vector3(w*.5,-.3,0),Vector3(w*.5,HIGH-.1,0),.09,.08,Color("8d7354"))
	for z in [-.1,.1]:
		wood(f,Vector3(w*.5,HIGH-.16,z*.3),Vector3(w*.5,HIGH+.13,z),.035,.03,Color("8d7354"),6)
	return f.finish(Jetty.look())

# From the pivot at the origin along +x, banded in the fort's red.
static func bar(w: float) -> ArrayMesh:
	var f := Forge.new(43)
	f.grain = 1.0
	var bands := maxi(4,roundi(w/.75))
	for i in bands:
		var a := lerpf(.1,w+.22,float(i)/bands)
		var b := lerpf(.1,w+.22,float(i+1)/bands)
		wood(f,Vector3(a,0,0),Vector3(b,0,0),lerpf(.075,.05,float(i)/bands),lerpf(.075,.05,float(i+1)/bands),Color("8e352c") if i%2 else Color("cbb893"))
	wood(f,Vector3(-.75,0,0),Vector3(.12,0,0),.085,.078,Color("8d7354"))
	# The counterweight: a stone slung in rope.
	wood(f,Vector3(-.62,-.06,0),Vector3(-.62,-.22,0),.02,.02,Color("b59d6c"),5)
	f.stick(Vector3(-.62,-.20,0),Vector3(-.62,-.33,0),.10,.17,Color("8f8a80"),7)
	f.stick(Vector3(-.62,-.33,0),Vector3(-.62,-.50,0),.17,.11,Color("857f75"),7)
	return f.finish(Jetty.look())
