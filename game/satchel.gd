extends "res://vellum.gd"

# The traveller's own window at the right (0.47), one page at a time:
#   character  who they are, what they wear, what they are learning
#   satchel    what they carry and how much more fits
#   abilities  what they can take in hand or do, and which key does it
#   ledger     training materials
#   map        the painted world and where they stand in it (0.55)
#   travelers  who is in the world and who their friends are (shared play)
# Drawn here except for travelers, which is client/roster.gd placed inside,
# and map, which is atlas.gd and reaches further left than the rest.
# It only shows and asks. The server, or the solo game, decides.

signal request_change(id: String,remove: bool)
signal request_drop(id: String,every: bool)
signal request_stone
signal request_outfit(show: bool)
# Something for the hands (0.46) goes to Left or Right, or away with "".
signal request_hold(hand: String)
signal request_blade(out: bool)
signal ledger_action(skill: String,action: String)
signal changed
signal dismissed
signal turned                # another page is showing
const Content = preload("res://content.gd")
const WIDE := 372.0
const HIGH := 612.0
const LEFT := 18.0
const ACROSS := 336.0
const TABS := {"character":"Character","satchel":"Satchel","abilities":"Abilities","ledger":"Ledger","map":"Map","travelers":"Travelers"}
const KEYS := {"character":"C","satchel":"I","abilities":"A","ledger":"L","map":"M","travelers":"O"}
const HEAD := 50.0           # below the tabs
const STEEL := Color("d8d4c4")
const EMBER := Color("ffd98a")
var page := "character"
# Older callers ask only whether the ledger is showing.
var ledger: bool:
	get: return page=="ledger"
	set(on): page = "ledger" if on else "satchel"
var book
var coast                    # for the Abilities page: what is in hand, and the bar
var who := ""                # shared play: this traveller's name
var guest: Control           # the travelers page, when there is one
var atlas := preload("res://atlas.gd").new()
var hover := Vector2(-1,-1)
var controls := {}           # rect -> [subject, verb] on the page showing
var slots := {}              # rect -> [item id, worn] on the page showing
var places := {}             # rect -> where on them that is, on the page showing
var pulled := ""             # what is being dragged off them, and from where
var pulled_from := Rect2()
var sources := {}            # rect -> what can go on the bar, on the Abilities page
var standing := []           # what the Abilities page showed last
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
	add_child(atlas)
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
	var near := lerpf(actor.stature()*actor.preview_scale(),1,.4)
	camera.position = Vector3(0,1.23,4.47)*near
	camera.look_at(Vector3(0,.91,0)*near)

func refresh(profile):
	book = profile
	atlas.know(book)
	look()
	actor.show_stone(book.stone)
	actor.outfit_from(book)
	actor.show_torch(book.holding(book.TORCH))
	if selected=="stone" and book.profession!="Healer":
		selected = "sword"
	if selected not in ["sword","stone"] and not book.bag.has(selected) and not book.worn.values().has(selected):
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
	sources.clear()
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
	atlas.visible = page=="map"
	if visible and atlas.visible:
		atlas.opened()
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
	# Some of it goes on or ends by itself, with nobody touching the page.
	elif visible and page=="abilities":
		var now := Deeds.ALL.keys().map(func(id): return [Deeds.has(coast,id),Deeds.lit(coast,id),Deeds.dull(coast,id)])
		if now!=standing:
			standing = now
			queue_redraw()

# ---------------------------------------------------------------- what the bag holds

# One entry for every space in use: garments first, then goods in stacks,
# always in the order of data/items.json so nothing wanders.
func cells() -> Array:
	var out := []
	for goods in [false,true]:
		for id in Wardrobe.ITEMS:
			if not book.bag.has(id) or Wardrobe.ITEMS[id].slot=="Hand" or (Wardrobe.ITEMS[id].slot=="")!=goods:
				continue
			var left: int = book.bag[id]
			var most: int = Wardrobe.STACK if goods else 1
			while left>0:
				out.append({"id":id,"count":mini(left,most)})
				left -= most
	return out

# The grid always has room for the largest bag there is.
static func rows() -> int:
	return ceili(Wardrobe.BAGS.values().map(func(b): return b.spaces).max()/6.0)

func page_count() -> int:
	return maxi(1,ceili(float(cells().size())/(rows()*6)))

func grid(i: int) -> Rect2:
	var tall := 57.0 if rows()<=4 else 46.0
	return Rect2(LEFT+57*(i%6),116+tall*int(i/6.0),51,tall-6)

