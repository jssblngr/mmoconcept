# SPOILERS. Renders for review. Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/moonlight_views.gd -- out=/tmp/moon size=1280x720 pool:23:14
# Each shot is what:hour:moon[:zoom[:seconds[:body]]]
#   beside   by the pool        pool   standing in it for so many seconds
#   try      in it with a torch in hand, while the eggs would like to and daren’t; seconds is how long
#   play     all of it as it is played, one picture every five seconds; seconds is how many pictures
#   given    still in it, with the light on them and the eggs going out
#   hill     walking down towards the lagoon with the light on them, so many seconds of it left
#   friend   the same, with somebody beside them who carries a torch
#   torch    the same place with a torch and none of it, to compare
#   own      on the hill in a light of their own, with the interface; seconds is the Spirit they have left
#   town     the same on the lane in town    out   the same place just after it went out
#   led      half way across the lagoon in a light of their own, with a friend close by (moon 0: a night without)
#   shore    on the south shore of the lagoon    over   half way across it
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var out := "user://"
	var shots := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		elif ":" in arg:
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
	scene.clock.running = false
	var pool: Vector2 = scene.pool.centre
	for shot in shots:
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var hour := float(part[1])
		var seconds := float(part[4]) if part.size()>4 and part[4] else 0.0
		var going := Vector2.ZERO
		var at := pool
		scene.book.worn.Left = ""
		scene.book.moon.left = 0.0
		scene.pool.bathing = {}
		var theirs: bool = part[0] in ["own","town","out","led"]
		var led: bool = part[0]=="led"
		scene.survey(not theirs or led)
		if theirs:
			learn(scene.book)
			scene.fight.player.spirit = seconds
			scene.book.moon.on = part[0]!="out"
			scene.book.moon.cold = 600.0
			scene.fight.player.cold = true
			scene.fight.events.clear()
			scene.fight.log_event(scene.Moonlight.COLD.feels)
		match part[0]:
			"own","out":
				at = pool+Vector2(-3.2,-20)
				going = Vector2(-.12,-1).normalized()*1.6
			"town":
				at = Vector2(scene.Residents.PEOPLE.guard.home)+Vector2(2.2,1.2)
				going = Vector2(-1,.35).normalized()*1.6
			"beside": at = pool+Vector2(.4,-2.6)
			"pool": scene.pool.bathing = {"you":[seconds,pool,9.0]}
			"given": scene.book.moon.left = 200.0
			"try": scene.book.worn.Left = "torch"
			"shore": at = Vector2(1440.5,6001.5)
			"led":
				at = Vector2(1440.4,6019)
				going = Vector2(.05,1).normalized()*1.6
			"over":
				at = Vector2(1440.4,6019)
				going = Vector2(.05,1).normalized()*1.6
				scene.book.moon.left = seconds
			"hill","friend","torch":
				at = pool+Vector2(-3.2,-20)
				going = Vector2(-.12,-1).normalized()*1.6
				if part[0]=="torch":
					scene.book.worn.Left = "torch"
				else:
					scene.book.moon.left = seconds
		scene.zoom = float(part[3]) if part.size()>3 and part[3] else 18.0
		if part.size()>5:
			scene.play_as(part[5])
		if part[0]=="play":
			await played(scene,pool,hour,float(part[2]),int(seconds),out)
			continue
		scene.lagoon.look(scene.motion.map,hour,float(part[2]))
		settle(scene,at,hour,float(part[2]))
		scene.lagoon_view.there = float(scene.lagoon.open)
		for thing in extras:
			thing.queue_free()
		extras.clear()
		if part[0]=="friend":
			with_torch(scene,at+Vector2(1.7,.35),going)
		if led:
			with_torch(scene,at+Vector2(-.5,-2.2),going,false)
		var eggs: float = scene.pool.woken(seconds) if part[0]=="pool" else .45 if part[0]=="given" else scene.pool.dare(seconds) if part[0]=="try" else 0.0
		scene.fight.player.facing = going.normalized() if going else Vector2(-.55,-.85)
		for i in 180:
			if i==150:
				scene.motion.point = at
			elif going:
				scene.motion.point = at+going*(i-179)/60.0
			scene.set_moonlight(scene.Moonlight.shown(scene.book,scene.pool.climbed("you")),eggs)
			if going:
				scene.motion.point = at+going*(i-179)/60.0
			scene.sync_view()
			scene.hero.pose(going/60.0,1.0/60,scene.fight.player)
			scene.pool_view.advance(scene.motion.point,1.0/60)
		scene.sync_view()
		for i in 3:
			scene.lamps.advance(hour,scene.hero.position,3.0)
		scene.lamps.eye.light_energy = 0.0
		scene.lamps.advance(hour,scene.hero.position,9.0)
		for i in 3:
			scene.lagoon_view.advance(at,scene.lagoon.open,scene.Lagoon.shine(hour,float(part[2])),scene.skies.cloud,.01,scene.lights_of_their_own)
		if theirs:
			scene.update_actions(.01)
			scene.hud.queue_redraw()
		scene.hero.reset_physics_interpolation()
		await create_timer(.4).timeout
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot.replace(":","_").replace(".","")+".png"))
		if "say" in OS.get_cmdline_user_args():
			print(scene.hero.position," water ",scene.pool_view.level," rings ",scene.hero.moon.rings if scene.hero.moon else [])
			for child in scene.hero.skeleton.get_children():
				print("  ",child.name," ",child.get_class()," ",child.visible," ",child.position)
		print("Rendered ",shot," lamps ",scene.lamps.slots.filter(func(s): return s.lamp.visible).size())
	quit(0)

