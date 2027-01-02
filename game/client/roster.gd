extends VBoxContainer

# The Travelers page of the window (satchel.gd): who is in the world and who
# this account counts as friends. Names only: no place, health, training or
# profession, so finding someone still takes words and maps.
# → you share with them · ← they share with you.

const GOLD := Color("d6ae64")
const PAPER := Color("fff1cc")
const MUTED := Color("bcb599")
const BRIGHT := Color("edca82")
const HERE := Color("9fcf95")

var net
var tally := Label.new()
var find := LineEdit.new()
var scroll := ScrollContainer.new()
var list := VBoxContainer.new()
var chosen := Label.new()
var actions := HBoxContainer.new()
var share_button := Button.new()
var sense_button := Button.new()
var dream_button := Button.new()     # in place of the last for a friend who is away
var friend_button := Button.new()
var hint := Label.new()

func build(owner_net):
	net = owner_net
	position = Vector2(18,56)
	size = Vector2(336,542)
	add_theme_constant_override("separation",6)
	label(tally,14,MUTED)
	add_child(tally)
	add_child(find)
	find.placeholder_text = "Find a traveler, or type a friend’s name"
	find.max_length = 16
	find.expand_to_text_length = false
	find.clear_button_enabled = true
	find.add_theme_font_size_override("font_size",14)
	find.add_theme_color_override("font_color",PAPER)
	find.add_theme_color_override("font_placeholder_color",Color("a89f86"))
	for style in ["normal","focus"]:
		var edge := box("122620","d6ae64" if style=="focus" else "796844")
		edge.content_margin_left = 10
		find.add_theme_stylebox_override(style,edge)
	find.text_changed.connect(func(_text): refresh())
	find.text_submitted.connect(func(_text): pick_first())
	find.editing_toggled.connect(func(on): if not on: find.release_focus())
	add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",0)
	label(chosen,16,BRIGHT)
	add_child(chosen)
	add_child(actions)
	actions.add_theme_constant_override("separation",8)
	for b in [share_button,sense_button,dream_button,friend_button]:
		actions.add_child(b)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_color",PAPER)
		b.add_theme_color_override("font_disabled_color",Color("8a8570"))
		b.add_theme_stylebox_override("normal",box("203630","d6ae64"))
		b.add_theme_stylebox_override("hover",box("3b4f3b","d6ae64"))
		b.add_theme_stylebox_override("pressed",box("3b4f3b","d6ae64"))
		b.add_theme_stylebox_override("disabled",box("0b1414","4d4836"))
	share_button.tooltip_text = "Pass on a little of what you learn"
	share_button.pressed.connect(func(): net.toggle_share(net.selected,not net.selected in net.shares.out))
	sense_button.text = "Sense"
	sense_button.tooltip_text = "After sharing a while, sense the broad region they are in"
	sense_button.pressed.connect(func(): net.sense(net.selected))
	dream_button.tooltip_text = "A friend who is signed out can walk with you in their sleep, as strong as you are"
	dream_button.pressed.connect(func(): net.dream(subject(),not net.dreams_of(subject())))
	friend_button.tooltip_text = "Friends stay on this list while they are away. Nobody is told."
	friend_button.pressed.connect(func(): net.befriend(subject(),not subject() in friends()))
	add_child(hint)
	label(hint,12,MUTED)
	hint.text = "→ you share with them   ·   ← they share with you\n"+("Tap someone nearby to select them" if net.coast.touch else "⌘/Ctrl-click to select someone nearby")
	hide()

func label(l: Label,points: int,tint: Color):
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",tint)

func box(fill: String,edge: String) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.border_color = Color(edge)
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.set_content_margin_all(5)
	return s

func toggle():
	net.coast.open_page("travelers")

func opened():
	net.send_json(["roster"])
	refresh()

func closed():
	net.picking = false
	find.release_focus()

# Ready for a name to be typed (shared.gd pick).
func look():
	find.clear()
	find.grab_focus()
	refresh()

func typing() -> bool:
	return is_visible_in_tree() and find.has_focus()

func friends() -> Array:
	return net.shares.get("friends",[])

