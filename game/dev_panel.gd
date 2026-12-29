extends "res://vellum.gd"

# The development panel (Shift+F12): one place for what used to be some thirty keys.
# What stands on it, and what it does, is in dev_list.gd, which also says who gets
# which list. Where the list is empty, as on every server people play on, it never
# opens. It stands where the System window does and takes turns with it and the
# other pages. It stops nobody: whoever is running runs on.

const List = preload("res://dev_list.gd")
const WIDE := 560.0         # leaves whoever tries on a look in sight, beside it
const LEFT := 18.0
const GAP := 24.0
const COLUMN := (WIDE-2*LEFT-GAP)*.5
const TOP := 72.0
const ROW := 31.0
const KEPT := "Kept in your save for good. The rest goes when you quit, except where you stand."
const HELD := "Kept by the server with your traveler."
const FOOT := 88.0           # room below for what is pointed at, and the mark
const CLOSE := Rect2(WIDE-40,8,32,32)
var coast
var controls := {}           # rect -> what is there: an item's id, or "yes" and "no"
var hover := Vector2(-1,-1)
var asking := ""             # the item that wants to be told twice

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(WIDE,400)
	position = Vector2(position.x-WIDE-20,20)
	mouse_exited.connect(func(): hover = Vector2(-1,-1))
	hide()

func toggle():
	if visible:
		hide()
		return
	var list := List.of(coast)
	if list.is_empty():
		return
	coast.make_way()
	asking = ""
	controls.clear()
	size.y = tall(list)
	hover = get_local_mouse_position()
	show()
	queue_redraw()

static func tall(list: Array) -> float:
	return TOP+list.map(func(column): return column.reduce(func(sum,group): return sum+29+ROW*group[1].size(),0.0)).max()+FOOT

# What is on it changes with the world, and by keys. It goes when there is nothing
# to show any more, and when somebody sits down at the ship's mirror.
func _process(_dt):
	if not visible:
		return
	if List.of(coast).is_empty() or coast.voyage and coast.voyage.mirror.visible:
		hide()
		return
	queue_redraw()

func find(id: String) -> Dictionary:
	for column in List.of(coast):
		for group in column:
			for row in group[1]:
				for item in row:
					if item.id==id:
						return item
	return {}

# Does it, as a press on its button would. False if there is no such thing on their
# list or it can't be done now. What asks first is not done until sure() is called.
func use(id: String) -> bool:
	var item := find(id)
	asking = ""
	if item.is_empty() or item.no:
		return false
	if item.asks:
		asking = id
		return true
	item.run.call()
	return true

func sure() -> bool:
	var item := find(asking) if asking else {}
	asking = ""
	if item.is_empty() or item.no:
		return false
	hide()
	item.run.call()
	return true

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		var live: bool = CLOSE.has_point(hover) or controls.keys().any(func(r): return r.has_point(hover))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_ARROW
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if CLOSE.has_point(event.position):
		hide()
		return
	for rect in controls:
		if rect.has_point(event.position):
			match controls[rect]:
				"yes": sure()
				"no": asking = ""
				_: use(controls[rect])
			return

# ---------------------------------------------------------------- drawing

func _draw():
	if not coast:
		return
	controls.clear()
	var list := List.of(coast)
	if list.is_empty():
		return
	size.y = tall(list)
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	words("Development",Vector2(LEFT,31),200,17,GOLD)
	words("Shift + F12 or Esc closes",Vector2(WIDE-300,30),250,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_line(Vector2(10,44),Vector2(WIDE-10,44),Color("615638"),1)
	var over := {}
	for c in list.size():
		var x := LEFT+(COLUMN+GAP)*c
		var y := TOP
		for group in list[c]:
			caption(group[0],x,y,COLUMN)
			y += 7
			for row in group[1]:
				var wide: float = (COLUMN-6*(row.size()-1))/row.size()
				for i in row.size():
					var rect := Rect2(x+(wide+6)*i,y,wide,ROW-4)
					show_item(row[i],rect)
					if rect.has_point(hover):
						over = row[i]
				y += ROW
			y += 22
	draw_foot(over)

func show_item(item: Dictionary,rect: Rect2):
	controls[rect] = item.id
	var hot := rect.has_point(hover)
	if item.no:
		frame(rect,DARK,Color("4d4836"))
	elif item.on or asking==item.id:
		frame(rect,Color("354334"),GOLD)
	else:
		frame(rect,Color("3b4f3b") if hot else Color("203630"),GOLD if hot else Color("a98d58"))
	# A long name is written smaller rather than cut off, and leaves room for the mark.
	var fits := 14
	var room := rect.size.x-(30 if item.kept else 10)
	while fits>10 and measure(item.label,fits)>room:
		fits -= 1
	words(item.label,Vector2(rect.position.x,rect.get_center().y+5),rect.size.x,fits,Color("8a8570") if item.no else GOLD if item.on else PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	if item.kept:
		mark(Vector2(rect.end.x-10,rect.get_center().y),item.no!="")

func mark(at: Vector2,dull:=false):
	draw_circle(at,3.5,Color("7a6236") if dull else Color("dfa343"))

func draw_foot(over: Dictionary):
	var y := size.y-FOOT+4
	draw_line(Vector2(10,y),Vector2(WIDE-10,y),Color("615638"),1)
	var across := WIDE-2*LEFT
	if asking:
		passage(find(asking).asks,Vector2(LEFT,y+22),across-220,14,PAPER,3)
		for pair in [["no","Keep them",Vector2(WIDE-LEFT-206,y+26)],["yes","Erase",Vector2(WIDE-LEFT-100,y+26)]]:
			var rect := Rect2(pair[2],Vector2(100,30))
			controls[rect] = pair[0]
			press(rect,pair[1],rect.has_point(hover))
		return
	if over:
		passage(over.does+(" "+over.no if over.no else ""),Vector2(LEFT,y+21),across,14,PAPER,2)
	else:
		words("Point at one to read what it does.",Vector2(LEFT,y+21),across,14,MUTED)
	mark(Vector2(LEFT+4,size.y-18))
	words(HELD if coast.net else KEPT,Vector2(LEFT+14,size.y-13),across-14,13,MUTED)
