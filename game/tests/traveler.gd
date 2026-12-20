# Imported animation contract. No world, input or renderer required.
extends SceneTree

const DT := 1.0/60
const Traveler = preload("res://traveler.gd")
const Player = preload("res://player.gd")
const Character = preload("res://character.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	check_mantle_motion()
	for mode in [Traveler.FERN_CONCEPT,Traveler.TIDE_CONCEPT,Traveler.ZO_CONCEPT,Traveler.THOOM_CONCEPT,
			Traveler.STARS_CONCEPT,Traveler.RUST_CONCEPT]:
		check_fern(mode)
	for cut in Traveler.CUTS:
		print("Garment ",cut)
		check_cut(cut)
	for cut in ["","ember","dusk"]:
		print("Elf garment ",cut)
		check_cut(cut,"elf")
	check_cut("fern","human_new")
	for body in ["halfling_m","halfling_f"]:
		for cut in ["","ember","dusk"]:
			print(body," garment ",cut)
			check_cut(cut,body)
	for body in ["dwarf_m","dwarf_f"]:
		for cut in ["","ember","fern","dusk","tide"]:
			print(body," garment ",cut)
			check_cut(cut,body)
	print("Traveler checks, failures = ",failures)
	quit(1 if failures else 0)

func check_cut(cut: String, body := "human"):
	var actor := Traveler.new()
	root.add_child(actor)
	actor.set_body(body)
	actor.dress(cut,"")
	check(actor.body==("elf" if cut=="reed" else body),"body")
	if body=="human_new":
		actor.dress(cut,"crown","white","oat","surf",true)
		check(not actor.hooded and actor.wearing==["HumanNew","Sword"],"fixed outfit")
	elif cut in ["","ember","fern","tide","dusk"]:
		actor.dress(cut,"crown","white","oat","surf",cut!="")
		check(("Circlet" in actor.wearing)==(cut=="") and actor.hooded==(cut!=""),"headwear")
		check(("Hood" in actor.wearing)==(cut!="") and ("Hair" in actor.wearing)==(cut==""),"hood replaces hair")
		check("Linen" in actor.wearing,"Healer linen cut")
	var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
	if body.begins_with("dwarf_"):
		check(("Beard" in actor.wearing)==(body=="dwarf_m"),"dwarf beard with headwear")
	check(outfit.mesh.get_surface_count()==(2 if body=="human_new" else 1),"expected surfaces")
	check(outfit.skin.get_bind_count()==actor.skeleton.get_bone_count(),"all bones")
	for i in outfit.skin.get_bind_count():
		var bone := actor.skeleton.find_bone(outfit.skin.get_bind_name(i))
		check(bone>=0 and (actor.skeleton.get_bone_global_rest(bone)*outfit.skin.get_bind_pose(i)).is_equal_approx(Transform3D.IDENTITY),"inverse bind %d"%i)
	var state := Player.new()
	var rig := actor.skeleton
	# Lengths below were set on the human and scale with a smaller skeleton.
	var size: float = Character.STATURE[Character.RIGS[body]]
	var reach: float = Character.REACH[Character.RIGS[body]]
	# A short leg at the same speed plants for less of each stride, so fewer
	# samples are flat and more of them fall on the edges of a contact.
	var short := size<.9
	for clip in Traveler.CLIPS:
		check(actor.player.has_animation(clip),clip)
	var foot := rig.find_bone("BootL")
	var head := rig.find_bone("Head")
	# Measure from this rig's own ankle height and stance, not fixed numbers.
	var ankle_height := rig.get_bone_global_rest(foot).origin.y
	var stance := rig.get_bone_global_rest(foot).origin.x
	actor.pose(Vector2.ZERO,0,state)
	var rest := rig.get_bone_global_pose(head)
	for speed in [1.4,2.8,6.5]:
		actor.pose(Vector2.ZERO,0,state)
		var previous_z := 0.0
		var drift := 0.0
		var contacts := 0
		var low := INF
		var high := -INF
		var lateral := 0.0
		var planted := []
		for tick in 630:
			actor.pose(Vector2.DOWN*speed*DT,DT,state)
			var boot := rig.get_bone_global_pose(foot)
			# In the world: a body can be drawn larger or smaller than its skeleton.
			var sole := actor.model.transform*(boot*Vector3(0,-ankle_height,0))
			var pace := (sole.z-previous_z)/DT
			var slip := absf(pace-speed)
			previous_z = sole.z
			if tick < 30:
				continue
			if absf(sole.y)<.01*size:
				planted.append(pace)
			# Compare near-flat contacts only. Heel to toe spans 275 mm.
			if absf(sole.y)<.029*size and absf(boot.basis.z.y)*.275<.04:
				drift += slip
				contacts += 1
			low = minf(low,sole.y)
			high = maxf(high,sole.y)
			if absf(sole.y)<.02*size:
				lateral = maxf(lateral,absf(sole.x-stance*actor.model.scale.x))
		drift /= maxi(contacts,1)
		print(speed," m/s, mean boot drift ", drift," m/s over ",contacts," contacts")
		check(contacts>(100 if short else 140),"enough near-flat boot samples")
		check(drift < (.12 if speed==1.4 else (.36 if short else .34) if speed==2.8 else (.54 if short else .48)),"boot drift")
		# A planted boot passes under the body at the speed of travel.
		planted.sort()
		var middle: float = planted[planted.size()/2]
		print(speed," m/s, planted boot passes at ",middle," m/s")
		check(speed==2.8 or absf(middle-speed)<.04*speed,"stride matches the clip")
		print(speed," m/s, ankle minus sole height range ",low," to ",high," lateral error ",lateral)
		check(low < .015 and low > -.025 and high > .07*size,"boot plants and lifts")
		check(lateral < .025,"stable stance width")
	actor.pose(Vector2.ZERO,0,state)
	state.cooldown = state.INTERVAL-.1
	actor.pose(Vector2.ZERO,DT,state)
	check(actor.arc_anchor().x>.7*reach,"wind up")
	state.cooldown = state.INTERVAL-.24
	actor.pose(Vector2.ZERO,DT,state)
	check(actor.arc_anchor().x<-.7*reach,"cross body")
	state.cooldown = 0
	state.flash = .2
	for tick in 8:
		actor.pose(Vector2.ZERO,DT,state)
	check(rig.get_bone_global_pose(head).origin.distance_to(rest.origin)>.04*size,"hit reaction")
	state.health = 0
	var heel := INF
	for tick in 75:
		actor.pose(Vector2.ZERO,DT,state)
		var ankle := rig.get_bone_global_pose(foot)
		heel = minf(heel,(ankle*(Vector3(0,-.1,.08)*size)).y)
	check(heel>-.025 and rig.get_bone_global_pose(head).origin.y<.25,"fall and hold")
	actor.pose(Vector2.ZERO,0,Player.new())
	check(rig.get_bone_global_pose(head).is_equal_approx(rest),"reset pose")
	actor.free()

func check_fern(concept: int):
	var gear := concept+1
	var mantle: String = Traveler.STYLES[concept]
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax","slate","hide")
	var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
	var original := outfit.mesh
	actor.show_stone(true)
	var palm: Node3D = actor.stone_hand.get_child(0)
	var standard := palm.transform
	actor.preview_fern(concept)
	check(mantle in actor.wearing and actor.attire[0]=="","cosmetic mantle only")
	check(outfit.mesh.get_surface_count()==1,"Fern and sword merged")
	var data := outfit.mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var used := {}
	for i in range(0,weights.size(),4):
		var total := 0.0
		for j in range(i,i+4):
			total += weights[j]
			if weights[j]>0:
				used[joints[j]] = true
		check(absf(total-1.0)<.001,"Fern weights")
	for i in outfit.skin.get_bind_count():
		check(used.has(i),"Fern joint %d" % i)
	# Measure the posed hand. The imported vertices are now open at rest.
	var rig := actor.skeleton
	var transforms := []
	for i in outfit.skin.get_bind_count():
		var bone := rig.find_bone(outfit.skin.get_bind_name(i))
		transforms.append(rig.get_bone_global_pose(bone)*outfit.skin.get_bind_pose(i))
	var grip := rig.get_bone_global_pose(rig.find_bone("HandR"))*Vector3(0,-.082,-.029)
	var contacts := 0
	for i in data[Mesh.ARRAY_VERTEX].size():
		var point: Vector3 = data[Mesh.ARRAY_VERTEX][i]
		if point.x<.19 or point.y>.9:
			continue
		var posed := Vector3.ZERO
		for j in range(4*i,4*i+4):
			posed += (transforms[joints[j]]*point)*weights[j]
		if posed.distance_to(grip)<.035:
			contacts += 1
	check(contacts>20,"posed fingers around sword grip")
	check(outfit.skin.get_bind_count()==(48 if actor.elf_preview() else 46),"finger and garment joints on "+mantle)
	# Both thumbs oppose the fingers across the centre of their palms.
	for side in ["L","R"]:
		var wrist := rig.get_bone_global_pose(rig.find_bone("Hand"+side))
		var tip := rig.get_bone_global_pose(rig.find_bone("Thumb3"+side))
		var local := wrist.affine_inverse()*tip.origin
		check((local.x if side=="L" else -local.x)>.018,"thumb wraps "+side)
	var orb: Dictionary = Traveler.Fern.items.Moonstone.duplicate()
	var samples: Dictionary = Traveler.Fern.contacts.Moonstone
	var normal := Traveler.Fern.solve(orb,samples)
	orb.radius_mm = minf(33.4,orb.radius_mm+2.0)
	var larger := Traveler.Fern.solve(orb,samples)
	check(not larger.is_empty() and larger.limits.Thumb<normal.limits.Thumb,"larger orb stops thumb earlier")
	check(not larger.is_empty() and larger.limits.Index==normal.limits.Index,"independent finger limits")
	orb.radius_mm = 80
	check(Traveler.Fern.solve(orb,samples).is_empty(),"reject impossible grip")
	var closed := {}
	for joint in Traveler.Fern.rotations:
		closed[joint] = rig.get_bone_pose_rotation(rig.find_bone(joint))
	actor.preview_blade(true)
	check("Sword" not in actor.wearing,"sword hidden")
	actor.finger_motion.R.custom_step(.095)
	check(actor.grip.R>.12 and actor.grip.R<1.0 and actor.grip.L==1.0,"independent partial grip")
	actor.show_stone(false)
	for tween in actor.finger_motion.values():
		tween.custom_step(.25)
	for joint in closed:
		var rotation := rig.get_bone_pose_rotation(rig.find_bone(joint))
		check(rotation.angle_to(closed[joint])>.01,"opens "+joint)
	actor.preview_hood(true)
	check(actor.hooded and "Hair" not in actor.wearing and "Sword" not in actor.wearing,"hood without sword")
	var library: Dictionary = Traveler.Fern.variant(mantle).parts
	var hooded_mesh := outfit.mesh.surface_get_arrays(0)
	var expected: int = data[Mesh.ARRAY_INDEX].size()
	for removed in ["Hair","Sword",mantle]:
		if not library.has(removed) or (removed==mantle and not library.has("RaisedMantle")):
			continue
		expected -= library[removed][Mesh.ARRAY_INDEX].size()
	for added in ["Hood","RaisedMantle"]:
		if not library.has(added):
			continue
		expected += library[added][Mesh.ARRAY_INDEX].size()
	check(hooded_mesh[Mesh.ARRAY_INDEX].size()==expected,"replace folded collar on "+mantle)
	var crown := outfit.mesh.get_aabb().end.y
	check(absf(crown-{"Fern":1.754,"Tide":1.739,"Zo":1.793,"Thoom":1.795,"Stars":1.866,"Rust":1.866}[mantle])<.002,"fitted crown on "+mantle)
	actor.preview_hood(false)
	check("Hair" in actor.wearing and not actor.hooded,"lower hood on "+mantle)
	actor.preview_hood(true)
	actor.dress("fern","","flax","slate","hide",false)
	check(not actor.hooded,"equipped mantle takes over from preview hood")
	actor.dress("","","flax","slate","hide")
	actor.preview_blade(false)
	actor.show_stone(true)
	check("Sword" not in actor.wearing and palm.visible==Traveler.Fern.can_show("Moonstone",actor.grip.L),"clearance while drawing")
	for tween in actor.finger_motion.values():
		tween.custom_step(.25)
	check("Sword" in actor.wearing and palm.visible,"both items drawn")
	for joint in closed:
		check(rig.get_bone_pose_rotation(rig.find_bone(joint)).is_equal_approx(closed[joint]),"closes "+joint)
	var fitted := palm.transform
	check(actor.stone_hand.bone_name=="HandL" and palm.position.x>0 and palm.scale.x<1,"stone inside palm")
	if actor.elf_preview():
		var other := "Rust" if mantle=="Stars" else "Stars"
		var runner := Player.new()
		for cut in [other,"",mantle]:
			actor.cycle_elf_cut()
			check(actor.elf_motion.cut==cut and (not cut or cut in actor.wearing),"Elf cloak "+cut)
			for frame in 30:
				actor.pose(Vector2.UP*4.4*DT,DT,runner)
			check(actor.arc_anchor().is_finite() and palm.visible and "Sword" in actor.wearing,"armed Elf run")
			for side in ["L","R"]:
				var panel := rig.find_bone("Panel"+side)
				check(panel>=0 and rig.get_bone_parent(panel)==rig.find_bone("Cape"),"cloak attachment")
				check(rig.get_bone_global_pose(panel).is_finite(),"cloak pose")
	actor.preview_fern(gear)
	check(mantle not in actor.wearing,"equipped mantle slot")
	var plain := outfit.mesh.surface_get_arrays(0)
	check(plain[Mesh.ARRAY_VERTEX].size()<data[Mesh.ARRAY_VERTEX].size(),"mantle removed")
	actor.show_stone(false)
	actor.dress("","","rust","oat","surf")
	actor.show_stone(true)
	check(palm.transform.is_equal_approx(fitted),"stone survives wardrobe changes")
	check(plain[Mesh.ARRAY_TEX_UV2]!=outfit.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2],"dyes")
	for cut in ["ember","fern","dusk","tide"]:
		actor.dress(cut,"crown","white","oat","surf")
		check("Circlet" in actor.wearing and Traveler.CUTS[cut] in actor.wearing,"swap "+cut+" on "+mantle)
		check(outfit.mesh.get_surface_count() in [1,2],"merged outfit with "+cut)
	actor.dress("ember","crown","white","oat","surf",true)
	check(actor.hooded and "Hair" not in actor.wearing and "Ember" in actor.wearing,"hood")
	actor.dress("","","flax","slate","hide")
	var state := Player.new()
	var scale_factor: float = {"Zo":1.2,"Thoom":.8}.get(mantle,1.0)
	check(is_equal_approx(actor.model.scale.x,scale_factor),"preview height "+mantle)
	for speed in [0.0,1.4,6.5]:
		for frame in 12:
			actor.pose(Vector2.UP*speed*DT,DT,state)
	state.cooldown = state.INTERVAL-.2
	actor.pose(Vector2.ZERO,DT,state)
	check(actor.arc_anchor().is_finite(),"swing "+mantle)
	state.cooldown = 0
	state.flash = .2
	actor.pose(Vector2.ZERO,DT,state)
	state.health = 0
	for frame in 75:
		actor.pose(Vector2.ZERO,DT,state)
	check(rig.get_bone_global_pose(rig.find_bone("Head")).origin.y<.25,"fall "+mantle)
	for index in actor.arm_offsets:
		check(rig.get_bone_pose_position(index).is_equal_approx(actor.arm_offsets[index]),"arm proportions "+mantle)
	actor.preview_fern(0)
	check(actor.model.scale.is_equal_approx(Vector3.ONE) and actor.arm_offsets.is_empty(),"standard proportions restored")
	check(palm.transform.is_equal_approx(standard),"standard stone restored")
	actor.preview_fern(concept)
	actor.set_body("elf")
	check(palm.transform.is_equal_approx(standard),"plain F7 restores stone")
	actor.set_body("human")
	check(original==outfit.mesh,"original human restored")
	actor.free()

