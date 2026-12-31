extends "res://vellum.gd"

# Whoever, or whatever, a new traveller is dealing with aboard ship (0.58): a
# likeness, some words and what can be said back. Drawn like conversation.gd,
# but it knows nothing of the town, its trades or a server. voyage.gd fills it
# in, a page at a time, and is told what was picked.
#
# A page: {"id","title","under","text","rows":[...],"leave","warning"}, and
# "figure", which dresses the likeness. A row: {"key","label","art","aside",
# "vow" for what cannot be taken back, "dead" for what cannot be picked}.

signal picked(key: String)
const Traveler = preload("res://traveler.gd")
const WIDE := 440.0
const LEFT := 16.0
const ROW := WIDE-2*LEFT
var page := {}
var hover := Vector2(-1,-1)
var choices := {}
var picks := []
var glass := SubViewport.new()
var lens := Camera3D.new()
var sitter
var likeness := ""
var manner := preload("res://player.gd").new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(WIDE,320)
	position = Vector2(position.x-WIDE-20,20)
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())
	glass.size = Vector2i(208,208)
	glass.own_world_3d = true
	glass.transparent_bg = true
	glass.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(glass)
	glass.add_child(lens)
	lens.fov = 24
	var lamp := DirectionalLight3D.new()
	glass.add_child(lamp)
	lamp.rotation_degrees = Vector3(-28,-32,0)
	lamp.light_color = PAPER
	lamp.light_energy = 1.2
	hidden.connect(func(): glass.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	hide()

func open(next: Dictionary):
	page = next
	show()
	sit()
	size.y = tall()
	queue_redraw()

func sit():
	var who: String = page.get("likeness",page.id)
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if sitter and who==likeness:
		return
	likeness = who
	if sitter:
		sitter.queue_free()
	sitter = Traveler.new()
	page.figure.call(sitter)
	glass.add_child(sitter)
	sitter.rotation.y = 2.86
	var high: float = sitter.stature()
	var near := lerpf(high,1.0,.35)
	lens.position = Vector3(0,1.56*high,1.72*near)
	lens.look_at(Vector3(0,1.5*high,0))

func _process(dt):
	if visible and sitter:
		sitter.pose(Vector2.ZERO,dt,manner,false)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if choices.keys().any(func(r): return r.has_point(hover)) else Control.CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				picked.emit(choices[rect])
				break

# A number key: the choice with that number beside it.
func pick(number: int) -> bool:
	if not visible or number<1 or number>live().size():
		return false
	picked.emit(live()[number-1])
	return true

func live() -> Array:
	return page.rows.filter(func(r): return not r.get("dead",false)).map(func(r): return r.key)

# ---------------------------------------------------------------- drawing

const POINTS := 16
const HEAD := 102.0

func speech_height() -> float:
	return maxf(92,ThemeDB.fallback_font.get_multiline_string_size(page.text,HORIZONTAL_ALIGNMENT_LEFT,ROW-36,POINTS).y+18)

func row_height(r: Dictionary) -> float:
	return 48.0 if r.get("vow",false) else 36.0

func tall() -> float:
	var y := HEAD+speech_height()+12
	for r in page.rows:
		y += row_height(r)+4
	return y+(20 if page.get("warning","") else 0)+52

func _draw():
	if page.is_empty():
		return
	choices.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	var seat := Rect2(LEFT,12,82,82)
	frame(seat,Color("1b322c"),Color("8d7847"))
	draw_circle(seat.get_center()+Vector2(0,4),34,Color("e9ad4614"))
	draw_texture_rect(glass.get_texture(),seat.grow(-1),false)
	snug(page.title,Vector2(114,46),270,25,GOLD)
	snug(page.get("under",""),Vector2(114,69),300,15,MUTED)
	var box := Rect2(LEFT,HEAD,ROW,speech_height())
	frame(box,Color("0b1a18"),Color("39463a"))
	draw_rect(Rect2(LEFT+1,HEAD+6,3,box.size.y-12),GOLD)
	passage(page.text,Vector2(LEFT+20,HEAD+9+ThemeDB.fallback_font.get_ascent(POINTS)),ROW-36,POINTS,PAPER)
	var y := box.end.y+12
	var number := 0
	for r in page.rows:
		var rect := Rect2(LEFT,y,ROW,row_height(r))
		var dead: bool = r.get("dead",false)
		var vow: bool = r.get("vow",false)
		var hot := rect.has_point(hover) and not dead
		if not dead:
			number += 1
			choices[rect] = r.key
		frame(rect,DARK if dead else Color("4a3a24") if vow and hot else Color("33291c") if vow else Color("2f473a") if hot else Color("1a2e29"),
			Color("3a4236") if dead else GOLD if hot or vow else Color("4b553f"))
		var middle := rect.get_center().y
		if not dead:
			words(str(number),Vector2(LEFT+4,middle+5),22,12,Color("8f8866"),HORIZONTAL_ALIGNMENT_CENTER)
		glyph(r.get("art","speak"),Vector2(LEFT+44,middle),24 if vow else 19,Color(MUTED,.5) if dead else GOLD if vow else MUTED)
		words(r.label,Vector2(LEFT+66,middle+6),ROW-76,16,Color(MUTED,.7) if dead else PAPER)
		if r.get("aside",""):
			var from := LEFT+66+measure(r.label,16)+14
			words(r.aside,Vector2(from,middle+5),LEFT+ROW-12-from,13,GOLD if vow else MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
		y += rect.size.y+4
	if page.get("warning",""):
		words(page.warning,Vector2(LEFT,y+13),ROW,14,Color("e6a06a"),HORIZONTAL_ALIGNMENT_CENTER)
	var bye := Rect2(LEFT,size.y-48,ROW,34)
	choices[bye] = "leave"
	var over := bye.has_point(hover)
	frame(bye,Color("2b3f35") if over else DARK,GOLD if over else Color("796844"))
	words("" if Touch.here() else "E",Vector2(bye.position.x+4,bye.get_center().y+5),22,12,Color("8f8866"),HORIZONTAL_ALIGNMENT_CENTER)
	glyph("leave",Vector2(LEFT+44,bye.get_center().y),18,MUTED)
	words(page.leave,Vector2(LEFT+66,bye.get_center().y+6),ROW-80,15,PAPER)
