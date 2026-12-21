extends "res://vellum.gd"

signal choose(key: String)
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
var speaker := ""
var review := ""
var message := ""
var choices := {}
var sale_page := 0
# What the teacher offers, from Services.offers on the server or solo game.
var offers := []
var hover := Vector2.ZERO
var book

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	size = Vector2(416,482)
	position -= Vector2(440,241)
	mouse_exited.connect(func(): hover = Vector2.ZERO; queue_redraw())
	hide()

func begin(id,profile,context:={}):
	book = profile
	book.reviewing = ""
	review = ""
	speaker = id
	sale_page = 0
	offers = []
	# Online the server answers the greeting (shared.gd update_record).
	message = "…"
	if not book.viewing:
		var greeting: Dictionary = Services.greet(book,id,context)
		message = greeting.message
		offers = greeting.offers
	show()
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for rect in choices:
			if rect.has_point(event.position):
				if choices[rect]=="next_goods":
					sale_page += 1
					choices.clear()
					queue_redraw()
				else:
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
		if review in ["Healer","trial"]:
			option("practice","Try a moonstone on Sella’s hand",y+48)
		else:
			option("drill","Practise guarding a friend",y+48)
		if review=="trial":
			return
		option("pledge "+review,"Become a "+review+"   ·   Permanent",y+144)
		return
	for offer in offers:
		option(offer[0],offer[1],y)
		y += 48
	if speaker=="care" and offers.is_empty():
		if book.profession=="Traveller":
			for role in ["Fighter","Healer"]:
				option(role,"Tell me about the "+role,y)
				y += 48
		if book.stone:
			option("practice","Practise on Sella’s sore hand",y)
			y += 48
		option("aid","Tend my wounds",y)
		y += 48
	if speaker=="host" and book.wage_due():
		option("pay","About those rats…",y)
		y += 48
	if speaker=="factor":
		var goods := Wardrobe.PRICES.keys().filter(func(id): return book.bag.get(id,0)>0)
		var pages := maxi(1,ceili(goods.size()/2.0))
		sale_page %= pages
		for key in goods.slice(sale_page*2,sale_page*2+2):
			option(key,"Sell 1 %s  ·  %d glints  ·  Have %d"%[Wardrobe.ITEMS[key].title,Wardrobe.PRICES[key],book.bag[key]],y,pages==1)
			y += 80 if pages==1 else 48
		if pages>1:
			option("next_goods","More goods    %d / %d  ›"%[sale_page+1,pages],y)
			y += 48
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