# Ten lessons, whatever they knew before.
func learn(book):
	var Training = preload("res://training.gd")
	book.profession = "Fighter"
	book.lessons["Moonlight"] = Training.threshold(10)
	book.materials["Moonlight"] = 10
	book.starts["Moonlight"] = 6
	book.apply_training()

# With the scene's own steps, on the hill as anybody would see it.
func played(scene,pool: Vector2,hour: float,moon: float,pictures: int,out: String):
	settle(scene,pool,hour,moon)
	scene.set_moonlight([],0.0)
	scene.fight.player.facing = Vector2(-.55,-.85)
	var seen := 0
	for i in pictures:
		var after := i*5.0
		if after>40.0:
			after = 40.0+(after-40.0)*.16
		while seen<int(after*60):
			seen += 1
			scene._physics_process(1.0/60)
		scene.hero.reset_physics_interpolation()
		scene._process(.01)
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png(out.path_join("play_%04.1f.png" % after))
		print("Rendered ",after," s: eggs %.2f, on them %.2f, left %.0f" % [scene.pool.eggs,scene.hero.moon.level if scene.hero.moon else 0.0,scene.book.moon.left])

var extras := []
func with_torch(scene,at: Vector2,going: Vector2,torch:=true):
	var who = preload("res://traveler.gd").new()
	scene.add_child(who)
	who.set_body("dwarf_f")
	if torch:
		who.show_torch("Left")
	var state := preload("res://player.gd").new()
	state.facing = going.normalized()
	who.position = scene.land.at(at.x,at.y)
	if not torch:
		who.position.y = scene.land.at(at.x,at.y).y+scene.sea.footing(at,scene.motion.height_at(at))
	for i in 60:
		who.pose(going/60.0,1.0/60,state)
	who.reset_physics_interpolation()
	extras = [who]
	if not torch:
		return
	var lamp := OmniLight3D.new()
	scene.add_child(lamp)
	lamp.light_color = scene.lamps.HELD[1]
	lamp.light_energy = scene.lamps.HELD[2]
	lamp.omni_range = scene.lamps.HELD[3]
	lamp.position = who.torch.light_point()
	lamp.reset_physics_interpolation()
	extras = [who,lamp]

# Everything where it would be after standing here for a while.
func settle(scene,at: Vector2,hour: float,moon: float):
	var clock = scene.clock
	clock.hour = hour
	clock.moon = moon
	clock.day = floorf(clock.day)+hour/24.0
	scene.weather.held = "clear"
	if not scene.weather.running:
		scene.weather.start(clock,["weather=clear"])
	scene.weather.follow(clock)
	scene.motion.ensure_at(at)
	scene.motion.point = at
	scene.motion.storey = 0
	scene.motion.velocity = Vector2.ZERO
	scene.stream.update(at,false)
	scene.skies._begun = false
	scene.refresh()
	scene.sync_view()
	scene.skies.advance(1.0)
	scene.vista.lift = 0.0
	scene.vista.swung = 0.0
	for i in 120:
		scene.vista.update(at,.05)
	var stream = scene.stream
	for key in stream.map.tile_keys:
		if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD and not scene.Ground.deep(key):
			var path: String = stream.Map.scene_path(key)
			stream.place(key,ResourceLoader.load_threaded_get(path) if stream.asked.erase(key) else load(path))
	stream.coverage_changed.emit()
	scene.light.moon = moon
	scene.light.advance(hour,1.0)
	scene.lamps.gloom = scene.light.now.get("gloom",0.0)
	for i in 3:
		scene.lamps.advance(hour,scene.hero.position,3.0)
	for i in 30:
		scene.hero.pose(Vector2.ZERO,.05,scene.fight.player)
	scene.neighbors.everybody(at)
	scene.neighbors.animate(at,.1)
	scene.hero.reset_physics_interpolation()
