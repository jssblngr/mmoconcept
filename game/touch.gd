extends Node

# Fingers in place of a mouse and keys, for an iPhone or an iPad (docs/ios.md). It is
# there only on such a screen, or with -- touch, where a mouse stands in for one finger.
#
# The game is told nothing new: a tap is a click wherever it falls, and goes the same way
# as one (coast.gd _unhandled_input). What is added is what a mouse does without a press.
#   a thumb anywhere on the ground a stick appears under it, and which way it goes is where they
#                                  run, the farther the faster. Back in the middle they stop short,
#                                  lifted they coast, as they do on a Mac (docs/movement.md)
#   a second finger on the ground  with a bow, the right button: stop, and aim at that finger.
#                                  Lifted, it is let go, and whoever still pushes the stick
#                                  runs on. Or that finger has a stick too (apart), so that it
#                                  is never over what is aimed at: which way it goes is where
#                                  the arrow goes, the farther the farther
#   two fingers put down together  nearer and farther, over the map too
# Both by the creator, 31 December, the stick once it had been tried on a phone. A second finger may
# also press anything, or tap somebody, while the first one steers.
#
# On a phone everything is also drawn larger and clear of the camera and the corners. On
# an iPad it is about as large as on a Mac, and stays where it is.

const Earth = preload("res://earth.gd")
const Archery = preload("res://archery.gd")
const Profile = preload("res://client/profile.gd")
const PAPER := Color("fff1cc")
const GOLD := Color("e9c46a")
const CHANGE := "        Q    "   # how a work says that there is something to change (making/fishing.gd)
# What is said of keys and of a cursor, and what of fingers. The longer ones first.
const KEYED := {
	"Click to steer or coast":"Drag to run",
	"Click to steer":"Drag to run",
	"Cursor in the ring":"Finger in the ring",
	"Hold your cursor on yourself":"Hold a finger on yourself",
	"hold your cursor on yourself":"hold a finger on yourself",
	"Hold the right button, or Space, to aim":"Put a second finger down to aim",
	"Hold the right mouse button, or Space, and you’ll turn your back on the cursor, as if you were pulling the string toward it. Pull further for a longer shot.":"Put a second finger down where you want the arrow. Farther off is a longer shot.",
	"Q puts the bow away":"Your bar puts the bow away",
	"Q takes it up. Right button or Space, pull away from the straw,":"Your bar takes it up. Second finger on the straw,",
	"Q, then hold the right button or Space, and pull":"Take it up from your bar, then put a second finger on the straw",
	"Far cursor, long shot. Near cursor, short shot.":"Finger far off, long shot. Finger near, short shot.",
	"where the cursor was":"where your finger was",
	"Press E by the water":"Tap the button by the water",
	"press E to quench it":"tap the button to quench it",
	"Point where you want the line and press E":"Point where you want the line and tap the button",
	"Press L and select Train":"Open your ledger and select Train",
	"Press L":"Open your ledger",
	"press L":"open your ledger",
	"Press M":"Open your map",
	# In the school (0.125).
	"and press E. That’s a rest":"and tap the button. That’s a rest",
	"Press E at a stand":"Tap the button at a stand",
	"Press E and turn the pages":"Tap the button and turn the pages",
	"M is your map. B is for when you’ve no idea, which is allowed.":"Your map’s up in the corner, with the rest. Open it when you’ve no idea, which is allowed.",
	"Point far off, and you go fast. Point near, and you stroll.":"Push far, and you go fast. Push a little, and you stroll.",
	"F lights your torch. I is your satchel. Q is a bow, if Linnet has lent you one.":"Your torch is on your bar. So is a bow, if Linnet has lent you one. Your satchel is up in the corner.",
}
const NOTCH := 55.0          # points kept clear at that side: fewer on those with a notch than with a pill
const TAP := 220             # milliseconds; longer than that is no tap any more,
const SLIP := 16.0           # nor is going further than this
const TOGETHER := 120        # two fingers put down within this are a pair
const SELF := 58.0           # how near the traveller a finger is on them
const FINGER := 42.0         # how large a button should be, in Apple's points
const PHONE := 393.0         # how high a phone is, in Apple's points, where nobody can say
# The stick. Prototype tuning.
const THROW := 48.0          # from its middle to its edge, in points. Farther out it comes along
const REST := .14            # within so much of that they stand,
const RUN := .8              # and from here on they run as fast as they can
const DRAW := 72.0           # the same for the one that aims: longer, to aim more finely
const FAR := 90.0            # how far off the ground is looked at, to tell which way that is
const HANDS := .4            # farther apart than this, in widths of the screen, are two hands
const NOWHERE := Vector2(-9999,-9999)
const OURS := 77             # marks the clicks made here, from those of a real mouse

