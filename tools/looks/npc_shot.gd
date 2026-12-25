extends SceneTree
# Pictures of residents as the game draws them (neighbors.gd, garb.gd). Run by npc_shot.sh.
# args: jobs.json out.png. jobs.json: {"cols": 6, "wide": 320, "tall": 400, "items": [jobs]}. A job:
#   {"id": a resident, or "aboard": "captain", "barber" or "zo m", or "body": a figure with "guise": [ten numbers],
#   or "look": what residents.json would say, or the id of somebody waiting there, with "size",
#   and "beside": more jobs, for people to stand in a row to the right of the first, "apart" metres from each other,
#   "view": "fit" (all of them), "full" (all, at one scale), "waist", "head" ("span" metres of it, .5) or "play",
#   "turn": degrees round from the front, "pitch": degrees from above, "clip": "Walk" or "Run", "tip": how far the head is back, in radians, and "aside": how far it is turned,
#   "sits": 0 to 1, on the ground with a cup, and how cold they are, and then "sip": seconds,
#   "clip_file": a stored animation to play, "until": for how long; "floor": true beside "cols" puts ground under it}.
# Only the first of these is needed.
const Traveler = preload("res://traveler.gd")
const Neighbors = preload("res://neighbors.gd")
const Residents = preload("res://residents.gd")

func _init():
	go()

# Plays a stored clip over everything else, as an emote might: traveler.gd asks whatever is acting before it works out the
# cloth, so a cape comes along.
class Stored:
	var clip: Animation
	var time := 0.0

	func act(actor,dt: float):
		time = minf(time+dt,clip.length)
		var bones: Skeleton3D = actor.skeleton
		for i in clip.get_track_count():
			var bone := bones.find_bone(clip.track_get_path(i).get_concatenated_subnames())
			if clip.track_get_type(i)==Animation.TYPE_POSITION_3D:
				bones.set_bone_pose_position(bone,clip.position_track_interpolate(i,time))
			else:
				bones.set_bone_pose_rotation(bone,clip.rotation_track_interpolate(i,time))

# Whoever a job is about, dressed and standing in the picture.
func person(vp: Node,it: Dictionary) -> Traveler:
	var actor := Traveler.new()
	if it.has("id"):
		Neighbors.likeness(actor,it.id)
		vp.add_child(actor)
		Neighbors.figure(actor,it.id)
	elif it.has("look"):
		# As it would be written in residents.json, for trying one out. The two who wait there are looked up by name.
		var content := preload("res://content.gd")
		var problems: Array[String] = []
		var as_built: Dictionary = content.data("residents")[it.look].look if it.look is String else content.build_look(content.Checker.new("residents",problems),{"look":it.look},"job")
		for line in problems:
			printerr(line)
		actor.play(as_built)
		vp.add_child(actor)
		actor.dress("","","npc")
		var size: Array = it.get("size",[1,1,1])
		actor.scale = content.data("residents")[it.look].size if it.look is String else Vector3(size[0],size[1],size[2])
	elif it.has("aboard"):
		# "captain", "barber", or one of the seven as a man or a woman: "zo m".
		var says: Dictionary = preload("res://content.gd").data("voyage")
		var who: String = it.aboard
		actor.play(says[who].look if says.has(who) else says.people[who.get_slice(" ",0)].look[who.get_slice(" ",1)])
		vp.add_child(actor)
	else:
		actor.set_body(it.body)
		actor.guise = it.get("guise",[]).map(func(n): return int(n))
		vp.add_child(actor)
		actor.dress("","","npc")
	return actor

