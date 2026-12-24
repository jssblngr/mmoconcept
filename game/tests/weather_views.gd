# 0.59: renders for review, one place under any month and weather.
# Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 -s tests/weather_views.gd -- out=/tmp/weather size=1280x720 \
#   snow:3860,6712:11:14:winter:clear:30 stars:2126,6798:0:0:9:clear:20:0:26:none:14
# Each shot is name:east,north:hour:moon:month:sky[:snow[:cold[:zoom[:torch[:wait]]]]].
# view=0, 1 or 2 turns the camera and panel opens the solo weather panel over it.
# The sky is one of weather.gd SKIES or - for as it comes, snow in centimetres,
# cold in degrees (which freezes the lakes as weeks of it would), and wait the
# seconds stood there before the picture is taken. trail=N has somebody walk
# past there N times first, and date=N is the day of the month (or else the
# moon's age tells it). wet=.6 makes the ground that wet, and flash=.8 is that
# much of a flash of lightning. new=N puts out that many new stars (new_stars.gd).
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var out := "user://"
	var shots := []
	var view := -1
	var walks := 0
	var wet := -1.0
	var flash := 0.0
	var date := 0
	var fresh := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		elif arg.begins_with("view="):
			view = int(arg.trim_prefix("view="))
		elif arg.begins_with("wet="):
			wet = float(arg.trim_prefix("wet="))
		elif arg.begins_with("flash="):
			flash = float(arg.trim_prefix("flash="))
		elif arg.begins_with("trail="):
			walks = int(arg.trim_prefix("trail="))
		elif arg.begins_with("date="):
			date = int(arg.trim_prefix("date="))
		elif arg.begins_with("new="):
			fresh = int(arg.trim_prefix("new="))
		elif ":" in arg:
			shots.append(arg.split(":"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	if "panel" in OS.get_cmdline_user_args():
		scene.weather.start(scene.clock,[])
		scene.open_forecast()
	if view>=0:
		scene.set_view(view)
	for shot in shots:
		var place: PackedStringArray = shot[1].split(",")
		var at := Vector2(float(place[0]),float(place[1]))
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		var clock = scene.clock
		clock.running = false
		clock.hour = float(shot[2])
		clock.moon = float(shot[3])
		clock.go_to(clock.month_named(shot[4]))
		clock.day = floorf(clock.day/clock.MONTH)*clock.MONTH+(date-1 if date else floorf(clock.moon))+clock.hour/24.0
		var weather = scene.weather
		if not weather.running:
			weather.start(clock,[])
		weather.held = shot[5] if weather.SKIES.has(shot[5]) else ""
		weather.shift = -float(shot[7]) if shot.size()>7 and shot[7] else 0.0
		weather.follow(clock)
		if weather.shift!=0:
			weather.still_waters()
		if shot.size()>6 and shot[6]:
			weather.lay(0)
			weather.lay(float(shot[6]))
		weather.tell(clock.day)
		weather.soak()
		if wet>=0:
			weather.wet = wet
			weather.told += 1
		weather.new_stars.lit = []
		weather.new_stars.chance.seed = 7
		for n in fresh:
			weather.new_stars.light(weather.day-.02)
		scene.skies._begun = false
		scene.zoom = float(shot[8]) if shot.size()>8 and shot[8] else 18.0
		scene.book.worn.Left = "torch" if shot.size()>9 and shot[9]=="left" else ""
		scene.book.worn.Right = "torch" if shot.size()>9 and shot[9]=="right" else ""
		scene.refresh()
		scene.sync_view()
		scene.skies.advance(1.0)
		for n in walks:
			for k in range(-160,1):
				var on: float = k*.1 if n<walks-1 or walks<2 else -.1*k
				scene.motion.point = at+Vector2(on,sin(on*.35)*1.2+(n%3-1)*.12)
				weather.trails.walk("",scene.motion.point,scene.motion)
				scene.skies.leave_steps(.03)
			weather.trails.forget("")
		scene.motion.point = at
		for n in 20 if walks else 0:
			scene.skies.draw_paths()
		# As if the traveller had stood there a while.
		scene.vista.lift = 0.0
		scene.vista.starward = 0.0
		var stay := float(shot[10]) if shot.size()>10 else 1.0
		for i in int(stay*4.0)+8:
			scene.vista.update(at,.25)
			scene.skies.signs.advance(clock.hour,clock.moon,scene.skies.cloud,scene.skies.fall,scene.vista.lift,.25)
		scene.stream.update(at,false)
		for i in 5:
			await RenderingServer.frame_post_draw
		if flash>0:
			# Held at its height: a slow renderer would miss it.
			scene.set_process(false)
			scene.skies._bolt = {"age":preload("res://thunder.gd").SWELLS,"far":lerpf(2000.0,200.0,flash)}
			scene.skies.lightning(0.0,at)
			scene.light.show_hour(clock.hour)
			for i in 2:
				await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("Rendered %s: %s · lies %.1f here, shade %.2f, lift %.2f, stars %.2f, starward %.2f" % [shot[0],weather.describe(),scene.skies.lying,scene.skies.shade,scene.vista.lift,scene.skies.signs.shown,scene.vista.starward])
	quit(0)
