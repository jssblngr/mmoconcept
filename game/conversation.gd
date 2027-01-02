extends "res://vellum.gd"

# Talking to a resident (0.47). Who they are and what they say stay at the
# top. Below, what you can do is grouped by kind: decisions, lessons, care,
# things for sale, things to sell and questions. The top never moves and the
# rows keep their places while you deal, so repeated clicks stay safe.

signal choose(key: String)
signal asked(question: String)
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Hearsay = preload("res://hearsay.gd")
const Beckon = preload("res://beckon.gd")
const Angling = preload("res://angling.gd")
const Tools = preload("res://tools.gd")
const Neighbors = preload("res://neighbors.gd")
const Haul = preload("res://haul.gd")
const Named = preload("res://named.gd")
const Lean = preload("res://lean.gd")
const Chart = preload("res://chart.gd")
const Traveler = preload("res://traveler.gd")
const WIDE := 440.0
const LEFT := 16.0
const ROW := WIDE-2*LEFT
const TOP := 202.0        # where the first group starts
const MOST := 612.0       # tallest it gets, clear of the dock below
const LEAST := 252.0
const ON_STALL := 4       # goods shown at once
var speaker := ""
var review := ""
var message := ""
var choices := {}
var sale_page := 0
var ask_page := 0
# What the teacher offers, from Services.offers on the server or solo game.
var offers := []
var parting := ""        # what E does instead of saying farewell, to the small light
var dearer := 0         # what is asked on top, just now (services.gd)
var hover := Vector2.ZERO
var curious := ""        # what they can be asked about their class (lean.gd)
var book
# Goods they brought to sell, in the order shown. A kind stays listed once
# sold out, so nothing slides under the pointer.
var stall := []
# The choices in reading order, for the number keys.
var picks := []
# Open questions (muse.gd): shown only where the world offers them.
var asking := false
var question := LineEdit.new()
# Their likeness: the same figure who stands in the world.
var glass := SubViewport.new()
var sitter
var lens := Camera3D.new()
var manner := preload("res://player.gd").new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(WIDE,360)
	position = Vector2(position.x-WIDE-20,20)
	mouse_exited.connect(func(): hover = Vector2.ZERO; queue_redraw())
	glass.size = Vector2i(176,176)
	glass.own_world_3d = true
	glass.transparent_bg = true
	glass.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(glass)
	glass.add_child(lens)
	lens.fov = 24
	var lamp := DirectionalLight3D.new()
	glass.add_child(lamp)
	lamp.rotation_degrees = Vector3(-28,-32,0)
	lamp.light_color = PAPER
	lamp.light_energy = 1.2
	add_child(question)
	question.size = Vector2(ROW-126,34)
	question.max_length = preload("res://muse.gd").ASKED
	question.placeholder_text = "Ask anything  ·  answered by AI"
	question.add_theme_font_size_override("font_size",15)
	question.add_theme_color_override("font_color",PAPER)
	question.add_theme_color_override("font_placeholder_color",Color("a89f86"))
	for style in ["normal","focus"]:
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color("122620")
		edge.border_color = GOLD if style=="focus" else Color("796844")
		edge.set_border_width_all(1)
		edge.set_corner_radius_all(4)
		edge.content_margin_left = 12
		edge.content_margin_right = 12
		question.add_theme_stylebox_override(style,edge)
	question.text_submitted.connect(submit)
	# Enter asks and leaves you typing. Escape ends typing altogether, so the
	# next key is a command again.
	question.keep_editing_on_text_submit = true
	question.editing_toggled.connect(func(on): if not on: question.release_focus())
	question.hide()
	hidden.connect(func():
		question.release_focus()
		glass.render_target_update_mode = SubViewport.UPDATE_DISABLED
	)
	hide()

func submit(text: String):
	if text.strip_edges() and message!="…":
		message = "…"
		queue_redraw()
		asked.emit(text)
	question.clear()

func typing() -> bool:
	return visible and question.has_focus()

