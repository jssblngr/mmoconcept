extends SceneTree
# Stores how somebody sits down on the ground, on their own bones, as an animation any AnimationPlayer can play. Made for
# Tibb, at the creator's word, for whoever builds emotes. From game:
#   godot --headless -s ../tools/looks/sit_pose.gd -- child_m
# It is sitting.gd as the game has it, without the cup and on a breath held still, written to art/painted/<body>_sit.tres:
# a clip called "Sit", from standing to seated, whose last moment is the pose. sitting.gd is reckoned for a tall figure, and
# a child's legs are short for him: so here his seat comes down to the ground, and each leg finds the ground by itself, in
# every frame. Run it again if sitting.gd or the figure changes.
const LONG := 1.6
const RATE := 30.0
const SOFT := .012        # how far a seat sinks into its own cloth and the grass
const CALM := 3.0         # sitting.gd moves the arm with the cup only at the start of each nine seconds

const Sitting = preload("res://voyage/manners.gd")

func _init():
	go()

func go():
	await process_frame
	var body: String = OS.get_cmdline_user_args()[0]
	var actor = load("res://traveler.gd").new()
	var look = load("res://content.gd").data("residents").tibb.look
	if look.body==body:
		actor.play(look)
	else:
		actor.set_body(body)
	root.add_child(actor)
	actor.dress("","","npc")
	var bones: Skeleton3D = actor.skeleton
	var still = load("res://player.gd").new()
	var rest = load("res://sitting.gd").new()
	var clip := Animation.new()
	clip.resource_name = "Sit"
	clip.length = LONG
	var hips := bones.find_bone("Hips")
	var tracks := {}
	for b in bones.get_bone_count():
		if bones.get_bone_name(b).begins_with("Drape") or bones.get_bone_name(b).begins_with("Mantle"):
			continue          # a cape is live cloth, and comes down by itself
		tracks[b] = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tracks[b],"Traveler/Skeleton3D:"+bones.get_bone_name(b))
	var seat := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(seat,"Traveler/Skeleton3D:Hips")
	var under := {"seat": Under.new(bones,["Hips","Thigh"]), "L": Under.new(bones,["BootL"]), "R": Under.new(bones,["BootR"]), "hands": Under.new(bones,["Hand","Thumb","Index","Middle","Ring","Little"])}
	var frames := []
	for frame in int(LONG*RATE)+1:
		actor.time = .4
		if frame==1:
			rest.begin(actor)
			rest.give(actor,"",1.0)
		rest.time = CALM
		actor.pose(Vector2.ZERO,1.0/RATE if frame else 0.0001,still,false)
		var now := {}
		for b in tracks:
			now[b] = bones.get_bone_pose_rotation(b)
		frames.append([bones.get_bone_pose_position(hips),now])
	# He is as he ends up now: how far his seat is from the ground.
	var off: float = under.seat.low(bones)+SOFT
	var top: float = frames[0][0].y
	var end: float = frames[-1][0].y
	var worst := 0.0
	var last := {"L":0.0,"R":0.0}
	for frame in frames.size():
		var spot: Vector3 = frames[frame][0]
		spot.y -= off*inverse_lerp(top,end,spot.y)
		bones.set_bone_pose_position(hips,spot)
		for b in tracks:
			bones.set_bone_pose_rotation(b,frames[frame][1][b])
		for side in ["L","R"]:
			var thigh := bones.find_bone("Thigh"+side)
			var boot := bones.find_bone("Boot"+side)
			var was := [bones.get_bone_pose_rotation(thigh),bones.get_bone_pose_rotation(boot)]
			var bend := func(turn: float) -> float:
				bones.set_bone_pose_rotation(thigh,was[0])
				bones.set_bone_pose_rotation(boot,was[1])
				Sitting.swing(bones,thigh,Quaternion(Vector3.RIGHT,turn))
				Sitting.swing(bones,boot,Quaternion(Vector3.RIGHT,-turn))
				return absf(under[side].low(bones))
			# Near standing a leg may meet the ground in two ways. It keeps to the one nearest where it just was.
			var from: float = last[side]
			for step in [.04,.01,.0025,.0006]:
				var best := from
				var least := INF
				for i in range(-8,9):
					var miss: float = bend.call(from+i*step)+.02*absf(from+i*step-last[side])
					if miss<least:
						least = miss
						best = from+i*step
				from = best
			bend.call(from)
			last[side] = from
			worst = maxf(worst,absf(under[side].low(bones)))
		clip.position_track_insert_key(seat,frame/RATE,spot)
		for b in tracks:
			clip.rotation_track_insert_key(tracks[b],frame/RATE,bones.get_bone_pose_rotation(b))
	print("seat moved %.0f mm, boots within %.1f mm of the ground all the way, hands end %.0f mm above it" % [-off*1000,worst*1000,under.hands.low(bones)*1000])
	var path := "res://art/painted/%s_sit.tres" % body
	ResourceSaver.save(clip,path)
	print("%s: %d bones, hips end at %.3f m" % [path,tracks.size(),bones.get_bone_pose_position(hips).y])
	actor.free()
	quit()

# The part of the figure that these bones carry, and how low its lowest place is.
class Under:
	var parts := []

	func _init(bones: Skeleton3D,which: Array):
		var figure: MeshInstance3D = bones.get_node("Outfit")
		var arrays := figure.mesh.surface_get_arrays(0)
		var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var each: int = arrays[Mesh.ARRAY_BONES].size()/places.size()
		for v in places.size():
			var mine := 0.0
			var by := []
			for k in each:
				var share: float = arrays[Mesh.ARRAY_WEIGHTS][v*each+k]
				if share<=0:
					continue
				var bind: int = arrays[Mesh.ARRAY_BONES][v*each+k]
				var name: String = figure.skin.get_bind_name(bind)
				if which.any(func(w): return name.begins_with(w)):
					mine += share
				by.append([bones.find_bone(name),figure.skin.get_bind_pose(bind)*places[v],share])
			if mine>.8 and v%2==0:
				parts.append(by)

	func low(bones: Skeleton3D) -> float:
		var out := INF
		for by in parts:
			var y := 0.0
			for one in by:
				y += (bones.get_bone_global_pose(one[0])*one[1]).y*one[2]
			out = minf(out,y)
		return out
