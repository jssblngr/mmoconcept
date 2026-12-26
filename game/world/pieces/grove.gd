@tool
extends "res://world/prop.gd"

## A clump of simple trees, grown by the game from its seed: a few for a
## copse, many close together for a forest nobody can walk through. Each
## trunk blocks (the red rings). Radius is how far the trees spread from the
## centre; spacing is the least distance between trunks (under about 1.3 m
## nobody fits between them).

@export_enum("pine","broadleaf","mixed") var kind := "mixed":
	set(value):
		kind = value
		rebuild()
@export_range(0.5,24.0,0.5,"suffix:m") var radius := 6.0:
	set(value):
		radius = value
		rebuild()
@export_range(1,80) var count := 12:
	set(value):
		count = value
		rebuild()
@export_range(0.8,8.0,0.1,"suffix:m") var spacing := 2.2:
	set(value):
		spacing = value
		rebuild()
@export var seed := 1:
	set(value):
		seed = value
		rebuild()

const Block = preload("res://world/pieces/block.gd")
const TRUNK := .4

func _ready():
	super()
	build()

func rebuild():
	build()
	outline()

# Where the trees stand (x east, z south) and how tall: [Vector3(x, z, height)].
func trees() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := []
	var tries := 0
	while out.size()<count and tries<count*30:
		tries += 1
		var p := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*radius
		var h := rng.randf_range(5.0,9.5)
		if out.any(func(t): return Vector2(t.x,t.y).distance_to(p)<spacing):
			continue
		out.append(Vector3(p.x,p.y,h))
	return out

func automatic() -> Array:
	var out := []
	for t in trees():
		out.append(Vector3(snappedf(t.x,.01),snappedf(t.y,.01),TRUNK))
	return out

func build():
	if not is_inside_tree():
		return
	var old := get_node_or_null("Built")
	if old:
		remove_child(old)
		old.free()
	var planted := trees()
	if planted.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = shape()
	mm.instance_count = planted.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed+77
	for i in planted.size():
		var t: Vector3 = planted[i]
		var pine: bool = kind=="pine" or (kind=="mixed" and i%3!=1)
		var size := t.z/7.0
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*(1.0 if pine else 1.35),size,size*(1.0 if pine else 1.35)))
		mm.set_instance_transform(i,Transform3D(basis,Vector3(t.x,0,t.y)))
		var leaf := Color(Block.LEAF[rng.randi()%8])
		if not pine:
			leaf = leaf.lerp(Color("6b7a38"),.35)
		mm.set_instance_color(i,leaf.darkened(rng.randf()*.12))
	var node := MultiMeshInstance3D.new()
	node.name = "Built"
	node.multimesh = mm
	node.material_override = material()
	add_child(node)

static func material() -> StandardMaterial3D:
	var shared := Block.cache()
	if not shared.has("grove material"):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = .95
		shared["grove material"] = made
	return shared["grove material"]

# One tree, 7 m tall: a brown trunk and a cone of leaves. The instance
# colour tints the leaves; the trunk is painted dark so the tint barely shows.
static func shape() -> ArrayMesh:
	var shared := Block.cache()
	if shared.has("grove tree"):
		return shared["grove tree"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(.42,.34,.28)
	Block.box(st,Vector3(0,1.0,0),Vector3(.45,2.6,.45),bark)
	var sides := 7
	for layer in 2:
		var base := 1.6+layer*2.2
		var top := base+(4.6 if layer==0 else 3.2)
		var r := 2.1 if layer==0 else 1.4
		for i in sides:
			var a0 := TAU*i/sides
			var a1 := TAU*(i+1)/sides
			var p0 := Vector3(cos(a0)*r,base,sin(a0)*r)
			var p1 := Vector3(cos(a1)*r,base,sin(a1)*r)
			Block.tri(st,p1,p0,Vector3(0,top,0),Color.WHITE)
			Block.tri(st,p0,p1,Vector3(0,base,0),Color(.6,.6,.6))
	st.generate_normals()
	shared["grove tree"] = st.commit()
	return shared["grove tree"]
