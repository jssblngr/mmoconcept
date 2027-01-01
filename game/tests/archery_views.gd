# Run with a graphical display, after project import. Saves to user://.
# The bow in play, carried and drawn, the straw in the Fighters' Yard, somebody
# else's bow as others see it, and the Keys page.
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
	scene.book.add("practice_bow")
	scene.book.take_tool("practice_bow")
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
	await yard()
	scene.system.open("keys")
	await snap("keys")
	quit()

# From beside Linnet: the yard, a shot not yet long enough, the ring once it is,
# the arrow in the straw, and a companion shooting at the next one.
func yard():
	var archery = scene.fight.archery
	scene.zoom = 18.0
	scene.arrive(Vector2(1490.5,3927.0))
	archery.fill()
	scene.fight.only([])
	scene.fight.player.balance = scene.fight.player.capacity
	go(3)
	for i in 30: await process_frame
	await snap("yard")
	var butts: Array = scene.motion.map.targets.duplicate()
	butts.sort_custom(func(a,b): return a.at.distance_to(scene.motion.point)<b.at.distance_to(scene.motion.point))
	var back: Vector2 = butts[2].at.direction_to(scene.motion.point)
	archery.begin(scene.fight)
	go(36,1.0,back)
	await snap("yard_short")
	go(70,1.0,back)
	await snap("yard_ring")
	scene.zoom = 7.0
	go(1,1.0,back)
	await snap("yard_ring_near")
	archery.release(scene.fight)
	go(30)
	await snap("yard_hit")
	scene.zoom = 11.0
	var pal = preload("res://companion.gd").new()
	scene.add_child(pal)
	var from := Vector2(1489.2,3926.0)
	var way: Vector2 = from.direction_to(butts[0].at)
	var row := [from,Vector2.ZERO,way,100.0,100.0,0.0,Vector2.ZERO,0.0,false,"","",1,-1,false,100.0,"Fighter",false,100.0,false,0,0.0,"flax","oat","hide",false,"human_m",0,"","",true,.9,1,[],false]
	pal.setup("Oren",row)
	for i in 40:
		pal.receive(row,i)
		pal.animate(scene,DT)
		go(1)
	await snap("yard_friend_draws")
	row = row.duplicate()
	row[30] = -1.0
	row[32] = [1,from,way,9.0]
	for i in 12:
		pal.receive(row,40+i)
		pal.animate(scene,DT)
		go(1)
	await snap("yard_friend_shoots")
	pal.queue_free()
	scene.zoom = 18.0
	scene.converse("fletcher")
	scene.respond("May I borrow a bow?")
	scene.present(Vector2.ZERO,DT)
	await snap("yard_talk")
	scene.talk.hide()
