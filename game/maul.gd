extends RefCounted

# A maul, made in code as the dagger is (voyage/dagger.gd): the right hand closes
# round the haft at the origin, the head is out along -z and the left hand takes
# the butt end, at +z. Iron, two hafts bound with rawhide, a leather grip.

const Forge = preload("res://world/pieces/forge.gd")
const IRON := Color("6f757b")
const ASH := Color("8f6a42")
const RAWHIDE := Color("cdb48a")
const HIDE := Color("4b2b22")
const HEAD := .74            # metres from the right hand to the middle of the head
const BUTT := .30            # and to where the left hand goes
static var _made: ArrayMesh

static func model() -> ArrayMesh:
	if _made:
		return _made
	var f := Forge.new(29)
	f.stick(Vector3(0,0,BUTT+.08),Vector3(0,0,-HEAD-.10),.021,.019,ASH,8)
	f.stick(Vector3(0,0,BUTT+.08),Vector3(0,0,BUTT+.11),.028,.024,IRON,8)
	# Where the hands go.
	for i in 5:
		for at in [.055,BUTT+.055]:
			var z: float = at-i*.028
			f.stick(Vector3(0,0,z),Vector3(0,0,z-.028),.0245+.0015*(i%2),.0245+.0015*((i+1)%2),HIDE.lightened(.05*(i%2)),8)
	# The head lies across the haft, struck face down (-y), with a collar at each end.
	f.box(Vector3(0,0,-HEAD),Vector3(.125,.25,.125),IRON,Basis.IDENTITY)
	for side in [-1.0,1.0]:
		f.box(Vector3(0,side*.135,-HEAD),Vector3(.155,.06,.155),IRON.lightened(.14),Basis.IDENTITY)
		f.box(Vector3(0,side*.172,-HEAD),Vector3(.125,.016,.125),IRON.lightened(.30),Basis.IDENTITY)
	# Rawhide, crossed under the head.
	for i in 4:
		f.stick(Vector3(0,0,-HEAD+.075+i*.022),Vector3(0,0,-HEAD+.095+i*.022),.028,.028,RAWHIDE.darkened(.08*(i%2)),8)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .55
	look.metallic = .2
	_made = f.finish(look)
	return _made
