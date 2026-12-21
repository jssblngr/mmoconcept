extends RefCounted

# Client scenery only. The 1 m mask selects a crop for each planted strip.
# Align with the same north-up rows as the ground map. Batch in 48 m
# patches so the renderer can cull most of a field at walking distance.
const Ground = preload("res://world/ground.gd")
const ORIGIN := Vector2i(6,14)
const PATCH := 48
const COLORS := [Color("ebbd53"), Color("adb346"), Color("d98e38")]
static var mask: Image
static var sheaf: ArrayMesh

static func plant(tile: Node3D, key: Vector2i, posts: PackedFloat32Array, kinds: PackedByteArray):
	if not Rect2i(ORIGIN,Vector2i(5,12)).has_point(key) or DisplayServer.get_name()=="headless":
		return
	if not mask:
		mask = Image.new()
		if mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/crops.png"))!=OK:
			mask = null
			push_error("Missing Penobay crop mask")
			return
		sheaf = grain()
	var corner := (key-ORIGIN)*Ground.PIXELS
	var rng := RandomNumberGenerator.new()
	rng.seed = key.y*100+key.x
	for i in range(0,Ground.PIXELS,PATCH):
		for j in range(0,Ground.PIXELS,PATCH):
			var transforms: Array[Transform3D] = []
			var colors: Array[Color] = []
			for n in range(j,j+PATCH):
				for x in range(i,i+PATCH):
					if kinds[(Ground.PIXELS-1-n)*Ground.PIXELS+x]!=Ground.GRASS:
						continue
					var crop := mask.get_pixel(corner.x+x,mask.get_height()-1-corner.y-n).r8
					if crop==0 or crop>COLORS.size():
						continue
					var e := x+rng.randf_range(.28,.72)
					var y := n+rng.randf_range(.28,.72)
					var point := Vector3(e,Ground.height(posts,e,y)-.08,-y)
					var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1,rng.randf_range(.72,1.14),1))
					transforms.append(Transform3D(basis,point))
					colors.append(COLORS[crop-1].darkened(rng.randf()*.21))
			if transforms.is_empty():
				continue
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = true
			batch.mesh = sheaf
			batch.instance_count = transforms.size()
			for k in transforms.size():
				batch.set_instance_transform(k,transforms[k])
				batch.set_instance_color(k,colors[k])
			var patch := MultiMeshInstance3D.new()
			patch.multimesh = batch
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.visibility_range_end = 105
			patch.visibility_range_end_margin = 8
			tile.add_child(patch)

static func grain() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var angle := i*2.4
		var stem := Vector3(cos(angle),0,sin(angle))
		var foot := stem*(i*.061)
		var ear := foot+stem*.11+Vector3.UP*(.86-i*.026)
		var side := stem.cross(Vector3.UP)
		for p in [foot-side*.086,foot+side*.086,ear,ear-side*.085,ear+side*.085,ear+Vector3.UP*.23]:
			mesh.set_color(Color.WHITE if p.y>.4 else Color("796339"))
			mesh.add_vertex(p)
	mesh.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(mat)
	return mesh.commit()
