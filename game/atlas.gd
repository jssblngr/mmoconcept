extends "res://vellum.gd"

# The map, in a window of its own since 0.109 (0.55): the concept painting of
# Penobay Reach under a fog that lifts, a part at a time, from the maps this
# traveller owns (data/maps.json). A small gold marker shows where they stand
# and which way they face, in fog or out of it. Nobody else is ever shown.
#
# The window can be put anywhere, made smaller and made faint (map_window.gd).
#
# The painting is not to scale. art/map/warp.json, written by
# tools/atlas.py, says where each part of the built world lies on it.

const Content = preload("res://content.gd")
const Ground = preload("res://world/ground.gd")
const FOLDER := "res://art/map/"
const PAINTING := Vector2(832,1248)
const WIDE := 540.0
const HIGH := 612.0
const HEAD := 50.0
const FOOT := 66.0
const SHALLOW := 34.0           # in a small window there is only the name of the place
const SHAKES := 5.0             # a click that moves less than this is no drag
const CLOSEST := 2.6
const NEAR := 1.05              # how it opens
const LIFT := 3.2               # seconds for a new part to come out of the fog
const SEPIA := Color("3a2616")
const CREAM := Color("fbf0d2")
const DEEP := Color("1d4f7a")
static var warp := {}
static var kinds := PackedByteArray()   # for each cell of the mask, its chart
static var letters: Font
static var slanted: Font
var coast
var sheet := Control.new()      # the painting and its fog
var pen := Control.new()        # names and the marker, over it
var fog := ShaderMaterial.new()
var painting: Texture2D
var zoom := NEAR
var middle := PAINTING*.5       # the spot on the painting shown at the centre
var following := true           # keep the marker in the middle
var dragging := false
var went := Vector2.ZERO        # how far it has been dragged
var moved := false
var loose := false              # clicks go through to the world
var strength := 1.0
var looking := 0.0              # seconds more at a new part, before a loose map goes back to them
var shown = null                # charts whose parts have been seen lifted
var lifting := 1.0
var hover := Vector2(-1,-1)

# ---------------------------------------------------------------- where things lie

# A place in the world, on the painting in its own pixels.
static func lay(point: Vector2) -> Vector2:
	if warp.is_empty():
		var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+"warp.json"))
		warp = {"step":float(read.step),"across":int(read.across),"up":int(read.up),"posts":PackedFloat32Array(read.posts)}
	var g := point/float(warp.step)
	var i := clampi(int(g.x),0,warp.across-2)
	var j := clampi(int(g.y),0,warp.up-2)
	var f := Vector2(clampf(g.x-i,0,1),clampf(g.y-j,0,1))
	return post(i,j).lerp(post(i+1,j),f.x).lerp(post(i,j+1).lerp(post(i+1,j+1),f.x),f.y)

static func post(i: int,j: int) -> Vector2:
	var at: int = (j*int(warp.across)+i)*2
	return Vector2(warp.posts[at],warp.posts[at+1])

# Which chart shows this spot of the painting: "" for none (fog for good),
# "paper" where there is never any fog.
static func part_at(spot: Vector2) -> String:
	sort_parts()
	var cell := Vector2i((spot/PAINTING*Vector2(MASK)).clamp(Vector2.ZERO,Vector2(MASK-Vector2i.ONE)))
	var kind := kinds[cell.y*MASK.x+cell.x]
	return "" if kind==0 else "paper" if kind==1 else Wardrobe.CHARTS.keys()[kind-2]

# regions.png, once, as one small number for every fourth pixel.
const MASK := Vector2i(208,312)
static func sort_parts():
	if kinds:
		return
	var picture: Image = load(FOLDER+"regions.png").get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(MASK.x,MASK.y,Image.INTERPOLATE_NEAREST)
	var known := {0:0,0xffffff:1}
	var i := 2
	for id in Wardrobe.CHARTS:
		known[Color(Wardrobe.CHARTS[id].color).to_rgba32()>>8] = i
		i += 1
	var raw := picture.get_data()
	kinds.resize(MASK.x*MASK.y)
	for n in kinds.size():
		kinds[n] = known.get(raw[n*3]<<16|raw[n*3+1]<<8|raw[n*3+2],0)

# Where the traveller is on the surface. Under the ground, it is where the
# way they came down by lies.
static func surface(map,point: Vector2) -> Vector2:
	if not Ground.under(point):
		return point
	var way := "CrackAbove" if map.region_at(point)=="hive_cut" else "MouthAbove"
	for seam in map.seams:
		if seam.name==way:
			return seam.at
	return map.start_point()

