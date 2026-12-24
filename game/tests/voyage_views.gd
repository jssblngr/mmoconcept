# 0.58: renders of the passage, for review. Not a pass/fail suite.
# xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 \
#   -s tests/voyage_views.gd -- out=/tmp/voyage mess:1:0:-6:1:14 deck:3:-2.6:11:2:18
# Each shot is name:stage:east:north:floor[:zoom[:view[:hour]]], aboard as in
# voyage/plan.gd: stages 0 to 7, floors 0 hold, 1 below, 2 deck. watch=6 as a
# ninth field is so many seconds into the sunset. An hour in port is the world's.
extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	var out := "user://"
	var size := Vector2i(1280,720)
	var shots := []
	var bare := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("wide="):
			size = Vector2i(int(arg.trim_prefix("wide=")),int(arg.trim_prefix("wide="))*9/16)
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
		scene.sail(trip)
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
	quit(0)
