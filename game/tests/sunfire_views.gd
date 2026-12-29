# SPOILERS. The Sun's fire on a torch and at the kneeling company (sunfire.gd), for review.
# Needs a display.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s tests/sunfire_views.gd -- /tmp/out/ gap:hers:0.4:12
# Each shot is where:torch:fire:hour[:zoom]. where: gap, hall, stone (the last one), or
# east,north. torch: hers, own or none. fire: how high it stands, 0 to 1.
extends SceneTree
const Sunfire = preload("res://sunfire.gd")
const Loan = preload("res://loan.gd")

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
	scene.weather.held = "clear"
	var book = scene.book
	Loan.try_on(book,Loan.KINDLE)
	for shot in args.slice(1):
		RenderingServer.render_loop_enabled = false
		var part: PackedStringArray = shot.split(":")
		scene.zoom = float(part[4]) if part.size()>4 else 15.0
		scene.turn_to(float(part[3]))
		var places := {"gap":Sunfire.gap(),"hall":scene.glass.centre+Vector2(.6,-.5),"stone":Vector2(6303,4303)}
		var at: Vector2 = places[part[0]] if places.has(part[0]) else Vector2(float(part[0].get_slice(",",0)),float(part[0].get_slice(",",1)))
		scene.arrive(at)
		scene.stream.update(at,false)
		scene.fight.player.facing = at.direction_to(Sunfire.hearth()) if part[0]=="gap" else Vector2(0,-1)
		book.bag["torch"] = 2
		book.hold("torch","" if part[1]=="none" else "Left")
		book.burned = 0.0
		book.fire = Sunfire.blank()
		book.fire.asked = true
		book.fire.hers = part[1]=="hers"
		scene.refresh()
		scene.sunfire = Sunfire.new()
		for i in 170:
			if float(part[2])>0:
				scene.sunfire.burns = Sunfire.FADES*float(part[2])+.01
				scene.sunfire.high = float(part[2])
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0]+shot.replace(":","_").replace(",","_")+".png")
		print("Rendered ",shot," at ",scene.motion.point)
	quit()
