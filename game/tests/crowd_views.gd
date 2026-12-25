# A crowd of other travellers in the square, as a player sees it: pictures, and how
# much there is to draw. With "stay many=60" the window stays open to walk about in.
# With "dressed" everybody shows clothes and armour of their own, and not their people's outfit.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a godot --audio-driver Dummy --resolution 1280x720 -s tests/crowd_views.gd -- out=/tmp/views
# Frame rates of software drawing say nothing about a Mac. The counts do.
extends SceneTree

const Companion = preload("res://companion.gd")
const Shared = preload("res://shared.gd")
const Protocol = preload("res://protocol.gd")
const Guise = preload("res://guise.gd")
const Wardrobe = preload("res://wardrobe.gd")
const DT := 1.0/60
var out := ""
var counts := [0,12,30,60,99]
var scene
var others := []
var faces := []              # [body, how they look], some of everybody
# Shirt, trousers, boots, head, gloves and cloak, and one whose sword is away.
const CLOTHES := [["fine_shirt","slate","hide","","","fern"],["quilted_coat_woad","slate","ankle_wraps","felt_hat","",""],
	["leather_chest","leather_legs","leather_boots","","leather_gloves",""],["mail_chest","mail_legs","mail_boots","mail_coif","mail_gloves","ember"],
	["plate_chest","plate_legs","plate_boots","","plate_gloves",""],["requited_chest","requited_legs","requited_boots","","plate_gloves","sun_tabard"],
	["flax","skirt_long_madder","hide","","",""],["fine_shirt_madder","skirt_short_woad","hide","","","tide"]]
var dressed := false

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif arg.begins_with("many="):
			counts = Array(arg.trim_prefix("many=").split(",")).map(func(n): return int(n))
	dressed = "dressed" in OS.get_cmdline_user_args()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 24:
		var body: String = ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f"].filter(func(b): return b in Protocol.BODIES)[i%8]
		faces.append([body,Guise.chance(body,dice)])
	run.call_deferred()

# As album.gd gives it (protocol.gd get_row).
func row_of(i: int,at: Vector2,facing: Vector2) -> Array:
	var healer := i%3==0
	if dressed:
		var body: String = faces[i%faces.size()][0]
		var on: Array = CLOTHES[(i+i/8)%CLOTHES.size()]
		var fits := func(id: String) -> String: return "" if id and Wardrobe.barred(id,body) else id
		return [at,Vector2.ZERO,facing,100,100,0,Vector2.RIGHT,0,false,on[5],fits.call(on[3]),0,-1,false,100.0,
			"Healer" if healer else "Fighter",healer,100.0,false,0,0.0,fits.call(on[0]),fits.call(on[1]) if fits.call(on[1]) else "slate",fits.call(on[2]),false,body,0,"","",
			false,-1.0,0,[],0,faces[i%faces.size()][1],false,[],0,0,false,1.0,true,i%4==0,fits.call(on[4])]
	return [at,Vector2.ZERO,facing,100,100,0,Vector2.RIGHT,0,false,["fern","ember","dusk","tide"][i%4],"",0,-1,false,100.0,
		"Healer" if healer else "Fighter",healer,100.0,false,0,0.0,"","","",false,faces[i%faces.size()][0],0,"","",
		false,-1.0,0,[],false,faces[i%faces.size()][1],false,[],0,0,false]

func gather(count: int,middle: Vector2):
	while others.size()<count:
		var i := others.size()
		var at: Vector2 = scene.motion.resume(middle+Vector2.from_angle(i*2.4)*(1.6+1.05*sqrt(i+1)))
		var actor = Companion.new()
		scene.add_child(actor)
		actor.setup("Bot%d" % i,row_of(i,at,Vector2.from_angle(i)))
		actor.set_meta("at",at)
		others.append(actor)

# Every other one walks round and round, as fast as people walk.
func walk(t: int,tick: int,from: Vector2):
	if t%Shared.LOOK==0:
		Shared.look_about(others,from)
	for i in others.size():
		if t%3==0:
			var wide := .7+i%5*.5
			var turn: float = t*DT*3.2/wide+i
			others[i].receive(row_of(i,others[i].get_meta("at")+(Vector2.from_angle(turn)*wide if i%2 else Vector2.ZERO),Vector2.from_angle(turn+PI/2 if i%2 else float(i))),tick)
		others[i].animate(scene,DT)

# For whoever wants to walk among them (Crowd Kettlewick.command): until the window
# is closed, with the frame rate on the screen as with F3. Nothing is saved.
var staying := false
var steps := -1
func _physics_process(_dt: float):
	if staying:
		steps += 1
		walk(steps,1000000+steps,scene.motion.point)
	return false

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 20:
		await process_frame
	var middle: Vector2 = scene.motion.point
	if "stay" in OS.get_cmdline_user_args():
		gather(counts[-1],middle)
		scene.debug = true
		staying = true
		if out:
			for i in 12:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out+"/stay.png")
			quit()
		return
	scene.set_physics_process(false)
	for count in counts:
		gather(count,middle)
		for t in 40:
			walk(t,count*1000+t,middle)
			if t>34:
				await RenderingServer.frame_post_draw
		var seen: int = others.filter(func(o): return o.visible and scene.camera.is_position_in_frustum(o.position+Vector3.UP)).size()
		print("%d others, %d on the screen: %d draw calls, %d thousand triangles, %d things" % [count,seen,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000,Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
		if out:
			root.get_texture().get_image().save_png("%s/crowd%d.png" % [out,count])
	quit()
