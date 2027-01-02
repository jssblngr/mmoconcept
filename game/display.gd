extends Node

# The window, how many pixels the world is drawn with, how often, and in how
# much detail (0.61). Chosen on the Graphics page of the System window
# (system.gd) and kept on this computer under [picture] (client/profile.gd).
# Looks only: nothing here changes what anybody can do or see coming, and the
# server has none of it.
#
# No screen is ever asked to change its own mode. Where the game fills one, a
# smaller resolution means that the world is drawn with fewer pixels and
# stretched to fit, while the words and panels over it stay as sharp as before.
# A window of a chosen size simply is that size, in real pixels.

const Profile = preload("res://client/profile.gd")
const PHONE := {"pixels":Vector2i(1920,1080),"rate":60,"level":"high"}   # an iPhone or iPad, until they choose (docs/ios.md)
const WINDOWS := {"full":"Full screen","borderless":"Borderless","window":"Window"}
const SIZES: Array[Vector2i] = [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
const NATIVE := Vector2i.ZERO        # all the pixels there are; a window of any size
const OWN := 0                       # as often as the display itself changes
const FREE := -1                     # as often as it can be drawn
const RATES := [30,60,OWN,FREE]
# How often it is drawn while another program is in front (0.63), and while
# nothing of it can be seen: minimised, covered, or borderless on a Mac. The
# world itself goes on sixty times a second. For that nobody may go under
# eight a second, the most steps the engine takes in one frame.
const ASIDE := 30
const HIDDEN := 15
# What each level of detail draws. Max is the whole of it, as it was before 0.61. The rest
# leave out what costs the most and shows the least, measured on 24 December
# (docs/playtesting.md): the sun's shadow map, which costs the same at every
# resolution, and the shadows of a fire, which draw everything round it again.
#   sun     pixels across the sun's shadow map, a power of two
#   soft    how smoothly shadows fade at the edge
#   edges   how the edges of things are smoothed
#   plants  the share of what grows underfoot (meadow.gd)
#   fires   whether the nearest fire throws shadows (lamps.gd)
const LEVELS := {
	"low":{"name":"Low","sun":1024,"soft":RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,"edges":Viewport.MSAA_DISABLED,"plants":.35,"fires":false,
		"about":"Blurred shadows, a third of the plants underfoot, rougher edges, and fires that throw no shadows."},
	"medium":{"name":"Medium","sun":2048,"soft":RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,"edges":Viewport.MSAA_2X,"plants":.65,"fires":false,
		"about":"Softer shadows, two thirds of the plants underfoot, and fires that throw no shadows."},
	"high":{"name":"High","sun":2048,"soft":RenderingServer.SHADOW_QUALITY_SOFT_LOW,"edges":Viewport.MSAA_2X,"plants":1.0,"fires":true,
		"about":"The sun’s shadows are a little softer. Everything else is as on Max."},
	"max":{"name":"Max","sun":4096,"soft":RenderingServer.SHADOW_QUALITY_SOFT_LOW,"edges":Viewport.MSAA_2X,"plants":1.0,"fires":true,
		"about":"Nothing is left out."},
}
const LEAST := .25                   # and never drawn smaller than this share
const SETTLES := 1.2                 # seconds a Mac takes to slide into full screen or out
const REMEMBERS := 5                 # seconds for which the longest frame is told

var coast
var window := "window"
var pixels := NATIVE
var rate := OWN
var level := "max"
var eases := true                    # slows down in the background
var free := Vector2i.ZERO            # how big the player last made the window
var filled := false                  # or whether it was zoomed to fill the desktop
var recalled := false                # the loading screen saw to it (boot.gd)
var _before := "window"              # what F11 goes back to
var _busy := false
var _again := false
var _unkept := 0.0                   # seconds until the window's size is written down
var _beat := 0                       # how often the display changed when last asked
var _full := 0                       # how often it is drawn when it is in front
var _aside := false
var _seen := true
var _last := 0
var _peak := 0.0
var _peaks: Array[float] = []
var _second := 0.0

func _ready():
	get_window().size_changed.connect(resized)
	_full = Engine.max_fps

# ---------------------------------------------------------------- choosing

func set_window(kind: String):
	if not WINDOWS.has(kind) or not may_arrange():
		return
	note()
	if window!="full":
		_before = window
	window = kind
	keep("window",kind)
	arrange()

# F11: to the whole screen and back to whatever it was.
func toggle():
	set_window(_before if window=="full" else "full")

func set_pixels(size: Vector2i):
	note()
	pixels = size
	keep("pixels",spell(size))
	arrange()

func set_rate(times: int):
	if times in RATES:
		rate = times
		keep("rate",times)
		pace()

func set_eases(on: bool):
	eases = on
	keep("eases",on)
	slacken()

func set_level(name_: String):
	if LEVELS.has(name_):
		level = name_
		keep("detail",name_)
		dress()

func keep(key: String,value):
	if coast:
		coast.keep_setting(key,value)
	else:
		Profile.keep(null,"picture",{key:value})

# As they were left. Anything that makes no sense in the file is passed over.
func recall(file: ConfigFile):
	recalled = true
	window = str(file.get_value("picture","window",""))
	if not WINDOWS.has(window):
		# Until 0.61 it was full screen or not. What Windows was given then is
		# what is called borderless now.
		var whole := "borderless" if OS.get_name()=="Windows" else "full"
		window = whole if str(file.get_value("picture","full_screen",false))=="true" else "window"
	var small := OS.has_feature("mobile")
	pixels = read(file.get_value("picture","pixels",spell(PHONE.pixels) if small else ""))
	free = read(file.get_value("picture","size",""))
	filled = str(file.get_value("picture","filled",false))=="true"
	var times = file.get_value("picture","rate",PHONE.rate if small else OWN)
	rate = times if times is int and times in RATES else OWN
	eases = str(file.get_value("picture","eases",true))!="false"
	level = str(file.get_value("picture","detail",PHONE.level if small else "max"))
	if not LEVELS.has(level):
		level = "max"
	arrange()
	# Left alone unless chosen, so that --max-fps and the like still work.
	if rate!=OWN:
		pace()

static func spell(size: Vector2i) -> String:
	return "%dx%d" % [size.x,size.y] if size!=NATIVE else ""

static func read(value) -> Vector2i:
	var parts := str(value).split("x")
	if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return NATIVE
	var size := Vector2i(int(parts[0]),int(parts[1]))
	return size if size.x>=320 and size.y>=180 and size.x<=16384 and size.y<=16384 else NATIVE

# ---------------------------------------------------------------- the window

# A game shown inside the editor's own window has none of its own to change.
# It can still be drawn with fewer pixels. Nor is there any window on a phone.
func may_arrange() -> bool:
	return not Engine.is_embedded_in_editor() and not OS.has_feature("mobile")

# What the window is, whoever made it so: a Mac's green button does it too.
func now() -> String:
	var it := get_window()
	if it.mode==Window.MODE_EXCLUSIVE_FULLSCREEN or it.mode==Window.MODE_FULLSCREEN and OS.get_name()!="Windows":
		return "full"
	return "borderless" if it.mode==Window.MODE_FULLSCREEN or it.borderless else "window"

# Whether the picture fills something whose size is not ours to choose.
func fills() -> bool:
	return window!="window" or not may_arrange()

# Make the window what was chosen. A Mac slides in and out of full screen, and
# a window that is changed again while it slides can be left broken. So changes
# wait their turn, and only the last one asked for is made.
func arrange():
	if not may_arrange():
		fit()
		return
	_again = true
	if _busy:
		return
	_busy = true
	while _again:
		_again = false
		await put()
	_busy = false
	fit()

func put():
	var it := get_window()
	var was := now()
	if was!=window and it.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
		it.mode = Window.MODE_WINDOWED
		await settled()
	match window:
		"full":
			if was=="full":
				return
			bare(false)
			hold(false)
			it.mode = Window.MODE_EXCLUSIVE_FULLSCREEN if OS.get_name()=="Windows" else Window.MODE_FULLSCREEN
			await settled()
		"borderless":
			if OS.get_name()=="Windows":
				it.mode = Window.MODE_FULLSCREEN
				return
			if it.mode==Window.MODE_MAXIMIZED:
				it.mode = Window.MODE_WINDOWED
				await settled()
			hold(false)
			bare(true)
			it.position = DisplayServer.screen_get_position(it.current_screen)
			it.size = DisplayServer.screen_get_size(it.current_screen)
		_:
			# Nothing has been asked of it yet: it stays as it opened.
			if was=="window" and pixels==NATIVE and free==NATIVE and not filled and not it.unresizable:
				return
			bare(false)
			hold(false)
			if pixels==NATIVE and filled:
				it.mode = Window.MODE_MAXIMIZED
				return
			if it.mode==Window.MODE_MAXIMIZED:
				it.mode = Window.MODE_WINDOWED
				await settled()
			stand(pixels if pixels!=NATIVE else free if free!=NATIVE else opened())
			hold(pixels!=NATIVE)

# Only when it is a change: a Mac takes the window away and brings it back.
func bare(on: bool):
	if get_window().borderless!=on:
		get_window().borderless = on

func hold(on: bool):
	if get_window().unresizable!=on:
		get_window().unresizable = on

func settled():
	await get_tree().create_timer(SETTLES if OS.get_name()=="macOS" else .1,true,false,true).timeout

# How big it is when nobody has said.
static func opened() -> Vector2i:
	return Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),ProjectSettings.get_setting("display/window/size/viewport_height"))

