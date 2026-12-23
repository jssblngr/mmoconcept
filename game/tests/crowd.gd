# Cost of a crowd of dressed travellers at play zoom. Run with a display after import:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/crowd.gd
# The crowd alternates human and elf unless told who stands in it:
#   ... -s tests/crowd.gd -- who=human_m,elf_f,halfling_m,halfling_f
# Prints draw calls, primitives and mean frame time for 24 actors walking in place.
extends SceneTree

const CUTS := ["ember","fern","dusk","tide",""]
const SHIRTS := ["flax","white","rust"]

func _initialize():
	run.call_deferred()

func run():
	var Traveler = load("res://traveler.gd")
	var Player = load("res://player.gd")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 25
	camera.position = Vector3(0,sin(deg_to_rad(34)),cos(deg_to_rad(34)))*40.6
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-41,-67,0)
	sun.shadow_enabled = true
	var who := ["human_m","elf_f"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("who="):
			who = Array(a.trim_prefix("who=").split(","))
	var actors := []
	for i in 24:
		var actor = Traveler.new()
		root.add_child(actor)
		actor.position = Vector3((i%6-2.5)*1.6,0,(i/6-1.5)*1.6)
		actor.set_body(who[i%who.size()])
		actor.dress(CUTS[i%CUTS.size()],"crown" if i%3==0 else "",SHIRTS[i%SHIRTS.size()],"slate","hide",i%4==1)
		actors.append(actor)
	var state = Player.new()
	for frame in 10:
		for actor in actors:
			actor.pose(Vector2.DOWN*.03,1.0/60,state)
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	for frame in 60:
		for actor in actors:
			actor.pose(Vector2.DOWN*.03,1.0/60,state)
		await RenderingServer.frame_post_draw
	var mean := (Time.get_ticks_usec()-start)/60.0/1000.0
	var tris := 0
	var most := 0
	for actor in actors:
		var count := 0
		for mesh in actor.find_children("*","MeshInstance3D",true,false):
			if mesh.visible and mesh.is_visible_in_tree() and mesh.mesh:
				count += mesh.mesh.get_faces().size()/3
		tris += count
		most = maxi(most,count)
	print("crowd 24 triangles per actor mean ",tris/24," max ",most)
	print("crowd 24 draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" mean frame ms ",snappedf(mean,.01))
	root.get_texture().get_image().save_png("user://crowd.png")
	quit()
