extends SceneTree

# Cuts the painted heads off the bodies, and the cloth out that was made good under a painted
# plait, once and for all (face.gd headless() and mend()). Run it after changing a body's .glb,
# its _cut.png or _back_cut.png or its _bald.glb; tests/crowd.gd says when it has been forgotten.
#   godot --headless --path game -s ../tools/looks/bare.gd
func _initialize():
	var Face = load("res://face.gd")
	for file in DirAccess.get_files_at(Face.FACES):
		if file.ends_with("_cut.png"):
			var body: String = file.trim_suffix("_cut.png")
			var made: ArrayMesh = Face.cut_back(body.trim_suffix("_back")) if body.ends_with("_back") else Face.cut_head(body)
			var path: String = Face.FACES+body+"_bare.res"
			var error := ResourceSaver.save(made,path,ResourceSaver.FLAG_COMPRESS)
			print(path," ",made.surface_get_array_index_len(0)/3," triangles, ",FileAccess.get_file_as_bytes(path).size()/1024," KB",""  if error==OK else " FAILED")
	quit()
