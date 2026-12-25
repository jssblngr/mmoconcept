extends SceneTree

# Takes the wheels and their axle off the village's cart, once and for all, so that Barrow's
# coach can roll (carriage.gd). Run it after changing art/props/village/cart.glb;
# tests/carriage.gd says when it has been forgotten.
#   godot --headless --path game -s ../tools/looks/coach.gd
func _initialize():
	var Carriage = load("res://carriage.gd")
	var cart: Node = load(Carriage.CART).instantiate()
	var mesh: ArrayMesh = cart.find_children("*","MeshInstance3D",true,false)[0].mesh
	var parts: Array = Carriage.apart(mesh)
	for i in 2:
		var path: String = [Carriage.BODY,Carriage.WHEELS][i]
		print(path," ",parts[i].surface_get_array_index_len(0)/3," triangles",""  if ResourceSaver.save(parts[i],path,ResourceSaver.FLAG_COMPRESS)==OK else " FAILED")
	cart.free()
	quit()
