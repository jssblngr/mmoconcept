extends SceneTree
# How each body's bones stand in every movement a skirt has to follow (wear_moves.py runs this). From game/:
#   godot --headless -s ../tools/looks/wear_moves.gd -- out.json
# By body: a name for each pose, and for each bone of the names given its place then, from where it is at rest: twelve numbers, rows of
# a turn and a step.
const Traveler = preload("res://traveler.gd")
const NAMES := ["Hips","Chest","ThighL","ShinL","BootL","ThighR","ShinR","BootR"]
const BODIES := ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f","zo_m","zo_f","thoom_m","thoom_f","fen_m","fen_f"]

func _init():
	go.call_deferred()

func go():
	var out := {"names":NAMES}
	for body in BODIES:
		var s := Traveler.new()
		s.set_body(body)
		s.geared = true
		root.add_child(s)
		s.dress("","","","","",false,false,"")
		s.arm("Sword")
		var man = preload("res://player.gd").new()
		var poses := {}
		var bones: Skeleton3D = s.skeleton
		for pace in [0.0,1.5,3.0,5.0]:
			for i in 40:
				s.pose(Vector2(0,pace/60),1.0/60,man,false)
			var many := 16 if pace else 4
			for i in many:
				# One whole step of each foot in so many pictures.
				var was: float = s.phase
				var gone := 0.0
				while pace and gone<1.0/many:
					s.pose(Vector2(0,pace/240),1.0/240,man,false)
					gone += fposmod(s.phase-was,1.0)
					was = s.phase
				if not pace:
					for j in 20:
						s.pose(Vector2.ZERO,1.0/30,man,false)
				poses["%s%d" % [{0.0:"stand",1.5:"walk",3.0:"jog",5.0:"run"}[pace],i]] = at(bones)
		for pace in [0.0,5.0]:
			for i in 8:
				man.cooldown = man.INTERVAL-.05*(i+1)
				for j in 12:
					s.pose(Vector2(0,pace/60),1.0/60,man,false)
				poses[("swing%d" if not pace else "charge%d") % i] = at(bones)
		out[body] = poses
		s.free()
	FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()

func at(bones: Skeleton3D) -> Array:
	var all := []
	for name in NAMES:
		var i := bones.find_bone(name)
		var t := bones.get_bone_global_pose(i)*bones.get_bone_global_rest(i).affine_inverse()
		all.append([t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z].map(func(n): return snappedf(n,.00001)))
	return all
