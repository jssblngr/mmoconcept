# The window, the resolution, the frame rate and the level of detail (display.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/display.gd
# With a display it also opens, fills and resizes a real window. That needs a
# window manager, for example openbox:
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 2560x1600x24" \
#   sh -c 'openbox & sleep 1; godot --audio-driver Dummy --rendering-driver opengl3 -s tests/display.gd'
extends SceneTree

const Display = preload("res://display.gd")
const Meadow = preload("res://meadow.gd")
const Lamps = preload("res://lamps.gd")
const Profile = preload("res://client/profile.gd")

# Stands in for coast.gd, which is only asked to write things down.
class Stand extends Node:
	var kept := {}
	var meadow
	var lamps
	func keep_setting(key: String,value):
		kept[key] = value

var failures := 0
var stand := Stand.new()
var it

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	sums()
	root.add_child(stand)
	it = Display.new()
	it.coast = stand
	stand.add_child(it)
	remembered()
	detail()
	pace()
	aside()
	if DisplayServer.get_name()=="headless":
		await tree()
	else:
		await windows()
	print("Display failures ",failures)
	quit(1 if failures else 0)

# ---------------------------------------------------------------- sums

func sums():
	var air := Vector2i(2880,1800)
	check(Display.share_of(air,Display.NATIVE)==1.0,"every pixel, unless told otherwise")
	check(is_equal_approx(Display.share_of(air,Vector2i(1920,1080)),.6),"1080 lines of an M1 Air's 1800")
	check(Display.share_of(Vector2i(1920,1080),Vector2i(1920,1080))==1.0,"the very same size is untouched")
	check(Display.share_of(Vector2i(1280,720),Vector2i(3840,2160))==1.0,"never drawn larger than it is shown")
	check(Display.share_of(Vector2i(7680,4320),Vector2i(1280,720))==Display.LEAST,"nor smaller than a quarter")
	check(Display.share_of(Vector2i.ZERO,Vector2i(1280,720))==1.0,"no window yet")
	check(Display.within(Vector2i(1920,1080),Vector2i(2880,1650))==Vector2i(1920,1080),"room for it")
	var small := Display.within(Vector2i(2560,1440),Vector2i(1280,1000))
	check(small==Vector2i(1280,720),"the same shape where there is not (%s)" % small)
	for size in Display.SIZES:
		check(Display.read(Display.spell(size))==size,"%s is written and read" % size)
	for nonsense in ["","x","1920","1920x","ax b","1920x1080x3","5x5","99999x99999",null,7]:
		check(Display.read(nonsense)==Display.NATIVE,"%s is no size" % [nonsense])
	check(Display.spell(Display.NATIVE)=="","every pixel is written as nothing")
	# [chosen, the display, what the engine holds to, whether it is even]
	for case in [[60,60,64,true],[60,59,64,true],[60,0,60,true],[60,75,60,false],[60,120,64,true],[60,144,60,false],[60,50,60,true],[30,60,32,true],[30,75,30,false],[30,120,32,true],[Display.OWN,75,0,true],[Display.FREE,60,0,true]]:
		check(Display.limit(case[0],case[1])==case[2] and Display.even(case[0],case[1])==case[3],"%d on a %d Hz display" % [case[0],case[1]])
	# [when in front, the display, whether it can be seen, what it is held to behind]
	for case in [[0,60,true,32],[0,60,false,15],[64,60,true,32],[30,75,true,30],[30,75,false,15],[20,60,true,20],[10,60,false,10],[0,0,true,30]]:
		check(Display.eased(case[0],case[1],case[2])==case[3],"in the background: %s" % [case])
	check(Engine.physics_ticks_per_second/Display.HIDDEN<Engine.max_physics_steps_per_frame,"the world still keeps its pace")
	for name_ in Display.LEVELS:
		check(nearest_po2(Display.LEVELS[name_].sun)==Display.LEVELS[name_].sun,"the renderer rounds a shadow map to a power of two (%s)" % name_)

# ---------------------------------------------------------------- kept

func file(values: Dictionary) -> ConfigFile:
	var out := ConfigFile.new()
	for key in values:
		out.set_value("picture",key,values[key])
	return out

func remembered():
	it.recall(file({}))
	check([it.window,it.pixels,it.rate,it.level]==["window",Display.NATIVE,Display.OWN,"max"],"with nothing kept it is as it always was")
	check(Engine.max_fps==0,"and --max-fps is left alone")
	it.recall(file({"window":"window","pixels":"1920x1080","rate":60,"detail":"medium","size":"1500x900"}))
	check([it.window,it.pixels,it.rate,it.level]==["window",Vector2i(1920,1080),60,"medium"] and it.free==Vector2i(1500,900),"as it was left")
	check(Engine.max_fps==Display.limit(60,it.beat()),"the lock is on from the start")
	it.recall(file({"window":"sideways","pixels":"lots","rate":61,"detail":"ultra","size":"tiny"}))
	check([it.window,it.pixels,it.rate,it.level]==["window",Display.NATIVE,Display.OWN,"max"],"nonsense in the file is ignored")
	it.recall(file({"eases":false}))
	check(not it.eases,"full speed in the background is remembered")
	it.recall(file({"eases":"perhaps"}))
	check(it.eases,"and slowing down is the rule")
	it.set_rate(61)
	it.set_level("ultra")
	it.set_window("sideways")
	check([it.window,it.rate,it.level]==["window",Display.OWN,"max"],"nor can it be chosen")
	stand.kept.clear()

