extends "res://vellum.gd"

# One of the traveller's windows at the right (0.47), one page at a time:
#   character  who they are, what they wear, what they are learning
#   satchel    what they carry and how much more fits
#   keys       what they carry for somebody, and who asked for what (key_items.gd)
#   abilities  what they can take in hand or do, and which key does it
#   ledger     training materials, and a chart of where they lean (chart.gd)
#   map        the painted world and where they stand in it (0.55)
#   travelers  who is in the world and who their friends are (shared play)
# Since 0.109 the first three are one window, the next two another, and the map and
# the travelers have one each (windows.gd). Without being told, this is the first.
# Drawn here except for travelers, which is client/roster.gd placed inside,
# and map, which is atlas.gd in a window that can be moved about (map_window.gd).
# Beside their sea chest (0.73, sea_chest.gd) what lies in it is shown on the
# other side of the screen, and each kind of thing can be moved across.
# It only shows and asks. The server, or the solo game, decides.

signal request_change(id: String,remove: bool)
signal request_drop(id: String,every: bool)
signal request_use(id: String)
signal request_stone
signal request_outfit(show: bool)
signal request_stow(id: String,every: bool)     # into the sea chest
signal request_fetch(id: String,every: bool)    # and out of it
# Something for the hands (0.46) goes to Left or Right, or away with "".
signal request_hold(hand: String)
signal request_blade(out: bool)
signal request_tool(id: String,out: bool)       # a rod or a bow, which takes both (tools.gd)
signal ledger_action(skill: String,action: String)
signal changed
signal dismissed
signal turned                # another page is showing
const Content = preload("res://content.gd")
const Amulet = preload("res://amulet.gd")
const Lean = preload("res://lean.gd")
const KeyItems = preload("res://key_items.gd")
const Atlas = preload("res://atlas.gd")
const Tools = preload("res://tools.gd")
const Angling = preload("res://angling.gd")
const TRAVELER := ["character","satchel","keys"]
const SKILLS := ["abilities","ledger"]
const MAP := ["map"]
const SOCIAL := ["travelers"]
const WIDE := 372.0
const HIGH := 612.0
const LEFT := 18.0
const ACROSS := 336.0
const TABS := {"character":"Character","satchel":"Satchel","keys":"Key items","abilities":"Abilities","ledger":"Ledger","map":"Map","travelers":"Travelers"}
const KEYS := {"character":"C","satchel":"I","keys":"K","abilities":"A","ledger":"L","map":"M","travelers":"O"}
const HEAD := 50.0           # below the tabs
const STEEL := Color("d8d4c4")
const EMBER := Color("ffd98a")
var own := TRAVELER          # its pages
var breadth := WIDE
var loose := false           # it stands by itself, out of the row (map_window.gd)
# While they run it is a pane of glass (creator, 2 January): the world shows through,
# and the pointer steers and clicks through it. A click ends the run, as anywhere, and
# then it is solid and can be used. It goes by whether they are running and not by how
# fast, or it would flicker at every tree they run into.
const SHEER := .5            # how much of it is left to see
const FADES := .25           # seconds
var glass := false
var fresh := false           # solid again, and nobody has clicked on it yet
var page := "character"
var book
var coast                    # for the Abilities page: what is in hand, and the bar
var who := ""                # shared play: this traveller's name
var guest: Control           # the travelers page, when there is one
var atlas: Atlas             # only where the map is
var chart                    # and only where the ledger is (chart.gd)
var leaning := false         # the ledger is open at the chart
var hover := Vector2(-1,-1)
var controls := {}           # rect -> [subject, verb] on the page showing
var slots := {}              # rect -> [item id, worn] on the page showing
var places := {}             # rect -> where on them that is, on the page showing
var pulled := ""             # what is being dragged off them, and from where
var pulled_from := Rect2()
var sources := {}            # rect -> what can go on the bar, on the Abilities page
var standing := []           # what the Abilities page showed last
var loaded := []             # and what the ammo place did
var confirm := ""            # a set they may want to be rid of,
var sure := ""               # and one that would make them forget something (turning.gd)
# Satchel
var selected := "flax"
var worn := true
var bag_page := 0
# The sea chest, while it is open: a second leaf of the satchel page, which closes
# with it.
var by_chest := false
var berths := {}             # rect -> item id, in the chest
var picked := ""             # and the one chosen there
# Key items
var looked_at := ""          # which of them, by its id
# Character, where there is a glass to look in
var part := "Mantle"
var mirror: SubViewport
var actor
var camera: Camera3D
var state
var turning := false

func _init(pages:=TRAVELER):
	own = pages
	page = own[0]
	if "map" in own:
		atlas = Atlas.new()
		breadth = Atlas.WIDE
	if "ledger" in own:
		chart = preload("res://chart.gd").new()
	if "character" in own:
		mirror = SubViewport.new()
		actor = preload("res://traveler.gd").new()
		camera = Camera3D.new()
		state = preload("res://player.gd").new()

func _ready():
	size = Vector2(breadth,HIGH)
	stand(20.0)
	hide()
	if atlas:
		add_child(atlas)
	if chart:
		add_child(chart)
		chart.position = Vector2(LEFT,88)
		chart.hide()
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())
	if not mirror:
		return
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

# So far in from the right of the screen, whatever its size.
func stand(from: float):
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_right = -from
	offset_left = -from-breadth
	offset_top = 20
	offset_bottom = 20+HIGH

# What lies open to the left of it, and how much room that and the window take.
func beside() -> float:
	return WIDE+APART if by_chest else 0.0

func takes() -> float:
	return breadth+beside()

# The mirror steps closer to a small traveler, though not so close that it
# hides how small they are.
func look():
	var near := lerpf(actor.stature()*actor.preview_scale(),1,.4)
	camera.position = Vector3(0,1.23,4.47)*near
	camera.look_at(Vector3(0,.91,0)*near)

func refresh(profile):
	book = profile
	queue_redraw()
	if atlas:
		atlas.know(book)
	if chart:
		chart.book = book
		chart.queue_redraw()
	if not actor:
		return
	look()
	actor.show_stone(book.stone)
	actor.outfit_from(book)
	actor.show_tool(book.fight.player.tool if book.fight else "")
	actor.show_torch(book.holding(book.TORCH),book.Torch.told(book.Torch.about(book.torch_stage()),book.Sunfire.hers(book)))
	if selected=="stone" and not book.has_ember():
		selected = "sword"
	if selected not in ["sword","stone"] and not book.bag.has(selected) and not book.outfit().values().has(selected):
		var held := cells()
		selected = held[0].id if held else book.worn.Shirt
	worn = book.outfit().values().has(selected)
	bag_page = mini(bag_page,page_count()-1)
	if not book.chest.has(picked):
		picked = ""

