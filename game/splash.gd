extends CanvasLayer

# The loading screen (0.66): Gawky, the version and a bar. The engine shows the
# same picture while it starts (project.godot), so he is there from the moment
# the window opens until the world behind him is built and drawn.
#
# It is honest: the bar moves when something is done, and each step has the
# share of it that it was measured to take. What is done behind it is
#   boot.gd     reading the files that changed
#   coast.gd    building the world, which tells of it as it goes (told)
#   finish()    the ground close by, what the hive is drawn with (firsts.gd),
#               and then the first sight of the world itself, a little at a time
# The world holds its breath meanwhile, so nobody is bitten behind the curtain.
#
# Never on a server, without a screen, or in a test that builds its own scene.

const PICTURE := "res://art/splash.png"
const GROUND := Color("13211e")      # what the picture's edges are
const BRASS := Color("edca82")
const PAPER := Color("f3e7c9")
const WIDE := 380.0
const FADES := .45
const ASIDE := .20                   # of the width of the screen
const STEPS := .6                    # seconds it takes him to step there
const SMALL := .25                   # of its width and height, while it is drawn behind him
const LOST := 12.0                   # seconds with nothing to do before it gives up
# Where the bar stands when each part is done, of 1. Measured on 24 December,
# on a second start with nothing changed (docs/playtesting.md).
const CHECKED := .03
const READ := .35
const BUILT := .53
const LAID := .60
const MET := .64
const READIED := .78
const SEEN := .97
# How much of it goes to looking everything over first, when that is needed.
const LOOKING := .45
# The largest parts of the game by how long they take to read, and what that
# was in milliseconds, so that the bar can move in between.
const PIECES := [["res://character.gd",300],["res://encounter.gd",140],["res://traveler.gd",140],["res://world.gd",460],
	["res://world/hollow.gd",250],["res://satchel.gd",80],["res://conversation.gd",170],["res://server/host.gd",130],["res://shared.gd",150],
	["res://world/stream.gd",60],["res://meadow.gd",140],["res://voyage/voyage.gd",400],["res://coast.tscn",380]]

var part := 0.0
var from := 0.0                      # what the looking over has had of it
var _fill := Polygon2D.new()
var _all := Control.new()
var _picture := portrait()
var _under := VBoxContainer.new()    # the words and the bar
var _news := Label.new()             # and below it what else there is to know (say)
var _idle := 0.0
var _pieces := []
var _last := 0
var _done := false
var _unseen := []                    # kinds of thing not yet let in (sight)
var _held                            # the world, while it waits
var Firsts                           # firsts.gd, once the world is there: it brings half of it along

# Whether there is anyone to show it to.
static func wanted(args: PackedStringArray) -> bool:
	return DisplayServer.get_name()!="headless" and not "server" in args and not "admin" in args and not OS.has_feature("server_package")

# "v0.66", or "v0.66.1" if there has been a second try at it.
static func number() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	return "v"+(version.trim_suffix(".0") if version.count(".")>1 else version)

func _init():
	name = "Splash"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_all)
	_all.add_child(_picture)
	var under := _under
	under.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	under.grow_horizontal = Control.GROW_DIRECTION_BOTH
	under.grow_vertical = Control.GROW_DIRECTION_BEGIN
	under.offset_bottom = -58
	under.add_theme_constant_override("separation",16)
	_all.add_child(under)
	var words := Label.new()
	words.text = str(ProjectSettings.get_setting("application/config/name"))+" "+number()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size",22)
	words.add_theme_color_override("font_color",PAPER)
	under.add_child(words)
	var groove := ColorRect.new()
	groove.color = Color("0a1412")
	groove.custom_minimum_size = Vector2(WIDE,6)
	under.add_child(groove)
	# A plain shape and not a control: how long it is can be changed, and drawn,
	# in the middle of something that takes seconds (told).
	_fill.polygon = PackedVector2Array([Vector2.ZERO,Vector2(WIDE,0),Vector2(WIDE,6),Vector2(0,6)])
	_fill.color = BRASS
	_fill.scale.x = 0
	groove.add_child(_fill)
	_news.position = Vector2(-200,16)
	_news.size = Vector2(WIDE+400,20)
	_news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news.add_theme_font_size_override("font_size",15)
	_news.add_theme_color_override("font_color",PAPER)
	groove.add_child(_news)

# Him, over the whole of a screen of any shape. The sign-in screen has him too.
static func portrait() -> Control:
	var back := ColorRect.new()
	back.color = GROUND
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.clip_contents = true
	var him := TextureRect.new()
	him.name = "Him"
	him.texture = load(PICTURE)    # not brought in with the script: after a pull it may not be imported yet, and boot.gd says so
	him.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	him.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	him.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	him.set_anchors_preset(Control.PRESET_FULL_RECT)
	him.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(him)
	return back

# To the left of the middle, by so much of the way: there he has company.
static func aside(share: float,picture: Control):
	var him: Control = picture.get_node("Him")
	him.anchor_left = -ASIDE*share
	him.anchor_right = 1.0-ASIDE*share

func _ready():
	# Nothing of the world is drawn until it is time to.
	get_viewport().disable_3d = true

# What is pressed while he is there is not meant for the world.
func _input(event: InputEvent):
	if not _done and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()

# If a mistake somewhere has stopped the work, the world is better than nothing.
func _process(dt: float):
	_idle += minf(dt,.1)
	if _idle>LOST and not _done:
		push_warning("The loading screen was left standing at %d%%." % roundi(part*100))
		lift()

