extends SceneTree
# Pictures of beards as the game wears them (game/traveler.gd). Run by beard_shot.sh.
# jobs {cols, cell, items: [{body, guise: [ten numbers], beard, tint, wear: [cut, shirt, legs, boots, head], turn, pitch, wide, up, full, hood, do, at}]}
# wear: what traveler.gd's dress takes, to see a beard lie on it. Chest armour goes in the shirt's place and a tabard in the cut's. Without it
# they are in the outfit they were painted in.
# beard and tint: a style and colour put on past the guise. do: run, walk, swing, fall, turn, look (over his shoulder), nod, lean, drink or
# draw (a bow), played for at seconds as in the game, so that the cloak and the beard hang as they would. wide: how many heads across.
# mask: hair and beard in flat green and red, on black, to measure the one against the other.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")

func _init():
	go()

func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cell := int(d.cell)
	var cols := int(d.cols)
	var glass := SubViewport.new()
	glass.size = Vector2i(cell,cell)
	glass.own_world_3d = true
	glass.msaa_3d = Viewport.MSAA_4X
	glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(glass)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(d.get("back","27363a"))
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe6ee")
	air.environment.ambient_light_energy = .75
	glass.add_child(air)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35,25,0)
	lamp.light_energy = .9
	glass.add_child(lamp)
	var lens := Camera3D.new()
	lens.fov = 20
	glass.add_child(lens)
	var sheet := Image.create_empty(cols*cell,ceili(d.items.size()/float(cols))*cell,false,Image.FORMAT_RGB8)
	for k in d.items.size():
		var w: Dictionary = d.items[k]
		var body: String = w.body
		var s := Traveler.new()
		s.set_body(body)
		s.geared = w.has("wear")          # before it is in the scene: after, clothes hang on the painted figure, whose head is elsewhere
		glass.add_child(s)
		if s.geared:
			var on: Array = w.wear+["","","","",""].slice(w.wear.size())
			s.dress(on[0],on[4],on[1],on[2],on[3])
		else:
			s.dress("","","flax")
		s.arm("")
		s.set_guise(Array(w.get("guise",[0,0,0,0,0,0,0,0,0,0])).map(func(n): return int(n)))
		var bones: Skeleton3D = s.skeleton
		if w.has("beard"):
			var dye = null
			if w.has("tint"):
				dye = Vector3(Color(w.tint).r,Color(w.tint).g,Color(w.tint).b)
			var Guise = load("res://guise.gd")
			var inks: Array = [1,3,7].map(func(f): return Guise.ink(Guise.entry(body,f,int(w.guise[f]))[1]) if w.guise[f]>0 else null)
			load("res://face.gd").wear(bones,body,int(w.guise[0]),inks,int(w.guise[2]),int(w.beard),dye)
		if w.get("hood",false):
			s.raise_hood(true)
		var man = preload("res://player.gd").new()
		man.facing = Vector2(0,1)
		s.pose(Vector2.ZERO,0,man)
		var at := Vector3.ZERO
		for i in 20:
			s.pose(Vector2.ZERO,1.0/60,man)
		act(s,man,w.get("do",""),float(w.get("at",0)))
		if w.get("mask",false):
			for part in bones.find_children("*","MeshInstance3D",true,false):
				var flat := StandardMaterial3D.new()
				flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				flat.cull_mode = BaseMaterial3D.CULL_DISABLED
				flat.albedo_color = {"Hair":Color.GREEN,"FaceHair":Color.GREEN,"Beard":Color.RED}.get(String(part.name),Color.BLACK)
				part.material_override = flat
		var yaw: float = s.rotation.y
		var tall: float = Painted.CAST[body].height
		var chin: Vector3 = bones.get_bone_global_rest(bones.find_bone("Head")).origin
		var head: float = tall-chin.y
		var across: float = head*w.get("wide",1.35)
		var mid := Vector3(0,chin.y+head*w.get("up",.42),0)
		if w.get("full",false):
			across = tall*1.15
			mid = Vector3(0,tall*.5,0)
		elif w.has("do"):
			# Follow the head, wherever the pose has it.
			mid = bones.global_transform*bones.get_bone_global_pose(bones.find_bone("Head")).origin+Vector3(0,head*w.get("up",.42),0)
		var t: float = deg_to_rad(w.get("turn",0))+yaw
		var p := deg_to_rad(w.get("pitch",0))
		lens.position = mid+Vector3(sin(t)*cos(p),sin(p),cos(t)*cos(p))*across*.5/tan(deg_to_rad(10))
		lens.look_at(mid)
		await process_frame
		await process_frame
		var im := glass.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i((k%cols)*cell,(k/cols)*cell))
		glass.remove_child(s)
		s.free()
	sheet.save_png(a[1])
	quit()

func act(s: Node3D,man,what: String,long: float):
	var step := 1.0/60
	var manners = null
	if what in ["look","nod","lean","drink"]:
		manners = preload("res://voyage/manners.gd").new()
		s.acting = manners
		manners.gaze = {"look":Vector3(-6,1.4,-2),"nod":Vector3(0,-2.0,-3.0)}.get(what)
		manners.lean = .5 if what=="lean" else 0.0
		if what=="drink":
			manners.give(s,"mug",1.0)
			manners.time = 0.0
	if what=="draw":
		s.show_bow(true)
	var speed: float = {"run":4.6,"walk":1.5}.get(what,0.0)*Painted.stature(s.painted)
	for i in roundi(long/step):
		if what=="swing":
			man.swing_direction = Vector2(0,1)
			man.cooldown = man.INTERVAL-i*step
		if what=="fall":
			man.health = 0
		if what=="turn":
			man.facing = Vector2(0,1).rotated(i*step*6.0)
		s.pose(Vector2(0,1)*speed*step,step,man)
