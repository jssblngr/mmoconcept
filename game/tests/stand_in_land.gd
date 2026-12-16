# Stand-in landscape for character renders: flat ground, no collision.
extends Node3D
var places := []
func at(x: float,n: float,y:=0.0) -> Vector3:
	places.append(Vector2(x,n))
	return Vector3((places.size()-1)*.95,0,0)
func solid(_x,_n,_r):
	pass
func part(parent,mesh,pos,dims,paint):
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.scale = dims
	if mesh is CylinderMesh:
		mesh.height = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(paint)
	item.material_override = mat
	parent.add_child(item)
	return item
