# Run with a graphical display, after project import. Saves to user://.
# The solo bow (0.56 trial) in play, carried and drawn, and the Keys page.
#   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/archery_views.gd
extends SceneTree
const DT := 1.0/60
var scene
func _initialize():
	run.call_deferred()
func snap(label: String):
	scene.sync_view()
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % label)
func go(n: int,pull:=-1.0,way:=Vector2.RIGHT,heading:=Vector2.ZERO):
	for i in n:
		if pull>=0: scene.fight.archery.point(scene.fight,way,.03+pull*.35)
		var before: Vector2 = scene.motion.point
		scene.fight.step(heading,heading!=Vector2.ZERO,DT)
		scene.present(scene.motion.point-before,DT)
func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 10: await RenderingServer.frame_post_draw
	scene.set_physics_process(false)
	scene.clock.hour = 14.0
	scene.age = 60
	var s = scene.fight.at_den("ReedSouth")
	scene.arrive(s.home+Vector2(-7.6,1.5))
	scene.fight.archery.take_up(true)
	scene.refresh()
	scene.hint.modulate.a = 0
	go(3)
	for i in 10: await process_frame
	# in play: the line on a bristleback, at the usual distance
	# growing out to where the cursor asks for: at once, part way and there
	var back: Vector2 = s.point.direction_to(scene.motion.point)
	scene.fight.archery.begin(scene.fight)
	go(2,.95,back)
	await snap("draw_begun")
	go(40,.95,back)
	await snap("draw_part")
	go(60,.95,back)
	await snap("aim_marked")
	scene.fight.archery.release(scene.fight)
	go(5)
	await snap("aim_flight")
	s.health = 0
	scene.zoom = 4.5
	go(80)
	scene.fight.player.facing = Vector2(-.8,-.6)
	go(40)
	await snap("rest_front")
	go(25,-1.0,Vector2.ZERO,Vector2(-.8,-.5))
	await snap("run_front")
	scene.fight.archery.begin(scene.fight)
	go(100,1.0,Vector2(.6,.8))
	await snap("draw_front")
	scene.fight.archery.point(scene.fight,Vector2(-1,.3),.38)
	go(30,1.0,Vector2(-1,.3))
	await snap("draw_side")
	scene.stop()
	scene.system.open("keys")
	await snap("keys")
	quit()
