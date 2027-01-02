# 0.58: renders of walk-in houses from inside, for review. Not a pass/fail suite.
# xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 \
#   -s tests/indoors_views.gd -- out=/tmp/indoors noon:0:12:14 door:-4.5:12:14:0:1
# Each shot is name:metres:hour:moon[:zoom[:view[:aside[:floor]]]]. The metres are
# north from the middle of the room, less than nothing toward the south door.
# at=cedarhearth, at=rostock, at=gaol or at=mayor goes to another house; torch lights one.
# sky=winter,storm,30 is a month or season, a weather and centimetres of snow, and
# flash is the height of a flash of lightning.
extends SceneTree

const HOUSES := {"school":[Vector2(1363,3949.5),0.0],"bunkhouse":[Vector2(1377.5,3951),0.0],"mayor":[Vector2(1424,3982),0.0],"pebblewick":[Vector2(1474,3978),15.0],"cedarhearth":[Vector2(3847.5,6751),-6.0],"rostock":[Vector2(5498,4207),-8.0],"gaol":[Vector2(5489.8,4151.4),0.0]}

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	var out := "user://"
	var shots := []
	var size := Vector2i(1280,720)
	var bare := false
	var torch := false
	var flash := false
	var sky := PackedStringArray()
	var house_at: Array = HOUSES.pebblewick
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("wide="):
			size = Vector2i(int(arg.trim_prefix("wide=")),int(arg.trim_prefix("wide="))*9/16)
		elif arg.begins_with("at="):
			house_at = HOUSES[arg.trim_prefix("at=")]
		elif arg.begins_with("sky="):
			sky = arg.trim_prefix("sky=").split(",")
		elif arg=="bare":
			bare = true
		elif arg=="flash":
			flash = true
		elif arg=="torch":
			torch = true
		elif ":" in arg:
			shots.append(arg.split(":"))
	root.size = size
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	if bare:
		scene.hud.hide()
		scene.dock.hide()
		scene.age = 60      # past the first hints
	if torch:
		scene.book.worn.Left = "torch"
		scene.refresh()
	var north := Vector2(sin(deg_to_rad(house_at[1])),cos(deg_to_rad(house_at[1])))
	for shot in shots:
		var aside: float = float(shot[6]) if shot.size()>6 else 0.0
		var at: Vector2 = house_at[0]+north*float(shot[1])+Vector2(north.y,-north.x)*aside
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.storey = int(shot[7]) if shot.size()>7 else 0
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.clock.hour = float(shot[2])
		scene.clock.moon = float(shot[3])
		if sky:
			weather(scene,sky)
		scene.zoom = float(shot[4]) if shot.size()>4 and float(shot[4])>0 else 18.0
		scene.view_index = int(shot[5]) if shot.size()>5 else 1
		scene.sync_view()
		scene.vista.update(at,10.0)
		# Let the roof lift and the lamps come up without waiting for them.
		for i in 6:
			await process_frame
			for house in scene.find_children("*","Node3D",true,false).filter(func(n): return n.has_method("close_in")):
				house._process(1.0)
			for k in 8:
				scene.lamps.advance(scene.clock.hour,scene.hero.position,.25)
		if flash:
			# Held at its height: a slow renderer would miss it.
			scene.set_process(false)
			scene.skies._bolt = {"age":preload("res://thunder.gd").SWELLS,"far":100.0}
			scene.skies.lightning(0.0,at)
			scene.light.show_hour(scene.clock.hour)
			await process_frame
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		scene.set_process(true)
		print("Rendered %s, %.1f m, hidden %.2f" % [shot[0],float(shot[1]),scene.stream.housed()])
	quit(0)

func weather(scene: Node,sky: PackedStringArray):
	var clock = scene.clock
	clock.running = false
	clock.go_to(clock.month_named(sky[0]))
	clock.day = floorf(clock.day/clock.MONTH)*clock.MONTH+floorf(clock.moon)+clock.hour/24.0
	if not scene.weather.running:
		scene.weather.start(clock,[])
	scene.weather.held = sky[1]
	scene.weather.follow(clock)
	if sky.size()>2:
		scene.weather.lay(0)
		scene.weather.lay(float(sky[2]))
	scene.weather.tell(clock.day)
	scene.skies._begun = false
