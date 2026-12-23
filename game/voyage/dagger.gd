extends RefCounted

# The captain's dagger (0.58), made in code. The hand closes round the middle of
# the grip at the origin, the blade runs along -z and its edge faces -y, as the
# sword's does (painted.gd grip). Only a picture: it strikes as a sword does.

const Forge = preload("res://world/pieces/forge.gd")
const STEEL := Color("aeb6bb")
const BRASS := Color("b98d42")
const HIDE := Color("4b2b22")
static var _made: ArrayMesh

static func model() -> ArrayMesh:
	if _made:
		return _made
	var f := Forge.new(23)
	# A blade with a ridge down each flat, narrowing in the last third.
	var rows := [[-.062,.0165,.0042],[-.10,.0175,.0044],[-.21,.0145,.0038],[-.285,.0085,.0026],[-.325,.0004,.0004]]
	for i in rows.size()-1:
		var a: Array = rows[i]
		var b: Array = rows[i+1]
		for side in [-1.0,1.0]:
			for edge in [-1.0,1.0]:
				var tone := STEEL.lightened(.10) if edge*side>0 else STEEL.darkened(.16)
				f.plate(Vector3(0,edge*a[1],a[0]),Vector3(side*a[2],0,a[0]),Vector3(side*b[2],0,b[0]),Vector3(0,edge*b[1],b[0]),Vector3(side,edge*.2,0),tone)
	# Guard, bound grip and pommel.
	f.stick(Vector3(0,-.040,-.060),Vector3(0,.0,-.056),.0062,.0088,BRASS,7)
	f.stick(Vector3(0,.0,-.056),Vector3(0,.040,-.060),.0088,.0062,BRASS,7)
	for i in 7:
		var z := -.050+i*.0145
		f.stick(Vector3(0,0,z),Vector3(0,0,z+.0145),.0128+.0014*(i%2),.0128+.0014*((i+1)%2),HIDE.lightened(.05*(i%2)),8)
	f.stick(Vector3(0,0,.050),Vector3(0,0,.060),.012,.0185,BRASS,8)
	f.stick(Vector3(0,0,.060),Vector3(0,0,.074),.0185,.009,BRASS,8)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .42
	look.metallic = .35
	_made = f.finish(look)
	return _made
