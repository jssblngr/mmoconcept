extends Node3D

# What there is to see at the lagoon (lagoon.gd): two flat stones on the shore
# that do nothing, and while the Moon shines on the water, rocks under it. By day
# they aren't drawn at all: nobody finds them by looking down at the wrong hour.
# Client only.

const Lagoon = preload("res://lagoon.gd")
const SUNK := .20            # how far under the surface the rocks lie
const EVERY := 1.15          # metres from one to the next
const SEEN := 130.0
const COMES := .14           # how much of them comes or goes in a second

var land
var stones: Array[MeshInstance3D] = []
var rocks: MeshInstance3D
var look := ShaderMaterial.new()
var middle := Vector2.INF
var surface := 0.0
var there := 0.0             # how much of them there is, 0 to 1
var _told := -1.0

func build(map,ground):
	land = ground
	var lagoon := Lagoon.new(map)
	var rock := material(Color("8d8a7e"))
	for at in lagoon.stones:
		stones.append(disc(at,1.15,.32,rock))
		# A ring of pale pebbles so the stone reads as placed, not natural.
		for k in 8:
			disc(at+Vector2.from_angle(k*TAU/8)*1.55,.16,.12,material(Color("c9c3ae")))
	for way in map.ways:
		if way.site!=Lagoon.SITE:
			continue
		var wet := []
		for i in 101:
			var p: Vector2 = way.a.lerp(way.b,i/100.0)
			if map.blocked(p):
				wet.append(p)
		if wet.is_empty():
			continue
		middle = (wet[0]+wet[-1])*.5
		surface = land.at(middle.x,middle.y).y
		rocks = MeshInstance3D.new()
		rocks.name = "Rocks"
		rocks.mesh = lay(wet[0],wet[-1])
		look.shader = preload("res://art/moonrock.gdshader")
		# After whatever lies in the water (sea.gd sink, -110) and before its own
		# surface (world/ground.gd, -100), which would hide them otherwise.
		look.render_priority = -105
		rocks.material_override = look
		rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rocks.position = Vector3(middle.x,surface-SUNK,-middle.y)
		rocks.visible = false
		add_child(rocks)

# All of them as one mesh: a crooked line of low round rocks, here and there two
# side by side, and never further apart than a step.
func lay(from: Vector2,to: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var draw := RandomNumberGenerator.new()
	draw.seed = 7031
	var along := from.direction_to(to)
	var across := along.orthogonal()
	var count := ceili(from.distance_to(to)/EVERY)+1
	for i in count:
		var p := from.lerp(to,float(i)/(count-1))+across*(.62*sin(i*.47+.6)+.38*sin(i*1.13)+draw.randf_range(-.18,.18))
		boulder(st,p-middle,draw.randf_range(.44,.70),draw)
		if draw.randf()<.3:
			boulder(st,p-middle+across*(.95 if draw.randf()<.5 else -.95)+along*draw.randf_range(-.4,.4),draw.randf_range(.22,.36),draw)
	st.generate_normals()
	return st.commit()

static func boulder(st: SurfaceTool,at: Vector2,wide: float,draw: RandomNumberGenerator):
	var own := draw.randf()
	var turn := draw.randf()*TAU
	var long := draw.randf_range(.75,1.0)
	var bumps := [draw.randf_range(.05,.12),draw.randf()*TAU,draw.randf_range(.03,.08),draw.randf()*TAU]
	var low := draw.randf_range(-.06,.03)
	const ROUND := 14
	var spot := func(ring: int,k: int) -> Array:
		var far: float = [0.0,.62,.90,1.0][ring]
		var a := k*TAU/ROUND
		var r: float = wide*far*(1.0+bumps[0]*sin(a*2.0+bumps[1])+bumps[2]*sin(a*3.0+bumps[3]))
		var flat_ := Vector2(cos(a)*r,sin(a)*r*long).rotated(turn)
		return [Vector3(at.x+flat_.x,low-[0.0,.02,.09,.30][ring],-(at.y+flat_.y)),Color(own,far,0)]
	for ring in 3:
		for k in ROUND:
			var q := [spot.call(ring,k),spot.call(ring,k+1),spot.call(ring+1,k+1),spot.call(ring+1,k)]
			for c in [0,1,2,0,2,3]:
				st.set_color(q[c][1])
				st.add_vertex(q[c][0])

func material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = .95
	return m

func disc(at: Vector2,radius: float,height: float,paint: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius*1.08
	mesh.height = height
	mesh.radial_segments = 14
	item.mesh = mesh
	item.material_override = paint
	item.position = land.at(at.x,at.y,height*.5-.04)
	add_child(item)
	return item

# How plain they are: faint under a full moon, fainter under a thin one, and a
# cloud before it makes them hard to see. Never quite gone while they are there.
static func plain(shine: float,cloud: float) -> float:
	return lerpf(.42,1.0,pow(clampf(shine,0,1),.6))*lerpf(1.0,.45,smoothstep(.35,.85,cloud))

# open is the server's word, or the solo game's. shine and cloud only say how
# well one sees them. With nobody about there is nothing to work out.
func advance(point: Vector2,open: bool,shine: float,cloud: float,dt: float):
	if not rocks:
		return
	if point.distance_squared_to(middle)>SEEN*SEEN:
		there = float(open)
		rocks.visible = false
		return
	there = move_toward(there,float(open),dt*COMES)
	rocks.visible = there>0
	var light := there*plain(shine,cloud)
	if rocks.visible and absf(light-_told)>.002:
		_told = light
		look.set_shader_parameter("light",light)
