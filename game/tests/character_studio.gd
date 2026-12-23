extends SceneTree

var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr("FAIL ",message)

# A painted traveller: every clip and layer present, props follow their switches,
# feet near the ground, fingers around the sword and each arm layered alone.
func painted(studio):
	var actor = studio.actor
	var rig: Skeleton3D = actor.skeleton
	for clip in studio.Painted.CLIPS:
		for suffix in ["","_Sword","_Stone"]:
			check(actor.player.has_animation(clip+suffix),actor.painted+" clip "+clip+suffix)
	# The swing's arc follows the point of this blade.
	var blade: MeshInstance3D = rig.get_node("Sword")
	var hand := rig.find_bone("HandR")
	var reach := 0.0
	for bind in blade.skin.get_bind_count():
		if blade.skin.get_bind_name(bind)=="HandR" or blade.skin.get_bind_bone(bind)==hand:
			for corner in blade.mesh.get_faces():
				var at: Vector3 = blade.skin.get_bind_pose(bind)*corner
				if at.length()>reach:
					reach = at.length()
					blade.set_meta("point",at)
	check(reach>0. and blade.get_meta("point",Vector3.ZERO).distance_to(studio.Painted.tip(actor.painted))<.04,actor.painted+" sword point")
	var hooded: bool = studio.Painted.has_hood(actor.painted)
	check(studio.hood.disabled!=hooded,actor.painted+" hood switch")
	if hooded:
		var piece: MeshInstance3D = actor.hood_cloth.piece
		check(not piece.visible,actor.painted+" hood starts down")
		studio.hood.button_pressed = true
		check(piece.visible and actor.hood_up,actor.painted+" hood raised")
		studio.hood.button_pressed = false
		check(not piece.visible and not actor.hood_up,actor.painted+" hood lowered")
	cloth(actor)
	if studio.Painted.LIGHT.has(actor.painted):
		equipped(studio)
	else:
		check(studio.fixed and studio.shades.values().all(func(field): return field.disabled),"nothing to choose under a hood")
	rig = actor.skeleton
	studio.pose_at(1,.3)
	for item in ["Sword","Moonstone"]:
		var side: String = studio.Painted.ARMS[item]
		var other := "L" if side=="R" else "R"
		var box: CheckBox = studio.sword if item=="Sword" else studio.stone
		check(rig.get_node(item).visible,actor.painted+" shows "+item)
		var near := rig.get_bone_pose_rotation(rig.find_bone("Index2"+side))
		var far := rig.get_bone_pose_rotation(rig.find_bone("Index2"+other))
		box.button_pressed = false
		check(not rig.get_node(item).visible,actor.painted+" hides "+item)
		check(near.angle_to(rig.get_bone_pose_rotation(rig.find_bone("Index2"+side)))>.15,actor.painted+" opens hand "+side)
		check(far.angle_to(rig.get_bone_pose_rotation(rig.find_bone("Index2"+other)))<.01,actor.painted+" keeps hand "+other)
		box.button_pressed = true
	studio.set_playing(true)
	studio.sword.button_pressed = false
	check(actor.reach.has("Sword") and rig.get_node("Sword").visible,actor.painted+" lowers sword over time")
	actor.reach.Sword.custom_step(.3)
	check(not rig.get_node("Sword").visible,actor.painted+" sword put away")
	studio.set_playing(false)
	studio.sword.button_pressed = true
	for clip in 5:
		for frame in [0,7,15]:
			studio.choose_clip(clip)
			studio.seek(frame)
			var low := INF
			for bone in ["BootL","BootR"]:
				low = minf(low,rig.get_bone_global_pose(rig.find_bone(bone)).origin.y)
			var tall: float = studio.Painted.CAST[actor.painted].height
			check(low>0. and low<tall*.17,"%s feet %s %d at %.3f"%[actor.painted,studio.clip.text,frame,low])

