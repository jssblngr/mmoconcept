extends SceneTree

const Book = preload("res://wardrobe.gd")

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
	running(studio)

# At a run each hand goes on in the line of its forearm, sword or no sword, and
# the forearm in front comes up past level.
func running(studio):
	var actor = studio.actor
	var rig: Skeleton3D = actor.skeleton
	studio.set_playing(false)
	studio.stone.button_pressed = false
	for armed in [true,false]:
		studio.sword.button_pressed = armed
		studio.choose_clip(2)
		for side in ["L","R"]:
			var bend := 0.0
			var top := -90.0
			for frame in range(0,studio.length,2):
				studio.seek(frame)
				var hand := rig.get_bone_global_pose(rig.find_bone("Hand"+side)).origin
				var forearm := hand-rig.get_bone_global_pose(rig.find_bone("Elbow"+side)).origin
				var palm := rig.get_bone_global_pose(rig.find_bone("Middle1"+side)).origin-hand
				bend = maxf(bend,rad_to_deg(palm.angle_to(forearm)))
				top = maxf(top,rad_to_deg(asin(forearm.normalized().y)))
			var label := "%s runs with %s %s" % [actor.painted,"a sword," if armed else "empty hands,",side]
			# An empty hand hangs at ease and half closes at a run (painted.gd let_hang), which
			# turns it up to 15.4 degrees. Before the arms were put right it was 40.
			var limit := 12.0 if armed and side=="R" else 16.0
			check(bend<limit,label+" wrist straight (%.1f)" % bend)
			check(top>12. and top<50.,label+" forearm up (%.1f)" % top)
	# A bow in that hand leans away from the face as the arm comes forward.
	actor.show_bow(true)
	var lean := INF
	for frame in range(0,studio.length,2):
		studio.seek(frame)
		var grip: Transform3D = rig.get_bone_global_pose(rig.find_bone("HandL"))*actor.bow.transform
		var tip: Vector3 = grip*Vector3(0,actor.bow.BACK,-actor.bow.HALF)
		if tip.y>rig.get_bone_global_pose(rig.find_bone("Head")).origin.y:
			lean = minf(lean,-tip.x/actor.stature())
	check(lean>.05,"%s runs with the bow clear of the face (%.2f)" % [actor.painted,lean])
	actor.show_bow(false)
	studio.stone.button_pressed = true
	studio.sword.button_pressed = true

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
		studio.model.select(index)
		studio.choose_model(index)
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
				check(studio.model.text=="Alder F  /  Original","female elf label")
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
				# The figures made of pieces know nothing of the garments made since (worn.gd),
				# so there is no hood on them to raise.
				var cut: String = studio.choice("Mantle") if slot=="Mantle" else ""
				var newer: bool = Book.ITEMS.has(cut) and not studio.Traveler.CUTS.has(cut)
				if slot=="Mantle" and not studio.hood.disabled and not newer:
					studio.hood.button_pressed = true
					check(actor.hooded,"hood "+field.text)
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
