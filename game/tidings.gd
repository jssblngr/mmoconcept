extends VBoxContainer

# Lower left (0.109): what people say, and what has just happened. Until then they
# were two: the chat down here, and the log half way up the screen in shared play.
#
# New lines of both kinds show here as they come and fade by themselves, so nothing
# is missed for having the wrong one open. Below them is a tab for each, Chat and
# Activity, which opens what has gone before. The wheel turns it back, and the tab
# that is open folds it again. Alone there is nobody to talk to, and only Activity.
# Beside them is the button for the emotes, which open above it in a panel of their own
# (emote_panel.gd). What is said and what happens then goes on above that.
#
# hearth.gd puts in what is said and the field to type in. What happens is taken from
# the encounter's log (encounter.gd log_event), whichever encounter that is just now.

const WIDE := 390.0
const LEFT := 20.0
const LEAST := 236.0         # when two windows leave no more (windows.gd)
const LETTERS := 15
const ROW := 21.0
const EDGE := 13.0
const KEPT := 80             # of each kind
const LATEST := 3            # lines of each kind at once, while they are new
const ROWS := 8              # and rows of both together
const OPEN := 12             # rows of the one that is open
const SMALL := [4,6]         # both of them on a phone, where the thumb's place begins below
const SPOKEN := 9.0          # seconds that somebody's words stay
const TABS := {"chat":"Chat","log":"Activity"}
const INK := Color("10241fea")
const BRASS := Color("c89f60")
const PAPER := Color("fff0ce")
const GOLD := Color("e0b565")
const HAPPENED := Color("c3d3bd")
var coast
var hud
var told := []               # {"kind","who","text","until"}, the oldest first
var open := ""               # the tab that is open, or none
var drawn := 0.0             # part of a row a finger has drawn it since
var back := 0                # how many rows it has been turned back
var speaks := false          # there is somebody to talk to, so there is a chat
var writing := false         # the field is open (hearth.gd)
var now := 0.0
var due := INF               # when the next of the new lines is no longer new
var wide := WIDE
var fresh := Sheet.new()     # the new lines
var past := Sheet.new()      # what has gone before
var tabs := HBoxContainer.new()
var buttons := {}
var hint := Label.new()      # beside the tabs
var small := false           # it hangs under the gauges
var left := LEFT
var inset := 0.0
var speak: Button            # in its place where there is no Enter (touch.gd)

# A few rows of words on a dark ground.
class Sheet:
	extends Control
	var style: StyleBox
	var rows := []           # [words, colour, who says it]
	var inset := 0.0         # how far in the words begin, for a phone's camera to lie beside them
	var thumb := Vector2.ZERO    # where in the whole these are, and how much of it

	func fill(list: Array,across: float):
		rows = list
		visible = not rows.is_empty()
		custom_minimum_size = Vector2(across+inset,rows.size()*ROW+14)
		queue_redraw()

	func _draw():
		draw_style_box(style,Rect2(Vector2.ZERO,size))
		var font := ThemeDB.fallback_font
		for i in rows.size():
			var at := Vector2(EDGE+inset,21+i*ROW)
			var words: String = rows[i][0]
			var who: String = rows[i][2]
			if who and words.begins_with(who):
				draw_string(font,at,who,HORIZONTAL_ALIGNMENT_LEFT,-1,LETTERS,GOLD)
				at.x += font.get_string_size(who,HORIZONTAL_ALIGNMENT_LEFT,-1,LETTERS).x
				words = words.trim_prefix(who)
			draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,LETTERS,rows[i][1])
		if thumb.y>0:
			draw_rect(Rect2(size.x-6,7+(size.y-14)*thumb.x,2,(size.y-14)*thumb.y),Color(BRASS,.8))

static func ground(radius: int,border:=BRASS) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func broad(words: String) -> float:
	return ThemeDB.fallback_font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,LETTERS).x

# In rows no broader than this. A word that is broader by itself is broken.
static func wrapped(line: String,across: float) -> Array:
	var out := []
	for part in line.split("\n"):
		out.append("")
		for word in part.split(" "):
			var longer: String = word if out[-1]=="" else out[-1]+" "+word
			if broad(longer)<=across:
				out[-1] = longer
				continue
			if out[-1]!="":
				out.append("")
			while broad(word)>across:
				var n: int = word.length()-1
				while n>1 and broad(word.left(n))>across:
					n -= 1
				out[-1] = word.left(n)
				out.append("")
				word = word.substr(n)
			out[-1] = word
	return out

