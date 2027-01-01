extends CanvasLayer

var net
var banner := Label.new()
var box := VBoxContainer.new()
var history := Label.new()
var input := LineEdit.new()
var toggle := Button.new()
var lines := []
var expanded := false
var linger := 0.0
var bubbles := {}
const NEARBY := "Speak nearby   ·   /share Name   ·   Esc to cancel"
var calling := false      # what is being written is for everybody (shared.gd call_out)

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

func build(owner_net):
	net = owner_net
	add_child(box)
	# Keep the last child a fixed distance from the bottom through layout changes.
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 20
	box.offset_right = 410
	box.offset_bottom = -20
	box.alignment = BoxContainer.ALIGNMENT_END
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
	input.placeholder_text = NEARBY
	skin(input,"normal")
	add_child(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 18
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skin(banner,"normal")
	banner.hide()
	box.hide()

# Connection state shown over the world without hiding it.
func status(text: String):
	banner.text = text
	banner.visible = text!=""

func leave():
	for bubble in bubbles.values():
		bubble.queue_free()
	bubbles.clear()
	box.hide()
	input.clear()
	input.hide()

func arrive(who):
	box.show()
	input.hide()
	expanded = false
	linger = 0
	toggle.text = who+"    ·    Enter to speak    ·    Conversation  ▴"
	redraw()

# Sharing, falls and host messages. Kept in the conversation so a distress
# pattern or a fall can be reread after the event log fades.
func note(line):
	lines.append("✦  "+line.trim_prefix("✦ "))
	if lines.size()>20:
		lines.pop_front()
	linger = 9
	redraw()

func hear(who,line):
	var stone: bool = who==net.coast.Upper.STONE
	if stone:
		net.coast.upper_view.speak(line)
	elif not bubbles.has(who):
		var bubble = preload("res://speech.gd").new()
		add_child(bubble)
		skin(bubble,"normal")
		bubbles[who] = bubble
	if not stone:
		bubbles[who].speak(line)
	lines.append(who+"    "+line)
	if lines.size()>20:
		lines.pop_front()
	linger = 9
	redraw()

func redraw():
	# Wrapping must use the final width even when the history was hidden.
	history.size.x = box.size.x
	history.text = "\n".join(lines.slice(-8 if expanded else -3))
	history.max_lines_visible = 14 if expanded else 6
	history.lines_skipped = maxi(0,history.get_line_count()-history.max_lines_visible)
	history.update_minimum_size()
	box.queue_sort()
	history.visible = not lines.is_empty() and (expanded or linger>0 or input.visible)
	toggle.visible = not input.visible
	toggle.text = toggle.text.left(-1)+("▾" if expanded else "▴")

func _process(dt):
	if not bubbles.is_empty():
		var occupied := []
		for who in bubbles.keys():
			var bubble = bubbles[who]
			bubble.remaining -= dt
			if bubble.remaining<=0:
				bubbles.erase(who)
				bubble.queue_free()
				continue
			var actor = net.coast.hero if who==net.who else net.others.get(who)
			bubble.follow(actor,net.coast.camera,occupied)
			if actor and actor!=net.coast.hero and bubble.visible:
				actor.tag.hide()
	if linger>0:
		linger -= dt
		if linger<=0:
			redraw()

func _input(event):
	if not net.online or not event is InputEventKey or not event.pressed or event.echo or net.coast.talk.typing() or net.coast.panel.typing():
		return
	var enter: bool = event.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if input.visible and (enter or event.keycode==KEY_ESCAPE):
		var line := input.text.strip_edges()
		if enter and line and calling:
			net.master("say",line)
		elif enter and line and not net.slash(line):
			net.send("say","",line)
		input.clear()
		input.hide()
		redraw()
		get_viewport().set_input_as_handled()
	elif enter:
		open()
		get_viewport().set_input_as_handled()

func open(to_all:=false):
	calling = to_all
	input.placeholder_text = "To everybody in the world   ·   Esc to cancel" if to_all else NEARBY
	net.coast.survey(false)
	input.show()
	input.grab_focus()
	redraw()
