extends SceneTree
# Travellers side by side in the village, at an hour of the day in the game's own light. Pale cloth is judged here. From game/, after an import:
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x800x24" godot --audio-driver Dummy --rendering-method gl_compatibility \
#     --resolution 1280x800 -s ../tools/looks/noon.gd -- /tmp/out.png 12 11 "human_m|,,white,slate,hide" "human_f|,,fine_shirt,slate,hide"
# The hour, how near (11 is as near as players get), then for each: body|mantle,head,shirt,pants,boots,gloves.
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	scene.clock.hour = float(a[1])
	if scene.weather:
		scene.weather.set("cloud",0.0)
	scene.zoom = float(a[2])
	var some := []
	for i in range(3,a.size()):
		var who: Array = a[i].split("|")
		var on: Array = who[1].split(",")
		var s := Traveler.new()
		s.set_body(who[0])
		s.geared = true
		scene.hero.get_parent().add_child(s)
		s.dress(on[0],on[1],on[2],on[3],on[4],false,false,on[5] if on.size()>5 else "")
		s.set_guise(Guise.plain(who[0]))
		some.append(s)
	for i in 10:
		scene.present(Vector2.ZERO,1./60)
		var right: Vector3 = scene.camera.global_basis.x
		var to: Vector3 = scene.camera.global_basis.z
		to.y = 0
		for j in some.size():
			some[j].position = scene.hero.position+right*(j-(some.size()-1)*.5)*1.15+to.normalized()*1.3
			some[j].rotation.y = atan2(-to.x,-to.z)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
