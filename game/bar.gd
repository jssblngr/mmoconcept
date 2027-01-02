extends "res://vellum.gd"

# Six things to do on the keys 1 to 6, at the bottom of the screen. They
# are the keys one hand reaches while the other steers. What goes on it is
# chosen on the Abilities page (satchel.gd): drag it here, or point at it and
# press the number. It is kept on this computer, for each traveller by
# themselves (client/profile.gd). The server knows nothing of it.
# In a conversation the numbers are answers, and the bar is away.

const Profile = preload("res://client/profile.gd")
const SLOTS := 6
const ACROSS := 44.0
const GAP := 6.0
# Somebody without an ember or a bow sees an empty place there, and the
# thing itself on the day they get one. So with the sixth.
const FIRST := ["sword","torch","stone","bow","mend","still"]
# What there was no place for yet when a bar was kept without its "|" (0.63).
const NEWER := ["still"]
# And what there is no place for on anybody's first bar. It comes by itself, on the day
# it is learned. EDITION goes up whenever something is added: a bar kept before that has
# never heard of it, and one kept since may have been cleared of it on purpose.
const LATER := ["kindle","flourish","rod"]
const EDITION := "3"
# What each of them came with. A bar of an edition before that has never heard of it.
const SINCE := {"kindle":2,"flourish":2,"rod":3}
# These wait for a place that is really empty. Somebody may have a rod before an ember or
# a bow, whose places only look empty until then, and E takes a rod out at the water anyway.
const MODEST := ["rod"]
var coast
var layout := FIRST.duplicate()
var coming := LATER.duplicate()     # not theirs yet, or put out of its place: see welcome()
var whose := "nobody"
var hover := -1
var struck := -1            # pressed just now, and for how long it still shows
var fading := 0.0
var dragged := -1
var face := []              # what was drawn last

func build(owner_coast):
	coast = owner_coast
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	var wide := SLOTS*(ACROSS+GAP)-GAP
	offset_left = -wide*.5
	offset_right = wide*.5
	offset_top = -20-ACROSS
	offset_bottom = -20
	# What it has no use for, such as the button that aims, goes on to the world.
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hover = -1)
	hide()

func showing() -> bool:
	return not coast.voyage and not coast.surveying and not coast.talk.visible and (not coast.net or coast.net.online) and (not coast.crowded() or arranging())

func _process(dt):
	visible = showing()
	if not visible:
		return
	if whose!=traveller():
		recall()
	if coming:
		welcome()
	fading = maxf(0,fading-dt)
	var now := [hover,struck if fading>0 else -1,arranging(),coast.fight.player.health>0]
	for id in layout:
		now.append([id,Deeds.lit(coast,id),Deeds.hand(coast,id),Deeds.refusal(coast,id),Deeds.dull(coast,id),Deeds.picture(coast,id)] if shown(id) else [])
	if now!=face:
		face = now
		queue_redraw()

func shown(id: String) -> bool:
	return id!="" and Deeds.has(coast,id)

# While one of these pages is open the bar can be changed. Otherwise a slip of
# the hand could take something off it in a fight. Nor on the run, when the page is
# only left open and can't be used.
func arranging() -> bool:
	return not coast.following and (coast.windows.showing("abilities") or coast.windows.showing("satchel"))

# ---------------------------------------------------------------- using it

# A number has been pressed, from 1. Over the Abilities page it puts there what
# is pointed at, unless it is there already. Anywhere else it does what is there.
func number(n: int,other: bool):
	if n<1 or n>SLOTS:
		return
	var pointed: String = coast.windows.pointed()
	if pointed and layout[n-1]!=pointed:
		put(pointed,n-1)
	else:
		use(n-1,other)

func use(i: int,other:=false):
	if coast.fight.player.health<=0 or not shown(layout[i]):
		return
	struck = i
	fading = .16
	var no := Deeds.refusal(coast,layout[i])
	if no:
		coast.fight.log_event(no)
	else:
		Deeds.use(coast,layout[i],other)

# ---------------------------------------------------------------- arranging it

# One place for each thing. What was there goes where this came from.
func put(id: String,i: int):
	var from := layout.find(id)
	if from==i or not Deeds.known(id):
		return
	var out: String = layout[i]
	layout[i] = id
	if from>=0:
		layout[from] = out
	elif out and not shown(out):
		# Nobody can see that something was meant to come here one day.
		if "" in layout:
			layout[layout.find("")] = out
		else:
			coming.append(out)
	keep()

# On the day somebody gets what was put out of its place, it takes the first one
# that looks empty. On a full bar it doesn't push itself in: the page has it.
func welcome():
	for id in coming.duplicate():
		if not shown(id):
			continue
		coming.erase(id)
		var free := layout.find("")
		if free<0 and id not in MODEST:
			free = layout.find_custom(func(other): return not shown(other))
		if free>=0 and id not in layout:
			if layout[free]:
				coming.append(layout[free])
			layout[free] = id
			if id in LATER:
				coast.fight.log_event("%s is on %d." % [Deeds.title(coast,id),free+1])
		elif id in LATER:
			coast.fight.log_event(("Open Abilities and drag %s to where you want it." if coast.touch else "Press A, point at %s, then press the number you want it on.") % Deeds.title(coast,id))
		keep()

func clear(i: int):
	layout[i] = ""
	keep()

func start_over():
	layout = FIRST.duplicate()
	coming = LATER.duplicate()
	keep()

