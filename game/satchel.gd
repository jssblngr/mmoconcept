extends "res://vellum.gd"

# The traveller's own window at the right (0.47), one page at a time:
#   character  who they are, what they wear, what they are learning
#   satchel    what they carry and how much more fits
#   ledger     training materials
#   travelers  who is in the world and who their friends are (shared play)
# Drawn here except for travelers, which is client/roster.gd placed inside.
# It only shows and asks. The server, or the solo game, decides.

signal request_change(id: String,remove: bool)
signal request_drop(id: String,every: bool)
signal request_stone
# Something for the hands (0.46) goes to Left or Right, or away with "".
signal request_hold(hand: String)
signal ledger_action(skill: String,action: String)
signal changed
signal dismissed
signal turned                # another page is showing
const Content = preload("res://content.gd")
const Things = preload("res://things.gd")
const WIDE := 372.0
const HIGH := 612.0
const LEFT := 18.0
const ACROSS := 336.0
const TABS := {"character":"Character","satchel":"Satchel","ledger":"Ledger","travelers":"Travelers"}
const KEYS := {"character":"C","satchel":"I","ledger":"L","travelers":"O"}
const HEAD := 50.0           # below the tabs
const STEEL := Color("d8d4c4")
var page := "character"
# Older callers ask only whether the ledger is showing.
var ledger: bool:
	get: return page=="ledger"
	set(on): page = "ledger" if on else "satchel"
var book
var who := ""                # shared play: this traveller's name
var guest: Control           # the travelers page, when there is one
var hover := Vector2(-1,-1)
var controls := {}           # rect -> [subject, verb] on the page showing
var slots := {}              # rect -> [item id, worn] on the page showing
var confirm := ""
# Satchel
var selected := "flax"
var worn := true
var bag_page := 0
# Character
var part := "Mantle"
var mirror := SubViewport.new()
var actor := preload("res://traveler.gd").new()
var camera := Camera3D.new()
var state := preload("res://player.gd").new()
var turning := false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(WIDE,HIGH)
	position = Vector2(position.x-WIDE-20,20)
	hide()
	mirror.size = Vector2i(376,524)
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
	if not book.carries(selected) and not book.worn.values().has(selected):
		var held := cells()
		selected = held[0].id if held else book.worn.Shirt
	worn = book.worn.values().has(selected)
	bag_page = mini(bag_page,page_count()-1)
	queue_redraw()

func open(next: String):
	page = next
	confirm = ""
	turning = false
	controls.clear()
	slots.clear()
	visible = true
	hover = get_local_mouse_position()
	settle()

func toggle(training:=false):
	if visible:
		hide()
		settle()
	else:
		open("ledger" if training else "satchel")

func settle():
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible and page=="character" else SubViewport.UPDATE_DISABLED
	if guest:
		guest.visible = page=="travelers"
		if guest.visible and visible:
			guest.opened()
		else:
			guest.closed()
	turned.emit()
	queue_redraw()

func typing() -> bool:
	return visible and guest!=null and page=="travelers" and guest.typing()

func _process(dt):
	if visible and page=="character":
		actor.pose(Vector2.ZERO,dt,state,false)

# ---------------------------------------------------------------- what the bag holds

# One entry for every space in use: garments first, then made things as they
# came, then goods in stacks, always in the order of data/items.json and the
# finest first, so nothing wanders.
func cells() -> Array:
	var out := []
	for id in Wardrobe.ITEMS:
		if book.bag.has(id) and Wardrobe.ITEMS[id].slot not in ["","Hand"]:
			for i in book.bag[id]:
				out.append({"id":id,"count":1})
	for t in book.made:
		out.append({"id":t.id,"count":1})
	for good in Wardrobe.ITEMS:
		if Wardrobe.ITEMS[good].slot:
			continue
		for id in Things.stacks(good):
			var left: int = book.bag.get(id,0)
			while left>0:
				out.append({"id":id,"count":mini(left,Wardrobe.STACK)})
				left -= Wardrobe.STACK
	return out

# What there is to say of anything here, by its id: an item, a graded good or
# one made thing. tag is the word on its corner, art the picture to draw.
func about(id: String) -> Dictionary:
	var t: Dictionary = book.thing(id)
	if t:
		return {"title":Things.title(t),"note":Things.manner(t),"slot":"","art":t.pattern,"tag":Things.GRADES[t.grade] if t.grade else "",
			"by":Things.makers(t),"care":Things.care(t)}
	var item := Things.item(id)
	return {"title":Things.titled(id),"note":item.note,"slot":item.slot,"art":id,"tag":Things.GRADES[Things.mark(id)] if Things.mark(id) else ""} if item else {}

