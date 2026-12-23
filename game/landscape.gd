extends Node3D

# Ground height and small helpers for the scene. The world itself is the
# workshop tiles (world/map.gd): their scenes are placed by world/stream.gd
# and their heights come from the bakes, so nothing is built here. The old
# code-built map (Kettlewick, the headland road, Gullcross and the eastern
# walk) was retired in 0.38c.

var motion
var doorway      # what lies beyond one is drawn elsewhere (world/doorway.gd)
var map = preload("res://world/map.gd").shared()

func ground(x: float,n: float) -> float:
	return map.height(Vector2(x,n))

func at(x: float,n: float,y:=0.0) -> Vector3:
	var spot := Vector3(x,ground(x,n)+y,-n)
	return spot+doorway.lift(Vector2(x,n)) if doorway else spot

# A resident placed from data alone (not by a tile marker) is solid.
func solid(x,n,r):
	motion.obstacles.append(Vector3(x,n,r+.28))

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

func build(world):
	motion = world
