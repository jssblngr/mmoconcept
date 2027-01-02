extends CanvasLayer

# How to play, asked as the game is opened on an iPhone or iPad. Elsewhere that is said
# as it is started (coast.gd), which nobody can do there. Playing alone is here for
# trying things out, as F5 is on a Mac (docs/ios.md).

signal chosen
const Touch = preload("res://touch.gd")
const Splash = preload("res://splash.gd")
const WAYS := [["Play alone","Your own world, on this device",true],["Join a world","With others, on somebody’s server",false]]

func _ready():
	layer = 130
	var him := Splash.portrait()
	add_child(him)
	Splash.aside(1.0,him)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.anchor_left = .42      # so that its own is where the gate has it (gate.gd STANDS)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	middle.add_child(stack)
	stack.add_child(line("T H R I C E   O W E D",30,Color("edca82")))
	stack.add_child(line(Splash.number(),16,Color("c9c0a4")))
	for way in WAYS:
		var button := Button.new()
		button.text = way[0]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(420,84)
		button.add_theme_font_size_override("font_size",26)
		button.add_theme_color_override("font_color",Color("fff0ce"))
		for state in ["normal","hover","pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("2e4a37") if state=="pressed" else Color("10241f")
			box.border_color = Color("c89f60")
			box.set_border_width_all(1)
			box.set_corner_radius_all(8)
			button.add_theme_stylebox_override(state,box)
		button.pressed.connect(func():
			Touch.alone = way[2]
			chosen.emit())
		stack.add_child(button)
		stack.add_child(line(way[1],16,Color("c9c0a4")))

func line(words: String,size: int,color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	return label
