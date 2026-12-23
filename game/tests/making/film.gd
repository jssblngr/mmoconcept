# Films a work played by a simulated player in the real game, through the real
# cursor and the E key, with its sounds (docs/crafting/hands.md). Use it with
# tools/film.sh. A still never shows a flash, a stutter or a line of text that
# runs out of its box. Not a pass/fail suite.
#
#   sh tools/film.sh /tmp/forge.avi work=yard_anvil mind=smiths way=careful seconds=50
#
# mind is a script in tests/making whose _init takes (way, seed, tuning) and
# whose act(sees) answers as on the bench, and may have prepare(scene, asked). hour, view and seed are optional.
extends SceneTree

const Motion = preload("res://motion.gd")
const Hands = preload("res://making/hands.gd")
var asked := {"way":"careful","seconds":"45","seed":"7"}

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			asked[arg.get_slice("=",0)] = arg.get_slice("=",1)
	run.call_deferred()

func run():
	preload("res://audio/soundscape.gd").force = true
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 4:
		await physics_frame
	scene.visit(asked.work)
	if asked.has("hour"):
		scene.clock.hour = float(asked.hour)
	if asked.has("view"):
		scene.view_index = int(asked.view)
	var here: Array = Hands.listed().filter(func(p): return p.id==asked.work)
	if here.is_empty():
		printerr("There is no work \"%s\". There are: %s" % [asked.work,", ".join(Hands.listed().map(func(p): return p.id))])
		quit(2)
		return
	var mind = load(asked.mind if "/" in asked.mind else "res://tests/making/%s.gd" % asked.mind).new(asked.way,int(asked.seed),here[0].tuning)
	# A player may want something set out first: a rod, a place to stand.
	if mind.has_method("prepare"):
		mind.prepare(scene,asked)
	var time := 0.0
	var down := false
	while time<float(asked.seconds):
		await physics_frame
		time += 1.0/60
		var stage = scene.stage
		var works := {}
		for place in stage.views:
			works[stage.places[place].id] = stage.views[place][0].latest
		if time<2:
			continue
		var act: Array = mind.act({"at_it":stage.at_it,"id":stage.id(),"words":stage.words,"time":time,
			"works":works,"shown":works.get(stage.id(),[]),"mine":stage.mine[-1][1] if stage.mine else [],
			"point":scene.motion.point,"balance":scene.fight.player.balance,"health":scene.fight.player.health})
		# The cursor that steers this way: motion.gd steer, backwards.
		var size: Vector2 = root.get_visible_rect().size
		var way: Vector2 = act[0].rotated(-deg_to_rad(scene.VIEWS[scene.view_index]))
		var off := Vector2(way.x,-way.y*sin(deg_to_rad(Motion.PITCH))).normalized()*(way.length()*.21+.027)*size.y
		root.warp_mouse(size*.5+off)
		scene.following = act[1]
		if down or act[2]:
			var key := InputEventKey.new()
			key.keycode = KEY_E
			key.physical_keycode = KEY_E
			key.pressed = act[2] and not down
			down = key.pressed
			Input.parse_input_event(key)
	quit()