func open(next: String):
	page = next
	by_chest = by_chest and next=="satchel"
	confirm = ""
	sure = ""
	turning = false
	controls.clear()
	slots.clear()
	berths.clear()
	sources.clear()
	visible = true
	hover = get_local_mouse_position()
	settle()

func close():
	hide()
	by_chest = false
	settle()

# As it was left, or away.
func toggle():
	if visible:
		close()
	else:
		open(page)

# Beside the chest, or away from it.
func unlock(on: bool):
	picked = ""
	if on:
		by_chest = true
		open("satchel")
	elif by_chest:
		close()

func settle():
	if mirror:
		mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible and page=="character" else SubViewport.UPDATE_DISABLED
	if chart:
		chart.visible = page=="ledger" and leaning and Lean.here(book)
	if atlas:
		atlas.visible = visible
		if visible:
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

func give_way(on: bool,dt: float):
	if on!=glass:
		glass = on
		fresh = not on
		mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED if on else MOUSE_BEHAVIOR_INHERITED
		hover = Vector2(-1,-1) if on else get_local_mouse_position()
		turning = false
		queue_redraw()
	var to := sheer() if glass else 1.0
	modulate.a = move_toward(modulate.a,to,dt/FADES) if visible else to

# Two quick clicks to stop are one too many, and the second does nothing here.
func spare(press: InputEventMouseButton) -> bool:
	var first := fresh
	fresh = false
	return first and press.double_click

func sheer() -> float:
	return SHEER

func _process(dt):
	give_way(coast!=null and coast.following and not loose,dt)
	# An arrow is gone, or what was on the hook.
	if visible and page in ["character","satchel"] and ammo()!=loaded:
		loaded = ammo()          # also when there is no place for it any more
		queue_redraw()
	if visible and page=="character":
		actor.pose(Vector2.ZERO,dt,state,false)
	# Some of it goes on or ends by itself, with nobody touching the page.
	elif visible and page=="abilities":
		var now := Deeds.ALL.keys().map(func(id): return [Deeds.has(coast,id),Deeds.lit(coast,id),Deeds.dull(coast,id)])
		if now!=standing:
			standing = now
			queue_redraw()

# ---------------------------------------------------------------- what the bag holds

# One entry for every space in use: tools first, then garments, then goods in stacks,
# always in the order of data/items.json so nothing wanders.
func cells() -> Array:
	return heap(book.bag)

func heap(things: Dictionary) -> Array:
	var out := []
	for shelf in 3:
		for id in Wardrobe.ITEMS:
			var slot: String = Wardrobe.ITEMS[id].slot
			if not things.has(id) or slot=="Hand" or shelf!=(0 if slot==Tools.SLOT else 2 if slot=="" else 1):
				continue
			var left: int = things[id]
			var most: int = Wardrobe.stack(id) if shelf==2 else 1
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

# Its pages. Alone there is nobody to list.
func tabs() -> Array:
	return own.filter(func(id): return id!="travelers" or guest!=null)

const LETTERS := 15
# Each as wide as its word, side by side. A window of one page has its name there.
func tab(i: int) -> Rect2:
	var from := 10.0
	for before in i:
		from += measure(TABS[own[before]],LETTERS)+28
	return Rect2(from,8,measure(TABS[own[i]],LETTERS)+24,32)

var CLOSE: Rect2:
	get: return Rect2(breadth-40,8,32,32)
const GLASS := Rect2(92,98,188,262)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		if turning:
			actor.rotation.y += event.relative.x*.012
		var live: bool = CLOSE.has_point(hover) or [controls,slots,berths].any(func(them): return them.keys().any(func(r): return r.has_point(hover)))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_DRAG if page=="character" and GLASS.has_point(hover) else Control.CURSOR_ARROW
		queue_redraw()
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		turning = false
		return
	if spare(event):
		return
	var p: Vector2 = event.position
	if CLOSE.has_point(p):
		dismissed.emit()
		return
	for i in own.size():
		if own.size()>1 and tab(i).has_point(p):
			if own[i]!=page:
				open(own[i])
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
					if event.double_click and by_chest and not worn and Wardrobe.ITEMS[selected].slot!="Hand":
						request_stow.emit(selected,true)
					elif event.double_click and Wardrobe.ITEMS[selected].slot=="Hand":
						request_hold.emit("" if worn else book.free_hand())
					elif event.double_click and Tools.is_one(selected):
						request_tool.emit(selected,book.in_hands()!=selected)
					elif event.double_click and Tools.baits(selected):
						request_use.emit(selected if book.on_hook()!=selected else Tools.BREAD)
					elif event.double_click and Wardrobe.ITEMS[selected].slot:
						ask(selected,worn)
					break
			for rect in berths:
				if rect.has_point(p):
					picked = berths[rect]
					if event.double_click:
						request_fetch.emit(picked,true)
					break
	queue_redraw()

# The chest lies outside the window proper, off to the left.
func _has_point(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO,size).has_point(p) or by_chest and leaf().has_point(p)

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
		"arm": coast.take_arm(pair[0])
		"take","away": request_tool.emit(pair[0],pair[1]=="take")
		"page":
			# It may be in another window.
			if pair[0] in own:
				open(pair[0])
			else:
				coast.open_page(pair[0])
		"look": looked_at = pair[0]
		"turn": actor.rotation.y += float(pair[0])
		"more": bag_page = (bag_page+1)%page_count()
		"use": request_use.emit(pair[0])
		"one","all": request_drop.emit(pair[0],pair[1]=="all")
		"stow","stow_all": request_stow.emit(pair[0],pair[1]=="stow_all")
		"fetch","fetch_all": request_fetch.emit(pair[0],pair[1]=="fetch_all")
		"remove":
			sure = ""
			if confirm!=pair[0]:
				confirm = pair[0]
			else:
				confirm = ""
				ledger_action.emit(pair[0],"remove")
		"leaf":
			leaning = pair[0]=="chart"
			confirm = ""
			sure = ""
			settle()
		"cancel":
			confirm = ""
			sure = ""
		"train":
			confirm = ""
			# What makes them forget something is asked twice.
			if sure!=pair[0] and wears_at(pair[0])[0]:
				sure = pair[0]
			else:
				sure = ""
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
		if not get_viewport().gui_is_drag_successful() and not pulled_from.has_point(let_go_at()):
			take_off(pulled)
		pulled = ""

# A finger is no mouse, and Godot can't be asked where it was.
func let_go_at() -> Vector2:
	if coast and coast.touch:
		return get_global_transform_with_canvas().affine_inverse()*coast.touch.pressed
	return get_local_mouse_position()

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
		"Right hand": return book.in_hands() if book.in_hands() else book.worn.Right if book.worn.Right else "" if book.sheathed else "sword"
		"Left hand": return book.in_hands() if book.in_hands() else book.worn.Left if book.worn.Left else "stone" if book.stone else ""
		"Ammo": return ammo()[0] if ammo() else ""
		"Torch": return book.TORCH if book.holding(book.TORCH) else ""
		"Ember": return "stone" if book.stone else ""
		"Sword": return book.in_hands() if book.in_hands() else "sword" if book.worn.Right=="" and not book.sheathed else ""
	return book.outfit()[place]

