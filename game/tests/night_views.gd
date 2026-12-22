# 0.46: renders for review. One place under any hour, moon, zoom and torch.
# Needs a display (Xvfb works). Not a pass/fail suite.
# xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 \
#   -s tests/night_views.gd -- out=/tmp/night green:1438.5,3934.5:0:14 green_new:1438.5,3934.5:0:0:18:left
# Each shot is name:east,north:hour:moon[:zoom[:torch[:body[:facing]]]], torch
# being left, right or none and facing degrees round from north.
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
		elif ":" in arg:
			shots.append(arg.split(":"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	for shot in shots:
		var place: PackedStringArray = shot[1].split(",")
		var at := Vector2(float(place[0]),float(place[1]))
		scene.motion.point = at
		scene.motion.velocity = Vector2.ZERO
		scene.motion.ensure_at(at)
		scene.stream.update(at,false)
		scene.clock.hour = float(shot[2])
		scene.clock.moon = float(shot[3])
		scene.zoom = float(shot[4]) if shot.size()>4 and shot[4] else 18.0
		if shot.size()>6 and shot[6]:
			scene.play_as(shot[6])
		if scene.has_method("take_torch"):
			scene.book.worn.Left = "torch" if shot.size()>5 and shot[5]=="left" else ""
			scene.book.worn.Right = "torch" if shot.size()>5 and shot[5]=="right" else ""
			scene.refresh()
		if shot.size()>7:
			scene.fight.player.facing = Vector2.from_angle(deg_to_rad(90-float(shot[7])))
			scene.hero.rotation.y = -deg_to_rad(float(shot[7]))
		scene.sync_view()
		scene.vista.update(at,10.0)
		scene.vista.update(at,10.0)
		await create_timer(2.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(shot[0]+".png"))
		print("Rendered %s at %s hour %s moon %s (%s) moonlight %.2f lamps %d" % [shot[0],at,shot[2],shot[3],scene.clock.phase(scene.clock.moon),scene.clock.moonlight(scene.clock.hour,scene.clock.moon),scene.lamps.slots.filter(func(s): return s.lamp.visible).size()])
	quit(0)
