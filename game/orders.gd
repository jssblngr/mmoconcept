extends "res://vellum.gd"

# What whoever walks with you is to do (0.102): a small row above the bar, on the keys
# after it, 7 to 0. It is there while somebody does walk with you. It shows and asks.
# The server says who they are, what they are at and which orders they know
# (protocol.gd S_ORDERS), and decides everything. So far that is a friend's lucid
# (server/lucid.gd). For anything else that follows, one day, it needs no more than a
# line in KNOWN for every order that isn't there yet.

const KNOWN := {
	"free":{"title":"As they see fit","picture":"Fighter","tint":"d8d4c4","note":"They follow you, fight whatever is after you, and mend."},
	"close":{"title":"Stay close","picture":"Traveller","tint":"9fd0a4","note":"Right behind you, and not a blow struck. A Healer still mends."},
	"wait":{"title":"Wait here","picture":"class_anchor","tint":"9cc4e8","note":"They stand where they are, and only defend themselves. If you go far, they come after you."},
	"lead":{"title":"Lead them","picture":"sense","tint":"c6d6f5","note":"You steer them for a short while, and stand still with your eyes closed. A blow opens them."},
}
const KEYS := ["7","8","9","0"]
const ACROSS := 32.0
const GAP := 5.0
const EDGE := 7.0
const LIFT := 52.0           # how far what is written above the bar moves up for it
const NAME := 120.0          # the most room for a name
var coast
var followers := []          # as the server told
var heard_at := 0            # msec, when it did
var hover := -1
var struck := -1
var fading := 0.0
var going := false           # they were on their way when they began to lead
var lean := 0.0              # how far the view has gone over to whoever is led
var there := Vector3.ZERO    # where that one is, or was last
var face := []
var apart := false           # in a corner of its own on a phone, with the name over it (touch.gd)
var above := {}              # what is written above the bar -> where it belongs

func build(owner_coast):
	coast = owner_coast
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_top = -76-EDGE-ACROSS
	offset_bottom = -76+EDGE
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hover = -1)
	hide()

# Whatever stands above the bar makes room for it.
func over(control: Control):
	above[control] = [control.offset_top,control.offset_bottom]

func showing() -> bool:
	return not followers.is_empty() and coast.bar.showing() and not coast.system.visible

# ---------------------------------------------------------------- what the server says

func hear(rows: Array):
	var led := leading()
	followers = rows
	heard_at = Time.get_ticks_msec()
	if leading()==led:
		return
	if led:
		# Nobody sets off by themselves with their eyes just open.
		coast.stop()
	else:
		coast.steer(going)
	going = false

func since() -> float:
	return (Time.get_ticks_msec()-heard_at)/1000.0

# The one they lead, as told: a row of S_ORDERS, or nothing.
func hand_in_hand() -> Array:
	for one in followers:
		if one[3]>0:
			return one
	return []

# How pale one of them has become, 0 to 1: their friend is awake, and they will go.
func pale(one: Array) -> float:
	return clampf(1-(one[6]-since())/maxf(1,one[7]),0,1) if one[6]>=0 else 0.0

func leading() -> bool:
	return not hand_in_hand().is_empty()

func known() -> Array:
	return followers[0][5].filter(func(id): return KNOWN.has(id)) if followers else []

# Seconds left of leading, and until it can be done again.
func left() -> float:
	return maxf(0,hand_in_hand()[3]-since()) if leading() else 0.0

func rest() -> float:
	return 0.0 if leading() else maxf(0,followers.reduce(func(most,one): return maxf(most,one[4]),0.0)-since())

# ---------------------------------------------------------------- telling them

# A number has been pressed, 7 to 9 or 0.
func number(n: int):
	var i := KEYS.find(str(n))
	if i>=0 and i<known().size() and showing():
		use(i)

func use(i: int):
	struck = i
	fading = .16
	ask(known()[i])

func ask(id: String):
	if id=="lead":
		if leading():
			return let_go()
		if coast.fight.player.health>0 and rest()<=0 and not coast.stage.at_it:
			going = coast.following
			coast.stop()
	coast.net.send_json(["order",id])

# Whoever they lead goes back to what they were told before.
func let_go():
	if leading():
		coast.net.send_json(["order",hand_in_hand()[2]])

# ---------------------------------------------------------------- the view

