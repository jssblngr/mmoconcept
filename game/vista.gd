extends Node3D

# What standing high shows (0.41). Client only; nothing here is gameplay.
#
# The camera is fixed (34 degrees down, the traveller in the middle) and
# stays so on ordinary ground. Where the traveller stands well above the
# land around (a hilltop, the head of a tower) it lifts its gaze: the pitch
# eases toward the horizon and the traveller sinks toward the lower third
# of the screen, so the land below falls away and the far hills and the sea
# come into view. How far it lifts depends only on how high the traveller
# stands above the ground around them (prominence), so it comes on while
# climbing and goes as you come down, with no key and no switch.
#
# Tiles are only drawn near the traveller (world/stream.gd), so beyond them
# this draws the whole region once, coarsely (a post every 4 m, a painted
# pixel every 2 m), the sea and the hills outside it, a sky, and haze that
# begins beyond the ordinary view. All of it is prototype tuning.

const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")

# Prominence (m above the land around) at which the lift starts and is full.
const RISE_FROM := 3.0
const RISE_FULL := 22.0
# Where the camera sits (boom) and where it looks, at rest and fully lifted.
const REST := 34.0
const BOOM := 15.0
const GAZE := 8.5
const PULL := 1.15          # how much further back at full lift
const EASE := 1.4           # per second
# The coarse land is not drawn nearer than this: tiles are always placed
# by world/stream.gd MUST (72 m), and it lies a little under them.
const NEAR := 66.0
const SINK := 1.0
const STEP := 4.0
const HAZE := Color("c3d3da")
const ZENITH := Color("6f9bc6")
# Tiles (with their houses and trees) are kept this much further when lifted.
const REACH := 150.0

var coast
var map
var prominence := 0.0
var lift := 0.0
var far_land: MeshInstance3D
var _clock := 1.0
var _material: ShaderMaterial

func build(owner_):
	coast = owner_
	map = Map.shared()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if map.tiles.is_empty():
		return
	_material = ShaderMaterial.new()
	_material.shader = preload("res://art/vista.gdshader")
	_material.set_shader_parameter("paint",paint())
	_material.set_shader_parameter("near_edge",NEAR)
	far_land = MeshInstance3D.new()
	far_land.name = "FarLand"
	far_land.mesh = land_mesh()
	far_land.material_override = _material
	far_land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_land.position = Vector3(map.extent.position.x,-SINK,-map.extent.position.y)
	add_child(far_land)
	var outside := MeshInstance3D.new()
	outside.name = "Beyond"
	outside.mesh = beyond_mesh()
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.roughness = 1.0
	outside.material_override = plain
	outside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.position.y = -SINK
	add_child(outside)
	var sky := MeshInstance3D.new()
	sky.name = "Sky"
	var dome := SphereMesh.new()
	dome.radius = 3000
	dome.height = 6000
	dome.radial_segments = 24
	dome.rings = 12
	sky.mesh = dome
	var air := ShaderMaterial.new()
	air.shader = preload("res://art/sky.gdshader")
	air.set_shader_parameter("haze",HAZE)
	air.set_shader_parameter("zenith",ZENITH)
	sky.material_override = air
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 16000
	coast.camera.add_child(sky)
	sky.top_level = false
	var env: Environment = coast.camera.environment
	if env:
		# Haze only beyond what the ordinary view shows (about 110 m from
		# the camera at the widest zoom), so nothing near changes colour.
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = HAZE
		env.fog_light_energy = 1.0
		env.fog_sun_scatter = 0.0
		env.fog_density = 1.0
		env.fog_depth_begin = 140.0
		env.fog_depth_end = 3000.0
		env.fog_depth_curve = 1.0
		env.fog_sky_affect = 0.0

# ------------------------------------------------------------ the camera

# How high p stands above the land around it: against the mean of the
# ground on rings 30, 60 and 100 m away.
func measure(p: Vector2) -> float:
	var here: float = map.height(p)
	var total := 0.0
	var count := 0
	for ring in [30.0,60.0,100.0]:
		for k in 12:
			var q: Vector2 = p+Vector2.from_angle(k*TAU/12+ring)*ring
			if not map.covers(q):
				continue
			total += map.height(q)
			count += 1
	return here-total/count if count else 0.0