# The same traveller in equipped gear: every cloak hangs and settles, dyes and
# shades reach the paint, and clearing it all gives the painting back untouched.
func equipped(studio):
	var actor = studio.actor
	var id: String = actor.painted
	var body: MeshInstance3D = actor.skeleton.get_node("Outfit")
	var own_mesh := body.mesh
	check(body.get_surface_override_material(0) is StandardMaterial3D and not actor.geared,id+" starts as painted")
	for item in studio.Painted.CLOAKS:
		actor.wear_gear(true)
		actor.attire = []
		actor.dress(item,"crown","rust","slate","surf",false,true)
		var tall: Skeleton3D = actor.skeleton
		body = tall.get_node("Outfit")
		check(actor.geared and body.mesh!=own_mesh,id+" shirt body")
		var paint: ShaderMaterial = body.get_surface_override_material(0)
		for part in ["shirt","trousers","boots"]:
			check(paint.get_shader_parameter(part).a==1.,"%s dyes %s"%[id,part])
		check(paint.get_shader_parameter("garments")!=null and paint.get_shader_parameter("features")!=null,id+" masks")
		check(tall.has_node("Crown"),id+" crown")
		check(actor.cloak_cloth.size()==(1 if studio.Painted.CLOAKS[item]=="short" else 2),"%s %s pieces"%[id,item])
		for piece in actor.cloak_cloth:
			hang(actor,piece,"%s %s"%[id,item])
	for part in ["Skin","Hair"]:
		for shade in studio.Looks.shades(id,part):
			actor.wear_shades(shade if part=="Skin" else "",shade if part=="Hair" else "")
			var c: Color = actor.skeleton.get_node("Outfit").get_surface_override_material(0).get_shader_parameter(part.to_lower())
			check(c.a==1. and c.is_equal_approx(Color(studio.Looks.shades(id,part)[shade])),"%s %s %s"%[id,part,shade])
	check(studio.shades.Skin.item_count==studio.Looks.shades(id,"Skin").size()+1,id+" skin list")
	check(studio.shades.Hair.disabled==studio.Looks.shades(id,"Hair").is_empty(),id+" hair list")
	actor.wear_shades("","")
	faces(actor,id+" gear")
	check(studio.shades.Face.item_count==studio.Looks.choices(id,"Face").size()+1,id+" face list")
	studio.reset_outfit()
	body = actor.skeleton.get_node("Outfit")
	check(body.mesh==own_mesh and body.get_surface_override_material(0) is StandardMaterial3D and actor.cloak_cloth.is_empty() and not actor.skeleton.has_node("Crown"),id+" painting restored")
	faces(actor,id)
	check(actor.skeleton.get_node("Outfit").mesh==own_mesh,id+" painted face restored")

# Each face shape moves the lower face a little and leaves everything else alone:
# the body, the crown of the head, the eyes, the triangles and the bone weights.
func faces(actor, label: String):
	var body: MeshInstance3D = actor.skeleton.get_node("Outfit")
	var plain: ArrayMesh = body.mesh
	var before := plain.surface_get_arrays(0)
	var old: PackedVector3Array = before[Mesh.ARRAY_VERTEX]
	var tall := plain.get_aabb().size.y
	var face: Dictionary = actor.FaceShapes.FACES[actor.painted]
	var joint: Vector3 = actor.skeleton.get_bone_global_rest(actor.skeleton.find_bone("Head")).origin
	var seen := {}
	check(actor.FaceShapes.choices(actor.painted).keys()==actor.Looks.choices(actor.painted,"Face"),label+" face names")
	for shape in actor.FaceShapes.choices(actor.painted):
		actor.wear_face(shape)
		var after: Array = body.mesh.surface_get_arrays(0)
		var now: PackedVector3Array = after[Mesh.ARRAY_VERTEX]
		var most := 0.
		var stray := 0
		for i in old.size():
			var far := now[i].distance_to(old[i])
			most = maxf(most,far)
			var up := (old[i].y-joint.y)/tall*180.
			if far>.0002 and (up>face.fade.y+1. or up<face.chin-16.):
				stray += 1
		check(most>.002*tall and most<.04*tall,"%s %s moves %.4f"%[label,shape,most/tall])
		check(stray==0,"%s %s strays %d"%[label,shape,stray])
		check(after[Mesh.ARRAY_INDEX]==before[Mesh.ARRAY_INDEX] and after[Mesh.ARRAY_BONES]==before[Mesh.ARRAY_BONES],"%s %s same build"%[label,shape])
		check(body.mesh.get_blend_shape_count()==plain.get_blend_shape_count(),"%s %s hood pose"%[label,shape])
		seen[hash(now)] = true
	check(seen.size()==actor.FaceShapes.choices(actor.painted).size(),label+" faces differ")
	actor.wear_face("")
	check(body.mesh==plain,label+" face restored")

