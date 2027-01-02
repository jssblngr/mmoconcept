@tool
extends "res://world/prop.gd"

# A lectern with a book lying open on it (0.125). Whoever comes up to it can read what is
# in it: coast.gd looks for the nearest, open_book.gd shows the pages and data/books.json
# holds them. Drop another anywhere and choose its book in the Inspector. A book that only
# lies about is left_book.gd.

const Forge = preload("res://world/pieces/forge.gd")
const Marker = preload("res://world/marker.gd")
const REACH := preload("res://well_read.gd").REACH
const TOP := 1.0             # how high the book lies
const TILT := .44            # radians, down toward whoever reads
const OAK := Color("7a5230")
const DARK := Color("4f3320")
const SHEET := Color("efe2c2")
const PRINT := Color("a08d70")
static var _made := {}

## Which book lies on it, by its id in data/books.json.
@export var book := "manual":
	set(value):
		book = value
		build()

## For one that is upstairs: which floor it is on (0 is the ground floor).
@export var storey := 0

func _validate_property(property: Dictionary):
	if property.name=="book":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = Marker.ids("books","books")

func _ready():
	build()
	add_to_group("reading")
	super()

func automatic() -> Array:
	return [Vector3(0,0,.27)]

func build():
	var model: MeshInstance3D = get_node_or_null("Model")
	if not is_inside_tree() or not model:
		return
	var entry = Marker.entry("books","books",book)
	var cover: String = entry.cover if entry is Dictionary and entry.get("cover") is String else "6b4a33"
	if not _made.has(cover):
		_made[cover] = lectern(Color(cover))
	model.mesh = _made[cover]

# Where somebody has to stand near, as the map counts: metres east and north.
func spot() -> Vector2:
	return Vector2(global_position.x,-global_position.z)

static func lectern(cover: Color) -> ArrayMesh:
	var f := Forge.new(23)
	# Two crossed feet, a turned post and the sloping desk.
	f.box(Vector3(0,.045,0),Vector3(.62,.09,.11),DARK)
	f.box(Vector3(0,.045,.02),Vector3(.11,.088,.56),DARK)
	f.stick(Vector3(0,.08,0),Vector3(0,.20,0),.095,.06,OAK,8)
	f.stick(Vector3(0,.20,0),Vector3(0,.52,0),.045,.055,OAK,8)
	f.stick(Vector3(0,.52,0),Vector3(0,.58,0),.08,.08,DARK,8)
	f.stick(Vector3(0,.58,0),Vector3(0,TOP-.06,-.02),.052,.045,OAK,8)
	f.place = Transform3D(Basis(Vector3.RIGHT,TILT),Vector3(0,TOP,0))
	f.box(Vector3(0,-.03,0),Vector3(.78,.045,.56),OAK)
	f.box(Vector3(0,.005,.265),Vector3(.78,.07,.035),DARK)
	for side in [-1.0,1.0]:
		f.box(Vector3(side*.385,-.03,0),Vector3(.03,.07,.58),DARK)
	# The boards of the book, then its leaves, higher toward the spine.
	f.box(Vector3(0,.004,-.01),Vector3(.68,.016,.47),cover)
	f.box(Vector3(0,.014,-.01),Vector3(.05,.02,.47),cover.darkened(.3))
	for side in [-1.0,1.0]:
		var ridge := [Vector2(0,.030),Vector2(.05,.058),Vector2(.14,.056),Vector2(.32,.026)]
		for i in 3:
			var a: Vector2 = ridge[i]
			var b: Vector2 = ridge[i+1]
			f.plate(Vector3(side*a.x,a.y,-.23),Vector3(side*b.x,b.y,-.23),Vector3(side*b.x,b.y,.21),Vector3(side*a.x,a.y,.21),Vector3.UP,SHEET.darkened([.16,.02,.05][i]))
			for end in [-.23,.21]:
				f.plate(Vector3(side*a.x,a.y,end),Vector3(side*b.x,b.y,end),Vector3(side*b.x,.012,end),Vector3(side*a.x,.012,end),Vector3(0,0,signf(end)),SHEET.darkened(.14))
		f.plate(Vector3(side*.32,.026,-.23),Vector3(side*.32,.026,.21),Vector3(side*.32,.012,.21),Vector3(side*.32,.012,-.23),Vector3(side,0,0),SHEET.darkened(.2))
		# Something is written there. From here it is only lines.
		for i in 8:
			var z := -.17+i*.046
			var far := .285 if (i*5+int(side))%4 else .21
			if side<0 and i<3:
				continue
			line(f,side,.085,far,z)
		if side<0:
			f.plate(Vector3(-.085,.0615,-.185),Vector3(-.27,.039,-.185),Vector3(-.27,.039,-.06),Vector3(-.085,.0615,-.06),Vector3.UP,cover.lightened(.25))
	f.box(Vector3(.02,.055,.235),Vector3(.022,.006,.11),Color("a2392f"))
	return f.finish()

# The leaf slopes away from the spine, and the line lies on it.
static func line(f,side: float,from: float,to: float,z: float):
	var high := func(x: float) -> float: return lerpf(.057,.027,clampf((x-.14)/.18,0,1))+.003
	var mid := clampf(.14,from,to)
	for part in [[from,mid],[mid,to]]:
		f.plate(Vector3(side*part[0],high.call(part[0]),z),Vector3(side*part[1],high.call(part[1]),z),Vector3(side*part[1],high.call(part[1]),z+.012),Vector3(side*part[0],high.call(part[0]),z+.012),Vector3.UP,PRINT)