# Playing alone was chosen as the game was opened (client/way.gd).
static var alone := false
static var high := 0.0       # how high the screen is said to be, where it can't be asked (points)

var coast
var point := NOWHERE         # where the finger that points at a work is, or was last,
var mark := NOWHERE          # the one that aims,
var pressed := NOWHERE       # and the one that presses buttons
var apart := false           # aim with a stick, and not at the finger. To compare (docs/ios.md)
var fingers := {}            # index -> what it does (down)
var large := 1.0             # how much larger things in the hand are drawn,
var wide := 1.0              # and windows
var ring := Ring.new()
var asides := [Button.new(),Button.new()]    # what Esc, Q and Space do, when they do something
var _shifted: CanvasLayer    # moved up, clear of the keyboard

# Whether there are fingers and no keys.
static func here() -> bool:
	return OS.has_feature("mobile") or "touch" in OS.get_cmdline_user_args()

func build(owner_coast):
	coast = owner_coast
	name = "Touch"
	get_tree().quit_on_go_back = false
	Input.emulate_mouse_from_touch = false
	Input.emulate_touch_from_mouse = not OS.has_feature("mobile")
	ring.touch = self
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ring)
	for i in asides.size():
		var aside: Button = asides[i]
		aside.focus_mode = Control.FOCUS_NONE
		aside.custom_minimum_size.y = 36
		aside.add_theme_color_override("font_color",PAPER)
		for style in ["normal","hover","pressed"]:
			aside.add_theme_stylebox_override(style,coast.action.get_theme_stylebox(style))
		aside.pressed.connect(func(): do_aside(i))
		aside.hide()
		add_child(aside)
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	apart = str(file.get_value("picture","apart",false))=="true"
	coast.hud.counts = false
	coast.windows.chart.fixed = points()<500
	coast.hud.tidings.for_fingers(0)
	get_window().size_changed.connect(arrange)
	arrange()

func set_apart(on: bool):
	apart = on
	coast.keep_setting("apart",on)

# Fingers are not told of being lifted while another app is in front. And Android has a way
# back, a button or a swipe, which would close the game. Here it does what Esc does.
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		for down in [true,false]:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = down
			Input.parse_input_event(key)

func _exit_tree():
	get_tree().quit_on_go_back = true
	Input.emulate_mouse_from_touch = true
	Input.emulate_touch_from_mouse = false

# ---------------------------------------------------------------- fingers

# The cursor, for whoever aims or works by it (coast.gd). Nobody steers by it here.
func cursor() -> Vector2:
	if aims():
		return mark
	return point if at_work() and point!=NOWHERE else get_viewport().get_visible_rect().size*.5

func _input(event):
	if event is InputEventMouse and event.device!=OURS and Input.emulate_touch_from_mouse \
			and not (event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT):
		# It has come as a finger already.
		get_viewport().set_input_as_handled()
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	# Nothing on the loading screen is meant for the world.
	if get_tree().root.has_node("Splash") and not get_tree().root.get_node("Splash")._done:
		return
	if event is InputEventScreenDrag:
		moved(event.index,event.position,event.relative)
	elif event.pressed:
		down(event.index,event.position,event.double_tap)
	else:
		up(event.index,event.position,event.canceled)
	get_viewport().set_input_as_handled()

