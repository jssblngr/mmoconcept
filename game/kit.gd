extends RefCounted

# What the soldiers at the toll and the fort carry (0.48): a kettle helm on
# the head (headgear.gd), and a spear, shield or bow. Small coloured meshes
# made in code and shared. Client only.

const Forge = preload("res://world/pieces/forge.gd")
const Headgear = preload("res://headgear.gd")
const STEEL := Color("8b8f93")
const DARK := Color("4a4d50")
const ASH := Color("8a6b48")
const RED := Color("7c2f2a")
const LEATHER := Color("4d3626")
static var _made := {}

static func made(what: String) -> ArrayMesh:
	if not _made.has(what):
		_made[what] = {"spear":spear,"shield":shield,"bow":bow}[what].call()
	return _made[what]

# On top of dress(): actor is a traveler.gd figure.
static func equip(actor,what: String):
	for old in actor.find_children("Kit*","",true,false):
		old.queue_free()
	if what=="":
		return
	Headgear.wear(actor.skeleton,actor.body,"helm")
	# The shaft stands on the ground beside them; a shield hangs on the left arm.
	var tall: float = actor.stature()
	var held := piece(what)
	held.name = "KitHeld"
	actor.add_child(held)
	match what:
		"spear": held.position = Vector3(-.36,0,-.13)*tall
		"shield":
			held.position = Vector3(.34,.92,-.12)*tall
			held.rotation = Vector3(0,-.5,0)
		"bow":
			held.position = Vector3(.10,1.12,.17)*tall
			held.rotation = Vector3(0,PI,.55)
	held.scale = Vector3.ONE*tall

static func piece(what: String) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "Kit"+what.capitalize()
	out.mesh = made(what)
	return out

static func spear() -> ArrayMesh:
	var f := Forge.new()
	f.stick(Vector3.ZERO,Vector3(.015,2.25,0),.019,.016,ASH,7)
	f.stick(Vector3(0,-.01,0),Vector3(0,.07,0),.024,.022,DARK,7)
	f.stick(Vector3(.015,2.20,0),Vector3(.016,2.33,0),.025,.018,DARK,7)
	f.stick(Vector3(.016,2.32,0),Vector3(.017,2.40,0),.012,.036,STEEL,4)
	f.stick(Vector3(.017,2.40,0),Vector3(.018,2.62,0),.036,.002,STEEL.lightened(.12),4)
	# A strip of the fort's red under the head.
	f.box(Vector3(.055,2.10,0),Vector3(.09,.15,.012),RED,Basis(Vector3.BACK,.12))
	return f.finish()

# A round shield: planks, an iron rim and a boss. Its face is toward -z.
static func shield() -> ArrayMesh:
	var f := Forge.new()
	f.stick(Vector3(0,0,.02),Vector3(0,0,-.02),.37,.37,RED,18)
	f.stick(Vector3(0,0,.024),Vector3(0,0,-.012),.39,.39,DARK,18)
	f.stick(Vector3(0,0,-.02),Vector3(0,0,-.085),.095,.035,STEEL,10)
	for i in 8:
		var way := i*TAU/8
		f.box(Vector3(cos(way)*.31,sin(way)*.31,-.025),Vector3(.026,.026,.02),STEEL)
	f.box(Vector3(0,0,-.022),Vector3(.68,.035,.012),DARK)
	return f.finish()

static func bow() -> ArrayMesh:
	var f := Forge.new()
	var last := Vector3(0,-.80,.16)
	for i in range(1,11):
		var t := i/10.0*2.0-1.0
		var next := Vector3(0,t*.80,.16*t*t)
		f.stick(last,next,.012+.008*(1.0-absf(t)),.012+.008*(1.0-absf(t)),ASH.darkened(.15),6)
		last = next
	f.stick(Vector3(0,-.80,.16),Vector3(0,.80,.16),.003,.003,Color("d8cfb8"),4)
	f.stick(Vector3(0,-.07,0),Vector3(0,.07,0),.026,.026,LEATHER,7)
	return f.finish()
