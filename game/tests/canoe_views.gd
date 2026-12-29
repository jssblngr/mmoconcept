# The canoe (canoe/trip.gd): renders and films for review. Needs a display. Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --fixed-fps 60 --rendering-driver opengl3 --audio-driver Dummy -s tests/canoe_views.gd -- out=/tmp/canoe size=1280x720 \
#   hour=15 body=human_f zoom=14 gear=dusk torch=1 film=2 0:shore 1:n:4 2:e:2
# place=river begins by the log bridge, place=narrows by the way to Keg Lake, place=crosswind and place=refuge up the lakes. at=4712,3890 sets the canoe down there once they sit in it.
# After the settings come stretches of paddling: seconds, then where to (n, ne, e ...,
# "-" to let go, "." the cursor on the boat), each saved as a picture at its end.
# film=N saves every Nth step instead, and dry=1 leaves the wake out of it, which is much quicker. "shore" is before getting in.
extends SceneTree

const WAYS := {"e":0.0,"ne":45.0,"n":90.0,"nw":135.0,"w":180.0,"sw":225.0,"s":270.0,"se":315.0}

class Coast extends "res://coast.gd":
	var way := Vector2.ZERO
	func screen_heading(_offset: Vector2,_height: float) -> Vector2:
		return way

func _initialize():
	run.call_deferred()

func run():
	var o := {"out":"/tmp/canoe","size":"1280x720","hour":"15","body":"","zoom":"14","film":"0","view":"1","moon":"14","still":"1","place":"canoe"}
	var legs := []
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			o[arg.get_slice("=",0)] = arg.get_slice("=",1)
		else:
			legs.append(arg.split(":"))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(o.size.get_slice("x",0)),int(o.size.get_slice("x",1)))
	DirAccess.make_dir_recursive_absolute(o.out)
	var scene = Coast.new()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.view_index = int(o.view)
	scene.zoom = float(o.zoom)
	scene.clock.hour = float(o.hour)
	scene.clock.moon = float(o.moon)
	scene.fight.invincible = true
	scene.hud.hide()
	scene.dock.hide()
	if o.body:
		scene.play_as(o.body)
	if o.has("gear"):
		scene.book.geared = true
		scene.book.worn.Mantle = o.gear
		scene.refresh()
	RenderingServer.render_loop_enabled = false
	scene.go_see("A canoe",{"canoe":Vector2(5665.2,5937.4),"river":Vector2(5005.7,5464.8),"narrows":Vector2(5671,6526.4),"crosswind":Vector2(4742.2,8312.4),"refuge":Vector2(6038.4,9490.4)}[o.place],o.place)
	if o.has("torch"):
		scene.book.hold(scene.book.TORCH,"Right")
		scene.refresh()
	for i in 90:
		await process_frame
	var many := int(o.film)
	var shot := 0
	for leg in legs:
		if leg[1]=="shore":
			await keep(o.out+"/%02d_shore.png" % shot)
			shot += 1
			scene.interact()
			if o.has("at"):
				await physics_frame
				scene.canoe._pushing = 0.0
				scene.canoe.glide.at = Vector2(float(o.at.get_slice(",",0)),float(o.at.get_slice(",",1)))
				scene.canoe.glide.heading = deg_to_rad(float(o.get("heading","-90")))
				scene.motion.point = scene.canoe.glide.at
				scene.stream.update(scene.motion.point)
				for i in 60:
					await process_frame
			continue
		if leg[1]=="out":
			print("Out: ",scene.action.text)
			scene.interact()
		scene.following = leg[1] in WAYS or leg[1]=="."
		scene.way = Vector2.from_angle(deg_to_rad(WAYS[leg[1]])) if leg[1] in WAYS else Vector2.ZERO
		# The water's small pictures need every frame, but for a still only the last few
		# seconds of them. All of it is drawn only for those kept. Needs --fixed-fps.
		var steps := roundi(float(leg[0])*60)
		for i in steps:
			RenderingServer.render_loop_enabled = (i%many==0 if o.has("dry") else true) if many else i>=steps-150
			root.disable_3d = not (many and i%many==0)
			await process_frame
			if many and i%many==0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(o.out+"/f%05d.jpg" % shot,.92)
				shot += 1
		if not many:
			await keep(o.out+"/%02d_%s.png" % [shot,leg[1]])
			shot += 1
		print(leg," at ",scene.motion.point.snappedf(.1)," ",snappedf(scene.motion.velocity.length(),.01)," m/s, ",scene.action.text if scene.action.visible else "")
	quit()

func keep(path: String):
	RenderingServer.render_loop_enabled = true
	root.disable_3d = false
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
