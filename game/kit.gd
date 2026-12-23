extends RefCounted

# What the soldiers at the toll and the fort carry (0.48): a kettle helm on
# the head, a studded collar, and a spear, shield or bow. Small coloured
# meshes made in code and shared, set on the figure's own bones. Client only.

const Forge = preload("res://world/pieces/forge.gd")
const Character = preload("res://character.gd")
const STEEL := Color("8b8f93")
const DARK := Color("4a4d50")
const ASH := Color("8a6b48")
const RED := Color("7c2f2a")
const LEATHER := Color("4d3626")
# Where a helm sits on the painted figures, measured from their models.
const SKULL := {"human_m":Vector3(.008,1.746,-.002),"human_f":Vector3(.012,1.712,-.032)}
static var _made := {}

static func made(what: String) -> ArrayMesh:
	if not _made.has(what):
		_made[what] = {"helm":helm,"spear":spear,"shield":shield,"bow":bow}[what].call()
	return _made[what]

# On top of dress(): actor is a traveler.gd figure.
static func equip(actor,what: String):
	for old in actor.find_children("Kit*","",true,false):
		old.queue_free()
	if what=="":
		return
	var rig: Skeleton3D = actor.skeleton
	var head := BoneAttachment3D.new()
	head.name = "KitHead"
	rig.add_child(head)
	head.bone_name = "Head"
	var crown := piece("helm")
	head.add_child(crown)
	# Stand the helm upright on the crown, whichever way this body's head bone lies.
	var rest := rig.get_bone_global_rest(rig.find_bone("Head"))
	var top := 0.0
	var outfit: MeshInstance3D = rig.get_node_or_null("Outfit")
	if outfit and outfit.mesh:
		top = outfit.mesh.get_aabb().end.y
	var at := Vector3(rest.origin.x,top-.115*(top-rest.origin.y)/.27,rest.origin.z)
	var lean := Basis()
	if SKULL.has(actor.body):
		# Painted heads (0.57) stand forward of their bone, and the hair draws in
		# as it does under a hood.
		at = SKULL[actor.body]
		var tuck := outfit.find_blend_shape_by_name("HoodTuck")
		if tuck>=0:
			outfit.set_blend_shape_value(tuck,1.0)
		# Pushed back a little, to see out from under.
		lean = Basis(Vector3.RIGHT,.14)
	crown.transform = rest.affine_inverse()*Transform3D(lean.scaled(Vector3.ONE*(top-rest.origin.y)/.27),at)
	# The shaft stands on the ground beside them; a shield hangs on the left arm.
	var tall := top/1.8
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

# A kettle helm: a round skull, a turned-down brim and a riveted band.
static func helm() -> ArrayMesh:
	var f := Forge.new()
	var ring := [[.0,.128],[.05,.124],[.095,.104],[.125,.070],[.140,.030],[.145,.0]]
	for i in ring.size()-1:
		f.stick(Vector3(0,ring[i][0],0),Vector3(0,ring[i+1][0],0),ring[i][1],maxf(.004,ring[i+1][1]),STEEL.darkened(.05*(i%2)),12)
	f.stick(Vector3(0,-.030,0),Vector3(0,.004,0),.196,.132,STEEL.darkened(.12),12)
	f.stick(Vector3(0,-.036,0),Vector3(0,-.029,0),.193,.197,DARK,12)
	f.stick(Vector3(0,.004,0),Vector3(0,.026,0),.133,.131,DARK,12)
	f.box(Vector3(0,.10,0),Vector3(.022,.10,.20),DARK)
	return f.finish()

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