func pace():
	it.set_rate(30)
	check(Engine.max_fps==30 and stand.kept.rate==30,"thirty")
	it.set_rate(60)
	check(Engine.max_fps==Display.limit(60,it.beat()) and stand.kept.rate==60,"sixty")
	it.set_rate(Display.FREE)
	check(Engine.max_fps==0,"no limit")
	it.set_rate(Display.OWN)
	check(Engine.max_fps==0,"nor any but the display's own")

# Another program in front, and back again.
func aside():
	var seen: bool = DisplayServer.window_can_draw()
	var slow := Display.eased(0,it.beat(),seen)
	Engine.max_fps = 90                # as --max-fps would
	it._full = 90
	it._peaks.assign([200.0])
	it.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	it._process(0)
	check(Engine.max_fps==slow,"slower behind another program (%d)" % Engine.max_fps)
	it.set_eases(false)
	check(Engine.max_fps==90 and stand.kept.eases==false,"unless that is not wanted")
	it.set_eases(true)
	check(Engine.max_fps==slow,"and slower again")
	it.set_rate(60)
	check(Engine.max_fps==Display.eased(Display.limit(60,it.beat()),it.beat(),seen),"a rate chosen meanwhile waits")
	it._peak = 66.0
	it.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	it._process(0)
	check(Engine.max_fps==Display.limit(60,it.beat()) and it.longest()==0.0,"and holds once it is in front, with no stutter told")
	it.set_rate(Display.OWN)
	check(Engine.max_fps==0,"as before")

# ---------------------------------------------------------------- detail

