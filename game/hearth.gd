extends CanvasLayer

# Shared play: what people say. The words themselves and the field to type in are at
# the lower left with the log (tidings.gd). Here are the speech bubbles, and the
# banner while there is no connection.

const Tidings = preload("res://tidings.gd")
var net
var tidings: Tidings
var banner := Label.new()
var input := LineEdit.new()
var bubbles := {}
const NEARBY := "Speak nearby   ·   /share Name   ·   Esc to cancel"
var calling := false      # what is being written is for everybody (shared.gd call_out)
# Everything said or told here, as it was put.
var lines: Array:
	get: return tidings.said("chat")

func skin(control,style: String):
	control.add_theme_stylebox_override(style,Tidings.ground(6))
	control.add_theme_color_override("font_color",Tidings.PAPER)

func build(owner_net):
	net = owner_net
	tidings = net.coast.hud.tidings
	tidings.add_child(input)
	input.hide()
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

# Connection state shown over the world without hiding it.
func status(text: String):
	banner.text = text
	banner.visible = text!=""

func leave():
	for bubble in bubbles.values():
		bubble.queue_free()
	bubbles.clear()
	tidings.speaks = false
	tidings.quiet()
	write(false)

func arrive(_who):
	tidings.speaks = true
	# Without their name since there is a third button (0.118): with it the row was broader
	# than what is above it, and a long one would reach the bar.
	tidings.hint.text = "  Enter to speak"
	write(false)

# The field to type in takes the place of the tabs.
func write(on: bool,to_all:=false):
	calling = to_all
	input.placeholder_text = "To everybody in the world   ·   Esc to cancel" if to_all else NEARBY
	if net.coast.touch:
		input.placeholder_text = input.placeholder_text.replace("Esc","tap elsewhere")
	input.clear()
	input.visible = on
	tidings.writing = on
	tidings.redraw()
	if on:
		input.grab_focus()

# Sharing, falls and host messages. Kept with what people say, so a distress
# pattern or a fall can be reread.
func note(line,seconds:=Tidings.SPOKEN):
	tidings.tell("chat","✦  "+line.trim_prefix("✦ "),seconds)

# me: it is told of them, and they don't say it ("/me looks out to sea", shared.gd slash).
func hear(who,line,me:=false):
	var stone: bool = who==net.coast.Upper.STONE
	if stone:
		net.coast.upper_view.speak(line)
	elif not bubbles.has(who):
		var bubble = preload("res://speech.gd").new()
		# Behind the windows, which may reach the middle of the screen.
		tidings.hud.add_child(bubble)
		skin(bubble,"normal")
		bubbles[who] = bubble
	if not stone:
		bubbles[who].speak("*"+line+"*" if me else line)
	tidings.tell("chat",who+(" " if me else "    ")+line,Tidings.SPOKEN,who)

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

func _input(event):
	if not net.online or not event is InputEventKey or not event.pressed or event.echo or net.coast.talk.typing() or net.coast.windows.typing():
		return
	var enter: bool = event.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if input.visible and (enter or event.keycode==KEY_ESCAPE):
		var line := input.text.strip_edges()
		if enter and line and calling:
			net.master("say",line)
		elif enter and line and not net.slash(line):
			net.send("say","",line)
		write(false)
		get_viewport().set_input_as_handled()
	elif enter:
		open()
		get_viewport().set_input_as_handled()

# to_all: a line a game master writes for everybody (shared.gd call_out).
func open(to_all:=false):
	net.coast.survey(false)
	write(true,to_all)
