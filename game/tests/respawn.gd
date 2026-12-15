extends SceneTree

const Encounter = preload("res://encounter.gd")
const DT := 1./60
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var world = scene.motion
	var fight = scene.fight
	var rolls: int = fight.rng.state
	fight.spawn_rng.seed = 98
	for i in 128:
		fight.populate()
		for s in fight.actors:
			check(world.clear_spot(s.point),"walkable spawn")
			check(s.point.distance_to(s.habitat)<=s.definition.spread+.0001,"no habitat drift")
			for other in fight.actors:
				if s!=other:
					check(s.point.distance_to(other.point)>=s.definition.radius+other.definition.radius,"spawn separation")
	check(fight.rng.state==rolls,"spawns do not consume combat rolls")
	for index in fight.actors.size():
		var points := []
		for mode in ["camp","away","fallen"]:
			var test := Encounter.new(world)
			test.spawn_rng.seed = 400+index
			var actor = test.actors[index]
			world.point = world.START if mode=="away" else actor.den
			if mode=="fallen":
				test.player.health = 0
			actor.health = 0
			actor.dead_time = actor.definition.respawn-2*DT
			test.step(Vector2.ZERO,false,DT)
			check(actor.health==0,"no early return")
			test.step(Vector2.ZERO,false,DT)
			check(actor.health==actor.definition.health and actor.dead_time==0 and not actor.alert,"on-time return "+mode)
			check(actor.home==actor.point and actor.den==actor.point,"new home")
			check(actor.point!=actor.habitat,"randomized position")
			points.append(actor.point)
		check(points[0]==points[1] and points[1]==points[2],"same seed independent of player")
	print("Respawn failures ", failures)
	quit(failures)
