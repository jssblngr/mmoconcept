extends "res://vellum.gd"

# The reading screen (0.125): a book lies open over the world, two pages at a time. What is
# in it stands in data/books.json, and it is read from a stand in the world
# (world/pieces/reading_stand.gd), by whoever comes up to one and presses E.
#
# It is only a picture. Nothing is sent, kept or given, so a server never hears of it, and the
# world goes on behind it: whoever is hurt, threatened or moved away puts it down.
#
# A page is set by hand in the data and has to fit, on everybody's computer alike. So the
# letters come with the game and are measured here (lay), and tests/books.gd turns every page.

const Content = preload("res://content.gd")
const FOLDER := "res://art/books/"
const PAGE := Vector2(436,584)
const RIM := 15.0                  # of the boards beyond the pages
const TOP := 42.0
const FOOT := 44.0
const OUTSIDE := 44.0
const INSIDE := 36.0               # toward the spine
const WIDE := PAGE.x-OUTSIDE-INSIDE
const HIGH := PAGE.y-TOP-FOOT
const SHEET := Color("ecdcb6")
const PRINT := Color("33241a")
const FAINT := Color("806a4c")
const TURN := .34                  # seconds for a leaf to go over
const LINE := 1.30                 # from one line to the next, in sizes
const SIZE := 18
const CAP := .636                  # how tall a capital of these letters is, in sizes
# The triangle as the ledger has it (chart.gd): study at the top, fighting left, healing right.
const KINDS := ["Study","Fighting","Healing"]
const NAMES := ["Moon","Earth","Sun"]

static var faces := {}
var id := ""
var book := {}
var at := 0                        # the page on the left, counted from 0
var was := 0                       # and before the leaf went over
var gone := 1.0                    # how far it has, 0 to 1
var marks := {}                    # where each was left open, until the game is closed
var hover := ""                    # "back", "on", "close" or nothing
var laid := {}                     # a page's pieces, once they are measured
var place := Transform2D.IDENTITY  # where the text of the page being drawn begins

func _ready():
	hide()
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

static func known(which: String) -> bool:
	return Content.data("books").has(which)

# Regular, slanted and heavy. Alegreya, by Huerta Tipográfica (CREDITS.md).
static func face(kind: String) -> Font:
	if faces.is_empty():
		for each in [["","alegreya"],["slanted","alegreya-italic"],["heavy","alegreya-bold"]]:
			faces[each[0]] = load(FOLDER+each[1]+".woff2")
	return faces[kind]

func begin(which: String):
	if not known(which):
		return
	id = which
	book = Content.data("books")[which]
	at = clampi(marks.get(which,0),0,last())
	was = at
	gone = 1.0
	hover = ""
	laid = {}
	show()
	queue_redraw()

func finish():
	if not visible:
		return
	marks[id] = at
	hide()
	set_process(false)

# The left page of the last opening.
func last() -> int:
	return maxi(0,(book.pages.size()-1)/2*2)

# One leaf on, or back. Past either end nothing happens.
func turn(way: int) -> bool:
	var next := at+2*signi(way)
	if not visible or next<0 or next>last():
		return false
	was = at
	at = next
	gone = 0.0
	set_process(true)
	queue_redraw()
	return true

# A key while it is open. Whatever it has no use for is the game's again: M puts the book
# back and opens the map (coast.gd open_page).
func key(code: int) -> bool:
	if not visible:
		return false
	match code:
		KEY_LEFT, KEY_PAGEUP: turn(-1)
		KEY_RIGHT, KEY_PAGEDOWN, KEY_SPACE: turn(1)
		KEY_E, KEY_ESCAPE: finish()
		_: return false
	return true

func _process(dt: float):
	gone = minf(1.0,gone+dt/TURN)
	if gone>=1.0:
		set_process(false)
	queue_redraw()

# ---------------------------------------------------------------- the pointer

# Both pages and the boards, in the middle of the screen and a little above it: the keys
# stand below.
func boards() -> Rect2:
	var much := Vector2(PAGE.x*2,PAGE.y)+Vector2.ONE*2*RIM
	return Rect2(((size-much)*.5-Vector2(0,12)).round(),much)

func cross() -> Rect2:
	var all := boards()
	return Rect2(all.end.x+10,all.position.y,34,34)

func over(p: Vector2) -> String:
	var all := boards()
	if cross().has_point(p):
		return "close"
	if not all.has_point(p):
		return ""
	return "back" if p.x<all.get_center().x else "on"

