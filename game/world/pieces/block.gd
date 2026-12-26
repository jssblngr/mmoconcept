@tool
extends "res://world/prop.gd"

## A plain grey-box building or block, drawn by the game: a house, a hall, a
## tower, a wall, a hedge, a fence, a market stall, a standing stone or a
## strip of crops. Set its size in the Inspector; the footprint (the red
## rings) follows the size. Width runs along the red arrow (east before you
## turn it), depth along the blue arrow (south), height straight up.
## Shade changes the colour a little, so a street of the same house still
## reads as separate buildings.

const STYLES := ["house","hall","tower","wall","hedge","fence","stall","stone","crops","reeds","shed"]

@export_enum("house","hall","tower","wall","hedge","fence","stall","stone","crops","reeds","shed") var style := "house":
	set(value):
		style = value
		rebuild()
@export_range(0.2,60.0,0.1,"suffix:m") var width := 8.0:
	set(value):
		width = value
		rebuild()
@export_range(0.2,60.0,0.1,"suffix:m") var depth := 6.0:
	set(value):
		depth = value
		rebuild()
@export_range(0.2,30.0,0.1,"suffix:m") var height := 4.0:
	set(value):
		height = value
		rebuild()
@export_range(0,7) var shade := 0:
	set(value):
		shade = value
		rebuild()

# Meshes and materials shared by every copy of the grey-box pieces (one
# mesh per distinct size, style and shade). Kept on the running scene tree,
# not in static variables, so they are let go when the game quits.
static func cache() -> Dictionary:
	var loop := Engine.get_main_loop()
	if not loop.has_meta("grey_box_cache"):
		loop.set_meta("grey_box_cache",{})
	return loop.get_meta("grey_box_cache")

func _ready():
	super()
	build()

func rebuild():
	build()
	outline()

func build():
	if not is_inside_tree():
		return
	var old := get_node_or_null("Built")
	if old:
		remove_child(old)
		old.free()
	var node := MeshInstance3D.new()
	node.name = "Built"
	node.mesh = mesh_for(style,width,depth,height,shade)
	node.material_override = material()
	if style in ["crops","reeds"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

static func material() -> StandardMaterial3D:
	var shared := cache()
	if not shared.has("block material"):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = .92
		shared["block material"] = made
	return shared["block material"]

# ------------------------------------------------------------ footprint

# A ring of circles just inside the outline (corners rounded), or a single
# row along anything thin, like a wall, hedge or fence.
func automatic() -> Array:
	return outline_circles(style,width,depth)

static func outline_circles(kind: String,w: float,d: float) -> Array:
	if kind in ["crops","reeds"]:
		return []
	if kind=="fence":
		return row(w,.26,.5)
	var r := clampf(minf(w,d)*.5,.25,1.2)
	if minf(w,d)<=2.4 and maxf(w,d)>=minf(w,d)*1.6:
		# A thin run: one row along the long side.
		if w>=d:
			return row(w,d*.5,maxf(d*.5,.3))
		var turned := []
		for c in row(d,w*.5,maxf(w*.5,.3)):
			turned.append(Vector3(0,c.x,c.z))
		return turned
	if maxf(w,d)<=r*2.5:
		return [Vector3(0,0,snappedf(maxf(w,d)*.5,.01))]
	var out := []
	var half := Vector2(w*.5-r,d*.5-r)
	var corners := [Vector2(-half.x,-half.y),Vector2(half.x,-half.y),Vector2(half.x,half.y),Vector2(-half.x,half.y)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k+1)%4]
		var length := a.distance_to(b)
		var steps := maxi(1,int(ceil(length/(r*.85))))
		for i in steps:
			var p := a.lerp(b,float(i)/steps)
			out.append(Vector3(snappedf(p.x,.01),snappedf(p.y,.01),snappedf(r,.01)))
	return out

# Circles of radius r along x from -length/2 to length/2, spacing at most gap.
static func row(length: float,r: float,gap: float) -> Array:
	var out := []
	var span := maxf(length-r*2,0)
	var count := int(ceil(span/gap))+1
	for k in count:
		var x := 0.0 if count==1 else lerpf(-span*.5,span*.5,float(k)/(count-1))
		out.append(Vector3(snappedf(x,.01),0,snappedf(r,.01)))
	return out

# ------------------------------------------------------------ drawing

const WALLS := ["cfc6b4","c4bba8","d8cdb6","bdb6a6","c9bea0","d1c9bd","b8ad98","cdc3ae"]
const ROOFS := ["7a5a48","6e5449","815f45","5f5a5a","73604f","6a4c40","5d5249","7d6a55"]
const SLATE := ["5c6470","56606b","646a72","4f5865","5e636b","58616e","626973","535c68"]
const STONE := ["9c968a","a39d90","958f84","a8a294","9a9488","8f897e","a19b8d","979185"]
const LEAF := ["3f5a2c","45602f","3b5529","4a6432","405b2d","475f31","3d5730","43602e"]
const WOOD := ["7a5634","6f4f31","845d38","74522f","7e5836","6b4b2e","80593a","775333"]
const CROP := ["b8a54c","a9a04a","c2ab55","9fa044","b4a24e","aaa84f","c0b05a","a49a47"]

