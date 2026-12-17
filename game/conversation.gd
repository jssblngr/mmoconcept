extends "res://vellum.gd"

signal choose(key: String)
const Residents = preload("res://residents.gd")
var speaker := ""
var review := ""
var message := ""
var choices := {}
var hover := Vector2.ZERO
var book

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	size = Vector2(416,482)
	position -= Vector2(440,241)
	mouse_exited.connect(func(): hover = Vector2.ZERO; queue_redraw())
	hide()

func begin(id,profile):
	book = profile
	book.reviewing = ""
	review = ""
	speaker = id
	message = Residents.PEOPLE[id].hello
	if id=="care" and book.profession=="Traveller":
		message = "You’ve seen a hunt. Will you stand in front or put someone back on their feet? Ask me about either path." if book.practice else preload("res://content.gd").hint("sella_first_hunt")
	if id in Wardrobe.Training.COURSES:
		var role = Wardrobe.Training.COURSES[id].role
		if role and role!=book.profession:
			message = "I teach "+role+"s. Bram teaches everyone in the yard. Sella can help you choose a path."
	if id in book.visits:
		message = "Welcome back. "+message
	else:
		book.visits.append(id)
	show()
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				choose.emit(choices[rect])
				break

func option(key,label,y,goods:=false):
	var rect := Rect2(17,y,382,74 if goods else 41)
	choices[rect] = key
	frame(rect,Color("384934") if rect.has_point(hover) else Color("1d332e"),GOLD if rect.has_point(hover) else Color("796844"))
	if goods:
		icon(key,Vector2(48,y+37))
		title(label,y+28,16,GOLD,73,318)
		title(Wardrobe.ITEMS[key].note,y+53,13,PAPER,73,318)
	else:
		title(label,y+26,16,PAPER,17,382)

func _draw():
	if speaker=="":
		return
	var person = Residents.PEOPLE[speaker]
	choices.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	frame(Rect2(6,6,404,470),Color.TRANSPARENT,Color("615638"))
	title(person.title,42,22,GOLD,0,416)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(26,80),message,HORIZONTAL_ALIGNMENT_LEFT,364,16,5,PAPER)
	var y := 176
	if review:
		option("later","Stay a Traveller for now",y)
		option("pledge "+review,"Become a "+review+"   ·   Permanent",y+144)
		return
	if speaker in Wardrobe.Training.COURSES:
		var course = Wardrobe.Training.COURSES[speaker]
		if course.role in ["",book.profession]:
			for skill in course.skills:
				var label: String = course.skills[skill]
				if skill=="Vanguard" and not Wardrobe.Training.eligible(book.profession,skill,book.lessons):
					label = "Finish Bram’s Fitness"
				elif skill=="Fitness" and book.level(skill)>=Wardrobe.Training.FITNESS_CAP:
					label = "Mastered"
				elif skill in book.materials:
					label = "In ledger" if book.materials[skill]>book.level(skill) else "Renew materials"
				option(skill,skill+"  ·  "+label,y)
				y += 48
	if speaker=="care":
		if book.profession=="Traveller":
			for role in ["Fighter","Healer"]:
				option(role,"Tell me about the "+role,y)
				y += 48
		if book.stone:
			option("practice","Practise on Sella’s sore hand",y)
			y += 48
		option("aid","Tend my wounds",y)
		y += 48
	if speaker=="host" and not book.paid and book.rats>=3:
		option("pay","About those rats…",y)
		y += 48
	if speaker=="factor":
		# Since 0.39 Nib buys eight goods; the panel has room for two, so it
		# offers what you carry, two kinds at a time, in data order.
		var offered := 0
		for key in Wardrobe.PRICES:
			if book.bag.get(key,0)<=0 or offered>=2:
				continue
			option(key,"Sell 1 %s  ·  %d glints  ·  Have %d"%[Wardrobe.ITEMS[key].title,Wardrobe.PRICES[key],book.bag.get(key,0)],y,true)
			y += 80
			offered += 1
	if speaker=="loom" and "root" in book.visits and "pattern" not in book.visits:
		option("root","Iri uses madder roots.",y)
		y += 48
	for key in Wardrobe.STOCK.get(speaker,{}):
		var price: int = Wardrobe.STOCK[speaker][key]
		var label := "Buy  ·  1 glint" if price==1 else "Buy  ·  %d glints"%price
		if book.worn.values().has(key) or book.bag.has(key):
			label = "Owned"
		if label!="Owned" and Wardrobe.ITEMS[key].slot=="Mantle" and "pattern" not in book.visits:
			label = "Carriers only"
		option(key,Wardrobe.ITEMS[key].title+"    "+label,y,true)
		y += 80
	for topic in person.topics:
		option(topic,topic,y)
		y += 48
	option("leave","Farewell      ·      %d glints in purse"%book.glints,422)