func begin(id,profile,context:={}):
	book = profile
	book.reviewing = ""
	review = ""
	speaker = id
	sale_page = 0
	ask_page = 0
	stall = []
	offers = []
	dearer = 0
	curious = ""
	# Online the server answers the greeting (shared.gd update_record).
	message = "…"
	if not book.viewing:
		var greeting: Dictionary = Services.greet(book,id,context)
		message = greeting.message
		offers = greeting.offers
		dearer = greeting.dearer
		if Services.allowed(book,id,context):
			curious = Lean.question(id)
	question.visible = asking
	question.clear()
	sit(id)
	show()
	fit(measure_up())
	queue_redraw()

# The small light in the village (beckon.gd). It says nothing, and there are two things to do
# about it. The one on E changes nothing. led: whether it leads them already.
func meet_light(profile,led: bool):
	book = profile
	review = ""
	speaker = Beckon.WHO
	offers = [["leave it",Beckon.DATA.leave]] if led else [["follow",Beckon.DATA.follow]]
	parting = Beckon.DATA.on if led else Beckon.DATA.leave
	message = Beckon.DATA.waits if led else Beckon.DATA.says
	question.visible = false
	question.clear()
	if sitter:
		sitter.queue_free()
		sitter = null
	show()
	fit(measure_up())
	queue_redraw()

# Head and shoulders, whatever their height.
func sit(id: String):
	if sitter:
		sitter.queue_free()
	var person: Dictionary = Residents.PEOPLE[id]
	sitter = Traveler.new()
	Neighbors.likeness(sitter,id)
	glass.add_child(sitter)
	Neighbors.figure(sitter,id)
	sitter.rotation.y = 2.86
	var tall: float = sitter.stature()*person.size.y
	# Small people have larger heads for their height; stand back for them.
	var near := lerpf(tall,1.0,.35)
	lens.position = Vector3(0,1.56*tall,1.72*near)
	lens.look_at(Vector3(0,1.5*tall,0))
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _process(dt):
	if visible and sitter:
		sitter.pose(Vector2.ZERO,dt,manner,false)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if choices.keys().any(func(r): return r.has_point(hover)) else Control.CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				take(choices[rect])
				break

func take(key: String):
	if key=="next_goods":
		sale_page += 1
		choices.clear()
		queue_redraw()
	elif key=="next_asks":
		ask_page += 1
		choices.clear()
		queue_redraw()
	else:
		choose.emit(key)

# A number key: the choice with that number beside it.
func pick(number: int) -> bool:
	if not visible or number<1 or number>picks.size():
		return false
	take(picks[number-1])
	return true

# ---------------------------------------------------------------- what is there to do

func row(kind: String,key: String,label: String,art:="speak",aside:="") -> Dictionary:
	return {"kind":kind,"key":key,"label":label,"art":art,"aside":aside}

