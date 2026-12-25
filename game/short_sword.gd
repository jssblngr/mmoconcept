extends RefCounted

# The plain short sword (0.83), made in code as the dagger is (voyage/dagger.gd):
# the hand closes round the grip at the origin and the blade runs along -z. A broad
# leaf of a blade, an iron guard and a round wooden pommel. Nothing on it shines.

const Forge = preload("res://world/pieces/forge.gd")
const STEEL := Color("9ba3a8")
const IRON := Color("565b60")
const WOOD := Color("7a5534")
const HIDE := Color("3f2c22")
static var _made: ArrayMesh

static func model() -> ArrayMesh:
	if _made:
		return _made
	var f := Forge.new(31)
	var rows := [[-.066,.021,.0052],[-.16,.020,.0050],[-.34,.0235,.0048],[-.47,.019,.0040],[-.56,.0006,.0006]]
	for i in rows.size()-1:
		var a: Array = rows[i]
		var b: Array = rows[i+1]
		for side in [-1.0,1.0]:
			for edge in [-1.0,1.0]:
				var tone := STEEL.lightened(.10) if edge*side>0 else STEEL.darkened(.16)
				f.plate(Vector3(0,edge*a[1],a[0]),Vector3(side*a[2],0,a[0]),Vector3(side*b[2],0,b[0]),Vector3(0,edge*b[1],b[0]),Vector3(side,edge*.2,0),tone)
	f.box(Vector3(0,0,-.060),Vector3(.022,.118,.016),IRON,Basis.IDENTITY)
	for i in 7:
		var z := -.050+i*.0145
		f.stick(Vector3(0,0,z),Vector3(0,0,z+.0145),.0135+.0014*(i%2),.0135+.0014*((i+1)%2),HIDE.lightened(.05*(i%2)),8)
	f.stick(Vector3(0,0,.050),Vector3(0,0,.064),.014,.024,WOOD,8)
	f.stick(Vector3(0,0,.064),Vector3(0,0,.080),.024,.011,WOOD,8)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .5
	look.metallic = .3
	_made = f.finish(look)
	return _made
