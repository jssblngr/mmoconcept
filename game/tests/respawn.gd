# It fills the whole world once for every creature and case, which takes
# minutes. Run shares of it side by side: -- 0 4, -- 1 4, -- 2 4 and -- 3 4.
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
	var share := OS.get_cmdline_user_args()
	var part := int(share[0]) if share.size()==2 else 0
	var parts := int(share[1]) if share.size()==2 else 1
	fight.spawn_rng.seed = 98
	# Thirty rounds of every fortieth creature and its neighbours: the region
	# holds thousands since 0.48.
	for i in range(part,30,parts):
		fight.populate()
		var some: Array = range(i,fight.actors.size(),40).map(func(k): return fight.actors[k])
		for s in some:
			fight.settle(s)
			for k in s.near:
				fight.settle(fight.actors[k])
		for s in some:
			check(world.clear_spot(s.point),"walkable spawn")
			# Two steps of a 32-bit coordinate 14 km out, where the hive lies.
			check(s.point.distance_to(s.habitat)<=s.definition.spread+.002,"no habitat drift")
			for k in s.near:
				var other = fight.actors[k]
				if s!=other:
					check(s.point.distance_to(other.point)>=s.definition.radius+other.definition.radius,"spawn separation (%s %d and %s %d, %.2f apart)" % [s.definition.id,s.id,other.definition.id,other.id,s.point.distance_to(other.point)])
	check(fight.rng.state==rolls,"spawns do not consume combat rolls")
	# One of each kind and count of den.
	var kinds := {}
	for s in fight.actors:
		kinds.get_or_add("%s %d" % [s.definition.id,s.mates.size()],s.place)
	var each: Array = kinds.values()
	for index in range(part,each.size(),parts).map(func(k): return each[k]):
		var points := []
		for mode in ["camp","away","fallen"]:
			var test := Encounter.new(world)
			test.spawn_rng.seed = 400+index
			var actor = test.actors[index]
			# Neighbours who are up may stand on the spot first. Leave them out.
			test.settle(actor)
			# So may the rest of its den, once somebody's coming wakes them.
			for i in Array(actor.near)+Array(actor.mates):
				if i!=index:
					test.actors[i].health = 0
					test.actors[i].dead_time = -1e6
			world.point = world.START if mode=="away" else actor.den
			if mode=="fallen":
				test.player.health = 0
			actor.health = 0
			actor.dead_time = test.away_for(actor)-2*DT
			test.step(Vector2.ZERO,false,DT)
			check(actor.health==0,"no early return")
			test.step(Vector2.ZERO,false,DT)
			check(actor.health==actor.definition.health and actor.dead_time==0 and not actor.alert,"on-time return "+mode)
			check(actor.home==actor.point and actor.den==actor.point,"new home")
			# A stone lies where it always lay (shun.gd). The Bailiff has the one road to mind, and
			# a slantback the one hill it is the right shape for (tall_tales.gd).
			check(actor.definition.habit in ["shunner","bailiff","hillwalker"] or actor.point!=actor.habitat,"randomized position (%s)" % actor.definition.id)
			points.append(actor.point)
		check(points[0]==points[1] and points[1]==points[2],"same seed independent of player (%s, %s)" % [fight.actors[index].definition.id,points])
	print("Respawn failures ", failures)
	quit(failures)
