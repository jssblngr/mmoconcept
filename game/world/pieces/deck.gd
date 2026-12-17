@tool
extends "res://world/prop.gd"

## A bridge, pier or log that carries travellers and creatures over painted
## water. When the tile is baked, the water under its deck becomes walkable;
## the water either side still blocks, so its edges act as rails. Length
## runs along the blue arrow (north-south before you turn it), width along
## the red arrow. Keep all of it inside one tile.

@export_enum("bridge","pier","log","stones") var style := "bridge":
	set(value):
		style = value
		rebuild()
@export_range(2.0,60.0,0.5,"suffix:m") var length := 16.0:
	set(value):
		length = value
		rebuild()
@export_range(1.0,12.0,0.1,"suffix:m") var width := 4.0:
	set(value):
		width = value
		rebuild()

const Block = preload("res://world/pieces/block.gd")

func _init():
	walk_through = true

func _ready():
	super()
	build()

func rebuild():
	build()
	outline()

# Half the deck's width and length, in the prop's own space. The bake makes
# the water under it walkable.
func deck() -> Vector2:
	return Vector2(width*.5,length*.5)

# How high above the prop's origin a traveller's feet rest on it.
func deck_top() -> float:
	match style:
		"bridge": return .27
		"pier": return .3
		"log": return .48
		_: return .26

func automatic() -> Array:
	return []

func build():
	if not is_inside_tree():
		return
	var old := get_node_or_null("Built")
	if old:
		remove_child(old)
		old.free()
	var node := MeshInstance3D.new()
	node.name = "Built"
	node.mesh = mesh_for(style,width,length)
	node.material_override = Block.material()
	add_child(node)

static func mesh_for(kind: String,w: float,l: float) -> ArrayMesh:
	var key := "deck %s|%.2f|%.2f" % [kind,w,l]
	var shared := Block.cache()
	if shared.has(key):
		return shared[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plank := Color("8a6440")
	match kind:
		"bridge":
			Block.box(st,Vector3(0,.12,0),Vector3(w,.3,l),plank)
			for s in [-1,1]:
				Block.box(st,Vector3(s*(w*.5-.1),.95,0),Vector3(.12,.12,l),plank.darkened(.2))
				var posts := maxi(2,int(ceil(l/2.5))+1)
				for i in posts:
					Block.box(st,Vector3(s*(w*.5-.1),.5,lerpf(-l*.5+.1,l*.5-.1,float(i)/(posts-1))),Vector3(.16,1.0,.16),plank.darkened(.3))
			# Piles into the water at each end of the span.
			for z in [-l*.25,l*.25]:
				for s in [-1,1]:
					Block.box(st,Vector3(s*(w*.5-.3),-.5,z),Vector3(.3,1.2,.3),plank.darkened(.4))
		"pier":
			Block.box(st,Vector3(0,.15,0),Vector3(w,.3,l),plank.lightened(.05))
			var piles := maxi(2,int(ceil(l/3.0))+1)
			for i in piles:
				for s in [-1,1]:
					Block.box(st,Vector3(s*(w*.5-.15),-.45,lerpf(-l*.5+.2,l*.5-.2,float(i)/(piles-1))),Vector3(.28,1.4,.28),plank.darkened(.35))
		"log":
			Block.box(st,Vector3(0,.2,0),Vector3(w*.7,.45,l),Color("6b5038"))
			Block.box(st,Vector3(0,.44,0),Vector3(w*.45,.08,l*.98),Color("7d6045"))
		"stones":
			var count := maxi(2,int(l/1.1))
			for i in count:
				var z := lerpf(-l*.5+.5,l*.5-.5,float(i)/(count-1))
				var x := sin(i*2.3)*w*.18
				Block.box(st,Vector3(x,.08,z),Vector3(w*.55,.36,.8),Color("a7a092").darkened(.05*(i%3)))
	st.generate_normals()
	var built := st.commit()
	shared[key] = built
	return built