func build(owner_coast,owner_hud):
	coast = owner_coast
	hud = owner_hud
	hud.add_child(self)
	# The last of them keeps its distance from the bottom.
	set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	offset_left = LEFT
	offset_right = LEFT+WIDE
	offset_bottom = -20
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Clicks go through to the world. Only the wheel is for this.
	past.mouse_filter = Control.MOUSE_FILTER_PASS
	past.gui_input.connect(wheel)
	for sheet in [fresh,past]:
		sheet.style = ground(7)
	for part in [fresh,past,tabs]:
		add_child(part)
	for kind in TABS:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",LETTERS)
		button.pressed.connect(turn.bind(kind))
		tabs.add_child(button)
		buttons[kind] = button
	var feel := Button.new()
	feel.focus_mode = Control.FOCUS_NONE
	feel.tooltip_text = "Wave, bow, laugh, sit, dance  ·  T"
	feel.add_theme_font_size_override("font_size",LETTERS)
	feel.pressed.connect(func(): coast.emotes.turn())
	tabs.add_child(feel)
	buttons.emotes = feel
	tabs.add_child(hint)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size",14)
	hint.add_theme_color_override("font_color",PAPER)
	hint.add_theme_color_override("font_outline_color",Color("20241fd0"))
	hint.add_theme_constant_override("outline_size",5)
	redraw()

# For fingers (touch.gd): a button to speak with. high is how far down it begins on a phone,
# where it hangs under the gauges, because a thumb wants the lower corner. 0 leaves it there.
# It begins at from, and what is in its panels not before clear (touch.gd arrange).
func for_fingers(high: float,from:=LEFT,clear:=0.0):
	if not speak:
		speak = Button.new()
		speak.focus_mode = Control.FOCUS_NONE
		speak.text = "Speak"
		speak.add_theme_font_size_override("font_size",LETTERS)
		speak.add_theme_color_override("font_color",PAPER)
		for state in ["normal","hover","pressed"]:
			speak.add_theme_stylebox_override(state,ground(6,GOLD if state=="pressed" else BRASS))
		speak.pressed.connect(func(): coast.net.lobby.open())
		tabs.add_child(speak)
	small = high>0
	if small:
		offset_top = high
		left = from
		inset = maxf(0,clear-from-EDGE+3)
		fresh.inset = inset
		past.inset = inset
		offset_left = left
		offset_right = left+wide+inset
		alignment = BoxContainer.ALIGNMENT_BEGIN
		move_child(tabs,0)
		move_child(coast.emotes,1)
		move_child(past,2)
		move_child(fresh,3)
		# The line to write on comes up where the tabs are (hearth.gd), clear of the camera.
		for child in get_children():
			if child is LineEdit:
				move_child(child,0)
		coast.emotes.fit()
	redraw()

# ---------------------------------------------------------------- what comes in

# seconds is how long it stays by itself; 0 puts it straight among what has gone
# before.
func tell(kind: String,text: String,seconds: float,who:=""):
	var one := {"kind":kind,"who":who,"text":text,"until":now+seconds}
	told.append(one)
	var alike := told.filter(func(other): return other.kind==kind)
	if alike.size()>KEPT:
		told.erase(alike[0])
	# Whoever is reading further back isn't pushed along.
	if kind==open and back>0:
		back += rows_of(one).size()
	redraw()

# Every line of a kind, as it was said.
func said(kind: String) -> Array:
	return told.filter(func(one): return one.kind==kind).map(func(one): return one.text)

func take_events():
	var fight = hud.fight
	if not fight or fight.unread==0:
		return
	for line in fight.events.slice(-mini(fight.unread,fight.events.size())) if fight.events else []:
		if speak:
			line = coast.Touch.plain(str(line))
		tell("log",str(line),clampf(str(line).length()*.065,4,9))
	fight.unread = 0

