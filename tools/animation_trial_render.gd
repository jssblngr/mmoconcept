# Animation library trial: side-by-side review frames. See docs/animation-trial.md.
# Runs in the scratch copy of game/ prepared by tools/animation_trial.sh, with a display:
#   godot --audio-driver Dummy --resolution 1280x720 -s tests/animation_trial_render.gd -- <trial dir> <out dir> [shot ...]
# Scripted clip on the left (or upper row at play zoom), library clip on the right.
# Each shot is a folder of PNG frames at 30 fps: <motion>_<body>_<look>_<view>.
# The game's sun and grading (daylight.gd), the swing streak from coast.gd and a
# 0.5 m grid on the ground so that a sliding boot shows against it.
extends SceneTree

const Traveler = preload("res://traveler.gd")
const Player = preload("res://player.gd")
const Character = preload("res://character.gd")
const Probe = preload("res://tests/animation_trial_probe.gd")
const DT := 1.0/60
const FPS := 30
var camera := Camera3D.new()
var labels: Array[Label] = []
var trial := {}
var measure := {}

const LOOKS := {"shirt":["ember",false,"flax"],"mantle":["ember",true,"flax"]}

func _initialize():
	run.call_deferred()

func ground():
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(400,400)
	plane.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz * 2.0;
	vec2 g = abs(fract(p - 0.5) - 0.5) / max(fwidth(p), vec2(1e-4));
	float line = 1.0 - clamp(min(g.x, g.y), 0.0, 1.0);
	ALBEDO = mix(vec3(0.30, 0.33, 0.19), vec3(0.17, 0.19, 0.11), line * 0.7);
	ROUGHNESS = 1.0;
}
"""
	plane.material_override = mat
	root.add_child(plane)

func label_layer():
	var layer := CanvasLayer.new()
	root.add_child(layer)
	for i in 3:
		var l := Label.new()
		l.add_theme_font_size_override("font_size",22)
		l.add_theme_color_override("font_color",Color("f2ead8"))
		l.add_theme_color_override("font_outline_color",Color("1a1a1a"))
		l.add_theme_constant_override("outline_size",6)
		layer.add_child(l)
		labels.append(l)

func streak_for(actor) -> Node3D:
	var streak := Node3D.new()
	actor.add_child(streak)
	streak.position = Vector3(0,1.18,0)
	for i in 12:
		var a := i*.085
		var glint := MeshInstance3D.new()
		glint.mesh = BoxMesh.new()
		glint.position = Vector3(-sin(a)*1.07,0,-cos(a)*1.07)
		glint.scale = Vector3(.13,.012+i*.006,.012+i*.008)
		glint.rotation.y = a
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("fff2b4")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glint.material_override = m
		streak.add_child(glint)
	streak.visible = false
	return streak

func actor_for(body: String, look: String, library: bool, motion: String) -> Node3D:
	var actor := Traveler.new()
	root.add_child(actor)
	actor.set_body(body)
	var l: Array = LOOKS[look]
	if look=="shirt":
		actor.dress("","","flax","slate","hide")
	else:
		actor.dress(l[0],"","flax","slate","hide",true)
	var clips: Dictionary = trial[body].clips
	if library:
		var swap := {"Walk":clips["LibWalk"],"Swing":clips["LibSwing"]}
		if clips.has("LibKneel"):
			swap["Kneel"] = clips["LibKneel"]
		Probe.use(actor,swap)
		var gait: Array = Character.GAIT[body].duplicate()
		gait[0] = float(measure.bodies[body].clips.Walk.stride_m)
		actor.gait_override = gait
	return actor

# Where the camera sits. Play: the game's camera at zoom 18. Close: three-quarter front.
func place_camera(view: String, focus: Vector3, body: String):
	var tall: float = Character.STATURE[body]
	if view=="play":
		camera.fov = 25
		camera.rotation_degrees = Vector3(-34,0,0)
		camera.position = focus + Vector3.UP*.85 + camera.basis.z*(18*.5/tan(deg_to_rad(12.5)))
	else:
		camera.fov = 25
		var away := Vector3(cos(deg_to_rad(35)),0,sin(deg_to_rad(35)))
		camera.position = focus + away*7.2*maxf(tall,.7) + Vector3.UP*(1.25*tall+.15)
		camera.look_at(focus + Vector3.UP*.8*tall)

func offsets(view: String, body: String) -> Array:
	var tall: float = Character.STATURE[body]
	if view=="play":
		return [Vector3(0,0,-1.6),Vector3(0,0,1.6)]
	var right := camera.basis.x
	right.y = 0
	right = right.normalized()
	return [-right*.62*maxf(tall,.75),right*.62*maxf(tall,.75)]

func save(folder: String, i: int):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/f%04d.png" % [folder,i])

func shot(out: String, motion: String, body: String, look: String, view: String):
	var name := "%s_%s_%s_%s" % [motion,body,look,view]
	var folder := out+"/"+name
	DirAccess.make_dir_recursive_absolute(folder)
	var a: Node3D = actor_for(body,look,false,motion)
	var b: Node3D = actor_for(body,look,true,motion)
	var actors := [a,b]
	var states := [Player.new(),Player.new()]
	var streaks := [streak_for(a),streak_for(b)]
	var speed := 1.4 if body=="human" else 1.2
	var focus := Vector3.ZERO
	place_camera(view,focus,body)
	var off := offsets(view,body)
	for k in 2:
		states[k].facing = Vector2(1,0)
		states[k].swing_direction = Vector2(1,0)
		actors[k].position = off[k]
		actors[k].pose(Vector2.ZERO,0,states[k])
	var title: String = {"walk":"Walk at %.1f m/s" % speed,"swing":"Swing, real time then 4x slower","kneel":"New motion: kneel to tend"}[motion]
	labels[0].text = title + ("  ·  play camera, zoom 18" if view=="play" else "")
	labels[0].position = Vector2(16,10)
	labels[1].text = "Scripted (Idle)" if motion=="kneel" else "Scripted"
	labels[2].text = "Library"
	if view=="play":
		labels[1].position = Vector2(16,44)
		labels[2].position = Vector2(16,76)
		labels[1].text = "upper: " + labels[1].text
		labels[2].text = "lower: " + labels[2].text
	else:
		labels[1].position = Vector2(300,670)
		labels[2].position = Vector2(820,670)
	var frames := 0
	if motion=="walk":
		frames = 105
		for i in frames:
			for t in 2:
				for k in 2:
					var step := Vector2(1,0)*speed*DT
					actors[k].position += Vector3(step.x,0,-step.y)
					actors[k].pose(step,DT,states[k])
			focus += Vector3(speed*2*DT,0,0)
			place_camera(view,focus,body)
			await save(folder,i)
	elif motion=="swing":
		# Two swings in real time, then one at a quarter speed, on the game's 0.85 s rhythm.
		var schedule := []
		for i in 52:
			schedule.append(2*DT)
		for i in 60:
			schedule.append(DT/2)
		var clock := 0.0
		for i in schedule.size():
			var dt: float = schedule[i]
			clock += dt
			for k in 2:
				var s: Player = states[k]
				s.cooldown -= dt
				if s.cooldown <= 0 or (i==52):
					s.cooldown = s.INTERVAL
				actors[k].pose(Vector2.ZERO,dt,s)
				actors[k].show_arc(streaks[k],s)
			await save(folder,i)
		frames = schedule.size()
	elif motion=="kneel":
		b.tree.active = false
		var clip: Animation = b.player.get_animation("Kneel")
		b.player.play("Kneel")
		b.player.pause()
		frames = int(clip.length*FPS)+1
		for i in frames:
			a.pose(Vector2.ZERO,1.0/FPS,states[0])
			b.player.seek(minf(i/float(FPS),clip.length),true)
			await save(folder,i)
	a.free()
	b.free()
	print(name," ",frames," frames")

func run():
	var args := OS.get_cmdline_user_args()
	var source: String = args[0]
	var out: String = args[1]
	var only: Array = args.slice(2)
	measure = JSON.parse_string(FileAccess.get_file_as_string(source+"/measure.json"))
	for body in ["human","halfling_m"]:
		trial[body] = Probe.load_trial(source+"/trial_%s.glb"%body)
	root.add_child(camera)
	camera.current = true
	preload("res://daylight.gd").build(root,camera)
	ground()
	label_layer()
	var shots := []
	for look in ["shirt","mantle"]:
		for view in ["close","play"]:
			shots.append(["walk","human",look,view])
			shots.append(["swing","human",look,view])
			shots.append(["kneel","human",look,view])
			shots.append(["walk","halfling_m",look,view])
	for s in shots:
		if only.size() and not "_".join(s) in only and not s[0] in only:
			continue
		await shot(out,s[0],s[1],s[2],s[3])
	quit()
