extends SceneTree

# Suits of the Requited's armour as they were left in the deep Blackspruce. SPOILERS.
# Each is put into its pose once, thinned to about a third, and saved as one plain mesh
# (game/art/deep/<pose>.res). There is no body in any of them.
#   godot --headless --path game -s ../tools/penobay/knights.gd
# The pieces are the game's own (art/worn), as cut for human_m. A figure faces north (-z).

const PIECES := ["requited_chest","requited_legs","requited_boots","plate_gloves","plate_helm","sun_tabard"]
const BODY := "human_m"
const KEEP := .34
const PARENT := {"Chest":"Hips","Head":"Chest","Cape":"Chest","ThighL":"Hips","ThighR":"Hips","ShinL":"ThighL","ShinR":"ThighR","BootL":"ShinL","BootR":"ShinR",
	"ArmL":"Chest","ArmR":"Chest","ElbowL":"ArmL","ElbowR":"ArmR","HandL":"ElbowL","HandR":"ElbowR","Roll1L":"ElbowL","Roll2L":"ElbowL","Roll1R":"ElbowR","Roll2R":"ElbowR"}
# Degrees about east, up and south, in that order of doing, for each bone; "at" is where the hips
# are, "turn" how the whole of it lies, and "bare" what is missing.
const POSES := {
	"kneel_a":{"at":Vector3(0,.40,0),"Hips":[-6,0,0],"ThighL":[46,7,0],"ThighR":[46,-7,0],"ShinL":[-128,0,0],"ShinR":[-128,0,0],"BootL":[-22,0,0],"BootR":[-22,0,0],
		"Chest":[-16,0,0],"Head":[-40,4,0],"ArmL":[46,-10,0],"ArmR":[46,10,0],"ElbowL":[62,-34,0],"ElbowR":[62,34,0],"HandL":[-14,0,0],"HandR":[-14,0,0]},
	"kneel_b":{"at":Vector3(0,.50,0),"Hips":[-4,0,0],"ThighL":[82,8,0],"ThighR":[10,-6,0],"ShinL":[-80,0,0],"ShinR":[-98,0,0],"BootL":[2,0,0],"BootR":[36,0,0],
		"Chest":[-24,6,0],"Head":[-34,-6,3],"ArmL":[52,-8,0],"ArmR":[40,6,0],"ElbowL":[40,-30,0],"ElbowR":[66,30,0]},
	"kneel_c":{"at":Vector3(0,.31,0),"Hips":[-10,0,4],"ThighL":[62,16,0],"ThighR":[62,-14,0],"ShinL":[-146,0,0],"ShinR":[-146,0,0],"BootL":[-10,0,0],"BootR":[-10,0,0],
		"Chest":[-34,-8,5],"Head":[-46,0,8],"ArmL":[24,6,-6],"ArmR":[18,-6,4],"ElbowL":[24,-10,0],"ElbowR":[18,8,0]},
	"sit":{"at":Vector3(0,.13,.05),"Hips":[14,0,0],"ThighL":[74,10,0],"ThighR":[70,-16,0],"ShinL":[-14,0,0],"ShinR":[-34,0,0],"BootL":[10,12,0],"BootR":[14,-20,0],
		"Chest":[-14,4,0],"Head":[-42,10,6],"ArmL":[24,10,-10],"ArmR":[22,-8,10],"ElbowL":[34,-26,0],"ElbowR":[36,30,0]},
	"sit_up":{"at":Vector3(0,.46,0),"Hips":[0,0,0],"ThighL":[82,7,0],"ThighR":[84,-9,0],"ShinL":[-80,0,0],"ShinR":[-86,0,0],"BootL":[0,0,0],"BootR":[2,0,0],
		"Chest":[-12,0,0],"Head":[-6,0,0],"ArmL":[34,-4,0],"ArmR":[36,4,0],"ElbowL":[44,-16,0],"ElbowR":[42,16,0]},
	"prone":{"at":Vector3(0,.13,0),"turn":[-88,0,0],"Hips":[0,0,0],"ThighL":[2,0,-8],"ThighR":[22,0,24],"ShinL":[-6,0,0],"ShinR":[-46,0,0],"BootL":[-52,20,0],"BootR":[-46,-20,0],
		"Chest":[4,0,3],"Head":[8,34,0],"ArmL":[24,0,-20],"ArmR":[168,0,12],"ElbowL":[34,-20,-20],"ElbowR":[4,0,0]},
	"supine":{"at":Vector3(0,.15,0),"turn":[88,0,0],"Hips":[0,0,0],"ThighL":[3,0,-9],"ThighR":[4,0,12],"ShinL":[-6,0,0],"ShinR":[-10,0,0],"BootL":[-20,24,0],"BootR":[-24,-28,0],
		"Chest":[-4,0,0],"Head":[-4,24,0],"ArmL":[10,0,-34],"ArmR":[14,0,16],"ElbowL":[16,0,-14],"ElbowR":[52,30,0]},
	"side":{"at":Vector3(0,.22,0),"turn":[-4,0,86],"Hips":[0,0,0],"ThighL":[34,0,0],"ThighR":[52,0,6],"ShinL":[-52,0,0],"ShinR":[-70,0,0],"BootL":[-20,0,0],"BootR":[-20,0,0],
		"Chest":[-16,0,0],"Head":[-26,0,-6],"ArmL":[50,0,0],"ArmR":[38,0,6],"ElbowL":[64,-10,0],"ElbowR":[58,14,0]},
}

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/deep"))
	for name_ in POSES:
		var made := suit(POSES[name_])
		var path := "res://art/deep/%s.res" % name_
		var error := ResourceSaver.save(made,path,ResourceSaver.FLAG_COMPRESS)
		print(name_," ",made.surface_get_array_index_len(0)/3," triangles, ",FileAccess.get_file_as_bytes(path).size()/1024," KB ",made.get_aabb(),"" if error==OK else " FAILED")
	quit()