# A newer version comes while he is still there, and then the game closes by itself. It
# would look like a fall if nobody said so (client/updates.gd).
func say(text: String):
	_news.text = text

func reach(share: float):
	stand(lerpf(from,1.0,share))

func stand(at: float):
	_idle = 0.0
	part = clampf(at,part,1.0)
	_fill.scale.x = part

# While everything is looked over, which comes before all the rest (boot.gd).
func looked(share: float):
	from = LOOKING
	stand(share*LOOKING)
	show_now()

# From the middle of something: show it now. With the world itself not drawn
# yet this takes a millisecond or two.
func told(share: float):
	reach(lerpf(READ,BUILT,share))
	show_now()

func show_now():
	if Time.get_ticks_msec()-_last>40:
		_last = Time.get_ticks_msec()
		RenderingServer.force_draw()

func breath():
	await get_tree().process_frame

# The game itself, a piece at a time. They are kept until the world has them.
func read():
	var all := 0.0
	for piece in PIECES:
		all += piece[1]
	var done := 0.0
	for piece in PIECES:
		_pieces.append(load(piece[0]))
		done += piece[1]
		reach(lerpf(CHECKED,READ,done/all))
		await breath()

# ------------------------------------------------------------ the world

func finish(coast):
	Firsts = load("res://firsts.gd")
	_pieces.clear()
	_held = coast
	var alone: bool = coast.net==null
	if alone:
		coast.set_physics_process(false)
	coast.stream.set_process(false)
	# Whatever was put off until the scene stood (coast.gd, --at and the like).
	await breath()
	get_tree().root.move_child(self,-1)
	reach(BUILT)
	await lay(coast.stream)
	if _done:
		return
	coast.stream.set_process(true)
	await gather(coast)
	if _done:
		return
	var stage = Firsts.new()
	add_child(stage)
	await stage.show_all(coast,func(share): reach(lerpf(MET,READIED,share)))
	stage.queue_free()
	if _done:
		return
	await sight(coast)
	reach(1.0)
	await breath()
	var gate = coast.net.gate if not alone and coast.net.get("gate") else null
	await lift(gate if gate and gate.visible_gate() else null)

# The ground close by, a tile at a time.
func lay(stream):
	var p: Vector2 = stream.focus()
	var keys: Array = stream.wanting(p)
	for i in keys.size():
		stream.place(keys[i],load(stream.Map.scene_path(keys[i])))
		reach(lerpf(BUILT,LAID,(i+1.0)/keys.size()))
		await breath()
	stream.update(p)
	stream.coverage_changed.emit()

# Whoever is about, one at a time.
func gather(coast):
	var p: Vector2 = coast.stream.focus()
	var who: Array = coast.neighbors.missing(p)
	for id in who:
		coast.neighbors.ask(id)
	for i in who.size():
		coast.neighbors.somebody(who[i])
		reach(lerpf(LAID,MET,(i+1.0)/who.size()))
		await breath()
	coast.neighbors.animate(p,0.0,coast.stream)

# The first time a thing is drawn is when the computer works out how, which
# takes far longer than drawing it. So the world is let in a few kinds of
# thing at a time, behind him, each just as it will be seen.
func sight(coast):
	var kinds := {}
	for thing in coast.find_children("*","GeometryInstance3D",true,false):
		if thing.is_visible_in_tree():
			var kind: String = Firsts.kind(thing)
			if not kinds.has(kind):
				kinds[kind] = []
			kinds[kind].append(weakref(thing))
			RenderingServer.instance_set_visible(thing.get_instance(),false)
	# Small, too: nobody sees it, and how it is drawn does not depend on that.
	get_window().scaling_3d_scale = SMALL
	get_viewport().disable_3d = false
	_unseen = kinds.values()
	var all := maxi(1,_unseen.size())
	var many := 1
	await breath()
	while _unseen:
		var began := Time.get_ticks_msec()
		for i in mini(many,_unseen.size()):
			let_in()
		reach(lerpf(READIED,SEEN,1.0-float(_unseen.size())/all))
		await breath()
		many = Firsts.next(many,Time.get_ticks_msec()-began)
	coast.display.fit()
	# And until it goes as it will go.
	for i in 4:
		var began := Time.get_ticks_msec()
		await breath()
		if i>1 and Time.get_ticks_msec()-began<50:
			break

func let_in():
	for one in _unseen.pop_back():
		var thing = one.get_ref()
		if thing:
			RenderingServer.instance_set_visible(thing.get_instance(),thing.is_visible_in_tree())

# Into the world, or aside for the sign-in screen, which has him as well.
func lift(gate=null):
	if _done:
		return
	_done = true
	get_viewport().disable_3d = false
	while _unseen:
		let_in()
	if is_instance_valid(_held):
		_held.set_physics_process(true)
		_held.stream.set_process(true)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var goes := create_tween()
	if gate:
		gate.panel.modulate.a = 0.0
		goes.tween_property(_under,"modulate:a",0.0,.2)
		goes.tween_method(aside.bind(_picture),0.0,1.0,STEPS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await goes.finished
		_all.hide()
		goes = create_tween()
		goes.tween_property(gate.panel,"modulate:a",1.0,FADES)
	else:
		goes.tween_property(_all,"modulate:a",0.0,FADES)
	await goes.finished
	queue_free()