func _process(dt):
	now += dt
	take_events()
	var room := clampf((coast.windows.edge()-hud.position.x)/hud.scale.x-left-inset-8,LEAST,WIDE)
	if room!=wide:
		wide = room
		offset_right = left+wide+inset
		redraw()
	elif now>=due:
		redraw()

# ---------------------------------------------------------------- what is shown

# The tab that is open folds, any other opens.
func turn(kind: String):
	open = "" if open==kind else kind
	back = 0
	if small and open:
		coast.emotes.put(false)
	redraw()

# Nothing is new any more.
func quiet():
	for one in told:
		one.until = now
	redraw()

func newest() -> Array:
	var out := []
	for kind in TABS:
		if kind!=open:
			out.append_array(told.filter(func(one): return one.kind==kind and (one.until>now or (writing and kind=="chat"))).slice(-LATEST))
	return out

# Whether this part of the screen is under the new lines, the open tab or the emotes.
func over(rect: Rect2) -> bool:
	return is_visible_in_tree() and [fresh,past,coast.emotes].any(func(sheet): return sheet.visible and sheet.get_global_rect().intersects(rect))

func rows_of(one: Dictionary) -> Array:
	var colour := HAPPENED if one.kind=="log" else PAPER
	var rows := wrapped(one.text,wide-2*EDGE)
	var out := []
	for i in rows.size():
		out.append([rows[i],colour,one.who if i==0 else ""])
	return out

# The latest of each kind always has its place. The others follow as long as there
# is room, the newest first, and all stand in the order they came.
func latest_rows() -> Array:
	var list := newest()
	due = list.reduce(func(least,one): return minf(least,one.until) if one.until>now else least,INF)
	var ends := {}
	for one in list:
		ends[one.kind] = one
	list.sort_custom(func(a,b): return told.find(a)>told.find(b))
	var chosen := ends.values()
	var left: int = (SMALL[0] if small else ROWS)-chosen.reduce(func(sum,one): return sum+rows_of(one).size(),0)
	for one in list:
		if one in chosen:
			continue
		left -= rows_of(one).size()
		if left<0:
			break
		chosen.append(one)
	chosen.sort_custom(func(a,b): return told.find(a)<told.find(b))
	return chosen.reduce(func(rows,one): return rows+rows_of(one),[])

func redraw():
	if not hud:
		return
	if open=="chat" and not speaks or small and coast.emotes.open:
		open = ""
	# There isn't room for more than one of them on a phone.
	fresh.fill([] if small and (coast.emotes.open or open) else latest_rows(),wide)
	var rows := []
	if open:
		for one in told:
			if one.kind==open:
				rows.append_array(rows_of(one))
		if rows.is_empty():
			rows = [["Nobody has said anything yet." if open=="chat" else "Nothing has happened yet.",Color(PAPER,.6),""]]
	var all := rows.size()
	var most: int = SMALL[1] if small else OPEN
	back = clampi(back,0,maxi(0,all-most))
	rows = rows.slice(maxi(0,all-most-back),all-back)
	past.thumb = Vector2(float(all-back-rows.size())/all,float(rows.size())/all) if all>most else Vector2.ZERO
	past.fill(rows,wide)
	tabs.visible = not writing
	hint.visible = speaks and wide>330 and not speak
	if speak:
		speak.visible = speaks
	for kind in buttons:
		var button: Button = buttons[kind]
		var on: bool = coast.emotes.open if kind=="emotes" else kind==open
		button.visible = kind!="chat" or speaks
		button.text = TABS.get(kind,"Emotes")+("  ▾" if on else "  ▴")
		for state in ["normal","hover","pressed"]:
			var style := ground(6,GOLD if on or state=="hover" else BRASS)
			if on:
				style.bg_color = Color("354334")
			button.add_theme_stylebox_override(state,style)
		for state in ["font_color","font_hover_color","font_pressed_color"]:
			button.add_theme_color_override(state,GOLD if on or state=="font_hover_color" else PAPER)
	queue_sort()

func wheel(event):
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		back += 3 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -3
		redraw()
		past.accept_event()
	# A finger draws it along.
	elif speak and event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		drawn += event.relative.y/ROW
		back += int(drawn)
		drawn -= int(drawn)
		redraw()
