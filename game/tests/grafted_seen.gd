extends SceneTree
# In the game itself, solo, through a night among the stones: whoever is up in the trees
# leaves no mark on the ground, and whoever isn't has a whole body where it stands.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 60 -s tests/grafted_seen.gd
const Shun = preload("res://shun.gd")
const Pose = preload("res://pose.gd")
var failures := 0
var said := {}
var scene
var steps := {"hidden":0,"shown":0,"up":0,"mown":0}

func _initialize():
	run.call_deferred()

func check(ok: bool,what: String,more:=""):
	if not ok:
		failures += 1
		if not said.has(what):
			said[what] = true
			print("FAIL ",what," ",more)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await physics_frame
	await after_the_show()
	scene.set_physics_process(false)
	scene.clock.running = false
	scene.clock.hour = 23.5
	scene.fight.invincible = true
	var at: Vector2 = scene.motion.map.dens.filter(func(d): return d.creature=="grafted")[0].at
	scene.arrive(at+Vector2(0,-6))
	scene.fight.populate()
	var B = scene.book
	if not B.bag.has("torch"):
		B.add("torch")
	# With a torch, without, by day, and once more.
	for part in [[40,true,23.5],[25,false,23.5],[4,false,12.0],[30,true,23.5]]:
		B.hold("torch","Left" if part[1] else "")
		scene.clock.hour = part[2]
		for i in part[0]*60:
			scene._physics_process(1/60.0)
			scene.pose_everybody()
			if scene.meadow:
				scene.meadow.lie_low(scene.motion.point)
			look(i)
			# Now and then one falls, so that its body is used again by another.
			if i%900==899:
				for s in scene.fight.roster.list:
					if Shun.is_one(s) and not s.unseen and not s.decoy and s.health>0 and s.mood in [Shun.GATHER,Shun.RUSH]:
						s.health = 0
						s.dead_time = 0.0
						Shun.fallen(scene.fight,s)      # and the others go up into the trees
						break
	check(steps.hidden>500 and steps.up>500,"some were up in the trees, and some about",str(steps))
	print("Grafted seen failures %d · %s" % [failures,steps])
	quit(1 if failures else 0)

# The look at them to its end, as a press comes: before the frame's own work (grafted_show.gd).
# Once the preview is over, nobody at the real stones may be left undrawn.
func after_the_show():
	scene.arrive(load("res://grafted_show.gd").HERE)
	for i in 30:
		await process_frame
	var presses := 0
	while presses<9:
		scene.look_at_them()
		presses += 1
		for i in 40:
			await process_frame
		if presses>4 and scene.wood_show==null:
			break
	check(scene.wood_show==null,"the preview comes to an end")
	var near: Array = scene.fight.waken([scene.motion.point])
	var gone: Array = near.filter(func(s): return s.hidden)
	check(near.any(func(s): return Shun.is_one(s)),"it ends at real stones")
	check(gone.is_empty(),"after the preview everybody is drawn again","%d of %d are not: %s" % [gone.size(),near.size(),gone.map(func(s): return s.definition.id)])

func look(i: int):
	var me: Vector2 = scene.motion.point
	for s in scene.fight.waken([me]):
		if not Shun.is_one(s) or s.health<=0:
			continue
		var model = scene.creatures.get(s.place)
		if s.unseen:
			steps.hidden += 1
			check(model==null,"nobody up in the trees is drawn")
			var parted: bool = scene.meadow!=null and Array(scene.meadow.look.get_shader_parameter("low")).any(func(v): return Vector2(v.x,-v.y).distance_to(s.point)<.01)
			steps.mown += int(parted)
			check(not parted,"nor parts the grass")
			continue
		if s.point.distance_to(me)>scene.SIGHT-1 or scene.stream.hides(s.point):
			continue
		steps.shown += 1
		check(model!=null and model.visible,"whoever is about is drawn",str([s.mood,s.pose]))
		if model==null:
			continue
		check(model.skin!=null and model.skin.visible and model.skin.is_visible_in_tree(),"with a body")
		var here: Vector3 = scene.land.at(s.point.x,s.point.y)
		check(model.global_position.distance_to(here)<7.5 and (s.pose in [Pose.CLIMB,Pose.MOUNT] or model.stood.distance_to(here)<.1),"where it stands",str([s.mood,s.pose,model.global_position-here]))
		check(model.size>.7 and model.scale.length()>.8,"as big as it is",str([model.size,model.scale]))
		for bone in model.skeleton.get_bone_count():
			var t: Transform3D = model.skeleton.get_bone_global_pose(bone)
			check(t.is_finite() and t.origin.length()<4.0,"in one piece",str([model.skeleton.get_bone_name(bone),t.origin,s.mood,s.pose]))
			check(t.basis.get_scale().length()>.2,"with nothing shrunk away",str([model.skeleton.get_bone_name(bone),t.basis.get_scale(),s.mood,s.pose]))
		steps.up += int(s.pose!=Pose.HIDE)