# The grid always has room for the largest bag there is.
static func rows() -> int:
	return ceili(Wardrobe.BAGS.values().map(func(b): return b.spaces).max()/6.0)

func page_count() -> int:
	return maxi(1,ceili(float(cells().size())/(rows()*6)))

func grid(i: int) -> Rect2:
	var tall := 57.0 if rows()<=4 else 46.0
	return Rect2(LEFT+57*(i%6),116+tall*int(i/6.0),51,tall-6)

func card() -> Rect2:
	return Rect2(LEFT,grid(rows()*6-1).end.y+12,ACROSS,140)

var ACTION: Rect2:
	get: return Rect2(card().position+Vector2(10,98),Vector2(ACROSS-20,32))
var TURN: Rect2:
	get: return Rect2(LEFT+ACROSS-78,90,78,22)

# ---------------------------------------------------------------- input

func tabs() -> Array:
	return TABS.keys().filter(func(id): return id!="travelers" or guest!=null)

func tab(i: int) -> Rect2:
	var each := (WIDE-52)/tabs().size()
	return Rect2(10+each*i,8,each-4,32)

const CLOSE := Rect2(WIDE-40,8,32,32)
const GLASS := Rect2(92,98,188,262)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		if turning:
			actor.rotation.y += event.relative.x*.012
		var live: bool = CLOSE.has_point(hover) or controls.keys().any(func(r): return r.has_point(hover)) or slots.keys().any(func(r): return r.has_point(hover))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_DRAG if page=="character" and GLASS.has_point(hover) else Control.CURSOR_ARROW
		queue_redraw()
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		turning = false
		return
	var p: Vector2 = event.position
	if CLOSE.has_point(p):
		dismissed.emit()
		return
	for i in tabs().size():
		if tab(i).has_point(p):
			if tabs()[i]!=page:
				open(tabs()[i])
			return
	for rect in controls:
		if rect.has_point(p):
			act(controls[rect])
			queue_redraw()
			return
	match page:
		"character":
			turning = GLASS.has_point(p)
		"satchel":
			for rect in slots:
				if rect.has_point(p):
					selected = slots[rect][0]
					worn = slots[rect][1]
					if event.double_click and about(selected).slot=="Hand":
						request_hold.emit("" if worn else book.free_hand())
					elif event.double_click and about(selected).slot:
						ask(selected,worn)
					break
	queue_redraw()

func act(pair: Array):
	match pair[1]:
		"part": part = pair[0]
		"wear": ask(pair[0],false)
		"bare": ask(pair[0],true)
		"hood": ask("hood",book.hood)
		"stone": request_stone.emit()
		"hold": request_hold.emit(pair[0])
		"page": open(pair[0])
		"turn": actor.rotation.y += float(pair[0])
		"more": bag_page = (bag_page+1)%page_count()
		"one","all": request_drop.emit(pair[0],pair[1]=="all")
		"remove":
			if confirm!=pair[0]:
				confirm = pair[0]
			else:
				confirm = ""
				ledger_action.emit(pair[0],"remove")
		"cancel": confirm = ""
		"train":
			confirm = ""
			ledger_action.emit(pair[0],"train")

func ask(id: String,remove: bool):
	if request_change.has_connections():
		request_change.emit(id,remove)
	elif book.change(id,remove):
		changed.emit()

func _get_tooltip(at: Vector2) -> String:
	for rect in slots:
		if rect.has_point(at):
			var item := about(slots[rect][0])
			return "\n".join([item.title,item.note]+([item.by,item.care] if item.has("by") else []))
	return ""

# ---------------------------------------------------------------- drawing