# In the middle of the desktop, clear of the menu bar and the dock.
func stand(size: Vector2i):
	var it := get_window()
	var desk := DisplayServer.screen_get_usable_rect(it.current_screen)
	var frame := it.get_size_with_decorations()-it.size
	var corner := it.position-it.get_position_with_decorations()
	var fitted := within(size,desk.size-frame)
	var place := desk.position+(desk.size-fitted-frame)/2+corner
	# Moved first: a Mac will not resize a window that just fills the desktop.
	it.position = place
	it.size = fitted
	it.position = place

# The same shape, no bigger than there is room for.
static func within(size: Vector2i,room: Vector2i) -> Vector2i:
	if room.x<=0 or room.y<=0:
		return size
	var share := minf(1.0,minf(float(room.x)/size.x,float(room.y)/size.y))
	return Vector2i(Vector2(size)*share)

func resized():
	fit()
	if _busy or not may_arrange() or get_window().mode==Window.MODE_MINIMIZED:
		return
	var is_ := now()
	if is_!=window:
		# Somebody used the system's own buttons.
		set_window(is_)
	else:
		note()

# How big the player has made a window that can be any size, for next time.
func note():
	var it := get_window()
	if _busy or window!="window" or pixels!=NATIVE or not may_arrange() or it.mode==Window.MODE_MINIMIZED or now()!="window":
		return
	filled = it.mode==Window.MODE_MAXIMIZED
	if not filled:
		free = it.size
	_unkept = 1.0