func card() -> Rect2:
	return Rect2(LEFT,grid(rows()*6-1).end.y+12,ACROSS,124)

var ACTION: Rect2:
	get: return Rect2(card().position+Vector2(10,82),Vector2(ACROSS-20,32))
var TURN: Rect2:
	get: return Rect2(LEFT+ACROSS-78,90,78,22)

# ---------------------------------------------------------------- input

func tabs() -> Array:
	return TABS.keys().filter(func(id): return id!="travelers" or guest!=null)

# Six tabs, in shared play, are written a little smaller.
func lettering() -> int:
	return 13 if tabs().size()>5 else 14

# As wide as its word needs, with the rest shared out evenly.
func tab(i: int) -> Rect2:
	var wide: Array = tabs().map(func(id): return measure(TABS[id],lettering()))
	var spare: float = (WIDE-52-wide.reduce(func(a,b): return a+b))/wide.size()
	var from := 10.0
	for before in i:
		from += wide[before]+spare
	return Rect2(from,8,wide[i]+spare-4,32)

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
	# Everything comes off the same way: a double click on it, or drag it off.
	if event.double_click and worn_at(p) and take_off(worn_at(p)):
		queue_redraw()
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
					if selected in ["sword","stone"]:
						if event.double_click:
							in_hand(selected)
						break
					if event.double_click and Wardrobe.ITEMS[selected].slot=="Hand":
						request_hold.emit("" if worn else book.free_hand())
					elif event.double_click and Wardrobe.ITEMS[selected].slot:
						ask(selected,worn)
					break
	queue_redraw()

func act(pair: Array):
	match pair[1]:
		"part": part = pair[0]
		"wear": ask(pair[0],false)
		"bare": ask(pair[0],true)
		"hood": ask("hood",book.hood)
		"outfit": request_outfit.emit(not book.geared)
		"stone": request_stone.emit()
		"over": coast.bar.start_over()
		"blade": request_blade.emit(pair[0]=="on")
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

# What the pointer is on that could go on the bar (bar.gd), or "".
func pointed() -> String:
	return source(hover) if visible else ""

func source(point: Vector2) -> String:
	# The small ones lie on top of their row, and were drawn after it.
	var under := sources.keys()
	under.reverse()
	for rect in under:
		if rect.has_point(point):
			return sources[rect]
	for rect in slots:
		if page=="satchel" and rect.has_point(point) and Deeds.known(slots[rect][0]):
			return slots[rect][0]
	return ""

func _get_drag_data(point: Vector2):
	var id := source(point)
	pulled = worn_at(point)
	pulled = pulled if on_them(pulled) else ""
	for rect in places:
		if pulled and rect.has_point(point):
			pulled_from = rect
	if id:
		set_drag_preview(preload("res://bar.gd").ghost(id))
		return {"ability":id}
	if not pulled:
		return null
	var ghost := Pulled.new()
	ghost.what = on_them(pulled)
	set_drag_preview(ghost)
	return {"off":pulled}

# Let go of anywhere but where it was, it comes off, unless it went on the bar.
func _notification(what):
	if what==NOTIFICATION_DRAG_END and pulled:
		if not get_viewport().gui_is_drag_successful() and not pulled_from.has_point(get_local_mouse_position()):
			take_off(pulled)
		pulled = ""

class Pulled extends "res://vellum.gd":
	var what := ""
	func _draw():
		frame(Rect2(-22,-22,44,44),Color("354334dd"),GOLD)
		if Deeds.ALL.has(what):
			emblem(what,Vector2.ZERO,30)
		else:
			icon(what,Vector2.ZERO,32)

# ---------------------------------------------------------------- taking things off

func worn_at(point: Vector2) -> String:
	for rect in places:
		if rect.has_point(point):
			return places[rect]
	return ""

# What is there now: an item, "sword", "stone", a bag, or "".
func on_them(place: String) -> String:
	match place:
		"": return ""
		"Bag": return book.pack
		"Right hand": return book.worn.Right if book.worn.Right else "" if book.sheathed else "sword"
		"Left hand": return book.worn.Left if book.worn.Left else "stone" if book.stone else ""
		"Torch": return book.TORCH if book.holding(book.TORCH) else ""
		"Ember": return "stone" if book.stone else ""
		"Sword": return "sword" if book.worn.Right=="" and not book.sheathed else ""
	return book.worn[place]