func detail():
	stand.meadow = Meadow.new()
	stand.lamps = Lamps.new()
	for name_ in Display.LEVELS:
		it.set_level(name_)
		var wanted: Dictionary = Display.LEVELS[name_]
		check(root.msaa_3d==wanted.edges and is_equal_approx(stand.meadow.share,wanted.plants) and stand.lamps.casts==wanted.fires,"%s reaches the world" % name_)
		check(stand.kept.detail==name_,"and is kept")
	var most: Dictionary = Display.LEVELS.max
	check(most.sun==ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size") and most.soft==ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"),"max is the project's own sun")
	check(most.edges==ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") and most.plants==1.0 and most.fires,"and leaves nothing out")
	for key in ["sun","soft","edges","plants"]:
		var last := -1.0
		for name_ in Display.LEVELS:
			check(Display.LEVELS[name_][key]>=last,"%s never draws less than the level below (%s)" % [name_,key])
			last = Display.LEVELS[name_][key]
	stand.meadow.free()
	stand.lamps.free()
	stand.meadow = null
	stand.lamps = null

# ---------------------------------------------------------------- the game's own scene

# Fewer plants are some of the same ones, in the same places; what is laid
# already is laid again; and only the scene the game runs writes anything down.
func tree():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var cell := Vector2i((scene.motion.point/Meadow.CELL).floor())
	var all: PackedFloat32Array = laid(scene.meadow,cell)
	scene.display.set_level("low")
	var some: PackedFloat32Array = laid(scene.meadow,cell)
	check(some.size()>0 and some.size()<all.size()*.6 and all.slice(0,some.size())==some,"the first of the same plants (%d of %d)" % [some.size()/20,all.size()/20])
	scene.meadow.cells[Vector2i.ZERO] = null
	scene.display.set_level("max")
	check(scene.meadow.cells.is_empty() and laid(scene.meadow,cell)==all,"and all of them again")
	check(not FileAccess.file_exists(Profile.FILE),"a test's scene keeps nothing")
	scene.set_readout(true)
	scene.present(Vector2.ZERO,1.0/60)
	check("FPS, longest" in scene.info.text and "Max" in scene.info.text,"F3 tells the longest frame and the level (%s)" % scene.info.text.left(60))
	# What was chosen is there when the game starts, lightning too.
	current_scene = scene
	scene.set_lightning(false)
	scene.display.set_level("medium")
	scene.display.set_rate(60)
	scene.display.set_pixels(Vector2i(1920,1080))
	current_scene = null
	scene.queue_free()
	await process_frame
	Engine.max_fps = 0
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	check(not scene.skies.flashes,"no lightning, if that was the choice")
	check(scene.display.level=="medium" and is_equal_approx(scene.meadow.share,.65) and not scene.lamps.casts and root.msaa_3d==Viewport.MSAA_2X,"the detail")
	check(scene.display.rate==60 and Engine.max_fps==Display.limit(60,scene.display.beat()) and scene.display.pixels==Vector2i(1920,1080),"the lock and the resolution")
	Engine.max_fps = 0
	scene.queue_free()
	await create_timer(.3).timeout

func laid(meadow,cell: Vector2i) -> PackedFloat32Array:
	meadow.wake()
	meadow.job = {}
	meadow.begin(cell)
	while not meadow.lay(200):
		pass
	var plants: PackedFloat32Array = meadow.job.plants
	meadow.job = {}
	return plants

# ---------------------------------------------------------------- a real window

func rest():
	await create_timer(.7).timeout

func windows():
	var screen := DisplayServer.screen_get_size()
	it.recall(file({}))
	it.set_window("window")
	await rest()
	var first := root.size
	check(root.mode==Window.MODE_WINDOWED and root.scaling_3d_scale==1.0,"it opens as a window")
	it.set_pixels(Vector2i(1600,900))
	await rest()
	check(root.size==Vector2i(1600,900) and root.unresizable and root.scaling_3d_scale==1.0,"a window of just that size (%s)" % root.size)
	var middle := root.position+root.size/2
	check((middle-screen/2).length()<60,"in the middle (%s)" % middle)
	it.set_pixels(Display.NATIVE)
	await rest()
	check(root.size==first and not root.unresizable,"and back to what it was (%s, %s)" % [root.size,first])
	root.size = Vector2i(1400,800)
	await create_timer(1.6).timeout
	check(it.free==Vector2i(1400,800) and stand.kept.get("size")=="1400x800","a size dragged by hand is kept (%s)" % [stand.kept.get("size")])
	# Covering the screen.
	it.set_window("borderless")
	await rest()
	check(root.size==screen and root.borderless and it.now()=="borderless","borderless covers the screen (%s of %s)" % [root.size,screen])
	it.set_pixels(Vector2i(1920,1080))
	await rest()
	check(root.size==screen and it.drawn()==Vector2i(Vector2(screen)*Display.share_of(screen,Vector2i(1920,1080))),"drawn with fewer pixels and shown as large (%s)" % it.drawn())
	check(it.drawn().x<=1920 and it.drawn().y<=1080,"no more than were asked for")
	check(Vector2i(1920,1080) in it.offered() and it.offered()[-1]==Display.NATIVE and not Vector2i(3840,2160) in it.offered(),"only sizes the screen can show are offered (%s)" % [it.offered()])
	it.toggle()
	await rest()
	check(it.now()=="full" and it.window=="full" and it.drawn().y<=1080,"F11 fills it, as sharp as before")
	it.toggle()
	await rest()
	check(it.now()=="borderless" and root.size==screen,"and goes back to borderless")
	it.set_window("window")
	await rest()
	check(it.now()=="window" and root.size==Vector2i(1920,1080) and root.scaling_3d_scale==1.0,"in a window it is a window of that size")
	it.set_pixels(Display.NATIVE)
	await rest()
	check(root.size==Vector2i(1400,800),"and at last the player's own again (%s)" % root.size)
	# Hurried: only the last wish counts.
	for kind in ["full","window","borderless","full","window"]:
		it.set_window(kind)
	await create_timer(1.5).timeout
	check(it.now()=="window" and not root.borderless and root.size==Vector2i(1400,800),"however fast it is pressed (%s)" % root.size)
	# What the desktop's own button does is noticed.
	root.mode = Window.MODE_FULLSCREEN
	await create_timer(1.5).timeout
	check(it.window=="full","so is a window filled by other means")
	root.mode = Window.MODE_WINDOWED
	await create_timer(1.5).timeout
	check(it.window=="window","and let go again")
	# Out of sight: minimised, and up again.
	it.set_rate(60)
	root.mode = Window.MODE_MINIMIZED
	await create_timer(1.5).timeout
	check(it._aside and Engine.max_fps==Display.HIDDEN,"minimised, it is drawn seldom (%d)" % Engine.max_fps)
	var ticks := Engine.get_physics_frames()
	await create_timer(1.0,true,false,true).timeout
	ticks = Engine.get_physics_frames()-ticks
	check(ticks>=52 and ticks<=68,"and the world goes on as fast as ever (%d in a second)" % ticks)
	root.mode = Window.MODE_WINDOWED
	root.grab_focus()
	await create_timer(1.5).timeout
	check(not it._aside and Engine.max_fps==Display.limit(60,it.beat()),"and as often as before once it is back (%d)" % Engine.max_fps)
	it.set_rate(Display.OWN)
	# Where things are on the screen does not depend on how they are drawn.
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.make_current()
	var before := eye.unproject_position(Vector3(1,1,-5))
	root.scaling_3d_scale = .5
	check(eye.unproject_position(Vector3(1,1,-5)).is_equal_approx(before),"steering reads the same places")
	it.fit()
