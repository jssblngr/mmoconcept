extends "res://vellum.gd"

# The barber's mirror (0.60): a new traveller sees themselves and chooses their
# hair or crown, colours and pattern (guise.gd). It knows nothing of the ship. voyage.gd opens
# it with who they are and what they chose before, hears every change, and is
# told when they are done.

signal changed(guise: Array)
signal finished

const Guise = preload("res://guise.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Motion = preload("res://motion.gd")
const WIDE := 1040.0
const TALL := 640.0
const GLASS := Rect2(24,72,392,496)
# The traveller as others see them: the ordinary view (coast.gd place_camera),
# 18 metres from top to bottom of the window, at its own size.
const FAR := Rect2(328,460,80,100)
const RIGHT := 444.0
const ACROSS := WIDE-RIGHT-24
const SWATCH := 30.0
const GAP := 5.0
const PORTRAIT := 58.0
# Two pages, when there is more to choose than one holds. The arrow keys run on
# from the last of one to the first of the next. Beards were on the first until it had more hairstyles than room (0.123).
const PAGES := [[Guise.FACE,Guise.HAIR,Guise.TONE,Guise.ORNAMENT],[Guise.BEARD,Guise.BEARD_TONE,Guise.SKIN,Guise.PATTERN,Guise.MARK,Guise.EYES]]
# A Minou and a Frosk man have no hair to choose, so everything fits on one.
const BARE_PAGES := [[Guise.FACE,Guise.SKIN,Guise.PATTERN,Guise.MARK,Guise.EYES]]
const TOP := 126.0            # where the choices begin
const FOOT := TALL-66.0       # and must have ended
# Pictures of hairstyles and beards are as large as the page has room for, and colours a
# little smaller if that makes room.
const LOCKS := [78.0,70.0,62.0,PORTRAIT,52.0,47.0]
const DABS := [SWATCH,25.0]
const NEAR_TURN := 2.72

var body := ""
var guise: Array = []
var words_said := ""
var portraits: Texture2D     # one likeness after another, if this body has faces
var styles: Texture2D        # one hairstyle or crown after another
var beards: Texture2D        # and one beard after another, a row for each new face
var trinkets: Texture2D      # and one thing worn in the hair after another
var fancy := 0               # what they last chose of those, for when their hair can take it again
var hover := Vector2(-1,-1)
var spots := {}              # what is where: Rect2 -> what it does
var row := 0                 # which choice the arrow keys are on
var turn := NEAR_TURN
var away := 0.0              # 0 close to the glass, 1 far enough to see their feet
var step_back := false
var low := 0.0               # 1 to see all of a Dwarf’s beard
var dragging := false
var dice := RandomNumberGenerator.new()
var sitter
var manner := preload("res://player.gd").new()
var glass := SubViewport.new()
var lens := Camera3D.new()
var small := SubViewport.new()
var spyglass := Camera3D.new()

func _ready():
	dice.randomize()
	size = Vector2(WIDE,TALL)
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())
	glass.size = Vector2i(GLASS.size*1.5)
	glass.own_world_3d = true
	glass.transparent_bg = true
	glass.msaa_3d = Viewport.MSAA_4X
	add_child(glass)
	small.size = Vector2i(FAR.size*2)
	small.transparent_bg = true
	small.msaa_3d = Viewport.MSAA_4X
	add_child(small)
	small.world_3d = glass.find_world_3d()
	glass.add_child(lens)
	lens.fov = 24
	small.add_child(spyglass)
	spyglass.fov = 24
	var lamp := DirectionalLight3D.new()
	glass.add_child(lamp)
	lamp.rotation_degrees = Vector3(-30,-34,0)
	lamp.light_color = Color("fff3dc")
	lamp.light_energy = .95
	var fill := DirectionalLight3D.new()
	glass.add_child(fill)
	fill.rotation_degrees = Vector3(-8,62,0)
	fill.light_color = Color("c9dcf0")
	fill.light_energy = .38
	watch(false)
	hide()

