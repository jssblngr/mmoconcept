# Pictures of D, the test of eyes that lie (daze/daze.gd), played in the real game
# with a cursor that steers. Needs a display (Xvfb works). No verdict.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot \
#   --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 -s tests/daze_views.gd -- out=/tmp/daze kind=0 way=stand at=5560,3120
# kind: which of daze.gd KINDS. way: stand, walk (in a wide ring), late (stands, then walks from 9 s)
# or strike (goes for the friend once they are taken for a tree). lend: seconds until their own
# moonlight comes on. from, to: only the frames between these seconds of its own time are drawn,
# and every so many of them with each, or only those at times=3.2,8. torch=0 leaves the torch away. cost=1 times
# the drawing of one frame in the middle of the change, with and without each part.
extends SceneTree

class Coast extends "res://coast.gd":
	var hand := Vector2.INF
	func cursor() -> Vector2:
		return hand if hand.is_finite() else super()

const Motion = preload("res://motion.gd")
var given := {"out":"/tmp/daze","kind":"0","way":"stand","at":"5560,3120","hour":"23","moon":"14","from":"0","to":"13","each":"1","torch":"1","lend":"-1","size":"1280x720","zoom":"18","format":"jpg","view":"1","weather":"clear"}
var scene

func _initialize():
	run.call_deferred()

func run():
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(given.size.get_slice("x",0)),int(given.size.get_slice("x",1)))
	DirAccess.make_dir_recursive_absolute(given.out)
	RenderingServer.render_loop_enabled = false
	scene = Coast.new()
	root.add_child(scene)
	for i in 3:
		await physics_frame
	scene.clock.running = false
	scene.clock.hour = float(given.hour)
	scene.clock.moon = float(given.moon)
	scene.weather.start(scene.clock,["weather="+given.weather])
	scene.view_index = int(given.view)
	scene.zoom = float(given.zoom)
	scene.fight.invincible = true
	scene.book.fresh = false
	scene.arrive(Vector2(float(given.at.get_slice(",",0)),float(given.at.get_slice(",",1))))
	scene.age = 99
	if given.torch=="1":
		scene.book.worn.Left = "torch"
		scene.refresh()
	scene.hand = root.get_visible_rect().size*.5
	for i in 240:       # until the tiles are there and the eye is used to the dark
		await physics_frame
	scene.be_dazed(false)
	scene.dazing.choice = int(given.kind)
	# pre=1 keeps what is seen while it is made ready, which should be nothing.
	var waits := 0
	while not scene.daze:
		RenderingServer.render_loop_enabled = given.has("pre")
		await process_frame
		if given.has("pre"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(given.out.path_join("pre%03d.png" % waits))
			waits += 1
	print("ready after %.1f s" % (Time.get_ticks_msec()*.001))
	var time := 0.0
	var count := 0
	if given.has("times"):
		given.to = str(float(given.times.get_slice(",",given.times.get_slice_count(",")-1))+.05)
	var last := -1.0
	while time<float(given.to) and (scene.daze or given.has("after")):
		steer(time)
		if float(given.lend)>=0 and time>=float(given.lend) and not scene.book.moon.on:
			if not preload("res://moonlight.gd").lent:
				scene.lend_light()
			scene.fight.player.spirit = 100
			scene.toggle_light()
		# Drawing is slow without a graphics card, so only what is kept is drawn. Needs
		# --fixed-fps. The shader times are given by hand, so nothing is missed.
		var wanted: bool = time>=float(given.from) and count%int(given.each)==0
		if given.has("times"):
			wanted = Array(given.times.split_floats(",")).any(func(t): return absf(t-time)<.0167)
		count += 1
		RenderingServer.render_loop_enabled = wanted
		await process_frame
		if wanted:
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			var name_: String = given.out.path_join("%06.3f" % time)
			if given.format=="png":
				picture.save_png(name_+".png")
			else:
				picture.save_jpg(name_+".jpg",.93)
		if scene.daze and int(time)!=int(last) and given.has("tell"):
			var d = scene.daze
			print(scene.motion.point.round()," cooldown %.1f " % scene.fight.player.cooldown,"%.2f s  age %.2f  strength %.2f  change %.2f  held %.2f  balance %.0f  %s" % [time,d.age,d.strength,d.change,d.held,scene.fight.player.balance,
				d.ones.map(func(o): return "%.1f m %.2f" % [o.at.distance_to(scene.motion.point),o.lie])])
		last = time
		if given.has("cost") and time>=4.3:
			await cost()
			break
		time += 1.0/30
	print("done after %.1f s" % (Time.get_ticks_msec()*.001))
	quit(0)

# How long a frame takes to draw with all of it, without parts of it, and with none.
# Only the shares mean anything where there is no graphics card.
func cost():
	var d = scene.daze
	scene.set_physics_process(false)
	scene.set_process(false)
	d.set_process(false)
	RenderingServer.render_loop_enabled = true
	var parts := {"screen":[d.screen],"threads":[d.threads],"feet and breath":[d.feet]+d.puffs.map(func(p): return p[0]),"second bodies":d.ones.map(func(o): return o.guise),"two trees":d.ones.slice(1).map(func(o): return o.body)}
	var all := []
	for list in parts.values():
		all.append_array(list)
	var was := all.map(func(n): return n.visible)
	for round_ in 1:
		print("round %d: all of it %.0f ms" % [round_,await frame_time()])
		for label in parts:
			for n in parts[label]:
				n.visible = false
			print("  without %s %.0f ms" % [label,await frame_time()])
			for i in all.size():
				all[i].visible = was[i]
		for n in all:
			n.visible = false
		print("  none of it %.0f ms" % (await frame_time()))
		for i in all.size():
			all[i].visible = was[i]

func frame_time() -> float:
	var took := []
	for i in 5:
		var from := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i>1:
			took.append((Time.get_ticks_usec()-from)*.001)
	took.sort()
	return took[took.size()/2]

func steer(time: float):
	var size: Vector2 = root.get_visible_rect().size
	var way := Vector2.ZERO
	match given.way:
		"walk":
			way = Vector2.from_angle(time*.55+1.2)*.45
		"late":
			if time>8.0:
				way = Vector2.from_angle(time*.55)*.45
		"strike":
			if scene.daze and scene.daze.change>.9 and time<11:
				way = scene.motion.point.direction_to(scene.daze.ones[0].at)*.4
	scene.following = way!=Vector2.ZERO
	var turned := way.rotated(-deg_to_rad(scene.turn()))
	scene.hand = size*.5+(Vector2(turned.x,-turned.y*sin(deg_to_rad(Motion.PITCH))).normalized()*(way.length()*.21+.027)*size.y if way!=Vector2.ZERO else Vector2.ZERO)