# All of them, as the satchel shows them. An ember is anybody's who has lit one.
func on_and_about() -> Array:
	return ["Head","Neck","Mantle","Shirt","Gloves","Pants","Boots","Sword","Torch"]+(["Ember"] if book.has_ember() else [])+(["Ammo"] if ammo() else [])

# What is loaded: [its id, how many there are, or -1 for as many as they like]. It goes
# with the tool in their hands, or else with the one in the satchel. [] without either.
func ammo() -> Array:
	var kit: String = Tools.kit(book.in_hands())
	if not kit:
		kit = Tools.ROD if Angling.rod(book) else Tools.BOW if book.bag.has(Tools.PRACTICE) else ""
	match kit:
		Tools.ROD: return [book.on_hook(),book.bag.get(book.on_hook(),-1)]
		Tools.BOW: return ["arrows",book.fight.archery.arrows if book.fight and book.fight.archery else 0]
	return []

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
	elif Tools.is_one(id):
		request_tool.emit(id,false)
	elif place=="Ammo":
		# Bread is always there, and so are arrows as long as there is a bow.
		if Tools.baits(id):
			request_use.emit(Tools.BREAD)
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
		request_blade.emit(on_them("Sword")!="sword")
	else:
		request_stone.emit()

func ask(id: String,remove: bool):
	# As the server has it (world.gd): what does something takes a quiet moment.
	if not request_change.has_connections() and coast and Wardrobe.ITEMS.get(id,{}).get("slot","")=="Neck" and coast.threatened():
		coast.fight.log_event(Content.hint("not_now"))
		return
	if request_change.has_connections():
		request_change.emit(id,remove)
	elif book.change(id,remove):
		changed.emit()

# What a place says of what is in it. The weapon and the ember are no items.
func said_of(id: String) -> String:
	if id=="sword":
		return book.Weapons.of(book.wielded()).title+"\nIt comes out by itself when you strike."
	if id=="stone":
		return book.ember_title()+"\n"+("It has to be lit again. Ask Sella." if book.dark else "Hold it to offer care.")
	if LOADS.has(id):
		return LOADS[id][0]+"\n"+LOADS[id][1]
	var item: Dictionary = Wardrobe.ITEMS.get(id,{})
	return item.title+"\n"+item.note if item else ""

# What can be loaded and is no item.
const LOADS := {
	"bread":["Bread","From the reel box. It never runs out, and anything will look at it."],
	"arrows":["Practice arrows","Blunt, and free. Say hello to Linnet for more."],
}
const TINT := {"bread":"e3b878","arrows":"e9ddc0"}

func load_picture(id: String,at: Vector2,across: float,fade:=1.0):
	if id=="arrows":
		draw_arrows(at,across,Color(Color(TINT[id]),fade))
	elif LOADS.has(id):
		glyph(id,at,across,Color(Color(TINT[id]),fade))
	else:
		icon(id,at,across,fade)

func _get_tooltip(at: Vector2) -> String:
	for rect in slots:
		if rect.has_point(at):
			return said_of(slots[rect][0])
	for rect in berths:
		if rect.has_point(at):
			return Wardrobe.ITEMS[berths[rect]].title+"\n"+Wardrobe.ITEMS[berths[rect]].note
	return ""

# ---------------------------------------------------------------- drawing