# Whatever it is, off it goes. What has to stay says why.
func take_off(place: String) -> bool:
	var id := on_them(place)
	if not id:
		return false
	if place=="Bag":
		if coast:
			coast.fight.log_event("Everything you carry is in it. It stays with you.")
	elif id=="sword":
		request_blade.emit(false)
	elif id=="stone":
		request_stone.emit()
	elif Wardrobe.ITEMS[id].slot=="Hand":
		request_hold.emit("")
	else:
		ask(id,true)
	return true

# The sword or the ember, in hand or away.
func in_hand(id: String):
	if id=="sword":
		request_blade.emit(on_them("Sword")=="")
	else:
		request_stone.emit()

func ask(id: String,remove: bool):
	if request_change.has_connections():
		request_change.emit(id,remove)
	elif book.change(id,remove):
		changed.emit()

func _get_tooltip(at: Vector2) -> String:
	for rect in slots:
		if rect.has_point(at):
			var item: Dictionary = Wardrobe.ITEMS[slots[rect][0]]
			return item.title+"\n"+item.note
	return ""

# ---------------------------------------------------------------- drawing

func _draw():
	if not book:
		return
	slots.clear()
	places.clear()
	sources.clear()
	controls.clear()
	var over := atlas.OVER if page=="map" else 0.0
	frame(Rect2(-over,0,WIDE+over,HIGH),INK,GOLD)
	if over:
		words("Penobay Reach",Vector2(14-over,31),over,20,GOLD)
	var list := tabs()
	for i in list.size():
		var rect := tab(i)
		var on: bool = list[i]==page
		if on:
			frame(rect,Color("27403a"),GOLD)
		words(TABS[list[i]],Vector2(rect.position.x,rect.position.y+21),rect.size.x,lettering(),GOLD if on else PAPER if rect.has_point(hover) else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_line(Vector2(10-over,44),Vector2(WIDE-10,44),Color("615638"),1)
	match page:
		"character": draw_character()
		"satchel": draw_satchel()
		"abilities": draw_abilities()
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
			places[rect] = place
			socket(rect,place==part)
			match place:
				"Right hand":
					if book.worn.Right:
						icon(book.worn.Right,rect.get_center(),32)
					elif not book.sheathed:
						glyph("sword",rect.get_center(),32,STEEL)
				"Left hand":
					if book.worn.Left:
						icon(book.worn.Left,rect.get_center(),32)
					elif book.stone:
						glyph("stone",rect.get_center(),32,MUTED if book.dark else EMBER)
				"Bag": icon(book.pack,rect.get_center(),32)
				_:
					if book.worn[place]:
						icon(book.worn[place],rect.get_center(),34)
			words(place,Vector2(rect.position.x-14,rect.end.y+13),76,12,GOLD if place==part else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	button(Rect2(94,330,34,26),".6","turn","‹")
	button(Rect2(244,330,34,26),"-.6","turn","›")
	# What others see: the clothes in these slots, or the outfit their people are painted in.
	var look := "People’s outfit" if book.geared else "Own clothes"
	if book.worn.Mantle:
		button(Rect2(82,362,104,26),"","outfit",look)
		button(Rect2(190,362,100,26),"","hood","Lower hood" if book.hood else "Raise hood")
	else:
		button(Rect2(126,362,120,26),"","outfit",look)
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

# What can be in the hand chosen: the sword at the right, an ember or
# nothing at the left, and a torch in either. Returns what to say of the one
# held, or of the one under the pointer.
func draw_hand(y: float) -> Array:
	var right := part=="Right hand"
	var hand := "Right" if right else "Left"
	var healer: bool = book.profession=="Healer"
	var choices := []       # [picture, held here, what to ask for, name, note]
	if right:
		var heavy: bool = "weighted_hilt" in book.visits
		choices.append(["close",book.worn.Right=="" and book.sheathed,["off","blade"],"Empty hand","Your sword is away. It comes out by itself when you strike." if book.sheathed else "Your sword would be put away."])
		choices.append(["sword",book.worn.Right=="" and not book.sheathed,["on","blade"],"Sword, heavy hilt" if heavy else "Sword",
			"Opens with a heavy blow. Every swing costs more Balance." if heavy else "Light on your Balance. Bram lends a heavier hilt."])
	else:
		var stowed: bool = healer and not book.stone
		choices.append(["close",book.worn.Left=="" and not book.stone,["","stone" if book.stone else "hold"],"Empty hand",
			"Your ember is stowed."+("" if book.dark else " Hold it to offer care.") if stowed else "Your ember would be stowed." if healer else "Healers hold a sun ember in this hand."])
		if healer:
			choices.append(["stone",book.stone,["","stone"],"Dark ember" if book.dark else "Sun ember","It has to be lit again. Ask Sella." if book.dark else "In your palm, ready to mend." if book.stone else "Hold it to offer care."])
	for id in Wardrobe.ITEMS:
		if Wardrobe.ITEMS[id].slot=="Hand" and (book.bag.has(id) or book.holding(id)):
			choices.append([id,book.worn[hand]==id,[hand,"hold"],Wardrobe.ITEMS[id].title,
				"Your sword is put away while you hold it here." if right else "Your ember is stowed while you hold it here." if healer else "Your sword stays out."])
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
			"stone": glyph("stone",rect.get_center(),32,MUTED if book.dark else EMBER)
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
		icon(cell.id,rect.get_center()-Vector2(0,1),36 if rows()<=4 else 30)
		if not Wardrobe.ITEMS[cell.id].slot:
			tally(cell.count,rect)
	draw_card(card())
	var y := card().end.y+22
	caption("Wearing",LEFT,y,ACROSS*.62)
	caption("At your belt",LEFT+ACROSS*.64,y,ACROSS*.36)
	# What hangs at the belt says which hand it is in while it is out.
	var row := ["Head","Mantle","Shirt","Pants","Boots","Sword","Torch"]+(["Ember"] if book.profession=="Healer" else [])
	for i in row.size():
		var place: String = row[i]
		var on := on_them(place)
		var id: String = on if on else {"Sword":"sword","Ember":"stone","Torch":book.TORCH if book.bag.has(book.TORCH) else ""}.get(place,"")
		var label := place
		if on and place in ["Sword","Torch","Ember"]:
			label = {"Sword":"Right","Ember":"Left"}.get(place,book.holding(book.TORCH))
		var rect := Rect2(LEFT+42*i+(6 if i>4 else 0),y+8,39,42)
		places[rect] = place
		if id:
			slots[rect] = [id,on!=""]
		socket(rect,id!="" and id==selected and (worn==(on!="") or id in ["sword","stone"]))
		if id in ["sword","stone"]:
			emblem(id,rect.get_center(),28,1.0,id=="stone" and book.dark)
		elif id:
			icon(id,rect.get_center(),28)
		if on and i>4:
			draw_rect(Rect2(rect.position+Vector2(8,rect.size.y-4),Vector2(rect.size.x-16,2)),GOLD)
		words(label,Vector2(rect.position.x-4,rect.end.y+13),47,11,GOLD if on and i>4 else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	# What somebody is missing and will have back (needs.gd). It takes no room.
	var pocket: String = Wardrobe.Needs.pocket(book)
	if pocket:
		passage(pocket,Vector2(LEFT,HIGH-26),ACROSS,13,GOLD,2)

# How many, on a dark tag so it reads over any picture.
func tally(count: int,rect: Rect2):
	var wide := measure(str(count),12)+8
	draw_rect(Rect2(rect.end-Vector2(wide+2,17),Vector2(wide,15)),Color("0b1414e0"))
	words(str(count),Vector2(rect.end.x-wide-2,rect.end.y-5),wide,12,GOLD if count==Wardrobe.STACK else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

func draw_card(rect: Rect2):
	frame(rect,Color("0c1a18"),Color("5d5637"))
	if selected in ["sword","stone"]:
		draw_belt_card(rect)
		return
	var item: Dictionary = Wardrobe.ITEMS.get(selected,{})
	if item.is_empty():
		words("Nothing to look at yet.",rect.position+Vector2(12,30),ACROSS-24,14,MUTED)
		return
	icon(selected,rect.position+Vector2(36,40),46)
	words(item.title,rect.position+Vector2(72,27),ACROSS-84,17,PAPER)
	snug(item.note,rect.position+Vector2(72,46),ACROSS-80,13,MUTED)
	if item.slot=="Hand":
		var held: String = book.holding(selected)
		var ways := [["Left hand","Left"],["Right hand","Right"]]
		if held:
			ways = [["Right hand","Right"] if held=="Left" else ["Left hand","Left"],["Put out",""]]
		words("Lit, in your %s hand" % held.to_lower()+("  ·  Sword away" if held=="Right" else "") if held else "Either hand  ·  F lights it",rect.position+Vector2(72,66),ACROSS-84,13,GOLD)
		for i in 2:
			button(Rect2(ACTION.position+Vector2(i*(ACTION.size.x+8)*.5,0),Vector2((ACTION.size.x-8)*.5,ACTION.size.y)),ways[i][1],"hold",ways[i][0])
		return
	words((("Worn  ·  " if worn else "")+item.slot+"  ·  Looks only") if item.slot else "Trade good  ·  %d carried" % book.bag.get(selected,0),rect.position+Vector2(72,66),ACROSS-84,13,GOLD)
	if item.slot:
		button(ACTION,selected,"bare" if worn else "wear","Take off" if worn else "Wear")
	else:
		var half := (ACTION.size.x-8)*.5
		var count: int = book.bag.get(selected,0)
		button(Rect2(ACTION.position,Vector2(half,ACTION.size.y)),selected,"one","Set one down",count>0)
		button(Rect2(ACTION.position+Vector2(half+8,0),Vector2(half,ACTION.size.y)),selected,"all","Set down all %d" % count,count>1)

# The sword and the ember are nobody's goods, but they can be looked at and put away.
func draw_belt_card(rect: Rect2):
	var on := on_them("Sword" if selected=="sword" else "Ember")!=""
	emblem(selected,rect.position+Vector2(36,40),46,1.0,selected=="stone" and book.dark)
	words(book.blade if selected=="sword" else "Dark ember" if book.dark else "Sun ember",rect.position+Vector2(72,27),ACROSS-84,17,PAPER)
	snug("It comes out by itself when you strike." if selected=="sword" else "It has to be lit again. Ask Sella." if book.dark else "Hold it to offer care.",rect.position+Vector2(72,46),ACROSS-80,13,MUTED)
	words(("In your right hand" if selected=="sword" else "In your left hand") if on else "Put away",rect.position+Vector2(72,66),ACROSS-84,13,GOLD)
	button(ACTION,"off" if on else "on","blade" if selected=="sword" else "stone","Put away" if on else "Take in hand")

# ---- abilities

func draw_abilities():
	var y := 72.0
	for group in [["hands","In your hands"],["deeds","Things you can do"]]:
		caption(group[1],LEFT,y,ACROSS)
		y += 8
		for id in Deeds.listed(coast,group[0]):
			draw_ability(id,y)
			y += 54
		y += 24
	passage("Drag one to the bar, or point at it and press 1 to 6. Drag it off the bar to clear a place.",Vector2(LEFT,HIGH-76),ACROSS,13,MUTED,2)
	button(Rect2(LEFT+ACROSS-132,HIGH-38,132,26),"","over","As it was at first",coast.bar.layout!=coast.bar.FIRST)

func draw_ability(id: String,y: float):
	var row := Rect2(LEFT-4,y,ACROSS+8,50)
	var here := source_drawn(row,id)
	if here:
		frame(row,Color("203630"),Color("615638"))
	socketed(Rect2(LEFT,y+3,44,44),id,30)
	var room := ACROSS-54.0
	if id=="torch":
		# For one hand and no other.
		room -= 80
		for i in 2:
			var one: String = id+":"+["Left","Right"][i]
			var small := Rect2(LEFT+ACROSS-74+38*i,y+8,34,34)
			source_drawn(small,one)
			socketed(small,one,20)
			words(["L","R"][i],small.position+Vector2(4,small.size.y-4),20,10,MUTED)
	words(Deeds.title(coast,id),Vector2(LEFT+54,y+21),room,16,GOLD if Deeds.lit(coast,id) else PAPER)
	snug(Deeds.note(coast,id),Vector2(LEFT+54,y+39),room,13,MUTED)

# Something that can be pointed at or dragged. True when it is pointed at.
func source_drawn(rect: Rect2,id: String) -> bool:
	sources[rect] = id
	controls[rect] = [id,"source"]
	return source(hover)==id

# With the number that does it, if it is on the bar.
func socketed(rect: Rect2,id: String,across: float):
	frame(rect,Color("354334") if Deeds.lit(coast,id) else DARK,GOLD if source(hover)==id or Deeds.lit(coast,id) else Color("786440"))
	emblem(id,rect.get_center(),across,1.0,Deeds.dull(coast,id))
	var n: int = coast.bar.key_of(id)
	if n>0:
		var tag := Rect2(rect.end-Vector2(15,15),Vector2(14,14))
		draw_rect(tag,Color("0b1414e0"))
		words(str(n),tag.position+Vector2(0,11),14,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)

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