func _gui_input(event):
	if event is InputEventMouseMotion:
		var now := over(event.position)
		if now!=hover:
			hover = now
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if now=="close" or now=="back" and at>0 or now=="on" and at<last() else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				match over(event.position):
					"back": turn(-1)
					"on": turn(1)
					_: finish()
			MOUSE_BUTTON_WHEEL_UP: leaf_by_wheel(-1)
			MOUSE_BUTTON_WHEEL_DOWN: leaf_by_wheel(1)
	accept_event()

# A trackpad sends dozens of these. One leaf at a time.
func leaf_by_wheel(way: int):
	if gone>=1.0:
		turn(way)

# ---------------------------------------------------------------- setting a page

# Everything on it with its place, from the top of the text down, and how far down it goes.
func lay(pieces: Array) -> Dictionary:
	var out := []
	var y := 0.0
	for i in pieces.size():
		var piece: Dictionary = pieces[i]
		if piece.has("space"):
			y += piece.space
		elif piece.has("title"):
			y = set_lines(out,piece.title,y,{"kind":"heavy","size":27,"centre":true,"line":1.12})+6
		elif piece.has("by"):
			y = set_lines(out,piece.by,y,{"kind":"slanted","size":16,"centre":true,"colour":FAINT,"inset":24.0})+12
		elif piece.has("head"):
			y = set_lines(out,piece.head,y+(8 if i else 0),{"kind":"heavy","size":19,"colour":board().darkened(.15)})+5
		elif piece.has("big"):
			y = big(out,piece.big,y)+9
		elif piece.has("text"):
			y = set_lines(out,piece.text,y,{})+9
		elif piece.has("item"):
			out.append({"what":"dot","at":Vector2(6,y+SIZE*LINE*.5)})
			y = set_lines(out,piece.item,y,{"inset_left":19.0})+6
		elif piece.has("warn"):
			y = set_lines(out,piece.warn,y,{"kind":"heavy","size":25,"centre":true,"colour":Color("6e1f1f")})+8
		elif piece.has("rule"):
			out.append({"what":"rule","at":Vector2(WIDE*.5,y+10)})
			y += 24
		elif piece.has("picture") or piece.has("figure"):
			y = picture_at(out,piece,y)
	return {"pieces":out,"high":y}

func picture_at(out: Array,piece: Dictionary,y: float) -> float:
	var much := Vector2(WIDE,piece.tall)
	if piece.has("picture"):
		var art: Texture2D = load(FOLDER+piece.picture+".jpg")
		var whole := art.get_size()
		much = whole*minf((WIDE+20)/whole.x,piece.tall/whole.y)
		out.append({"what":"picture","art":art,"rect":Rect2(Vector2((WIDE-much.x)*.5,y),much)})
	else:
		out.append({"what":piece.figure,"rect":Rect2(0,y,WIDE,piece.tall)})
	y += much.y+7
	if piece.has("says"):
		y = set_lines(out,piece.says,y,{"kind":"slanted","size":14,"centre":true,"colour":FAINT.darkened(.15),"inset":10.0,"line":1.2})
	return y+11

# The first letter is three lines tall and the words go round it.
func big(out: Array,value: String,y: float) -> float:
	var letter := value.left(1)
	var tall := roundi((SIZE*LINE*2)/CAP+SIZE)
	var across := face("heavy").get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,tall).x
	out.append({"what":"word","at":Vector2(0,y+SIZE*LINE*2+SIZE),"says":letter,"kind":"heavy","size":tall,"colour":board()})
	return set_lines(out,value.substr(1),y,{"beside":[3,across+5]})

