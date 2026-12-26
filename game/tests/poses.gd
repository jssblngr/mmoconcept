extends SceneTree
# The step moves people and creatures, the picture poses them (coast.gd pose_everybody).
# With a step to a picture that has to be what it always was. With several, as when a
# computer falls behind, everybody has to be in the same place, and stand there as nearly
# the same as makes no difference, for one pose instead of many.
#   godot --headless --path game -s tests/poses.gd

const DT := 1.0/60
const Companion = preload("res://companion.gd")
const Beast = preload("res://beast.gd")
const Guise = preload("res://guise.gd")
const Pose = preload("res://pose.gd")
const Fauna = preload("res://tests/fauna_art.gd")

var failures := 0
var scene

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		print("FAIL: ",what)

func _initialize():
	run.call_deferred()

func run():
	creatures()
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 5:
		await process_frame
	if scene.voyage:
		scene.disembark()
		scene.motion.storey = 0
	scene.set_physics_process(false)
	people()
	await falling_behind()
	print("Pose failures ",failures)
	quit(1 if failures else 0)

# How far apart two of the same kind hold the same joint, at most, and how far apart
# the loose cloth of theirs hangs, which swings a little differently every time.
func apart(a: Skeleton3D,b: Skeleton3D) -> Vector2:
	var most := Vector2.ZERO
	for i in a.get_bone_count():
		var d := a.get_bone_global_pose(i).origin.distance_to(b.get_bone_global_pose(i).origin)
		var cloth: bool = LOOSE.any(func(n): return a.get_bone_name(i).begins_with(n))
		most = most.max(Vector2(0,d) if cloth else Vector2(d,0))
	return most
const LOOSE := ["Cloak","Cape","Mantle","Hood"]

# ------------------------------------------------------------------ creatures

# It stands, sets off, runs round in a ring, and stands again.
func go(s,t: int):
	s.clock += DT
	if s.definition.shape=="grafted":
		# Down a trunk first (grafted.gd).
		s.pose = Pose.CLIMB if t<300 else Pose.EASY
		t -= 240
	if t>=60 and t<240:
		s.facing = Vector2.from_angle((t-60)*.02)
		s.point += s.facing*DT*3.6

func a_(shape: String) -> Dictionary:
	return {"shape":shape,"id":"","tint":Color.WHITE,"scale":1.0,"habit":"roamer","name":shape}

func creatures():
	for kind in ["hound","rodent","heron","weaver","seal","wisp","grafted"]:
		var land := Fauna.Slope.new()
		for many in [1,2,4,8]:
			var pair := []
			for i in 2:
				var s := Fauna.State.new()
				s.definition = a_(kind)
				s.facing = Vector2.RIGHT
				var b := Beast.new()
				root.add_child(b)
				b.build(s.definition)
				b.seed_ = 2.0        # each has its own fidgets otherwise
				pair.append([b,s])
			var worst := 0.0
			var turned := 0.0
			var high := 0.0
			var climbs: bool = kind=="grafted"
			for t in 600 if climbs else 360:
				for one in pair:
					go(one[1],t)
				pair[0][0].show_state(pair[0][1],land,DT)
				pair[1][0].move(pair[1][1],land,DT)
				check(climbs or pair[0][0].position.is_equal_approx(pair[1][0].position),"%s, %d steps to a picture: the same place at %d" % [kind,many,t])
				if t%many==many-1:
					pair[1][0].take_shape(land)
					check(pair[0][0].position.distance_to(pair[1][0].position)<=(.4 if climbs and many>1 else .0001),"%s, %d steps to a picture: as high up at %d" % [kind,many,t])
					high = maxf(high,pair[1][0].position.y)
					if climbs and t in [many-1,311]:
						# The first picture of it on the trunk counts no steps, so its hands set out
						# from elsewhere in the stride; setting off on the ground adds a little. Lined
						# up here, after which they must stay so.
						check(absf(pair[0][0].stride-pair[1][0].stride)<.5,"%s, %d steps to a picture: less than half a stride behind" % [kind,many])
						pair[1][0].stride = pair[0][0].stride
						continue
					if pair[0][0].skeleton:
						worst = maxf(worst,apart(pair[0][0].skeleton,pair[1][0].skeleton).x/pair[0][0].size)
					turned = maxf(turned,absf(angle_difference(pair[0][0].rotation.y,pair[1][0].rotation.y)))
			print("%-7s %d steps to a picture: joints within %.3f m, turned within %.1f degrees" % [kind,many,worst,rad_to_deg(turned)])
			check(high>5 if climbs else high<1,"%s: up a trunk, or on the ground: %.1f m" % [kind,high])
			if many==1:
				check(worst==0 and turned==0,"%s: a picture for every step is as it was" % kind)
			check(turned<.12 and worst<.2,"%s, %d steps to a picture: as good as the same" % [kind,many])
			for one in pair:
				one[0].free()
	# What the camera doesn't see waits, and has all its time behind it when it is seen.
	var s := Fauna.State.new()
	s.definition = a_("hound")
	var b := Beast.new()
	root.add_child(b)
	var land := Fauna.Slope.new()
	var away := [Plane(Vector3.RIGHT,-100)]
	for t in 30:
		b.move(s,land,DT)
		b.take_shape(land,away)
	check(b.moved and is_equal_approx(b.owed,.5),"out of sight nothing is worked out")
	b.take_shape(land,[Plane(Vector3.RIGHT,100)])
	check(not b.moved and b.owed==0,"and in sight all of it at once")
	b.free()