# ---------------------------------------------------------------- the picture

# How much of the picture's width and height the world is drawn with.
static func share_of(whole: Vector2i,wanted: Vector2i) -> float:
	if wanted==NATIVE or whole.x<=0 or whole.y<=0:
		return 1.0
	var share := minf(float(wanted.x)/whole.x,float(wanted.y)/whole.y)
	return 1.0 if share>.995 else maxf(share,LEAST)

func fit():
	var it := get_window()
	it.scaling_3d_scale = share_of(it.size,pixels)

func drawn() -> Vector2i:
	var it := get_window()
	return Vector2i(Vector2(it.size)*it.scaling_3d_scale)

# What can be chosen here, the smallest first, and all there is last.
func offered() -> Array:
	var it := get_window()
	var room := it.size if not may_arrange() else DisplayServer.screen_get_size(it.current_screen)
	if not fills():
		room = DisplayServer.screen_get_usable_rect(it.current_screen).size-(it.get_size_with_decorations()-it.size)
	var out: Array = SIZES.filter(func(s): return s==pixels or s.x<=room.x and s.y<=room.y and s!=room)
	if pixels!=NATIVE and pixels not in out:
		out.append(pixels)
		out.sort()
	return out+[NATIVE]

func name_of(size: Vector2i) -> String:
	if size!=NATIVE:
		return "%d × %d" % [size.x,size.y]
	return "Match the display" if fills() else "Any size"