# Everything on offer now, grouped: [[caption, [rows]]]. Nothing here decides
# anything; the answer to each key does (services.gd).
func groups() -> Array:
	if speaker==Beckon.WHO:
		return [["Decide",offers.map(func(o): return row("plain",o[0],o[1],"where" if o[0]=="follow" else "leave"))]]
	var person = Residents.PEOPLE[speaker]
	var out := []
	if review:
		var ways := [row("plain","later","Stay a Traveller for now","Traveller")]
		if review in ["Healer","trial"]:
			ways.append(row("plain","practice","Try an ember on Sella’s hand","stone"))
		else:
			ways.append(row("plain","drill","Practise guarding a friend","shield"))
		out.append(["Before you choose",ways])
		if review!="trial":
			out.append(["This cannot be undone",[row("vow","pledge "+review,"Become a "+review,review,"Permanent")]])
		return out
	# On the Slate goes one of these, and nothing else is talked about meanwhile (refuge.gd).
	if offers and offers.all(func(o): return o[0].begins_with(Wardrobe.Refuge.KEY)):
		return [["What did you do?",offers.map(func(o): return row("plain",o[0],o[1],"note"))]]
	var lessons := []
	var asks := []
	var acts := []
	var last := []           # to give back what they lent (tools.gd)
	var course: Dictionary = book.Training.COURSES.get(speaker,{})
	# Everything but what somebody may be missing (needs.gd).
	var business := offers.filter(func(o): return not Needs.is_ours(o[0]) and not o[0].begins_with(Tools.BACK))
	for offer in offers:
		if Needs.is_ours(offer[0]):
			(acts if offer[0]==Needs.GIVE else asks).append(row("plain",offer[0],offer[1]))
			continue
		if speaker==Wardrobe.Moonlight.POOL.keeper and Wardrobe.Moonlight.DATA.asked.has(offer[0]):
			asks.append(row("plain",offer[0],offer[1]))
			continue
		if offer[0].begins_with(Wardrobe.Loan.MARK):
			(acts if offer[0].ends_with(" yes") else asks).append(row("plain",offer[0],offer[1]))
			continue
		if offer[0].begins_with(Tools.BACK):
			last.append(row("plain",offer[0],offer[1]))
			continue
		if offer[0].begins_with("stray ") or offer[0]==Wardrobe.Sunfire.KEY or Wardrobe.Refuge.ours(offer[0]) or Wardrobe.Barley.ours(offer[0]) or Hearsay.ours(offer[0]):
			asks.append(row("plain",offer[0],offer[1]))
			continue
		var parts: PackedStringArray = offer[1].split("  ·  ")
		var aside := parts[1] if parts.size()>1 else ""
		if offer[0] in course.get("skills",{}):
			lessons.append(row("lesson",offer[0],parts[0],offer[0] if PICTURES.has(offer[0]) else "lesson",aside))
			# It would make them forget something (turning.gd).
			lessons[-1].pulls = offer.size()>2
		elif offer[0].begins_with(Services.PULLS):
			var skill: String = offer[0].trim_prefix(Services.PULLS)
			acts.append(row("vow",offer[0],offer[1],skill if PICTURES.has(skill) else "lesson"))
		elif offer[0]=="progress":
			asks.append(row("plain",offer[0],offer[1],"note"))
		elif offer[0]=="hilt":
			lessons.append(row("lesson",offer[0],parts[0],"sword",aside))
		else:
			acts.append(row("plain",offer[0],offer[1],"old_claw" if Named.ours(offer[0]) else {"harvest":"stone","cover":"shield","rush":"sword","map":"map","gate judge":"shield","gate pay":"glints"}.get(offer[0],"speak")))
	if acts:
		out.append(["Decide" if acts.size()>1 else "Do",acts])
	if lessons:
		out.append([course.get("calls","Training")+("  ·  "+book.Training.TURNING.words.marked if lessons.any(func(r): return r.get("pulls",false)) else ""),lessons])
	if book.profession=="Fighter" and book.has_ember() and course and course.lines.has("alone"):
		asks.append(row("plain","alone",course.lines.asks_alone,"stone"))
	if speaker==book.Training.CHAMPION.resident and book.profession=="Traveller" and business.is_empty():
		out.append(["Choose a path",[row("plain","Fighter","Tell me about the Fighter","Fighter")]])
	if speaker=="care" and business.is_empty():
		if book.profession=="Traveller":
			out.append(["Choose a path",[row("plain","Healer","Tell me about the Healer","Healer")]])
		var care := []
		if book.profession=="Fighter":
			if not book.has_ember():
				if book.coal_title()=="":
					asks.append(row("plain","coal",Coal.DATA.sella.asks_fighter,"stone"))
			elif not book.dark and book.ember()<Coal.BRIGHT:
				asks.append(row("plain","low",Coal.DATA.sella.asks_low,"stone"))
		if book.stone and book.ember()>0:
			care.append(row("plain","practice","Practise on Sella’s sore hand","stone"))
		care.append(row("plain","aid","Tend my wounds","aid"))
		out.append(["Care",care])
	if speaker=="host" and book.wage_due():
		asks.append(row("plain","pay","About those rats…","glints"))
	if speaker=="loom" and "root" in book.visits and "pattern" not in book.visits:
		asks.append(row("plain","root","Iri uses madder roots.","root"))
	if speaker=="quay" and Angling.has_rod(book):
		asks.append(row("plain",Angling.CRAFT,Angling.numbers().tarn.asks))
	var wares := []
	var theirs := []
	for key in Wardrobe.RODS:
		if Wardrobe.RODS[key].seller==speaker:
			# A rod they have already goes to the end, behind what they come back for.
			(theirs if book.owns(key) else wares).append(row("ware",key,Wardrobe.RODS[key].title))
	for key in Wardrobe.Weapons.sold_by(speaker):
		wares.append(row("ware",key,Wardrobe.Weapons.of(key).title))
	for key in Wardrobe.STOCK.get(speaker,{}):
		# What goes on a hook is nothing to somebody without a rod.
		if not Wardrobe.ITEMS[key].get("hook",false) or Angling.has_rod(book):
			wares.append(row("ware",key,Wardrobe.ITEMS[key].title+("  ·  %d" % Wardrobe.parcel(key) if Wardrobe.parcel(key)>1 else "")))
	for key in Wardrobe.BAGS:
		var sack: Dictionary = Wardrobe.BAGS[key]
		if sack.seller==speaker and (sack.spaces>book.spaces() or key==book.pack):
			wares.append(row("ware",key,"%s  ·  %d spaces" % [sack.title,sack.spaces]))
	for key in Wardrobe.CHARTS:
		if Wardrobe.CHARTS[key].seller==speaker:
			wares.append(row("ware",key,Wardrobe.CHARTS[key].title))
	wares.append_array(theirs)
	if wares:
		out.append(["For sale",wares])
	if speaker in ["factor",Wardrobe.Refuge.DATA.buyer]:
		var buyer: String = person.title.get_slice(" ",0)+" buys"
		for id in Wardrobe.PRICES:
			if book.bag.get(id,0)>0 and id not in stall:
				stall.append(id)
		var pages := maxi(1,ceili(float(stall.size())/ON_STALL))
		# Where there is no room for both at once, what they sell comes after the last page of
		# what they buy (0.100).
		var apart: bool = wares and stall and crowded(out,wares,person.topics.size()+asks.size())
		if apart:
			pages += 1
			sale_page %= pages
			var selling: Array = out.pop_back()
			if sale_page==pages-1:
				selling[0] += "  ·  %d of %d" % [pages,pages]
				selling.append("next_goods")
				out.append(selling)
		sale_page %= pages
		var goods := stall.slice(sale_page*ON_STALL,(sale_page+1)*ON_STALL).map(func(id): return row("sale",id,Wardrobe.ITEMS[id].title))
		if apart and sale_page==pages-1:
			pass
		elif goods:
			out.append([buyer+("" if pages==1 else "  ·  %d of %d" % [sale_page+1,pages]),goods,"next_goods" if pages>1 else ""])
		else:
			out.append([buyer+" trade goods. You have none to sell yet.",[]])
	for topic in person.topics:
		asks.append(row("plain",topic,topic))
	if curious:
		asks.append(row("plain",curious,curious))
	if Haul.PLAN.asked.has(speaker):
		asks.append(row("plain",Haul.PLAN.asked.question,Haul.PLAN.asked.question))
	asks.append_array(last)
	if asks:
		out.append(["Ask",asks])
	shelve(out)
	return out

