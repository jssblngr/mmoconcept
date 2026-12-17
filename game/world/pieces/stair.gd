@tool
extends "res://world/prop.gd"

## A flight of steps, or a level platform when Rise is 0, that travellers
## and creatures walk on: their feet follow it instead of the ground under
## it. It climbs along the blue arrow's far side: the low end is where the
## blue arrow points (south before you turn it), the high end opposite.
## Set the prop down so its origin is at the height of the low end.
## Rails block walking across that side at any height, so use them wherever
## the stair stands above the ground beside it; leave an end open where it
## meets the ground, another flight or a platform. Keep all of it inside
## one tile.

@export_range(1.0,40.0,0.5,"suffix:m") var length := 9.0:
	set(value):
		length = value
		rebuild()
@export_range(1.0,12.0,0.1,"suffix:m") var width := 3.0:
	set(value):
		width = value
		rebuild()
## How far the high end stands above the low end. 0 makes a level platform.
@export_range(0.0,20.0,0.1,"suffix:m") var rise := 4.0:
	set(value):
		rise = value
		rebuild()
## How far the masonry reaches down below the low end (to the ground).
@export_range(0.0,30.0,0.1,"suffix:m") var foundation := .4:
	set(value):
		foundation = value
		rebuild()
## Left and right as you climb.
@export var rail_left := true:
	set(value):
		rail_left = value
		rebuild()
@export var rail_right := true:
	set(value):
		rail_right = value
		rebuild()
@export var rail_low_end := false:
	set(value):
		rail_low_end = value
		rebuild()
@export var rail_high_end := false:
	set(value):
		rail_high_end = value
		rebuild()
@export_range(0,7) var shade := 0:
	set(value):
		shade = value
		rebuild()

const Block = preload("res://world/pieces/block.gd")
const RAIL := .1       # half the thickness that blocks
const POST := .42      # spacing of the blocking circles along a rail

func _ready():
	super()
	build()

func rebuild():
	build()
	outline()

# Half width, half length and rise, in the prop's own space (bake.gd).
func ramp() -> Vector3:
	return Vector3(width*.5,length*.5,rise)

# The rails, as rows of circles (east, south, radius in the prop's space).
func automatic() -> Array:
	var out := []
	var sides := []
	# Climbing north (toward -z), left is west (-x).
	if rail_left: sides.append([Vector2(-width*.5,length*.5),Vector2(-width*.5,-length*.5)])
	if rail_high_end: sides.append([Vector2(-width*.5,-length*.5),Vector2(width*.5,-length*.5)])
	if rail_right: sides.append([Vector2(width*.5,-length*.5),Vector2(width*.5,length*.5)])
	if rail_low_end: sides.append([Vector2(width*.5,length*.5),Vector2(-width*.5,length*.5)])
	for side in sides:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var count := int(ceil(a.distance_to(b)/POST))+1
		for k in count:
			var p := a.lerp(b,float(k)/(count-1))
			out.append(Vector3(snappedf(p.x,.01),snappedf(p.y,.01),RAIL))
	return out

func build():
	if not is_inside_tree():
		return
	var old := get_node_or_null("Built")
	if old:
		remove_child(old)
		old.free()
	var node := MeshInstance3D.new()
	node.name = "Built"
	node.mesh = mesh_for(width,length,rise,foundation,[rail_left,rail_right,rail_low_end,rail_high_end],shade)
	node.material_override = Block.material()
	add_child(node)

static func mesh_for(w: float,l: float,up: float,down: float,rails: Array,tone: int) -> ArrayMesh:
	var key := "stair %.2f|%.2f|%.2f|%.2f|%s|%d" % [w,l,up,down,str(rails),tone]
	var shared := Block.cache()
	if shared.has(key):
		return shared[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color(Block.STONE[tone%Block.STONE.size()])
	var steps := maxi(1,int(ceil(up/.2)))
	var run := l/steps
	for k in steps:
		# Feet follow a straight line from low end to high end; each step's
		# top is that line at its middle.
		var top := up*(k+.5)/steps if up>0 else 0.0
		var z := l*.5-(k+.5)*run
		Block.box(st,Vector3(0,(top-down)*.5,z),Vector3(w,top+down,run),stone.darkened(.05*(k%2)))
		for side in 2:
			if rails[side]:
				var x := (-1.0 if side==0 else 1.0)*(w*.5-.12)
				Block.box(st,Vector3(x,top+.5,z),Vector3(.24,1.0,run),stone.darkened(.16))
	for end in 2:
		if rails[2+end]:
			var z := (1.0 if end==0 else -1.0)*(l*.5-.12)
			var top := 0.0 if end==0 else up
			Block.box(st,Vector3(0,top+.5,z),Vector3(w,1.0,.24),stone.darkened(.16))
	st.generate_normals()
	var built := st.commit()
	shared[key] = built
	return built