# Every rate but "no limit" also waits for the display, so nothing tears.
func pace():
	_beat = beat()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if rate==FREE else DisplayServer.VSYNC_ENABLED)
	_full = limit(rate,_beat)
	slacken()

# A game nobody is playing just now need not warm the machine. Whoever plays
# stood still when the window lost its place (coast.gd), so nothing is missed.
# Inside the Godot editor there is no telling who is in front.
func slacken():
	Engine.max_fps = eased(_full,_beat,_seen) if _aside and eases and may_arrange() else _full

# Never more than was chosen.
static func eased(most: int,hertz: int,seen: bool) -> int:
	var slow := limit(ASIDE,hertz) if seen else HIDDEN
	return mini(most,slow) if most>0 else slow

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_aside = what==NOTIFICATION_APPLICATION_FOCUS_OUT
		_seen = true
		slacken()
		# Slow on purpose is no stutter.
		_peaks.clear()
		_peak = 0.0
		_last = 0

# How often the display changes, or 0 where nobody can say.
func beat() -> int:
	return maxi(0,roundi(DisplayServer.screen_get_refresh_rate(get_window().current_screen)))

# The engine's own clock never quite agrees with the display's. Holding a frame
# back with both would let them drift apart and lose one every so often. So
# where the display can do it evenly the clock lets go a millisecond or two
# early, and the display does the rest.
static func limit(times: int,hertz: int) -> int:
	if times<=0:
		return 0
	return times*16/15 if hertz>=times-1 and even(times,hertz) else times

# Whether each picture stays up as long as the last. Sixty on a 75 Hz screen
# shows every fourth one twice as long, which looks like a stutter.
static func even(times: int,hertz: int) -> bool:
	return times<=0 or hertz<=times+1 or absi(hertz-roundi(float(hertz)/times)*times)<=1

func dress():
	var now_: Dictionary = LEVELS[level]
	RenderingServer.directional_shadow_atlas_set_size(now_.sun,true)
	RenderingServer.directional_soft_shadow_filter_set_quality(now_.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(now_.soft)
	get_window().msaa_3d = now_.edges
	if coast.meadow:
		coast.meadow.share = now_.plants
	if coast.lamps:
		coast.lamps.casts = now_.fires
	preload("res://moonglow.gd").ripples = level!="low"

# ---------------------------------------------------------------- how it goes

# One long frame is what a stutter is, and an average hides it.
func _process(_dt):
	if _aside and _seen!=DisplayServer.window_can_draw():
		_seen = not _seen
		slacken()
	var at := Time.get_ticks_usec()
	var took := (at-_last)/1000.0 if _last else 0.0
	_last = at
	_peak = maxf(_peak,took)
	_second += took
	if _second>=1000.0:
		_second = 0.0
		# The window may have been moved to another screen.
		if rate>0 and beat()!=_beat:
			pace()
		_peaks.append(_peak)
		_peak = 0.0
		if _peaks.size()>REMEMBERS:
			_peaks.pop_front()
	if _unkept>0:
		_unkept -= took/1000.0
		if _unkept<=0:
			keep("size",spell(free))
			keep("filled",filled)

# Milliseconds the longest of the last few seconds' frames took.
func longest() -> float:
	return _peaks.reduce(maxf,_peak)

func reading() -> String:
	var size := drawn()
	return "%d FPS, longest %d ms, %d × %d %s" % [Engine.get_frames_per_second(),ceili(longest()),size.x,size.y,LEVELS[level].name]
