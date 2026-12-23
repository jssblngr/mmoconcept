@tool
extends "res://world/prop.gd"

## A signpost whose arms say where the roads go (0.55). Each arm is one line:
## a place id from data/names.json, the way the road leaves in degrees
## clockwise from north, and the minutes to run there, for example
## "ryebarrow 29 2". Write shut instead of the minutes when nobody can get
## there yet. tools/penobay/signs.py writes them from the roads.
## Travellers close by read it on a card (waymark.gd).

@export var arms: Array[String] = []:
	set(value):
		arms = value
		if is_inside_tree():
			fit()
## A line of its own under the arms. Optional.
@export var note := ""

const Forge = preload("res://world/pieces/forge.gd")
const Content = preload("res://content.gd")
const GROUP := "signposts"
const TOP := 2.28
const STEP := .30
const WOOD := Color("7a5236")
const BOARD := Color("c9a877")
const PAINT := Color("2b1a0e")
const LETTERS := .0042         # metres to a pixel of lettering

func automatic() -> Array:
	return [Vector3(0,0,.13)]

func _ready():
	fit()
	super()
	if not Engine.is_editor_hint():
		add_to_group(GROUP)

# [{place, words, turn, minutes, shut}], from the lines above.
static func read(lines: Array) -> Array:
	var places: Dictionary = Content.names().places
	var out := []
	for line in lines:
		var parts: PackedStringArray = line.split(" ",false)
		if parts.size()==3 and parts[1].is_valid_float():
			out.append({"place":parts[0],"words":plain(places.get(parts[0],parts[0])),"turn":float(parts[1]),
				"minutes":int(parts[2]) if parts[2].is_valid_int() else 0,"shut":parts[2]=="shut"})
	return out

# On a board it is "East Road", not "the East Road".
static func plain(words: String) -> String:
	return words.trim_prefix("the ").trim_prefix("The ")

# Which way an arm points, as a traveller's heading (east, north).
static func heading(turn: float) -> Vector2:
	return Vector2.from_angle(PI*.5-deg_to_rad(turn))

func fit():
	var frame: MeshInstance3D = get_node_or_null("Frame")
	if not frame:
		return
	for old in get_children().filter(func(c): return String(c.name).begins_with("_Words")):
		remove_child(old)
		old.free()
	var forge = Forge.new(hash("|".join(arms))&0xFFFF)
	forge.stick(Vector3(0,-.3,0),Vector3(.02,1.2,.01),.088,.074,WOOD)
	forge.stick(Vector3(.02,1.2,.01),Vector3(0,TOP+.16,0),.074,.062,WOOD.lightened(.05))
	forge.stick(Vector3(0,TOP+.14,0),Vector3(0,TOP+.28,0),.085,.012,WOOD.darkened(.2),6)
	for i in 4:
		var way := i*TAU/4+.4
		var at := Vector3(cos(way)*.15,0,sin(way)*.15)
		forge.stick(at+Vector3(0,-.08,0),at+Vector3(.01,.07+.03*(i%2),0),.10,.055,Color("8f8a80"),5)
	var list := read(arms)
	for i in list.size():
		var arm: Dictionary = list[i]
		var long := clampf(ThemeDB.fallback_font.get_string_size(arm.words,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x*LETTERS+.34,.75,1.5)
		# x along the arm, y up. World north is -z, so a heading of zero
		# degrees points an arm that way.
		var turn := Basis(Vector3.UP,PI*.5-deg_to_rad(arm.turn))
		var y := TOP-STEP*i
		forge.place = Transform3D(turn,Vector3(0,y,0))
		board(forge,long,BOARD.darkened(.35) if arm.shut else BOARD)
		forge.place = Transform3D.IDENTITY
		for face in [0,1]:
			var words := Label3D.new()
			words.name = "_Words%d_%d" % [i,face]
			words.text = arm.words
			words.font_size = 32
			words.outline_size = 0
			words.pixel_size = LETTERS
			words.modulate = PAINT
			words.shaded = true
			words.double_sided = false
			words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
			words.visibility_range_end = 45.0
			words.transform = Transform3D(turn*Basis(Vector3.UP,PI*face),Vector3(0,y,0)+turn*Vector3(long*.5-.02,.004,.034 if face==0 else -.034))
			add_child(words)
	frame.mesh = forge.finish()

# A board with a cut point, nailed through the post.
func board(forge,long: float,tone: Color):
	var h := .115
	var z := .028
	var shape := [Vector2(-.16,-h),Vector2(long-.12,-h),Vector2(long,0),Vector2(long-.12,h),Vector2(-.16,h)]
	var front := shape.map(func(p): return Vector3(p.x,p.y,z))
	var back := shape.map(func(p): return Vector3(p.x,p.y,-z))
	forge.quad(front[0],front[1],front[3],front[4],tone)
	forge.triangle(front[1],front[2],front[3],tone.darkened(.05))
	forge.quad(back[4],back[3],back[1],back[0],tone)
	forge.triangle(back[3],back[2],back[1],tone.darkened(.05))
	for i in 5:
		var j := (i+1)%5
		forge.quad(front[i],back[i],back[j],front[j],tone.darkened(.35))
	for x in [-.035,.035]:
		forge.stick(Vector3(x,0,z-.004),Vector3(x,0,z+.012),.013,.010,Color("3a3836"),5)
