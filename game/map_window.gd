extends "res://satchel.gd"

# The map's window (after 0.111). It opens beside the others like any of them, until
# somebody takes it by the top and puts it somewhere, or pulls at an edge. From then
# on it is loose: it stays where it was put, as large as it was made, and as faint as
# the slider says, and nothing but M and its own cross closes it. Two clicks on the
# top put it back among the others.
#
# It is for running about with. So for somebody's legs it isn't there: the pointer
# steers over it, and a click on a loose one goes through to the world (atlas.gd).
# While it is being dragged, pulled or faded they keep to the way they were going
# (coast.gd pointer).
#
# Where it stands is kept as a part of the room there is, so what was put in a corner
# is in that corner on any screen. Kept on this computer, for every traveller.

signal loosened              # taken out of the row, or put back
const Profile = preload("res://client/profile.gd")
const LEAST := Vector2(250,230)
const FIRST := Vector2(Atlas.WIDE,HIGH)
const MARGIN := 6.0          # from the edges of the screen
const RIM := 7.0             # how near an edge is pulled at
const CORNER := 20.0
const FAINTEST := .15
const STEP := .05
const TRACK := 84.0          # the slider
var extent := FIRST
var lies := Vector2(.5,.5)   # how far across the room it has, and how far down
var strength := 1.0
var held := ""               # "top", "rim" or "slider", while the button is down
var sides := Vector2i.ZERO   # which edges are being pulled
var from_at := Vector2.ZERO  # where the pointer took hold
var from_rect := Rect2()     # and where the window was
var recalled := false
var fixed := false           # on a phone it stays in the row, and as large as it is (touch.gd)

func _init():
	super(MAP)

func _ready():
	super()
	get_viewport().size_changed.connect(func(): if loose: place())
	visibility_changed.connect(let_be)

func open(next: String):
	recall()
	super(next)
	if loose:
		place()

func let_be():
	held = ""
	atlas.dragging = false

# In the row it is glass like the others while they run, if the slider hasn't made it
# fainter than that already. Loose, only the slider counts.
func sheer() -> float:
	return minf(1,SHEER/strength)

# Something of it is in hand.
func busy() -> bool:
	return visible and (held!="" or atlas.dragging)

# ---------------------------------------------------------------- where it stands

func stand(from: float):
	if loose:
		place()
		return
	breadth = Atlas.WIDE
	super(from)
	atlas.fit(FIRST)

func place():
	var all := get_viewport_rect().size-Vector2.ONE*2*MARGIN
	var much := extent.clamp(LEAST,all)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = (Vector2.ONE*MARGIN+(all-much)*lies).round()
	size = much
	breadth = much.x
	atlas.fit(much)
	queue_redraw()

func settle_at(rect: Rect2):
	var room := get_viewport_rect().size-Vector2.ONE*2*MARGIN-rect.size
	for axis in 2:
		if room[axis]>=1:
			lies[axis] = clampf((rect.position[axis]-MARGIN)/room[axis],0,1)
	extent = rect.size
	if not loose:
		loose = true
		atlas.loose = true
		loosened.emit()
	place()

func put_back():
	held = ""
	loose = false
	atlas.loose = false
	extent = FIRST
	keep()
	loosened.emit()

func fade(to: float):
	strength = clampf(snappedf(to,STEP),FAINTEST,1)
	atlas.fade(strength)
	queue_redraw()

# ---------------------------------------------------------------- keeping it

func spell() -> String:
	return "%.4f,%.4f,%d,%d" % [lies.x,lies.y,extent.x,extent.y] if loose else ""

# Whatever makes no sense is a map that was never moved.
func read(where: String,faint):
	var parts := where.split(",")
	loose = parts.size()==4 and Array(parts).all(func(part): return part.is_valid_float())
	if loose:
		lies = Vector2(float(parts[0]),float(parts[1])).clamp(Vector2.ZERO,Vector2.ONE)
		extent = Vector2(float(parts[2]),float(parts[3])).clamp(LEAST,Vector2(8192,8192))
	atlas.loose = loose
	fade(float(faint) if faint is float or faint is int else 1.0)

func real() -> bool:
	return coast!=null and get_tree().current_scene==coast

func keep():
	if real():
		Profile.keep(coast.net,"map",{"place":spell(),"strength":strength})

func recall():
	if recalled or not real():
		return
	recalled = true
	if fixed:
		return
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	read(str(file.get_value("map","place","")),file.get_value("map","strength",1.0))

# ---------------------------------------------------------------- taking hold of it

var SLIDER: Rect2:
	get: return Rect2(breadth-46-TRACK,12,TRACK,24)

# The knob stands out over both ends.
func on_slider(p: Vector2) -> bool:
	return SLIDER.grow_individual(8,0,5,0).has_point(p)

func part_of(p: Vector2) -> float:
	return lerpf(FAINTEST,1,clampf((p.x-SLIDER.position.x)/TRACK,0,1))