func down(i: int,at: Vector2,twice:=false):
	var now := Time.get_ticks_msec()
	var first := busy(["ground","press","point"])
	if first>=0 and now-fingers[first].since<TOGETHER and not two_hands(fingers[first].at,at):
		pair(first,i,at)
		return
	var finger := {"does":"none","from":at,"at":at,"since":now,"ran":false}
	fingers[i] = finger
	if covered(at):
		if busy(["press"])<0:
			finger.does = "press"
			press(at,true,twice)
	elif busy(["ground","point"])>=0:
		if busy(["aim"])<0:
			finger.does = "aim" if take_aim(at) else "tap"
	elif at_work():
		finger.does = "point"
		point = at
	else:
		finger.does = "ground"

# With a bow in hand a thumb and a finger of the other hand may come down as one.
func two_hands(one: Vector2,other: Vector2) -> bool:
	return coast.fight.archery!=null and coast.fight.archery.bow and one.distance_to(other)>get_viewport().get_visible_rect().size.x*HANDS

func moved(i: int,at: Vector2,by: Vector2):
	if not fingers.has(i):
		return
	var finger: Dictionary = fingers[i]
	var before: Vector2 = finger.at
	finger.at = at
	match finger.does:
		"press":
			var drag := InputEventMouseMotion.new()
			pressed = at
			drag.device = OURS
			drag.position = at
			drag.global_position = at
			drag.relative = by
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(drag,true)
		"point": point = at
		"ground":
			if not finger.ran and at.distance_to(finger.from)>SLIP and may_run():
				finger.ran = true
				coast.steer(true)
			if finger.ran:
				# Its middle follows a thumb that goes too far, so that turning back is
				# never a long way.
				finger.from = at-(at-finger.from).limit_length(throw_())
		"aim":
			mark = at
			if apart:
				finger.from = at-(at-finger.from).limit_length(throw_(DRAW))
		"pair":
			var other: Dictionary = fingers.get(finger.other,{})
			if other and before.distance_to(other.at)>1:
				var spread := InputEventMagnifyGesture.new()
				spread.position = (at+other.at)*.5
				spread.factor = at.distance_to(other.at)/before.distance_to(other.at)
				get_viewport().push_input(spread,true)

func up(i: int,at: Vector2,lost:=false):
	if not fingers.has(i):
		return
	var finger: Dictionary = fingers[i]
	fingers.erase(i)
	var tapped: bool = not lost and Time.get_ticks_msec()-finger.since<TAP and at.distance_to(finger.from)<=SLIP
	match finger.does:
		"press":
			press(at,false)
			leave()
		"ground":
			if finger.ran:
				coast.steer(false)
			elif tapped:
				tap(at)
		"tap":
			if tapped:
				tap(at)
		"aim":
			# One that is taken away, by a call or a swipe, shoots at nobody. Neither does
			# a tap, which is for whoever stands there.
			if lost or tapped:
				coast.fight.archery.lower()
				if tapped:
					tap(at)
			else:
				coast.let_go()

func _process(_dt):
	hold_stick()
	tell_asides()
	clear_keyboard()
	hold_low()
	ring.queue_redraw()

# They run while a thumb says so, and no longer. Whoever was stopped meanwhile, by a door
# or somebody to talk to, stays so until it goes somewhere again from where it is.
func hold_stick():
	var i := busy(["ground"])
	if i>=0 and fingers[i].ran:
		if not coast.following:
			fingers[i].ran = false
			fingers[i].from = fingers[i].at
	elif coast.following:
		coast.steer(false)

# The first finger that does one of these, or -1.
func busy(doing: Array) -> int:
	for i in fingers:
		if fingers[i].does in doing:
			return i
	return -1

