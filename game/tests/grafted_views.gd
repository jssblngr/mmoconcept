extends SceneTree
# The thing in the Blackspruce, for looking at: where it will live, from the
# play camera, by night with a torch, by day, and close up. Nothing here hunts;
# every one of them is placed and posed by hand. Not a pass/fail suite.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 \
#     -s tests/grafted_views.gd -- out=/tmp/grafted night day close trunk end many
# film plays one after another; run it with --write-movie f.avi --fixed-fps 12.

const Beast = preload("res://beast.gd")
const Pose = preload("res://pose.gd")
const Grafted = preload("res://grafted.gd")
const HERE := Vector2(5720,3908)
const TREE := Vector2(5714.6,3907.3)      # a pine: bare bark a long way up

class State:
	var point := Vector2.ZERO
	var facing := Vector2(0,1)
	var definition := {"shape":"grafted","id":"","tint":Color.WHITE,"scale":1.0,"habit":""}
	var health := 5
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var pose := 0
	var goal := Vector2.INF
	var pace := 0.0
	var turning := 3.0

const FILMED := 12.0
var scene
var all := []            # [model, state]
var out := "user://"
var plan := []           # film: [second, what]
var time := 0.0

func _initialize():
	run.call_deferred()

func put(at: Vector2,toward: Vector2,pose: int,grown:=1.0) -> State:
	var s := State.new()
	s.point = at
	s.facing = at.direction_to(toward)
	s.definition = s.definition.duplicate()
	s.definition.scale = grown
	s.pose = pose
	s.clock = all.size()*3.7
	var b := Beast.new()
	b.build(s.definition)
	scene.add_child(b)
	all.append([b,s])
	return s

func clear():
	for q in all:
		q[0].queue_free()
	all.clear()

func work(dt: float):
	# The wolves of this clearing, out of the picture.
	for animal in scene.in_sight():
		animal.hidden = true
	for q in all:
		var s: State = q[1]
		s.clock += dt
		s.lunge = maxf(0,s.lunge-dt)
		if s.health>0:
			s.flash = maxf(0,s.flash-dt)
		else:
			s.dead_time += dt
		if s.goal!=Vector2.INF and s.health>0:
			var way := s.goal-s.point
			if way.length()>.05:
				s.facing = s.facing.slerp(way.normalized(),minf(1,dt*s.turning)).normalized()
				s.point += way.normalized()*minf(way.length(),s.pace*dt)
		q[0].show_state(s,scene.land,dt)

func live(seconds: float):
	# Nothing is drawn while time passes but the last few frames. This needs
	# --fixed-fps 60, and must go if anything here comes to use GPU particles.
	RenderingServer.render_loop_enabled = false
	var frames := roundi(seconds*60)
	for f in frames:
		if f==maxi(0,frames-4):
			RenderingServer.render_loop_enabled = true
		await process_frame
		work(1/60.0)

func stand(at: Vector2,hour: float,torch: bool,zoom: float,facing: float,moon:=0.0):
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(at)
	scene.stream.update(at,false)
	scene.clock.hour = hour
	scene.clock.moon = moon
	scene.zoom = zoom
	scene.book.worn.Left = "torch" if torch else ""
	scene.refresh()
	scene.fight.player.facing = Vector2.from_angle(deg_to_rad(90-facing))
	scene.hero.rotation.y = -deg_to_rad(facing)
	scene.sync_view()

