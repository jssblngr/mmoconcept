extends RefCounted

# Old Marrow's claw as it lies where he fell (0.74): a curved horn, pale at the
# point and dark at the root, leaning on its back. Made here, no file.

const RINGS := 14
const SIDES := 10
const BEND := 2.1          # radians from root to point
const ROUND := .34         # how wide the curve is
const THICK := .095
static var _mesh: ArrayMesh
static var _skin: StandardMaterial3D

static func model() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS+1:
		var along := float(i)/RINGS
		var turn := BEND*along
		var middle := Vector3(-cos(turn)*ROUND,sin(turn)*ROUND,0)
		var out := Vector3(-cos(turn),sin(turn),0)
		var wide := THICK*pow(1-along,.62)*(1.0+.16*sin(minf(along*9,PI)))
		for k in SIDES+1:
			var a := TAU*k/SIDES
			# Deeper than it is broad, with an edge along the inside.
			var side := out*cos(a)*(1.25 if cos(a)>0 else 1.0)+Vector3.BACK*sin(a)*.62
			st.set_color(Color("4a3a2c").lerp(Color("efe6cf"),smoothstep(.02,.5,along)))
			st.set_uv(Vector2(float(k)/SIDES,along))
			st.add_vertex(middle+side*wide)
	for i in RINGS:
		for k in SIDES:
			var n := i*(SIDES+1)+k
			for corner in [n,n+1,n+SIDES+1,n+1,n+SIDES+2,n+SIDES+1]:
				st.add_index(corner)
	st.generate_normals()
	_mesh = st.commit()
	return _mesh

static func skin() -> StandardMaterial3D:
	if not _skin:
		_skin = StandardMaterial3D.new()
		_skin.vertex_color_use_as_albedo = true
		_skin.vertex_color_is_srgb = true
		_skin.roughness = .42
		_skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _skin