func pair(first: int,second: int,at: Vector2):
	var one: Dictionary = fingers[first]
	if one.does=="press":
		press(one.at,false)
		leave()
	elif one.ran:
		coast.steer(false)
	one.does = "pair"
	one.other = second
	fingers[second] = {"does":"pair","other":first,"from":at,"at":at,"since":Time.get_ticks_msec(),"ran":false}

# ---------------------------------------------------------------- the ground

# The line to speak aloud on is open.
func writing() -> bool:
	return coast.net!=null and coast.net.lobby.input.visible

# Another traveller there, to be chosen.
func somebody(at: Vector2) -> bool:
	return coast.net!=null and coast.net.who_at(at)!=""

func may_run() -> bool:
	if coast.net and not coast.net.online:
		return false
	if coast.voyage:
		return not (coast.voyage.busy or coast.voyage.ended or coast.voyage.looking>=0 or coast.voyage.mirror.visible)
	if coast.landmarks and (coast.landmarks.visible or coast.forecast.visible):
		return false
	return coast.fight.player.health>0 or coast.drift.out()

# Which way the stick is pushed, over the ground, and how fast that is (coast.gd wanted). On
# the screen they go the way the thumb went, however the land is seen.
func heading() -> Vector2:
	var i := busy(["ground"])
	if i<0 or not fingers[i].ran:
		return Vector2.ZERO
	var push: Vector2 = fingers[i].at-fingers[i].from
	var strong := clampf(inverse_lerp(REST,RUN,push.length()/throw_()),0,1)
	return along(push)*strong if strong>0 else Vector2.ZERO

# The way over the ground that looks like that one on the screen.
func along(push: Vector2) -> Vector2:
	var way := Vector2(push.x,-push.y/sin(deg_to_rad(coast.motion.PITCH))).rotated(deg_to_rad(coast.turn()))
	if coast.vista and coast.vista.lift>0:
		# From high up the ground is seen at a flatter angle (vista.gd).
		way = ground(coast.camera.unproject_position(coast.hero.position)+push.normalized()*FAR)
	return way.normalized()

func throw_(far:=THROW) -> float:
	return far*get_viewport().get_visible_rect().size.y/points()

# As a click. On a phone one beside an open window closes that first.
func tap(at: Vector2):
	if coast.surveying:
		coast.survey(false)
		return
	if covers():
		coast.windows.close()
		coast.system.hide()
		coast.dev.hide()
		return
	if writing():
		coast.net.lobby.write(false)
		return
	if not coast.voyage and not coast.talk.visible and somebody(at):
		coast.net.select_at(at)
		return
	# A click would also set them off, or stop them. That is for the stick alone.
	var running: bool = coast.following
	coast.steer(false)
	coast._unhandled_input(button(at,true))
	coast.steer(running and not coast.talk.visible and not (coast.voyage and coast.voyage.parley.visible))

# ---------------------------------------------------------------- the traveller

func on_self(at: Vector2) -> bool:
	return not coast.voyage and coast.camera.unproject_position(coast.hero.position+Vector3.UP*.85).distance_to(at)<SELF

# Whether they do aim. In a canoe, on a ship or at a work nobody can. Without a bow the right
# button only turns them on the spot (archery.gd), which here is a small push of the stick.
func take_aim(at: Vector2) -> bool:
	if coast.voyage or not coast.fight.archery or not coast.fight.archery.bow:
		return false
	mark = at
	coast.take_aim()
	return coast.fight.archery.aiming

# A bow is drawn away from the cursor with a mouse, like a string. A finger is where the
# arrow is to land, if it goes that far (coast.gd _physics_process, from_hero).
func aims() -> bool:
	return busy(["aim"])>=0 and coast.fight.archery.aiming

# From the traveller to where the arrow is to land, in metres: the ground under that finger,
# or what its stick says. In the middle of it, or on the traveller, that is nowhere.
func shot() -> Vector2:
	if not apart:
		return Vector2.ZERO if on_self(mark) else ground(mark)
	var i := busy(["aim"])
	var push: Vector2 = fingers[i].at-fingers[i].from if i>=0 else Vector2.ZERO
	var part: float = push.length()/throw_(DRAW)
	return along(push)*remap(minf(part,1),REST,1,Archery.NEAREST,Archery.FARTHEST) if part>REST else Vector2.ZERO

