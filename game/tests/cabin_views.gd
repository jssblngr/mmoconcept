# SPOILERS. Renders of Pip's house for review. Needs a display (Xvfb works). Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/cabin_views.gd -- out=/tmp/cabin size=1280x720 pool:11:14:18
# Each shot is where:hour:moon[:zoom[:view[:turn:tilt:back]]]
#   where    pool   a traveller beside the pool     east,north   a traveller there     glow   one in the pool, near the end of it
#   view     the play camera's own turn (0, 30 or 45)
#   turn...  a camera nobody has in play, looking at the house: degrees round it, down, and metres off
# sketch=1437.2,6130.6,0 stands a house there that isn't in the tile yet.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var out := "user://"
	var shots := []
	var at_: PackedFloat64Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		elif arg.begins_with("sketch="):
			at_ = arg.trim_prefix("sketch=").split_floats(",")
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
	var lens := Camera3D.new()
	lens.fov = 40.0
	scene.add_child(lens)
	var house: Node3D
	var boat: Node3D
	if at_:
		house = load("res://props/buildings/turf_house.tscn").instantiate()
		house.board_gone = true
		house.paddle = true
		scene.add_child(house)
		boat = load("res://props/coastal/canoe.tscn").instantiate()
		scene.add_child(boat)
		var ground: float = scene.motion.map.height(Vector2(at_[0],at_[1]))
		house.position = Vector3(at_[0],ground,-at_[1])
		house.rotation_degrees.y = at_[2]
		var lies := Transform3D(Basis(Vector3.BACK,PI),Vector3(house.half.x+.93,house.ARM+.05+.30+.02,.25))
		boat.transform = house.transform*lies
		for one in [house,boat]:
			one.reset_physics_interpolation()
	for shot in shots:
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var hour := float(part[1])
		var phase := float(part[2])
		var at := pool+Vector2(.4,-2.6)
		if "," in part[0]:
			var given := part[0].split_floats(",")
			at = Vector2(given[0],given[1])
		var glow := part[0]=="glow"
		scene.pool.bathing = {"you":[36.0,pool,9.0]} if glow else {}
		if glow:
			at = pool
		if part.size()>4 and part[4]:
			scene.set_view(scene.VIEWS.find(int(part[4])))
		scene.zoom = float(part[3]) if part.size()>3 and part[3] else 18.0
		settle(scene,at,hour,phase)
		scene.fight.player.facing = Vector2(-.45,-.9)
		if house:
			house.get_node("_Smoke").burn(smoothstep(1.6,.6,absf(hour-12.0)))
		for i in 180:
			scene.set_moonlight(scene.Moonlight.shown(scene.book,scene.pool.climbed("you")),scene.pool.woken(36.0) if glow else 0.0)
			scene.sync_view()
			scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
			scene.pool_view.advance(scene.motion.point,1.0/60)
		for i in 3:
			scene.lamps.advance(hour,scene.hero.position,3.0)
			scene.lagoon_view.advance(at,scene.lagoon.open,scene.Lagoon.shine(hour,phase),scene.skies.cloud,.01,scene.lights_of_their_own)
		if part.size()>7:
			var turn := Basis(Vector3.UP,deg_to_rad(float(part[5])))*Basis(Vector3.RIGHT,-deg_to_rad(float(part[6])))
			var mid: Vector3 = (house.position if house else scene.land.at(pool.x,pool.y))+Vector3(0,.9,0)
			lens.global_transform = Transform3D(turn,mid+turn*Vector3(0,0,float(part[7])))
			lens.reset_physics_interpolation()
			lens.make_current()
		else:
			scene.camera.make_current()
		scene.hero.reset_physics_interpolation()
		await create_timer(.4).timeout
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot.replace(":","_").replace(".","").replace(",","-")+".png"))
		print("Rendered ",shot)
	if house:
		for one in [house.get_node("Logs"),boat.get_node("Bark")]:
			var n := 0
			for k in one.mesh.get_surface_count():
				n += one.mesh.surface_get_array_len(k)/3
			print(one.name," ",n," triangles, ",one.mesh.get_aabb())
		print("grass ",house.get_node("_Grass").multimesh.instance_count)
	quit(0)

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
