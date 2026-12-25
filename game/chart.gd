extends "res://vellum.gd"

# The chart in the ledger: Earth, Sun and a moon, where somebody leans between
# them, and the classes they have been told about (lean.gd). It only shows. The
# moon has no name here, and nothing says what the fog is or how to get through it.

const Lean = preload("res://lean.gd")
const GREEN := Color("6fb355")
const SUN := Color("e2ac47")
const PALE := Color("d7deea")
const SIDE := 264.0
const HIGH := SIDE*.8660254
const MOON := Vector2(168,46)                       # the three corners
const EARTH := Vector2(168-SIDE*.5,46+HIGH)
const SUNNY := Vector2(168+SIDE*.5,46+HIGH)
const ACROSS := Vector2(336,316)
const BADGE := 13.0
var book
var chosen := ""             # the class the pointer is on
var ground := ColorRect.new()

func _ready():
	size = ACROSS
	mouse_filter = MOUSE_FILTER_IGNORE
	ground.size = ACROSS
	ground.show_behind_parent = true
	ground.mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://art/leaning.gdshader")
	for pair in [["across",ACROSS],["moon",MOON],["earth",EARTH],["sun",SUNNY],["green",Color("4f9440")],["gold",Color("cf9732")],["night",Color("26364f")],["mist",Color("a9b8c4")]]:
		paint.set_shader_parameter(pair[0],pair[1])
	ground.material = paint
	add_child(ground)

static func at(share: Vector3) -> Vector2:
	return EARTH*share.x+SUNNY*share.y+MOON*share.z

static func tint(share: Vector3) -> Color:
	return GREEN*share.x+SUN*share.y+PALE*share.z

# The class under a point of the chart, or "".
func find(point: Vector2) -> String:
	for id in Lean.known(book):
		if at(Lean.DATA.classes[id].spot).distance_to(point)<=BADGE+2:
			return id
	return ""

func _draw():
	if not book:
		return
	ground.material.set_shader_parameter("clear",Lean.clear(book))
	var edge := Color("a08a55")
	draw_line(EARTH,SUNNY,edge,1.2,true)
	# The other two sides go into the fog.
	for corner in [EARTH,SUNNY]:
		draw_polyline_colors(PackedVector2Array([corner,corner.lerp(MOON,.34),corner.lerp(MOON,.6)]),PackedColorArray([edge,edge,Color(edge,0)]),1.2,true)
	var middle := at(Lean.MIDDLE)
	for corner in [EARTH,SUNNY]:
		draw_line(middle,corner,Color(0,0,0,.13),1,true)
	corners()
	var here := at(Lean.spot(book.lessons))
	# The way they have come from the middle, where everybody begins.
	var gone := middle.distance_to(here)
	for i in int(gone/7):
		draw_circle(middle.move_toward(here,i*7),1.3,Color(PAPER,.75),true,-1,true)
	draw_circle(here,3.4,Color(0,0,0,.6),true,-1,true)
	draw_circle(here,2.6,PAPER,true,-1,true)
	for id in Lean.known(book):
		badge(id,at(Lean.DATA.classes[id].spot),BADGE,id==chosen)
	draw_arc(here,BADGE+4,0,TAU,40,Color(0,0,0,.55),5,true)
	draw_arc(here,BADGE+4,0,TAU,40,PAPER,2.4,true)
	var over := here-Vector2(0,BADGE+9)
	for off in [Vector2(-1,0),Vector2(1,0),Vector2(0,1),Vector2(0,-1)]:
		words("You",over+off-Vector2(30,0),60,13,Color(0,0,0,.7),HORIZONTAL_ALIGNMENT_CENTER)
	words("You",over-Vector2(30,0),60,13,PAPER,HORIZONTAL_ALIGNMENT_CENTER)