# Broken into lines. *Stars* make it slanted. The right edge is left uneven: with so few
# words to a line, letting them out to both edges leaves holes.
func set_lines(out: Array,value: String,y: float,how: Dictionary) -> float:
	var kind: String = how.get("kind","")
	var big_: int = how.get("size",SIZE)
	var step: float = big_*how.get("line",LINE)
	var inset: float = how.get("inset",0.0)
	var from: float = inset+how.get("inset_left",0.0)
	var beside: Array = how.get("beside",[0,0.0])
	var gap := face(kind).get_string_size(" ",HORIZONTAL_ALIGNMENT_LEFT,-1,big_).x
	var words_ := []
	var slanted := false
	for word in value.split(" ",false):
		var opens := word.begins_with("*")
		var bare := word.replace("*","")
		if opens:
			slanted = true
		# What follows the star stands upright: the colon after a term, a full stop.
		var closes := word.find("*",1 if opens else 0)
		var parts := []
		if closes>=0 and slanted:
			var head := word.substr(1 if opens else 0,closes-(1 if opens else 0))
			parts = [[head,"slanted"],[word.substr(closes+1),kind]]
			slanted = false
		else:
			parts = [[bare,"slanted" if slanted else kind]]
		var wide := 0.0
		var made := []
		for part in parts:
			if part[0]=="":
				continue
			made.append([part[0],part[1],wide])
			wide += face(part[1]).get_string_size(part[0],HORIZONTAL_ALIGNMENT_LEFT,-1,big_).x
		words_.append([made,wide])
	var i := 0
	var line := 0
	while i<words_.size():
		var start: float = from+(beside[1] if line<beside[0] else 0.0)
		var room: float = WIDE-inset-start
		var used: float = words_[i][1]
		var j := i+1
		while j<words_.size() and used+gap+words_[j][1]<=room:
			used += gap+words_[j][1]
			j += 1
		var x: float = start
		if how.get("centre",false):
			x += (room-used)*.5
		for k in range(i,j):
			for part in words_[k][0]:
				out.append({"what":"word","at":Vector2(x+part[2],y+big_*1.0),"says":part[0],"kind":part[1],"size":big_,"colour":how.get("colour",PRINT)})
			x += words_[k][1]+gap
		y += step
		line += 1
		i = j
	# Beside a tall letter it takes its three lines, whatever there is to say.
	return y+maxi(0,beside[0]-line)*step

func board() -> Color:
	return Color(book.cover)

# ---------------------------------------------------------------- drawing it

func _draw():
	if not book:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.03,0.03,.62))
	var all := boards()
	var cover := StyleBoxFlat.new()
	cover.bg_color = board()
	cover.border_color = board().darkened(.45)
	cover.set_border_width_all(2)
	cover.set_corner_radius_all(9)
	cover.shadow_color = Color(0,0,0,.55)
	cover.shadow_size = 22
	cover.shadow_offset = Vector2(0,8)
	draw_style_box(cover,all)
	draw_rect(all.grow(-6),board().lightened(.16),false,1.2)
	var spine := Vector2(all.get_center().x,all.position.y+RIM)
	draw_rect(Rect2(spine.x-13,all.position.y+2,26,all.size.y-4),board().darkened(.28))
	# The leaves beneath, fewer on the side that is nearly read.
	var through := float(at)/maxi(1,last()) if last() else .5
	for side in [-1,1]:
		var many := 1+roundi(4*(through if side<0 else 1.0-through))
		for i in range(many,0,-1):
			var edge := Rect2(spine.x-PAGE.x-i*1.6 if side<0 else spine.x,spine.y+i*.7,PAGE.x+i*1.6,PAGE.y)
			draw_rect(edge,SHEET.darkened(.10+.07*(i%2)))
	var left := at
	var right := at+1
	if gone<1.0:
		if at>was:
			left = was
		else:
			right = was+1
	leaf(left,-1,spine,1.0)
	leaf(right,1,spine,1.0)
	if gone<1.0:
		# The leaf that goes over stands up out of the book, and shows its other side.
		var way := 1 if at>was else -1
		var t := smoothstep(0.0,1.0,gone)
		var across := cos(t*PI)
		if across>0:
			leaf(was+1 if way>0 else was,way,spine,across)
		else:
			leaf(at if way>0 else at+1,-way,spine,-across)
	draw_set_transform(Vector2.ZERO)
	close_mark()
	keys(all)

