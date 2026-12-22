@tool
extends "res://world/prop.gd"

# A piece of wild country (0.48): every tree, rock, log and fern of one tile,
# from a list of numbers. Each kind is drawn in one batch per 48 m square
# instead of one node per tree, which is what lets a wood be a wood. The
# models are the ordinary props, so a better tree there is better here too.

## Props by id, for example trees/oak_a.
@export var kinds := PackedStringArray():
	set(value):
		kinds = value
		grow()
## Six numbers for each thing: its place in kinds, x, y, z, turn and size.
@export var things := PackedFloat32Array():
	set(value):
		things = value
		grow()

const CELL := 48.0
# What each kind is made of, worked out once: [mesh, material, place, from, to, shadow].
static var _parts := {}

func _ready():
	grow()

func paths() -> Array:
	return Array(kinds).map(func(k): return "res://props/%s.tscn" % k)

# Every tree stands by itself: bake.gd makes each circle a group of its own.
func scattered() -> bool:
	return true

func automatic() -> Array:
	return circles()

# solid: the circles of each kind, from props/props.json (bake.gd). Without it
# there are none: the editor need not ring every tree.
func circles(solid:=[]) -> Array:
	var out := []
	if solid.is_empty():
		return out
	for i in range(0,things.size()-5,6):
		var size := things[i+5]
		for c in solid[int(things[i])]:
			var p := Vector2(c.x,c.y).rotated(-deg_to_rad(things[i+4]))*size
			out.append(Vector3(things[i+1]+p.x,things[i+3]+p.y,c.z*size))
	return out

func grow():
	if not is_inside_tree() or DisplayServer.get_name()=="headless":
		return
	for child in get_children():
		if String(child.name).begins_with("_"):
			remove_child(child)
			child.free()
	var groups := {}
	for i in range(0,things.size()-5,6):
		var cell := Vector2i(floori(things[i+1]/CELL),floori(things[i+3]/CELL))
		groups.get_or_add([int(things[i]),cell],[]).append(i)
	for key in groups:
		var rows: Array = groups[key]
		var middle := Vector3((key[1].x+.5)*CELL,0,(key[1].y+.5)*CELL)
		for part in parts(kinds[key[0]]):
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = part[0]
			many.instance_count = rows.size()
			for k in rows.size():
				var i: int = rows[k]
				var turn := Basis(Vector3.UP,deg_to_rad(things[i+4])).scaled(Vector3.ONE*things[i+5])
				many.set_instance_transform(k,Transform3D(turn,Vector3(things[i+1],things[i+2],things[i+3])-middle)*part[2])
			var node := MultiMeshInstance3D.new()
			node.name = "_Many"
			node.multimesh = many
			node.position = middle
			node.material_override = part[1]
			node.cast_shadow = part[5]
			# Distances run to the middle of the square, so allow for its size.
			if part[3]>0:
				node.visibility_range_begin = maxf(0,part[3]+4)
			node.visibility_range_end = (part[4] if part[4]>0 else 200.0)+CELL*.5
			add_child(node,true)

# The drawn parts of a prop, as it dresses itself in the world.
func parts(kind: String) -> Array:
	if _parts.has(kind):
		return _parts[kind]
	var out := []
	var scene = load("res://props/%s.tscn" % kind)
	if scene is PackedScene:
		var model: Node3D = scene.instantiate()
		add_child(model)
		var inverse := model.global_transform.affine_inverse()
		for m in model.find_children("*","MeshInstance3D",true,false):
			if m.mesh and m.visible:
				var material: Material = m.material_override
				var mesh: Mesh = m.mesh
				if not material and m.get_surface_override_material_count()>0:
					for s in m.get_surface_override_material_count():
						if m.get_surface_override_material(s):
							mesh = mesh.duplicate()
							mesh.surface_set_material(s,m.get_surface_override_material(s))
				out.append([mesh,material,inverse*m.global_transform,m.visibility_range_begin,m.visibility_range_end,m.cast_shadow])
		remove_child(model)
		model.queue_free()
	_parts[kind] = out
	return out