# Whom the buttons act on: the selection, or a name typed in full.
func subject() -> String:
	return net.selected if net.selected else typed()

func typed() -> String:
	var who := find.text.strip_edges().capitalize()
	return who if who.length()>=2 and who!=net.who else ""

func matching(names: Array) -> Array:
	var part := find.text.strip_edges().to_lower()
	return names.filter(func(who): return part=="" or who.to_lower().contains(part))

# Enter takes the first name shown, or offers to add one that is not.
func pick_first():
	var shown := matching(net.shares.names.filter(func(who): return who!=net.who))
	if not net.picking:
		shown = matching(friends())+shown
	if shown:
		net.select(shown[0])
		find.release_focus()
	elif typed() and not net.picking:
		net.befriend(typed(),true)

func refresh():
	if not is_visible_in_tree():
		return
	var here: Array = net.shares.names
	var known := friends()
	var about := known.filter(func(who): return who in here)
	tally.text = "%d in the world" % here.size()+("   ·   %d of %d friends here" % [about.size(),known.size()] if known else "")
	for child in list.get_children():
		child.queue_free()
	# A game master chooses among those who are here, themselves aside.
	var mine := matching(about)+([] if net.picking else matching(known.filter(func(who): return who not in here)))
	var others := matching(here.filter(func(who): return who not in known))
	if mine:
		heading("Friends")
		for who in mine:
			entry(who,who in here)
	if others:
		heading("In the world")
		for who in others:
			entry(who,true)
	if not mine and not others:
		heading("Nobody by that name is here now.")
	elif net.picking:
		heading("Choose who it is for.")
	elif not known and find.text=="":
		heading("Select someone and choose Befriend to keep them here.")
	var who := subject()
	chosen.text = who if who else "Choose somebody" if net.picking else "Nobody selected"
	chosen.add_theme_color_override("font_color",BRIGHT if who else MUTED)
	var present: bool = who in here
	share_button.text = "Unshare" if who in net.shares.out else "Share"
	share_button.disabled = not present and who not in net.shares.out
	sense_button.disabled = who not in net.shares.out
	var walks: bool = net.dreams_of(who)
	# Whoever has woken up is to be found themselves, though their lucid is still there.
	dream_button.visible = not present and (walks or who in known)
	dream_button.text = "Let go" if walks else "Bring along"
	sense_button.visible = not dream_button.visible
	friend_button.text = "Unfriend" if who in known else "Befriend"
	friend_button.disabled = who==""

func heading(text: String):
	var l := Label.new()
	label(l,13,GOLD)
	l.text = text
	l.custom_minimum_size.y = 26
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # or a long one makes the page too wide
	list.add_child(l)

func entry(who: String,present: bool):
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var on: bool = who==net.selected
	var marks := ""
	if who in net.shares.out: marks += "  →"
	if who in net.shares.get("in",[]): marks += "  ←"
	b.text = who+("  (you)" if who==net.who else "")+marks+("   walks with you" if net.dreams_of(who) else "" if present else "   lies fallow" if who in net.fallow else "   away")
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",BRIGHT if on else PAPER if present else Color("928c77"))
	b.add_theme_color_override("font_hover_color",BRIGHT)
	var plain := box("273e32" if on else "00000000","d6ae64" if on else "00000000")
	var lit := box("1f352e","796844")
	for s in [plain,lit]:
		s.content_margin_left = 24
	b.add_theme_stylebox_override("normal",plain)
	b.add_theme_stylebox_override("pressed",plain)
	b.add_theme_stylebox_override("hover",plain if on else lit)
	var dot := Panel.new()
	var round := StyleBoxFlat.new()
	round.bg_color = HERE if present else Color("00000000")
	round.border_color = HERE if present else Color("6d6954")
	round.set_border_width_all(1)
	round.set_corner_radius_all(4)
	dot.add_theme_stylebox_override("panel",round)
	dot.position = Vector2(9,12)
	dot.size = Vector2(7,7)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(dot)
	if who!=net.who:
		b.pressed.connect(func():
			find.release_focus()
			net.select("" if net.selected==who and not net.picking else who))
	list.add_child(b)