# --------------------------------------------------------------------- people

class Counted extends Companion:
	var poses := 0
	func pose(travel: Vector2,dt: float,state_,steer_body:=true):
		poses += 1
		super(travel,dt,state_,steer_body)

# As album.gd gives it: one in cloth and a cape, one in mail and a cloak.
func row_of(i: int,at: Vector2,facing: Vector2) -> Array:
	var body: String = ["human_f","dwarf_m"][i%2]
	if not guises.has(body):
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		guises[body] = Guise.chance(body,dice)
	var on: Array = [["fine_shirt","slate","hide","","","fern"],["mail_chest","mail_legs","mail_boots","mail_coif","mail_gloves","ember"]][i%2]
	return [at,Vector2.ZERO,facing,100,100,0,Vector2.RIGHT,0,false,on[5],on[3],0,-1,false,100.0,
		"Fighter",false,100.0,false,0,0.0,on[0],on[1],on[2],false,body,0,"","",
		false,-1.0,0,[],0,guises[body],false,[],0,0,false,1.0,true,false,on[4]]
var guises := {}

func figure(i: int,at: Vector2,lively: bool):
	var one := Counted.new()
	scene.add_child(one)
	one.setup("Bot%d" % i,row_of(i,at,Vector2.RIGHT))
	one.lively = lively
	return one

func people():
	var pointer := Vector2.ZERO
	for lively in [true,false]:
		for many in [1,2,4,8]:
			for i in 2:
				var at: Vector2 = scene.motion.resume(scene.motion.point+Vector2(2,1))
				var pair := [figure(i,at,lively),figure(i,at,lively)]
				var worst := Vector2.ZERO        # as they walk,
				var still := Vector2.ZERO        # and once they stand again
				var stride := 0.0
				var looks := 0
				var before := [0,0]
				for t in 240:
					if t==64:
						before = [pair[0].poses,pair[1].poses]
					if t%3==0:
						var turn := t*DT*2.0
						var walks := t<150
						var spot := at+(Vector2.from_angle(turn)*1.5 if walks else Vector2.from_angle(150*DT*2.0)*1.5)
						for one in pair:
							one.receive(row_of(i,spot,Vector2.from_angle(turn+PI/2)),1000+t)
					pair[0].animate(scene,DT)
					pair[1].move(scene,DT)
					check(pair[0].position.is_equal_approx(pair[1].position),"%d steps to a picture: in the same place at %d" % [many,t])
					if t%many==many-1:
						# As the game does: everybody in view of its camera, which is behind the traveller.
						pair[1].take_shape(scene,scene.camera.get_frustum(),pointer)
						looks += 1
						# A crowd is posed on the steps when it is their turn. Those that come out even.
						if not lively and t%6!=5:
							continue
						if t in range(30,150):
							worst = worst.max(apart(pair[0].skeleton,pair[1].skeleton))
							var behind := absf(pair[0].phase-pair[1].phase)
							stride = maxf(stride,minf(behind,1-behind))
						elif t>180:
							still = still.max(apart(pair[0].skeleton,pair[1].skeleton))
				var made := [pair[0].poses-before[0],pair[1].poses-before[1]]
				if i==0:
					print("%s, %d steps to a picture: joints within %.3f m, their cloth %.3f, %.0f%% of a stride; standing %.3f and %.3f; %d poses for %d" % ["near by" if lively else "in a crowd",many,worst.x,worst.y,stride*100,still.x,still.y,made[1],made[0]])
				if many==1:
					check(worst==Vector2.ZERO and made[0]==made[1],"a picture for every step is as it was")
				# Setting off and stopping take a step or two more or less. From then on they
				# walk at the same pace, a little ahead or behind in their stride.
				check(stride<.12 and worst.x<.25 and worst.y<.3,"%d steps to a picture: walks as good as the same, not %s and %.2f of a stride" % [many,worst,stride])
				check(still.x<.05 and still.y<.1,"%d steps to a picture: and stands as good as the same, not %s" % [many,still])
				check(pair[1].poses<=looks and (many<3 or made[1]<=176/many),"never more than once a picture: %d" % made[1])
				for one in pair:
					one.free()

# ------------------------------------------------------- the game when it is slow

func falling_behind():
	var s = scene.fight.actors.filter(func(a): return a.definition.kind=="rat")[0]
	scene.fight.roster.list.assign([s])
	scene.motion.point = s.point+Vector2(3,0)
	scene.set_physics_process(true)
	for i in 10:
		await process_frame
	var most := 0
	var steps := Engine.get_physics_frames()
	var good := true
	for i in 12:
		OS.delay_msec(70)
		# Before anything of this picture, and after all the steps it took.
		await process_frame
		var model = scene.creatures.get(s.place)
		if not model:
			continue
		var some := Engine.get_physics_frames()-steps
		steps = Engine.get_physics_frames()
		most = maxi(most,some)
		good = good and is_equal_approx(model.owed,some*DT)
		await physics_frame
		good = good and model.owed==0
	check(most>=3,"it falls behind when it is held up: %d steps to a picture" % most)
	check(good,"and all of them go into one pose")