func watch(on: bool):
	for view in [glass,small]:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

# How whoever sits there is dressed (voyage.gd in_clothes()).
var dressed := func(actor): actor.dress("","","flax")

func open(who: String,now: Array,said: String):
	body = who
	guise = Guise.tidy(who,now)
	words_said = said
	portraits = load(Guise.Face.FACES+body+"_portraits.jpg") if Guise.offers(body,Guise.FACE).size()>1 else null
	styles = load(Guise.Hair.PIECES+body+"_styles.jpg") if Guise.offers(body,Guise.HAIR).size()>1 else null
	trinkets = load(Guise.Ornament.FOLDER+body+".jpg") if Guise.offers(body,Guise.ORNAMENT).size()>1 else null
	fancy = guise[Guise.ORNAMENT]
	beards = load(Guise.Beard.PIECES+body+"_beards.jpg") if Guise.offers(body,Guise.BEARD).size()>1 else null
	row = 0
	turn = NEAR_TURN
	away = 0.0
	low = 0.0
	step_back = false
	dragging = false
	if sitter:
		sitter.queue_free()
	sitter = Traveler.new()
	sitter.set_body(body)
	sitter.guise = guise.duplicate()
	glass.add_child(sitter)
	dressed.call(sitter)
	sitter.arm("")
	place_lens()
	watch(true)
	show()
	centre()
	queue_redraw()

# In the middle of the window, however wide that is.
func centre():
	position = ((get_viewport_rect().size-size)*.5).round()

func close():
	if not visible:
		return
	watch(false)
	hide()
	finished.emit()

func _process(dt):
	if not visible or not sitter:
		return
	centre()
	away = move_toward(away,1.0 if step_back else 0.0,dt*2.6)
	low = move_toward(low,1.0 if beard_shown() else 0.0,dt*2.6)
	sitter.rotation.y = turn
	sitter.pose(Vector2.ZERO,dt,manner,false)
	place_lens()

func place_lens():
	var bones: Skeleton3D = sitter.skeleton
	var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
	var high: float = Painted.CAST[body].height
	var head: float = (high-chin.y)*Painted.CAST[body].get("head",1.0)
	# A Thoom is mostly nose, so they stand a little further off.
	var down := smoothstep(0.0,1.0,low)
	var close_up := head*lerpf(3.2 if Guise.people(body)=="thoom" else 2.6,3.7,down)
	var ease := smoothstep(0.0,1.0,away)
	var across := lerpf(close_up,high*1.16,ease)
	var middle := lerpf(chin.y+head*lerpf(.18,-.38,down),high*.5,ease)
	var back := across*.5/tan(deg_to_rad(lens.fov*.5))
	lens.position = Vector3(0,middle,back)
	spyglass.rotation_degrees = Vector3(-Motion.PITCH,0,0)
	var span := 18.0*FAR.size.y/720.0
	spyglass.position = Vector3.UP*high*.5+spyglass.basis.z*span*.5/tan(deg_to_rad(spyglass.fov*.5))

# ---------------------------------------------------------------- choosing

func rows() -> Array:
	return Guise.choices(body,guise)

# The pages this body needs, each with what is on it.
func pages() -> Array:
	var all := rows()
	return (BARE_PAGES if Guise.offers(body,Guise.HAIR).size()<2 else PAGES).map(func(page): return page.filter(func(field): return field in all)).filter(func(page): return page.size()>0)

func page() -> int:
	var field: int = rows()[row]
	return pages().find_custom(func(p): return field in p)

func turn_to(which: int):
	if which!=page():
		row = rows().find(pages()[which][0])
	queue_redraw()

# Whether they are choosing among beards longer than the glass shows up close.
func beard_shown() -> bool:
	var beard := Guise.Beard.worn(body,guise[Guise.FACE],guise[Guise.BEARD])
	return rows()[row] in [Guise.BEARD,Guise.BEARD_TONE] and Guise.Beard.STYLES.get(beard,{}).get("bodies",[])==Guise.Beard.DWARVES

