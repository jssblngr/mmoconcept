# A crowd of other travellers in the square, as a player sees it: pictures, and how
# much there is to draw and to work out.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a godot --audio-driver Dummy --resolution 1280x720 -s tests/crowd_views.gd -- out=/tmp/views
# Frame rates of software drawing say nothing about a Mac. The counts do.
extends SceneTree

const Companion = preload("res://companion.gd")
const Shared = preload("res://shared.gd")
const Protocol = preload("res://protocol.gd")
const Guise = preload("res://guise.gd")
const DT := 1.0/60
var out := ""
var counts := [0,12,30,60,99]
var scene
var others := []
var faces := []              # [body, how they look], some of everybody

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif arg.begins_with("many="):
			counts = Array(arg.trim_prefix("many=").split(",")).map(func(n): return int(n))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 24:
		var body: String = ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f"].filter(func(b): return b in Protocol.BODIES)[i%8]
		faces.append([body,Guise.chance(body,dice)])
	run.call_deferred()

# As album.gd gives it (protocol.gd get_row).
func row_of(i: int,at: Vector2,facing: Vector2) -> Array:
	var healer := i%3==0
	return [at,Vector2.ZERO,facing,100,100,0,Vector2.RIGHT,0,false,["fern","ember","dusk","tide"][i%4],"",0,-1,false,100.0,
		"Healer" if healer else "Fighter",healer,100.0,false,0,0.0,"","","",false,faces[i%faces.size()][0],0,"","",
		false,-1.0,0,[],false,faces[i%faces.size()][1],false,[],0,0,false]

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 20:
		await process_frame
	scene.set_physics_process(false)
	var middle: Vector2 = scene.motion.point
	for count in counts:
		while others.size()<count:
			var i := others.size()
			var ring := 1+int(sqrt(i/3.0))
			var at: Vector2 = middle+Vector2.from_angle(i*2.4)*(1.6+1.05*sqrt(i+1))
			var actor = Companion.new()
			scene.add_child(actor)
			actor.setup("Bot%d" % i,row_of(i,at,Vector2.from_angle(i)))
			actor.set_meta("at",at)
			others.append(actor)
		for t in 40:
			if t%Shared.LOOK==0:
				Shared.look_about(others,middle)
			for i in others.size():
				if t%3==0:
					var at: Vector2 = others[i].get_meta("at")
					others[i].receive(row_of(i,at+(Vector2.from_angle(t*.05+i)*.7 if i%2 else Vector2.ZERO),Vector2.from_angle(t*.05+i+PI/2 if i%2 else float(i))),count*1000+t)
				others[i].animate(scene,DT)
			if t>34:
				await RenderingServer.frame_post_draw
		var seen: int = others.filter(func(o): return o.visible and scene.camera.is_position_in_frustum(o.position+Vector3.UP)).size()
		print("%d others, %d on the screen: %d draw calls, %d thousand triangles, %d things" % [count,seen,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000,Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
		if out:
			root.get_texture().get_image().save_png("%s/crowd%d.png" % [out,count])
	quit()
