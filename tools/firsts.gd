extends SceneTree
# Run by firsts.sh. What is drawn for the first time on the way into the hive, and what it costs.
# args: mouth|crack [bare]     bare: without what the loading screen makes ready (game/firsts.gd)
const Ground = preload("res://world/ground.gd")
const STOPS := [-44.0,-34.0,-22.0,-9.0,-5.0,-1.0,1.0,5.0,12.0]
var kept := OS.get_environment("MESA_SHADER_CAPTURE_PATH")
var count := 0

func _initialize():
	run.call_deferred()

func ms(from: int) -> float:
	return (Time.get_ticks_usec()-from)/1000.0

# How many programs the driver has made since the last time, and into which folder they went.
func made(what: String) -> int:
	OS.delay_msec(30)
	var into := "%s/%02d_%s" % [kept,count,what]
	count += 1
	DirAccess.make_dir_absolute(into)
	var files := DirAccess.get_files_at(kept)
	for file in files:
		DirAccess.rename_absolute(kept+"/"+file,into+"/"+file)
	return files.size()

func run():
	var args := OS.get_cmdline_user_args()
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 2:
		await process_frame
	scene.set_physics_process(false)
	var from := Time.get_ticks_usec()
	print("  building the world: %d programs" % made("world"))
	if not "bare" in args:
		root.disable_3d = true
		var stage = load("res://firsts.gd").new()
		root.add_child(stage)
		await stage.show_all(scene,func(_share): pass)
		stage.queue_free()
		root.disable_3d = false
		print("  behind the loading screen: %d ms, %d programs" % [ms(from),made("stage")])
	RenderingServer.render_loop_enabled = false
	var motion = scene.motion
	var seam
	for s in motion.map.seams:
		if s.shift!=Vector2.ZERO and not Ground.under(s.at) and ("Crack" in s.name)==(args[0]=="crack"):
			seam = s
	var inward: Vector2 = seam["in"]
	var far := -44.0
	var stops := STOPS.duplicate()
	while stops:
		var p: Vector2 = seam.at+inward*far+(seam.shift if far>0 else Vector2.ZERO)
		motion.point = p
		motion.ensure_at(p)
		scene.hero.position = Vector3(p.x,motion.map.height(p),-p.y)
		scene.doorway.look(p)
		await process_frame
		OS.delay_usec(6000)
		if far>=stops[0]:
			var took := []
			for i in 2:
				from = Time.get_ticks_usec()
				RenderingServer.force_draw(false)
				took.append(ms(from))
			print("  %5.0f m: %5d ms more the first time, %2d programs" % [stops[0],took[0]-took[1],made("%dm" % stops[0])])
			stops.pop_front()
		far += .125
	quit()