func ground(at: Vector2) -> Vector2:
	var from: Vector3 = coast.camera.project_ray_origin(at)
	var way: Vector3 = coast.camera.project_ray_normal(at)
	var feet: Vector3 = coast.hero.position
	var there: Vector3 = from+way*((feet.y-from.y)/minf(way.y,-.01))-feet
	return Vector2(there.x,-there.z)

# How far a cursor would have to be pulled for that, in heights of the screen (archery.gd
# point). For nowhere it is nothing, and nothing flies.
func pull() -> float:
	var far := shot().length()
	return lerpf(Archery.SLACK,Archery.FULL,clampf(inverse_lerp(Archery.NEAREST,Archery.FARTHEST,far),.01,1)) if far>0 else 0.0

# With a rod or a hammer in hand a finger only points, and the button does the rest.
func at_work() -> bool:
	return not coast.voyage and coast.stage.at_it and coast.fight.player.health>0

# ---------------------------------------------------------------- buttons and windows

func button(at: Vector2,on: bool,twice:=false) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.device = OURS
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	click.position = at
	click.global_position = at
	click.pressed = on
	click.double_click = twice and on
	return click

func hover(at: Vector2):
	var there := InputEventMouseMotion.new()
	there.device = OURS
	there.position = at
	there.global_position = at
	get_viewport().push_input(there,true)

func press(at: Vector2,on: bool,twice:=false):
	pressed = at
	if on:
		hover(at)
	get_viewport().push_input(button(at,on,twice),true)

# A finger that is lifted points at nothing, or the last thing pressed stays lit.
func leave():
	hover(NOWHERE)

# Whether something there wants to be pressed, and not the ground behind it.
func covered(at: Vector2) -> bool:
	return over(coast,at) or over(self,at)

func over(node: Node,at: Vector2) -> bool:
	for child in node.get_children():
		# What is glass while they run is no more there for a finger than for a cursor.
		if child is Control and child.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED:
			continue
		if child is Control:
			if child.visible and (child.mouse_filter!=Control.MOUSE_FILTER_IGNORE and has(child,at) or over(child,at)):
				return true
		elif child is CanvasLayer:
			if child.visible and over(child,at):
				return true
		elif child==coast.net or child==coast.voyage:
			if over(child,at):
				return true
	return false

func has(control: Control,at: Vector2) -> bool:
	var there: Vector2 = control.get_global_transform_with_canvas().affine_inverse()*at
	if control.get_script() and control.has_method("_has_point"):
		return control._has_point(there)
	return Rect2(Vector2.ZERO,control.size).has_point(there)

# A window is open that leaves no room for the rest, on a phone.
func covers() -> bool:
	return large>1 and (coast.windows.any() or coast.system.visible or coast.dev.visible)

# ---------------------------------------------------------------- what keys do otherwise

# Buttons beside the one for E, each [what it says, what it does], at most two.
func others() -> Array:
	if coast.net and not coast.net.online:
		return [["Stop waiting",coast.net.give_up]] if coast.net.phase=="lost" else []
	if coast.voyage or coast.surveying or covers():
		return []
	if coast.fight.player.health<=0:
		if coast.drift.question:
			return [[plain(Earth.WORDS.no),coast.drift.not_yet]]
		return [[plain(coast.drift.other()),coast.drift.ask]] if coast.drift.other() else []
	if coast.orders.leading():
		return [["Let go",coast.orders.let_go]]
	if at_work():
		var stop := ["Stop",leave_work]
		return [stop,["Change bait",coast.work.bind("swap")]] if CHANGE in coast.stage.words else [stop]
	return []