# Where the view is: with themselves, or over there with whoever they lead.
func view(own: Vector3) -> Vector3:
	return own if lean<=0 else own.lerp(there,smoothstep(0,1,lean))

func _process(dt):
	for one in followers:
		if coast.net.others.has(one[0]):
			coast.net.others[one[0]].fade(pale(one))
	var one := hand_in_hand()
	if one and coast.net.others.has(one[0]):
		there = coast.net.others[one[0]].get_global_transform_interpolated().origin
		lean = minf(1,lean+dt*2.5)
	else:
		lean = maxf(0,lean-dt*2.5)
	var shows := showing()
	if shows!=visible:
		visible = shows
		for control in above:
			control.offset_top = above[control][0]-(LIFT if shows and not apart else 0.0)
			control.offset_bottom = above[control][1]-(LIFT if shows and not apart else 0.0)
	if not shows:
		return
	fading = maxf(0,fading-dt)
	var now := [hover,struck if fading>0 else -1,followers,ceili(left()*4),ceili(rest()*4)]
	if now!=face:
		face = now
		if not apart:
			var wide := across()
			offset_left = -wide*.5
			offset_right = wide*.5
		queue_redraw()

# ---------------------------------------------------------------- the pointer

func called() -> String:
	return " · ".join(followers.map(func(one): return one[1]))

func named() -> float:
	return -8.0 if apart else minf(NAME,measure(called(),13))

# How much room the name takes over the row, where it is there.
func over_it() -> float:
	return 17.0 if apart else 0.0

func across() -> float:
	return EDGE*2+named()+8+known().size()*(ACROSS+GAP)-GAP

func spot(i: int) -> Rect2:
	return Rect2(EDGE+named()+8+i*(ACROSS+GAP),EDGE+over_it(),ACROSS,ACROSS)

func at(point: Vector2) -> int:
	for i in known().size():
		if spot(i).has_point(point):
			return i
	return -1

func _has_point(point: Vector2) -> bool:
	return at(point)>=0

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = at(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and at(event.position)>=0:
			use(at(event.position))

func _get_tooltip(point: Vector2) -> String:
	var i := at(point)
	if i<0:
		return ""
	var id: String = known()[i]
	return KNOWN[id].title+"  ·  "+KEYS[i]+"\n"+KNOWN[id].note+("\nThe same again, or Esc, and you are back." if id=="lead" else "")

# ---------------------------------------------------------------- drawing

func _draw():
	if followers.is_empty():
		return
	frame(Rect2(Vector2.ZERO,size),Color("152724d8"),Color("a98d5899"))
	if apart:
		snug(called(),Vector2(EDGE,EDGE+11),size.x-EDGE*2,11,Color("c6d6f5"))
	else:
		snug(called(),Vector2(EDGE,EDGE+ACROSS*.5+5),named()+1,13,Color("c6d6f5"))
	var at_ := "lead" if leading() else str(followers[0][2])
	var list := known()
	for i in list.size():
		var rect := spot(i)
		var id: String = list[i]
		var on := id==at_
		var now := i==struck and fading>0
		var wait := rest() if id=="lead" else 0.0
		frame(rect,Color("4d6048") if now else Color("354334") if on else Color("2b3f35") if i==hover else Color("152724ef"),GOLD if on or now or i==hover else Color("a98d58"))
		# In the middle, but for the room a key's number takes.
		glyph(KNOWN[id].picture,rect.get_center()+(Vector2.ZERO if coast.touch else Vector2(2,2)),22,Color(Color(KNOWN[id].tint),.35 if wait>0 else 1.0))
		if not coast.touch:
			words(KEYS[i],rect.position+Vector2(4,11),14,10,PAPER if on else MUTED)
		if on and id!="lead":
			draw_rect(Rect2(rect.position+Vector2(6,ACROSS-3),Vector2(ACROSS-12,2)),GOLD)
		var part := left()/maxf(.1,longest(3)) if on and id=="lead" else 1-wait/maxf(.1,longest(4)) if wait>0 else 0.0
		if part>0:
			draw_rect(Rect2(rect.position+Vector2(4,ACROSS-4),Vector2((ACROSS-8)*clampf(part,0,1),3)),GOLD if on else MUTED)

# What was last told of how long it takes: the measure of the little line.
func longest(which: int) -> float:
	return followers.reduce(func(most,one): return maxf(most,one[which]),0.0)