func _draw():
	if not book:
		return
	slots.clear()
	places.clear()
	berths.clear()
	sources.clear()
	controls.clear()
	if by_chest:
		draw_chest()
	frame(Rect2(0,0,breadth,HIGH),INK,GOLD)
	if own.size()==1:
		words(TABS[page],Vector2(LEFT,31),breadth-70,20,GOLD)
	else:
		for i in own.size():
			var rect := tab(i)
			var on: bool = own[i]==page
			if on:
				frame(rect,Color("27403a"),GOLD)
			words(TABS[own[i]],Vector2(rect.position.x,rect.position.y+22),rect.size.x,LETTERS,GOLD if on else PAPER if rect.has_point(hover) else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_line(Vector2(10,44),Vector2(breadth-10,44),Color("615638"),1)
	match page:
		"character": draw_character()
		"satchel": draw_satchel()
		"keys": draw_keys()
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
const SIDES := [["Head","Neck","Mantle","Shirt","Gloves","Pants"],["Right hand","Left hand","Ammo","Boots","Bag"]]

func draw_character():
	var people: String = Content.names().peoples.get(book.body,"")
	words(who if who else book.profession,Vector2(LEFT,74),ACROSS,23,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	words((book.profession+"  ·  " if who else "")+people.capitalize(),Vector2(LEFT,93),ACROSS,14,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 7:
		draw_circle(Vector2(186,236),110-i*13,Color("e9ad460e"))
	draw_arc(Vector2(186,236),108,0,TAU,96,Color("af905766"),1,true)
	draw_texture_rect(mirror.get_texture(),GLASS,false)
	for side in 2:
		for i in SIDES[side].size():
			var place: String = SIDES[side][i]
			var rect := Rect2(LEFT+9 if side==0 else WIDE-LEFT-47,98+47*i,35,35)
			controls[rect] = [place,"part"]
			places[rect] = place
			socket(rect,place==part)
			match place:
				"Right hand":
					if book.in_hands():
						icon(book.in_hands(),rect.get_center(),28)
					elif book.worn.Right:
						icon(book.worn.Right,rect.get_center(),28)
					elif not book.sheathed:
						glyph(book.Weapons.of(book.wielded()).picture,rect.get_center(),28,STEEL)
				"Left hand":
					# The other hand is on the same thing.
					if book.in_hands():
						icon(book.in_hands(),rect.get_center(),28,.4)
					elif book.worn.Left:
						icon(book.worn.Left,rect.get_center(),28)
					elif book.has_ember():
						glyph("stone",rect.get_center(),28,MUTED if book.dark else EMBER if book.stone else Color(EMBER,.33))
				"Ammo":
					loaded = ammo()
					if loaded:
						load_picture(loaded[0],rect.get_center(),27)
						if loaded[1]>=0:
							tally(loaded[1],rect,-1)
				"Bag": icon(book.pack,rect.get_center(),28)
				_:
					if book.outfit()[place]:
						icon(book.outfit()[place],rect.get_center(),30)
			words(place,Vector2(rect.position.x-18,rect.end.y+11),73,11,GOLD if place==part else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	button(Rect2(94,330,34,26),".6","turn","‹")
	button(Rect2(244,330,34,26),"-.6","turn","›")
	# What others see: the clothes in these slots, or the outfit their people are painted in.
	var look := "People’s outfit" if book.geared else "Own clothes"
	var cloak: String = book.outfit().Mantle
	if cloak and not Wardrobe.ITEMS[cloak].has("cut"):        # A tabard has no hood.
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
		"Ammo":
			var told := draw_ammo(y)
			name_tag = told[0]
			note = told[1]
		"Bag":
			name_tag = Wardrobe.BAGS[book.pack].title
			note = Wardrobe.BAGS[book.pack].note
			icon(book.pack,Vector2(LEFT+24,y+24),36)
			button(Rect2(LEFT+ACROSS-112,y+8,112,32),"satchel","page","Look inside")
		_:
			var on: String = book.outfit()[part]
			var shown := on
			# Everything of theirs that goes here. The first is to go without.
			var own: Array = Wardrobe.ITEMS.keys().filter(func(id): return Wardrobe.ITEMS[id].slot==part and (id==on or book.bag.has(id) or book.trying and Wardrobe.SEEN.has(part)))
			# Trying on everything there is (coast.gd try_clothes) takes smaller pictures, in two rows.
			var small: bool = own.size()>5
			var bare := Rect2(LEFT,y,46,46)
			if on:
				controls[bare] = [on,"bare"]
			socket(bare,on=="")
			glyph("close",bare.get_center(),16,MUTED)
			for i in own.size():
				var rect := Rect2(LEFT+52+28*(i%10),y-2+27*(i/10),26,25) if small else Rect2(LEFT+52*(i+1),y,46,46)
				var why := Wardrobe.barred(own[i],book.fitting())
				if own[i]!=on and not why:
					controls[rect] = [own[i],"wear"]
				slots[rect] = [own[i],own[i]==on]
				socket(rect,own[i]==on)
				icon(own[i],rect.get_center(),20 if small else 32)
				if why:
					draw_rect(rect,Color(DARK,.6))
				if rect.has_point(hover):
					shown = own[i]
			name_tag = Wardrobe.ITEMS[shown].title if shown else "Nothing worn"
			note = Wardrobe.ITEMS[shown].note if shown else ("Nothing you have goes here." if part in ["Neck","Gloves"] else "Residents sell clothing around the coast." if own.is_empty() else "Choose something to wear.")
			if shown and Wardrobe.barred(shown,book.fitting()):
				note = Content.hint(Wardrobe.barred(shown,book.fitting()))
			if bare.has_point(hover) and on:
				name_tag = "Go without"
				note = "It goes back into your bag."
	words(name_tag,Vector2(LEFT,y+66),ACROSS,16,PAPER)
	remark(note,Vector2(LEFT,y+83),ACROSS)

# What can be in the hand chosen: the sword at the right, an ember or
# nothing at the left, and a torch in either. Returns what to say of the one
# held, or of the one under the pointer.
func draw_hand(y: float) -> Array:
	var right := part=="Right hand"
	var hand := "Right" if right else "Left"
	var both: String = book.in_hands()
	var healer: bool = book.has_ember()
	var choices := []       # [picture, held here, what to ask for, name, note]
	if right:
		var heavy: bool = "weighted_hilt" in book.visits
		var arm: Dictionary = book.Weapons.of(book.wielded())
		var called: String = arm.title.to_lower()
		heavy = heavy and arm.hands==1
		choices.append(["close",book.worn.Right=="" and not both and book.sheathed,["off","blade"],"Empty hand","Your %s is away. It comes out by itself when you strike." % called if book.sheathed else "Your %s would be put away." % called])
		choices.append(["sword",book.worn.Right=="" and not both and not book.sheathed,["on","blade"],arm.title+(", heavy hilt" if heavy else ""),
			"Opens with a heavy blow. Every swing costs more Balance." if heavy else arm.note+(" Bram lends a heavier hilt." if arm.hands==1 else "")])
		for id in book.arms:
			if id!=book.wielded():
				var more: Dictionary = book.Weapons.of(id)
				choices.append(["arm:"+more.picture,false,[id,"arm"],more.title,more.note])
	else:
		var stowed: bool = healer and not book.stone
		choices.append(["close",book.worn.Left=="" and not book.stone and not both,[both,"away"] if both else ["","stone" if book.stone else "hold"],"Empty hand",
			"Your ember is stowed."+("" if book.dark else " Hold it to offer care.") if stowed else "Your ember would be stowed." if healer else "Healers hold a sun ember in this hand."])
		if healer:
			choices.append(["stone",book.stone,["","stone"],book.ember_title(),"It has to be lit again. Ask Sella." if book.dark else "In your palm, ready to mend." if book.stone else "Hold it to offer care."])
	for id in Wardrobe.ITEMS:
		if Wardrobe.ITEMS[id].slot=="Hand" and (book.bag.has(id) or book.holding(id)):
			choices.append([id,book.worn[hand]==id,[hand,"hold"],Wardrobe.ITEMS[id].title,
				"Your weapon is put away while you hold it here." if right else "Your ember is stowed while you hold it here." if healer else "Your other hand stays free."])
	for id in Tools.ALL:
		if book.bag.has(id):
			choices.append([id,both==id,[id,"take"],Wardrobe.ITEMS[id].title,"Takes both hands."+(" "+("Tap the button" if coast.touch else "Press E")+" by the water." if Tools.kit(id)==Tools.ROD else " "+("Put a second finger down" if coast.touch else "Hold the right button, or Space,")+" to aim.")])
	var told := ["",""]
	var step := minf(52,(ACROSS+6)/choices.size())
	for i in choices.size():
		var c: Array = choices[i]
		var rect := Rect2(LEFT+step*i,y,minf(46,step-4),46)
		var under := rect.has_point(hover)
		if not c[1]:
			controls[rect] = c[2]
		socket(rect,c[1])
		match c[0]:
			"sword": glyph(book.Weapons.of(book.wielded()).picture,rect.get_center(),32,STEEL)
			"stone": glyph("stone",rect.get_center(),32,MUTED if book.dark else EMBER)
			"close": glyph("close",rect.get_center(),16,MUTED)
			_ when c[0].begins_with("arm:"): glyph(c[0].trim_prefix("arm:"),rect.get_center(),32,STEEL)
			_: icon(c[0],rect.get_center(),32)
		if under or (c[1] and not told[0]):
			told = [c[3],c[4]]
	return told

# What can go with the tool in their hands, or with each they carry: for a rod bread, bait
# or a lure, and for the bow its arrows. Returns what to say of it, as draw_hand does.
func draw_ammo(y: float) -> Array:
	var choices := []
	var kit: String = Tools.kit(book.in_hands())
	if Angling.rod(book) and kit!=Tools.BOW:
		choices.append([Tools.BREAD,-1])
		for id in Wardrobe.ITEMS:
			if Tools.baits(id) and book.bag.has(id):
				choices.append([id,book.bag[id]])
	if book.bag.has(Tools.PRACTICE) and kit!=Tools.ROD:
		choices.append(["arrows",book.fight.archery.arrows if book.fight and book.fight.archery else 0])
	if choices.is_empty():
		words("For a rod or a bow",Vector2(LEFT,y+22),ACROSS,14,MUTED)
		return ["Nothing to load","What goes on your hook or your string shows here."]
	var told := []
	for i in choices.size():
		var id: String = choices[i][0]
		var on: bool = id=="arrows" or id==book.on_hook()
		var rect := Rect2(LEFT+52*i,y,46,46)
		if not on:
			controls[rect] = [id,"use"]
		socket(rect,on)
		load_picture(id,rect.get_center(),32)
		if choices[i][1]>=0:
			tally(choices[i][1],rect,-1)
		if rect.has_point(hover) or not told and id==ammo()[0]:
			told = said_of(id).split("\n")
	return told

func draw_learning(y: float):
	if book.profession=="Traveller":
		var next: String = book.quest_hint() if book.quest_hint() else (Content.hint("satchel_choose_path") if book.learned() else Content.hint("satchel_first_steps"))
		glyph("Traveller",Vector2(LEFT+12,y+13),20,GOLD)
		snug(next,Vector2(LEFT+30,y+18),ACROSS-30,14,PAPER)
	else:
		glyph(book.focus if PICTURES.has(book.focus) else "ledger",Vector2(LEFT+12,y+13),20,GOLD)
		words("Training "+Wardrobe.Training.title(book.focus) if book.focus else "Not training anything",Vector2(LEFT+30,y+18),200,14,PAPER)
		button(Rect2(LEFT+ACROSS-88,y,88,26),"ledger","page","Ledger")
	var names: Array = book.known()
	var gist := "Learned so far: "+", ".join(names.map(Wardrobe.Training.title))+"." if names else "No lessons finished yet."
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
			tally(cell.count,rect,Wardrobe.stack(cell.id))
		if in_use(cell.id):
			draw_rect(Rect2(rect.position+Vector2(8,rect.size.y-4) if Tools.is_one(cell.id) else rect.position+Vector2(8,2),Vector2(rect.size.x-16,2)),GOLD)
	draw_card(card())
	var y := card().end.y+22
	caption("Wearing",LEFT,y,ACROSS*.62)
	caption("At your belt",LEFT+ACROSS*.64,y,ACROSS*.36)
	# What hangs at the belt says which hand it is in while it is out.
	var row := on_and_about()
	var wide := floorf((ACROSS-4)/row.size())
	for i in row.size():
		var place: String = row[i]
		var on := on_them(place)
		if place=="Ammo":
			loaded = ammo()
		var id: String = on if on else {"Sword":"sword","Ember":"stone","Torch":book.TORCH if book.bag.has(book.TORCH) else ""}.get(place,"")
		var label := place
		if on and place in ["Sword","Torch","Ember"]:
			label = "Both" if place=="Sword" and book.in_hands() else {"Sword":"Right","Ember":"Left"}.get(place,book.holding(book.TORCH))
		var rect := Rect2(LEFT+wide*i+(4 if i>6 else 0),y+8,wide-3,42)
		places[rect] = place
		if id:
			slots[rect] = [id,on!=""]
		socket(rect,id!="" and id==selected and (worn==(on!="") or id in ["sword","stone"]))
		if id in ["sword","stone"]:
			emblem(id,rect.get_center(),28,1.0,id=="stone" and book.dark,book.Weapons.of(book.wielded()).picture if id=="sword" else "")
		elif place=="Ammo":
			load_picture(id,rect.get_center(),minf(28,wide-5))
			if loaded[1]>=0:
				tally(loaded[1],rect,-1)
		elif id:
			icon(id,rect.get_center(),minf(28,wide-5))
			if id==book.TORCH and book.torches()>1:
				tally(book.torches(),rect)
		if on and i>6:
			draw_rect(Rect2(rect.position+Vector2(8,rect.size.y-4),Vector2(rect.size.x-16,2)),GOLD)
		# Eleven places leave a word little room (an ember and a tool).
		var letters := 11
		while letters>8 and measure(label,letters)>wide-1:
			letters -= 1
		words(label,Vector2(rect.position.x-4,rect.end.y+13),wide+5,letters,GOLD if on and i>6 else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	# What takes no room, for having an owner, has a page to itself.
	if KeyItems.summary(book):
		var said := KeyItems.summary(book)+"  ›"
		var rect := Rect2(LEFT,HIGH-38,ACROSS,28)
		controls[rect] = ["keys","page"]
		press(rect,said,rect.has_point(hover),true,14 if measure(said,14)<ACROSS-16 else 12)

# ---- key items

const PAD := 138.0           # the card at the foot, with what was said about it
const ROW := 48.0            # one of them, as long as there is room
const SNUG := 24.0           # and the least of it before they stand two by two

func draw_keys():
	var mine := KeyItems.carried(book)
	var asked := KeyItems.wanted(book,coast.today())
	var tools := KeyItems.tools(book)
	var heard := KeyItems.heard(book)
	var every := mine+asked+heard+tools
	if every.is_empty():
		glyph("keys",Vector2(WIDE*.5,210),54,Color("6d6549"))
		title("Nothing in your pocket",268,18,GOLD,0,int(WIDE))
		title("What you find for somebody is kept here, with",294,14,MUTED,0,int(WIDE))
		title("who asked for it, and what you’ve been lent.",314,14,MUTED,0,int(WIDE))
		return
	var foot := Rect2(LEFT,HIGH-18-PAD,ACROSS,PAD)
	var groups := [[mine,"In your pocket",1],[asked,"Still wanted",1],[heard,"Something you heard",1],[tools,"Your tools",2]].filter(func(group): return not group[0].is_empty())
	# However many there are, all of them show: two to a row when it gets crowded.
	var room := foot.position.y-58-30*groups.size()
	var deep := func() -> float: return minf(ROW,floorf(room/groups.reduce(func(sum,group): return sum+ceili(float(group[0].size())/group[2]),0)))
	if deep.call()<SNUG:
		for group in groups:
			group[2] = 2
	var step: float = deep.call()
	# The one under the pointer, or else the one chosen last.
	var shown: Dictionary = every[0]
	for one in every:
		if one.id==looked_at:
			shown = one
	var y := 58.0
	var rects := {}
	for group in groups:
		y += 16
		caption(group[1],LEFT,y,ACROSS)
		y += 10
		var wide: float = (ACROSS+4)/group[2]
		for i in group[0].size():
			rects[Rect2(LEFT+wide*(i%int(group[2])),y+step*int(i/float(group[2])),wide-4,step-4)] = group[0][i]
		y += step*ceili(float(group[0].size())/group[2])+4
	for rect in rects:
		controls[rect] = [rects[rect].id,"look"]
		if rect.has_point(hover):
			shown = rects[rect]
	for rect in rects:
		draw_key_item(rect,rects[rect],rects[rect]==shown,rects[rect] not in asked and rects[rect] not in heard)
	frame(foot,Color("0c1a18"),Color("5d5637"))
	key_picture(shown,foot.position+Vector2(28,28),34)
	words(shown.title,foot.position+Vector2(54,24),ACROSS-64,16,PAPER)
	words(shown.line+("  ·  "+KeyItems.trade(shown.who) if shown.who else ""),foot.position+Vector2(54,43),ACROSS-64,13,GOLD if shown.who else MUTED)
	# Whoever had a lot to say about it is written smaller, so that all of it can be read.
	var long := ThemeDB.fallback_font.get_multiline_string_size(shown.note,HORIZONTAL_ALIGNMENT_LEFT,ACROSS-28,13).y>ThemeDB.fallback_font.get_height(13)*4.5
	passage(shown.note,foot.position+Vector2(14,64 if long else 68),ACROSS-28,12 if long else 13,PAPER,5 if long else 4)

# What they have yet to find is only an outline.
func draw_key_item(rect: Rect2,one: Dictionary,on: bool,here: bool):
	frame(rect,Color("273e32") if on else DARK if here else Color.TRANSPARENT,GOLD if on else Color("706447") if here else Color("4b553f"))
	var middle := rect.get_center().y
	key_picture(one,Vector2(rect.position.x+24,middle),minf(30,rect.size.y-4),1.0 if here else .6)
	var from := rect.position.x+48
	var wide := rect.end.x-from-8
	var tint := GOLD if one.who else MUTED
	if rect.size.y>=40:
		snug(one.title,Vector2(from,middle-3),wide,16,PAPER)
		snug(one.line,Vector2(from,middle+15),wide,13,tint)
	elif rect.size.x<ACROSS:
		snug(one.title,Vector2(from,middle+5),wide,14,PAPER)
	else:
		snug(one.title,Vector2(from,middle+5),150,14,PAPER)
		snug(one.line,Vector2(from+156,middle+5),wide-156,13,tint)

func key_picture(one: Dictionary,at: Vector2,across: float,fade:=1.0):
	# These are small, so the dark ones want more light than goods do.
	var tint: Color = one.tint
	tint = Color(tint.lerp(Color.WHITE,clampf((.5-tint.get_luminance())*.9,0,1)),fade)
	if one.picture=="bow":
		draw_bow(at,across*.8,tint)
	else:
		glyph(one.picture,at,across,tint)

# How many, on a dark tag so it reads over any picture.
func tally(count: int,rect: Rect2,full:=Wardrobe.STACK):
	var wide := measure(str(count),12)+8
	draw_rect(Rect2(rect.end-Vector2(wide+2,17),Vector2(wide,15)),Color("0b1414e0"))
	words(str(count),Vector2(rect.end.x-wide-2,rect.end.y-5),wide,12,GOLD if count==full else PAPER,HORIZONTAL_ALIGNMENT_CENTER)

# The moonstone amulet is blue for as long as it works, and plain stone after that (amulet.gd).
func hue(id: String) -> Color:
	return Color(Amulet.SPENT) if id==Amulet.ITEM and not Amulet.works(book) else super.hue(id)

# After the slot in its card: garments are only for looks, and so is a moonstone amulet that
# has stopped working (amulet.gd).
func neck_note(id: String) -> String:
	if Wardrobe.ITEMS[id].slot!="Neck":
		return "  ·  Looks only"
	if id!=Amulet.ITEM:
		return ""
	return "  ·  Teaches you far more" if Amulet.works(book) else "  ·  A keepsake"

# How far the begun one has burned, in words, and how many are left besides.
func torch_note() -> String:
	var spare: int = book.torches()-1
	var words_: String = book.Torch.WORDS[book.torch_stage()]
	if book.Sunfire.hers(book):
		return book.Sunfire.WORDS.flame+(" "+words_+"." if words_ else "")
	if not words_:
		return Wardrobe.ITEMS[book.TORCH].note
	return words_+("." if spare<1 else ". Another at your belt." if spare==1 else ". %s more at your belt." % ["Two","Three","Four","Five"][mini(spare,5)-2])

# A tool in their hands, or what is on the hook.
func in_use(id: String) -> bool:
	return id==book.in_hands() or Tools.baits(id) and id==book.on_hook()

# What it is, in the line below its name.
func sort_of(id: String,item: Dictionary) -> String:
	var held: int = book.bag.get(id,0)
	if item.slot==Tools.SLOT:
		return "In your hands" if id==book.in_hands() else "Takes both hands"
	if item.slot:
		return ("Worn  ·  " if worn else "")+item.slot+neck_note(id)
	if item.get("hook",false):
		return "%s  ·  %d carried" % ["On your hook" if id==book.on_hook() else "For the hook",held]
	return ("Used up  ·  %d carried" if item.get("use",false) else "Trade good  ·  %d carried") % held

# What is said of a thing: in one line, or in two small ones where one would be too small
# to read. Returns how much lower what follows has to stand.
func remark(note: String,at: Vector2,wide: float) -> float:
	if measure(note,11)<=wide:
		snug(note,at,wide,13,MUTED)
		return 0.0
	passage(note,at-Vector2(0,4),wide,11,MUTED,2)
	return 9.0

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
	var lower := remark(torch_note() if item.slot=="Hand" else item.note,rect.position+Vector2(72,46),ACROSS-80)
	if item.slot=="Hand":
		var held: String = book.holding(selected)
		var ways := [["Left hand","Left"],["Right hand","Right"]]
		if held:
			ways = [["Right hand","Right"] if held=="Left" else ["Left hand","Left"],["Put out",""]]
			# From one that has burned low the next can be lit (torch.gd).
			if book.torch_stage()>=book.Torch.LITTLE and book.bag.has(selected):
				ways[0] = ["Light the next","next"]
		words("Lit, in your %s hand" % held.to_lower()+("  ·  Sword away" if held=="Right" else "") if held else "Either hand  ·  F lights it",rect.position+Vector2(72,66),ACROSS-84,13,GOLD)
		for i in 2:
			button(Rect2(ACTION.position+Vector2(i*(ACTION.size.x+8)*.5,0),Vector2((ACTION.size.x-8)*.5,ACTION.size.y)),ways[i][1],"hold",ways[i][0])
		return
	words(sort_of(selected,item),rect.position+Vector2(72,66+lower),ACROSS-84,13,GOLD)
	var half := (ACTION.size.x-8)*.5
	if by_chest and not worn:
		# Beside the chest, that is what somebody is there for.
		pair_of(ACTION,selected,book.bag.get(selected,0),["stow","Put one in the chest"],["stow_all","Put in all %d"])
	elif item.slot=="Neck" and selected!=Amulet.ITEM and not worn:
		# It may go to somebody else.
		button(Rect2(ACTION.position,Vector2(half,ACTION.size.y)),selected,"wear","Wear")
		button(Rect2(ACTION.position+Vector2(half+8,0),Vector2(half,ACTION.size.y)),selected,"one","Set it down")
	elif item.slot==Tools.SLOT:
		var out: bool = selected==book.in_hands()
		button(ACTION,selected,"away" if out else "take","Put away" if out else "Take in hand")
	elif item.slot:
		button(ACTION,selected,"bare" if worn else "wear","Take off" if worn else "Wear")
	elif item.get("hook",false):
		# Three things to do with it. The first is what it is for.
		var count: int = book.bag.get(selected,0)
		var on: bool = selected==book.on_hook()
		var third := (ACTION.size.x-16)/3.0
		button(Rect2(ACTION.position,Vector2(third,ACTION.size.y)),Tools.BREAD if on else selected,"use","Take it off" if on else "Use",count>0)
		button(Rect2(ACTION.position+Vector2(third+8,0),Vector2(third,ACTION.size.y)),selected,"one","Set one down",count>0)
		button(Rect2(ACTION.position+Vector2((third+8)*2,0),Vector2(third,ACTION.size.y)),selected,"all","Set down %d" % count,count>1)
	else:
		var count: int = book.bag.get(selected,0)
		button(Rect2(ACTION.position,Vector2(half,ACTION.size.y)),selected,"one","Set one down",count>0)
		if item.get("use",false):
			button(Rect2(ACTION.position+Vector2(half+8,0),Vector2(half,ACTION.size.y)),selected,"use","Put one on",count>0)
		else:
			button(Rect2(ACTION.position+Vector2(half+8,0),Vector2(half,ACTION.size.y)),selected,"all","Set down all %d" % count,count>1)

# ---- the sea chest

const APART := 8.0           # between the chest and the rest of the page
const DEEP := 7              # rows of six (content.gd MOST_IN_CHEST)

# Short enough to leave the prompt at the foot of the screen clear.
func leaf() -> Rect2:
	return Rect2(-WIDE-APART,0,WIDE,HIGH-34)

func berth(i: int) -> Rect2:
	return Rect2(leaf().position.x+LEFT+57*(i%6),116+46*int(i/6.0),51,40)

func draw_chest():
	var box: Dictionary = Wardrobe.GOODS.chest
	var held := heap(book.chest)
	var x := leaf().position.x+LEFT
	var full: bool = held.size()>=box.spaces
	frame(leaf(),INK,GOLD)
	glyph("chest",Vector2(x+13,30),24,GOLD)
	words(box.title,Vector2(x+34,36),ACROSS-34,17,GOLD)
	snug(box.note,Vector2(x,66),ACROSS,13,MUTED)
	draw_rect(Rect2(x,82,ACROSS,5),Color("0a1312"))
	draw_rect(Rect2(x,82,ACROSS*minf(1,float(held.size())/box.spaces),5),Color("dfa343") if full else Color("6f9a72"))
	words("%d of %d spaces" % [held.size(),box.spaces]+("  ·  Full" if full else ""),Vector2(x,105),230,13,Color("e3b169") if full else MUTED)
	words("Tap twice to move them all" if coast.touch else "Double-click moves them all",Vector2(x,105),ACROSS,12,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in DEEP*6:
		var rect := berth(i)
		if i>=held.size():
			if i<box.spaces:
				socket(rect,false)
			continue
		var cell: Dictionary = held[i]
		berths[rect] = cell.id
		socket(rect,cell.id==picked)
		icon(cell.id,rect.get_center()-Vector2(0,1),30)
		if not Wardrobe.ITEMS[cell.id].slot:
			tally(cell.count,rect,Wardrobe.stack(cell.id))
	var at := Rect2(x,berth(DEEP*6-1).end.y+12,ACROSS,124)
	frame(at,Color("0c1a18"),Color("5d5637"))
	if picked:
		var item: Dictionary = Wardrobe.ITEMS[picked]
		var count: int = book.chest[picked]
		icon(picked,at.position+Vector2(36,40),46)
		words(item.title,at.position+Vector2(72,27),ACROSS-84,17,PAPER)
		var lower := remark(item.note,at.position+Vector2(72,46),ACROSS-80)
		words("%d in the chest" % count,at.position+Vector2(72,66+lower),ACROSS-84,13,GOLD)
		pair_of(Rect2(at.position+Vector2(10,82),Vector2(ACROSS-20,32)),picked,count,["fetch","Take one out"],["fetch_all","Take out all %d"])
	else:
		passage("Choose something here to take it out, or in your satchel to put it in." if held else "Nothing in it yet. Choose something in your satchel to put it in.",at.position+Vector2(14,34),ACROSS-28,14,MUTED)

# One, or all of them. Only the first when there is no more than one to move.
func pair_of(rect: Rect2,id: String,count: int,one: Array,all: Array):
	if Wardrobe.ITEMS[id].slot:
		button(rect,id,one[0],one[1].replace(" one",""),count>0)
		return
	var half := Vector2((rect.size.x-8)*.5,rect.size.y)
	button(Rect2(rect.position,half),id,one[0],one[1],count>0)
	button(Rect2(rect.position+Vector2(half.x+8,0),half),id,all[0],all[1] % count,count>1)

# The sword and the ember are nobody's goods, but they can be looked at and put away.
func draw_belt_card(rect: Rect2):
	# A rod may be where the sword goes, and then the sword is away.
	var on := on_them("Sword" if selected=="sword" else "Ember")==selected
	emblem(selected,rect.position+Vector2(36,40),46,1.0,selected=="stone" and book.dark,book.Weapons.of(book.wielded()).picture if selected=="sword" else "")
	words(book.Weapons.of(book.wielded()).title if selected=="sword" else book.ember_title(),rect.position+Vector2(72,27),ACROSS-84,17,PAPER)
	snug("It comes out by itself when you strike." if selected=="sword" else "It has to be lit again. Ask Sella." if book.dark else "Hold it to offer care.",rect.position+Vector2(72,46),ACROSS-80,13,MUTED)
	words(("In your right hand" if selected=="sword" else "In your left hand") if on else "Put away",rect.position+Vector2(72,66),ACROSS-84,13,GOLD)
	button(ACTION,"off" if on else "on","blade" if selected=="sword" else "stone","Put away" if on else "Take in hand")

# ---- abilities

func draw_abilities():
	var y := 72.0
	# Room for one more than seven, if somebody has everything.
	var step := 54.0 if Deeds.listed(coast,"hands").size()+Deeds.listed(coast,"deeds").size()<=7 else 47.0
	for group in [["hands","In your hands"],["deeds","Things you can do"]]:
		caption(group[1],LEFT,y,ACROSS)
		y += 8
		for id in Deeds.listed(coast,group[0]):
			draw_ability(id,y)
			y += step
		y += 24
	passage("Drag one to the bar"+("" if coast.touch else ", or point at it and press 1 to 6")+". Drag it off the bar to clear a place.",Vector2(LEFT,HIGH-76),ACROSS,13,MUTED,2)
	button(Rect2(LEFT+ACROSS-132,HIGH-38,132,26),"","over","As it was at first",coast.bar.layout!=coast.bar.FIRST)

func draw_ability(id: String,y: float):
	var row := Rect2(LEFT-4,y,ACROSS+8,47)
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
	emblem(id,rect.get_center(),across,1.0,Deeds.dull(coast,id),Deeds.picture(coast,id))
	var n: int = coast.bar.key_of(id)
	if n>0 and not coast.touch:
		var tag := Rect2(rect.end-Vector2(15,15),Vector2(14,14))
		draw_rect(tag,Color("0b1414e0"))
		words(str(n),tag.position+Vector2(0,11),14,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)

# ---- ledger

func leaf_tab(rect: Rect2,id: String,label: String,on: bool):
	if not on:
		controls[rect] = [id,"leaf"]
	frame(rect,Color("27403a") if on else DARK,GOLD if on else Color("4b553f"))
	words(label,Vector2(rect.position.x,rect.position.y+19),rect.size.x,14,GOLD if on else PAPER if rect.has_point(hover) else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

# Under the chart: where they stand, and what they know about one class: the
# one under the pointer, or else their own.
func draw_chart():
	var on: String = chart.find(hover-chart.position)
	if on!=chart.chosen:
		chart.chosen = on
		chart.queue_redraw()
	var line := Lean.stand(book.lessons)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(LEFT+10,428),line,HORIZONTAL_ALIGNMENT_CENTER,ACROSS-20,16,3,PAPER)
	var about: Dictionary = Lean.DATA.classes[on if on else book.profession.to_lower()]
	var box := Rect2(LEFT,476,ACROSS,78)
	frame(box,DARK,Color("706447"))
	chart.emboss(self,about,box.position+Vector2(36,39),22)
	words(about.name,box.position+Vector2(74,28),ACROSS-86,18,GOLD)
	passage(about.note,box.position+Vector2(74,48),ACROSS-86,14,PAPER,2)
	title(Lean.DATA.ask,584,13,MUTED,0,int(WIDE))

# What a lesson in their ledger wears at: [how hard, which skills] (turning.gd).
func wears_at(skill: String) -> Array:
	for row in book.ledger_rows():
		if row[0]==skill and row.size()>4:
			return [row[3],row[4]]
	return [0,[]]

func draw_ledger():
	var count := "%d of %d" % [book.materials.size(),book.Training.SLOTS]
	if Lean.here(book):
		# Two leaves: what they are learning, and where it has led them.
		leaf_tab(Rect2(LEFT,51,ACROSS*.5-3,27),"books","Training  ·  "+count,not leaning)
		leaf_tab(Rect2(LEFT+ACROSS*.5+3,51,ACROSS*.5-3,27),"chart","Where you lean",leaning)
		if leaning:
			draw_chart()
			return
	else:
		words("Training materials",Vector2(LEFT,72),200,17,GOLD)
		words(count+" places",Vector2(LEFT,72),ACROSS,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	# Since 0.40 a set shows how far it has gone in words, not lesson counts,
	# and rows are compact so a larger ledger fits (wardrobe.gd ledger_rows).
	var y := 84.0
	var about: Dictionary = book.Training.TURNING.words
	var wears: Array = book.wearing()
	for row in book.ledger_rows():
		var skill: String = row[0]
		var teacher: String = row[1]
		var band: int = row[2]
		var active: bool = book.focus==skill
		# It would make them forget something, or is being forgotten for what they train now.
		var pulls: bool = row.size()>4 and row[3]
		var fades: bool = skill in wears[1]
		var third := ""
		if pulls:
			third = book.Turning.warning(book,"",[row[3],row[4]],1)
		elif fades:
			third = about.fading.format({"lesson":book.Training.title(book.focus)})
		frame(Rect2(LEFT,y,ACROSS,76),Color("3d2a1f") if active and pulls else Color("273e32") if active else Color("241812") if fades else DARK,
			RUST if pulls and (active or sure==skill) or fades else GOLD if active else Color("706447"))
		glyph(skill if PICTURES.has(skill) else "lesson",Vector2(LEFT+26,y+38),32,GOLD if active else Color("cdbf98"))
		var name_tag: String = book.Training.COURSES[teacher].name if teacher in book.Training.COURSES else "Legacy"
		words(book.Training.title(skill),Vector2(LEFT+52,y+(25 if third else 32)),150,17,GOLD if active else PAPER)
		var note: String = book.BANDS[mini(band,4)]
		if not teacher:
			note = "Restricted"
		elif band==5:
			note = "Mastered"
		elif band==4:
			note = "Spent · Train renews it" if Amulet.helps(book) else "Spent · see "+name_tag
		words(note+("" if band>=4 else "  ·  "+name_tag),Vector2(LEFT+52,y+(44 if third else 54)),162,13,MUTED)
		if third:
			snug(third,Vector2(LEFT+52,y+63),162,12,RUST)
		var right := LEFT+ACROSS-118
		if confirm==skill:
			button(Rect2(right,y+6,110,30),skill,"cancel","Keep")
			button(Rect2(right,y+40,110,30),skill,"remove","Remove set")
		elif sure==skill and not active:
			button(Rect2(right,y+6,110,30),skill,"cancel","Leave it")
			button(Rect2(right,y+40,110,30),skill,"train","Train anyway")
		else:
			if (band<4 or band==4 and Amulet.helps(book)) and teacher and not active:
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
		lines = ["Remove "+book.Training.title(confirm)+" materials?","Only unfinished progress will be lost."]
		tint = GOLD
	elif book.exhausted:
		lines = [book.Training.title(book.exhausted)+" materials exhausted","What you learn is saved for your next lesson." if Amulet.helps(book) else "Choose training or experience will be lost."]
		tint = GOLD
	elif sure or wears[0]:
		var which: String = sure if sure else book.focus
		lines = [book.Turning.warning(book,which,wears_at(which)),about.back if sure else about.stop]
		tint = RUST
	if tint==RUST:
		var points := 15
		while points>11 and measure(lines[0],points)>WIDE-24:
			points -= 1
		title(lines[0],540,points,tint,0,int(WIDE))
	else:
		title(lines[0],540,15,tint,0,int(WIDE))
	title(lines[1],562,14,MUTED if tint==MUTED else PAPER,0,int(WIDE))