# Whether what they sell and what they buy are too tall together, with each list as short as
# shelve() can make it.
func crowded(out: Array,wares: Array,questions: int) -> bool:
	var trial := out.filter(func(group): return group[0]!="For sale")
	trial.append(["",wares.slice(0,2)])
	trial.append(["",stall.slice(0,ON_STALL).map(func(id): return row("sale",id,""))])
	if questions:
		trial.append(["",range(mini(2,questions)).map(func(_i): return row("plain","",""))])
	# Nib with three goods and a question is eight over, and has always been left so.
	return height(trial)>MOST+8

# With more to sell and say than fits, the goods wait on further pages, and
# then the questions, so nothing ever hides behind the Farewell (0.55, 0.62).
func shelve(out: Array):
	sale_page = turn(out,"For sale","ware","next_goods",sale_page)
	ask_page = turn(out,"Ask","plain","next_asks",ask_page)

# Cuts one group into pages if everything together is too tall. The page shown.
func turn(out: Array,name_tag: String,kind: String,key: String,page: int) -> int:
	var over := height(out)-MOST
	for group in out:
		if over>0 and group[0]==name_tag:
			var each := maxi(2,group[1].size()-ceili(over/(TALL[kind]+4)))
			var pages := ceili(float(group[1].size())/each)
			if pages<2:
				return page
			page %= pages
			group[0] = "%s  ·  %d of %d" % [name_tag,page+1,pages]
			group[1] = group[1].slice(page*each,(page+1)*each)
			group.append(key)
	return page

