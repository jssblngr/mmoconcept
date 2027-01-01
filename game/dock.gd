extends "res://vellum.gd"

# Lower right (0.47): one button for each page of the traveller's windows and
# one for the System window (system.gd), with their keys. Those of one window stand
# close together (0.109, windows.gd). Small marks say when a page is worth opening.

signal open(page: String)
const Pages = preload("res://satchel.gd")
const KeyItems = preload("res://key_items.gd")
const ACROSS := 46.0
const GAP := 4.0
const APART := 12.0          # between those of two windows
var coast
var hover := -1

func build(owner_coast):
	coast = owner_coast
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fit()
	mouse_exited.connect(func(): hover = -1; queue_redraw())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func fit():
	offset_left = -20-spot(pages().size()-1).end.x
	offset_right = -20
	offset_top = -20-ACROSS
	offset_bottom = -20

func pages() -> Array:
	# Aboard ship (voyage/voyage.gd) there is only the System window to open.
	return groups().reduce(func(list,group): return list+group,[])

# As they stand together: one row for each window.
func groups() -> Array:
	return [["system"]] if coast.voyage else coast.windows.all.map(func(window): return window.tabs()).filter(func(tabs): return not tabs.is_empty())+[["system"]]

func key(page: String) -> String:
	return "Esc" if page=="system" else Pages.KEYS[page]

func showing(page: String) -> bool:
	return coast.system.visible if page=="system" else coast.windows.showing(page)

func spot(i: int) -> Rect2:
	var x := i*(ACROSS+GAP)
	var before := 0
	for group in groups():
		before += group.size()
		if i<before:
			break
		x += APART-GAP
	return Rect2(x,0,ACROSS,ACROSS)

func at(point: Vector2) -> int:
	for i in pages().size():
		if spot(i).has_point(point):
			return i
	return -1

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = at(event.position)
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and at(event.position)>=0:
		open.emit(pages()[at(event.position)])
		accept_event()

func _get_tooltip(point: Vector2) -> String:
	var i := at(point)
	if i<0:
		return ""
	var page: String = pages()[i]
	var line: String = ("System" if page=="system" else Pages.TABS[page])+"  ·  "+key(page)
	match page:
		"satchel": line += "\n%d of %d spaces" % [coast.book.used(),coast.book.spaces()]
		"keys":
			var names: Array = (KeyItems.carried(coast.book)+KeyItems.tools(coast.book)).map(func(one): return one.title)
			line += "\n"+("\n".join(names) if names else "Nothing in your pocket")
		"ledger": line += "\n"+(coast.book.Training.title(coast.book.exhausted)+" materials exhausted" if coast.book.exhausted else "Training "+coast.book.Training.title(coast.book.focus) if coast.book.focus else "Choose training")
		"map": line += "\n"+coast.whereabouts()
		"travelers": line += "\n%d friends here" % friends()
		"system": line += "\nSettings and keys"
	return line

func friends() -> int:
	if not coast.net:
		return 0
	var here: Array = coast.net.shares.names
	return coast.net.shares.get("friends",[]).filter(func(who): return who in here).size()

func _draw():
	var list := pages()
	for i in list.size():
		var rect := spot(i)
		var on: bool = showing(list[i])
		frame(rect,Color("354334") if on else Color("2b3f35") if i==hover else Color("152724ef"),GOLD if on or i==hover else Color("a98d58"))
		# The cog makes room for its longer key.
		glyph(list[i],rect.get_center()+(Vector2(3,5) if list[i]=="system" else Vector2(0,-1)),23 if list[i]=="system" else 26,GOLD if on else PAPER)
		words(key(list[i]),rect.position+Vector2(5,14),24,11,MUTED)
		match list[i]:
			"satchel":
				var share: float = float(coast.book.used())/coast.book.spaces()
				var bar := Rect2(rect.position+Vector2(8,ACROSS-8),Vector2(ACROSS-16,3))
				draw_rect(bar,Color("0a1312"))
				draw_rect(Rect2(bar.position,Vector2(bar.size.x*minf(1,share),3)),Color("dfa343") if share>=1 else Color("6f9a72"))
			"keys":
				if KeyItems.count(coast.book)>0:
					badge(rect,str(KeyItems.count(coast.book)))
			"ledger":
				if coast.book.exhausted:
					badge(rect,"!")
			"map":
				if coast.windows.chart.atlas.fresh():
					badge(rect,"!")
			"travelers":
				if friends()>0:
					badge(rect,str(friends()))

func badge(rect: Rect2,mark: String):
	var centre := Vector2(rect.end.x-10,rect.position.y+10)
	draw_circle(centre,8,Color("c8743a"))
	words(mark,Vector2(centre.x-8,centre.y+4),16,11,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
