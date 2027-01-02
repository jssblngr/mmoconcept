extends "res://vellum.gd"

# The System window (Esc, or the cog at the lower right): a few settings, every
# key the game answers to, and the way out. It shows and asks. coast.gd and
# audio/soundscape.gd do what is asked and keep it on this computer
# (client/profile.gd); display.gd does for the Graphics page. Nothing here
# reaches the server but leaving it.

signal turned                # another page is showing, or none
const Fallow = preload("res://fallow.gd")
const WIDE := 600.0
const HIGH := 592.0          # clear of the prompt at the bottom of the screen
const LEFT := 18.0
const ACROSS := WIDE-2*LEFT
const TABS := {"settings":"Settings","graphics":"Graphics","keys":"Keys"}
const CLOSE := Rect2(WIDE-40,8,32,32)
const PICK := 270.0          # how wide the choices at the right of a row are
const NOTCHES := 12          # steps of volume, 3 dB each, as F1 and F2 move it
# Every key. Cmd is written ⌘ on a Mac and Ctrl elsewhere. The last word says
# where a key works, if not everywhere: "dev" is wherever the development panel
# has something on it (dev_list.gd).
# tests/system.gd fails when the game answers to a key that is missing here.
const COLUMNS := [
	[
		["Getting about",[
			["Click","Steer. Click again to coast"],
			["Click someone","Speak to them"],
			["E","Speak, gather, work or rest"],
			["Esc","Close or stop. Then this"],
			["1 – 6","Your bar. Shift: other hand"],
			["1 – 9","Choose, in a conversation"],
			["F","Your torch. Shift: other hand"],
			["Right click","Hold to turn, or aim a bow"],
			["Space","The same, or up as a light"],
			["Q","Take up your bow, or not"],
		]],
		["Windows",[
			["C / I","Character, satchel"],
			["K","Key items"],
			["A / L","Abilities and your bar, ledger"],
			["M","Map"],
			["Shift + G","Show your own clothes"],
			["O","Travelers","online"],
		]],
	],
	[
		["With others",[
			["T","Emotes. Hold it, then 1 – 6"],
			["Enter","Speak aloud","online"],
			["Cmd + click","Select a traveler","online"],
			["S / U","Share with them, or stop","online"],
			["P","Change places, even at a run","online"],
			["7 – 0","Orders for your lucid","online"],
			["F6","Back to your travelers","online"],
		]],
		["View and sound",[
			["B","Where am I?"],
			["V","Camera angle"],
			["Scroll, +, −","Zoom"],
			["F11","Full screen"],
			["F3","Frame rate and position"],
			["F4","Hide the interface"],
			["F8","Sound on or off"],
			["F1 / F2","Quieter, louder"],
		]],
		["Development",[
			["Shift + F12","All of it, in one panel","dev"],
		]],
	],
]
# In place of the keys, where there are none (touch.gd).
const FINGERS := [
	["A thumb anywhere","Push to run that way. A small push is a walk"],
	["Lift your thumb","Coast to a stop. Back in the middle, you stop short"],
	["Tap someone","Speak to them"],
	["A second finger","With a bow, stop and aim. Lift it to loose"],
	["Two together","Nearer and farther, over the map too"],
	["Your bar","Tap to use. With Abilities open, drag to change it"],
	["Tap twice","Put on or take off, in your satchel"],
	["Beside a window","Tap to close it"],
]
const LINE := 19.0           # one key
const CAPS := 96.0           # room for the key itself
var coast
var page := "settings"
var hover := Vector2(-1,-1)
var controls := {}           # rect -> [verb, value] on the page showing
var asked := false           # whether to quit has been asked once
var sliding := false
var listing := false        # the resolutions are open to choose from

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	size = Vector2(WIDE,HIGH)
	position = Vector2(position.x-WIDE-20,20)
	mouse_exited.connect(func(): hover = Vector2(-1,-1))
	visibility_changed.connect(func(): turned.emit())
	hide()

func open(next:=""):
	if next:
		page = next
	asked = false
	sliding = false
	listing = false
	controls.clear()
	hover = get_local_mouse_position()
	show()
	queue_redraw()

# A key may change what is showing here at any time.
func _process(_dt):
	if visible:
		queue_redraw()

# Missing where nothing can be heard, as in tests.
func sound():
	return coast.get_node_or_null("Soundscape")

# ---------------------------------------------------------------- input