const TALL := {"plain":36.0,"lesson":38.0,"ware":46.0,"sale":42.0,"vow":48.0}
const HEADING := 24.0
const APART := 6.0

func measure_up() -> float:
	return height(groups())

func height(list: Array) -> float:
	var y := TOP
	for group in list:
		y += HEADING
		for r in group[1]:
			y += TALL[r.kind]+4
		y += APART
	return y+FOOT

const FOOT := 50.0

# Only the bottom edge moves, so what is above stays under the pointer.
func fit(tall: float):
	size.y = clampf(tall,LEAST,MOST)
	question.position = Vector2(LEFT,size.y-48)

# ---------------------------------------------------------------- drawing

func _draw():
	if speaker=="":
		return
	choices.clear()
	picks.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	header()
	speech()
	var y := TOP
	for group in groups():
		var key := 126.0 if group[1].any(func(r): return leans(r)) else 0.0
		caption(group[0],LEFT+2,y+15,ROW-2-key-(78 if group.size()>2 and group[2] else 0))
		if key:
			legend(Vector2(LEFT+ROW-key+10,y+11))
		if group.size()>2 and group[2]:
			var more := Rect2(LEFT+ROW-68,y-2,68,24)
			choices[more] = group[2]
			press(more,"More  ›",more.has_point(hover),true,13)
		y += HEADING
		for r in group[1]:
			line(r,Rect2(LEFT,y,ROW,TALL[r.kind]))
			y += TALL[r.kind]+4
		y += APART
	if not is_equal_approx(clampf(y+FOOT,LEAST,MOST),size.y):
		fit.call_deferred(y+FOOT)
	var bye := Rect2(LEFT+ROW-118,size.y-48,118,34) if asking else Rect2(LEFT,size.y-48,ROW,34)
	choices[bye] = "leave"
	frame(bye,Color("2b3f35") if bye.has_point(hover) else DARK,GOLD if bye.has_point(hover) else Color("796844"))
	hint("E",bye)
	if not asking:
		glyph("where" if speaker==Beckon.WHO and parting==Beckon.DATA.on else "leave",Vector2(LEFT+44,bye.get_center().y),18,MUTED)
	words(parting if speaker==Beckon.WHO else "Farewell",Vector2(bye.position.x+(36 if asking else 66),bye.get_center().y+6),200,15,PAPER)

func header():
	if speaker==Beckon.WHO:
		var middle := Vector2(LEFT+41,53)
		frame(Rect2(LEFT,12,82,82),Color("0d1d24"),Color("8d7847"))
		for ring in [[34.0,"8fd8ff14"],[25.0,"8fd8ff22"],[16.0,"a9e4ff3c"],[9.0,"d2f3ffa0"],[4.5,"ffffff"]]:
			draw_circle(middle,ring[0],Color(ring[1]))
		words(Beckon.DATA.title,Vector2(114,60),280,25,GOLD)
		var shut := Rect2(WIDE-42,12,30,30)
		choices[shut] = "leave"
		glyph("close",shut.get_center(),16,PAPER if shut.has_point(hover) else MUTED)
		return
	var person = Residents.PEOPLE[speaker]
	var parts: PackedStringArray = person.title.split("  ·  ")
	var seat := Rect2(LEFT,12,82,82)
	frame(seat,Color("1b322c"),Color("8d7847"))
	draw_circle(seat.get_center()+Vector2(0,4),34,Color("e9ad4614"))
	draw_texture_rect(glass.get_texture(),seat.grow(-1),false)
	words(parts[0],Vector2(114,42),230,25,GOLD)
	var trade := parts[1] if parts.size()>1 else ""
	words(trade,Vector2(114,64),300,15,MUTED)
	# What they are, once somebody has been told (lean.gd).
	var kind := Lean.stands_for(book,speaker) if Lean.here(book) else ""
	if kind and not Lean.DATA.classes[kind].name in trade:
		var about: Dictionary = Lean.DATA.classes[kind]
		var from := 114+measure(trade,15)+12
		Chart.emboss(self,about,Vector2(from+9,59),9)
		words(about.name,Vector2(from+24,64),WIDE-LEFT-from-24,15,Chart.tint(about.spot).lightened(.25))
	glyph("glints",Vector2(123,83),16,GOLD)
	words(Services.glints(book.glints)+" in your purse",Vector2(136,88),200,13,PAPER)
	var close := Rect2(WIDE-42,12,30,30)
	choices[close] = "leave"
	glyph("close",close.get_center(),16,PAPER if close.has_point(hover) else MUTED)