func update(p: Vector2,dt: float):
	if not map or map.tiles.is_empty():
		return
	_clock += dt
	if _clock>=.1:
		_clock = 0.0
		prominence = measure(p)
	var goal := smoothstep(RISE_FROM,RISE_FULL,prominence)
	lift = lerpf(lift,goal,1.0-exp(-dt*EASE))
	if absf(lift-goal)<.0005:
		lift = goal
	if coast.stream:
		coast.stream.far = REACH*lift

# Degrees below level: where the camera sits behind the traveller, and
# where it looks.
func boom() -> float:
	return lerpf(REST,BOOM,eased())
func gaze() -> float:
	return lerpf(REST,GAZE,eased())
func pull() -> float:
	return lerpf(1.0,PULL,eased())
func eased() -> float:
	return lift*lift*(3.0-2.0*lift)

func follow(focus: Vector3):
	if _material:
		_material.set_shader_parameter("focus",focus)

# The heading in map coordinates for a cursor, by where it points on the
# level ground the traveller stands on. Used only while lifted: at rest the
# old rule (motion.gd steer) holds exactly.
func heading(cursor: Vector2,feet: Vector3,view_height: float) -> Vector2:
	var camera: Camera3D = coast.camera
	var from := camera.project_ray_origin(cursor)
	var along := camera.project_ray_normal(cursor)
	var toward := Vector2(along.x,-along.z)
	if along.y<-.02:
		var hit := from+along*((feet.y-from.y)/along.y)
		toward = Vector2(hit.x-feet.x,-(hit.z-feet.z))
	var centre := camera.unproject_position(feet+Vector3.UP*.85)
	var distance := cursor.distance_to(centre)/view_height
	return toward.normalized()*clampf((distance-.027)/.21,0,1)

# ------------------------------------------------------------ the far land

