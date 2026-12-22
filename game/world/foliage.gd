extends RefCounted

# Leaves for the four tree models that make up every wood (0.43). The models
# are plain faceted solids. This lays painted leaf sprays over the green
# parts of their surface, so the outline breaks up into leaves and the light
# rounds the crown. Each model's sprays are worked out once, from its own
# mesh and colours, and shared by every tree of that kind: one more batch a
# tree, only near enough to see it. The model still casts the shadow.

const NEAR := 100.0
# sprays, size as a share of the tree's height, how far they lie back
# against the surface, how bright, and which atlas cells.
const KINDS := {
	"birch":{"count":320,"size":.155,"lay":.55,"glow":.80,"cells":[Vector2i(1,1),Vector2i(2,1),Vector2i(1,1)]},
	"spruce":{"count":620,"size":.115,"lay":.25,"glow":.86,"cells":[Vector2i(3,1),Vector2i(3,1),Vector2i(1,1)]},
}
static var _crowns := {}
static var _look: ShaderMaterial

static func dress(prop: Node3D):
	if DisplayServer.get_name()=="headless" or prop.has_node("_Leaves"):
		return
	var path := prop.scene_file_path
	var kind := {}
	for name in KINDS:
		if name in path:
			kind = KINDS[name]
	if kind.is_empty():
		return
	if not _crowns.has(path):
		_crowns[path] = crown(prop,kind,hash(path))
	if not _crowns[path]:
		return
	if not _look:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://art/leaves.gdshader")
		_look.set_shader_parameter("atlas",preload("res://art/sprays.png"))
	var leaves := MeshInstance3D.new()
	leaves.name = "_Leaves"
	leaves.mesh = _crowns[path]
	leaves.material_override = _look
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.visibility_range_end = NEAR
	leaves.visibility_range_end_margin = 6.0
	prop.add_child(leaves)

static func crown(prop: Node3D,kind: Dictionary,seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var faces := []       # [a, b, c, colour, running area]
	var area := 0.0
	var bounds := AABB()
	var inverse := prop.global_transform.affine_inverse()
	for m in prop.find_children("*","MeshInstance3D",true,false):
		if not m.mesh:
			continue
		var place: Transform3D = inverse*m.global_transform
		for s in m.mesh.get_surface_count():
			var mat = m.get_active_material(s)
			var picture: Image = mat.albedo_texture.get_image() if mat is BaseMaterial3D and mat.albedo_texture else null
			if not picture:
				continue
			if picture.is_compressed():
				picture.decompress()
			var arrays: Array = m.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0,index.size(),3):
				var uv := (uvs[index[i]]+uvs[index[i+1]]+uvs[index[i+2]])/3.0
				var tone := picture.get_pixel(clampi(int(fposmod(uv.x,1.0)*picture.get_width()),0,picture.get_width()-1),clampi(int(fposmod(uv.y,1.0)*picture.get_height()),0,picture.get_height()-1))
				var a := place*points[index[i]]
				var b := place*points[index[i+1]]
				var c := place*points[index[i+2]]
				bounds = AABB(a,Vector3.ZERO) if faces.is_empty() and area==0.0 else bounds.expand(a)
				if tone.g<tone.r*1.02 or tone.g<tone.b*1.05:
					continue
				area += (b-a).cross(c-a).length()*.5
				faces.append([a,b,c,tone,area])
	if faces.is_empty():
		return null
	var tall := bounds.size.y
	var heart := Vector3(bounds.get_center().x,bounds.position.y+tall*.6,bounds.get_center().z)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in kind.count:
		# Evenly over the surface: step through its area with a little jitter.
		var want: float = (n+rng.randf())/kind.count*area
		var low := 0
		var high := faces.size()-1
		while low<high:
			var mid := (low+high)/2
			if faces[mid][4]<want:
				low = mid+1
			else:
				high = mid
		var face: Array = faces[low]
		var u := sqrt(rng.randf())
		var v := rng.randf()
		var at: Vector3 = face[0]*(1-u)+face[1]*(u*(1-v))+face[2]*(u*v)
		var out: Vector3 = (face[2]-face[0]).cross(face[1]-face[0]).normalized()
		if out.dot(at-Vector3(heart.x,at.y,heart.z))<0 and absf(out.y)<.7:
			out = -out
		var facing: Vector3 = (out+Vector3.UP*kind.lay+Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)*.7).normalized()
		var across := facing.cross(Vector3.UP if absf(facing.y)<.9 else Vector3.RIGHT).normalized().rotated(facing,rng.randf_range(-.6,.6))
		var along := across.cross(facing).normalized()
		var size: float = tall*kind.size*rng.randf_range(.7,1.25)
		var centre := at+out*size*.10
		var lit := ((at-heart+Vector3.UP*tall*.12).normalized()+out*.6).normalized()
		var cell: Vector2i = kind.cells[rng.randi()%kind.cells.size()]
		# Lighter toward the top, as the sky reaches it.
		var glow: float = lerpf(.80,1.14,clampf((at.y-bounds.position.y)/tall,0,1))*rng.randf_range(.86,1.14)*float(kind.glow)
		var tone: Color = face[3]
		mesh.set_color(Color(tone.r*glow,tone.g*glow,tone.b*glow))
		mesh.set_normal(lit)
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			mesh.set_uv((Vector2(corner.x,1.0-corner.y)*.98+Vector2(.01,.01)+Vector2(cell))/Vector2(4,2))
			mesh.add_vertex(centre+across*(corner.x-.5)*size-along*(corner.y-.5)*size)
	return mesh.commit()
