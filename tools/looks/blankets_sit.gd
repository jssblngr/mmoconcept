extends SceneTree
# Where every bone of the Human man is as he sits on the ground with a cup (game/sitting.gd), for blankets.py: the matrix
# that carries a place on the resting figure there. From game:
#   godot --headless -s ../tools/looks/blankets_sit.gd -- /tmp/sit.json
const CUP_DOWN := 33.0        # seconds: well settled, and between two mouthfuls

func _init():
	go()

func go():
	await process_frame
	var actor = load("res://traveler.gd").new()
	actor.set_body("human_m")
	root.add_child(actor)
	actor.dress("","","npc")
	var still = load("res://player.gd").new()
	var rest = load("res://sitting.gd").new()
	rest.begin(actor)
	while rest.time<CUP_DOWN:
		actor.pose(Vector2.ZERO,1/60.0,still,false)
	var bones: Skeleton3D = actor.skeleton
	var all := {}
	for i in bones.get_bone_count():
		var m: Transform3D = bones.get_bone_global_pose(i)*bones.get_bone_global_rest(i).affine_inverse()
		all[bones.get_bone_name(i)] = [m.basis.x.x,m.basis.y.x,m.basis.z.x,m.origin.x,m.basis.x.y,m.basis.y.y,m.basis.z.y,m.origin.y,m.basis.x.z,m.basis.y.z,m.basis.z.z,m.origin.z]
	var f := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify(all))
	f.close()
	actor.free()
	quit()