func go():
	await process_frame
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var wide := int(d.get("wide",d.get("cell",400)))
	var tall := int(d.get("tall",d.get("cell",400)))
	var cols := int(d.get("cols",5))
	var vp := SubViewport.new()
	vp.size = Vector2i(wide,tall)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(d.get("back","33474a"))
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("dfe6ee")
	env.environment.ambient_light_energy = .75
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,25,0)
	sun.light_energy = .9
	vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	var still = preload("res://player.gd").new()
	var sheet := Image.create_empty(cols*wide,ceili(d.items.size()/float(cols))*tall,false,Image.FORMAT_RGB8)
	var k := 0
	for it in d.items:
		var actor := person(vp,it)
		actor.time = float(it.get("time",.4))
		actor.pose(Vector2.ZERO,.02,still,false)
		if it.has("clip"):
			# A few steps, so that hair and cloth have settled into the stride.
			var speed: float = {"Walk":1.55,"Run":5.2}.get(it.clip,0.0)
			for i in 90:
				actor.pose(Vector2(0,1)*speed/60.0,1/60.0,still,false)
		if it.has("clip_file"):
			actor.acting = Stored.new()
			actor.acting.clip = load(it.clip_file)
			for i in int(60.0*float(it.get("until",4.0))):
				actor.pose(Vector2.ZERO,1/60.0,still,false)
			if d.get("floor",false):
				var floor := MeshInstance3D.new()
				floor.mesh = PlaneMesh.new()
				floor.mesh.size = Vector2(1.6,1.6)
				floor.material_override = StandardMaterial3D.new()
				floor.material_override.albedo_color = Color("6f7f5a")
				actor.add_child(floor)
		if it.has("sits"):
			# On the ground with a cup (sitting.gd), as cold as it says: 0 to 1.
			var rest = preload("res://sitting.gd").new()
			rest.begin(actor)
			if "shiver" in rest:
				rest.shiver = float(it.sits)
			# "sip" is how far on he is with the cup, in seconds of his nine.
			for i in 100+int(60.0*(float(it.get("sip",0.0))+(9.0 if it.has("sip") else 0.0))):
				actor.pose(Vector2.ZERO,1/60.0,still,false)
		if it.has("tip"):
			# Looking up, as neighbors.gd has them do.
			var neck: int = actor.skeleton.find_bone("Head")
			actor.skeleton.set_bone_pose_rotation(neck,actor.skeleton.get_bone_pose_rotation(neck)*Quaternion(Vector3.RIGHT,float(it.tip))*Quaternion(Vector3.UP,float(it.get("aside",0.0))))
		var high: float = actor.stature()*1.8*actor.scale.y
		var view: String = it.get("view","full")
		var others := []
		for more in it.get("beside",[]):
			var other = person(vp,more)
			others.append(other)
			# They face as the camera does, so a row is square to it.
			var along := -Vector3(cos(deg_to_rad(float(it.get("turn",25)))),0,sin(deg_to_rad(float(it.get("turn",25)))))
			other.position = along*float(it.get("apart",.9))*others.size()
			other.time = .4+.37*others.size()
			other.pose(Vector2.ZERO,.02,still,false)
			other.rotation.y = 0.0
		var t := deg_to_rad(float(it.get("turn",25)))
		var mid := Vector3(0,high*.5,0)
		var span := 2.45
		var pitch := deg_to_rad(float(it.get("pitch",4)))
		if view=="fit":
			span = high*1.22
			mid.y = high*.53
		elif view=="head":
			var head: Transform3D = actor.skeleton.get_bone_global_pose(actor.skeleton.find_bone("Head"))
			mid = actor.skeleton.global_transform*head.origin
			mid.y += .10*float(it.get("lift",1.0))
			span = float(it.get("span",.50))
		elif view=="waist":
			mid.y = high*.72
			span = high*.62
		cam.fov = 24
		if view=="play":
			# The game's own camera, coast.gd.
			pitch = deg_to_rad(30)
			span = float(it.get("span",4.0))
		if others.size():
			mid += others[-1].position*.5
		var back := span*.5/tan(deg_to_rad(12))
		actor.rotation.y = 0.0
		cam.position = mid+Vector3(sin(t)*cos(pitch),sin(pitch),-cos(t)*cos(pitch))*back
		cam.look_at(mid)
		await process_frame
		await process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im,Rect2i(0,0,wide,tall),Vector2i((k%cols)*wide,(k/cols)*tall))
		k += 1
		for gone in [actor]+others:
			vp.remove_child(gone)
			gone.free()
	sheet.save_png(a[1])
	quit()
