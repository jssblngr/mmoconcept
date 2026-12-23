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
	check_braids()
	for mode in [Traveler.FERN_CONCEPT,Traveler.TIDE_CONCEPT,Traveler.ZO_CONCEPT,Traveler.THOOM_CONCEPT,
			Traveler.STARS_CONCEPT,Traveler.RUST_CONCEPT,Traveler.BRACKEN_CONCEPT,Traveler.ASTER_CONCEPT,
			Traveler.CAIRN_CONCEPT,Traveler.RIPPLE_CONCEPT]:
		check_fern(mode)
	for cut in Traveler.CUTS:
		print("Garment ",cut)
		if cut in ["host","loom","factor","care"]:
			check_neighbor(cut)
		else:
			check_cut(cut)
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

func check_hood(actor,hood: Array,scalp: float,seam := 0.0):
	var motion = actor.hood_motion
	check(motion!=null,"hood spring attached")
	if not motion:
		return
	var rig: Skeleton3D = actor.skeleton
	var skin: Skin = rig.get_node("Outfit").skin
	var crown := 0
	for i in hood[Mesh.ARRAY_VERTEX].size():
		if hood[Mesh.ARRAY_VERTEX][i].y>hood[Mesh.ARRAY_VERTEX][crown].y:
			crown=i
	check(absf(hood[Mesh.ARRAY_VERTEX][crown].y-scalp-seam)<.013,"crown clearance")
	check(skin.get_bind_name(hood[Mesh.ARRAY_BONES][4*crown])=="Head" and hood[Mesh.ARRAY_WEIGHTS][4*crown]>.999,"crown pinned")
	motion.advance(rig,Vector2.ZERO,0.,0.)
	var rest: Vector3 = motion.offset[0]
	for frame in 15:
		motion.advance(rig,Vector2.UP*4.*DT,frame*.04,DT)
	check(motion.offset[0].distance_to(rest)>.003 and motion.offset[0]!=motion.offset[1],"cloth responds to run and turn")
	for frame in 45:
		motion.advance(rig,Vector2.ZERO,.56,DT)
	check(motion.offset[0].distance_to(rest)<.001,"hood settles")
	motion.advance(rig,Vector2.ONE,0.,.5)
	check(motion.offset[0]==rest,"reset after stall")

