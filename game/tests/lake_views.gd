# The animals of the Upper Lakes at play zoom, by Talon Bend, for review. Not pass or fail.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 \
#     -s tests/lake_views.gd -- out=/tmp/lake name=herd kind=caribou:12:4700,5985+caribou:12:4690,5990 at=4836,5870 hour=15.7 [zoom=18] [run=20] [shots=1] [every=.4]
# look=5018,5453 turns the picture to somewhere else, or look=0 to whichever animal is first, without the bars.
# pose=8 holds them in one pose (pose.gd).
# run: seconds they live before the picture. shots, every: more pictures, so many seconds apart.
extends SceneTree

const Encounter = preload("res://encounter.gd")
const Life = preload("res://lake_life.gd")
const Tests = preload("res://tests/lake_animals.gd")

var all := []
var held := -1

func _initialize():
	run.call_deferred()

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var say := {"out":"user://","name":"lake","kind":"caribou:12:4700,5985","at":"4836,5870","hour":"15.7","zoom":"18","run":"3","shots":"1","every":".5","walk":"0,0","look":"","pose":""}
	for arg in OS.get_cmdline_user_args():
		say[arg.get_slice("=",0)] = arg.get_slice("=",1)
	DirAccess.make_dir_recursive_absolute(say.out)
	Life._herds = [Life.herd_of("test",{"round":Tests.ROUND,"way":Tests.WAY,"leaves":15.0,"stays":1.2,"pace":1.5})]
	var scene: Node = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = false
	var place: PackedStringArray = say.at.split(",")
	var at := Vector2(float(place[0]),float(place[1]))
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(at)
	scene.stream.update(at,false)
	scene.clock.hour = float(say.hour)
	scene.clock.moon = 14.0
	scene.zoom = float(say.zoom)
	scene.set_physics_process(false)
	scene.fight.roster.hour = scene.clock.hour
	scene.fight.only([])
	all = []
	held = int(say.pose) if say.pose else -1
	for word in say.kind.split("+"):
		var part: PackedStringArray = word.split(":")
		var spot: PackedStringArray = part[2].split(",")
		var kind: String = part[0]
		var form := 0
		if kind=="caribou_bull":
			kind = "caribou"
			form = 1
		all.append_array(Tests.settle(scene.fight,kind,[[Vector2(float(spot[0]),float(spot[1])),int(part[1])]],form))
	scene.refresh()
	scene.sync_view()
	scene.vista.update(at,10.0)
	scene.vista.update(at,10.0)
	var walk: PackedStringArray = say.walk.split(",")
	var steps := int(float(say.run)*60)
	for i in steps:
		live(scene,at)
		if i%30==0 or i>steps-90:
			await process_frame
	RenderingServer.render_loop_enabled = true
	for n in int(say.shots):
		if n:
			for i in int(float(say.every)*60):
				at += Vector2(float(walk[0]),float(walk[1]))/60
				live(scene,at,Vector2(float(walk[0]),float(walk[1])))
		if say.look:
			scene.set_process(false)
			scene.hud.hide()
			scene.hint.hide()
			var there: Vector2 = all[0].point if say.look=="0" else Vector2(float(say.look.get_slice(",",0)),float(say.look.get_slice(",",1)))
			scene.place_camera(scene.land.at(there.x,there.y))
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(say.out.path_join("%s%s.png" % [say.name,"" if say.shots=="1" else str(n)]))
	print("Rendered %s · %s" % [say.name,all.slice(0,6).map(func(s): return "%s %d/%d (%.1f,%.1f)" % [s.definition.id,s.mood,s.pose,s.point.x-at.x,s.point.y-at.y])])
	quit(0)

func live(scene,at: Vector2,velocity:=Vector2.ZERO):
	scene.motion.point = at
	scene.motion.velocity = velocity
	scene.fight.player.health = scene.fight.player.vitality
	scene.fight.contact(Vector2.ZERO,1.0/60,true)
	scene.motion.point = at
	scene.fight.roster.clock += 1.0/60
	scene.clock.hour = fposmod(scene.clock.hour+1.0/60/Life.HOUR,24.0)
	scene.fight.roster.hour = scene.clock.hour
	if held>=0:
		for s in all:
			s.pose = held
	scene.show_creatures(1.0/60)
	scene.pose_everybody()
	scene.sync_view()
