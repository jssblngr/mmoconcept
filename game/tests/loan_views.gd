# SPOILERS. What borrowing looks like, for review. Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/loan_views.gd -- out=/tmp/loan [size=2560x1440] kindle:13:14 kindle:0:0
# Each shot is what:hour:moon[:zoom[:seconds since it began[:body]]]
#   plain   nothing, to compare     kindle  a Fighter who has it     owes  and once it is over
#   touch   a healer mending a friend by hand who will go on     row   all three go on, with nobody's hand on them     cold  and once it is over
extends SceneTree

const Places = preload("res://tests/places.gd")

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
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.clock.running = false
	scene.hint.modulate.a = 0.0
	for shot in shots:
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var hour := float(part[1])
		var since := float(part[4]) if part.size()>4 and part[4] else 2.0
		scene.zoom = float(part[3]) if part.size()>3 and part[3] else 14.0
		if part.size()>5:
			scene.play_as(part[5])
		settle(scene,Places.OPEN,hour,float(part[2]))
		var moon: bool = part[0] in ["touch","row","cold"]
		if scene.hurt_friends:
			scene.hurt_friends.free()
			scene.hurt_friends = null
		scene.Loan.try_on(scene.book,"flourish" if moon else "kindle")
		scene.refresh()
		scene.fight.player.facing = Vector2(-.55,-.85).normalized()
		if moon:
			scene.hurt_friends = load("res://hurt_friends.gd").new()
			scene.hurt_friends.coast = scene
			scene.add_child(scene.hurt_friends)
			scene.hurt_friends.gather()
		scene.fight.events.clear()
		if part[0]!="plain":
			scene.fight.log_event(scene.Loan.begin(scene.book,"flourish" if moon else "kindle"))
		if moon:
			var friends: Array = scene.hurt_friends.fights()
			for one in friends.slice(1,2) if part[0]=="touch" else friends:
				scene.Loan.plant(scene.fight,one)
				one.player.health = 60.0
		scene.fight.player.mending = 0.0
		if part[0]=="touch":
			scene.fight.player.glow()
			scene.hurt_friends.fights()[1].player.glow()
		if part[0]=="cold":
			scene.fight.log_event(scene.Loan.end(scene.book))
			scene.fight.player.spirit = 40.0
		if part[0]=="owes":
			scene.fight.log_event(scene.Loan.end(scene.book))
			scene.fight.player.balance = 55.0
		scene.sync_view()
		for i in int(since*60):
			scene.present(Vector2.ZERO,1.0/60)
		scene.sync_view()
		for i in 3:
			scene.lamps.advance(hour,scene.hero.position,3.0)
		scene.lamps.eye.light_energy = 0.0
		scene.lamps.advance(hour,scene.hero.position,9.0)
		scene.update_actions(.01)
		scene.hud.queue_redraw()
		scene.hero.reset_physics_interpolation()
		await create_timer(.3).timeout
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot.replace(":","_").replace(".","")+".png"))
		print("Rendered ",shot)
	quit(0)

# As in moonlight_views.gd.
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
			stream.place(key,preload("res://reading.gd").take(path) if stream.asked.erase(key) else load(path))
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