# Which edges this spot pulls at. The corners are larger than the edges are broad.
func edges(p: Vector2) -> Vector2i:
	var out := Vector2i.ZERO
	if fixed:
		return out
	for axis in 2:
		var other := 1-axis
		var near: bool = p[other]<RIM or p[other]>size[other]-RIM
		var far := CORNER if near else RIM
		out[axis] = -1 if p[axis]<far else 1 if p[axis]>size[axis]-far else 0
	return out

func shape_at(p: Vector2) -> Control.CursorShape:
	if CLOSE.has_point(p) or on_slider(p):
		return Control.CURSOR_POINTING_HAND
	var at := sides if held=="rim" else edges(p)
	if at.x and at.y:
		return Control.CURSOR_FDIAGSIZE if at.x==at.y else Control.CURSOR_BDIAGSIZE
	if at:
		return Control.CURSOR_HSIZE if at.x else Control.CURSOR_VSIZE
	return Control.CURSOR_MOVE if p.y<HEAD else Control.CURSOR_ARROW

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		pull(position+event.position)
		mouse_default_cursor_shape = shape_at(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if not spare(event):
				take(event.position,event.double_click)
		elif held:
			held = ""
			keep()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and loose:
		atlas.pass_on(event,self)

func take(p: Vector2,twice:=false):
	if CLOSE.has_point(p):
		dismissed.emit()
		return
	from_at = position+p
	from_rect = Rect2(position,size)
	sides = edges(p)
	if on_slider(p):
		held = "slider"
		fade(part_of(p))
	elif sides:
		held = "rim"
	elif p.y<HEAD and not fixed:
		if twice:
			put_back()
		else:
			held = "top"

# at is on the screen, because the window moves under the pointer.
func pull(at: Vector2):
	var by := at-from_at
	match held:
		"slider": fade(part_of(at-position))
		"top":
			# A hand that shakes moves nothing.
			if loose or by.length()>4:
				settle_at(Rect2(from_rect.position+by,from_rect.size))
		"rim": settle_at(pulled_to(by))

func pulled_to(by: Vector2) -> Rect2:
	var out := from_rect
	var all := get_viewport_rect().size-Vector2.ONE*MARGIN
	for axis in 2:
		if sides[axis]>0:
			out.size[axis] = clampf(from_rect.size[axis]+by[axis],LEAST[axis],all[axis]-from_rect.position[axis])
		elif sides[axis]<0:
			out.position[axis] = clampf(from_rect.position[axis]+by[axis],MARGIN,from_rect.end[axis]-LEAST[axis])
			out.size[axis] = from_rect.end[axis]-out.position[axis]
	return out

func _get_tooltip(p: Vector2) -> String:
	if CLOSE.has_point(p):
		return "Close (M)"
	if on_slider(p):
		return "How much of the world shows through"
	if p.y<HEAD and not edges(p):
		return "Drag it where you like. Two clicks put it back." if loose else "Drag it where you like"
	return ""

# ---------------------------------------------------------------- drawing

# Only around the painting, or the world would show through two of them.
func _draw():
	if not book:
		return
	var view: Rect2 = atlas.VIEW
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(INK,INK.a*strength)
	box.border_width_left = roundi(view.position.x)
	box.border_width_right = roundi(size.x-view.end.x)
	box.border_width_top = roundi(view.position.y)
	box.border_width_bottom = roundi(size.y-view.end.y)
	box.set_corner_radius_all(6)
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	frame(Rect2(Vector2.ZERO,size),Color(INK,0),Color(GOLD,lerpf(.45,1,strength)))
	edging = 1-strength
	var name_ := "Penobay Reach"
	var room := SLIDER.position.x-28-LEFT
	if measure(name_,14)<=room:
		snug(name_,Vector2(LEFT,31),room,20,GOLD)
	edging = 0.0
	draw_line(Vector2(10,44),Vector2(breadth-10,44),Color("615638",strength),1)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_slider()
	for side in [] if fixed else [-1,1]:
		var corner := Vector2(size.x if side>0 else 0.0,size.y)
		for far in [7,12]:
			draw_line(corner+Vector2(-side*far,-3),corner+Vector2(-side*3,-far),Color(GOLD,.7),1.2,true)

func draw_slider():
	var hot: bool = held=="slider" or on_slider(hover)
	var y := SLIDER.get_center().y
	var at := Vector2(SLIDER.position.x+TRACK*inverse_lerp(FAINTEST,1,strength),y)
	var ink := Color("0b1414c0")
	draw_line(Vector2(SLIDER.position.x,y),Vector2(SLIDER.end.x,y),ink,5)
	draw_line(Vector2(SLIDER.position.x,y),Vector2(SLIDER.end.x,y),Color("6f6547"),2)
	draw_line(Vector2(SLIDER.position.x,y),at,GOLD,2)
	draw_circle(at,7.5,ink)
	draw_circle(at,6,PAPER if hot else GOLD)
	# Half a pane: glass on one side, paper on the other.
	var pane := Vector2(SLIDER.position.x-16,y)
	draw_arc(pane,6,0,TAU,24,MUTED,1.4,true)
	var half := PackedVector2Array()
	for i in 13:
		half.append(pane+Vector2.from_angle(PI*.5-PI*i/12.0)*6)
	draw_colored_polygon(half,MUTED)