func hang(actor, piece, label: String):
	piece.reset()
	var rig: Skeleton3D = actor.skeleton
	var home := PackedVector3Array()
	var last := PackedVector3Array()
	var moved := 0.0
	for tick in 330:
		piece.advance(Vector2(0,-4.) if tick<90 else Vector2.ZERO,actor.rotation.y,1./60)
		moved = 0.0
		for i in piece.bones.size():
			var at := rig.get_bone_global_pose(piece.bones[i]).origin
			if tick==0:
				home.append(at)
				last.append(at)
			if not at.is_finite() or at.distance_to(home[i])>1.2:
				check(false,label+" stays on the body")
				return
			moved = maxf(moved,at.distance_to(last[i]))
			last[i] = at
	check(moved<.004,"%s settles (%.4f)"%[label,moved])
	piece.reset()

# Live cloth trails a run, never leaves the body, and comes to rest.
func cloth(actor):
	for piece in [actor.cape_cloth,actor.hood_cloth]:
		if not piece:
			continue
		piece.reset()
		var rig: Skeleton3D = actor.skeleton
		var rest := {}
		for bone in rig.get_bone_count():
			if rig.get_bone_name(bone).begins_with("Drape") or rig.get_bone_name(bone).begins_with("Hood"):
				rest[bone] = rig.get_bone_global_pose(bone).origin
		check(not rest.is_empty(),actor.painted+" cloth bones")
		var moved := 0.0
		for stage in [[90,Vector2(0,-4.)],[240,Vector2.ZERO]]:
			moved = 0.0
			for tick in stage[0]:
				piece.advance(stage[1],actor.rotation.y,1./60)
				for bone in rest:
					var at := rig.get_bone_global_pose(bone).origin
					if not at.is_finite() or at.distance_to(rest[bone])>1.2:
						check(false,actor.painted+" cloth stays on the body")
						return
			var before := {}
			for bone in rest: before[bone] = rig.get_bone_global_pose(bone).origin
			piece.advance(stage[1],actor.rotation.y,1./60)
			for bone in rest: moved = maxf(moved,rig.get_bone_global_pose(bone).origin.distance_to(before[bone]))
		check(moved<.004,"%s cloth settles (%.4f)"%[actor.painted,moved])
		piece.reset()

