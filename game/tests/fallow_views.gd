# 0.105: renders of the Fallow for review. Needs a display (Xvfb works). Not a pass/fail
# suite. XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1600x900x24" godot --path game \
#   --fixed-fps 60 --rendering-driver opengl3 --audio-driver Dummy -s tests/fallow_views.gd -- out=/tmp/fallow \
#   door:9,-21:14 hall:4,-5:14:18:6 beds:-9,-1:23:18:12
# Each shot is name:where:hour[:zoom[:asleep]]. Where is east,north from the middle of the
# hump. play adds the controls to the picture.
extends SceneTree

const Fallow = preload("res://fallow.gd")
const Cave = preload("res://world/pieces/cave.gd")

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1600,900)
	var out := "user://"
	var shots := []
	var play := "play" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif ":" in arg:
			shots.append(arg.split(":"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.survey(not play)
	scene.hint.modulate.a = 0.0
	for shot in shots:
		# Drawn only for the picture itself. The waits are counted in frames, so this needs
		# --fixed-fps 60, and would have to go if the game ever had GPU particles.
		RenderingServer.render_loop_enabled = false
		var ask := func(i: int,usual: String) -> String: return shot[i] if shot.size()>i and shot[i] else usual
		var part: PackedStringArray = shot[1].split(",")
		var at := Fallow.AT+Vector2(float(part[0]),float(part[1]))
		Cave.asleep = int(ask.call(4,"2"))
		scene.motion.ensure_at(at)
		scene.motion.point = at
		scene.motion.storey = 0
		scene.motion.velocity = Vector2.ZERO
		scene.stream.update(at,false)
		scene.neighbors.everybody(at)
		scene.clock.running = false
		scene.clock.hour = float(shot[2])
		scene.clock.moon = 14.0
		scene.zoom = float(ask.call(3,"18"))
		scene.sync_view()
		var stream = scene.stream
		for key in stream.map.tile_keys:
			if not stream.shown.has(key) and stream.reach(at,key)<stream.LOAD+stream.far and not scene.Ground.deep(key):
				var path: String = stream.Map.scene_path(key)
				stream.place(key,preload("res://reading.gd").take(path) if stream.asked.erase(key) else load(path))
		stream.coverage_changed.emit()
		# Files are read on the other core, in real time.
		var began := Time.get_ticks_msec()
		for i in 100000:
			await process_frame
			if i>240 and (scene.neighbors._wanted.is_empty() or Time.get_ticks_msec()-began>20000):
				break
		for i in 60:
			scene.neighbors.animate(at,1/60.0,null)      # they turn to whoever is there
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("saved ",shot[0]," clear ",scene.motion.clear_spot(at)," inside ",Fallow.inside(at)," shelter ",snappedf(scene.light.shelter,.01))
	quit()