# Check the dressed mesh rather than just the source library. The folded
# tips need wool outside them on both sides of the head.
func check_ears(face: Array,hood: Array,dressed: Array,label: String):
	var points: PackedVector3Array = face[Mesh.ARRAY_VERTEX]
	var cloth: PackedVector3Array = hood[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = hood[Mesh.ARRAY_INDEX]
	for sign_x in [-1.,1.]:
		var tip := 0
		for i in points.size():
			if sign_x*points[i].x>sign_x*points[tip].x:
				tip=i
		var folded: Vector3 = dressed[Mesh.ARRAY_VERTEX][tip]
		check(absf(points[tip].x)>.16 and absf(folded.x)<.10,"fold ear without changing original "+label)
		var covered := false
		for i in range(0,index.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(folded,Vector3.RIGHT*sign_x,cloth[index[i]],cloth[index[i+1]],cloth[index[i+2]])
			if hit!=null and folded.distance_to(hit)>.004:
				covered=true
				break
		check(covered,"cloth outside ear on "+label)

# A human resident is one of the two painted figures in their own colours.
func check_neighbor(cut: String):
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress(cut,"")
	var colours: Array = Traveler.RESIDENTS[cut]
	check(actor.painted==colours[3] and actor.wearing==["Painted"],"painted neighbor "+cut)
	var paint = actor.skeleton.get_node("Outfit").material_override
	check(paint is ShaderMaterial and paint.get_shader_parameter("wool").is_equal_approx(Color(colours[0])),"own colours "+cut)
	var other := Traveler.new()
	root.add_child(other)
	other.dress(cut,"")
	check(other.skeleton.get_node("Outfit").material_override==paint,"one paint between two "+cut)
	other.free()
	for clip in Traveler.CLIPS:
		check(actor.player.has_animation(clip),clip)
	actor.dress("","","flax")
	check(actor.skeleton.get_node("Outfit").material_override==null,"a traveller keeps the painter's colours")
	actor.free()

# Residents who are not human are the only ones still dressed in pieces (0.57).
func check_cut(cut: String, body := "elf"):
	var actor := Traveler.new()
	root.add_child(actor)
	actor.set_body(body,true)
	actor.dress(cut,"")
	check(actor.body==("elf" if cut=="reed" else body),"body")
	if cut in ["","ember","fern","tide","dusk"]:
		actor.dress(cut,"crown","white","oat","surf",cut!="")
		check(("Circlet" in actor.wearing)==(cut=="") and actor.hooded==(cut!=""),"headwear")
		check(("Hood" in actor.wearing)==(cut!="") and ("Hair" in actor.wearing)==(cut==""),"hood replaces hair")
		check("Linen" in actor.wearing,"Healer linen cut")
	var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
	if body.begins_with("dwarf_"):
		check(("Beard" in actor.wearing)==(body=="dwarf_m"),"dwarf beard with headwear")
	check(outfit.mesh.get_surface_count()==1,"expected surfaces")
	check(outfit.skin.get_bind_count()==actor.skeleton.get_bone_count(),"all bones")
	if actor.hooded:
		var library := Character.pieces(body)
		check_hood(actor,library.Hood,preload("res://hood_motion.gd").top(library.Skin[Mesh.ARRAY_VERTEX]),.015)
		if body=="elf":
			check_ears(library.Skin,library.Hood,outfit.mesh.surface_get_arrays(0),body)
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
	# A concept is dressed over the frame of pieces, whoever it was put on.
	actor.show_stone(true)
	actor.preview_fern(concept)
	outfit = actor.skeleton.get_node("Outfit")
	var palm: Node3D = actor.stone_hand.get_child(0)
	check(mantle in actor.wearing and actor.attire[0]=="","cosmetic mantle only")
	check(outfit.mesh.get_surface_count()==1,"Fern and sword merged")
	var data := outfit.mesh.surface_get_arrays(0)
	if actor.zo_preview():
		var parts: Dictionary = Traveler.Fern.variant(mantle).parts
		var original_count: int = data[Mesh.ARRAY_VERTEX].size()
		actor.preview_cuffs = false
		actor.redress_preview()
		var bare := outfit.mesh.surface_get_arrays(0)
		check("Cuffs" not in actor.wearing and original_count-bare[Mesh.ARRAY_VERTEX].size()==parts.Cuffs[Mesh.ARRAY_VERTEX].size(),"Zo cuffs remove independently")
		actor.preview_cuffs = true
		actor.redress_preview()
		check("Cuffs" in actor.wearing and outfit.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==data[Mesh.ARRAY_VERTEX],"Zo cuffs restore")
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
	check(outfit.skin.get_bind_count()==(48 if actor.paired_preview() else 46),"finger and garment joints on "+mantle)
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
	if actor.articulated_grip():
		var idle_state := Player.new()
		actor.pose(Vector2.ZERO,0,idle_state)
		for side in ["R","L"]:
			var hand := rig.find_bone("Hand"+side)
			var resting := rig.get_bone_pose_rotation(hand)
			actor.pose(Vector2.ZERO,0,idle_state)
			check(resting.is_equal_approx(rig.get_bone_pose_rotation(hand)),"Resting wrist stays stable "+side)
	actor.preview_hood(true)
	check(actor.hooded and "Hair" not in actor.wearing and "Sword" not in actor.wearing,"hood without sword")
	if actor.dwarf_preview():
		check(("Beard" in actor.wearing)==(mantle=="Bracken"),"Dwarf beard under hood")
	var library: Dictionary = Traveler.Fern.variant(mantle).parts
	var hooded_mesh := outfit.mesh.surface_get_arrays(0)
	var surface_kind: PackedVector2Array = hooded_mesh[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = hooded_mesh[Mesh.ARRAY_COLOR]
	var masked_hood := 0
	for i in surface_kind.size():
		if surface_kind[i].x>2.5 and colors[i].a<.99:
			masked_hood+=1
	check(masked_hood==0,"mantle dynamics exclude the hood on "+mantle)
	var expected: int = data[Mesh.ARRAY_INDEX].size()
	for removed in ["Hair","DrapedPlaits","Sword",mantle]:
		if not library.has(removed) or (removed==mantle and not library.has("RaisedMantle")):
			continue
		expected -= library[removed][Mesh.ARRAY_INDEX].size()
	for added in ["Hood","RaisedMantle"]:
		if not library.has(added):
			continue
		expected += library[added][Mesh.ARRAY_INDEX].size()
	check(hooded_mesh[Mesh.ARRAY_INDEX].size()==expected,"replace folded collar on "+mantle)
	var crown := outfit.mesh.get_aabb().end.y
	var scalp := preload("res://hood_motion.gd").top(library.Face[Mesh.ARRAY_VERTEX])
	check(crown>scalp and crown-scalp<.013,"fitted crown on "+mantle+" gap "+str(crown-scalp))
	check_hood(actor,library.Hood,scalp)
	if mantle in ["Stars","Rust"]:
		check_ears(library.Face,library.Hood,hooded_mesh,mantle)
	if mantle in ["Thoom","Ripple"]:
		var opening := 0
		for point in library.Hood[Mesh.ARRAY_VERTEX]:
			if absf(point.x)>.195 and absf(point.y-1.64)<.034:
				check(point.z>-.062,"clear lateral eye on Thoom")
				opening+=1
		check(opening>0,"sampled Thoom eye surround")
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
	if actor.paired_preview():
		var other: String = {"Stars":"Rust","Rust":"Stars","Bracken":"Aster","Aster":"Bracken"}[mantle]
		var runner := Player.new()
		for cut in [other,"",mantle]:
			actor.cycle_cloak_cut()
			check(actor.outfit_motion.cut==cut and (not cut or cut in actor.wearing),mantle+" cloak "+cut)
			for frame in 30:
				actor.pose(Vector2.UP*4.4*DT,DT,runner)
			check(actor.arc_anchor().is_finite() and palm.visible and "Sword" in actor.wearing,"armed run "+mantle)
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
		if mantle in ["Cairn","Ripple"]:
			var expected_indices: int = plain[Mesh.ARRAY_INDEX].size()+library.Circlet[Mesh.ARRAY_INDEX].size()+library.Yoke[Mesh.ARRAY_INDEX].size()
			if cut in ["ember","dusk"]:
				expected_indices += library.Train[Mesh.ARRAY_INDEX].size()
			check(outfit.mesh.get_surface_count()==1 and outfit.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==expected_indices,"fitted "+cut+" on "+mantle)
			actor.dress(cut,"crown","white","oat","surf",true)
			check("Hood" in actor.wearing and "Hair" not in actor.wearing and "Circlet" not in actor.wearing,"hood with "+cut+" on "+mantle)
		if mantle in ["Bracken","Aster"]:
			check(outfit.mesh.get_surface_count()==1 and actor.outfit_motion.cut==Traveler.CUTS[cut],"fitted "+cut+" with cloak motion on "+mantle)
			check(("Beard" in actor.wearing)==(mantle=="Bracken"),"beard with "+cut+" on "+mantle)
			actor.dress(cut,"crown","white","oat","surf",true)
			check("Hood" in actor.wearing and "Hair" not in actor.wearing and "Circlet" not in actor.wearing,"hood with "+cut+" on "+mantle)
			check(("Beard" in actor.wearing)==(mantle=="Bracken"),"beard with hooded "+cut+" on "+mantle)
	actor.dress("ember","crown","white","oat","surf",true)
	check(actor.hooded and "Hair" not in actor.wearing and "Ember" in actor.wearing,"hood")
	actor.dress("","","flax","slate","hide")
	var state := Player.new()
	var scale_factor: float = {"Zo":1.2,"Thoom":.8,"Cairn":1.2,"Ripple":.8,"Bracken":.8,"Aster":.8}.get(mantle,1.0)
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
	check(actor.painted=="human_m" and actor.model.scale.is_equal_approx(Vector3.ONE) and actor.arm_offsets.is_empty(),"standard proportions restored")
	check(actor.holding_stone(),"own stone back in hand")
	check(original==actor.skeleton.get_node("Outfit").mesh,"own figure restored")
	actor.preview_fern(concept)
	actor.set_body("elf_f")
	check(actor.painted=="elf_f" and actor.holding_stone(),"plain F7 leaves the preview with the stone")
	actor.free()

# Sample identical baked clips with and without the secondary motion.
func check_mantle_motion():
	var actor := Traveler.new()
	var reference := Traveler.new()
	for figure in [actor,reference]:
		root.add_child(figure)
		figure.set_body("elf",true)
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
		var folds: Array = actor.drape.folds
		check(folds[0].distance_to(folds[1])>.0001,"independent shoulder motion "+cut)
		check(folds[2].length()>.001 and folds[2].length()<.075,"back panel response "+cut)
		check(folds[0].length()<.04 and folds[1].length()<.04,"shoulder travel "+cut)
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
	for fold in actor.drape.folds:
		check(fold==Vector3.ZERO,"unequip clears secondary cloth motion")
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

func check_braids():
	var actor := Traveler.new()
	root.add_child(actor)
	var state := Player.new()
	for mode in [Traveler.CAIRN_CONCEPT,Traveler.CAIRN_GEAR]:
		actor.preview_fern(mode)
		actor.dress("","")
		actor.pose(Vector2.ZERO,0.,state,false)
		var peaks := [[0.,0.,0.,0.],[0.,0.,0.,0.],[0.,0.,0.,0.,0.]]
		var difference := 0.
		var strands := actor.braids.strands
		for frame in 90:
			actor.rotation.y = frame*.014
			actor.pose(Vector2.UP*4.1*DT,DT,state,false)
			for strand in strands:
				var rear: bool = strand.id==2
				var fit := Traveler.BraidMotion.BACK_FIT if rear else Traveler.BraidMotion.FRONT_FIT
				for i in strand.offsets.size():
					var pos: Vector3 = strand.offsets[i]
					var peak: Array = peaks[strand.id]
					peak[i] = maxf(peak[i],pos.length())
					check(pos.length()<=fit[i].x+.00001,"bounded braid motion")
					check(pos.z>=0. if rear else pos.z<=0.,"braid stays outside support")
			difference = maxf(difference,strands[0].offsets[-1].distance_to(strands[1].offsets[-1]))
		for peak in peaks:
			check(peak.min()>.0001 and peak[-1]>peak[0],"full braid moves with stronger tip response")
		check(difference>.005,"independent front braids")
		actor.pose(Vector2.ZERO,DT,state,false)
		for strand in strands:
			check(strand.offsets[-1].length()>.0001,"braid follows stop")
		for frame in 150:
			actor.pose(Vector2.ZERO,DT,state,false)
		for strand in strands:
			for offset in strand.offsets:
				check(offset.length()<.002,"braid settles")
		actor.pose(Vector2.UP,1.,state,false)
		check(not actor.braids.tracking,"skip discontinuous frame")
	actor.dress("ember","")
	for frame in 10:
		actor.pose(Vector2.UP*.06,DT,state,false)
	actor.dress("ember","","white","oat","surf",true)
	check(not actor.braids.tracking,"hood resets braids")
	for strand in actor.braids.strands:
		for offset in strand.offsets:
			check(offset==Vector3.ZERO,"hood clears each link")
	actor.preview_fern(Traveler.ZO_CONCEPT)
	check(actor.braids==null,"no braid driver on other outfits")
	actor.free()
