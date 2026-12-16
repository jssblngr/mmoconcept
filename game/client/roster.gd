extends CanvasLayer

# Optional list of travelers in the world. Names only: no place, health,
# training or profession, so finding someone still takes words and maps.
# → you share with them · ← they share with you.

const GOLD := Color("c89f60")
const PAPER := Color("fff0ce")
const MUTED := Color("c9c0a4")
const BRIGHT := Color("edca82")

var net
var panel := PanelContainer.new()
var list := VBoxContainer.new()
var title := Label.new()
var actions := HBoxContainer.new()
var hint := Label.new()
var share_button := Button.new()
var sense_button := Button.new()
var opener := Button.new()

func build(owner_net):
	net = owner_net
	layer = 2
	add_child(panel)
	panel.custom_minimum_size.x = 250
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_MINSIZE,20)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("10241fe6")
	box.border_color = GOLD
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel",box)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",4)
	panel.add_child(stack)
	title.add_theme_color_override("font_color",BRIGHT)
	title.add_theme_font_size_override("font_size",15)
	stack.add_child(title)
	stack.add_child(list)
	stack.add_child(actions)
	actions.add_theme_constant_override("separation",8)
	for b in [share_button,sense_button]:
		actions.add_child(b)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size",13)
		b.add_theme_color_override("font_color",PAPER)
		var s := StyleBoxFlat.new()
		s.bg_color = Color("2e4a37")
		s.border_color = GOLD
		s.set_border_width_all(1)
		s.set_corner_radius_all(5)
		s.content_margin_left = 10
		s.content_margin_right = 10
		s.content_margin_top = 3
		s.content_margin_bottom = 3
		for state in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(state,s)
	share_button.pressed.connect(func(): net.toggle_share(net.selected,not net.selected in net.shares.out))
	sense_button.text = "Sense"
	sense_button.tooltip_text = "After sharing a while, sense the broad region they are in"
	sense_button.pressed.connect(func(): net.sense(net.selected))
	stack.add_child(hint)
	hint.text = "⌘/Ctrl-click a traveler to select\nS share · U unshare · O close"
	hint.add_theme_color_override("font_color",MUTED)
	hint.add_theme_font_size_override("font_size",12)
	panel.hide()
	add_child(opener)
	opener.text = "O  ·  Travelers"
	opener.focus_mode = Control.FOCUS_NONE
	opener.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	opener.add_theme_color_override("font_color",PAPER)
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color("152724ef")
	edge.border_color = GOLD
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(6)
	edge.set_content_margin_all(7)
	for state in ["normal","hover","pressed"]:
		opener.add_theme_stylebox_override(state,edge)
	opener.pressed.connect(toggle)
	opener.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_MINSIZE,20)
	opener.hide()

func _process(_dt):
	opener.visible = net.online and not panel.visible and not net.coast.surveying

func toggle():
	panel.visible = not panel.visible
	if panel.visible:
		net.send_json(["roster"])
	refresh()

func close():
	panel.hide()

func refresh():
	if not panel.visible:
		return
	var names: Array = net.shares.names
	title.text = "Travelers in the world · %d" % names.size()
	for child in list.get_children():
		child.queue_free()
	for who in names:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var marks := ""
		if who in net.shares.out: marks += "  →"
		if who in net.shares.get("in",[]): marks += "  ←"
		b.text = ("▸ " if who==net.selected else "   ")+who+("  (you)" if who==net.who else "")+marks
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_color",BRIGHT if who==net.selected else PAPER)
		b.add_theme_color_override("font_hover_color",BRIGHT)
		if who!=net.who:
			b.pressed.connect(func(): net.select("" if net.selected==who else who))
		list.add_child(b)
	var chosen: String = net.selected
	actions.visible = chosen!=""
	share_button.text = ("Unshare " if chosen in net.shares.out else "Share with ")+chosen
	sense_button.visible = chosen in net.shares.out
