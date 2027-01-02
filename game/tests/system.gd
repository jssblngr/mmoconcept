# The System window (system.gd): Esc and the cog, the settings and how they are
# kept, a list of keys that is complete, 5 on the bar to mend and M for the map.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/system.gd
extends SceneTree

const System = preload("res://system.gd")
const Profile = preload("res://client/profile.gd")
const Soundscape = preload("res://audio/soundscape.gd")
var failures := 0
var scene
var system

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(code: int,command:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	if OS.get_name()=="macOS":
		event.meta_pressed = command
	else:
		event.ctrl_pressed = command
	scene._unhandled_input(event)

func click(at: Vector2,pressed:=true):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	system._gui_input(event)

# Presses what is drawn for this, a frame later.
func choose(verb: String,value=null):
	await process_frame
	await process_frame
	var rect = system.controls.find_key([verb,value])
	check(rect!=null,"%s %s can be pressed" % [verb,value])
	if rect!=null:
		click(rect.get_center())
		click(rect.get_center(),false)

func run():
	listed()
	kept()
	first_server()
	two_windows()
	Soundscape.force = true
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	system = scene.system
	await process_frame
	await escape()
	await numbers()
	await settings()
	await fits()
	scene.queue_free()
	# Sounds still playing are let go of a moment later.
	await create_timer(.5).timeout
	print("System failures ",failures)
	quit(1 if failures else 0)

# Every key the game listens for is on the Keys page.
func listed():
	var shown := []
	for column in System.COLUMNS:
		for group in column:
			for entry in group[1]:
				check(entry.size()<3 or entry[2] in ["online","dev"],"%s says where it works" % entry[0])
				for part in entry[0].replace(" + "," ").replace(" / "," ").replace(","," ").split(" ",false):
					shown.append(part)
	var spelled := {"ESCAPE":"Esc","ENTER":"Enter","KP_ENTER":"Enter","SPACE":"Space","EQUAL":"+","PLUS":"+","MINUS":"−"}
	var pattern := RegEx.create_from_string("KEY_([A-Z0-9_]+)")
	var found := 0
	for path in ["res://coast.gd","res://audio/soundscape.gd","res://hearth.gd"]:
		for hit in pattern.search_all(FileAccess.get_file_as_string(path)):
			var name_: String = hit.get_string(1)
			if name_ in ["0","2","3","4","5","7","8"]:
				continue          # 1 – 6, 1 – 9 and 7 – 0
			found += 1
			check(spelled.get(name_,name_) in shown,"%s in %s is on the Keys page" % [name_,path])
	check(found>30,"the keys were found (%d)" % found)
	# And the other way round: no key is told of that nothing listens for (0.103).
	var heard := ""
	for path in ["res://coast.gd","res://audio/soundscape.gd"]:
		heard += FileAccess.get_file_as_string(path)
	for part in shown:
		if part.length()<=3 and part.unicode_at(0)<128 and not part in ["Cmd","Esc","+","or"]:
			check(("KEY_"+part) in heard,"%s on the Keys page does something" % part)
	var last: Array = System.COLUMNS[1][-1]
	check(last[0]=="Development" and last[1].size()==1,"development has one key")

# What one part of the game keeps, another does not lose.
func kept():
	var profile := Profile.new()
	profile.remember("mara",true)
	var net := {"profile":profile}
	Profile.keep(net,"picture",{"view":45})
	Profile.keep(net,"sound",{"muted":true})
	profile.save()
	var file := ConfigFile.new()
	file.load(Profile.FILE)
	check(file.get_value("picture","view",0)==45 and file.get_value("sound","muted",false) and file.get_value("account","name","")=="mara","settings outlast the profile's own save")
	DirAccess.remove_absolute(Profile.FILE)

# Where the game goes before anybody has typed an address, and that what they typed comes first.
func first_server():
	var home: Dictionary = Profile.usual(true)
	check(home.address.is_valid_ip_address() and home.port==Profile.Protocol.DEFAULT_PORT and not home.has("certificate"),"a download knows the friends' world")
	check(Profile.usual(false).address=="127.0.0.1","the editor stays on this computer")
	var profile := Profile.new()
	check(profile.server()==Profile.usual(false),"and nobody has said otherwise")
	profile.set_server("play.example.org",32800)
	check(profile.server().address=="play.example.org" and profile.server().port==32800,"what was typed comes first")
	profile.use_bundled()
	check(profile.server()==Profile.usual(false),"and can be taken back")
	DirAccess.remove_absolute(Profile.FILE)

# Another window of the game reads the file whenever it likes, also while this one is
# writing it. It never finds half of it, or none.
func two_windows():
	var file := ConfigFile.new()
	for i in 300:
		file.set_value("bar","traveller %d" % i,"a row of keys as long as they come ".repeat(3))
	file.set_value("last","one","whole")
	Profile.put_down(file)
	var over := [false]
	var reader := Thread.new()
	reader.start(func():
		var seen := [0,0]
		while not over[0]:
			var text := FileAccess.get_file_as_string(Profile.FILE)
			seen[0] += 1
			if not text.contains('one="whole"'):
				seen[1] += 1
		return seen)
	for i in 400:
		Profile.put_down(file)
	over[0] = true
	var seen: Array = reader.wait_to_finish()
	check(seen[0]>50 and seen[1]==0,"%d of %d looks at the settings found only part of them" % [seen[1],seen[0]])
	check(not Array(DirAccess.get_files_at("user://")).any(func(f): return f.ends_with(".new")),"and nothing is left lying about")
	DirAccess.remove_absolute(Profile.FILE)

func escape():
	scene.following = true
	key(KEY_ESCAPE)
	check(not scene.following and not system.visible,"Esc first stops you")
	scene.motion.velocity = Vector2(2,0)
	key(KEY_ESCAPE)
	check(scene.motion.velocity==Vector2.ZERO and not system.visible,"or brakes, when you coast")
	key(KEY_ESCAPE)
	check(system.visible and system.page=="settings","then opens the System window")
	key(KEY_ESCAPE)
	check(not system.visible,"and closes it")
	key(KEY_I)
	key(KEY_ESCAPE)
	check(not scene.panel.visible and not system.visible,"Esc closes a page and no more")
	scene.dock.open.emit("system")
	check(system.visible and scene.dock.showing("system"),"the cog opens it")
	key(KEY_O)
	check(system.visible,"O does nothing alone")
	key(KEY_C)
	check(scene.panel.visible and not system.visible,"a page takes its place")
	scene.dock.open.emit("system")
	check(system.visible and not scene.panel.visible,"and gives it back")
	scene.dock.open.emit("system")
	check(not system.visible,"the cog closes it")
	# The solo list of places (landmarks.gd) stands alone as well.
	system.open()
	scene.dev.use("places")
	check(scene.landmarks.visible and not system.visible,"the list of places takes its place")
	key(KEY_ESCAPE)
	check(not scene.landmarks.visible and not system.visible,"Esc closes that and no more")
	scene.dev.use("places")
	scene.dock.open.emit("system")
	check(system.visible and not scene.landmarks.visible,"and System takes it back")
	key(KEY_ESCAPE)
	aboard()
	key(KEY_M,true)
	check(not scene.windows.any(),"Command-M is not the map")
	key(KEY_M)
	check(scene.windows.showing("map"),"M is")
	key(KEY_M)
	scene.system.open()
	scene.survey(true)
	check(not system.visible,"nothing is left over a picture")
	scene.survey(false)

# Sailing in again (0.58), and System is the one window there is aboard.
func aboard():
	scene.dev.use("sail")
	check(scene.voyage!=null and not scene.windows.any(),"it sails")
	check(scene.dock.visible and scene.dock.pages()==["system"],"with only the cog to press")
	key(KEY_M)
	key(KEY_I)
	check(not scene.windows.any(),"no map or satchel at sea")
	scene.following = true
	key(KEY_ESCAPE)
	check(not scene.following and not system.visible,"Esc first stops you aboard")
	scene.voyage.talk("closet")
	key(KEY_ESCAPE)
	check(not scene.voyage.parley.visible and not system.visible,"then ends a conversation")
	key(KEY_ESCAPE)
	check(system.visible and not scene.hud.visible,"then opens the System window")
	scene.voyage.talk("closet")
	check(not system.visible and scene.voyage.parley.visible,"which makes way for whoever is spoken to")
	key(KEY_ESCAPE)
	scene.dock.open.emit("system")
	check(system.visible,"the cog opens it aboard")
	scene.disembark()
	scene.book.voyage = {}
	check(scene.dock.pages().size()>3 and not system.visible,"and ashore the rest are back")

func numbers():
	var player = scene.fight.player
	player.health = 40
	key(KEY_5)
	check(not scene.fight.care.self_active,"5 is nothing to a Traveller")
	scene.book.profession = "Healer"
	scene.book.stone = true
	key(KEY_M)
	key(KEY_M)
	check(not scene.fight.care.self_active,"M no longer mends")
	key(KEY_4)
	check(not scene.fight.care.self_active,"nor 4")
	key(KEY_5)
	check(scene.fight.care.self_active,"5 mends a Healer")
	check(scene.Bar.Deeds.lit(scene,"mend"),"and the bar shows it")
	key(KEY_5)
	check(not scene.fight.care.self_active,"5 again stops")
	key(KEY_5)
	key(KEY_ESCAPE)
	check(not scene.fight.care.self_active and not system.visible,"so does Esc, first")
	# In a conversation 5 is the fifth choice.
	scene.book.bag = {"grain":3,"silk":3,"quill":3,"shell":3,"scute":3}
	scene.talk.begin("factor",scene.book)
	await process_frame
	await process_frame
	var chosen := []
	var listen := func(what): chosen.append(what)
	scene.talk.choose.disconnect(scene.respond)
	scene.talk.choose.connect(listen)
	check(scene.talk.picks.size()>=5,"five things to choose")
	key(KEY_5)
	check(chosen.size()==1 and scene.talk.visible and not scene.fight.care.self_active,"5 answers, and does not mend (%s)" % [chosen])
	scene.talk.choose.disconnect(listen)
	scene.talk.choose.connect(scene.respond)
	scene.talk.hide()
	scene.book.profession = "Traveller"
	scene.book.stone = false

func settings():
	system.open("settings")
	await choose("view",2)
	check(scene.view_index==2,"camera angle")
	await choose("readout",true)
	check(scene.debug,"frame rate and position")
	await choose("lightning",false)
	check(not scene.skies.flashes,"no flashes of lightning")
	key(KEY_V)
	key(KEY_F3)
	check(scene.view_index==0 and not scene.debug,"and their keys")
	await process_frame
	await process_frame
	check(system.controls.find_key(["view",0])==null and system.controls.find_key(["view",2])!=null,"the window follows the keys")
	check(not FileAccess.file_exists(Profile.FILE),"a test's scene keeps nothing")
	# The scene the game itself runs does.
	current_scene = scene
	scene.set_view(2)
	scene.set_readout(true)
	scene.set_lightning(false)
	scene.set_view(0)
	scene.view_index = 1
	scene.debug = false
	scene.skies.flashes = true
	scene.recall_settings()
	check(scene.view_index==0 and scene.debug and not scene.skies.flashes,"remembered next time")
	Profile.keep(null,"picture",{"view":77,"readout":"yes"})
	scene.recall_settings()
	check(scene.view_index==0 and not scene.debug,"nonsense in the file is ignored")
	current_scene = null
	scene.set_readout(false)
	scene.set_lightning(true)
	scene.set_view(1)
	# Sound.
	var heard = system.sound()
	check(heard!=null,"something to hear")
	await choose("sound",false)
	check(heard.muted and AudioServer.is_bus_mute(0),"sound off")
	await process_frame
	var bar: Rect2 = system.bar()
	click(bar.position+Vector2(bar.size.x*.5,8))
	check(not heard.muted and is_equal_approx(heard.volume_db,-12) and is_equal_approx(AudioServer.get_bus_volume_db(0),-12),"halfway, and heard again (%s)" % heard.volume_db)
	var move := InputEventMouseMotion.new()
	move.position = bar.position+Vector2(-80,8)
	system._gui_input(move)
	check(is_equal_approx(heard.volume_db,-30),"drag it down")
	move.position = bar.end+Vector2(80,0)
	system._gui_input(move)
	check(is_equal_approx(heard.volume_db,6),"and up")
	click(bar.end,false)
	move.position = bar.position
	system._gui_input(move)
	check(is_equal_approx(heard.volume_db,6),"until you let go")
	var again = Soundscape.new()
	again.load_prefs()
	check(is_equal_approx(again.volume_db,6) and not again.muted,"kept")
	again.free()
	# Quitting asks first.
	await choose("quit")
	check(system.asked,"are you sure")
	await choose("stay")
	check(not system.asked,"stay")
	await process_frame
	await process_frame
	check(system.controls.find_key(["travelers",null])==null,"no other travelers alone")
	click(system.tab(2).get_center())
	check(system.page=="keys","the other tab")
	await graphics()
	click(system.CLOSE.get_center())
	check(not system.visible,"the cross closes it")

# What the Graphics page asks of display.gd (tests/display.gd has the rest).
func graphics():
	click(system.tab(1).get_center())
	check(system.page=="graphics","and the one between")
	var it = scene.display
	await choose("level","low")
	check(it.level=="low" and is_equal_approx(scene.meadow.share,.35) and not scene.lamps.casts,"a level of detail")
	await choose("level","max")
	check(it.level=="max" and scene.meadow.share==1.0 and scene.lamps.casts,"and all of it back")
	await choose("rate",60)
	check(it.rate==60 and Engine.max_fps==it.limit(60,it.beat()),"no more than sixty frames")
	await choose("rate",it.OWN)
	check(Engine.max_fps==0,"as many as the display shows")
	await choose("eases",false)
	check(not it.eases,"full speed in the background")
	await choose("eases",true)
	check(it.eases,"or slower, as at first")
	await choose("list")
	check(system.listing,"the resolutions open")
	await process_frame
	await process_frame
	check(system.controls.find_key(["level","low"])==null,"over what lies behind them")
	click(Vector2(30,300))
	check(not system.listing and it.level=="max","and close if you click elsewhere")
	await choose("list")
	it.pixels = Vector2i(1280,720)
	await choose("pixels",it.NATIVE)
	check(it.pixels==it.NATIVE and not system.listing,"or when one is chosen")
	it.window = "window"
	scene.following = true
	await choose("window","borderless")
	check(it.window=="borderless" and not scene.following,"a borderless window, standing still")
	key(KEY_F11)
	check(it.window=="full","F11 is full screen")
	key(KEY_F11)
	check(it.window=="borderless","and back to what it was")
	it.set_window("window")
	system.open("keys")

# Every line fits its column at a size that can be read.
func fits():
	system.open("keys")
	await process_frame
	var wide: float = (system.ACROSS-24)*.5
	for column in System.COLUMNS:
		var y := 72.0
		for group in column:
			y += 26+system.LINE*group[1].size()
			for entry in group[1]:
				check(system.measure(System.spelled(entry[0]),12)+12<=system.CAPS,"room for the key %s" % entry[0])
				check(system.measure(entry[1],12)<=wide-system.CAPS-6,"room for “%s”" % entry[1])
		check(y-21<=system.HIGH-28,"a column ends above the last line (%d)" % (y-21))
	# And every note beside a choice.
	var it = scene.display
	for kind in ["window","borderless"]:
		it.window = kind
		for size in [it.NATIVE,Vector2i(1920,1080)]:
			it.pixels = size
			check(system.measure(system.size_note(it),11)<=system.ACROSS-system.PICK-10,"room for “%s”" % system.size_note(it))
			check(system.measure(it.name_of(size),14)<=system.PICK-50,"room for %s" % it.name_of(size))
	for times in it.RATES:
		it.rate = times
		check(system.measure(system.rate_note(it),11)<=system.ACROSS-system.PICK-10,"room for “%s”" % system.rate_note(it))
	for level in it.LEVELS.values():
		var font: Font = ThemeDB.fallback_font
		check(font.get_multiline_string_size(level.about,HORIZONTAL_ALIGNMENT_LEFT,system.ACROSS,13).y<45,"two lines at most for %s" % level.name)
	for slow in [false,true]:
		it.eases = slow
		check(system.measure(system.ease_note(it),11)<=system.ACROSS-system.PICK-10,"room for “%s”" % system.ease_note(it))
	it.window = "window"
	it.pixels = it.NATIVE
	it.rate = it.OWN
	for size in [Vector2(1280,720),Vector2(1280,800),Vector2(1720,720)]:
		scene.get_window().size = size
		await process_frame
		var view: Vector2 = scene.get_viewport().get_visible_rect().size
		var window := Rect2(system.position,system.size)
		check(Rect2(Vector2.ZERO,view).encloses(window) and not window.intersects(Rect2(scene.dock.position,scene.dock.size)),"inside the screen, clear of the dock, at %s" % size)
	system.hide()