func run():
	var studio = preload("res://character_studio.tscn").instantiate()
	root.add_child(studio)
	await process_frame
	check(studio.model.item_count==studio.studies.size()+studio.ORIGINAL.size()+studio.Painted.CAST.size(),"model list")
	var groups := []
	for index in studio.model.item_count:
		studio.reset_outfit()  # Gear carries over between models, so start each one clean.
		studio.model.select(index)
		studio.choose_model(index)
		if studio.actor.painted:
			check(not studio.actor.geared,"opens as painted "+studio.model.text)
		studio.reset_outfit()
		var actor = studio.actor
		var race: String = studio.model.text.get_slice(" ",0)
		if groups.is_empty() or groups.back()!=race:
			check(race not in groups,"contiguous race group "+race)
			groups.append(race)
		if actor.painted:
			check(studio.model.text==studio.Painted.CAST[actor.painted].title+"  /  Painted","painted label")
			painted(studio)
		elif studio.study:
			var style: String = studio.Traveler.STYLES[studio.study]
			check(studio.model.text.ends_with({"Zo":"Flint","Thoom":"Reed"}.get(style,style)),"study matches label")
		else:
			check(not actor.body.begins_with("human"),"retired humans gone")
			if actor.body=="elf":
				check(studio.model.text=="Elf F  /  Original","female elf label")
			check(studio.model.text==studio.ORIGINAL.get(actor.body,"")+"  /  Original","original matches label")
		print(studio.model.text)
		if actor.articulated_grip():
			var rig: Skeleton3D = actor.skeleton
			for side in ["R","L"]:
				var item: CheckBox = studio.sword if side=="R" else studio.stone
				studio.set_playing(true)
				item.button_pressed = false
				actor.finger_motion[side].custom_step(.26)
				studio.sample_pose(0.)
				var arm := rig.find_bone("Arm"+side)
				var elbow := rig.find_bone("Elbow"+side)
				var upper := rig.get_bone_pose_rotation(arm)
				var lower := rig.get_bone_pose_rotation(elbow)
				item.button_pressed = true
				actor.finger_motion[side].custom_step(.12)
				studio.sample_pose(0.)
				var rolled := lower.angle_to(rig.get_bone_pose_rotation(elbow))
				check(upper.angle_to(rig.get_bone_pose_rotation(arm))>.03,"upper arm follows draw "+side)
				check(rolled>.2 and rolled<.6,"partial forearm roll "+side)
				if side=="R":
					check("Sword" not in actor.wearing,"blade waits for grip")
				else:
					check(actor.stone_hand.get_child(0).visible and actor.grip.R==1.,"stone follows palm independently")
				studio.set_playing(false)
				check("Sword" in actor.wearing and actor.grip[side]==1.,"pause completes draw "+side)
				check(lower.angle_to(rig.get_bone_pose_rotation(elbow))>rolled+.2,"forearm finishes draw "+side)
			studio.choose_clip(studio.ACTIONS.find("Swing"))
			for frame in 28:
				studio.seek(frame)
				var elbow := rig.get_bone_global_pose(rig.find_bone("ElbowR")).origin
				var hand := rig.get_bone_global_pose(rig.find_bone("HandR")).origin
				var knuckle := rig.get_bone_global_pose(rig.find_bone("Middle1R")).origin
				check((hand-elbow).angle_to(knuckle-hand)<deg_to_rad(30.),"Sword wrist frame %d"%frame)
				if frame==6:
					check(actor.arc_anchor().x>.7,"Sword wind-up")
				if frame==16:
					check(actor.arc_anchor().x<-.7,"Sword follow-through")
		if actor.thoom_preview():
			check(is_equal_approx(actor.preview_scale(),.8),"Thoom stature")
			for side in ["R","L"]:
				var item = "Sword" if side=="R" else "Moonstone"
				var hand = actor.skeleton
				var index_joint = hand.find_bone("Index1"+side)
				actor.set_grip(item,false,true)
				var spread = hand.get_bone_pose_rotation(index_joint)
				actor.curl_hand(.12,item)
				check(spread.angle_to(hand.get_bone_pose_rotation(index_joint))>.12,"web closes "+side)
				actor.set_grip(item,true,true)
		if studio.study in [studio.Traveler.FERN_CONCEPT, studio.Traveler.RIPPLE_CONCEPT]:
			studio.pose_at(2,.4)
			check(actor.lock_offset.length()>.00001 and actor.lock_offset.length()<.012,"Hair or crest follows stride")
			studio.hood.button_pressed = true
			check(actor.last_crown==Vector3.ZERO,"hood resets hair")
			studio.hood.button_pressed = false
		if studio.study==studio.Traveler.TIDE_CONCEPT:
			studio.pose_at(2,.4)
			check(actor.braids != null and actor.braids.tracking,"Tide curls follow stride")
			studio.hood.button_pressed = true
			check(not actor.braids.tracking,"Tide hood resets curls")
			studio.hood.button_pressed = false
		for slot in studio.slots:
			var field: OptionButton = studio.slots[slot]
			if field.disabled:
				continue
			for i in field.item_count:
				field.select(i)
				studio.dress()
				check(actor.skeleton.get_node("Outfit").mesh.get_surface_count()>0,"mesh "+field.text)
				if slot=="Mantle" and not studio.hood.disabled:
					studio.hood.button_pressed = true
					check(actor.hood_up if actor.painted else actor.hooded,"hood "+field.text)
					studio.hood.button_pressed = false
		for item in [studio.sword,studio.stone]:
			item.button_pressed = false
			item.button_pressed = true
		check(actor.holding_stone(),"stone restored")
		for i in studio.ACTIONS.size():
			studio.pose_at(i,.44)
			check(not studio.playing and studio.frame>0,"pose "+studio.clip.text)
			var before: int = studio.frame
			studio.step_frame(-1)
			check(studio.frame==before-1,"previous frame")
			studio.step_frame(1)
			check(studio.frame==before,"next frame")
			check(actor.arc_anchor().is_finite(),"posed hand")
		for title in ["Full","Face","Shoulders","Sword hand","Stone hand","Back","Game 18","Game 11"]:
			studio.view(title)
			if title.begins_with("Game"):
				check(studio.camera.near>=.5,"depth precision "+title)
				studio.zoom(.001)
				check(studio.camera.near<.01,"near plane follows zoom")
				studio.view(title)
			else:
				check(studio.camera.near<.01,"orthographic close-up")
			studio.zoom(.08)
			check(studio.camera.transform.is_finite(),"camera "+title)
	# Stepping between wardrobe previews, painted travellers and saved bodies keeps
	# the held items and leaves nothing of the last figure behind.
	var walker = studio.Traveler.new()
	studio.viewport.add_child(walker)
	walker.dress("","","white")
	walker.show_stone(true)
	for step in ["fen_f",studio.Traveler.TIDE_CONCEPT,"dwarf_m","elf_f","halfling_m*","zo_m","elf*"]:
		if step is int: walker.preview_fern(step)
		elif step.ends_with("*"): walker.set_body(step.trim_suffix("*"),true)
		else: walker.set_body(step)
		check(walker.painted==(step if step is String and not step.ends_with("*") else ""),"painted state %s"%step)
		check(walker.holding_stone(),"stone kept through %s"%step)
		check("Sword" in walker.wearing,"sword kept through %s"%step)
		check(walker.find_children("*","AnimationTree",false,false).size()==1,"one figure after %s"%step)
		walker.show_mending(1.)
		check(walker.skeleton.get_node("Outfit").material_overlay==walker.rim,"glow on %s"%step)
		walker.show_mending(0.)
	walker.free()
	studio.view("Shoulders")
	studio.pose_at(2,.4)
	studio.yaw = .6
	studio.zoom(.4)
	var span: float = studio.span
	check(studio.scenery==null,"town loaded only on demand")
	var shot: Transform3D = studio.camera.transform
	var paused: int = studio.frame
	var outfit: Array = studio.actor.wearing.duplicate()
	studio.town.button_pressed = true
	check(studio.scenery.visible and not studio.studio_lights.visible,"town visible under daylight")
	check(studio.camera.environment==studio.town_env and studio.town_env!=studio.studio_env,"daylight environment")
	check(studio.camera.transform==shot and studio.frame==paused and studio.actor.wearing==outfit,"town keeps shot and outfit")
	var tile = studio.scenery
	studio.step_model(1)
	check(tile.visible and studio.town.button_pressed,"town retained across models")
	studio.town.button_pressed = false
	check(not tile.visible and studio.studio_lights.visible and studio.camera.environment==studio.studio_env,"studio restored")
	studio.town.button_pressed = true
	check(studio.scenery==tile and tile.visible,"reuse one town tile")
	check(is_equal_approx(studio.yaw,.6) and is_equal_approx(studio.span,span),"camera retained")
	check(not studio.playing and studio.frame>0,"pose retained")
	print("Studio failures ",failures)
	quit(1 if failures else 0)