func speech():
	var box := Rect2(LEFT,102,ROW,92)
	frame(box,Color("0b1a18"),Color("39463a"))
	draw_rect(Rect2(LEFT+1,108,3,80),GOLD)
	var font := ThemeDB.fallback_font
	var points := 16
	# They speak of keys, which a phone hasn't got.
	var said := Touch.plain(message) if Touch.here() else message
	while points>12 and font.get_multiline_string_size(said,HORIZONTAL_ALIGNMENT_LEFT,ROW-36,points).y>84:
		points -= 1
	passage(said,Vector2(LEFT+20,102+5+font.get_ascent(points)),ROW-36,points,PAPER)

# The key that picks a row, small at its left.
func hint(key: String,rect: Rect2):
	if Touch.here():
		return
	words(key,Vector2(rect.position.x+4,rect.get_center().y+5),22,12,Color("8f8866"),HORIZONTAL_ALIGNMENT_CENTER)

func line(r: Dictionary,rect: Rect2):
	if r.kind=="sale":
		sale(r,rect)
		return
	choices[rect] = r.key
	picks.append(r.key)
	var hot := rect.has_point(hover)
	var middle := rect.get_center().y
	var vow: bool = r.kind=="vow"
	frame(rect,Color("4a3a24") if vow and hot else Color("33291c") if vow else Color("2f473a") if hot else Color("1a2e29"),GOLD if hot or vow else Color("9c5f45") if r.get("pulls",false) else Color("4b553f"))
	hint(str(picks.size()),rect)
	if r.kind=="ware":
		ware(r,rect)
		return
	glyph(r.art,Vector2(LEFT+44,middle),22 if r.kind!="plain" else 19,GOLD if r.kind!="plain" else MUTED)
	var closed: bool = r.aside in ["Nothing more","Mastered"]
	words(r.label,Vector2(LEFT+66,middle+6),ROW-76,16,MUTED if closed else PAPER)
	var until := LEFT+ROW-12
	if leans(r):
		Chart.small(self,Vector2(rect.end.x-27,middle),34,Lean.place(r.key),Lean.spot(book.lessons))
		until -= 42
	if r.aside:
		var from := LEFT+66+measure(r.label,16)+14
		var points := 13
		while points>11 and measure(r.aside,points)>until-from:
			points -= 1
		words(r.aside,Vector2(from,middle+5),until-from,points,GOLD if vow or r.aside=="Renew materials" else RUST if r.get("pulls",false) else MUTED,HORIZONTAL_ALIGNMENT_RIGHT)

# Whether a small chart stands beside it: every lesson, in solo play, but for those
# of somebody who would rather it weren’t known.
func leans(r: Dictionary) -> bool:
	return r.kind=="lesson" and r.key!="hilt" and Lean.here(book) and not book.Training.COURSES[speaker].requires.has("moonlit")

func legend(from: Vector2):
	draw_circle(from,3.2,Chart.SUN)
	words("lesson",from+Vector2(8,4),50,12,MUTED)
	draw_arc(from+Vector2(62,0),4,0,TAU,24,PAPER,1.5,true)
	words("you",from+Vector2(71,4),40,12,MUTED)