# Told apart by what is drawn as well as by their colour.
func corners():
	var hill := EARTH+Vector2(-15,9)
	draw_circle(hill,15,DARK,true,-1,true)
	draw_arc(hill,15,0,TAU,40,GREEN,1.6,true)
	draw_colored_polygon(PackedVector2Array([hill+Vector2(-11,7),hill+Vector2(-3,-8),hill+Vector2(2,0),hill+Vector2(5,-4),hill+Vector2(11,7)]),GREEN)
	words("Earth",hill+Vector2(-30,33),60,15,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
	var sun := SUNNY+Vector2(15,9)
	draw_circle(sun,15,DARK,true,-1,true)
	draw_arc(sun,15,0,TAU,40,SUN,1.6,true)
	draw_circle(sun,4.6,SUN,true,-1,true)
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8)
		draw_line(sun+ray*7,sun+ray*(11 if i%2==0 else 9.6),SUN,1.8,true)
	words("Sun",sun+Vector2(-30,33),60,15,SUN,HORIZONTAL_ALIGNMENT_CENTER)
	# Clear, whatever lies below it. It has no name.
	for i in 6:
		draw_circle(MOON-Vector2(0,10),36-i*3.4,Color(PALE,.035),true,-1,true)
	moon(MOON-Vector2(0,10),17)

func moon(center: Vector2,radius: float):
	draw_circle(center,radius,Color("e9ecf0"),true,-1,true)
	draw_circle(center+Vector2(radius*.10,radius*.08),radius*.88,Color("dfe4ea"),true,-1,true)
	for sea in [[-.32,-.22,.30],[.22,-.42,.20],[.34,.14,.26],[-.18,.40,.22],[-.58,.18,.12],[.06,.02,.12]]:
		draw_circle(center+Vector2(sea[0],sea[1])*radius,radius*sea[2],Color("b9c2ce"),true,-1,true)
	draw_arc(center,radius,0,TAU,48,Color("f7f8fa"),1.2,true)

# A class, in the colours of where it stands.
func badge(id: String,center: Vector2,radius: float,lit:=false):
	emboss(self,Lean.DATA.classes[id],center,radius,lit)

static func emboss(on,about: Dictionary,center: Vector2,radius: float,lit:=false):
	var color := tint(about.spot)
	on.draw_circle(center,radius+2,Color(0,0,0,.6),true,-1,true)
	on.draw_circle(center,radius,color.darkened(.66),true,-1,true)
	on.draw_arc(center,radius-.6,0,TAU,40,PAPER if lit else color,1.8,true)
	on.glyph(about.picture,center,radius*1.3,color.lerp(Color.WHITE,.62))

# The small one beside a lesson: where it stands, filled, and where you do, a ring.
static func small(on,center: Vector2,wide: float,lesson: Vector3,yours: Vector3):
	var high := wide*.8660254
	var top := center-Vector2(0,high*.5)
	var left := center+Vector2(-wide,high)*.5
	var right := center+Vector2(wide,high)*.5
	on.draw_polygon(PackedVector2Array([top,right,left]),PackedColorArray([Color("3a4c66"),Color("a87b2b"),Color("437c37")]))
	on.draw_polyline(PackedVector2Array([left,top,right,left]),Color("a08a55"),1,true)
	on.draw_circle(top,3.0,Color(0,0,0,.6),true,-1,true)
	on.draw_circle(top,2.4,Color("eef1f5"),true,-1,true)
	var spot := func(share: Vector3) -> Vector2: return left*share.x+right*share.y+top*share.z
	var there: Vector2 = spot.call(lesson)
	on.draw_circle(there,4.2,Color(0,0,0,.75),true,-1,true)
	on.draw_circle(there,3.2,tint(lesson).lerp(Color.WHITE,.35),true,-1,true)
	var here: Vector2 = spot.call(yours)
	on.draw_arc(here,4.6,0,TAU,24,Color(0,0,0,.7),3,true)
	on.draw_arc(here,4.6,0,TAU,24,PAPER,1.5,true)
