extends SceneTree

# Every emote on every body, to look at (gestures.gd). Needs a screen:
#   xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 -s tests/emotes_views.gd -- out=emotes.png
# bodies=human_f,zo_m  emotes=wave,bow  times=.3,.6,.9 (seconds into it, a column each; or the best moment of it)
# view=near or play (the game's own camera)  turn=25 degrees round from the front  with=sword,stone,torch,bow
# cell=240 pixels a picture  on=sit or dance, to be at that meanwhile  run=1 over a run  worn=dusk, a cloak  shirt=common_dress  across=6, so many pictures in a row
# look=ashore, as somebody is who has just landed: the first new face and their own plain clothes. look=varied
# draws lots for faces, hair and clothes (seed=1). Nobody can have the painted heads any more: look=painted.
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Emotes = preload("res://emotes.gd")
const Gestures = preload("res://gestures.gd")
const Guise = preload("res://guise.gd")
const Book = preload("res://wardrobe.gd")
const MANTLES := ["","","fern","ember","dusk","tide"]
const SHIRTS := ["flax","rust","surf","slate"]
const PANTS := ["oat","slate"]
const BEST := {"wave":.62,"nod":.30,"no":.20,"laugh":1.4,"cheer":.36,"sit":2.0,"bow":1.1,"shrug":.8,"point":.8,"weep":1.5,"clap":.52,"dance":1.24}

func _init():
	go()

# As they are seen in the game, which is never as they were painted (docs/decisions.md, 24 December).
func clothe(actor,body: String,ask: Dictionary,dice: RandomNumberGenerator):
	var armed: bool = "sword" in ask.with
	if ask.look=="painted" or body in ["cloaked","gamemaster"]:
		actor.dress(ask.worn,"","" if armed or ask.worn else "npc")
		actor.hold("Sword",armed,true)
		return
	var book := Book.new()
	var varied: bool = ask.look=="varied"
	actor.set_guise(Guise.chance(body,dice) if varied else Guise.plain(body))
	actor.wear_gear(true)
	var shirt: String = ask.shirt if ask.shirt else SHIRTS[dice.randi()%SHIRTS.size()] if varied else book.worn.Shirt
	var pants: String = PANTS[dice.randi()%PANTS.size()] if varied else book.worn.Pants
	var mantle: String = ask.worn if ask.worn else MANTLES[dice.randi()%MANTLES.size()] if varied else ""
	if not armed:
		actor.arm("")
	actor.dress(mantle,"",shirt,pants,"" if book.barred(book.worn.Boots,body) else book.worn.Boots)
	actor.hold("Sword",armed,true)

func go():
	await process_frame
	var ask := {"bodies":"","emotes":"","times":"","view":"near","turn":"25","with":"","cell":"240","out":"emotes.png","on":"","run":"","worn":"","across":"","look":"ashore","seed":"1","shirt":""}
	for word in OS.get_cmdline_user_args():
		ask[word.get_slice("=",0)] = word.get_slice("=",1)
	var bodies: Array = Array(ask.bodies.split(",",false)) if ask.bodies else Painted.CAST.keys().filter(func(id): return id not in ["cloaked","gamemaster"])
	var which: Array = Array(ask.emotes.split(",",false)) if ask.emotes else Emotes.ALL.map(func(one): return one.id)
	var times: Array = Array(ask.times.split(",",false)).map(func(t): return float(t))
	# One row for each body, or for each emote when there are times to show of it.
	var rows := []
	for body in bodies:
		if times:
			for id in which:
				rows.append(times.map(func(t): return [body,id,t]))
		else:
			rows.append(which.map(func(id): return [body,id,BEST[id]]))
	# So many in a row, and the next below.
	if ask.across:
		var all := []
		for row in rows:
			all.append_array(row)
		rows = []
		for i in ceili(all.size()/float(ask.across)):
			rows.append(all.slice(i*int(ask.across),(i+1)*int(ask.across)))
	var cell := int(ask.cell)
	var vp := SubViewport.new()
	vp.size = Vector2i(cell,cell)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("33474a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("dfe6ee")
	env.environment.ambient_light_energy = .75
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,35,0)
	sun.light_energy = .9
	sun.shadow_enabled = true
	vp.add_child(sun)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(30,30)
	floor.material_override = StandardMaterial3D.new()
	floor.material_override.albedo_color = Color("3c4630")
	vp.add_child(floor)
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.current = true
	var still = preload("res://player.gd").new()
	var dice := RandomNumberGenerator.new()
	dice.seed = int(ask.seed)
	var sheet := Image.create_empty(rows[0].size()*cell,rows.size()*cell,false,Image.FORMAT_RGB8)
	for y in rows.size():
		for x in rows[y].size():
			var job: Array = rows[y][x]
			var actor := Traveler.new()
			actor.set_body(job[0])
			vp.add_child(actor)
			clothe(actor,job[0],ask,dice)
			if "stone" in ask.with:
				actor.show_stone(true)
				actor.hold("Moonstone",true,true)
			if "torch" in ask.with:
				actor.show_torch("Right" if "right" in ask.with else "Left")
			if "bow" in ask.with.split(","):
				actor.show_bow(true)
			actor.time = .4
			actor.pose(Vector2.ZERO,.02,still,false)
			var step := Vector2(0,1)*5.2/60.0 if ask.run else Vector2.ZERO
			for i in 40:
				actor.pose(step,1/60.0,still,false)
			var n := Emotes.place(job[1])
			actor.feel(n if Emotes.stays(n) else Emotes.place(ask.on),0 if Emotes.stays(n) else n,ask.on!="")
			for i in maxi(1,int(60.0*job[2])):
				Gestures.clock = i/60.0
				actor.pose(step,1/60.0,still,false)
			var high: float = actor.stature()*1.8
			var mid := Vector3(0,high*.56,0)
			var span := high*1.32
			var pitch := deg_to_rad(8)
			if ask.view=="play":
				pitch = deg_to_rad(30)
				span = 4.0
				mid.y = .9
			var t := deg_to_rad(float(ask.turn))
			actor.rotation.y = 0.0
			cam.position = mid+Vector3(sin(t)*cos(pitch),sin(pitch),-cos(t)*cos(pitch))*span*.5/tan(deg_to_rad(12))
			cam.look_at(mid)
			await process_frame
			await process_frame
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im,Rect2i(0,0,cell,cell),Vector2i(x,y)*cell)
			vp.remove_child(actor)
			actor.free()
	sheet.save_png(ask.out)
	print("%s: %d by %d" % [ask.out,rows[0].size(),rows.size()])
	quit()
