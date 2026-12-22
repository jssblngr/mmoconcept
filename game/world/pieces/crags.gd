@tool
extends "res://world/prop.gd"

# Broken rock for a sea cliff (0.44): any number of crags in one mesh. Each is
# a stack of slabs that share their upright joints, so it reads as one bed of
# stone split by weather. The world generator lists them; see tools/penobay.

const Forge = preload("res://world/pieces/forge.gd")
static var _rock: ShaderMaterial

## Seven numbers for each crag: x, y, z of its foot, half its width, half its
## depth, its height, and its turn in degrees.
@export var rocks := PackedFloat32Array():
	set(value):
		rocks = value
		raise_rocks()
@export var number := 1:
	set(value):
		number = value
		raise_rocks()

# Nothing stands where these do: they are on cliff or in the sea.
func automatic() -> Array:
	return []

func _ready():
	raise_rocks()
	super()

func raise_rocks():
	var part: MeshInstance3D = get_node_or_null("Rock")
	if is_inside_tree() and part:
		part.mesh = build(rocks,number)

static func build(list: PackedFloat32Array,seed_: int) -> ArrayMesh:
	if list.size()<7:
		return null
	if not _rock:
		_rock = ShaderMaterial.new()
		_rock.shader = preload("res://art/crag.gdshader")
		_rock.set_shader_parameter("grain",preload("res://world/grain.tres"))
	var forge = Forge.new(seed_)
	for i in range(0,list.size()-6,7):
		crag(forge,Vector3(list[i],list[i+1],list[i+2]),Vector3(list[i+3],list[i+5],list[i+4]),deg_to_rad(list[i+6]))
	return forge.finish(_rock)

static func crag(forge,at: Vector3,size: Vector3,turn: float):
	var rng: RandomNumberGenerator = forge.rng
	var sides := 7+rng.randi()%3 if maxf(size.x,size.z)>2.2 else 6
	forge.place = Transform3D(Basis(Vector3.UP,turn),at)
	# The joints: how far out each corner stands, all the way up.
	var corner := PackedFloat32Array()
	var way := PackedFloat32Array()
	for i in sides:
		corner.append(rng.randf_range(.80,1.12))
		way.append((i+rng.randf_range(-.28,.28))*TAU/sides)
	var y := 0.0
	var lean := Vector2(rng.randf()-.5,rng.randf()-.5)*.10*size.y
	var last := []
	while y<size.y-.05:
		var thick := minf(rng.randf_range(.7,2.3)*clampf(size.y/9.0,.35,1.05),size.y-y)
		if size.y-y-thick<.4:
			thick = size.y-y
		# Each slab stands a little in or out from the one below.
		var t := (y+thick*.5)/size.y
		var wide := lerpf(1.12,.72,t*t)*rng.randf_range(.90,1.07)
		var low := []
		var high := []
		for i in sides:
			var r := corner[i]*wide*rng.randf_range(.95,1.05)
			# A block has fallen out here and there.
			if rng.randf()<.10:
				r *= .72
			var out := Vector3(cos(way[i])*size.x*r+lean.x*t,0,sin(way[i])*size.z*r+lean.y*t)
			low.append(out*Vector3(1.03,1,1.03)+Vector3.UP*y)
			var last_slab := y+thick>=size.y-.05
			high.append(out*(.90 if last_slab else 1.0)+Vector3.UP*(y+thick*(rng.randf_range(.45,1.0) if last_slab else rng.randf_range(.93,1.0))))
		var tone := Color.WHITE.darkened(rng.randf()*.16)
		if last.is_empty():
			last = low
		var middle := Vector3(lean.x*t,y+thick,lean.y*t)
		for i in sides:
			var j := (i+1)%sides
			var shade := tone.darkened(rng.randf()*.10)
			# The ledge or overhang, then the face, then the slab's own top.
			forge.quad(last[i],low[i],low[j],last[j],shade)
			forge.quad(low[i],high[i],high[j],low[j],shade)
			if y+thick>=size.y-.05:
				forge.triangle(high[i],middle*Vector3(1,1,1)+Vector3(size.x*.15,0,-size.z*.2),high[j],Color.WHITE)
		last = high
		y += thick
	forge.place = Transform3D.IDENTITY
