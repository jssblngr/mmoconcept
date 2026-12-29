extends SceneTree

# The seven pines of the Argument (docs/upper-lakes.md), each bent flat by a wind: the woods'
# own pines, bowed over. A grown tree is thinned to its Near and Far meshes already, and both
# are bent alike and saved (game/art/upper/bent_<a|b|c>_<near|far>.res).
#   godot --headless --path game -s ../tools/penobay/bent_pines.gd
# Each leans to its own north (-z). upper_marks.py turns them.

# from which tree, how much of its size, how high it stands up before it gives, how far over
# at the end (degrees), and how far the needles on the weather side are gone.
const TREES := {"a":["pine_tall_a",.72,2.7,84.0,.45],"b":["pine_tall_b",.62,2.4,78.0,.55],"c":["pine_tall_a",.64,3.0,88.0,.35]}

func _initialize():
	DirAccess.make_dir_recursive_absolute("res://art/upper")
	for which in TREES:
		var row: Array = TREES[which]
		var model: Node3D = load("res://props/trees/%s.tscn" % row[0]).instantiate()
		for part in ["Near","Far"]:
			var m: MeshInstance3D = model.find_child(part,true,false)
			var out := bend(m.mesh,m.transform,row)
			var path := "res://art/upper/bent_%s_%s.res" % [which,part.to_lower()]
			print(path," ",ResourceSaver.save(out,path,ResourceSaver.FLAG_COMPRESS)," ",out.get_aabb())
		model.free()
	quit()

func bend(mesh: Mesh,t: Transform3D,row: Array) -> ArrayMesh:
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var top := (t*mesh.get_aabb()).end.y*float(row[1])
	var straight: float = row[2]
	var over := deg_to_rad(row[3])
	for i in points.size():
		var p: Vector3 = t*points[i]*float(row[1])
		# How far up the trunk, and which way the trunk goes there: quickly over, then level.
		var s := maxf(0.0,p.y-straight)/maxf(.1,top-straight)
		var where := Vector3(0,minf(p.y,straight),0)
		var angle := 0.0
		const STEPS := 14
		for k in STEPS:
			var u := (k+.5)/STEPS*s
			angle = over*pow(sin(minf(1.0,u*1.7)*PI*.5),1.15)
			where += Vector3(0,cos(angle),-sin(angle))*(top-straight)*s/STEPS
		angle = over*pow(sin(minf(1.0,s*1.7)*PI*.5),1.15)
		# What was round the trunk goes round it still, but swept along by the wind and flattened.
		var across := Vector3(p.x,0,p.z)
		var out := across.length()
		if out>.45 and s>.02:
			across.x *= .92
			across.z *= lerpf(1.0,.5,s)
			if p.z>0.0:
				across *= 1.0-float(row[4])
			where += Vector3(0,cos(angle),-sin(angle))*out*.35
		var turn := Basis(Vector3.RIGHT,-angle)
		points[i] = where+turn*across
		normals[i] = (turn*(t.basis*normals[i])).normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out