func tab(i: int) -> Rect2:
	return Rect2(10+100*i,8,96,32)

func bar() -> Rect2:
	return Rect2(WIDE-LEFT-PICK,137,PICK-6,22)

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover = event.position
		if sliding:
			slide()
		var live: bool = CLOSE.has_point(hover) or controls.keys().any(func(r): return r.has_point(hover)) or range(TABS.size()).any(func(i): return tab(i).has_point(hover))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_ARROW
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	sliding = false
	if not event.pressed:
		return
	hover = event.position
	if CLOSE.has_point(hover):
		hide()
		return
	for i in TABS.size():
		if tab(i).has_point(hover):
			open(TABS.keys()[i])
			return
	for rect in controls:
		if rect.has_point(hover):
			act(controls[rect])
			return
	listing = false

func act(pair: Array):
	listing = pair[0]=="list" and not listing
	match pair[0]:
		"sound": sound().set_muted(not pair[1])
		"volume":
			sliding = true
			slide()
		"window":
			# As F11 does. The picture jumps, and nobody should run on blind.
			coast.stop()
			coast.display.set_window(pair[1])
		"pixels": coast.display.set_pixels(pair[1])
		"rate": coast.display.set_rate(pair[1])
		"eases": coast.display.set_eases(pair[1])
		"level": coast.display.set_level(pair[1])
		"view": coast.set_view(pair[1])
		"readout": coast.set_readout(pair[1])
		"apart": coast.touch.set_apart(pair[1])
		"develop": coast.dev.toggle()
		"lightning": coast.set_lightning(pair[1])
		"travelers": coast.net.return_to_select()
		"quit":
			if asked:
				coast.quit()
			asked = true
		"stay": asked = false

func slide():
	if sound():
		sound().set_volume(-30.0+3.0*clampi(roundi((hover.x-bar().position.x)/bar().size.x*NOTCHES),0,NOTCHES))

# ---------------------------------------------------------------- drawing

