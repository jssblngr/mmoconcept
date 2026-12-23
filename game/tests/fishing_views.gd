# Pictures of fishing as it is really played (docs/crafting/fishing.md): the
# solo game with a simulated angler's hand on the mouse, so what is seen is
# what the rules said. Needs a display:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 -s tests/fishing_views.gd
# out=folder, only=film,film, moments=7_run,8_turned, far=east,north. Not a pass/fail suite.
extends SceneTree

const Bench = preload("res://tests/making/bench.gd")
const Anglers = preload("res://tests/making/anglers.gd")
const Content = preload("res://content.gd")
const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")
const Hands = preload("res://making/hands.gd")

# name, kind, where, hour, view, zoom, the pictures: each a moment to wait for.
var films := {
	"mackerel":["mackerel","west_water",Vector2(1315,3944),6.8,1,18.0],
	"pollock":["pollock","west_water",Vector2(1300,3926.6),14.5,1,18.0],
	"flounder":["flounder","west_water",Vector2(1315,3946),11.5,0,18.0],
	"trout":["trout","aroo_rocks",Vector2(2015.2,3764),15.0,0,18.0],
	"eel":["eel","aroo_rocks",Vector2(2015.2,3760),22.5,1,18.0],
	"chub":["chub","aroo_rocks",Vector2(2015.2,3757),9.0,1,18.0],
	"old":["old","west_water",Vector2(1289,3926),16.2,1,18.0],
	"night":["pollock","west_water",Vector2(1300,3926.6),2.5,0,18.0],
}
var MOMENTS := {
	"1_aim":func(l,_f): return l.phase==Fishing.READY and l.clock>.7,
	"2_wait":func(l,_f): return l.phase==Fishing.WAITING and l.fish and l.fish.state==Fish.CURIOUS and l.spot.distance_to(l.fish.spot)<2.2,
	"3_tease":func(l,_f): return l.phase==Fishing.WAITING and l.fish and l.fish.state==Fish.TAKING and l.dips+l.rocks>0,
	"4_take":func(l,_f): return l.phase==Fishing.WAITING and l.open>0 and l.fish.state==Fish.TAKING,
	"5_thief":func(l,_f): return l.phase==Fishing.FIGHT and l.word==Fishing.THIEF,
	"5_on":func(l,_f): return l.phase==Fishing.FIGHT and l.clock>.25,
	"6_gather":func(l,_f): return l.phase==Fishing.FIGHT and l.fish.mode==Fish.GATHER and l.fish.clock<.35,
	"7_run":func(l,_f): return l.phase==Fishing.FIGHT and l.fish.mode==Fish.RUN and l.fish.clock>.1 and l.fish.turned>.2 and l.clock>3,
	"8_turned":func(l,_f): return l.phase==Fishing.FIGHT and l.turned>.9 and l.turned<1.15,
	"8_leap":func(l,_f): return l.phase==Fishing.FIGHT and l.fish.mode==Fish.LEAP and l.fish.clock<.55,
	"8_bottom":func(l,_f): return l.phase==Fishing.FIGHT and l.fish.mode==Fish.STUCK,
	"9_beaten":func(l,_f): return l.phase==Fishing.FIGHT and l.fish.mode==Fish.SPENT and l.clock>4,
	"9_landed":func(l,_f): return l.phase==Fishing.HOLDING and l.clock>1.2,
}
var folder := "user://"
var far := Vector2.ZERO      # far=east,north looks on from that many metres away
var scene
var after := {"3_tease":6,"4_take":16,"5_on":0,"8_turned":0}

func _initialize():
	run.call_deferred()