func shoot(label: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))
	print("%s: draw calls %d, triangles %d" % [label,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

# A camera of its own, near one of them.
func near(at: Vector2,far: float,high: float,round_: float,rise:=.45) -> Camera3D:
	var c := Camera3D.new()
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scene.add_child(c)
	c.fov = 25
	var ground: Vector3 = scene.land.at(at.x,at.y)+Vector3(0,rise,0)
	c.position = ground+Vector3(0,0,far).rotated(Vector3.RIGHT,-deg_to_rad(high)).rotated(Vector3.UP,deg_to_rad(round_))
	c.look_at(ground)
	c.current = true
	return c

func hush():
	root.canvas_cull_mask = 0

func ring(poses: Array,far: float):
	for i in poses.size():
		var at := HERE+Vector2.from_angle(TAU*i/poses.size()+.35)*(far+.7*sin(i*2.3))
		put(at,HERE,poses[i],1+.08*sin(i*4.1))

func trunk_spot(tree: Vector2,toward: Vector2,wide:=.27) -> Vector2:
	return tree+tree.direction_to(toward)*(wide+Grafted.OUT)

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var asked := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
		else:
			asked.append(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	hush()
	for what in asked:
		await call(what)
		clear()
	quit(0)

func night():
	stand(HERE,23.5,true,18,20)
	ring([Pose.WATCH,Pose.STALK,Pose.WATCH,Pose.EASY,Pose.WARN,Pose.STALK],6.4)
	put(trunk_spot(TREE,HERE),HERE,Pose.CLIMB)
	await live(2.4)
	await shoot("night")
	scene.zoom = 22
	await live(.3)
	await shoot("night-far")

func moon():
	stand(HERE,23.5,true,18,20,14.5)
	ring([Pose.WATCH,Pose.STALK,Pose.WATCH,Pose.EASY,Pose.WARN,Pose.STALK],6.4)
	await live(2)
	await shoot("moon")

func day():
	stand(HERE,14,false,18,20)
	for q in [[-3.4,1.2],[2.6,-2.9],[-1.2,-4.6],[4.0,2.4],[-5.2,-1.6]]:
		put(HERE+Vector2(q[0],q[1]),HERE+Vector2(q[1],-q[0]),Pose.HIDE,1+.1*q[0]/5)
	await live(2.6)
	await shoot("day")
	put(HERE+Vector2(1.2,2.7),HERE,Pose.WATCH)
	await live(2)
	await shoot("day-one-awake")

func close():
	stand(HERE+Vector2(-1.6,.6),23.5,true,18,90)
	var s := put(HERE+Vector2(.4,.3),HERE+Vector2(-2,-1),Pose.WATCH)
	near(s.point,5.2,16,-28)
	await live(2.4)
	await shoot("close-night")
	s.pose = Pose.WARN
	await live(1.2)
	await shoot("close-warn")
	clear()
	stand(HERE+Vector2(-9,.6),14,false,18,90)
	var i := 0
	for p in [["stand",Pose.EASY,-30.0],["back",Pose.EASY,150.0],["creep",Pose.STALK,-60.0],["fold",Pose.HIDE,-30.0]]:
		clear()
		s = put(HERE,HERE+Vector2(-1,-1),p[1])
		if p[0]=="creep":
			s.point -= Vector2(-1,-1)*.9
			s.goal = s.point+Vector2(-1,-1)*9
			s.pace = .8
		near(HERE,5.0,22,p[2])
		await live(1.8)
		await shoot("close-day-"+p[0])

func trunk():
	stand(HERE+TREE.direction_to(HERE)*-2.6,23.5,true,11,210)
	put(trunk_spot(TREE,HERE),HERE,Pose.CLIMB)
	for i in 5:
		await live(.9)
		await shoot("trunk%d" % i)

func end():
	stand(HERE+Vector2(-1.8,.4),23.5,true,18,90)
	var s := put(HERE,HERE+Vector2(-2,-1),Pose.EASY)
	near(HERE,6.0,30,-20,.25)
	await live(1.5)
	s.health = 0
	s.flash = .16
	for i in 6:
		await live([.1,.13,.16,.3,1.0,3.0][i])
		await shoot("end%d" % i)

func many():
	stand(HERE,23.5,true,22,20)
	await live(1.5)
	await shoot("many-none")
	for i in 20:
		var at := HERE+Vector2.from_angle(i*2.4)*(6.0+i*.17)
		put(at,HERE,[Pose.WATCH,Pose.STALK,Pose.EASY][i%3])
	await live(3.5)
	var began := Time.get_ticks_usec()
	for i in 200:
		work(1/60.0)
	print("posing twenty: %.2f ms a frame here" % ((Time.get_ticks_usec()-began)/200000.0))
	await shoot("many")

# Close beside one that crawls across the needles by daylight, to judge the limp.
func gait():
	var dt := 1/FILMED
	stand(HERE+Vector2(-7,3),13,false,18,90)
	var s := put(HERE+Vector2(-2.6,.5),HERE+Vector2(4,.5),Pose.HIDE)
	var c := near(HERE,8.5,24,8,.4)
	var off: Vector3 = c.position-scene.land.at(HERE.x,HERE.y)
	var t := 0.0
	while t<12:
		await process_frame
		t += dt
		if t>1.2: s.pose = Pose.WATCH
		if t>2.4: s.pose = Pose.STALK; s.goal = HERE+Vector2(1.7,.5); s.pace = .75
		if t>7.4: s.pose = Pose.EASY; s.goal = HERE+Vector2(-2.6,-.4); s.pace = 2.2
		if t>9.8: s.health = 0; s.flash = .16; s.goal = Vector2.INF
		work(dt)
		var at: Vector3 = scene.land.at(s.point.x,s.point.y)
		if t<.1: c.position = at+off
		c.position = c.position.lerp(at+off,.15)

# What the panel shows of them, asked for in turn.
func show():
	stand(HERE,23.5,true,18,20)
	for i in 4:
		scene.look_at_them()
		await live([9.0,3.0,2.6,2.5][i])
		await shoot("show%d" % i)
	scene.look_at_them()
	if scene.wood_show:
		printerr("ERROR: they are still there")

func film():
	# One frame here is one frame of the film.
	var dt := 1/FILMED
	stand(HERE,23.5,true,16,20)
	var climber := put(trunk_spot(TREE,HERE),HERE,Pose.CLIMB)
	var sleeper := put(HERE+Vector2(4.6,3.4),HERE,Pose.HIDE)
	var other := put(HERE+Vector2(-1.4,6.6),HERE,Pose.HIDE)
	var third := put(HERE+Vector2(-8.5,5.0),HERE,Pose.STALK)
	third.goal = HERE+Vector2(-4.8,4.0); third.pace = .8
	var t := 0.0
	var done := {}
	while t<19:
		await process_frame
		t += dt
		if t>4.7 and once(done,"down"): climber.pose = Pose.WATCH
		if t>5.8 and once(done,"round"): climber.pose = Pose.STALK; climber.goal = HERE+Vector2(-3.6,-4.4); climber.pace = .9
		if t>3.0 and once(done,"wake"): sleeper.pose = Pose.WATCH
		if t>5.0 and once(done,"creep"): sleeper.pose = Pose.STALK; sleeper.goal = HERE+Vector2(3.4,.6); sleeper.pace = .7
		if t>6.0 and once(done,"wake2"): other.pose = Pose.EASY; other.goal = HERE+Vector2(1.6,5.0); other.pace = 1.1
		if t>9.5 and once(done,"warn"): sleeper.goal = Vector2.INF; sleeper.facing = sleeper.point.direction_to(HERE); sleeper.pose = Pose.WARN
		if t>10.5 and once(done,"rush"): sleeper.pose = Pose.CHARGE; sleeper.goal = HERE+Vector2(1.2,.2); sleeper.pace = 4.2
		if t>11.4 and once(done,"hit"): sleeper.lunge = .28
		if t>12.3 and once(done,"hit2"): sleeper.pose = Pose.WARN
		if t>12.9 and once(done,"hit3"): sleeper.pose = Pose.CHARGE; sleeper.lunge = .28
		if t>13.8 and once(done,"dies"): sleeper.health = 0; sleeper.flash = .16
		if t>14.4 and once(done,"rest"):
			for s in [climber,other,third]: s.pose = Pose.WATCH; s.goal = Vector2.INF
		if t>16.2 and once(done,"leave"):
			for s in [climber,other,third]: s.pose = Pose.EASY; s.goal = s.point+HERE.direction_to(s.point)*9; s.pace = 1.6
		work(dt)

# The real thing, hunting by itself (shun.gd): a torch, somebody who looks one way, and
# then no torch. Nobody is hurt.
func hunt():
	var den: Dictionary = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0]
	stand(den.at+Vector2(0,-9),23.5,true,18,20)
	scene.fight.invincible = true
	scene.clock.running = false
	scene.fight.populate()
	for i in 60*13:
		tick()
	var t := 0.0
	while t<20:
		await process_frame
		t += 1/FILMED
		if t>12 and scene.book.worn.Left:
			scene.book.worn.Left = ""
			scene.refresh()

func tick():
	var f = scene.fight
	f.roster.hour = scene.clock.hour
	f.roster.sight.look(scene.clock.hour,0.0,f.roster.clock,[[scene.motion.point,f.player.facing,scene.book.worn.Left!="",false,0.0]])
	f.step(Vector2.ZERO,false,1/60.0)

func hunting():
	var den: Dictionary = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0]
	stand(den.at+Vector2(0,-9),23.5,true,18,20)
	scene.fight.invincible = true
	scene.fight.populate()
	for k in 4:
		for i in 60*[9,6,7,8][k]:
			tick()
		if k==2:
			scene.book.worn.Left = ""
			scene.refresh()
			for i in 90:
				tick()
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		await shoot("hunting%d" % k)
		print(scene.fight.roster.list.filter(func(s): return s.definition.id=="grafted" and not s.decoy).map(func(s): return [s.mood,s.unseen,snappedf(s.point.distance_to(scene.motion.point),.1)]))
	stand(den.at+Vector2(0,-3),14,false,18,20)
	scene.fight.populate()
	for i in 10:
		tick()
	for i in 4:
		await process_frame
	await shoot("stones-by-day")

# Somebody lies there and is taken away (dragged.gd): by the moon, close by, and then the
# furrow by day and in a torch's light.
func dragging():
	var den: Dictionary = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0]
	stand(den.at+Vector2(3,-7),23.5,false,14,20,1.0)
	scene.clock.running = false
	scene.fight.populate()
	scene.fight.player.health = 0
	scene.fight.player.lain = 5
	var t := 0
	while t<60*100 and not (scene.fight.hold and scene.fight.hold.held and scene.fight.hold.gone>9):
		scene._physics_process(1/60.0)
		t += 1
	RenderingServer.render_loop_enabled = true
	for i in 12:
		scene._physics_process(1/60.0)
		await process_frame
	await shoot("dragging")
	hush()
	var c := near(scene.motion.point+Vector2(.6,0),7.5,26,20,.3)
	var lamp := OmniLight3D.new()
	scene.add_child(lamp)
	lamp.position = scene.land.at(scene.motion.point.x+.5,scene.motion.point.y-1.6)+Vector3(0,2.6,0)
	lamp.omni_range = 9
	lamp.light_energy = 1.6
	for i in 6:
		scene._physics_process(1/60.0)
		await process_frame
	await shoot("dragging-close")
	print("furrow: ",scene.furrows.lines.map(func(l): return l.points.size())," shown ",scene.furrowed.map(func(q): return q.size())," ",scene.furrow_view.visible," ",scene.furrow_view.mesh.get_aabb() if scene.furrow_view.mesh else null," at ",scene.furrow_view.position," hero ",scene.hero.position)
	c.queue_free()
	lamp.queue_free()
	root.canvas_cull_mask = 0xFFFFFFFF
	for i in 60*8:
		scene._physics_process(1/60.0)
	scene.fight.player.health = 60
	for hour in [23.5,13.0]:
		if hour<20:
			stand(Vector2(scene.furrows.lines[0].points[8].x,scene.furrows.lines[0].points[8].y)+Vector2(0,-2.2),hour,false,14,20)
		stand(scene.motion.point+Vector2(-1,-1.2),hour,hour>20,14,20)
		for i in 40:
			scene._physics_process(1/60.0)
		for i in 5:
			await process_frame
		await shoot("furrow-day" if hour<20 else "furrow-torch")