func page_title(which: Array) -> String:
	if Guise.SKIN in which:
		return "Beard, skin and eyes" if Guise.BEARD in which else "Skin and eyes"
	var top: String = {"thoom":"crown"}.get(Guise.people(body),"hair")
	if Guise.FACE in which:
		return "Face and "+top
	return top.capitalize()

func choose(field: int,value: int):
	if guise[field]==value:
		return
	guise[field] = value
	if field==Guise.ORNAMENT:
		fancy = value
	elif field in [Guise.FACE,Guise.HAIR]:
		# It comes out when the new hair has no place for it, and goes back in when one has.
		guise[Guise.ORNAMENT] = fancy if fancy in Guise.offers(body,Guise.ORNAMENT,guise) else 0
	settle()

func settle():
	sitter.set_guise(guise)
	# A colour for the crown comes and goes with the crown.
	row = clampi(row,0,rows().size()-1)
	changed.emit(guise.duplicate())
	queue_redraw()

func shift(by: int):
	var field: int = rows()[row]
	var among := Guise.offers(body,field,guise)
	choose(field,among[posmod(among.find(guise[field])+by,among.size())])

# Stay on the page they are looking at, whatever the change does to its rows.
func become(next: Array):
	var field: int = rows()[row]
	guise = next
	fancy = guise[Guise.ORNAMENT]
	row = maxi(rows().find(field),0)
	settle()

func surprise():
	become(Guise.chance(body,dice))

func undo():
	become(Guise.plain(body))

# Any key while it is open comes here first (voyage.gd input).
func key(code: int):
	match code:
		KEY_UP: row = posmod(row-1,rows().size())
		KEY_DOWN: row = posmod(row+1,rows().size())
		KEY_LEFT: shift(-1)
		KEY_RIGHT: shift(1)
		KEY_R: surprise()
		KEY_F: step_back = not step_back
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE: close()
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		if dragging:
			turn += event.relative.x*.012
		var over: bool = spots.keys().any(func(r): return r.has_point(hover))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over else Control.CURSOR_DRAG if GLASS.has_point(hover) or dragging else Control.CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and GLASS.has_point(event.position):
			step_back = event.button_index==MOUSE_BUTTON_WHEEL_DOWN
			queue_redraw()
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = false
			if event.pressed:
				press_at(event.position)
	accept_event()

func press_at(where: Vector2):
	for rect in spots:
		if rect.has_point(where):
			var what = spots[rect]
			if what is Array:
				row = rows().find(what[0])
				choose(what[0],what[1])
				queue_redraw()
			elif what is int:
				turn_to(what)
			else:
				call(what)
			return
	dragging = GLASS.has_point(where)

func toggle_step():
	step_back = not step_back
	queue_redraw()

# ---------------------------------------------------------------- drawing