func run():
	var only := []
	var style := "careful"
	var moments := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")+"/"
		elif arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
		elif arg.begins_with("far="):
			far = Vector2(float(arg.get_slice("=",1).get_slice(",",0)),float(arg.get_slice(",",1)))
		elif arg.begins_with("style="):
			style = arg.trim_prefix("style=")
		elif arg.begins_with("moments="):
			moments = arg.trim_prefix("moments=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	for name in films:
		if only.is_empty() or name in only:
			await film(name,films[name],style,moments)
	quit()

func film(name: String,shot: Array,style: String,moments: Array):
	var block: Dictionary = Content.data("making").kinds.fishing.duplicate(true)
	for w in block.works.values():
		w.tuning.stock = w.tuning.stock.filter(func(r): return r.kind==shot[0] or shot[0]=="old" and r.kind=="mackerel")
		for r in w.tuning.stock:
			r.always = r.n
	Hands.KINDS = {"fishing":block}
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	for i in 3:
		await process_frame
	scene.book.visits.append(Fishing.ROD)
	scene.motion.storey = 0
	scene.motion.point = shot[2]
	scene.motion.ensure_at(shot[2])
	scene.stream.update(shot[2],false)
	scene.clock.running = false
	scene.clock.hour = shot[3]
	scene.clock.moon = 14.0
	scene.view_index = shot[4]
	scene.zoom = shot[5]
	scene.age = 60
	scene.vista.update(shot[2],10.0)
	var w = scene.making.works[shot[1]]
	w.rng.seed = 11
	var who := Anglers.new(style,shot[1],w.at,5)
	var river: bool = shot[1]=="aroo_rocks"
	who.still_water = not river
	who.sea = Vector2.RIGHT if river else (Vector2.DOWN if shot[0]=="pollock" else Vector2.LEFT)
	if shot[0] in ["pollock","old"]:
		who.ashore = Vector2(1321,3928)
	if shot[0]=="old":
		# A mackerel already on, close to where the old one lies.
		for i in 200:
			scene.steps += 1
			scene.making.settle(scene.steps)
			scene.make(Vector2.ZERO)
			scene.present(Vector2.ZERO,1.0/60)
		scene.making.ask("","west_water","begin")
		var line = w.lines.values()[0]
		var small = w.shoal.filter(func(f): return f.kind=="mackerel")[0]
		small.arrive(Vector2(1282.5,3930),Vector2(1282.5,3930))
		small.state = Fish.TAKING
		w.hooked(line,small)
	var wanted := MOMENTS.keys().filter(func(m): return moments.is_empty() or m in moments)
	var due := {}
	var heading := Vector2.ZERO
	for i in 60*150:
		scene.steps += 1
		scene.making.settle(scene.steps)
		scene.fight.step(heading,scene.following,1.0/60)
		scene.motion.carry(scene.making.tow("")/60)
		scene.make(heading)
		scene.present(Vector2.ZERO if not scene.following else scene.motion.velocity/60,1.0/60)
		var stage = scene.stage
		var view = stage.views[stage.about][0] if stage.views.has(stage.about) else null
		var sees := {"at_it":stage.at_it,"id":stage.id(),"time":i/60.0,"mine":stage.mine.back()[1] if stage.mine else [],
			"shown":view.latest if view else [],"words":stage.words,"balance":scene.fight.player.balance,"point":scene.motion.point}
		var answer: Array = who.mind(sees)
		heading = answer[0]
		scene.following = answer[1]
		if answer[2]:
			scene.work("press" if stage.at_it else "begin")
		var lines: Array = w.lines.values()
		if lines:
			for m in wanted:
				if not due.has(m) and MOMENTS[m].call(lines[0],0):
					due[m] = i+after.get(m,2)+8
				if due.get(m,-1)==i:
					await take("%s_%s" % [name,m],heading)
			if wanted.all(func(m): return due.get(m,INF)<i) or due.get("9_landed",INF)<i:
				break
	scene.queue_free()
	await process_frame

func take(name: String,heading: Vector2):
	# Put the pointer where this hand is, for the ring that shows the cast.
	var size := Vector2(root.size)
	var turned: Vector2 = heading.rotated(-deg_to_rad(scene.VIEWS[scene.view_index]))
	var off := Vector2(turned.x,-turned.y*sin(deg_to_rad(scene.motion.PITCH))).normalized()*(.027+.21*heading.length())*size.y
	Input.warp_mouse(size*.5+off)
	scene.hint.hide()
	scene.hud.visible = true
	if far!=Vector2.ZERO:
		# As somebody that far off would see it.
		scene.set_process(false)
		scene.zoom = 22
		scene.hud.visible = false
		scene.dock.visible = false
		scene.action.visible = false
		scene.place_camera(scene.hero.position+Vector3(far.x,0,-far.y))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder+name+".jpg",.9)
	scene.set_process(true)
	print(name,"  draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
