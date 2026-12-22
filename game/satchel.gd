extends "res://vellum.gd"

signal request_change(id: String,remove: bool)
signal ledger_action(skill: String,action: String)
var ledger := false
var confirm := ""
var controls := {}
const Content = preload("res://content.gd")
const PAGE := Rect2(21,558,306,36)
signal changed
signal dismissed
# Something for the hands (0.46) goes to Left or Right, or away with "".
signal request_hold(hand: String)
const ACTION := Rect2(21,513,306,37)
const ACTION_A := Rect2(21,513,149,37)
const ACTION_B := Rect2(178,513,149,37)
# The figure faces out of the mirror, so its left hand is on the right.
const HAND_AT := {"Right":Rect2(99,221,44,48),"Left":Rect2(205,221,44,48)}
var book
const HOOD := Rect2(252,212,88,38)
const PER_PAGE := 14
const TURN := Rect2(249,313,87,28)
var bag_page := 0
var selected := "flax"
var worn := true
var mirror := SubViewport.new()
var actor := preload("res://traveler.gd").new()
var camera := Camera3D.new()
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
	mirror.add_child(camera)
	camera.fov = 25
	look()
	var lamp := DirectionalLight3D.new()
	mirror.add_child(lamp)
	lamp.rotation_degrees = Vector3(-32,-37,0)
	lamp.light_color = PAPER
	lamp.light_energy = 1.12
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())

# The mirror steps closer to a small traveler, though not so close that it
# hides how small they are.
func look():
	var near := lerpf(preload("res://character.gd").STATURE[actor.body]*actor.preview_scale(),1,.4)
	camera.position = Vector3(0,1.23,4.47)*near
	camera.look_at(Vector3(0,.91,0)*near)

func refresh(profile):
	book = profile
	look()
	actor.show_stone(book.stone)
	actor.outfit_from(book)
	actor.show_torch(book.holding(book.TORCH))
	if not book.bag.has(selected) and not book.worn.values().has(selected):
		selected = "flax"
	worn = book.worn.values().has(selected)
	if not worn:
		bag_page = maxi(0,book.bag.keys().find(selected))/PER_PAGE
	bag_page = mini(bag_page,page_count()-1)
	queue_redraw()

func page_count() -> int:
	return maxi(1,ceili(float(book.bag.size())/PER_PAGE))

func toggle(training:=false):
	visible = not visible
	ledger = training and visible
	confirm = ""
	controls.clear()
	update_mirror()
	if visible:
		hover = get_local_mouse_position()
		queue_redraw()

func update_mirror():
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible and not ledger else SubViewport.UPDATE_DISABLED

func _process(dt):
	if visible and not ledger:
		actor.pose(Vector2.ZERO,dt,state,false)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if p.y<50 and p.x>298:
			dismissed.emit()
		elif PAGE.has_point(p):
			ledger = not ledger
			update_mirror()
			confirm = ""
			controls.clear()
		elif ledger:
			for rect in controls:
				if rect.has_point(p):
					var pair = controls[rect]
					if pair[1]=="remove" and confirm!=pair[0]:
						confirm = pair[0]
					else:
						confirm = ""
						if pair[1]!="cancel":
							ledger_action.emit(pair[0],pair[1])
					break
		elif p.y>=268 and p.y<=313:
			actor.rotation.y += .85 if p.x<174 else -.85
		elif TURN.has_point(p) and page_count()>1:
			bag_page = (bag_page+1)%page_count()
			selected = book.bag.keys()[bag_page*PER_PAGE]
			worn = false
			slots.clear()
		elif HOOD.has_point(p) and book.worn.Mantle:
			if request_change.has_connections():
				request_change.emit("hood",book.hood)
			elif book.change("hood",book.hood):
				changed.emit()
		elif ACTION.has_point(p) and Wardrobe.ITEMS[selected].slot=="Hand":
			for i in 2:
				if [ACTION_A,ACTION_B][i].has_point(p):
					request_hold.emit(hand_choices()[i][1])
		elif HAND_AT.values().any(func(r): return r.has_point(p)):
			var hand: String = HAND_AT.keys().filter(func(h): return HAND_AT[h].has_point(p))[0]
			if book.worn[hand]:
				selected = book.worn[hand]
				worn = true
			elif book.holding(book.TORCH) or book.bag.has(book.TORCH):
				selected = book.TORCH
				request_hold.emit(hand)
		elif ACTION.has_point(p):
			if request_change.has_connections():
				request_change.emit(selected,worn)
			elif book.change(selected,worn):
				worn = not worn
				changed.emit()
		else:
			for rect in slots:
				if rect.has_point(p):
					selected = slots[rect][0]
					worn = slots[rect][1]
					break
		queue_redraw()

