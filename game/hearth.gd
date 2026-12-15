extends CanvasLayer

var net
var gate := PanelContainer.new()
var field := LineEdit.new()
var status := Label.new()
var join := Button.new()
var box := VBoxContainer.new()
var history := Label.new()
var input := LineEdit.new()
var toggle := Button.new()
var lines := []
var expanded := false
var linger := 0.0

func skin(control,style: String):
	var border := StyleBoxFlat.new()
	border.bg_color = Color("10241fea")
	border.border_color = Color("c89f60")
	border.set_border_width_all(1)
	border.set_corner_radius_all(6)
	border.content_margin_left = 14
	border.content_margin_right = 14
	border.content_margin_top = 7
	border.content_margin_bottom = 7
	control.add_theme_stylebox_override(style,border)
	control.add_theme_color_override("font_color",Color("fff0ce"))

func build(owner_net,who):
	net = owner_net
	add_child(gate)
	gate.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	gate.grow_vertical = Control.GROW_DIRECTION_BOTH
	skin(gate,"panel")
	var stack := VBoxContainer.new()
	gate.add_child(stack)
	stack.custom_minimum_size.x = 430
	stack.add_theme_constant_override("separation",12)
	var title := Label.new()
	title.text = "K E T T L E W I C K"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color("edca82"))
	title.add_theme_font_size_override("font_size",25)
	for item in [title,status,field,join]:
		stack.add_child(item)
	field.text = who
	field.max_length = 16
	field.placeholder_text = "Traveler’s name"
	skin(field,"normal")
	join.text = "Enter the common"
	skin(join,"normal")
	join.pressed.connect(func(): net.connect_user(field.text))
	field.text_submitted.connect(func(value): net.connect_user(value))
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.position = Vector2(20,-20)+Vector2(0,get_viewport().get_visible_rect().size.y)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.custom_minimum_size.x = 390
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item in [history,toggle,input]:
		box.add_child(item)
	history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin(history,"normal")
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.pressed.connect(func(): expanded = not expanded; redraw())
	skin(toggle,"normal")
	input.max_length = 160
	input.placeholder_text = "Speak nearby   ·   Esc to cancel"
	skin(input,"normal")
	show_login("Choose a new name or return with your old one.")

func show_login(message):
	gate.show()
	box.hide()
	status.text = message
	input.clear()
	field.editable = true
	join.disabled = false
	field.grab_focus()
	field.select_all()

func waiting():
	field.editable = false
	join.disabled = true
	status.text = "Waiting at the gate…"

func arrive(who):
	gate.hide()
	box.show()
	input.hide()
	lines.clear()
	expanded = false
	linger = 0
	toggle.text = who+"    ·    Enter to speak    ·    Conversation  ▴"
	redraw()

func hear(who,line):
	lines.append(who+"    "+line)
	if lines.size()>20:
		lines.pop_front()
	linger = 9
	redraw()

func redraw():
	history.text = "\n".join(lines.slice(-8 if expanded else -3))
	history.max_lines_visible = 14 if expanded else 6
	history.lines_skipped = maxi(0,history.get_line_count()-history.max_lines_visible)
	history.visible = not lines.is_empty() and (expanded or linger>0 or input.visible)
	toggle.visible = not input.visible
	toggle.text = toggle.text.left(-1)+("▾" if expanded else "▴")
	box.reset_size()

func _process(dt):
	if linger>0:
		linger -= dt
		if linger<=0:
			redraw()

func _input(event):
	if not net.online or not event is InputEventKey or not event.pressed or event.echo:
		return
	var enter: bool = event.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if input.visible and (enter or event.keycode==KEY_ESCAPE):
		if enter and input.text.strip_edges():
			net.send("say","",input.text)
		input.clear()
		input.hide()
		redraw()
		get_viewport().set_input_as_handled()
	elif enter:
		net.coast.stop()
		input.show()
		input.grab_focus()
		redraw()
		get_viewport().set_input_as_handled()
