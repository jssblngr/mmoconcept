extends Control

signal changed
signal dismissed
const Wardrobe = preload("res://wardrobe.gd")
const GOLD := Color("d6ae64")
const PAPER := Color("fff1cc")
const INK := Color("10201efa")
const DARK := Color("0b1414")
const MUTED := Color("bcb599")
const ACTION := Rect2(21,513,306,37)
var book
var selected := "ember"
var worn := true
var mirror := SubViewport.new()
var actor := preload("res://traveler.gd").new()
var state := preload("res://player.gd").new()
var slots := {}
var hover := Vector2(-1,-1)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	size = Vector2(348,610)
	position -= Vector2(372,305)
	hide()
	mirror.size = Vector2i(320,438)
	mirror.own_world_3d = true
	mirror.transparent_bg = true
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mirror)
	mirror.add_child(actor)
	actor.rotation.y = 2.7
	var camera := Camera3D.new()
	mirror.add_child(camera)
	camera.position = Vector3(0,1.23,4.47)
	camera.look_at(Vector3(0,.91,0))
	camera.fov = 25
	var lamp := DirectionalLight3D.new()
	mirror.add_child(lamp)
	lamp.rotation_degrees = Vector3(-32,-37,0)
	lamp.light_color = PAPER
	lamp.light_energy = 1.12
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())

func refresh(profile):
	book = profile
	actor.dress(book.worn.Mantle,book.worn.Head)
	if not book.bag.has(selected) and not book.worn.values().has(selected):
		selected = "ember"
	worn = book.worn.values().has(selected)
	queue_redraw()

func toggle():
	visible = not visible
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if visible:
		hover = get_local_mouse_position()
		queue_redraw()

func _process(dt):
	if visible:
		actor.pose(Vector2.ZERO,dt,state)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if p.y<50 and p.x>298:
			dismissed.emit()
		elif p.y>=268 and p.y<=313:
			actor.rotation.y += .85 if p.x<174 else -.85
		elif ACTION.has_point(p):
			if book.change(selected,worn):
				worn = not worn
				changed.emit()
		else:
			for rect in slots:
				if rect.has_point(p):
					selected = slots[rect][0]
					worn = slots[rect][1]
					break
		queue_redraw()

func frame(rect: Rect2,fill: Color,border: Color):
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	draw_style_box(box,rect)

func title(value: String,y: int,font_size:=16,color:=PAPER,x:=0,width:=348):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

func socket(x: int,y: int,id: String,equipped: bool):
	var rect := Rect2(x,y,44,48)
	var active := selected==id and equipped==worn
	frame(rect,Color("354334") if active else DARK,PAPER if rect.has_point(hover) else GOLD if active else Color("786440"))
	if id=="":
		return
	slots[rect] = [id,equipped]
	var center := rect.get_center()
	var color := Color(Wardrobe.ITEMS[id].color)
	draw_set_transform(center)
	match id:
		"ember","tide","fern","dusk":
			var hem := 16 if id!="tide" else 6
			var outline := PackedVector2Array([Vector2(-6,-15),Vector2(-15,-7),Vector2(-18,hem),Vector2(0,hem+3),Vector2(18,hem),Vector2(15,-7),Vector2(6,-15)])
			draw_colored_polygon(outline,color)
			draw_polyline(outline,GOLD,2,true)
			draw_colored_polygon([Vector2(0,-11),Vector2(-7,hem+1),Vector2(7,hem+1)],color.darkened(.54))
			draw_circle(Vector2(0,-9),3,PAPER)
		"grain":
			draw_line(Vector2(-7,15),Vector2(6,-15),GOLD,2)
			for i in 7:
				draw_circle(Vector2(-8+i*2+8*(i%2),9-i*4),4,color)
		"silk":
			for i in 5:
				draw_arc(Vector2(i*2-4,i-2),12,0,TAU,22,color,1.5,true)
		"crown":
			draw_arc(Vector2(0,-5),16,0,PI,20,GOLD,4,true)
			for side in [-1,1]:
				draw_line(Vector2(16*side,-4),Vector2(19*side,-16),Color("df5726"),5,true)
	draw_set_transform(Vector2.ZERO)
	if not equipped and book.bag[id]>1:
		title(str(book.bag[id]),y+45,13,PAPER,x+18,26)

func _draw():
	if not book:
		return
	slots.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	frame(Rect2(6,6,336,598),Color.TRANSPARENT,Color("615638"))
	title("The wayfarer",38,23,GOLD)
	title("×",36,24,PAPER,296,46)
	for i in 6:
		draw_circle(Vector2(174,170),110-i*13,Color("e9ad4610"))
	draw_arc(Vector2(174,170),106,0,TAU,96,Color("af905773"),1,true)
	draw_texture_rect(mirror.get_texture(),Rect2(94,60,160,219),false)
	for i in 2:
		var slot: String = ["Mantle","Head"][i]
		socket(24+i*246,125,book.worn[slot],true)
		title(slot,200,14,MUTED,10+i*246,82)
	title("Turn left   ·   Turn right",299,14,MUTED)
	title("S A T C H E L    ·    %d glints"%book.purses,336,14,GOLD)
	var ids: Array = book.bag.keys()
	for i in 7:
		socket(13+46*i,351,ids[i] if i<ids.size() else "",false)
	var item = Wardrobe.ITEMS[selected]
	title(item.title,437,19)
	title(item.note,464,14,MUTED)
	title(("Worn   ·   " if worn else "")+item.slot+"   ·   Appearance" if item.slot else "Trade good",488,14,GOLD)
	frame(ACTION,Color("344838") if ACTION.has_point(hover) else Color("203630"),GOLD)
	title(("Remove" if worn else "Equip") if item.slot else "Stored in satchel",538,16)
	title(book.lesson(),583,14,MUTED)
