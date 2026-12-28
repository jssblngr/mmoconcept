# SPOILERS. What a lost light looks like on its way (strays.gd), for review. Needs a display.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s tests/strays_views.gd -- /tmp/out/ fort:60:14
# Each shot is light:metres along its way:moon[:zoom]. The healer stands still, and it leads.
extends SceneTree
const Strays = preload("res://strays.gd")

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	# Nothing is drawn until a picture is due. Needs --fixed-fps, and to go if the game ever has GPU particles.
	RenderingServer.render_loop_enabled = false
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	if scene.voyage:
		scene.disembark()
	scene.motion.storey = 0
	scene.fight.invincible = true
	for shot in args.slice(1):
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		var light := Strays.find(part[0])
		if not scene.errand:
			scene.try_errand()
		scene.zoom = float(part[3]) if part.size()>3 else 15.0
		scene.clock.hour = 22.6
		scene.clock.moon = float(part[2])
		var at := Strays.place(light.way,float(part[1]))
		scene.arrive(at)
		scene.stream.update(at,false)
		scene.book.strays.done = []
		var s := Strays.Stray.new()
		s.id = light.id
		s.number = 255
		s.mode = Strays.GOES
		s.at = scene.motion.point
		s.last = scene.motion.point
		scene.strays.out = {"you":s}
		for i in 170:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0]+shot.replace(":","_")+".png")
		print("Rendered ",shot," the light at ",s.at-scene.motion.point)
	quit()