# Sample identical baked clips with and without the secondary motion.
func check_mantle_motion():
	var actor := Traveler.new()
	var reference := Traveler.new()
	root.add_child(actor)
	root.add_child(reference)
	var state := Player.new()
	var bone := actor.skeleton.find_bone("Cape")
	var peak := {}
	for cut in ["ember","dusk","fern","tide"]:
		for person in [actor,reference]:
			person.dress(cut,"")
			person.pose(Vector2.ZERO,0,state,false)
		reference.fit_mantle(0)
		for tick in 90:
			for person in [actor,reference]:
				person.rotation.y = tick*.02
				var step: Vector3 = person.basis*Vector3.FORWARD*4.0*DT
				person.pose(Vector2(step.x,-step.z),DT,state,false)
		var a := actor.skeleton.get_bone_pose_rotation(bone)
		var b := reference.skeleton.get_bone_pose_rotation(bone)
		peak[cut] = a.angle_to(b)
		check(peak[cut]>.02 and peak[cut]<.21,"bounded mantle movement "+cut)
		check(actor.arc_anchor().is_equal_approx(reference.arc_anchor()),"unchanged weapon reach "+cut)
		for tick in 120:
			actor.pose(Vector2.ZERO,DT,state,false)
			reference.pose(Vector2.ZERO,DT,state,false)
			if tick==0:
				check(actor.drape.swing.length()>.04,"inertia on stopping "+cut)
		check(actor.drape.swing==Vector3.ZERO,"mantle settles "+cut)
		check(actor.skeleton.get_bone_pose_rotation(bone).is_equal_approx(
			reference.skeleton.get_bone_pose_rotation(bone)),"returns to clip "+cut)
	check(peak.ember>peak.fern and peak.dusk>peak.tide,"short cuts swing less")
	actor.pose(Vector2.UP*.06,DT,state,false)
	actor.dress("","")
	check(actor.drape.swing==Vector3.ZERO and actor.cape_amount==0,"unequip clears motion")
	actor.free()
	reference.free()
	var spring := preload("res://mantle_motion.gd").new()
	for hz in [30,60,120]:
		for tick in hz:
			spring.advance(Vector3.FORWARD*4,3,1.0/hz)
		check(spring.swing.distance_to(Vector3(-.036,.087,.222))<.002,"stable at %d Hz"%hz)
		spring.advance(Vector3.ZERO,0,.25)
		check(spring.swing==Vector3.ZERO and spring.rate==Vector3.ZERO,"reset after a pause")
	spring.advance(Vector3.FORWARD*100,0,DT)
	check(spring.swing==Vector3.ZERO,"ignore position corrections")