func _draw():
	if not coast:
		return
	controls.clear()
	frame(Rect2(0,0,WIDE,HIGH),INK,GOLD)
	for i in TABS.size():
		var on: bool = TABS.keys()[i]==page
		if on:
			frame(tab(i),Color("27403a"),GOLD)
		words("Fingers" if TABS.keys()[i]=="keys" and coast.touch else TABS.values()[i],tab(i).position+Vector2(0,21),tab(i).size.x,14,GOLD if on else PAPER if tab(i).has_point(hover) else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	glyph("close",CLOSE.get_center(),16,PAPER if CLOSE.has_point(hover) else MUTED)
	draw_line(Vector2(10,44),Vector2(WIDE-10,44),Color("615638"),1)
	match page:
		"keys": draw_fingers() if coast.touch else draw_keys()
		"graphics": draw_graphics()
		_: draw_settings()

func button(rect: Rect2,verb: String,value,label: String,live:=true,letters:=14):
	if live:
		controls[rect] = [verb,value]
	press(rect,label,rect.has_point(hover),live,letters)

func row(y: float,label: String,note: String):
	words(label,Vector2(LEFT,y+18),ACROSS-PICK-10,16,PAPER)
	snug(note,Vector2(LEFT,y+36),ACROSS-PICK-10,13,MUTED)

# What key does it, for whoever has keys.
func keyed(note: String) -> String:
	return "" if coast.touch else note

# Side by side, with the one that is so in gold.
func choice(y: float,verb: String,options: Array,now,live:=true):
	var wide := PICK/options.size()
	var letters := 13 if options.size()>2 else 14
	for i in options.size():
		var rect := Rect2(WIDE-LEFT-PICK+wide*i,y+5,wide-6,30)
		if options[i][0]==now and live:
			frame(rect,Color("354334"),GOLD)
			words(options[i][1],Vector2(rect.position.x,rect.get_center().y+5),rect.size.x,letters,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			button(rect,verb,options[i][0],options[i][1],live,letters)

const SWITCH := [[true,"On"],[false,"Off"]]

func draw_settings():
	var heard = sound()
	caption("Sound",LEFT,76,ACROSS)
	row(84,"Sound",keyed("F8") if heard else "Nothing to play it on")
	choice(84,"sound",SWITCH,heard!=null and not heard.muted,heard!=null)
	row(130,"Volume",keyed("F1 quieter, F2 louder"))
	draw_volume(heard)
	caption("Picture",LEFT,200,ACROSS)
	row(208,"Camera angle",keyed("V turns it"))
	choice(208,"view",[[0,"North up"],[1,"30°"],[2,"45°"]],coast.view_index)
	row(254,"Frame rate and position",keyed("F3"))
	choice(254,"readout",SWITCH,coast.debug)
	row(300,"Lightning flashes","Off leaves the thunder")
	choice(300,"lightning",SWITCH,coast.skies.flashes)
	caption("Leaving",LEFT,370,ACROSS)
	var y := 378.0
	var where := Rect2(WIDE-LEFT-PICK,0,PICK-6,30)
	if coast.net:
		row(y,"Another traveler",keyed("F6"))
		where.position.y = y+5
		button(where,"travelers",null,"Back to your travelers")
		y += 46
	row(y,"Quit",(Fallow.line("quit") if Fallow.holds(coast.motion) else "Your traveler leaves the world") if coast.net else "Your journey is saved")
	where.position.y = y+5
	if OS.has_feature("mobile"):
		words("Swipe it away, like any other",Vector2(where.position.x,y+25),where.size.x,14,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	elif asked:
		where.size.x = PICK*.5-6
		button(where,"quit",null,"Quit now")
		where.position.x += PICK*.5
		button(where,"stay",null,"Stay")
	else:
		button(where,"quit",null,"Quit the game")
	if coast.touch:
		draw_touch(y+70)
	draw_foot()

func draw_touch(y: float):
	caption("Fingers",LEFT,y-8,ACROSS)
	row(y,"Aiming a bow","At your second finger, or with a stick under it")
	choice(y,"apart",[[false,"At finger"],[true,"Stick"]],coast.touch.apart)
	if not coast.dev.List.of(coast).is_empty():
		row(y+46,"Development","Places, hours and weather to try")
		button(Rect2(WIDE-LEFT-PICK,y+51,PICK-6,30),"develop",null,"Open the panel")

func draw_fingers():
	var y := 84.0
	for entry in FINGERS:
		words(entry[0],Vector2(LEFT,y+18),170,16,GOLD)
		snug(entry[1],Vector2(LEFT+176,y+18),ACROSS-176,15,PAPER)
		y += 40
	draw_foot()

func draw_foot():
	words("Kept on this %s. The world goes on while this is open." % ("device" if OS.has_feature("mobile") else "computer"),Vector2(LEFT,HIGH-18),ACROSS,13,MUTED)
	words(str(ProjectSettings.get_setting("application/config/version")),Vector2(LEFT,HIGH-18),ACROSS,13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)

# ---------------------------------------------------------------- graphics

func draw_graphics():
	var it = coast.display
	var room: bool = it.may_arrange()
	caption("Screen",LEFT,76,ACROSS)
	row(84,"Window","F11 for full screen and back" if room else "The whole screen, always" if OS.has_feature("mobile") else "Not while playing inside the Godot editor")
	choice(84,"window",it.WINDOWS.keys().map(func(k): return [k,it.WINDOWS[k]]),it.window,room)
	row(130,"Resolution",size_note(it))
	var box := Rect2(WIDE-LEFT-PICK,135,PICK-6,30)
	row(176,"Frame rate",rate_note(it))
	choice(176,"rate",[[30,"30"],[60,"60"],[it.OWN,"Display"],[it.FREE,"No limit"]],it.rate)
	row(222,"In the background",ease_note(it))
	choice(222,"eases",[[true,"Slow down"],[false,"Full speed"]],it.eases,room)
	caption("Detail",LEFT,292,ACROSS)
	row(300,"Level of detail","How much of the world is drawn")
	choice(300,"level",it.LEVELS.keys().map(func(k): return [k,it.LEVELS[k].name]),it.level)
	passage(it.LEVELS[it.level].about,Vector2(LEFT,364),ACROSS,13,PAPER)
	caption("Right now",LEFT,420,ACROSS)
	var size: Vector2i = it.drawn()
	fact(442,"Frames per second","%d" % Engine.get_frames_per_second())
	fact(464,"Longest frame, last 5 seconds","%d ms" % ceili(it.longest()))
	fact(486,"The world is drawn at","%d × %d" % [size.x,size.y])
	passage("If the game is slow all the time, lower the resolution first, then the detail.",Vector2(LEFT,522),ACROSS,13,MUTED)
	draw_foot()
	# Last, for it lies over the rest.
	button(box,"list",null,it.name_of(it.pixels))
	var tip := Vector2(box.end.x-18,box.get_center().y+2)
	draw_colored_polygon([tip+Vector2(-5,-3),tip+Vector2(5,-3),tip+Vector2(0,3)],PAPER)
	if listing:
		draw_sizes(it,box)

func draw_sizes(it,box: Rect2):
	controls.clear()
	controls[box] = ["list",null]
	var sizes: Array = it.offered()
	sizes.reverse()
	frame(Rect2(box.position+Vector2(-4,32),Vector2(box.size.x+8,sizes.size()*32+6)),DARK,GOLD)
	for i in sizes.size():
		var rect := Rect2(box.position+Vector2(0,36+32*i),Vector2(box.size.x,28))
		if sizes[i]==it.pixels:
			frame(rect,Color("354334"),GOLD)
			words(it.name_of(sizes[i]),Vector2(rect.position.x,rect.get_center().y+5),rect.size.x,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			button(rect,"pixels",sizes[i],it.name_of(sizes[i]))

func fact(y: float,what: String,value: String):
	words(what,Vector2(LEFT,y),ACROSS-PICK,14,PAPER)
	words(value,Vector2(WIDE-LEFT-PICK,y),PICK-6,14,GOLD)

func size_note(it) -> String:
	if it.fills():
		return "Every pixel of the screen" if it.pixels==it.NATIVE else "Drawn smaller. Words stay sharp"
	if it.pixels==it.NATIVE:
		return "Drag a corner of the window"
	return "The window stays this size" if get_window().size==it.pixels else "As much of it as there is room for"

func ease_note(it) -> String:
	return "Drawn less often behind other programs" if it.eases else "Drawn as often behind other programs"

func rate_note(it) -> String:
	var own: int = it.beat()
	if not it.even(it.rate,own):
		return "Uneven on this screen, which runs at %d" % own
	match it.rate:
		30: return "Runs cooler and spares the battery"
		60: return "Never more than 60 a second"
		it.FREE: return "As fast as it can. Runs hot"
	return "The same as your screen"+(", %d a second" % own if own>0 else "")

func draw_volume(heard):
	var across := bar()
	var level := roundi((heard.volume_db+30)/3) if heard else 0
	if heard:
		controls[across] = ["volume",null]
	var wide := across.size.x/NOTCHES
	for i in NOTCHES:
		var rect := Rect2(across.position+Vector2(wide*i,0),Vector2(wide-4,across.size.y))
		var full: bool = i<level
		frame(rect,(Color("6d6549") if heard.muted else Color("dfa343")) if full else DARK,GOLD if across.has_point(hover) and heard else Color("786440"))

func draw_keys():
	var wide := (ACROSS-24)*.5
	for c in COLUMNS.size():
		var x := LEFT+(wide+24)*c
		var y := 72.0
		for group in COLUMNS[c]:
			caption(group[0],x,y,wide)
			y += 5
			for entry in group[1]:
				var live: bool = works(entry)
				cap(spelled(entry[0]),Vector2(x,y),live)
				snug(entry[1],Vector2(x+CAPS+6,y+15),wide-CAPS-6,13,PAPER if live else Color("8a8570"))
				y += LINE
			y += 21
	words("Grey keys do nothing "+("online." if coast.net else "in solo play.")+(" On a laptop the F keys may need fn." if OS.get_name()=="macOS" else ""),Vector2(LEFT,HIGH-14),ACROSS,13,MUTED)

func works(entry: Array) -> bool:
	if entry.size()>2 and entry[2]=="dev":
		return not coast.dev.List.of(coast).is_empty()
	return entry.size()<3 or (entry[2]=="online")==(coast.net!=null)

static func spelled(keys: String) -> String:
	return keys.replace("Cmd","⌘" if OS.get_name()=="macOS" else "Ctrl")

func cap(label: String,at: Vector2,live: bool):
	var rect := Rect2(at+Vector2(0,2),Vector2(maxf(22,measure(label,12)+12),17))
	frame(rect,Color("203630") if live else DARK,Color("a98d58") if live else Color("4d4836"))
	words(label,Vector2(rect.position.x,rect.position.y+13),rect.size.x,12,GOLD if live else Color("8a8570"),HORIZONTAL_ALIGNMENT_CENTER)
