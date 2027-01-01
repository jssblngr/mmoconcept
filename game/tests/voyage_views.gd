# 0.58: renders of the passage, for review. Not a pass/fail suite.
# xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 \
#   -s tests/voyage_views.gd -- out=/tmp/voyage mess:1:0:-6:1:14 deck:3:-2.6:11:2:18
# Each shot is name:stage:east:north:floor[:zoom[:view[:hour]]], aboard as in
# voyage/plan.gd: stages 0 to 7, floors 0 hold, 1 below, 2 deck. watch=6 as a
# ninth field is so many seconds into the sunset. An hour in port is the world's.
# asleep=3,8 is the picture while they sleep, so many seconds after they lie down. It is gone by 10.
# tall=800 is another height for the window, to see what a wider or taller screen cuts off.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	var out := "user://"
	var size := Vector2i(1280,720)
	var shots := []
	var bare := false
	var asleep := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("wide="):
			size = Vector2i(int(arg.trim_prefix("wide=")),int(arg.trim_prefix("wide="))*9/16)
		elif arg.begins_with("tall="):
			size.y = int(arg.trim_prefix("tall="))
		elif arg.begins_with("asleep="):
			asleep = Array(arg.trim_prefix("asleep=").split_floats(","))
		elif arg=="bare":
			bare = true
		elif ":" in arg:
			shots.append(arg.split(":"))
	root.size = size
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	for shot in shots:
		if scene.voyage:
			var last = scene.voyage
			scene.disembark()
			last.free()
		var stage := int(shot[1])
		var trip := {"stage":stage,"sex":"f" if stage>0 else "","people":"elf" if stage>1 else "","rats":5 if stage>4 else 0}
		if shot.size()>7 and float(shot[7])>=0:
			scene.clock.hour = float(shot[7])
		scene.sail(scene.Wardrobe.passage(trip))
		var v = scene.voyage
		v.veil.color.a = 0
		v.put_at(Vector2(float(shot[2]),float(shot[3])),int(shot[4]))
		scene.view_index = int(shot[6]) if shot.size()>6 else 1
		scene.sync_view()
		if stage<7 and shot.size()>7 and float(shot[7])>=0:
			v.hour = float(shot[7])
		if shot.size()>5 and float(shot[5])>0:
			scene.zoom = float(shot[5])
		else:
			for i in 60: v.make_room(.1)
		if shot.size()>8:
			v.watch_sunset()
			v.hour = 18.9
			scene.vista.lift = 0.0
			for i in int(float(shot[8])*20):
				v.advance(Vector2.ZERO,.05)
				v.frame(.05)
		else:
			for i in 60:
				v.present(Vector2.ZERO,.05)
		if bare:
			v.banner.modulate.a = 0
			scene.action.modulate.a = 0
			scene.hud.hide()
			scene.dock.hide()
		v.create_tween().tween_property(v.veil,"color:a",0.0,.01)
		for i in 5:
			for k in 6: scene.lamps.advance(v.hour,scene.hero.position,.25)
			v.veil.color.a = 0
			await process_frame
		# With the lamps lit for the hour it now is.
		v.present(Vector2.ZERO,.05)
		v.frame(0.0)
		v.veil.color.a = 0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("Rendered %s, %s, hidden %.2f, %.1f h, zoom %.1f" % [shot[0],v.room(),v.ship.closed,v.hour,scene.zoom])
	if asleep:
		await sleep(scene,asleep,out)
	quit(0)

func sleep(scene: Node,moments: Array,out: String):
	if scene.voyage:
		var last = scene.voyage
		scene.disembark()
		last.free()
	scene.sail(scene.Wardrobe.passage({"stage":6,"sex":"f","people":"elf","rats":5}))
	var v = scene.voyage
	# Time is handed on in small steps and not waited for, or it takes minutes without a
	# graphics card. First the curtain they came aboard behind.
	pass_time(2.0)
	v.sleep()
	var asleep := 0.0
	for at in moments:
		pass_time(at-asleep)
		asleep = at
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("asleep_%s.png" % at))
		print("Rendered %.1f s asleep, %.3f nearer" % [v.nap.get_total_elapsed_time(),v.painting.scale.x-1.0])

func pass_time(seconds: float):
	for i in roundi(seconds*20):
		for tween in get_processed_tweens():
			if tween.is_valid() and tween.is_running():
				tween.custom_step(.05)
