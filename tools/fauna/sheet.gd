# Contact sheets of the animals, on their own, at the game's camera angle.
#   cd game; xvfb-run -a -s "-screen 0 1600x1000x24" godot --audio-driver Dummy \
#     --rendering-driver opengl3 -s ../tools/fauna/sheet.gd -- out=/tmp/x.png boar wolf/3 deer:stag/1@2.5
# A word is [label=]shape[:variant id][/pose][@speed][+scale][~tint], with _ for a
# space in the label, poses numbered as in
# pose.gd, or 20 lunge, 21 fallen, 22 alert. close=2 looks nearer, up=5 higher,
# cols= columns, turn= degrees, hour= of the day, frames= to run first.
extends SceneTree

const Beast = preload("res://beast.gd")

class Flat:
	func at(x: float,n: float,y:=0.0) -> Vector3:
		return Vector3(x,y,-n)

class State:
	var point := Vector2.ZERO
	var facing := Vector2(-.6,-.8).normalized().rotated(deg_to_rad(30))
	var definition := {}
	var health := 1
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var pose := 0

func _initialize():
	run.call_deferred()

func run():
	if not (Beast as GDScript).can_instantiate():
		quit(1)
		return
	var out := "user://sheet.png"
	var close := 1.0
	var words: Array[String] = []
	var columns := 0
	var turn := 0.0
	var hour := 16.0
	var rise := .35
	var frames := 75
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		elif a.begins_with("close="): close = a.substr(6).to_float()
		elif a.begins_with("cols="): columns = a.substr(5).to_int()
		elif a.begins_with("hour="): hour = a.substr(5).to_float()
		elif a.begins_with("frames="): frames = a.substr(7).to_int()
		elif a.begins_with("up="): rise = a.substr(3).to_float()
		elif a.begins_with("turn="): turn = a.substr(5).to_float()
		else: words.append(a)
	if columns==0:
		columns = ceili(sqrt(words.size()*1.7))
	root.size = Vector2i(1600,1000)
	root.msaa_3d = Viewport.MSAA_4X
	var world := Node3D.new()
	root.add_child(world)
	# The game's own lamp and its usual view, thirty degrees round.
	var camera := Camera3D.new()
	world.add_child(camera)
	var lamp = preload("res://daylight.gd").kindle(world,camera)
	lamp.show_hour(hour)
	lamp.env.background_mode = Environment.BG_COLOR
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(80,80)
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color("6b7440")
	turf.roughness = 1
	ground.material_override = turf
	world.add_child(ground)
	var rows := ceili(float(words.size())/columns)
	var gap := Vector2(2.9,3.1)/close
	var pairs := []
	var land := Flat.new()
	for k in words.size():
		var word := words[k]
		var title := word
		if "=" in word:
			title = word.get_slice("=",0).replace("_"," "); word = word.get_slice("=",1)
		var tint := "ffffff"
		var pace := 0.0
		var pose := 0
		var grown := 1.0
		if "~" in word:
			tint = word.get_slice("~",1); word = word.get_slice("~",0)
		if "+" in word:
			grown = word.get_slice("+",1).to_float(); word = word.get_slice("+",0)
		if "@" in word:
			pace = word.get_slice("@",1).to_float(); word = word.get_slice("@",0)
		if "/" in word:
			pose = word.get_slice("/",1).to_int(); word = word.get_slice("/",0)
		var s := State.new()
		s.definition = {"shape":word.get_slice(":",0),"id":word.get_slice(":",1),"tint":Color(tint),"scale":grown,"habit":""}
		s.pose = pose if pose<20 else 0
		s.facing = s.facing.rotated(deg_to_rad(turn))
		if pose==20: s.lunge = .14
		if pose==21: s.health = 0; s.flash = .1; s.dead_time = .55
		if pose==22: s.alert = true
		var spot := Vector2((k%columns-(columns-1)*.5)*gap.x,((rows-1)*.5-k/columns)*gap.y).rotated(deg_to_rad(30))
		s.clock = 3.1+k*1.7
		var b := Beast.new()
		world.add_child(b)
		pairs.append([b,s,spot,pace])
		var label := Label3D.new()
		label.text = title
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 40
		label.pixel_size = .0045/close
		label.no_depth_test = true
		label.position = Vector3(spot.x,0,-spot.y)+Vector3(0,0,.42*gap.y).rotated(Vector3.UP,deg_to_rad(30))
		world.add_child(label)
	camera.fov = 25
	camera.rotation_degrees = Vector3(-34,30,0)
	var far := maxf(columns*gap.x/1.6,rows*gap.y*.72)/(2*tan(deg_to_rad(12.5)))*1.06
	camera.position = camera.basis.z*far+Vector3(0,rise/close,0)
	camera.current = true
	for f in frames:
		for q in pairs:
			var s: State = q[1]
			var ahead: Vector2 = s.facing*q[3]
			# Walk on the spot: carry the animal back to its place each frame.
			s.point = q[2]+ahead*(f-frames+1)/60.0
			s.clock += 1/60.0
			q[0].show_state(s,land,1/60.0)
			if s.health<=0: s.dead_time = .55
	await process_frame
	for k in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