func tell_asides():
	var now := others()
	var room := get_viewport().get_visible_rect().size
	var edge := insets()
	var foot := room.y-edge.w-20
	if coast.orders.visible and coast.orders.apart:
		foot = coast.orders.position.y-12
	for i in asides.size():
		var aside: Button = asides[i]
		aside.visible = i<now.size()
		if not aside.visible:
			continue
		if aside.text!=now[i][0]:
			aside.text = now[i][0]
			aside.reset_size()
		aside.scale = Vector2.ONE*large
		aside.position = Vector2(room.x-edge.z-20,foot)-aside.size*large
		foot -= aside.size.y*large+10

func do_aside(i: int):
	var now := others()
	if i<now.size():
		now[i][1].call()

func leave_work():
	coast.work("leave")
	coast.stop()

# Words written for keys, for whoever has none.
static func plain(words: String) -> String:
	for key in ["E    ","Esc    ","Space    "]:
		words = words.trim_prefix(key)
	words = words.get_slice(CHANGE,0)
	for said in KEYED:
		words = words.replace(said,KEYED[said])
	return words

# ---------------------------------------------------------------- how large, and where

# How high the screen is in points, of which a finger wants about 44.
static func points() -> float:
	if OS.has_feature("mobile"):
		return DisplayServer.screen_get_size().y/maxf(1,DisplayServer.screen_get_scale())
	if high<=0:
		high = PHONE
		for word in OS.get_cmdline_user_args():
			if word.begins_with("points="):
				high = maxf(200,float(word.trim_prefix("points=")))
	return high

# Left, top, right and bottom: what the camera, round corners and the bar to swipe take
# up, in the measure everything is drawn in.
func insets() -> Vector4:
	var room := get_viewport().get_visible_rect().size
	if not OS.has_feature("mobile"):
		# As on a phone with its camera at the left.
		return Vector4(59,0,59,21)*room.y/points() if points()<500 else Vector4.ZERO
	var whole := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if whole.x<=0 or whole.y<=0 or safe.size.x<=0:
		return Vector4.ZERO
	return Vector4(safe.position.x,safe.position.y,whole.x-safe.end.x,whole.y-safe.end.y)*room.y/whole.y

func arrange():
	var room := get_viewport().get_visible_rect().size
	var edge := insets()
	large = clampf(room.y/points(),1.0,1.8)
	wide = 1.0
	coast.windows.large = 1.0
	if large<=1:
		return
	wide = (room.y-20)/coast.panel.HIGH
	coast.windows.large = wide
	coast.windows.margin = edge.z*.5+10
	coast.windows.arrange()
	for window in windows():
		window.scale = Vector2.ONE*wide
		window.position = Vector2(room.x-edge.z*.5-10-window.WIDE*wide,10)
	# The bars and the log, in the corners the camera leaves free.
	var few := minf(large,1.4)
	coast.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	coast.hud.scale = Vector2.ONE*few
	coast.murmurs.scale = Vector2.ONE*few
	coast.hud.position = Vector2(edge.x-10,0)
	coast.hud.size = Vector2(room.x-edge.x-edge.z,room.y)/few
	# The gauges go right into the corner (creator, 31 December). The camera is halfway up
	# that side, so only the round of the screen itself is in their way.
	var point_ := room.y/points()
	coast.hud.corner = (Vector2(24 if edge.x>0 else 10,10)*point_-coast.hud.position)/few-Vector2(20,20)
	# What is told stands beside them, and what is said and done hangs under them: the lower
	# left is for a thumb.
	coast.hud.notes = coast.hud.corner+Vector2(20+248+8,20)
	# It begins where they do. A camera in a pill lies lower than the buttons, and only what is
	# in the panels makes room for it. A notch is as tall as half the screen, so there all of it
	# does. Either ends some ten points before what Apple calls safe.
	var gauges_: float = coast.hud.corner.x+20
	var clear: float = maxf(gauges_,(edge.x-10*point_-coast.hud.position.x)/few) if edge.x>0 else gauges_
	coast.hud.tidings.for_fingers(coast.hud.corner.y+124,clear if edge.x<NOTCH*point_ else gauges_,clear)
	coast.info.position.x = edge.x+10
	# What a lucid is told to do has a corner of its own: above the bar it would push the
	# button for E up over the traveller, and be too small for a finger.
	coast.orders.apart = true
	coast.orders.set_anchors_preset(Control.PRESET_TOP_LEFT)
	coast.orders.pivot_offset = Vector2.ZERO
	coast.dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coast.dock.scale = Vector2.ONE*minf(large,1.45)
	coast.dock.above = true
	coast.dock.aside = edge.z*.5
	coast.dock.fit()

