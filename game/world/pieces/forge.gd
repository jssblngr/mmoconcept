@tool
extends RefCounted

# Small models made in code (0.44): sticks, boxes and faces, each face its own
# colour, gathered into one mesh so a whole object is a single draw.

var batch := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
# Everything made is moved by this first: set it to a wall and work on the
# wall's own face, x along it, y up and z out toward the viewer.
var place := Transform3D.IDENTITY

func _init(seed_:=7):
	rng.seed = seed_
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

# Added to an earlier mesh if one is given, as a second surface.
func finish(material: Material=null,onto: ArrayMesh=null) -> ArrayMesh:
	batch.generate_normals()
	batch.set_material(material if material else paint())
	return batch.commit(onto)

static var _paint: StandardMaterial3D
static func paint() -> StandardMaterial3D:
	if not _paint:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = .9
	return _paint

# A faceted stick from a to b, ra and rb thick at its ends.
func stick(a: Vector3,b: Vector3,ra: float,rb: float,colour: Color,sides:=6):
	var along := (b-a).normalized()
	var side := along.cross(Vector3.RIGHT if absf(along.x)<.8 else Vector3.UP).normalized()
	var other := along.cross(side)
	for i in sides:
		var u := i*TAU/sides
		var v := (i+1)*TAU/sides
		var p := side*cos(u)+other*sin(u)
		var q := side*cos(v)+other*sin(v)
		var tone := colour.darkened(rng.randf()*.22)
		quad(a+p*ra,a+q*ra,b+q*rb,b+p*rb,tone)
		if rb>.001:
			triangle(b,b+p*rb,b+q*rb,colour.lightened(.08))
		if ra>.001:
			triangle(a,a+q*ra,a+p*ra,tone)

# The same without its two ends, for whatever they are hidden in.
func tube(a: Vector3,b: Vector3,ra: float,rb: float,colour: Color,sides:=6):
	var along := (b-a).normalized()
	var side := along.cross(Vector3.RIGHT if absf(along.x)<.8 else Vector3.UP).normalized()
	var other := along.cross(side)
	for i in sides:
		var p := side*cos(i*TAU/sides)+other*sin(i*TAU/sides)
		var q := side*cos((i+1)*TAU/sides)+other*sin((i+1)*TAU/sides)
		quad(a+p*ra,a+q*ra,b+q*rb,b+p*rb,colour.darkened(rng.randf()*.22))

# A round flat end, seen from out.
func disc(at: Vector3,out: Vector3,r: float,colour: Color,sides:=8):
	var side := out.cross(Vector3.RIGHT if absf(out.x)<.8 else Vector3.UP).normalized()
	var other := out.cross(side)
	for i in sides:
		triangle(at,at+(side*cos(i*TAU/sides)+other*sin(i*TAU/sides))*r,at+(side*cos((i+1)*TAU/sides)+other*sin((i+1)*TAU/sides))*r,colour)

# A box about its middle, turned by basis. Each side a shade of its own.
func box(at: Vector3,size: Vector3,colour: Color,turn:=Basis.IDENTITY,vary:=.10):
	var h := size*.5
	for axis in 3:
		for way in [-1.0,1.0]:
			var n := Vector3.ZERO
			n[axis] = way
			var u := Vector3.ZERO
			u[(axis+1)%3] = 1.0
			var v := n.cross(u)
			var c := at+turn*(n*h)
			quad(c-turn*(u*h)-turn*(v*h),c+turn*(u*h)-turn*(v*h),c+turn*(u*h)+turn*(v*h),c-turn*(u*h)+turn*(v*h),colour.darkened(rng.randf()*vary))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color):
	triangle(a,b,c,tone)
	triangle(a,c,d,tone)

# With grain set, faces also carry a texture: laid along u and down v, in
# repeats of that many metres.
var grain := 0.0
var u_axis := Vector3.RIGHT
var v_axis := Vector3.DOWN

func triangle(a: Vector3,b: Vector3,c: Vector3,tone: Color):
	batch.set_smooth_group(-1)
	for p in [a,c,b]:
		batch.set_color(tone)
		if grain>0:
			batch.set_uv(Vector2(p.dot(u_axis),p.dot(v_axis))/grain)
		batch.add_vertex(place*p)

# A four-cornered face turned to look along out, whichever way round it is given.
func plate(a: Vector3,b: Vector3,c: Vector3,d: Vector3,out: Vector3,tone: Color):
	if (b-a).cross(c-a).dot(out)+(c-a).cross(d-a).dot(out)<0:
		quad(a,d,c,b,tone)
	else:
		quad(a,b,c,d,tone)

func shade(colour: Color,most:=.12) -> Color:
	return colour.darkened(rng.randf()*most)
