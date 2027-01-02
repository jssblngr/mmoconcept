extends "res://vellum.gd"

# Twelve ways to show how you feel (emotes.gd), in a panel of their own at the lower left. T
# opens and closes it, and so does its button beside Chat and Activity (tidings.gd), right
# above which it stands. What is said goes on above it, so neither covers the other. It stays
# until it is closed, and can be clicked at a run. It takes nothing away from the bar, which
# goes on having the numbers.
#
# For whoever is in a hurry: hold T and press a number, with Shift for the lower row. The
# panel is there for as long as T is held, to read them off, and goes again after.

const Emotes = preload("res://emotes.gd")
const WIDE := 58.0
const HIGH := 50.0
const GAP := 4.0
const EDGE := 11.0
const HEAD := 30.0
const LEAST := 3             # so many in a row when the windows at the right leave no more
var coast
var open := false
var held := false            # T is down
var used := false            # and a number has been pressed meanwhile
var was := false             # whether it stood open before that
var across := Emotes.ROW
var hover := -1              # the one the pointer is on, 0 for the cross
var face := []               # what was drawn last

func build(owner_coast):
	coast = owner_coast
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): hover = -1)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hide()
	fit()
	var lower = coast.hud.tidings
	lower.add_child(self)
	lower.move_child(self,lower.tabs.get_index())

func fit():
	custom_minimum_size = Vector2(inset()+2*EDGE+across*(WIDE+GAP)-GAP,HEAD+Emotes.ALL.size()/across*(HIGH+GAP)-GAP+EDGE)
	size = custom_minimum_size

func possible() -> bool:
	return not coast.voyage and not coast.surveying and (not coast.net or coast.net.online)

func put(on: bool):
	open = on and possible()
	visible = open
	hover = -1
	face = []
	coast.hud.tidings.redraw()

func turn():
	put(not open)

# T goes down, or up again. By itself it opens the panel or closes it.
func hold(down: bool):
	if down:
		held = true
		used = false
		was = open
		put(true)
	elif held:
		held = false
		put(was if used else not was)

# A number while T is held, from 1.
func number(n: int,lower: bool):
	used = true
	if n>=1 and n<=Emotes.ROW:
		use(n+(Emotes.ROW if lower else 0))

func use(n: int,aimed:=true):
	coast.feelings.show(n,whom(),aimed)

func _notification(what):
	# Whoever goes to another window lets go of it there.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		hold(false)

func _process(_dt):
	# Or begins to type.
	if held and coast.net and coast.net.lobby.input.visible:
		hold(false)
	visible = open and possible()
	if not visible:
		return
	var many: int = Emotes.ROW if coast.hud.tidings.wide>=2*EDGE+Emotes.ROW*(WIDE+GAP)-GAP else LEAST
	if many!=across:
		across = many
		fit()
	var now := [across,hover,whom(),doing(),held]
	for n in Emotes.ALL.size():
		now.append(coast.feelings.refusal(n+1)==null)
	if now!=face:
		face = now
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover>=0 else Control.CURSOR_ARROW
		queue_redraw()

# What a phone's camera takes of it at the left (tidings.gd for_fingers).
func inset() -> float:
	return coast.hud.tidings.inset

# Whoever they have chosen (shared.gd select), if they are near enough.
func whom() -> String:
	return coast.net.selected if coast.net and coast.feelings.near(coast.net.selected) else ""

# What they go on with now, to be put an end to.
func doing() -> int:
	return coast.hero.mood.stays if coast.hero.mood else 0

# ---------------------------------------------------------------- the pointer

# Each stands below its other half, however many there are in a row.
func spot(n: int) -> Rect2:
	var i := (n-1)%Emotes.ROW
	var row := i/across*2+(n-1)/Emotes.ROW
	return Rect2(inset()+EDGE+i%across*(WIDE+GAP),HEAD+row*(HIGH+GAP),WIDE,HIGH)

func cross() -> Rect2:
	return Rect2(size.x-28,4,22,22)

func at(point: Vector2) -> int:
	if cross().has_point(point):
		return 0
	for n in range(1,Emotes.ALL.size()+1):
		if spot(n).has_point(point):
			return n
	return -1

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = at(event.position)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed:
			return
		var n := at(event.position)
		if n==0:
			put(false)
		elif n>0:
			# The pointer is down here, so it doesn't say where to point.
			use(n,false)

func _get_tooltip(point: Vector2) -> String:
	var n := at(point)
	if n<0:
		return ""
	if n==0:
		return "Close  ·  T"
	var one: Dictionary = Emotes.ALL[n-1]
	return one.me.left(1).to_upper()+one.me.substr(1)+"  ·  "+called(n)+("\nOr type /"+one.id if coast.net else "")

static func called(n: int) -> String:
	return ("T + Shift + " if n>Emotes.ROW else "T + ")+str((n-1)%Emotes.ROW+1)

# ---------------------------------------------------------------- drawing

func _draw():
	frame(Rect2(Vector2.ZERO,size),Color("10241fea"),Color("c89f60"))
	var to := whom()
	words("Emotes",Vector2(inset()+EDGE+2,20),70,15,GOLD)
	if across==Emotes.ROW:
		words("for "+to if to else "for whoever is near" if coast.net else "",Vector2(inset()+EDGE+62,20),140,13,PAPER if to else MUTED)
		if not coast.touch:
			words("Hold T, press a number",Vector2(size.x-194,20),160,12,GOLD if held else MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	glyph("close",cross().get_center(),15,GOLD if hover==0 else PAPER)
	for n in range(1,Emotes.ALL.size()+1):
		var one: Dictionary = Emotes.ALL[n-1]
		var rect := spot(n)
		var on := n==doing()
		var able: bool = coast.feelings.refusal(n)==null
		frame(rect,Color("354334") if on else Color("2b3f35") if n==hover else Color("152724ef"),GOLD if on or n==hover else Color("a98d58"))
		glyph("emote_"+one.id,rect.position+Vector2(WIDE*.5+(0 if coast.touch else 4),20),29,Color(PAPER if on or n==hover else Color("ead9a8"),1.0 if able else .35))
		if not coast.touch:
			words(("⇧" if n>Emotes.ROW else "")+str((n-1)%Emotes.ROW+1),rect.position+Vector2(5,13),24,11,GOLD if held else MUTED)
		words(one.title,rect.position+Vector2(0,HIGH-6),WIDE,11,PAPER if able else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