# What the two buttons under a torch do: [label, hand].
func hand_choices() -> Array:
	match book.holding(selected):
		"Left": return [["Right hand","Right"],["Put out",""]]
		"Right": return [["Left hand","Left"],["Put out",""]]
	return [["Left hand","Left"],["Right hand","Right"]]

func socket(x: int,y: int,id: String,equipped: bool):
	var rect := Rect2(x,y,44,48)
	var active := selected==id and equipped==worn
	frame(rect,Color("354334") if active else DARK,PAPER if rect.has_point(hover) else GOLD if active else Color("786440"))
	if id=="":
		return
	slots[rect] = [id,equipped]
	var center := rect.get_center()
	icon(id,center)
	if not equipped and book.bag[id]>1:
		title(str(book.bag[id]),y+45,13,PAPER,x+18,26)

func _draw():
	if not book:
		return
	slots.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	frame(Rect2(6,6,336,598),Color.TRANSPARENT,Color("615638"))
	frame(PAGE,DARK,GOLD if PAGE.has_point(hover) else MUTED)
	title("I  ·  Satchel" if ledger else "L  ·  Ledger  ·  "+book.lesson(),581,14,PAPER)
	if ledger:
		draw_ledger()
		return
	title(book.profession+("  ·  Heavy hilt" if "weighted_hilt" in book.visits else ""),38,23,GOLD)
	title("×",36,24,PAPER,296,46)
	for i in 6:
		draw_circle(Vector2(174,170),110-i*13,Color("e9ad4610"))
	draw_arc(Vector2(174,170),106,0,TAU,96,Color("af905773"),1,true)
	draw_texture_rect(mirror.get_texture(),Rect2(94,60,160,219),false)
	for i in 5:
		var slot: String = ["Shirt","Pants","Boots","Head","Mantle"][i]
		var x := 29 if i<3 else 274
		var y := 55+71*(i%3)
		socket(x,y,book.worn[slot],true)
		title(slot,y+64,14,MUTED,x-19,82)
	for hand in HAND_AT:
		var at: Rect2 = HAND_AT[hand]
		socket(int(at.position.x),int(at.position.y),book.worn[hand],true)
		title(hand+" hand",int(at.end.y)+13,12,MUTED,int(at.position.x)-19,82)
	if book.worn.Mantle:
		frame(HOOD,DARK,GOLD)
		title("Lower hood" if book.hood else "Raise hood",236,13,PAPER,252,88)
	var detail := "Turn left   ·   Turn right"
	if book.profession=="Traveller":
		detail = book.quest_hint() if book.quest_hint() else (Content.hint("satchel_choose_path") if book.learned() else Content.hint("satchel_first_steps"))
	elif book.profession=="Healer":
		detail = "Moonstone ready" if book.stone else "Moonstone stowed"
	title(detail,299,14,MUTED)
	var pages := page_count()
	title("Satchel    ·    %d glints"%book.glints,334,15,GOLD,10,228 if pages>1 else 328)
	if pages>1:
		frame(TURN,DARK,PAPER if TURN.has_point(hover) else GOLD)
		title("%d / %d  ›"%[bag_page+1,pages],333,15,GOLD,249,87)
	var ids: Array = book.bag.keys()
	for i in PER_PAGE:
		var at := bag_page*PER_PAGE+i
		socket(13+46*(i%7),344+50*int(i/7),ids[at] if at<ids.size() else "",false)
	var item = Wardrobe.ITEMS[selected]
	title(item.title,463,17)
	title(item.note,483,13,MUTED)
	if item.slot=="Hand":
		var held: String = book.holding(selected)
		var note := "Lit, in your %s hand"%held.to_lower() if held else "Either hand   ·   F lights it"
		if held=="Right":
			note += "   ·   Sword away"
		title(note,504,13,GOLD)
		for i in 2:
			var rect: Rect2 = [ACTION_A,ACTION_B][i]
			frame(rect,Color("344838") if rect.has_point(hover) else Color("203630"),GOLD)
			title(hand_choices()[i][0],538,16,PAPER,int(rect.position.x),int(rect.size.x))
		return
	title(("Worn   ·   " if worn else "")+item.slot+"   ·   Appearance" if item.slot else "Trade good",504,13,GOLD)
	frame(ACTION,Color("344838") if ACTION.has_point(hover) else Color("203630"),GOLD)
	title(("Remove" if worn else "Equip") if item.slot else "Stored in satchel",538,16)