# A pixel every 2 m in the colours the tiles' ground is drawn in.
func paint() -> ImageTexture:
	# The turf as it looks from above in daylight (matched by eye to renders).
	var turf := Color(.40,.41,.16)
	var sett := Color(.55,.52,.47)
	var source: Texture2D = load("res://art/causeway.png")
	if source:
		var image := source.get_image()
		if image.is_compressed():
			image.decompress()
		sett = mean(image,Rect2(.4875,.1875,.025,.125))
	var tint := Color(.91,.92,.80)
	var colours := [turf*1.02,Color(.40,.28,.17).lerp(turf,.18),sett*Color(.82,.73,.64),
		Color(.74,.63,.43).lerp(turf,.1),Color(.115,.36,.38),Color(.42,.40,.36).lerp(turf,.5),Color(.115,.36,.38)]
	# (From afar the rim's broad cliffs read as bare upland, so they are
	# drawn half way to the turf.)
	var cols := int(map.extent.size.x/2.0)
	var rows := int(map.extent.size.y/2.0)
	var bytes := PackedByteArray()
	bytes.resize(cols*rows*3)
	var rgb := []
	for c in colours:
		var shown: Color = c*tint
		rgb.append([clampi(int(shown.r*255),0,255),clampi(int(shown.g*255),0,255),clampi(int(shown.b*255),0,255)])
	# Beyond any tile: the sea.
	for k in cols*rows:
		bytes[k*3] = rgb[4][0]
		bytes[k*3+1] = rgb[4][1]
		bytes[k*3+2] = rgb[4][2]
	var first := Map.key_at(map.extent.position+Vector2.ONE)
	for key in map.tiles:
		var tile = map.tiles[key]
		var c0: int = (key.x-first.x)*32
		var r0: int = rows-(key.y-first.y+1)*32
		for r in 32:
			var o := ((r0+r)*cols+c0)*3
			var line := (r*4+1)*Ground.PIXELS+1
			for c in 32:
				var paint_: Array = rgb[tile.kinds[line+c*4]]
				bytes[o] = paint_[0]
				bytes[o+1] = paint_[1]
				bytes[o+2] = paint_[2]
				o += 3
	var image := Image.create_from_data(cols,rows,false,Image.FORMAT_RGB8,bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func mean(image: Image,part: Rect2) -> Color:
	var w := image.get_width()
	var h := image.get_height()
	var total := Color(0,0,0)
	var count := 0
	for y in range(int(part.position.y*h),int(part.end.y*h),4):
		for x in range(int(part.position.x*w),int(part.end.x*w),4):
			total += image.get_pixel(x,y)
			count += 1
	return total/maxf(count,1)

# The tiles' own posts, every fourth one.
func land_mesh() -> ArrayMesh:
	var cols := int(map.extent.size.x/STEP)+1
	var rows := int(map.extent.size.y/STEP)+1
	var high := PackedFloat32Array()
	high.resize(cols*rows)
	high.fill(-Ground.WATER_DIP)
	var first := Map.key_at(map.extent.position+Vector2.ONE)
	var per := int(Ground.TILE/STEP)
	for key in map.tiles:
		var tile = map.tiles[key]
		var c0: int = (key.x-first.x)*per
		var r0: int = (key.y-first.y)*per       # rows count north from the south edge
		for j in per+1:
			for i in per+1:
				high[(r0+j)*cols+c0+i] = tile.posts[(Ground.POSTS-1-j*int(STEP))*Ground.POSTS+i*int(STEP)]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(cols*rows)
	normals.resize(cols*rows)
	uvs.resize(cols*rows)
	for j in rows:
		for i in cols:
			var k := j*cols+i
			vertices[k] = Vector3(i*STEP,high[k],-j*STEP)
			uvs[k] = Vector2(float(i)/(cols-1),1.0-float(j)/(rows-1))
			var west := high[j*cols+maxi(i-1,0)]
			var east := high[j*cols+mini(i+1,cols-1)]
			var south := high[maxi(j-1,0)*cols+i]
			var north := high[mini(j+1,rows-1)*cols+i]
			normals[k] = Vector3(west-east,2.0*STEP,north-south).normalized()
	indices.resize((cols-1)*(rows-1)*6)
	var at := 0
	for j in rows-1:
		for i in cols-1:
			var a := j*cols+i
			var b := a+1
			var c := a+cols+1
			var d := a+cols
			indices[at] = a; indices[at+1] = c; indices[at+2] = b
			indices[at+3] = a; indices[at+4] = d; indices[at+5] = c
			at += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

# What lies outside the tiles, to the horizon: the sea where the edge is
# water, rising ground elsewhere. Nobody can go there; it only closes the
# view. A vertex every 64 m.
const CELL := 64.0
const OUT := 40
func beyond_mesh() -> ArrayMesh:
	var cols := int(map.extent.size.x/CELL)+1+OUT*2
	var rows := int(map.extent.size.y/CELL)+1+OUT*2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var area: Rect2 = map.extent
	var inner := area.grow(-1.0)
	var sea := Color(.105,.33,.305)
	for j in rows:
		for i in cols:
			var p: Vector2 = area.position+Vector2(i-OUT,j-OUT)*CELL
			var q: Vector2 = p.clamp(inner.position,inner.end)
			var d: float = p.distance_to(q)
			var h := -8.0
			var colour := sea
			if d>.5 or not area.grow(-2.0).has_point(p):
				var wet: bool = map.kind_at(q)==Ground.WATER
				if wet:
					h = -Ground.WATER_DIP
				else:
					var edge: float = map.height(q)
					var swell := smoothstep(0.0,400.0,d)
					h = edge-.5+26.0*(1.0-exp(-d/520.0))+swell*(11.0*sin(p.x/310.0+1.0)*sin(p.y/270.0)+6.0*sin(p.x/131.0)*sin(p.y/157.0+2.0))
					colour = Color(.25,.33,.19).lerp(Color(.36,.37,.31),clampf((h-30.0)/40.0,0,1))
			st.set_color(colour)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x,h,-p.y))
	for j in rows-1:
		for i in cols-1:
			var a := j*cols+i
			var b := a+1
			var c := a+cols+1
			var d := a+cols
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(a); st.add_index(d); st.add_index(c)
	st.generate_normals()
	return st.commit()