func _draw():
	if body=="":
		return
	spots.clear()
	frame(Rect2(Vector2.ZERO,size),INK,GOLD)
	words("Plash’s mirror",Vector2(24,42),380,25,GOLD)
	passage(words_said,Vector2(RIGHT,30),ACROSS,15,PAPER,3)
	draw_glass()
	var all := pages()
	var here := page()
	if all.size()>1:
		draw_tabs(all,here)
	var y := TOP
	var sizes := room(all[here])
	for field in all[here]:
		y = draw_choice(field,y,field==rows()[row],sizes.x,sizes.y)
	var foot := TALL-52
	button(Rect2(RIGHT,foot,170,34),"R","Surprise me","surprise")
	button(Rect2(RIGHT+180,foot,170,34),"","As you came","undo",guise!=Guise.plain(body))
	button(Rect2(WIDE-24-212,foot,212,34),"E","That’s me","close",true,true)
	words(("" if Touch.here() else "Arrow keys choose. ")+"Drag the glass to turn round.",Vector2(24,TALL-18),392,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func draw_glass():
	frame(GLASS.grow(6),Color("4a3a24"),GOLD)
	frame(GLASS,Color("22392f"),Color("8d7847"))
	for i in 9:
		draw_circle(GLASS.get_center()+Vector2(0,-40),190-i*17,Color("e9d6a608"))
	draw_texture_rect(glass.get_texture(),GLASS.grow(-1),false)
	# A sheen across the corner, so that it reads as glass.
	var p := GLASS.position
	draw_colored_polygon(PackedVector2Array([p+Vector2(1,1),p+Vector2(118,1),p+Vector2(1,150)]),Color("ffffff0a"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(140,1),p+Vector2(166,1),p+Vector2(1,210),p+Vector2(1,178)]),Color("ffffff08"))
	frame(FAR,Color("5d6f45"),GOLD)
	draw_texture_rect(small.get_texture(),FAR.grow(-1),false)
	words("In the world",Vector2(FAR.position.x-22,FAR.position.y-7),FAR.size.x+22,11,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	button(Rect2(p.x+10,GLASS.end.y-42,138,32),"F","Come closer" if step_back else "Step back","toggle_step")

func button(rect: Rect2,letter: String,label: String,what: String,live:=true,main:=false):
	var hot := rect.has_point(hover) and live
	if live:
		spots[rect] = what
	frame(rect,Color("5a4526") if main and hot else Color("43341d") if main else Color("2f473a") if hot else Color("1a2e29") if live else DARK,
		GOLD if hot or main else Color("4b553f"))
	var y := rect.get_center().y+5
	if letter and not Touch.here():
		words(letter,Vector2(rect.position.x+4,y),22,12,Color("8f8866"),HORIZONTAL_ALIGNMENT_CENTER)
	words(label,Vector2(rect.position.x+(14 if letter else 0),y),rect.size.x-(14 if letter else 0),15,PAPER if live else Color("8a8570"),HORIZONTAL_ALIGNMENT_CENTER)

func draw_tabs(all: Array,here: int):
	var at := RIGHT
	for i in all.size():
		var label := page_title(all[i])
		var rect := Rect2(at,TOP-38,measure(label,15)+30,26)
		var hot := rect.has_point(hover) and i!=here
		if i!=here:
			spots[rect] = i
		words(label,Vector2(rect.position.x,rect.position.y+18),rect.size.x,15,GOLD if i==here else PAPER if hot else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		if i==here:
			draw_rect(Rect2(rect.position.x,rect.end.y-2,rect.size.x,2),GOLD)
		at = rect.end.x+4
	draw_rect(Rect2(RIGHT,TOP-12,ACROSS,1),Color("4b553f"))

func lines(field: int,wide: float) -> int:
	return ceili(Guise.offers(body,field,guise).size()/floorf((ACROSS+GAP)/(wide+GAP)))

# How large pictures of hairstyles and beards may be, and dabs of colour, for everything
# to fit on the page.
func room(fields: Array) -> Vector2:
	for wide in LOCKS:
		for dab in DABS:
			var end := TOP
			for field in fields:
				var one: float = wide if field in [Guise.HAIR,Guise.BEARD] else PORTRAIT if field in [Guise.FACE,Guise.ORNAMENT] else dab
				end += 38+lines(field,one)*(one+GAP)-GAP
			if end-16<=FOOT:
				return Vector2(wide,dab)
	return Vector2(LOCKS[-1],DABS[-1])

# The picture for one face or hairstyle, by its place among those offered: which
# strip, and where on it. Hair as it came is the painted head's, or that of the new
# face being worn, since each of those comes with hair of its own.
func likeness_of(field: int,place: int) -> Array:
	if field==Guise.BEARD:
		# On the very face they are wearing.
		var of := beards.get_width()/float(Guise.offers(body,field).size())
		return [beards,Rect2(place*of,(maxi(guise[Guise.FACE],1)-1)*of,of,of)]
	var strip: Texture2D = {Guise.FACE:portraits,Guise.HAIR:styles,Guise.ORNAMENT:trinkets}[field]
	if field==Guise.HAIR and place==0 and portraits and guise[Guise.FACE]>0:
		strip = portraits
		place = maxi(Guise.offers(body,Guise.FACE).find(guise[Guise.FACE]),0)
	var one := strip.get_height()
	return [strip,Rect2(place*one,0,one,one)]

# One choice: what it is, what it is now, and everything it could be. Returns
# where the next begins.
func draw_choice(field: int,y: float,here: bool,picture: float,dab: float) -> float:
	var title := Guise.title(body,field,guise)
	words(title,Vector2(RIGHT,y+12),300,15,GOLD if here else PAPER)
	var from := RIGHT+measure(title,15)+10
	var shown: int = guise[field]
	var peek := false
	var at := Vector2(RIGHT,y+22)
	var named := Guise.list_of(body,field).ends_with("patterns")
	# A face or a hairstyle is chosen by its likeness (tools/looks/face_portraits.gd
	# hair_portraits.gd and beard_portraits.gd).
	var likeness: Texture2D = {Guise.FACE:portraits,Guise.HAIR:styles,Guise.BEARD:beards,Guise.ORNAMENT:trinkets}.get(field)
	var tall := picture if field in [Guise.HAIR,Guise.BEARD] else PORTRAIT if likeness else 28.0 if named else dab
	var all := Guise.offers(body,field)
	for value in Guise.offers(body,field,guise):
		var place := all.find(value)
		var label := Guise.named(body,field,value,guise)
		var wide := tall if likeness else measure(label,14)+20 if named else dab
		if at.x+wide>RIGHT+ACROSS:
			at = Vector2(RIGHT,at.y+tall+GAP)
		var rect := Rect2(at,Vector2(wide,tall))
		spots[rect] = [field,value]
		var hot := rect.has_point(hover)
		if hot:
			shown = value
			peek = true
		var on: bool = guise[field]==value
		if likeness:
			frame(rect.grow(3 if on or hot else 0),Color("0b1414"),GOLD if on else MUTED if hot else Color("0b1414"))
			var seen := likeness_of(field,place)
			draw_texture_rect_region(seen[0],rect,seen[1])
		elif named:
			frame(rect,Color("4a3a24") if on else Color("2f473a") if hot else Color("1a2e29"),GOLD if on or hot else Color("4b553f"))
			words(label,Vector2(rect.position.x,rect.get_center().y+5),wide,14,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			draw_swatch(rect,Guise.swatch(body,field,value,guise),on,hot,value==0)
		at.x += wide+GAP
	words(Guise.named(body,field,shown,guise),Vector2(from,y+12),260,14,PAPER if peek else MUTED)
	if here:
		draw_rect(Rect2(RIGHT-12,y+1,3,at.y+tall-y-1),GOLD)
	return at.y+tall+16

func draw_swatch(rect: Rect2,tints: Array,on: bool,hot: bool,came: bool):
	if on or hot:
		frame(rect.grow(3),Color.TRANSPARENT,GOLD if on else MUTED)
	var three := tints.size()==3
	frame(rect,tints[1] if three else tints[0],Color("0b1414"))
	if three:
		var a := rect.position+Vector2.ONE
		var b := rect.end-Vector2.ONE
		draw_colored_polygon(PackedVector2Array([b,Vector2(b.x,b.y-17),Vector2(b.x-17,b.y)]),tints[0])
		draw_colored_polygon(PackedVector2Array([a,Vector2(a.x+13,a.y),Vector2(a.x,a.y+13)]),tints[2])
	if came:
		# What they came with has a pin in it.
		draw_circle(rect.get_center(),4,Color("0b1414b0"))
		draw_circle(rect.get_center(),2.6,GOLD)
