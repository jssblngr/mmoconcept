# What the first D after a fresh start costs, frame by frame (daze/ready.gd): how much
# longer than an ordinary frame each one takes, from the key until it has begun, as the
# threads come, while they change places, and as the friend goes back to their own looks.
# Needs a display (Xvfb works), and a new user folder, or a renderer may remember.
# MESA_SHADER_CACHE_DISABLE=true XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 640x360x24" \
#   godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s tests/daze_start.gd
extends SceneTree

var scene
var usual := 0.0

func _initialize():
	run.call_deferred()

func frames(many: int,until := Callable()) -> Array:
	RenderingServer.render_loop_enabled = true
	var took := []
	while took.size()<many and not (until.is_valid() and until.call()):
		var from := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		took.append((Time.get_ticks_usec()-from)*.001)
	RenderingServer.render_loop_enabled = false     # needs --fixed-fps: only what is timed is drawn
	return took

func tell(label: String,took: Array):
	var over := took.map(func(t): return maxf(0.0,t-usual))
	var sorted := over.duplicate()
	sorted.sort()
	sorted.reverse()
	print("%s: %d frames, longest beyond the usual %s ms, %.0f in all, %d over a third of the usual" % [label,took.size(),sorted.slice(0,5).map(func(t): return roundi(t)),over.reduce(func(a,b): return a+b,0.0),over.filter(func(t): return t>usual*.33).size()])

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(160,90)
	RenderingServer.render_loop_enabled = false
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await physics_frame
	scene.clock.running = false
	scene.clock.hour = 23.0
	scene.clock.moon = 9.0
	scene.arrive(Vector2(1570,4180))
	scene.fight.invincible = true
	scene.book.worn.Left = "torch"
	scene.refresh()
	for i in 200:
		await physics_frame
	await frames(4)
	var plain: Array = await frames(9)
	plain.sort()
	usual = plain[4]
	print("an ordinary frame %.0f ms, the longest of nine %.0f beyond it" % [usual,plain[-1]-usual])
	var from := Time.get_ticks_usec()
	scene.be_dazed(false)
	print("the key itself %.0f ms" % ((Time.get_ticks_usec()-from)*.001))
	if scene.get("dazing"):
		tell("making ready",await frames(400,func(): return scene.daze!=null))
	tell("as it begins",await frames(10))
	for part in [[2.0,"threads and feet"],[3.4,"the change"],[18.95,"the end"]]:
		while scene.daze and scene.daze.age<part[0]:
			await process_frame
		tell(part[1],await frames(8))
	quit()
