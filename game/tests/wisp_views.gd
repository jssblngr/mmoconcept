# Renders of somebody who is a small light (wisp_view.gd), at play zoom, from
# their own eyes and from others'. Needs a display (Xvfb works). No verdict.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/wisp_views.gd -- out=/tmp/wisp only=thread,town [size=1280x720]
extends SceneTree

const Walks = preload("res://walks.gd")
var scene
var given := {"out":"user://","size":"1280x720","only":"","zoom":"18"}
var at: Vector2

func _initialize():
	run.call_deferred()

func run():
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(given.size.get_slice("x",0)),int(given.size.get_slice("x",1)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(given.out))
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	RenderingServer.render_loop_enabled = false
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.clock.running = false
	scene.hud.hide()
	scene.dock.hide()
	scene.bar.hide()
	scene.zoom = float(given.zoom)
	var square: Vector2 = preload("res://residents.gd").PEOPLE.care.place+Vector2(2,3)
	var road := Vector2(1570,4180)
	# name, hour, where they lie, where the light is, known: all or a lane, seconds after coming home
	for shot in [["thread_night",23.0,road,road+Vector2(-13,10),"all"],["thread_day",13.0,road,road+Vector2(-13,10),"all"],
			["far_night",23.0,road+Vector2(300,60),road,"all"],
			["town_own_night",22.0,road,square+Vector2(-6,-6),"all"],["town_own_day",13.0,road,square+Vector2(-6,-6),"all"],
			["edge_night",23.0,road+Vector2(0,-200),road,"lane"],["edge_day",13.0,road+Vector2(0,-200),road,"lane"],
			["ways_night",23.0,Vector2(3000,4000),Vector2(3000,4010),"roads"],["ways_day",13.0,Vector2(3000,4000),Vector2(3000,4010),"roads"],
			["shore_day",13.0,Vector2(1440,5990),Vector2(1452,6014),"all"],
			["home_night",22.0,road,road+Vector2(-13,10),"all",.35]]:
		if not wanted(shot[0]):
			continue
		scene.clock.hour = shot[1]
		scene.fight.player.health = 0
		scene.book.walks = Walks.new()
		for x in range(-40,41):
			for y in range(-40,41):
				if shot[4]=="all" or Walks.square(shot[3]).x==Walks.square(shot[3]).x+x:
					scene.book.walks.add(Walks.square(shot[3])+Vector2i(x,y))
		if shot[4]=="roads":
			for haven in scene.drift.Wisp.DATA.havens:
				var p: Vector2 = shot[2]
				while p!=haven:
					p = p.move_toward(haven,3)
					scene.book.walks.tread(p)
		place(shot[2])
		scene.drift.down = 9.0
		scene.drift.ask()
		scene.drift.own.point = shot[3]
		scene.drift.own.way.spread(1000000)
		scene.drift.own.way.advance()
		if shot[4]=="lane":
			scene.drift.own.point.x = (Walks.square(shot[3]).x+.72)*32
		at = scene.drift.own.point
		scene.motion.point = at
		await settle()
		if shot.size()>5:
			scene.fight.player.health = 20
			scene.drift.end()
			for i in int(shot[5]*60):
				scene.present(Vector2.ZERO,1.0/60)
		await picture(shot[0])
		scene.drift.end()
		scene.drift.settle()
		scene.fight.player.health = 100
		scene.hero.pose(Vector2.ZERO,0,scene.fight.player)
	for shot in [["town_night",22.0],["town_day",13.0]]:
		if not wanted(shot[0]):
			continue
		scene.clock.hour = shot[1]
		place(square+Vector2(-6,-6))
		at = scene.motion.point
		for i in 8:
			scene.drift.receive([[7,at+Vector2(3.0+i*.05,1.6)],[9,at+Vector2(-6,4-i*.06)]] ,i*3)
		await settle()
		await picture(shot[0])
	scene.queue_free()
	await process_frame
	quit()

func wanted(name_: String) -> bool:
	return not given.only or Array(given.only.split(",")).any(func(o): return name_.begins_with(o))

func place(p: Vector2):
	scene.motion.ensure_at(p)
	scene.motion.point = scene.motion.resume(p)
	at = scene.motion.point

func settle():
	RenderingServer.render_loop_enabled = false
	var stream = scene.stream
	stream.update(at,false)
	for key in stream.map.tile_keys:
		if not stream.shown.has(key) and stream.reach(at,key)<60 and not scene.Ground.deep(key):
			stream.place(key,ResourceLoader.load_threaded_get(stream.Map.scene_path(key)) if stream.asked.erase(key) else load(stream.Map.scene_path(key)))
	stream.coverage_changed.emit()
	for i in 90:
		scene.present(Vector2.ZERO,1.0/60)
		if i%30==0:
			await process_frame
	for i in 40:
		scene.lamps.advance(scene.clock.hour,scene.centre_stage(),.1)

func picture(name_: String):
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(given.out+"/"+name_+".png")
	print("saved ",name_)
