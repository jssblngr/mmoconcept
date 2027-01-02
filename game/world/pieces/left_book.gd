@tool
extends "res://world/pieces/reading_stand.gd"

# A book that somebody put down and did not come back for. It lies shut, and is read where it is:
# coast.gd finds it as it finds one on a stand. Its look is in data/books.json, like its words:
# boards, a few sewn leaves, or folded sheets with a string round them.
#
# Nobody walks into one: it has no footprint. But a server knows where each lies, because it counts
# who has read which (well_read.gd). To move one changes the tile check (bake.gd).

var _stream: Node

func _ready():
	super()
	# The floors of a house are drawn one at a time (stacked.gd), and it goes with its own.
	set_process(storey!=0 and not Engine.is_editor_hint())
	if is_processing():
		_stream = get_parent()
		while _stream and not _stream.has_method("focus_storey"):
			_stream = _stream.get_parent()
		visible = false

func _process(_dt: float):
	visible = _stream!=null and _stream.focus_storey()==storey

func automatic() -> Array:
	return []

func build():
	var model: MeshInstance3D = get_node_or_null("Model")
	if not is_inside_tree() or not model:
		return
	var entry = Marker.entry("books","books",book)
	var cover: String = entry.cover if entry is Dictionary and entry.get("cover") is String else "6b4a33"
	var bound: String = entry.bound if entry is Dictionary and entry.get("bound") is String else "boards"
	if not _made.has(bound+cover):
		_made[bound+cover] = shut(Color(cover),bound)
	model.mesh = _made[bound+cover]

# Lying on its back with its head away from us, its spine on the left, a little larger than it
# would be: it has to be seen from where the eye is.
static func shut(cover: Color,bound: String) -> ArrayMesh:
	var f := Forge.new(29)
	match bound:
		"sewn": sewn(f,cover)
		"loose": folded(f,cover)
		_: boarded(f,cover)
	return f.finish()

static func boarded(f,cover: Color):
	for y in [.008,.084]:
		f.box(Vector3(0,y,0),Vector3(.38,.016,.50),cover)
	f.box(Vector3(.006,.046,0),Vector3(.345,.062,.466),SHEET)
	for i in 4:
		f.box(Vector3(.006,.024+i*.015,0),Vector3(.349,.003,.469),SHEET.darkened(.22))
	# The back of it, with two raised bands.
	f.stick(Vector3(-.188,.046,-.25),Vector3(-.188,.046,.25),.046,.046,cover.darkened(.22),8)
	for z in [-.14,.13]:
		f.stick(Vector3(-.188,.046,z-.012),Vector3(-.188,.046,z+.012),.053,.053,cover.darkened(.4),8)
	# Worn corners, a pressed line round the front, and something round in the middle of it.
	for x in [-.15,.16]:
		f.box(Vector3(x,.0928,0),Vector3(.006,.002,.43),cover.lightened(.34))
	for z in [-.215,.215]:
		f.box(Vector3(.005,.0928,z),Vector3(.31,.002,.006),cover.lightened(.34))
	f.disc(Vector3(.005,.0934,-.03),Vector3.UP,.052,Color("c6a254"),12)
	f.disc(Vector3(.005,.0938,-.03),Vector3.UP,.034,cover.darkened(.12),12)
	f.box(Vector3(.04,.046,.262),Vector3(.020,.004,.07),Color("a2392f"))

static func sewn(f,cover: Color):
	var paper := cover.lerp(SHEET,.34)
	f.box(Vector3(.006,.013,.004),Vector3(.335,.016,.435),SHEET)
	# The cover has begun to curl at one corner.
	f.plate(Vector3(-.172,.024,-.225),Vector3(.172,.024,-.225),Vector3(.172,.027,.12),Vector3(-.172,.025,.225),Vector3.UP,paper)
	f.plate(Vector3(.172,.027,.12),Vector3(.06,.025,.225),Vector3(-.172,.025,.225),Vector3(-.172,.025,.225),Vector3.UP,paper)
	f.plate(Vector3(.172,.027,.12),Vector3(.158,.060,.212),Vector3(.06,.025,.225),Vector3(.06,.025,.225),Vector3.UP,paper.lightened(.16))
	f.plate(Vector3(-.172,0,-.225),Vector3(-.172,.025,-.225),Vector3(-.172,.025,.225),Vector3(-.172,0,.225),Vector3.LEFT,paper.darkened(.2))
	f.box(Vector3(0,.003,0),Vector3(.344,.006,.45),paper.darkened(.12))
	for z in [-.14,0.0,.14]:
		f.box(Vector3(-.155,.028,z),Vector3(.010,.005,.062),Color("f3ead2"))
	# A title somebody lettered on it.
	f.box(Vector3(.01,.0275,-.10),Vector3(.18,.002,.085),SHEET)
	for i in 2:
		f.box(Vector3(.01,.029,-.115+i*.028),Vector3([.13,.09][i],.0015,.008),PRINT.darkened(.35))

static func folded(f,cover: Color):
	var sheet := SHEET.lerp(Color("e4dccb"),.5)
	for i in 3:
		f.box(Vector3([-.012,.014,0.0][i],.010+i*.017,[.01,-.012,0.0][i]),Vector3(.30,.012,.40),sheet.darkened(.05*(2-i)),Basis(Vector3.UP,[.09,-.07,.0][i]))
	# The last fold stands up a little, and some of what is written shows.
	f.plate(Vector3(-.15,.052,.0),Vector3(.15,.052,.0),Vector3(.15,.066,.197),Vector3(-.15,.066,.197),Vector3.UP,sheet.lightened(.10))
	f.plate(Vector3(-.15,.066,.197),Vector3(.15,.066,.197),Vector3(.15,.048,.2),Vector3(-.15,.048,.2),Vector3.BACK,sheet.darkened(.2))
	for i in 4:
		f.box(Vector3(-.02+(i%2)*.012,.0535,-.155+i*.034),Vector3(.20-(i%3)*.03,.002,.008),PRINT.darkened(.25))
	# The string, in the colour its boards would have been.
	f.box(Vector3(0,.064,.03),Vector3(.325,.008,.014),cover.lightened(.10))
	f.box(Vector3(.02,.064,0),Vector3(.014,.008,.43),cover.lightened(.10))
	for side in [-1.0,1.0]:
		f.box(Vector3(.02+side*.045,.072,.045),Vector3(.085,.009,.016),cover.lightened(.18),Basis(Vector3.UP,side*.7))