# Which number does this, from 1, or 0.
func key_of(id: String) -> int:
	return layout.find(id)+1

# ---------------------------------------------------------------- keeping it

func traveller() -> String:
	if not coast.net:
		return "solo"
	var host = coast.net.get("target")   # a stand-in, in tests, has none
	return (Profile.key(str(host.get("address","")),int(host.get("port",0))) if host else "")+"_"+str(coast.net.get("who"))

func real() -> bool:
	return get_tree().current_scene==coast

func keep():
	if real():
		Profile.keep(coast.net,"bar",{traveller():",".join(layout)+"|"+",".join(coming)+"|"+EDITION})
	coast.windows.redraw()

func recall():
	whose = traveller()
	layout = FIRST.duplicate()
	coming = LATER.duplicate()
	if not real():
		return
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	var line := str(file.get_value("bar",whose,""))
	layout = read(line)
	coming = later(line,layout)

# Whatever is not understood is an empty place, never an error.
static func read(line: String) -> Array:
	var out := []
	for id in line.get_slice("|",0).split(","):
		out.append(id if Deeds.known(id) and id not in out else "")
	return out if out.size()==SLOTS else FIRST.duplicate()

# What is still to come and has no place among them.
static func later(line: String,places: Array) -> Array:
	var out := []
	var known_: Array = Array(line.get_slice("|",1).split(",")) if "|" in line else NEWER
	var edition := int(line.get_slice("|",2)) if line.get_slice_count("|")>2 else 1
	known_ = known_+LATER.filter(func(id): return SINCE[id]>edition)
	for id in known_:
		if Deeds.ALL.has(id) and id not in places and id not in out:
			out.append(id)
	return out

# ---------------------------------------------------------------- the pointer

func spot(i: int) -> Rect2:
	return Rect2(i*(ACROSS+GAP),0,ACROSS,ACROSS)

func at(point: Vector2) -> int:
	for i in SLOTS:
		if spot(i).grow(GAP*.5).has_point(point):
			return i
	return -1

# An empty place is only something to click while things are being arranged.
func _has_point(point: Vector2) -> bool:
	var i := at(point)
	return i>=0 and (arranging() or (shown(layout[i]) and spot(i).has_point(point)))

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = at(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		# While arranging, a press may be the start of a drag.
		if event.pressed!=arranging() and at(event.position)>=0 and dragged<0:
			use(at(event.position),event.shift_pressed)

class Ghost extends "res://vellum.gd":
	var id := ""
	func _draw():
		frame(Rect2(-22,-22,44,44),Color("354334dd"),GOLD)
		emblem(id,Vector2.ZERO,30)

static func ghost(id: String) -> Control:
	var out := Ghost.new()
	out.id = id
	return out

func _get_drag_data(point: Vector2):
	var i := at(point)
	if not arranging() or i<0 or not shown(layout[i]):
		return null
	dragged = i
	set_drag_preview(ghost(layout[i]))
	return {"ability":layout[i]}

func _can_drop_data(point: Vector2,data) -> bool:
	hover = at(point)
	return hover>=0 and data is Dictionary and data.has("ability")

func _drop_data(point: Vector2,data):
	put(data.ability,at(point))

# Let go of anywhere else, it comes off the bar.
func _notification(what):
	if what==NOTIFICATION_DRAG_END and dragged>=0:
		if not get_viewport().gui_is_drag_successful():
			clear(dragged)
		dragged = -1

func _get_tooltip(point: Vector2) -> String:
	var i := at(point)
	if i<0 or not shown(layout[i]):
		return ""
	var about: Dictionary = Deeds.ALL[Deeds.plain(layout[i])]
	return Deeds.title(coast,layout[i])+"  ·  %d" % (i+1)+("  or  "+about.key if about.has("key") else "")+"\n"+Deeds.note(coast,layout[i])+("\n"+about.more if about.has("more") else "")

# ---------------------------------------------------------------- drawing

func _draw():
	var up: bool = coast.fight.player.health>0
	for i in SLOTS:
		var rect := spot(i)
		var id: String = layout[i]
		if not shown(id):
			var open := arranging()
			frame(rect,Color("15272499") if open else Color("15272455"),(GOLD if i==hover else Color("a98d58")) if open else Color("a98d5855"))
			if not coast.touch:
				words(str(i+1),rect.position+Vector2(5,13),20,11,Color(MUTED,1.0 if open else .5))
			continue
		var on := Deeds.lit(coast,id)
		var able := up and Deeds.refusal(coast,id)==""
		var now := i==struck and fading>0
		frame(rect,Color("4d6048") if now else Color("354334") if on else Color("2b3f35") if i==hover else Color("152724ef"),GOLD if on or now or i==hover else Color("a98d58"))
		if on:
			draw_rect(Rect2(rect.position+Vector2(8,ACROSS-4),Vector2(ACROSS-16,2)),GOLD)
		emblem(id,rect.get_center()+(Vector2.ZERO if coast.touch else Vector2(1,1)),28,1.0 if able else .35,Deeds.dull(coast,id),Deeds.picture(coast,id))
		if not coast.touch:
			words(str(i+1),rect.position+Vector2(5,13),20,11,PAPER if on else MUTED)
		var side := Deeds.hand(coast,id)
		if side:
			words(side,rect.position+Vector2(0,ACROSS-7),ACROSS-4,11,GOLD if on else MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
