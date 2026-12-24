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
	if laid==null:
		for kind in kinds:
			parts(kind,self)
		laid = lay(kinds,things,shapes(kinds))
	for bed in laid:
		var part: Array = _parts[bed[0]][bed[1]]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part[0]
		many.instance_count = bed[3].size()/12
		many.buffer = bed[3]
		var node := MultiMeshInstance3D.new()
		node.name = "_Many"
		node.multimesh = many
		node.position = bed[2]
		node.material_override = part[1]
		node.cast_shadow = part[5]
		# Distances run to the middle of the square, so allow for its size.
		if part[3]>0:
			node.visibility_range_begin = maxf(0,part[3]+4)
		node.visibility_range_end = (part[4] if part[4]>0 else 200.0)+CELL*.5
		add_child(node,true)
	laid = null

# Where each thing goes, worked out beforehand on another thread, or null
# (tile_maker.gd, 0.63).
var laid = null

# What has to be loaded before this can grow: a scene for every kind that has
# not been seen yet.
func wants() -> Array:
	if DisplayServer.get_name()=="headless":
		return []
	return Array(kinds).filter(func(k): return not _parts.has(k)).map(func(k): return "res://props/%s.tscn" % k)

# Where the parts of each kind sit in it, for lay(): a copy, to be read in peace.
static func shapes(kinds_: PackedStringArray) -> Dictionary:
	var out := {}
	for kind in kinds_:
		out[kind] = _parts[kind].map(func(part): return part[2])
	return out

# A list of batches: [kind, which part of it, middle of its square, buffer].
# Reckoning only, so any thread can do it.
static func lay(kinds_: PackedStringArray,things_: PackedFloat32Array,shapes_: Dictionary) -> Array:
	var groups := {}
	for i in range(0,things_.size()-5,6):
		var cell := Vector2i(floori(things_[i+1]/CELL),floori(things_[i+3]/CELL))
		groups.get_or_add([int(things_[i]),cell],[]).append(i)
	var out := []
	for key in groups:
		var rows: Array = groups[key]
		var middle := Vector3((key[1].x+.5)*CELL,0,(key[1].y+.5)*CELL)
		var stands: Array[Transform3D] = []
		for i in rows:
			stands.append(Transform3D(Basis(Vector3.UP,deg_to_rad(things_[i+4])).scaled(Vector3.ONE*things_[i+5]),Vector3(things_[i+1],things_[i+2],things_[i+3])-middle))
		var kind := kinds_[key[0]]
		for n in shapes_[kind].size():
			var shape: Transform3D = shapes_[kind][n]
			var buffer := PackedFloat32Array()
			buffer.resize(rows.size()*12)
			var at := 0
			for stand in stands:
				var t := stand*shape
				var b := t.basis
				buffer[at] = b.x.x; buffer[at+1] = b.y.x; buffer[at+2] = b.z.x; buffer[at+3] = t.origin.x
				buffer[at+4] = b.x.y; buffer[at+5] = b.y.y; buffer[at+6] = b.z.y; buffer[at+7] = t.origin.y
				buffer[at+8] = b.x.z; buffer[at+9] = b.y.z; buffer[at+10] = b.z.z; buffer[at+11] = t.origin.z
				at += 12
			out.append([kind,n,middle,buffer])
	return out

# The drawn parts of a prop, as it dresses itself in the world. It is put
# together once, for a moment, under whatever is in the tree.
static func parts(kind: String,bench: Node) -> Array:
	if _parts.has(kind):
		return _parts[kind]
	var out := []
	var scene = load("res://props/%s.tscn" % kind)
	if scene is PackedScene:
		var model: Node3D = scene.instantiate()
		bench.add_child(model)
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
		bench.remove_child(model)
		model.queue_free()
	_parts[kind] = out
	return out