static func mesh_for(kind: String,w: float,d: float,h: float,tone: int) -> ArrayMesh:
	var key := "block %s|%.2f|%.2f|%.2f|%d" % [kind,w,d,h,tone]
	var shared := cache()
	if shared.has(key):
		return shared[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := tone%8
	match kind:
		"house","shed":
			var wall_h := h*(.62 if kind=="house" else .7)
			box(st,Vector3(0,(wall_h-.5)*.5,0),Vector3(w,wall_h+.5,d),Color(WALLS[t]))
			roof(st,wall_h,w+.5,d+.5,h-wall_h,Color(ROOFS[t] if kind=="house" else WOOD[t]))
			# A door on the south side, so the front reads.
			box(st,Vector3(0,.9,d*.5+.02),Vector3(minf(1.1,w*.3),1.8,.06),Color("4a3527"))
		"hall":
			var wall_h := h*.58
			box(st,Vector3(0,(wall_h-.5)*.5,0),Vector3(w,wall_h+.5,d),Color(WALLS[(t+3)%8]).darkened(.06))
			roof(st,wall_h,w+.6,d+.6,h-wall_h,Color(SLATE[t]))
			box(st,Vector3(0,1.2,d*.5+.02),Vector3(minf(2.2,w*.25),2.4,.06),Color("3f2e22"))
		"tower":
			box(st,Vector3(0,(h-.5)*.5,0),Vector3(w,h+.5,d),Color(STONE[t]))
			for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				box(st,Vector3(c.x*(w*.5-.3),h+.35,c.y*(d*.5-.3)),Vector3(.6,.7,.6),Color(STONE[t]).darkened(.1))
		"wall":
			box(st,Vector3(0,(h-.5)*.5,0),Vector3(w,h+.5,d),Color(STONE[t]).darkened(.05))
			box(st,Vector3(0,h+.08,0),Vector3(w+.1,.16,d+.15),Color(STONE[t]).lightened(.08))
		"hedge":
			box(st,Vector3(0,(h-.4)*.5,0),Vector3(w,h+.4,d),Color(LEAF[t]))
			box(st,Vector3(0,h+.12,0),Vector3(w*.94,.24,d*.8),Color(LEAF[t]).lightened(.08))
		"fence":
			var posts := maxi(2,int(ceil(w/2.0))+1)
			for i in posts:
				var x := lerpf(-w*.5+.06,w*.5-.06,float(i)/(posts-1))
				box(st,Vector3(x,(h-.3)*.5,0),Vector3(.12,h+.3,.12),Color(WOOD[t]).darkened(.15))
			for y in [h*.45,h*.85]:
				box(st,Vector3(0,y,0),Vector3(w,.09,.06),Color(WOOD[t]))
		"stall":
			for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				box(st,Vector3(c.x*(w*.5-.08),h*.5,c.y*(d*.5-.08)),Vector3(.12,h,.12),Color(WOOD[t]))
			box(st,Vector3(0,.45,0),Vector3(w*.9,.9,d*.8),Color(WOOD[t]).lightened(.1))
			roof(st,h*.82,w+.3,d+.3,h*.18,Color(["a8583d","4f7a8a","b59a45","6d8a4f","9a5a7a","b07240","5a6f9a","a05050"][t]))
		"stone":
			box(st,Vector3(0,(h-.3)*.5,0),Vector3(w,h+.3,d),Color(STONE[t]).lightened(.12))
		"crops","reeds":
			var lines := maxi(1,int(d/.9))
			for i in lines:
				var z := lerpf(-d*.5+.45,d*.5-.45,(i+.5)/lines) if lines>1 else 0.0
				var col := Color(CROP[t]) if kind=="crops" else Color(LEAF[(t+2)%8]).lightened(.12)
				box(st,Vector3(0,h*.5-.05,z),Vector3(w,h+.1,.5),col)
	st.generate_normals()
	var built := st.commit()
	shared[key] = built
	return built

# An axis-aligned box from its centre and size, flat shaded.
static func box(st: SurfaceTool,c: Vector3,s: Vector3,col: Color):
	var h := s*.5
	var p := [c+Vector3(-h.x,-h.y,-h.z),c+Vector3(h.x,-h.y,-h.z),c+Vector3(h.x,h.y,-h.z),c+Vector3(-h.x,h.y,-h.z),
		c+Vector3(-h.x,-h.y,h.z),c+Vector3(h.x,-h.y,h.z),c+Vector3(h.x,h.y,h.z),c+Vector3(-h.x,h.y,h.z)]
	# Faces: south (+z), north (-z), east (+x), west (-x), top, bottom.
	quad(st,p[4],p[5],p[6],p[7],col)
	quad(st,p[1],p[0],p[3],p[2],col.darkened(.04))
	quad(st,p[5],p[1],p[2],p[6],col.darkened(.1))
	quad(st,p[0],p[4],p[7],p[3],col.darkened(.14))
	quad(st,p[7],p[6],p[2],p[3],col.lightened(.05))
	quad(st,p[0],p[1],p[5],p[4],col.darkened(.3))

# A pitched roof with its ridge along x, from the eaves at height y.
static func roof(st: SurfaceTool,y: float,w: float,d: float,rise: float,col: Color):
	var a := Vector3(-w*.5,y,d*.5)
	var b := Vector3(w*.5,y,d*.5)
	var c := Vector3(w*.5,y+rise,0)
	var e := Vector3(-w*.5,y+rise,0)
	var f := Vector3(-w*.5,y,-d*.5)
	var g := Vector3(w*.5,y,-d*.5)
	quad(st,a,b,c,e,col)
	quad(st,g,f,e,c,col.darkened(.12))
	tri(st,b,g,c,col.darkened(.2))
	tri(st,f,a,e,col.darkened(.2))
	quad(st,f,g,b,a,col.darkened(.35))

# Corners in counter-clockwise order seen from outside.
static func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	tri(st,a,b,c,col)
	tri(st,a,c,d,col)

static func tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color):
	st.set_smooth_group(-1)
	for v in [a,c,b]:
		st.set_color(col)
		st.add_vertex(v)
