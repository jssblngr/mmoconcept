extends Label

var remaining := 0.0
var tail := Polygon2D.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	max_lines_visible = 3
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_theme_font_size_override("font_size",18)
	add_child(tail)
	tail.color = Color("c89f60")
	tail.polygon = PackedVector2Array([Vector2(-7,0),Vector2(0,9),Vector2(7,0)])

func speak(line: String):
	text = line
	remaining = clampf(2.5+line.length()*.055,3,8)
	var font := get_theme_font("font")
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,get_theme_font_size("font_size")).x
	custom_minimum_size.x = clampf(ceilf(width)+32,58,254)
	size.x = custom_minimum_size.x
	reset_size()
	hide()

func follow(actor,camera,occupied: Array):
	if not actor or not actor.visible:
		hide()
		return
	var head: Vector3 = actor.get_global_transform_interpolated().origin+Vector3.UP*(.65 if actor.fallen else 2.05)
	# In the measure of whatever it hangs in, which is larger on a phone (touch.gd arrange).
	var over := get_parent()
	var into: Transform2D = (over.get_global_transform_with_canvas() if over is CanvasItem else over.transform).affine_inverse()
	var screen: Rect2 = (into*get_viewport_rect()).grow(-8)
	var anchor: Vector2 = into*camera.unproject_position(head)
	if camera.is_position_behind(head) or not screen.has_point(anchor):
		hide()
		return
	reset_size()
	position = Vector2(clampf(anchor.x-size.x*.5,screen.position.x,screen.end.x-size.x),anchor.y-size.y-12)
	# Lift overlapping replies above earlier lines, keeping the tip over the speaker.
	for i in occupied.size():
		var prior := position.y
		for rect in occupied:
			if get_rect().intersects(rect):
				position.y = rect.position.y-size.y-12
		if position.y==prior:
			break
	if position.y<screen.position.y:
		hide()
		return
	occupied.append(get_rect())
	tail.position = Vector2(clampf(anchor.x-position.x,12,size.x-12),size.y)
	modulate.a = minf(1,remaining*3)
	show()
