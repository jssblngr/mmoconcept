# What the loggers tell of, for looking at: each doing what it does, by the game's own
# rules, from the play camera. Not a pass/fail suite.
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --rendering-driver opengl3 \
#     -s tests/tall_tales_views.gd -- out=/tmp/tales slantback
extends SceneTree

const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Pose = preload("res://pose.gd")
const Tales = preload("res://tall_tales.gd")
const DT := 1.0/60
var scene
var out := "user://"

func _initialize():
	run.call_deferred()

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	RenderingServer.render_loop_enabled = false
	for i in 12:
		await process_frame
	scene.set_physics_process(false)
	for node in [scene.hud,scene.hint,scene.info]:
		node.hide()
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			out = word.trim_prefix("out=")
			DirAccess.make_dir_recursive_absolute(out)
		else:
			await call(word)
	quit()

# Only these, and whoever plays stands there.
func stage(at: Vector2,hour: float,torch: bool,zoom:=18.0):
	scene.motion.point = at
	scene.motion.velocity = Vector2.ZERO
	scene.motion.ensure_at(at)
	scene.stream.update(at,false)
	scene.clock.hour = hour
	scene.fight.roster.hour = hour
	scene.zoom = zoom
	scene.book.worn.Left = "torch" if torch else ""
	scene.refresh()
	for s in scene.fight.actors:
		s.health = 0
		s.dead_time = -1e9

# The same place with whoever is there, at another hour.
func stage_only(at: Vector2,hour: float,torch: bool,zoom: float):
	scene.motion.point = at
	scene.clock.hour = hour
	scene.fight.roster.hour = hour
	scene.zoom = zoom
	scene.book.worn.Left = "torch" if torch else ""
	scene.refresh()

func put(id: String,den: Vector2,at: Vector2):
	var form: Dictionary = Encounter.FORMS[id]
	var s := Encounter.Creature.new(form,den)
	s.forms = [form]
	s.health = form.health
	s.felt = s.health
	s.id = 4000+scene.fight.actors.size()*37
	s.mates = PackedInt32Array([scene.fight.actors.size()])
	scene.fight.add(s)
	s.point = at
	return s

func live(seconds: float,heading:=Callable()):
	# Nothing is drawn while time passes. This goes by steps, not by frames, and must go if
	# anything here comes to use GPU particles.
	RenderingServer.render_loop_enabled = false
	for i in roundi(seconds/DT):
		scene.fight.player.health = scene.fight.player.vitality
		var before: Vector2 = scene.motion.point
		var way: Vector2 = heading.call() if heading.is_valid() else Vector2.ZERO
		scene.fight.roster.sight.look(scene.clock.hour,0.0,scene.fight.roster.clock,[[scene.motion.point,scene.fight.player.facing,scene.book.torch_gives(),false,0.0,0.0]])
		scene.fight.step(way,way!=Vector2.ZERO,DT)
		# Only the end of it is acted out for the picture.
		if i>=roundi(seconds/DT)-150:
			scene.present(scene.motion.point-before,DT)
		if i%20==0:
			await process_frame

func shoot(label: String):
	RenderingServer.render_loop_enabled = true
	for i in 3:
		scene.present(Vector2.ZERO,DT)
		scene.sync_view()
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label+".png"))

func slantback():
	# The side of a hill on the North Moor, and the top of it as it sees it.
	var side := Vector2(2004,6708)
	var top := side+Vector2(.6,.8)*16
	stage(side+Vector2(-2.6,-3.4),14.0,false,11.0)
	var s = put("slantback",top,side+Vector2(-1.4,.9))
	s.facing = Tales.way(scene.fight,s)
	scene.fight.player.facing = Vector2(.6,.8)
	await live(1.6)
	await shoot("slantback-round")
	s.point = side-Vector2(.6,.8)*.9+Vector2(1.0,-.75)
	s.health = 25
	s.felt = 26
	s.mood = Tales.ROUND
	await live(1.3)
	await shoot("slantback-totters")
	await live(2.2)
	await shoot("slantback-down")

func moth():
	var at := Vector2(5720,3908)
	stage(Vector2(5715.4,3905.2),12.0,false,9.0)
	for i in 6:
		put("candle_moth",Vector2(5714.6,3907.3)+Vector2.from_angle(i*1.3)*.6,at+Vector2.from_angle(i*1.1)*6)
	await live(9.0)
	await shoot("moth-asleep")
	stage_only(at,23.5,true,8.0)
	await live(9.0)
	await shoot("moth-torch")
	scene.zoom = 18.0
	await live(.3)
	await shoot("moth-torch-18")

func sorry():
	var at := Vector2(5720,3908)
	stage(at,23.5,true,7.0)
	var s = put("sorry",at+Vector2(-1,3.4),at+Vector2(-1,3.4))
	scene.fight.player.facing = Vector2(.8,-.6)
	s.facing = Vector2(.5,-.8)
	await live(4.3)
	await shoot("sorry-weeps")
	await live(24.0)
	await shoot("sorry-sits")
	scene.zoom = 18.0
	await live(.3)
	await shoot("sorry-sits-18")
	scene.zoom = 9.0
	s.tale.gone = true
	await live(4.0)
	await shoot("sorry-gone")

const DOWNS := Vector2(2620,6830)
func bailiff():
	var at := DOWNS
	stage(at,10.0,false,11.0)
	preload("res://named.gd").CREATURES.bailiff.road = PackedVector2Array([at+Vector2(-30,4),at+Vector2(60,4)])
	var s = put("bailiff",at,at+Vector2(-8,4))
	s.facing = Vector2.RIGHT
	s.tale.t = 22.0/s.definition.patrol_speed
	await live(3.0)
	await shoot("bailiff-walks")
	s.mood = Tales.PICKS
	s.since = 0
	await live(1.6)
	await shoot("bailiff-picks")
