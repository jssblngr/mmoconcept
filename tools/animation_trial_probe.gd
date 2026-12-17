# Animation library trial: measurements through the game's own animation driver.
# See docs/animation-trial.md. Runs in a scratch copy of game/ prepared by
# tools/animation_trial.sh (its traveler.gd gains a one-line stride override):
#   godot --headless --path <copy> -s tests/animation_trial_probe.gd -- <trial dir>
# The trial dir holds trial_<body>.glb and measure.json from tools/animation_trial.py.
# Foot checks repeat tests/traveler.gd: a planted boot should pass under the body
# at the speed of travel, and the swing should wind up right and cross left.
extends SceneTree

const DT := 1.0/60
const Traveler = preload("res://traveler.gd")
const Player = preload("res://player.gd")
const Character = preload("res://character.gd")
var report := {}

func _initialize():
	run.call_deferred()

static func load_trial(path: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("cannot read "+path)
		return {}
	var scene := doc.generate_scene(state)
	var player: AnimationPlayer = scene.find_child("AnimationPlayer",true,false)
	var clips := {}
	for n in player.get_animation_list():
		clips[n] = player.get_animation(n)
	return {"clips":clips,"skeleton":scene.find_child("Skeleton3D",true,false),"scene":scene}

# Give one actor its own copy of the clip library with some clips replaced.
static func use(actor, clips: Dictionary):
	var lib: AnimationLibrary = actor.player.get_animation_library("").duplicate()
	for name in clips:
		var clip: Animation = clips[name].duplicate()
		if lib.has_animation(name):
			clip.loop_mode = lib.get_animation(name).loop_mode
			lib.remove_animation(name)
		lib.add_animation(name,clip)
	actor.player.remove_animation_library("")
	actor.player.add_animation_library("",lib)
	var path: NodePath = actor.tree.anim_player
	actor.tree.anim_player = NodePath()
	actor.tree.anim_player = path

func feet(actor, speed: float) -> Dictionary:
	var state := Player.new()
	var rig: Skeleton3D = actor.skeleton
	var size: float = Character.STATURE[Character.RIGS[actor.body]]
	var foot := rig.find_bone("BootL")
	var ankle_height := rig.get_bone_global_rest(foot).origin.y
	var stance := rig.get_bone_global_rest(foot).origin.x
	actor.pose(Vector2.ZERO,0,state)
	var previous_z := 0.0
	var drift := 0.0
	var contacts := 0
	var low := INF
	var high := -INF
	var lateral := 0.0
	var planted := []
	var slide := []
	for tick in 630:
		actor.pose(Vector2.DOWN*speed*DT,DT,state)
		var boot := rig.get_bone_global_pose(foot)
		var sole: Vector3 = actor.model.transform*(boot*Vector3(0,-ankle_height,0))
		var pace := (sole.z-previous_z)/DT
		previous_z = sole.z
		if tick < 30:
			continue
		if absf(sole.y)<.01*size:
			planted.append(pace)
			# In the world the boot moves at pace - speed while it should stand still.
			slide.append(absf(pace-speed))
		if absf(sole.y)<.029*size and absf(boot.basis.z.y)*.275<.04:
			drift += absf(pace-speed)
			contacts += 1
		low = minf(low,sole.y)
		high = maxf(high,sole.y)
		if absf(sole.y)<.02*size:
			lateral = maxf(lateral,absf(sole.x-stance*actor.model.scale.x))
	planted.sort()
	slide.sort()
	var middle: float = planted[planted.size()/2] if planted.size() else 0.0
	return {"speed":speed,"mean_boot_drift_mps":snappedf(drift/maxi(contacts,1),.001),"near_flat_contacts":contacts,
		"planted_pass_mps":snappedf(middle,.001),"planted_error_pct":snappedf(100*(middle-speed)/speed,.1),
		"planted_slide_median_mps":snappedf(slide[slide.size()/2] if slide.size() else 0.0,.001),
		"planted_slide_p90_mps":snappedf(slide[int(slide.size()*.9)] if slide.size() else 0.0,.001),
		"planted_samples":planted.size(),
		"sole_low_high_m":[snappedf(low,.001),snappedf(high,.001)],"lateral_error_m":snappedf(lateral,.001)}

func swing(actor) -> Dictionary:
	var state := Player.new()
	var reach: float = Character.REACH[Character.RIGS[actor.body]]
	actor.pose(Vector2.ZERO,0,state)
	var path := []
	for i in 28:
		var t := i/60.0
		state.cooldown = state.INTERVAL-t
		actor.pose(Vector2.ZERO,DT,state)
		var tip: Vector3 = actor.arc_anchor()
		path.append([snappedf(t,.001),snappedf(tip.x,.001),snappedf(tip.y,.001),snappedf(tip.z,.001)])
	state.cooldown = state.INTERVAL-.1
	actor.pose(Vector2.ZERO,DT,state)
	var wind: float = actor.arc_anchor().x
	state.cooldown = state.INTERVAL-.24
	actor.pose(Vector2.ZERO,DT,state)
	var cross: float = actor.arc_anchor().x
	# The arc is drawn from 0.08 to 0.25 s: where is the point then?
	var during := path.filter(func(p): return p[0]>=.08 and p[0]<.25)
	var heights := during.map(func(p): return p[2])
	return {"tip_x_at_0.10":snappedf(wind,.001),"tip_x_at_0.24":snappedf(cross,.001),
		"passes_wind_up":wind>.7*reach,"passes_cross":cross<-.7*reach,
		"tip_height_in_arc_window":[heights.min(),heights.max()],"path":path}

func run():
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0]
	var measure: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder+"/measure.json"))
	for body in ["human","halfling_m"]:
		var trial := load_trial(folder+"/trial_%s.glb"%body)
		var info := {}
		# The trial skeleton must be the game's: same bones, same rests.
		var probe := Traveler.new()
		root.add_child(probe)
		probe.set_body(body)
		probe.dress("","")
		var sk: Skeleton3D = trial.skeleton
		var worst := 0.0
		for b in probe.skeleton.get_bone_count():
			var other := sk.find_bone(probe.skeleton.get_bone_name(b))
			worst = maxf(worst,(probe.skeleton.get_bone_rest(b).origin-sk.get_bone_rest(other).origin).length()) if other>=0 else INF
			worst = maxf(worst,(probe.skeleton.get_bone_rest(b).basis*sk.get_bone_rest(other).basis.inverse()).get_rotation_quaternion().get_angle())
		info["rest_mismatch"] = worst
		var a: Animation = trial.clips["LibWalk"]
		info["track_path_example"] = [String(a.track_get_path(0)), String(probe.player.get_animation("Walk").track_get_path(0))]
		info["clip_lengths_s"] = {}
		for n in trial.clips:
			info.clip_lengths_s[n] = snappedf(trial.clips[n].length,.001)
		for n in ["Idle","Walk","Run","Swing","Hit","Fall"]:
			info.clip_lengths_s[n] = snappedf(probe.player.get_animation(n).length,.001)
		probe.free()
		var clips: Dictionary = measure.bodies[body].clips
		var gait: Array = Character.GAIT[body].duplicate()
		var variants := {"scripted":[{},[]],
			"library":[{"Walk":trial.clips["LibWalk"]},[clips.Walk.stride_m*1.0,gait[1],gait[2],gait[3]]],
			"library raw":[{"Walk":trial.clips["LibWalkRaw"]},[clips.Walk.stride_raw_m*1.0,gait[1],gait[2],gait[3]]],
			"library at the scripted stride":[{"Walk":trial.clips["LibWalk"]},[]]}
		var walks := {}
		for v in variants:
			var actor := Traveler.new()
			root.add_child(actor)
			actor.set_body(body)
			actor.dress("ember","")
			use(actor,variants[v][0])
			actor.gait_override = variants[v][1]
			walks[v] = []
			for speed in ([1.0,1.4,2.8] if body=="human" else [.8,1.2,2.2]):
				walks[v].append(feet(actor,speed))
			actor.free()
		info["walk"] = walks
		var swings := {}
		for v in {"scripted":{},"library":{"Swing":trial.clips["LibSwing"]},"library pinned":{"Swing":trial.clips["LibSwingPinned"]}}.keys():
			var actor := Traveler.new()
			root.add_child(actor)
			actor.set_body(body)
			actor.dress("ember","")
			if v=="library":
				use(actor,{"Swing":trial.clips["LibSwing"]})
			elif v=="library pinned":
				use(actor,{"Swing":trial.clips["LibSwingPinned"]})
			swings[v] = swing(actor)
			actor.free()
		info["swing"] = swings
		report[body] = info
		trial.scene.free()
	var text := JSON.stringify(report," ")
	FileAccess.open(folder+"/probe.json",FileAccess.WRITE).store_string(text)
	print(text)
	quit()
