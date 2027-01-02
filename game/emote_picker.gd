extends "res://vellum.gd"

# Twelve ways to show how you feel (emotes.gd), on T. They stand where the bar is, which
# is away for as long, so the same six keys do them: 1 to 6 the upper row, and with Shift
# the lower. One of them, T again, Esc or a click to steer, and the bar is back. So it is
# when a blow falls.

const Emotes = preload("res://emotes.gd")
const WIDE := 56.0           # no more, or they get to the buttons on the right (dock.gd)
const HIGH := 50.0
const GAP := 5.0
const HEAD := 24.0           # for whom it is, above them
const TALL := HEAD+2*HIGH+GAP
const LIFT := TALL-44.0      # how far what is written above the bar moves up for it (orders.gd)
var coast
var open := false
var hover := -1
var face := []               # what was drawn last

func build(owner_coast):
	coast = owner_coast
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	var wide := Emotes.ROW*(WIDE+GAP)-GAP
	offset_left = -wide*.5
	offset_right = wide*.5
	offset_top = -20-TALL
	offset_bottom = -20
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hover = -1)
	hide()

func possible() -> bool:
	return not coast.voyage and not coast.surveying and not coast.talk.visible and not coast.system.visible and (not coast.net or coast.net.online) and coast.fight.player.health>0

func turn():
	put(not open)

func put(on: bool):
	on = on and possible()
	if on==open:
		return
	open = on
	visible = on
	hover = -1
	face = []
	coast.orders.make_room()

func _process(_dt):
	if not open:
		return
	if not possible() or Emotes.broken(coast.fight.player) or coast.fight.archery and coast.fight.archery.aiming:
		put(false)
		return
	var now := [hover,whom(),doing()]
	for n in Emotes.ALL.size():
		now.append(coast.feelings.refusal(n+1)==null)
	if now!=face:
		face = now
		queue_redraw()

# Whoever they have chosen (shared.gd select), if they are near enough.
func whom() -> String:
	return coast.net.selected if coast.net and coast.feelings.near(coast.net.selected) else ""

# What they go on with now, to be put an end to.
func doing() -> int:
	return coast.hero.mood.stays if coast.hero.mood else 0

# A number has been pressed, from 1.
func number(n: int,lower: bool):
	if n>=1 and n<=Emotes.ROW:
		use(n+(Emotes.ROW if lower else 0))

func use(n: int,aimed:=true):
	if coast.feelings.show(n,whom(),aimed):
		put(false)

# ---------------------------------------------------------------- the pointer

func spot(n: int) -> Rect2:
	return Rect2((n-1)%Emotes.ROW*(WIDE+GAP),HEAD+(n-1)/Emotes.ROW*(HIGH+GAP),WIDE,HIGH)

func at(point: Vector2) -> int:
	for n in range(1,Emotes.ALL.size()+1):
		if spot(n).has_point(point):
			return n
	return -1

func _has_point(point: Vector2) -> bool:
	return open and at(point)>0

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = at(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed and at(event.position)>0:
			# The pointer is down here, so it doesn't say where to point.
			use(at(event.position),false)

func _get_tooltip(point: Vector2) -> String:
	var n := at(point)
	if n<1:
		return ""
	var one: Dictionary = Emotes.ALL[n-1]
	return one.me.left(1).to_upper()+one.me.substr(1)+"  ·  "+called(n)+("\nOr type /"+one.id if coast.net else "")

static func called(n: int) -> String:
	return ("Shift + " if n>Emotes.ROW else "")+str((n-1)%Emotes.ROW+1)

# ---------------------------------------------------------------- drawing

func _draw():
	var to := whom()
	var line := "For "+to if to else "For whoever is near" if coast.net else "How do you feel?"
	var broad := measure(line,13)+24
	frame(Rect2((size.x-broad)*.5,0,broad,HEAD-5),Color("152724ef"),Color("a98d58"))
	words(line,Vector2(0,14),size.x,13,GOLD if to else PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	for n in range(1,Emotes.ALL.size()+1):
		var one: Dictionary = Emotes.ALL[n-1]
		var rect := spot(n)
		var on := n==doing()
		var able: bool = coast.feelings.refusal(n)==null
		frame(rect,Color("354334") if on else Color("2b3f35") if n==hover else Color("152724ef"),GOLD if on or n==hover else Color("a98d58"))
		glyph("emote_"+one.id,rect.position+Vector2(WIDE*.5+4,20),29,Color(PAPER if on or n==hover else Color("ead9a8"),1.0 if able else .35))
		words(("⇧" if n>Emotes.ROW else "")+str((n-1)%Emotes.ROW+1),rect.position+Vector2(5,13),24,11,PAPER if on else MUTED)
		words(one.title,rect.position+Vector2(0,HIGH-6),WIDE,11,PAPER if able else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
