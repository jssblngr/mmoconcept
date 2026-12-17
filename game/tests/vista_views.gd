# 0.41 renders for review: ordinary ground, the Lookout trail, its top, the
# tower stair and its head, and the river from the plateau's edge. Needs a
# display (Xvfb works); writes PNGs to user://. Not a pass/fail suite.
# godot --resolution 1280x720 -s tests/vista_views.gd   (with XDG_DATA_HOME set to a scratch dir)
extends SceneTree

var scene

func _initialize():
	run.call_deferred()

func settle(frames:=24):
	for i in frames:
		var p: Vector2 = scene.motion.point
		scene.fight.step(Vector2.ZERO,false,1.0/60)
		scene.tide(Vector2.ZERO,1.0/60)
		scene.present(scene.motion.point-p,1.0/60)
		await RenderingServer.frame_post_draw

func shot(name: String):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("user://%s.png" % name)!=OK:
		quit(1)

# Stand there with the camera already settled for that height.
func stand(at: Vector2,view:=1):
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.view_index = view
	var v = scene.vista
	v.prominence = v.measure(at)
	v.lift = smoothstep(v.RISE_FROM,v.RISE_FULL,v.prominence)
	v._clock = -100.0
	scene.sync_view()
	scene.stream.far = v.REACH*v.lift
	scene.stream.update(at)
	print("%s height %.1f above the land around %.1f lift %.2f" % [at,scene.motion.map.height(at),v.prominence,v.lift])

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.zoom = 18
	await settle(6)
	var top := Vector2(800,800)
	var places := [["vista1_square",Vector2(301.6,606),1],["vista2_foot",Vector2(810,700),1],["vista3_trail",Vector2(858,806),1],
		["vista4_summit",top+Vector2(-9,-9),1],["vista5_stair",top+Vector2(6,-1),1],["vista6_stair_south",top+Vector2(-1,-6),1],
		["vista7_head",top+Vector2(-2,6),1],["vista8_head_north",top+Vector2(-2,6),0],["vista9_brow",Vector2(872,870),1],
		["vista10_river",Vector2(920,612),1],["vista11_east_gate",Vector2(470,608),1]]
	var only := Array(OS.get_cmdline_user_args())
	for place in places:
		if only and not only.any(func(o): return place[0].contains(o)):
			continue
		stand(place[1],place[2])
		await settle(50)
		await shot(place[0])
	quit(0)