func ware(r: Dictionary,rect: Rect2):
	var sack: bool = Wardrobe.BAGS.has(r.key)
	var chart: bool = Wardrobe.CHARTS.has(r.key)
	var rod: bool = Wardrobe.RODS.has(r.key)
	var arm: bool = r.key in Wardrobe.Weapons.sold_by(speaker)
	var thing: Dictionary = Wardrobe.Weapons.of(r.key) if arm else Wardrobe.RODS[r.key] if rod else Wardrobe.CHARTS[r.key] if chart else Wardrobe.BAGS[r.key] if sack else Wardrobe.ITEMS[r.key]
	var price: int = thing.sold[speaker].price if arm else thing.price if sack or chart or rod else Wardrobe.STOCK[speaker][r.key]+dearer
	var refused := ""
	var note: String = thing.note
	if sack:
		if r.key==book.pack:
			refused = "Yours"
		for item in thing.needs:
			note = "Also %d %s. You have %d." % [thing.needs[item],Wardrobe.ITEMS[item].title.to_lower(),book.bag.get(item,0)]
	elif arm:
		refused = "Owned" if r.key in book.arms else ""
		for other in thing.beside:
			if other in book.arms:
				note = thing.beside[other]
	elif chart:
		refused = "Owned" if book.has_chart(r.key) else ""
	elif rod:
		refused = "Yours" if book.owns(r.key) else ""
	elif not thing.slot:
		note = "%s %d carried." % [thing.note,book.bag.get(r.key,0)]
	elif r.key==book.TORCH:
		note = "%s You have %d." % [thing.note,book.torches()]
		refused = "Belt full" if book.has_enough(r.key) else ""
	elif book.worn.values().has(r.key) or book.bag.has(r.key):
		refused = "Owned"
	elif Wardrobe.barred(r.key,book.body):
		refused = "Won’t fit you"
	var spot := Rect2(rect.position+Vector2(26,4),Vector2(38,38))
	frame(spot,DARK,Color("5d5637"))
	if chart:
		glyph("map",spot.get_center(),27,Color(Color(thing.color).lightened(.35),.5 if refused else 1.0))
	elif arm:
		glyph(thing.picture,spot.get_center(),27,Color(Color("d8d4c4"),.5 if refused else 1.0))
	else:
		icon(r.key,spot.get_center(),29,.5 if refused else 1.0)
	words(r.label,rect.position+Vector2(74,20),240,16,MUTED if refused else PAPER)
	snug(note,rect.position+Vector2(74,37),ROW-82,12,MUTED)
	var right := rect.end.x-12
	var level := rect.position.y+14
	if refused:
		words(refused,Vector2(right-100,level+5),100,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		glyph("glints",Vector2(right-9,level),18,GOLD)
		words(str(price),Vector2(right-64,level+6),42,17,PAPER if book.glints>=price else Color("e08a6a"),HORIZONTAL_ALIGNMENT_RIGHT)

func sale(r: Dictionary,rect: Rect2):
	var held: int = book.bag.get(r.key,0)
	var price: int = Wardrobe.PRICES[r.key]
	var lot := Wardrobe.lot(r.key)
	var takes: int = book.sellable(r.key)
	frame(rect,Color("1a2e29"),Color("4b553f"))
	picks.append(r.key)
	hint(str(picks.size()),rect)
	icon(r.key,Vector2(LEFT+46,rect.get_center().y),28,1.0 if held else .4)
	words(r.label,rect.position+Vector2(68,19),150,15,PAPER if held else MUTED)
	words(("%d held  ·  %d each" % [held,price] if lot==1 else "%d held  ·  %d for %d" % [held,lot,price]) if held else "All sold",rect.position+Vector2(68,36),150,12,MUTED)
	var one := Rect2(rect.end.x-186,rect.position.y+6,68,30)
	var every := Rect2(rect.end.x-112,rect.position.y+6,104,30)
	if held:
		# Too few to sell are still answered: he says how many he takes.
		choices[one] = r.key
		choices[every] = Services.ALL+r.key
	press(one,"Sell %d" % lot,one.has_point(hover),takes>0)
	press(every,("Sell all  ·  %d" if takes==held else "Sell %d  ·  %%d" % takes) % Wardrobe.worth(r.key,takes) if takes else "Sell all",every.has_point(hover),takes>0)
