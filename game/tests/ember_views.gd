# 0.62: renders of the lighting in the lighthouse and of the ember in the hand.
# SPOILERS. Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/ember_views.gd -- out=/tmp/ember size=960x640 hall:.5 ring:.5 healer:noon
# dark:hour (a Healer whose ember is out, on the pale round), hall:heat[:along], done (just lit), ring:heat, bay:hour (seen from the pier as one is lit),
# healer:hour[:body[:zoom[:torch]]] by the font, mend:hour[:zoom] on the grass.
extends SceneTree

const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const Sunglass = preload("res://sunglass.gd")

func company(scene,at: Vector2):
	var state := preload("res://player.gd").new()
	for one in [["human_f",Vector2(-1.1,.5),true,false,false],["dwarf_m",Vector2(-2.6,-.6),true,false,false],["halfling_f",Vector2(-2.0,1.7),true,false,false],
			["human_m",Vector2(3.0,-.4),false,true,false],["human_f",Vector2(5.2,4.6),true,false,true]]:
		var who = preload("res://traveler.gd").new()
		scene.add_child(who)
		who.set_body(one[0])
		var p: Vector2 = at+one[1]
		who.position = scene.land.at(p.x,p.y)
		if one[3]:
			who.show_torch("Right")
		if one[4] and "from_water" in who:
			who.from_water = true
		state.mending = .24 if one[2] else 0.0
		state.facing = Vector2(.6,-1)
		for i in 20:
			who.pose(Vector2.ZERO,.05,state,true)
		who.reset_physics_interpolation()

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(960,640)
	var out := "user://"
	var shots := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		else:
			shots.append(arg)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	RenderingServer.render_loop_enabled = false
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.survey(true)
	scene.hint.modulate.a = 0.0
	var clock = scene.clock
	clock.running = false
	var centre: Vector2 = scene.glass.centre
	var view = scene.lighthouse_view
	for shot in shots:
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var ask := func(i: int,usual: String) -> String: return part[i] if part.size()>i and part[i] else usual
		var hour := 11.0
		var heat := 0.0
		var along := float(ask.call(2,".12"))
		var at := Vector2(1444.5,3932.5)
		var level := 0
		var zoom := 18.0
		view.glass_state = []
		scene.book.profession = "Traveller"
		scene.book.stone = false
		scene.book.dark = false
		scene.book.worn.Left = ""
		scene.book.coal = scene.Coal.enough()
		match part[0]:
			"hall","done":
				heat = float(ask.call(1,"0")) if part[0]=="hall" else 0.0
				view.glass_state = [1.0,150.0,150.0,along,heat,1.0 if part[0]=="done" else 0.0]
				at = centre+Sunglass.spot_at(along)
				if part[0]=="done":
					scene.book.coal = -1
					scene.book.profession = "Healer"
					scene.book.stone = true
				zoom = 12.0
			"ring":
				heat = float(ask.call(1,"0"))
				view.glass_state = [1.0,150.0,158.0,along,heat,0.0]
				at = centre+Lighthouse.way(150,2.9)
				level = Lighthouse.GALLERY
				zoom = 14.0
			"dark":
				hour = float(ask.call(1,"1"))
				scene.book.profession = "Healer"
				scene.book.stone = true
				scene.book.dark = true
				at = centre+Vector2(.4,-.3)
				view.glass_state = [.9,180.0,-1.0,.30,0.0,0.0]
				zoom = 12.0
			"bay":
				hour = float(ask.call(1,"12"))
				view.glass_state = [1.0,180.0,180.0,along,0.0,1.0]
				at = Vector2(1289.5,3928)
			"mend":
				# A Healer and whom they mend on the grass, two more mended with
				# them, somebody with a torch, and somebody resting at the font.
				hour = {"noon":12.0,"dusk":19.6,"night":0.0}.get(ask.call(1,"noon"),12.0)
				zoom = float(ask.call(2,"18"))
				at = Vector2(1433.5,3926.5)
				scene.book.profession = "Healer"
				scene.book.stone = true
				scene.fight.player.mending = .24
			"healer":
				hour = {"noon":12.0,"dusk":19.6,"night":0.0}.get(ask.call(1,"noon"),12.0)
				zoom = float(ask.call(3,"18"))
				scene.book.profession = "Healer"
				scene.book.stone = true
				scene.play_as(ask.call(2,"human_m"))
				scene.book.body = ask.call(2,"human_m")
				if part.size()>4:
					scene.book.stone = false
					scene.book.worn.Left = "torch"
		clock.hour = hour
		clock.moon = 14.0
		clock.day = floorf(clock.day)+hour/24.0
		scene.weather.held = "clear"
		if not scene.weather.running:
			scene.weather.start(clock,["weather=clear"])
		scene.weather.follow(clock)
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = level
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		scene.skies._begun = false
		scene.zoom = zoom
		scene.refresh()
		scene.sync_view()
		scene.skies.advance(1.0)
		scene.vista.lift = 0.0
		scene.vista.swung = 0.0
		for i in 120:
			scene.vista.update(at,.05)
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD+(stream.far if part[0] in ["bay"] else 0.0) and not scene.Ground.deep(key):
				var path: String = stream.Map.scene_path(key)
				stream.place(key,ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) else load(path))
		stream.coverage_changed.emit()
		scene.farland.advance(at,scene.vista.sees_far(at),.05)
		scene.farland.finish()
		scene.light.advance(hour,1.0)
		scene.lamps.advance(hour,scene.hero.position,3.0)
		for i in 40:
			view.advance(.1)
			if part[0] in ["done","bay"]:
				view.flash = .9
		view.advance(0.0)
		scene.hold_out(true)
		scene.hero.hold("Moonstone",scene.hero.stone_wanted,true)
		scene.fight.player.facing = Vector2(-.75,-.66) if part[0] in ["healer","mend","hall","done"] else Vector2(0,1)
		for i in 30:
			scene.hero.pose(Vector2.ZERO,.05,scene.fight.player)
		scene.neighbors.everybody(at)
		scene.neighbors.animate(at,.1)
		if part[0]=="mend":
			company(scene,at)
		scene.hero.reset_physics_interpolation()
		await create_timer(.5).timeout
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot.replace(":","_").replace(".","")+".png"))
		print("Rendered ",shot)
	quit(0)