# ---------------------------------------------------------------- the page

var VIEW: Rect2:
	get: return Rect2(10,HEAD,size.x-20,size.y-HEAD-(FOOT if roomy() else SHALLOW))

func roomy() -> bool:
	return size.x>=430 and size.y>=360

func fit(to: Vector2):
	size = to
	for part in [sheet,pen]:
		part.position = VIEW.position
		part.size = VIEW.size
	if painting:
		settle()

func fade(to: float):
	strength = to
	fog.set_shader_parameter("strength",strength)
	queue_redraw()
	pen.queue_redraw()

func _ready():
	fit(Vector2(WIDE,HIGH))
	mouse_force_pass_scroll_events = false
	sheet.clip_contents = true
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	pen.clip_contents = true
	pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pen)
	sheet.draw.connect(draw_sheet)
	pen.draw.connect(draw_pen)
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())
	hide()

# What is around the painting is the window's.
func _has_point(p: Vector2) -> bool:
	return VIEW.has_point(p)

# The painting is only read when somebody first looks at it.
func prepare():
	if painting:
		return
	painting = load(FOLDER+"penobay.jpg")
	fog.shader = load(FOLDER+"fog.gdshader")
	fog.set_shader_parameter("mist",load(FOLDER+"mist.png"))
	sheet.material = fog
	letters = SystemFont.new()
	letters.font_names = ["Georgia","Times New Roman","Liberation Serif","DejaVu Serif","serif"]
	letters.font_weight = 700
	slanted = FontVariation.new()
	slanted.base_font = letters
	slanted.variation_transform = Transform2D(Vector2(1,.2),Vector2(0,1),Vector2.ZERO)

# Told whenever the traveller changes, so only a map gained since then lifts
# its fog before their eyes. A map left open shows it as soon as they have it.
func know(book):
	if shown==null and (not coast.net or book.viewing):
		shown = book.owned_charts()
	elif is_visible_in_tree() and shown!=null and shown!=book.owned_charts():
		opened()

func fresh() -> bool:
	return shown!=null and coast.book.owned_charts().any(func(id): return id not in shown)

func opened():
	prepare()
	var owned: Array = coast.book.owned_charts()
	var before: Array = owned if shown==null or not shown.all(func(id): return id in owned) else shown
	fog.set_shader_parameter("cleared",mask(before,owned))
	lifting = 1.0 if before.size()==owned.size() else 0.0
	fog.set_shader_parameter("lift",lifting)
	# Look at the part that is new, then go back to the traveller.
	following = lifting>=1
	if not following:
		middle = centre_of(owned.filter(func(id): return id not in before))
	looking = 0.0 if following else LIFT+2
	shown = owned
	settle()