# By the Moon's blue light: they stand among their stones and turn after whoever it is.
func cold():
	var Moon = preload("res://moonlight.gd")
	var den: Dictionary = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0]
	Moon.lent = true
	scene.clock.running = false
	stand(den.at+Vector2(0,-30),23.5,false,14,200)
	scene.fight.populate()
	scene.book.moon.on = true
	for i in 60*6:
		scene.fight.player.spirit = 90
		scene._physics_process(1/60.0)
	var at: Vector2 = den.at+Vector2(0,-30)
	for i in 400:
		if scene.fight.roster.list.any(func(s): return s.definition.id=="grafted" and not s.decoy and s.point.distance_to(at)<7.6):
			break
		at += Vector2(0,.1)
	stand(at,23.5,false,14,200)
	for i in 60*3:
		scene.fight.player.spirit = 90
		scene._physics_process(1/60.0)
	RenderingServer.render_loop_enabled = true
	for i in 40:
		scene.fight.player.spirit = 90
		await process_frame
	await shoot("cold")
	print("cold: ",scene.fight.roster.list.filter(func(s): return s.definition.id=="grafted" and not s.decoy).map(func(s): return [s.mood,s.unseen,s.roused,snappedf(s.point.distance_to(scene.motion.point),.1)]))
	Moon.lent = false

func once(done: Dictionary,what: String) -> bool:
	if done.has(what):
		return false
	done[what] = true
	return true
