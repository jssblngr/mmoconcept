# Imported animation contract. No world, input or renderer required.
extends SceneTree

const DT := 1.0/60
const Traveler = preload("res://traveler.gd")
const Player = preload("res://player.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	for cut in Traveler.CUTS:
		print("Garment ",cut)
		check_cut(cut)
	for cut in ["","ember","dusk"]:
		print("Elf garment ",cut)
		check_cut(cut,"elf")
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
	if cut in ["","ember","fern","tide","dusk"]:
		actor.dress(cut,"crown","white","oat","surf",cut!="")
		check(("Circlet" in actor.wearing)==(cut=="") and actor.hooded==(cut!=""),"headwear")
		check(("Hood" in actor.wearing)==(cut!="") and ("Hair" in actor.wearing)==(cut==""),"hood replaces hair")
		check("Linen" in actor.wearing,"Healer linen cut")
	var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
	if body.begins_with("dwarf_"):
		check(("Beard" in actor.wearing)==(body=="dwarf_m"),"dwarf beard with headwear")
	check(outfit.mesh.get_surface_count()==1,"single surface")
	check(outfit.skin.get_bind_count()==actor.skeleton.get_bone_count(),"all bones")
	for i in outfit.skin.get_bind_count():
		var bone := actor.skeleton.find_bone(outfit.skin.get_bind_name(i))
		check(bone>=0 and (actor.skeleton.get_bone_global_rest(bone)*outfit.skin.get_bind_pose(i)).is_equal_approx(Transform3D.IDENTITY),"inverse bind %d"%i)
	var state := Player.new()
	var rig := actor.skeleton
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
		for tick in 630:
			actor.pose(Vector2.DOWN*speed*DT,DT,state)
			var boot := rig.get_bone_global_pose(foot)
			var sole := boot*Vector3(0,-ankle_height,0)
			var slip := absf((sole.z-previous_z)/DT-speed)
			previous_z = sole.z
			if tick < 30:
				continue
			# Compare near-flat contacts only. Heel to toe spans 275 mm.
			if absf(sole.y)<.029 and absf(boot.basis.z.y)*.275<.04:
				drift += slip
				contacts += 1
			low = minf(low,sole.y)
			high = maxf(high,sole.y)
			if absf(sole.y)<.02:
				lateral = maxf(lateral,absf(sole.x-stance))
		drift /= maxi(contacts,1)
		print(speed," m/s, mean boot drift ", drift," m/s over ",contacts," contacts")
		check(contacts>140,"enough near-flat boot samples")
		check(drift < (.12 if speed==1.4 else .34 if speed==2.8 else .48),"boot drift")
		print(speed," m/s, ankle minus sole height range ",low," to ",high," lateral error ",lateral)
		check(low < .015 and low > -.025 and high > .07,"boot plants and lifts")
		check(lateral < .025,"stable stance width")
	actor.pose(Vector2.ZERO,0,state)
	state.cooldown = state.INTERVAL-.1
	actor.pose(Vector2.ZERO,DT,state)
	check(actor.arc_anchor().x>.7,"wind up")
	state.cooldown = state.INTERVAL-.24
	actor.pose(Vector2.ZERO,DT,state)
	check(actor.arc_anchor().x<-.7,"cross body")
	state.cooldown = 0
	state.flash = .2
	for tick in 8:
		actor.pose(Vector2.ZERO,DT,state)
	check(rig.get_bone_global_pose(head).origin.distance_to(rest.origin)>.04,"hit reaction")
	state.health = 0
	var heel := INF
	for tick in 75:
		actor.pose(Vector2.ZERO,DT,state)
		var ankle := rig.get_bone_global_pose(foot)
		heel = minf(heel,(ankle*Vector3(0,-.1,.08)).y)
	check(heel>-.025 and rig.get_bone_global_pose(head).origin.y<.25,"fall and hold")
	actor.pose(Vector2.ZERO,0,Player.new())
	check(rig.get_bone_global_pose(head).is_equal_approx(rest),"reset pose")
	actor.free()