static func mask(before: Array,now: Array) -> ImageTexture:
	sort_parts()
	var was := PackedByteArray([0,255])
	var is_now := PackedByteArray([0,255])
	for id in Wardrobe.CHARTS:
		was.append(255 if id in before else 0)
		is_now.append(255 if id in now else 0)
	var raw := PackedByteArray()
	raw.resize(kinds.size()*2)
	for n in kinds.size():
		raw[n*2] = was[kinds[n]]
		raw[n*2+1] = is_now[kinds[n]]
	var picture := Image.create_from_data(MASK.x,MASK.y,false,Image.FORMAT_RG8,raw)
	picture.resize(MASK.x/2,MASK.y/2,Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(picture)

static func centre_of(charts: Array) -> Vector2:
	sort_parts()
	var total := Vector2.ZERO
	var count := 0
	for n in kinds.size():
		if kinds[n]>1 and Wardrobe.CHARTS.keys()[kinds[n]-2] in charts:
			total += Vector2(n%MASK.x,n/MASK.x)
			count += 1
	return total/count/Vector2(MASK)*PAINTING if count else PAINTING*.5

func traveller() -> Vector2:
	var p: Vector2 = coast.motion.point
	if coast.net and coast.net.get("prediction"):
		p += coast.net.prediction.offset
	return surface(coast.motion.map,p)

func farthest() -> float:
	return minf(VIEW.size.x/PAINTING.x,VIEW.size.y/PAINTING.y)

# Keep the painting in the window, and centred when it is smaller than it.
func settle():
	zoom = clampf(zoom,farthest(),CLOSEST)
	if following:
		middle = lay(traveller())
	var half := VIEW.size*.5/zoom
	for axis in 2:
		middle[axis] = PAINTING[axis]*.5 if half[axis]*2>=PAINTING[axis] else clampf(middle[axis],half[axis],PAINTING[axis]-half[axis])
	sheet.queue_redraw()
	pen.queue_redraw()
	queue_redraw()

func on_view(spot: Vector2) -> Vector2:
	return (spot-middle)*zoom+VIEW.size*.5

func _process(dt):
	if not is_visible_in_tree():
		return
	if lifting<1:
		lifting = minf(1,lifting+dt/LIFT)
		fog.set_shader_parameter("lift",lifting)
	if looking>0:
		looking -= dt
		if looking<=0 and loose:
			following = true
	settle()

# ---------------------------------------------------------------- moving it about

const BUTTONS := ["＋","－","me"]
# On one that is kept in sight they would cover a good part of it, so there they
# come with the pointer.
func offers() -> bool:
	return not loose or VIEW.has_point(hover)

func button(i: int) -> Rect2:
	return Rect2(VIEW.end.x-42,VIEW.end.y-126+40*i,34,34)

func magnify(by: float,at: Vector2):
	var held := (at-VIEW.get_center())/zoom+middle
	zoom = clampf(zoom*by,farthest(),CLOSEST)
	# What was under the pointer stays there, unless it is following you.
	if not following:
		middle = held-(at-VIEW.get_center())/zoom
	settle()

# Whoever runs keeps to their way meanwhile (coast.gd pointer).
func drag(by: Vector2):
	following = false
	looking = 0.0
	middle -= by/zoom
	settle()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		if dragging:
			went += event.relative
			if moved:
				drag(event.relative)
			elif went.length()>=SHAKES:
				moved = true
				drag(went)
		var live: bool = range(3).any(func(i): return button(i).has_point(hover))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_DRAG if VIEW.has_point(hover) else Control.CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			var clicked: bool = dragging and not moved and not event.pressed
			dragging = false
			if clicked and loose:
				var click: InputEventMouseButton = event.duplicate()
				click.pressed = true
				pass_on(click,self)
			if event.pressed:
				for i in 3:
					if button(i).has_point(event.position):
						press_button(i)
						accept_event()
						return
				dragging = VIEW.has_point(event.position)
				went = Vector2.ZERO
				moved = false
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			if loose:
				pass_on(event,self)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			magnify(pow(1.12,event.factor if event.factor else 1.0),event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			magnify(pow(1/1.12,event.factor if event.factor else 1.0),event.position)
	elif event is InputEventMagnifyGesture:
		magnify(event.factor,event.position)
	elif event is InputEventPanGesture:
		# Two fingers on a trackpad.
		drag(-event.delta*33)
	accept_event()

# A click that the world should have, from where it was made.
func pass_on(event: InputEventMouseButton,on: Control):
	coast._unhandled_input(event.xformed_by(on.get_global_transform()))

func press_button(i: int):
	if i==2:
		following = true
		zoom = maxf(zoom,NEAR)
		settle()
	else:
		magnify(1.3 if i==0 else 1/1.3,VIEW.get_center())

func _get_tooltip(at: Vector2) -> String:
	for i in 3:
		if button(i).has_point(at):
			return ["Closer","Farther","Find me"][i]
	return ""

# ---------------------------------------------------------------- drawing

func _draw():
	# Beside the painting, where there is more window than that.
	var lies := Rect2(on_view(Vector2.ZERO)+VIEW.position,PAINTING*zoom).intersection(VIEW)
	for bare in [Rect2(VIEW.position,Vector2(lies.position.x-VIEW.position.x,VIEW.size.y)),Rect2(lies.end.x,VIEW.position.y,VIEW.end.x-lies.end.x,VIEW.size.y),
			Rect2(lies.position.x,VIEW.position.y,lies.size.x,lies.position.y-VIEW.position.y),Rect2(lies.position.x,lies.end.y,lies.size.x,VIEW.end.y-lies.end.y)]:
		if bare.has_area():
			draw_rect(bare,Color(DARK,strength))
	var y := VIEW.end.y
	draw_line(Vector2(10,y),Vector2(size.x-10,y),Color("615638",strength),1)
	edging = 1-strength
	if roomy():
		glyph("map",Vector2(27,y+22),20,GOLD)
		words(coast.whereabouts(),Vector2(46,y+28),size.x-60,16,PAPER)
		snug(fog_line(),Vector2(46,y+48),size.x-60,13,MUTED)
	else:
		snug(coast.whereabouts(),Vector2(16,y+22),size.x-32,14,PAPER)
	edging = 0.0

# What to say about the fog. Out where no map reaches, nobody has one to sell.
func fog_note() -> String:
	if Wardrobe.CHARTS.keys().all(coast.book.has_chart):
		return "map_all"
	return "map_beyond" if part_at(lay(traveller()))=="" else "map_fog"

# The same in words, with who to ask (0.107).
func fog_line() -> String:
	var line := Content.hint(fog_note())
	var id := wanting() if fog_note()=="map_fog" else ""
	return line+" "+Wardrobe.CHARTS[id].ask if id else line

# The map they might ask after here: the one of the part they stand in, or else
# one that is sold in it. "" when they have those, so nobody hears of a seller
# who lives in country they have yet to see.
func wanting() -> String:
	var here := part_at(lay(traveller()))
	if Wardrobe.CHARTS.has(here) and not coast.book.has_chart(here):
		return here
	var people: Dictionary = coast.motion.map.residents
	for id in Wardrobe.CHARTS:
		var who: String = Wardrobe.CHARTS[id].seller
		if who and not coast.book.has_chart(id) and people.has(who) and part_at(lay(people[who].at))==here:
			return id
	return ""

func draw_sheet():
	sheet.draw_texture_rect(painting,Rect2(on_view(Vector2.ZERO),PAINTING*zoom),false)

func draw_pen():
	# The names fade less than the painting. You don't fade at all.
	var inked := lerpf(.6,1,strength)
	for label in Content.data("maps").labels:
		if not coast.book.has_chart(label.chart):
			continue
		var come := smoothstep(.55,1.0,lifting)
		if zoom*label.size<7:
			continue
		var font: Font = slanted if label.water else letters
		var points := clampi(roundi(label.size*lerpf(1.0,zoom,.75)),10,40)
		var wide: float = font.get_string_size(label.words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		pen.draw_set_transform(on_view(label.at),deg_to_rad(label.turn))
		var from := Vector2(-wide*.5,points*.34)
		pen.draw_string_outline(font,from,label.words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,roundi(points*.42),Color(CREAM,.8*come*inked))
		pen.draw_string(font,from,label.words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(DEEP if label.water else SEPIA,come*inked))
	pen.draw_set_transform(Vector2.ZERO)
	draw_marker()
	for i in 3 if offers() else 0:
		var rect := button(i)
		rect.position -= VIEW.position
		var hot := button(i).has_point(hover)
		pen.draw_circle(rect.get_center(),17,Color("152724ef") if not hot else Color("2b3f35"))
		pen.draw_arc(rect.get_center(),17,0,TAU,32,GOLD if hot else Color("a98d58"),1.2,true)
		var c := rect.get_center()
		if i<2:
			pen.draw_line(c-Vector2(6,0),c+Vector2(6,0),PAPER,2)
			if i==0:
				pen.draw_line(c-Vector2(0,6),c+Vector2(0,6),PAPER,2)
		else:
			arrow(c+Vector2(0,1),Vector2.UP,6.5,1.4)

# A small gold arrowhead: the traveller, and the way they face.
func draw_marker():
	var p := traveller()
	var at := on_view(lay(p))
	var facing: Vector2 = coast.fight.player.facing
	var beat := .5+.5*sin(Time.get_ticks_msec()*.0035)
	pen.draw_circle(at,13+3*beat,Color(1,.93,.65,.30-.12*beat))
	# North is up, as the painted compass has it.
	arrow(at,Vector2(facing.x,-facing.y).normalized(),9.5,2.0)

func arrow(at: Vector2,way: Vector2,far: float,edge: float):
	var side := way.orthogonal()
	var shape := PackedVector2Array([at+way*far,at-way*far*.72+side*far*.68,at-way*far*.32,at-way*far*.72-side*far*.68])
	var rim := shape.duplicate()
	rim.append(shape[0])
	pen.draw_polyline(rim,Color("2a1a0a"),edge*2+1.2,true)
	for corner in shape:
		pen.draw_circle(corner,edge+.4,Color("2a1a0a"))
	pen.draw_colored_polygon(PackedVector2Array([shape[0],shape[1],shape[2]]),Color("ffd766"))
	pen.draw_colored_polygon(PackedVector2Array([shape[0],shape[2],shape[3]]),Color("d99a2b"))
