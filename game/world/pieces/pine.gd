@tool
extends "res://world/prop.gd"

## A pine like the ones around Kettlewick, grown by the game from its seed.
## Its trunk footprint is the Footprint circle inside this scene. The leaves
## always face the camera, so turning a pine changes nothing.

@export_range(3.0,10.0,0.1,"suffix:m") var height := 6.0:
	set(value):
		height = value
		grow()
@export var seed := 1:
	set(value):
		seed = value
		grow()

func _ready():
	super()
	grow()
	set_notify_transform(true)

func _notification(what: int):
	if what==NOTIFICATION_TRANSFORM_CHANGED:
		face()

func grow():
	if not is_inside_tree():
		return
	var old := get_node_or_null("_Built")
	if old:
		old.free()
	var built := Node3D.new()
	built.name = "_Built"
	var plants = preload("res://thicket.gd").new()
	plants.rng.seed = seed
	plants.tree(Vector3.ZERO,height)
	var roots := RandomNumberGenerator.new()
	roots.seed = seed+401
	for i in 14:
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*roots.randf_range(.34,1.05)
		var h := roots.randf_range(.27,.65)
		plants.spray(pos+Vector3.UP*h*.39,h*1.54,h,7 if i%3 else 0,.78)
	plants.draw(Bark.new(built))
	add_child(built)
	face()

# thicket.gd asks its parent for the shared stone grain.
class Bark:
	extends RefCounted
	var stone_material := ShaderMaterial.new()
	var target: Node
	func _init(node: Node):
		target = node
		stone_material.set_shader_parameter("grain",preload("res://world/grain.tres"))
	func add_child(node: Node):
		target.add_child(node)

# Undo any turn of the pine or its parents for the cut-out leaves.
func face():
	var built := get_node_or_null("_Built") as Node3D
	if built and is_inside_tree():
		var s := global_basis.get_scale()
		built.global_basis = Basis.from_scale(s)