func ledger_button(rect: Rect2,skill: String,verb: String,label: String):
	controls[rect] = [skill,verb]
	frame(rect,Color("354334") if rect.has_point(hover) else DARK,GOLD if verb=="train" else MUTED)
	title(label,int(rect.position.y)+21,14,PAPER,int(rect.position.x),int(rect.size.x))

func draw_ledger():
	controls.clear()
	title("Training Ledger",39,23,GOLD)
	title("×",36,24,PAPER,296,46)
	title("Training materials    ·    %d / %d slots"%[book.materials.size(),book.Training.SLOTS],66,14,MUTED)
	# Since 0.40 a set shows how far it has gone in words, not lesson counts,
	# and rows are compact so a larger ledger fits (wardrobe.gd ledger_rows).
	var y := 82
	for row in book.ledger_rows():
		var skill: String = row[0]
		var teacher: String = row[1]
		var band: int = row[2]
		var active: bool = book.focus==skill
		frame(Rect2(18,y,312,76),Color("273e32") if active else DARK,GOLD if active else Color("706447"))
		var name_tag: String = book.Training.COURSES[teacher].name if teacher in book.Training.COURSES else "Legacy"
		title(skill,y+27,17,GOLD,24,170)
		var words: String = book.BANDS[mini(band,4)]
		if not teacher:
			words = "Restricted"
		elif band==5:
			words = "Mastered"
		elif band==4:
			words = "Spent · see "+name_tag
		title(words+("" if band>=4 else "  ·  "+name_tag),y+53,13,PAPER,24,170)
		if confirm==skill:
			ledger_button(Rect2(200,y+5,120,30),skill,"cancel","Keep")
			ledger_button(Rect2(200,y+40,120,30),skill,"remove","Remove set")
		else:
			if band<4 and teacher and not active:
				ledger_button(Rect2(200,y+5,120,30),skill,"train","Train")
			elif active:
				title("Training",y+26,14,GOLD,200,120)
			ledger_button(Rect2(200,y+40,120,30),skill,"remove","Remove…")
		y += 80
	if not book.materials:
		title(Content.hint("ledger_empty"),223,18,GOLD)
		title(Content.hint("ledger_empty_where"),248,16,PAPER)
		title("Collect materials, then train here.",284,15,MUTED)
	if confirm:
		title("Remove "+confirm+" materials?",503,15,GOLD)
		title("Only unfinished progress will be lost.",527,14,PAPER)
	elif book.exhausted:
		title(book.exhausted+" materials exhausted",503,15,GOLD)
		title("Choose training or experience will be lost.",527,14,PAPER)
	else:
		title("Train one skill at a time.",503,15,MUTED)
		title("You keep your progress when you switch.",527,14,MUTED)
