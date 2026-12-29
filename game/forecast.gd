# 0.59, solo play, from the development panel. Any month, any sky, snow by the foot and frozen lakes at
# once, for looking at the weather without waiting weeks for it. Like the list of places
# it is never built in shared play, where the server has the only say. What is
# chosen here lasts until the game is closed and is never saved.
extends "res://vellum.gd"

const Clock = preload("res://clock.gd")
const WIDE := 860
const TALL := 462
const LEFT := 22
const NAMES := 96            # room for what a row is called
const HARD := -8.0           # degrees: a winter in which even Talon Bend freezes

var coast
var choices := {}            # Rect2 -> what a click there does
var hover := Vector2.ZERO
var _again := 0.0

func _ready():
	size = Vector2(WIDE,TALL)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	mouse_exited.connect(func(): hover = Vector2.ZERO; queue_redraw())
	hide()

func toggle():
	visible = not visible
	queue_redraw()

func _process(dt: float):
	_again -= dt
	if visible and _again<=0:
		_again = .5
		queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				choices[rect].call()
				queue_redraw()
				return

# ------------------------------------------------------------ what it can do

func month(which: int):
	coast.clock.go_to(which)
	coast.weather.follow(coast.clock)

func sky(which: String):
	coast.weather.held = which
	coast.weather.follow(coast.clock)
	coast.weather.tell(coast.weather.day)
	coast.weather.soak()

func snow(deep: float):
	coast.weather.lay(deep)

# As it comes, or a winter so hard that every lake can be walked on.
func cold(hard: bool):
	coast.weather.shift = HARD if hard else 0.0
	if hard and Clock.season(coast.clock.day)!="winter":
		coast.clock.go_to(Clock.month_named("winter"))
	coast.weather.follow(coast.clock)
	coast.weather.still_waters()

# Every lake frozen, and about to go: it groans at once, cracks a minute later
# and lets go a little over two minutes from now.
func break_up():
	coast.weather.shift = 0.0
	coast.weather.follow(coast.clock)
	coast.weather.break_up(.5)

func hour(to: float):
	coast.clock.skip(fposmod(to-coast.clock.hour,24.0))
	coast.weather.follow(coast.clock)

# Within the month that is chosen, at the same hour.
func moon(age: float):
	coast.clock.skip((age-floorf(fposmod(coast.clock.day,Clock.MONTH)))*24.0)
	coast.weather.follow(coast.clock)

func go(title_: String,at: Vector2):
	hide()
	coast.go_see(title_,at)

# The first midnight of the month, clear and with no moon, where the hills fall
# away to the north. The development panel moves the night on by an hour, or back.
func stars():
	sky("clear")
	coast.clock.skip(-fposmod(coast.clock.day,Clock.MONTH)*24.0)
	coast.weather.follow(coast.clock)
	go("The stars from the North Moor",Vector2(2126,6798))

# ------------------------------------------------------------ on the page

func row(name_: String,y: float,items: Array,each: float):
	words(name_,Vector2(LEFT,y+19),NAMES,14,GOLD)
	var x := LEFT+NAMES
	for item in items:
		var rect := Rect2(x,y,each-6,29)
		var over := rect.has_point(hover)
		var on: bool = item.size()>2 and item[2]
		choices[rect] = item[1]
		frame(rect,Color("4a5a34") if on else Color("384934") if over else Color("1d332e"),GOLD if over or on else Color("796844"))
		# A long name is written smaller rather than cut off.
		var fits := 13
		while fits>10 and measure(item[0],fits)>rect.size.x-8:
			fits -= 1
		words(item[0],Vector2(rect.position.x,y+19),rect.size.x,fits,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		x += each

func _draw():
	choices.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	frame(Rect2(6,6,size.x-12,size.y-12),Color.TRANSPARENT,Color("615638"))
	title("Seasons and weather",38,22,GOLD,0,WIDE)
	title("Solo play only   ·   Esc to close   ·   nothing here is saved",59,13,MUTED,0,WIDE)
	if not coast or not coast.weather.running:
		return
	var weather = coast.weather
	var clock = coast.clock
	var y := 78.0
	var told: String = weather.describe(Clock.SIGNS[Clock.month_of(weather.day)].name)
	var cut := told.find(" · snow")
	title(told.left(cut),int(y)+6,14,PAPER,0,WIDE)
	var p: Vector2 = coast.motion.point
	var here: float = coast.motion.map.height(p)
	title("%s   ·   where you stand %d°, %d cm of snow" % [told.substr(cut+3),roundi(weather.warmth_at(p,here)),roundi(weather.snow_at(p,here))],int(y)+26,14,PAPER,0,WIDE)
	y += 44
	var now := Clock.month_of(clock.day)
	var signs := Clock.SIGNS.size()
	var each := float(WIDE-LEFT*2-NAMES)/(signs/2.0)
	for half in 2:
		var items := []
		for i in range(half*signs/2,(half+1)*signs/2):
			items.append(["%s · %s" % [Clock.SIGNS[i].name.trim_prefix("The "),Clock.SEASONS[int(float(i)/signs*4)]],month.bind(i),i==now])
		row("Month" if half==0 else "",y,items,each)
		y += 34
	y += 8
	each = float(WIDE-LEFT*2-NAMES)/7
	row("Sky",y,[["As it comes",sky.bind(""),weather.held==""],["Clear",sky.bind("clear"),weather.held=="clear"],["Fair",sky.bind("fair"),weather.held=="fair"],
		["Cloudy",sky.bind("cloudy"),weather.held=="cloudy"],["Drizzle",sky.bind("drizzle"),weather.held=="drizzle"],["Storm",sky.bind("storm"),weather.held=="storm"],["Thunder",sky.bind("thunder"),weather.held=="thunder"]],each)
	y += 42
	each = float(WIDE-LEFT*2-NAMES)/4
	row("Snow lying",y,[["Sweep it away",snow.bind(0.0)],["10 cm",snow.bind(10.0)],["30 cm",snow.bind(30.0)],["60 cm",snow.bind(60.0)]],each)
	y += 42
	row("Cold",y,[["As it comes",cold.bind(false),weather.shift==0],["Freeze every lake",cold.bind(true),weather.shift==HARD],["Break up the ice",break_up]],each)
	y += 42
	each = float(WIDE-LEFT*2-NAMES)/6
	row("Hour",y,[["Dawn",hour.bind(6.2)],["Noon",hour.bind(12.0)],["Late day",hour.bind(17.5)],["Midnight",hour.bind(0.0)],["New moon",moon.bind(Clock.NEW)],["Full moon",moon.bind(Clock.FULL)]],each)
	y += 42
	each = float(WIDE-LEFT*2-NAMES)/5
	row("Go and see",y,[["Under the stars",stars],["{0}".format([names("cedarhearth")]),go.bind("Cedarhearth",Vector2(3860,6712))],
		["Lake shore",go.bind("The shore of Talon Bend",Vector2(5400,6179))],["The bridge",go.bind("Saint Jonn’s Bridge",Vector2(3090,5176))],["A steep hill",go.bind("A steep hill",Vector2(4654,6430))]],each)
	y += 44
	title("Snow lies only north of the bridge. The lakes from Crosswind north freeze for a while each winter,",int(y)+8,13,MUTED,0,WIDE)
	title("but lie beyond the edge of the world for now. Under the stars goes to this month’s first midnight.",int(y)+26,13,MUTED,0,WIDE)

static func names(key: String) -> String:
	return str(preload("res://content.gd").names().places.get(key,key.capitalize()))