static func turned(way: Array) -> Basis:
	return Basis(Vector3.BACK,deg_to_rad(way[2]))*Basis(Vector3.UP,deg_to_rad(way[1]))*Basis(Vector3.RIGHT,deg_to_rad(way[0]))

static func suit(pose: Dictionary) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for k in PIECES.size():
		var source: Node3D = load("res://art/worn/%s/%s.glb" % [PIECES[k],BODY]).instantiate()
		var from: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
		var skeleton: Skeleton3D = source.find_children("*","Skeleton3D",true,false)[0]
		var bones := stand(skeleton,pose)
		var arrays := thin(from.mesh)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var held: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := held.size()/at.size()
		var bind := []
		for b in from.skin.get_bind_count():
			var bone := from.skin.get_bind_bone(b)
			if bone<0:
				bone = skeleton.find_bone(from.skin.get_bind_name(b))
			bind.append(bones[bone]*skeleton.get_bone_global_rest(bone)*from.skin.get_bind_pose(b))
		var first := points.size()
		var used := {}
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			if not used.has(i):
				used[i] = first+used.size()
				var p := Vector3.ZERO
				var n := Vector3.ZERO
				for w in each:
					var share := weights[i*each+w]
					if share>0:
						var t: Transform3D = bind[held[i*each+w]]
						p += t*at[i]*share
						n += t.basis*out[i]*share
				points.append(p)
				normals.append(n.normalized())
				uvs.append((Vector2(k%3,k/3)+uv[i].clamp(Vector2(.002,.002),Vector2(.998,.998)))/Vector2(3,2))
			index.append(used[i])
		source.free()
	# None of it goes into the ground by more than a finger's breadth.
	var low := INF
	for p in points:
		low = minf(low,p.y)
	for i in points.size():
		points[i].y -= low+.02
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = uvs
	all[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,all)
	return mesh

# Where each bone takes what hangs on it, from where that was at rest.
static func stand(s: Skeleton3D,pose: Dictionary) -> Array:
	var out := []
	out.resize(s.get_bone_count())
	var whole := Transform3D(turned(pose.get("turn",[0,0,0])),Vector3.ZERO)
	var hips := s.get_bone_global_rest(s.find_bone("Hips")).origin
	for i in s.get_bone_count():
		out[i] = place(s,s.get_bone_name(i),pose,whole,hips)
	return out

static func place(s: Skeleton3D,bone: String,pose: Dictionary,whole: Transform3D,hips: Vector3) -> Transform3D:
	var up: Transform3D
	if bone=="Hips":
		up = Transform3D(whole.basis,pose.at)*Transform3D(Basis.IDENTITY,-hips)
	else:
		var over: String = PARENT.get(bone,"Hand"+bone.right(1))
		up = place(s,over,pose,whole,hips)
	if not pose.has(bone):
		return up
	var joint := s.get_bone_global_rest(s.find_bone(bone)).origin
	return up*Transform3D(Basis.IDENTITY,joint)*Transform3D(turned(pose[bone]),Vector3.ZERO)*Transform3D(Basis.IDENTITY,-joint)

# The same with about a third of its triangles.
static func thin(mesh: ArrayMesh) -> Array:
	var arrays := mesh.surface_get_arrays(0)
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
	importer.generate_lods(60,25,[])
	var whole: int = arrays[Mesh.ARRAY_INDEX].size()
	var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in importer.get_surface_lod_count(0):
		var fewer := importer.get_surface_lod_indices(0,i)
		if absf(fewer.size()-whole*KEEP)<absf(best.size()-whole*KEEP):
			best = fewer
	arrays[Mesh.ARRAY_INDEX] = best
	return arrays