func _draw():
	if not book:
		return
	slots.clear()
	controls.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	var list := tabs()
	for i in list.size():
		var rect := tab(i)
		var on: bool = list[i]==page
		if on:
			frame(rect,Color("27403a"),GOLD)
		words(TABS[list[i]],Vector2(rect.position.x,rect.position.y+21),rect.size.x,14,GOLD if on else PAPER if rect.has_point(hover) else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_line(Vector2(10,44),Vector2(WIDE-10,44),Color("615638"),1)
	match page:
		"character": draw_character()
		"satchel": draw_satchel()
		"ledger": draw_ledger()

func button(rect: Rect2,subject: String,verb: String,label: String,live:=true):
	if live:
		controls[rect] = [subject,verb]
	press(rect,label,rect.has_point(hover),live)

func socket(rect: Rect2,active: bool,fill:=DARK,edge:=Color("786440")):
	frame(rect,Color("354334") if active else fill,PAPER if rect.has_point(hover) else GOLD if active else edge)

# ---- character

# Where each thing is worn, down the two sides of the glass.
const SIDES := [["Head","Mantle","Shirt","Pants"],["Right hand","Left hand","Boots","Bag"]]

func draw_character():
	var people: String = Content.names().peoples.get(book.body,"")
	words(who if who else book.profession,Vector2(LEFT,74),ACROSS,23,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	words((book.profession+"  ·  " if who else "")+people.capitalize(),Vector2(LEFT,93),ACROSS,14,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 7:
		draw_circle(Vector2(186,236),110-i*13,Color("e9ad460e"))
	draw_arc(Vector2(186,236),108,0,TAU,96,Color("af905766"),1,true)
	draw_texture_rect(mirror.get_texture(),GLASS,false)
	for side in 2:
		for i in 4:
			var place: String = SIDES[side][i]
			var rect := Rect2(LEFT+4 if side==0 else WIDE-LEFT-52,104+66*i,48,48)
			controls[rect] = [place,"part"]
			socket(rect,place==part)
			match place:
				"Right hand":
					if book.worn.Right:
						icon(book.worn.Right,rect.get_center(),32)
					else:
						glyph("sword",rect.get_center(),32,STEEL)
				"Left hand":
					if book.worn.Left:
						icon(book.worn.Left,rect.get_center(),32)
					elif book.profession=="Healer":
						glyph("stone",rect.get_center(),32,Color("8fe6dd") if book.stone else Color("8fe6dd55"))
				"Bag": icon(book.pack,rect.get_center(),32)
				_:
					if book.worn[place]:
						icon(book.worn[place],rect.get_center(),34)
			words(place,Vector2(rect.position.x-14,rect.end.y+13),76,12,GOLD if place==part else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	button(Rect2(94,360,34,26),".6","turn","‹")
	button(Rect2(244,360,34,26),"-.6","turn","›")
	if book.worn.Mantle:
		button(Rect2(134,360,104,26),"","hood","Lower hood" if book.hood else "Raise hood")
	caption(part,LEFT,406,ACROSS)
	draw_part(414)
	caption("Learning",LEFT,524,ACROSS)
	draw_learning(532)

func draw_part(y: float):
	var name_tag := ""
	var note := ""
	match part:
		"Right hand","Left hand":
			var told := draw_hand(y)
			name_tag = told[0]
			note = told[1]
		"Bag":
			name_tag = Wardrobe.BAGS[book.pack].title
			note = Wardrobe.BAGS[book.pack].note
			icon(book.pack,Vector2(LEFT+24,y+24),36)
			button(Rect2(LEFT+ACROSS-112,y+8,112,32),"satchel","page","Look inside")
		_:
			var on: String = book.worn[part]
			var shown := on
			# Everything of theirs that goes here. The first is to go without.
			var own: Array = Wardrobe.ITEMS.keys().filter(func(id): return Wardrobe.ITEMS[id].slot==part and (id==on or book.bag.has(id)))
			var bare := Rect2(LEFT,y,46,46)
			if on:
				controls[bare] = [on,"bare"]
			socket(bare,on=="")
			glyph("close",bare.get_center(),16,MUTED)
			for i in own.size():
				var rect := Rect2(LEFT+52*(i+1),y,46,46)
				if own[i]!=on:
					controls[rect] = [own[i],"wear"]
				slots[rect] = [own[i],own[i]==on]
				socket(rect,own[i]==on)
				icon(own[i],rect.get_center(),32)
				if rect.has_point(hover):
					shown = own[i]
			name_tag = Wardrobe.ITEMS[shown].title if shown else "Nothing worn"
			note = Wardrobe.ITEMS[shown].note if shown else ("Residents sell clothing around the coast." if own.is_empty() else "Choose something to wear.")
			if bare.has_point(hover) and on:
				name_tag = "Go without"
				note = "It goes back into your bag."
	words(name_tag,Vector2(LEFT,y+66),ACROSS,16,PAPER)
	snug(note,Vector2(LEFT,y+83),ACROSS,13,MUTED)

# What can be in the hand chosen: the sword at the right, a moonstone or
# nothing at the left, and a torch in either. Returns what to say of the one
# held, or of the one under the pointer.
func draw_hand(y: float) -> Array:
	var right := part=="Right hand"
	var hand := "Right" if right else "Left"
	var healer: bool = book.profession=="Healer"
	var choices := []       # [picture, held here, what to ask for, name, note]
	if right:
		var heavy: bool = "weighted_hilt" in book.visits
		choices.append(["sword",book.worn.Right=="",["","hold"],"Sword, heavy hilt" if heavy else "Sword",
			"Opens with a heavy blow. Every swing costs more Balance." if heavy else "Light on your Balance. Bram lends a heavier hilt."])
	else:
		var stowed: bool = healer and not book.stone
		choices.append(["close",book.worn.Left=="" and not book.stone,["","stone" if book.stone else "hold"],"Empty hand",
			"Your moonstone is stowed. Hold it to offer care." if stowed else "Your moonstone would be stowed." if healer else "Healers hold a moonstone in this hand."])
		if healer:
			choices.append(["stone",book.stone,["","stone"],"Moonstone","In your hand, ready to mend." if book.stone else "Hold it to offer care."])
	for id in Wardrobe.ITEMS:
		if Wardrobe.ITEMS[id].slot=="Hand" and (book.bag.has(id) or book.holding(id)):
			choices.append([id,book.worn[hand]==id,[hand,"hold"],Wardrobe.ITEMS[id].title,
				"Your sword is put away while you hold it here." if right else "Your moonstone is stowed while you hold it here." if healer else "Your sword stays out."])
	var told := ["",""]
	for i in choices.size():
		var c: Array = choices[i]
		var rect := Rect2(LEFT+52*i,y,46,46)
		var under := rect.has_point(hover)
		if not c[1]:
			controls[rect] = c[2]
		socket(rect,c[1])
		match c[0]:
			"sword": glyph("sword",rect.get_center(),32,STEEL)
			"stone": glyph("stone",rect.get_center(),32,Color("8fe6dd"))
			"close": glyph("close",rect.get_center(),16,MUTED)
			_: icon(c[0],rect.get_center(),32)
		if under or (c[1] and not told[0]):
			told = [c[3],c[4]]
	return told

func draw_learning(y: float):
	if book.profession=="Traveller":
		var next: String = book.quest_hint() if book.quest_hint() else (Content.hint("satchel_choose_path") if book.learned() else Content.hint("satchel_first_steps"))
		glyph("Traveller",Vector2(LEFT+12,y+13),20,GOLD)
		snug(next,Vector2(LEFT+30,y+18),ACROSS-30,14,PAPER)
	else:
		glyph(book.focus if PICTURES.has(book.focus) else "ledger",Vector2(LEFT+12,y+13),20,GOLD)
		words("Training "+book.focus if book.focus else "Not training anything",Vector2(LEFT+30,y+18),200,14,PAPER)
		button(Rect2(LEFT+ACROSS-88,y,88,26),"ledger","page","Ledger")
	var names: Array = book.known()
	var gist := "Learned so far: "+", ".join(names)+"." if names else "No lessons finished yet."
	# Crafts are apart from lessons (things.gd): how far, in a word for each.
	var words_for: Dictionary = book.craft_words()
	if words_for:
		var at := []
		for word in Things.DEPTHS:
			var in_it: Array = words_for.keys().filter(func(craft): return words_for[craft]==word)
			if in_it:
				at.push_front(word+" in "+", ".join(in_it))
		snug(gist,Vector2(LEFT,y+38),ACROSS,12,MUTED)
		# Two lines. Crafts barely begun give way first, then the size.
		var line := "Crafts: "+"; ".join(at)+"."
		var points := 12
		var lines := func(): return ThemeDB.fallback_font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,ACROSS,points).y/ThemeDB.fallback_font.get_height(points)
		if lines.call()>2.5 and at.size()>1 and "Newcomer" in words_for.values():
			line = "Crafts: "+"; ".join(at.slice(0,-1))+"."
		while points>10 and lines.call()>2.5:
			points -= 1
		passage(line,Vector2(LEFT,y+53),ACROSS,points,PAPER,2)
	else:
		passage(gist,Vector2(LEFT,y+44),ACROSS,12,MUTED,2)

# ---- satchel

func draw_satchel():
	var held := cells()
	var room: int = book.spaces()
	var full: bool = held.size()>=room
	icon(book.pack,Vector2(LEFT+13,65),26)
	words(Wardrobe.BAGS[book.pack].title,Vector2(LEFT+34,71),190,17,GOLD)
	var purse := str(book.glints)
	glyph("glints",Vector2(LEFT+ACROSS-10,65),20,GOLD)
	words(purse,Vector2(LEFT+ACROSS-110,71),86,17,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(LEFT,82,ACROSS,5),Color("0a1312"))
	draw_rect(Rect2(LEFT,82,ACROSS*minf(1,float(held.size())/room),5),Color("d0673f") if held.size()>room else Color("dfa343") if full else Color("6f9a72"))
	words("%d of %d spaces" % [held.size(),room]+("  ·  Overfull" if held.size()>room else "  ·  Full" if full else ""),Vector2(LEFT,105),230,13,Color("e3b169") if full else MUTED)
	if page_count()>1:
		button(TURN,"","more","%d / %d  ›" % [bag_page+1,page_count()])
	var shown := rows()*6
	for i in shown:
		var at := bag_page*shown+i
		var rect := grid(i)
		if at>=held.size():
			# Room for a larger bag shows only as an outline.
			if at<room:
				socket(rect,false)
			else:
				frame(rect,Color.TRANSPARENT,Color("3a3f33"))
			continue
		var cell: Dictionary = held[at]
		slots[rect] = [cell.id,false]
		socket(rect,cell.id==selected and not worn,DARK,Color("786440") if at<room else Color("d0673f"))
		var item := about(cell.id)
		if item.tag:
			# Room above for the word.
			icon(item.art,rect.get_center()+Vector2(-2 if item.has("by") else 0,6),30 if rows()<=4 else 24)
			tag(item.tag,rect)
		else:
			icon(item.art,rect.get_center()-Vector2(0,1),36 if rows()<=4 else 30)
		if not item.slot and not item.has("by"):
			tally(cell.count,rect)
	draw_card(card())
	var y := card().end.y+22
	caption("Wearing",LEFT,y,ACROSS)
	var places := ["Head","Mantle","Shirt","Pants","Boots","At belt"]
	for i in places.size():
		var place: String = places[i]
		var id: String = book.worn.get(place,"")
		var on := id!=""
		if place=="At belt":
			# The torch hangs here, or shows which hand it is in.
			id = book.TORCH if book.bag.has(book.TORCH) or book.holding(book.TORCH) else ""
			on = book.holding(book.TORCH)!=""
			if on:
				place = book.holding(book.TORCH)+" hand"
		var rect := Rect2(LEFT+57*i+1.5,y+8,48,46)
		if id:
			slots[rect] = [id,on]
		socket(rect,id!="" and id==selected and worn==on)
		if id:
			icon(id,rect.get_center(),32)
		words(place,Vector2(rect.position.x-9,rect.end.y+13),66,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

# How many, on a dark tag so it reads over any picture.
func tally(count: int,rect: Rect2):
	var wide := measure(str(count),12)+8
	draw_rect(Rect2(rect.end-Vector2(wide+2,17),Vector2(wide,15)),Color("0b1414e0"))
	words(str(count),Vector2(rect.end.x-wide-2,rect.end.y-5),wide,12,GOLD if count==Wardrobe.STACK else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

# How well it was made, when that is worth a word. Sound goods say nothing.
func tag(word: String,rect: Rect2):
	var wide := measure(word,11)+8
	draw_rect(Rect2(rect.position+Vector2(2,2),Vector2(wide,14)),Color("0b1414e0"))
	words(word,rect.position+Vector2(6,13),wide,11,GOLD if word=="fine" else Color("d99b78"))

func draw_card(rect: Rect2):
	frame(rect,Color("0c1a18"),Color("5d5637"))
	var item := about(selected)
	if item.is_empty():
		words("Nothing to look at yet.",rect.position+Vector2(12,30),ACROSS-24,14,MUTED)
		return
	icon(item.art,rect.position+Vector2(36,40),46)
	if item.has("by"):
		# One thing with a history: what it is like, whose work, its state.
		var wide := ACROSS-80
		var most := Things.MOST_MAKERS
		while most>1 and measure(Things.makers(book.thing(selected),most),13)>wide:
			most -= 1
		var next := 28 if measure(item.note,13)<=wide else 22
		words(item.title,rect.position+Vector2(72,next),wide,17,PAPER)
		var y := passage(item.note,rect.position+Vector2(72,next+18),wide,13,PAPER,2)
		snug(Things.makers(book.thing(selected),most),Vector2(rect.position.x+72,y),wide,13,MUTED)
		words(item.care,Vector2(rect.position.x+72,y+17),wide,13,GOLD)
		button(ACTION,selected,"one","Set down")
		return
	words(item.title,rect.position+Vector2(72,30),ACROSS-84,17,PAPER)
	snug(item.note,rect.position+Vector2(72,50),ACROSS-80,13,MUTED)
	if item.slot=="Hand":
		var held: String = book.holding(selected)
		var ways := [["Left hand","Left"],["Right hand","Right"]]
		if held:
			ways = [["Right hand","Right"] if held=="Left" else ["Left hand","Left"],["Put out",""]]
		words("Lit, in your %s hand" % held.to_lower()+("  ·  Sword away" if held=="Right" else "") if held else "Either hand  ·  F lights it",rect.position+Vector2(72,71),ACROSS-84,13,GOLD)
		for i in 2:
			button(Rect2(ACTION.position+Vector2(i*(ACTION.size.x+8)*.5,0),Vector2((ACTION.size.x-8)*.5,ACTION.size.y)),ways[i][1],"hold",ways[i][0])
		return
	words((("Worn  ·  " if worn else "")+item.slot+"  ·  Looks only") if item.slot else "Trade good  ·  %d carried" % book.bag.get(selected,0),rect.position+Vector2(72,71),ACROSS-84,13,GOLD)
	if item.slot:
		button(ACTION,selected,"bare" if worn else "wear","Take off" if worn else "Wear")
	else:
		var half := (ACTION.size.x-8)*.5
		var count: int = book.bag.get(selected,0)
		button(Rect2(ACTION.position,Vector2(half,ACTION.size.y)),selected,"one","Set one down",count>0)
		button(Rect2(ACTION.position+Vector2(half+8,0),Vector2(half,ACTION.size.y)),selected,"all","Set down all %d" % count,count>1)

# ---- ledger

func draw_ledger():
	words("Training materials",Vector2(LEFT,72),200,17,GOLD)
	words("%d of %d places" % [book.materials.size(),book.Training.SLOTS],Vector2(LEFT,72),ACROSS,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	# Since 0.40 a set shows how far it has gone in words, not lesson counts,
	# and rows are compact so a larger ledger fits (wardrobe.gd ledger_rows).
	var y := 84.0
	for row in book.ledger_rows():
		var skill: String = row[0]
		var teacher: String = row[1]
		var band: int = row[2]
		var active: bool = book.focus==skill
		frame(Rect2(LEFT,y,ACROSS,76),Color("273e32") if active else DARK,GOLD if active else Color("706447"))
		glyph(skill if PICTURES.has(skill) else "lesson",Vector2(LEFT+26,y+38),32,GOLD if active else Color("cdbf98"))
		var name_tag: String = book.Training.COURSES[teacher].name if teacher in book.Training.COURSES else "Legacy"
		words(skill,Vector2(LEFT+52,y+32),150,17,GOLD if active else PAPER)
		var note: String = book.BANDS[mini(band,4)]
		if not teacher:
			note = "Restricted"
		elif band==5:
			note = "Mastered"
		elif band==4:
			note = "Spent · see "+name_tag
		words(note+("" if band>=4 else "  ·  "+name_tag),Vector2(LEFT+52,y+54),162,13,MUTED)
		var right := LEFT+ACROSS-118
		if confirm==skill:
			button(Rect2(right,y+6,110,30),skill,"cancel","Keep")
			button(Rect2(right,y+40,110,30),skill,"remove","Remove set")
		else:
			if band<4 and teacher and not active:
				button(Rect2(right,y+6,110,30),skill,"train","Train")
			elif active:
				words("In training",Vector2(right,y+26),110,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
			button(Rect2(right,y+40,110,30),skill,"remove","Remove…")
		y += 80
	if not book.materials:
		glyph("ledger",Vector2(WIDE*.5,190),54,Color("6d6549"))
		title(Content.hint("ledger_empty"),246,18,GOLD,0,int(WIDE))
		title(Content.hint("ledger_empty_where"),270,15,PAPER,0,int(WIDE))
		title("Collect materials, then train here.",300,14,MUTED,0,int(WIDE))
	var lines := ["Train one skill at a time.","You keep your progress when you switch."]
	var tint := MUTED
	if confirm:
		lines = ["Remove "+confirm+" materials?","Only unfinished progress will be lost."]
		tint = GOLD
	elif book.exhausted:
		lines = [book.exhausted+" materials exhausted","Choose training or experience will be lost."]
		tint = GOLD
	title(lines[0],540,15,tint,0,int(WIDE))
	title(lines[1],562,14,PAPER if tint==GOLD else MUTED,0,int(WIDE))