func windows() -> Array:
	return [coast.system,coast.dev,coast.talk]+([coast.voyage.parley] if coast.voyage else [])

# What stands above the bar grows from the middle of the bottom edge, whatever is
# written on it.
func hold_low():
	if large<=1:
		return
	var room := get_viewport().get_visible_rect().size
	var row: Rect2 = orders_at()
	coast.orders.size = row.size/coast.orders.scale
	coast.orders.position = row.position
	for control in [coast.bar,coast.action,coast.hint]:
		control.scale = Vector2.ONE*(large if control!=coast.hint else minf(large,1.3))
		control.pivot_offset = Vector2(room.x*.5,room.y)-control.position

# At the right of the bar, as large as there is room for. Sets its scale as well.
func orders_at() -> Rect2:
	var room := get_viewport().get_visible_rect().size
	var edge := insets()
	var own := Vector2(coast.orders.across(),coast.orders.EDGE*2+coast.orders.over_it()+coast.orders.ACROSS)
	var from: float = room.x*.5+coast.bar.size.x*.5*large+12
	var to: float = room.x-maxf(edge.z*.5,10)
	var size := minf(FINGER*room.y/points()/coast.orders.ACROSS,(to-from)/own.x)
	coast.orders.scale = Vector2.ONE*size
	return Rect2(Vector2(to-own.x*size,room.y-20*large-own.y*size),own*size)

# ---------------------------------------------------------------- the keyboard

# Whatever is being written on moves up with everything on its layer, clear of the keys.
func clear_keyboard():
	var writing := get_viewport().gui_get_focus_owner()
	var tall := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	var up_ := 0.0
	var on: CanvasLayer
	if tall>0 and writing is LineEdit:
		on = writing.get_canvas_layer_node()
		var room := get_viewport().get_visible_rect().size
		var foot: float = (writing.get_global_transform()*Rect2(Vector2.ZERO,writing.size)).end.y
		up_ = lift(foot,room.y-tall*room.y/maxf(1,DisplayServer.screen_get_size().y))
	if is_instance_valid(_shifted) and _shifted!=on:
		_shifted.offset.y = 0
	_shifted = on
	if on:
		on.offset.y = -up_
	get_viewport().canvas_transform.origin.y = -up_ if up_>0 and not on else 0.0

static func lift(foot: float,keys: float) -> float:
	return maxf(0,foot+14-keys)

# ---------------------------------------------------------------- the stick

class Ring extends Control:
	var touch
	func _draw():
		for finger in touch.fingers.values():
			if finger.does=="ground":
				stick(finger,touch.throw_(),PAPER)
			elif finger.does=="aim" and touch.apart and touch.aims():
				stick(finger,touch.throw_(DRAW),GOLD)

	func stick(finger: Dictionary,reach: float,tint: Color):
		# Hardly seen for a tap.
		var seen := clampf((Time.get_ticks_msec()-finger.since)/150.0,0,1)
		draw_circle(finger.from,reach,Color(0,0,0,.14*seen))
		draw_arc(finger.from,reach,0,TAU,64,Color(tint,.5*seen),2.5,true)
		var knob: Vector2 = finger.from+(finger.at-finger.from).limit_length(reach)
		var wide_: float = touch.throw_()*.42
		draw_circle(knob,wide_,Color(tint,.42*seen))
		draw_arc(knob,wide_,0,TAU,40,Color(0,0,0,.3*seen),1.5,true)