# A page on the left (-1) or right (1) of the spine, as broad as it looks from here.
func leaf(page: int,side: int,spine: Vector2,broad: float):
	var corner := Vector2(spine.x-PAGE.x*broad if side<0 else spine.x,spine.y)
	draw_set_transform(corner,0,Vector2(broad,1))
	draw_rect(Rect2(Vector2.ZERO,PAGE),SHEET)
	if page>=0 and page<book.pages.size():
		if not laid.has(page):
			laid[page] = lay(book.pages[page])
		var margin := OUTSIDE if side<0 else INSIDE
		place = Transform2D(0,Vector2(broad,1),0,corner+Vector2(margin*broad,TOP))
		draw_set_transform_matrix(place)
		for piece in laid[page].pieces:
			put(piece)
		if page>0:
			var number: String = Content.NUMBERS[page+1] if page+1<Content.NUMBERS.size() else ""
			draw_string(face("slanted"),Vector2(0,PAGE.y-TOP-20),number,HORIZONTAL_ALIGNMENT_CENTER,WIDE,14,FAINT)
	# It bends down into the spine, and is a little brown at the edges, print and all.
	draw_set_transform(corner,0,Vector2(broad,1))
	shade(Rect2(PAGE.x-74 if side<0 else 0.0,0,74,PAGE.y),Color(PRINT,0),Color(PRINT,.30),side<0)
	shade(Rect2(PAGE.x-16 if side<0 else 0.0,0,16,PAGE.y),Color(PRINT,0),Color(PRINT,.32),side<0)
	shade(Rect2(0.0 if side<0 else PAGE.x-46,0,46,PAGE.y),Color("a77f43",0),Color("a77f43",.20),side>0)
	if broad<1:
		draw_rect(Rect2(Vector2.ZERO,PAGE),Color(PRINT,.26*(1.0-broad)))
	# A corner turns up where a click would turn the leaf.
	if broad>=1 and gone>=1 and (side<0 and at>0 or side>0 and at<last()):
		var fold := 26.0 if hover==("back" if side<0 else "on") else 15.0
		var tip := Vector2(0.0 if side<0 else PAGE.x,PAGE.y)
		var inward := Vector2(fold*-side,-fold)
		draw_colored_polygon([tip,tip+Vector2(inward.x,0),tip+Vector2(0,inward.y)],SHEET.darkened(.34))
		draw_colored_polygon([tip+inward,tip+Vector2(inward.x,0),tip+Vector2(0,inward.y)],SHEET.lightened(.25))
		draw_line(tip+Vector2(inward.x,0),tip+Vector2(0,inward.y),Color(PRINT,.35),1,true)

func shade(rect: Rect2,from: Color,to: Color,rightward: bool):
	var l := from if rightward else to
	var r := to if rightward else from
	draw_polygon([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)],[l,r,r,l])

func put(piece: Dictionary):
	match piece.what:
		"word":
			draw_string(face(piece.kind),piece.at,piece.says,HORIZONTAL_ALIGNMENT_LEFT,-1,piece.size,piece.colour)
		"dot":
			var p: Vector2 = piece.at
			draw_colored_polygon([p+Vector2(0,-4),p+Vector2(3.4,0),p+Vector2(0,4),p+Vector2(-3.4,0)],board())
		"rule":
			var p: Vector2 = piece.at
			for side in [-1,1]:
				draw_line(p+Vector2(side*14,0),p+Vector2(side*64,0),Color(FAINT,.8),1,true)
			draw_arc(p,5,0,TAU,24,board(),1.3,true)
			draw_circle(p,1.8,board(),true,-1,true)
		"picture":
			# White paper becomes this page's own.
			draw_texture_rect(piece.art,piece.rect,false,SHEET)
		"triangle": triangle(piece.rect)
		"turning": turning(piece.rect)

func close_mark():
	var box := cross()
	frame(box,Color("3b4f3b") if hover=="close" else INK,GOLD)
	for side in [-1,1]:
		draw_line(box.get_center()+Vector2(-7*side,-7),box.get_center()+Vector2(7*side,7),PAPER,2,true)

