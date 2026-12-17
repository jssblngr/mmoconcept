@tool
extends "res://world/prop.gd"

## A dry-stone wall laid by the game, running along its red arrow (east in
## the Top view before you turn it). Set the length; the footprint follows.

@export_range(1.0,24.0,0.5,"suffix:m") var length := 4.0:
	set(value):
		length = value
		lay()
		outline()
@export_range(1,5) var courses := 3:
	set(value):
		courses = value
		lay()
@export var seed := 1:
	set(value):
		seed = value
		lay()

func _ready():
	super()
	lay()

# A row of circles 0.75 m apart, half a metre round, along the wall.
func circles() -> Array:
	var drawn := own_circles()
	if drawn:
		return drawn
	var out := []
	var count := int(ceil(maxf(length-1.0,0)/.75))+1
	for k in count:
		var x := 0.0 if count==1 else lerpf(-length*.5+.5,length*.5-.5,float(k)/(count-1))
		out.append(Vector3(snappedf(x,.01),0,.55))
	return out

func automatic() -> Array:
	return circles()

func lay():
	if not is_inside_tree():
		return
	var old := get_node_or_null("_Built")
	if old:
		old.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var block = preload("res://art/wall.glb").instantiate()
	var mesh: Mesh = block.find_children("*","MeshInstance3D",true,false)[0].mesh
	block.free()
	var stones := []
	var count := maxi(1,int(round(length/.95)))
	for c in courses:
		for i in count:
			var x := -length*.5+(i+.5+(.5 if c%2 else 0.0))*length/count
			if x>length*.5:
				continue
			var size := Vector3(length/count*rng.randf_range(.92,1.08),.34,rng.randf_range(.82,.99))
			var t := Transform3D(Basis(Vector3.UP,rng.randf_range(-.08,.08)).scaled_local(size),Vector3(x,.17+.32*c+rng.randf_range(-.03,.03),rng.randf_range(-.06,.06)))
			stones.append([t,Color(["706855","998970","8b8069","aaa085"][rng.randi()%4])])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = stones.size()
	for k in stones.size():
		mm.set_instance_transform(k,stones[k][0])
		mm.set_instance_color(k,stones[k][1])
	var node := MultiMeshInstance3D.new()
	node.name = "_Built"
	node.multimesh = mm
	node.material_override = preload("res://props/stone.tres")
	add_child(node)
