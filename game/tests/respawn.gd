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
	var widest: float = fight.actors.reduce(func(w,s): return maxf(w,s.definition.radius),0.0)*2
	for i in (128 if part==0 else 1):
		fight.populate()
		# Only creatures in neighbouring squares can touch (653 of them, 0.49).
		var squares := {}
		for s in fight.actors:
			var key := Vector2i((s.point/widest).floor())
			if not squares.has(key):
				squares[key] = []
			squares[key].append(s)
		for s in fight.actors:
			check(world.clear_spot(s.point),"walkable spawn")
			# Two steps of a 32-bit coordinate 14 km out, where the hive lies.
			check(s.point.distance_to(s.habitat)<=s.definition.spread+.002,"no habitat drift")
			var key := Vector2i((s.point/widest).floor())
			for x in 3:
				for y in 3:
					for other in squares.get(key+Vector2i(x-1,y-1),[]):
						if s!=other:
							check(s.point.distance_to(other.point)>=s.definition.radius+other.definition.radius,"spawn separation")
	check(fight.rng.state==rolls,"spawns do not consume combat rolls")
	for index in range(part,fight.actors.size(),parts):
		var points := []
		for mode in ["camp","away","fallen"]:
			var test := Encounter.new(world)
			test.spawn_rng.seed = 400+index
			var actor = test.actors[index]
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
			check(actor.point!=actor.habitat,"randomized position")
			points.append(actor.point)
		check(points[0]==points[1] and points[1]==points[2],"same seed independent of player")
	print("Respawn failures ", failures)
	quit(failures)