func keys(all: Rect2):
	var said := "E   Put it back"
	if last()>0:
		said = "←  →   Turn the page          "+said
	if Touch.here():
		said = "Tap a page to turn it" if last()>0 else "Tap beside it to put it back"
	var y := minf(all.end.y+30,size.y-10)
	for off in [Vector2(1,1),Vector2(-1,1)]:
		words(said,Vector2(0,y)+off,size.x,15,Color(0,0,0,.8),HORIZONTAL_ALIGNMENT_CENTER)
	words(said,Vector2(0,y),size.x,15,PAPER,HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- the manual's figures
# Drawn and not painted: here the lines have to be right.

func label(value: String,p: Vector2,kind:="",size_:=15,colour:=PRINT):
	var wide := face(kind).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x
	draw_string(face(kind),p-Vector2(wide*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,colour)

# The three corners of one that is this high, from the middle of its top.
static func corners(top: Vector2,high: float) -> Array:
	var half := high/sqrt(3.0)
	return [top,top+Vector2(-half,high),top+Vector2(half,high)]

func outline(three: Array,wide: float):
	draw_polyline([three[0],three[1],three[2],three[0]],PRINT,wide,true)

# Fine lines across the corner, closer the nearer they are to it, as an engraver shades.
func hatch(three: Array,which: int,far: float,many: int,colour: Color):
	var here: Vector2 = three[which]
	var a: Vector2 = three[(which+1)%3]
	var b: Vector2 = three[(which+2)%3]
	for i in many:
		var t := far*pow((i+1.0)/many,1.35)
		draw_line(here.lerp(a,t),here.lerp(b,t),Color(colour,colour.a*(1.0-.6*i/many)),1,true)

func triangle(rect: Rect2):
	var three := corners(Vector2(rect.get_center().x,rect.position.y+34),rect.size.y-78)
	var middle: Vector2 = (three[0]+three[1]+three[2])/3
	for i in 3:
		hatch(three,i,.34,15,Color(PRINT,.55))
	for i in 3:
		draw_dashed_line(middle,three[i],Color(FAINT,.75),1,4,true,true)
	outline(three,1.6)
	draw_circle(middle,25,SHEET,true,-1,true)
	draw_arc(middle,25,0,TAU,48,PRINT,1.2,true)
	draw_circle(middle,2.6,PRINT,true,-1,true)
	label("the middle",middle+Vector2(0,43),"slanted",14)
	label(KINDS[0],three[0]+Vector2(0,-20),"heavy",16)
	label("("+NAMES[0]+")",three[0]+Vector2(0,-6),"slanted",13,FAINT)
	for i in [1,2]:
		label(KINDS[i],three[i]+Vector2(0,19),"heavy",16)
		label("("+NAMES[i]+")",three[i]+Vector2(0,34),"slanted",13,FAINT)
	label("fighting and healing",(three[1]+three[2])*.5+Vector2(0,16),"slanted",14)
	# The other two sides are written along, and a pointer shows which way out is.
	for side in [-1,1]:
		var other: Vector2 = three[1] if side<0 else three[2]
		var half: Vector2 = (three[0]+other)*.5
		var turn_: float = (other-three[0]).angle()-PI if side<0 else (other-three[0]).angle()
		aslant("study and fighting" if side<0 else "study and healing",half,turn_,-9)
	var out: Vector2 = (three[2]-middle).normalized()
	arrow(middle+out*32,middle+out*78)

# Words along a line of the figure, lift above it. The page's own place is put back after.
func aslant(value: String,p: Vector2,angle: float,lift: float):
	var wide := face("slanted").get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	draw_set_transform_matrix(place*Transform2D(angle,p))
	draw_string(face("slanted"),Vector2(-wide*.5,lift),value,HORIZONTAL_ALIGNMENT_LEFT,-1,14,PRINT)
	draw_set_transform_matrix(place)

func arrow(a: Vector2,b: Vector2):
	var way := (b-a).normalized()
	draw_line(a,b,PRINT,1.4,true)
	draw_colored_polygon([b+way*3,b-way*6+way.orthogonal()*3.6,b-way*6-way.orthogonal()*3.6],PRINT)

# The same subject three times: where they stand, and below it what they can still show.
func turning(rect: Rect2):
	var each := rect.size.x/3
	var stands := [0.07,.50,.93]                # along the side from fighting to healing
	var shows := [[.92,.0],[.46,.58],[.05,1.0]]
	var when := ["before","some way along","long after"]
	for i in 3:
		var x := rect.position.x+each*(i+.5)
		var three := corners(Vector2(x,rect.position.y+6),68)
		outline(three,1.2)
		var a: Vector2 = three[1].lerp(three[0],.10)+Vector2(4,0)
		var b: Vector2 = three[2].lerp(three[0],.10)-Vector2(4,0)
		var here := a.lerp(b,stands[i])
		if i>0:
			draw_dashed_line(a,here,PRINT,1.2,3,true,true)
			draw_arc(a,3,0,TAU,20,PRINT,1.1,true)
		draw_circle(here,4,PRINT,true,-1,true)
		label(when[i],Vector2(x,rect.position.y+93),"slanted",14)
		for k in 2:
			var bar := Rect2(x-each*.5+8,rect.position.y+104+k*31,each-16,11)
			var full := Rect2(bar.position,Vector2(bar.size.x*shows[i][k],bar.size.y))
			if full.size.x>0:
				draw_rect(full,Color(PRINT,.16))
				var h := 3.0
				while h<full.size.x+full.size.y:
					var from := Vector2(minf(h,full.size.x),maxf(0,h-full.size.x))
					var to := Vector2(maxf(0,h-full.size.y),minf(h,full.size.y))
					draw_line(full.position+from,full.position+to,Color(PRINT,.75),1,true)
					h += 4.0
			draw_rect(bar,PRINT,false,1)
			label(["fighting","healing"][k],Vector2(x,bar.end.y+12),"",12,FAINT.darkened(.2))
