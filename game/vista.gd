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
# Since 0.43 it also lifts at an edge: where the land ahead of the camera
# falls away and stays low (a cliff over the western sea), stopping there for a
# moment opens the view, and setting off or meeting a foe closes it. Walking
# along a cliff never moves the camera, so the chase is the same everywhere.
#
# Tiles are only drawn near the traveller (world/stream.gd), so beyond them
# this draws the whole region once, coarsely (a post every 48 m, a painted
# pixel every 16 m), the sea and the hills outside it, a sky, and haze that
# begins beyond the ordinary view. All of it is prototype tuning.

const Tone = preload("res://tone.gd")
const Ground = preload("res://world/ground.gd")
const Map = preload("res://world/map.gd")
const Shun = preload("res://shun.gd")

# Prominence (m above the land around) at which the lift starts and is full.
const RISE_FROM := 6.0
const RISE_FULL := 34.0
# How far the land ahead must lie below (m) for a view, and how long to stand
# still before it opens. About a twentieth of the region's open ground has one
# and no town does.
const FALL_FROM := 5.0
const FALL_FULL := 13.0
const FAR := 120.0          # what counts as below, from here on
const RISER := 1.5          # and anything this much higher blocks it
const OUTLOOK := [45.0,75.0,120.0,190.0,300.0,440.0]
const FAN := [-18.0,-9.0,0.0,9.0,18.0]
const PAUSE := .7
const STILL := .35          # m/s
# Where the camera sits (boom) and where it looks, at rest and fully lifted.
const REST := 34.0
const BOOM := 13.0
const GAZE := 6.5
const PULL := 1.15          # how much further back at full lift
const CLOSE := .92          # but nearer at the rail of the gallery
const EASE := 1.4           # per second
# On a clear night whoever stands still up here looks a little further up, to
# the stars (0.59, star_signs.gd): this many degrees, so slowly that it seems to
# be the traveller's own idea.
# The lens opens as well, so that the traveller stays on the screen.
const STARWARD := 8.2
const LENS := 25.0          # degrees from top to bottom, everywhere else
const WIDER := 9.0
const DWELL := 2.5          # seconds of standing still first
# High up out of doors (the lighthouse gallery, 0.62) the view goes round with
# you: at the rail it looks the way you do, out from the middle. In by the
# glass it is the usual view again. RAILS is how far from the middle the rail’s
# part begins, and where it ends once it has begun.
const RAILS := [3.75,3.35]
# Where the land gives no height but there is something to look up at: the end
# of the West Pier and the bench above the beach, with the lighthouse across
# the bay. Stand still there and the view rises, as at the edge of a cliff.
# [east, north, how near, how far it looks down when it has].
const BENCHES := [[1288.9,3928.0,6.5,2.6],[1341.0,3951.5,3.4,2.6]]
const TURNS := 2.4          # how briskly it comes round, per second
const SWIFTEST := 115.0     # degrees a second at the very most
const SINK := 1.0
const STEP := 48.0
const HAZE := Color("c3d3da")
const ZENITH := Color("6f9bc6")
# Tiles (with their houses and trees) are kept this much further when lifted.
const REACH := 150.0

var coast
var map
var seas := []              # the materials that show far water (sea.gd)
var prominence := 0.0
var lift := 0.0
var fall := 0.0             # how far the land ahead drops away, m
var rested := 0.0           # seconds stood still
var invited := 0.0          # a scene asks for it: how far (voyage/voyage.gd)
var starward := 0.0         # how far the gaze has gone up to the stars, 0 to 1
var facing := 0.0           # which way the gallery's view looks, as VIEWS counts
var low := GAZE             # how far down it looks when it has risen
var swung := 0.0            # and how far it has taken over, 0 to 1
var _seen := Vector2(-1e6,0)
var beset := false
var far_land: MeshInstance3D
var _clock := 1.0
var _coverage: Image
var _mask: ImageTexture
var _edges: MeshInstance3D
var _vista_extent := Rect2()

func build(owner_):
	coast = owner_
	map = Map.shared()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not map.has_any_chunks():
		return
	var rel_ext: Rect2 = Ground.relief_extent()
	_vista_extent = rel_ext if rel_ext.size.x>0 and rel_ext.size.y>0 else map.extent
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/vista.gdshader")
	material.set_shader_parameter("paint",paint())
	Ground.wet(material)
	material.set_shader_parameter("biome",Ground.biome_map())
	_coverage = Image.create_empty(ceili(_vista_extent.size.x/Map.TILE),ceili(_vista_extent.size.y/Map.TILE),false,Image.FORMAT_R8)
	_mask = ImageTexture.create_from_image(_coverage)
	material.set_shader_parameter("coverage",_mask)
	far_land = MeshInstance3D.new()
	far_land.name = "FarLand"
	far_land.mesh = land_mesh()
	far_land.material_override = material
	far_land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_land.position = Vector3(_vista_extent.position.x,-SINK,-_vista_extent.position.y)
	add_child(far_land)
	_edges = MeshInstance3D.new()
	_edges.name = "TerrainEdges"
	var edge_material := material.duplicate() as ShaderMaterial
	edge_material.set_shader_parameter("seam",true)
	_edges.material_override = edge_material
	_edges.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_edges)
	if coast.stream:
		coast.stream.coverage_changed.connect(sync_ground)
		sync_ground()
	var outside := MeshInstance3D.new()
	outside.name = "Beyond"
	outside.mesh = beyond_mesh()
	var plain := ShaderMaterial.new()
	plain.shader = preload("res://art/beyond.gdshader")
	Ground.wet(plain)
	seas = [material,edge_material,plain]
	outside.material_override = plain
	outside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.position.y = -SINK
	add_child(outside)
	var sky := MeshInstance3D.new()
	sky.name = "Sky"
	var dome := SphereMesh.new()
	# Beyond where the haze is complete, inside where the camera stops (4000).
	# At 5000, as it was until 0.43, the sky was clipped away and never seen.
	dome.radius = 3850
	dome.height = 7700
	dome.radial_segments = 48
	dome.rings = 24
	sky.mesh = dome
	var air := ShaderMaterial.new()
	air.shader = preload("res://art/sky.gdshader")
	air.set_shader_parameter("haze",Tone.ink(HAZE))
	air.set_shader_parameter("zenith",Tone.ink(ZENITH))
	sky.material_override = air
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 20000
	coast.camera.add_child(sky)
	sky.top_level = false
	if coast.light:
		coast.light.sky = air
	var env: Environment = coast.camera.environment
	if env:
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = HAZE
		env.fog_light_energy = 1.0
		env.fog_sun_scatter = 0.0
		env.fog_density = 1.0
		env.fog_depth_begin = 140.0
		env.fog_depth_end = 3600.0
		env.fog_depth_curve = 1.0
		env.fog_sky_affect = 0.0
	# From here on the hour sets the haze and the sky (daylight.gd).
	if coast.light:
		coast.light.hour = -1.0
		coast.light.show_hour(coast.clock.hour)

# ------------------------------------------------------------ the camera

func measure(p: Vector2,storey:=0) -> float:
	var here: float = map.height(p,storey)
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

# How far below p the land ahead stays, averaged over the lens. The
# region's relief picture is close enough, and reading it loads no tiles.
func outlook(p: Vector2) -> float:
	var here := Ground.relief_at(p.x,p.y)
	var turn: float = coast.turn() if coast.has_method("turn") else 0.0
	var total := 0.0
	for a in FAN:
		# A camera turned by a positive angle looks west of north.
		var way := deg_to_rad(turn+a)
		var ahead := Vector2(-sin(way),cos(way))
		var below := 0.0
		var clear := true
		for d in OUTLOOK:
			var there := Ground.relief_at(p.x+ahead.x*d,p.y+ahead.y*d)
			if there>here+RISER:
				clear = false
				break
			if d>=FAR:
				below += here-there
		if clear:
			total += below/4.0
	return total/FAN.size()

func resting() -> bool:
	if coast.motion.velocity.length()>STILL:
		return false
	return not fighting()

# The ground always looks the same in a fight, so that a stride, or the pull
# on a bow, is the same distance on the screen every time.
func fighting() -> bool:
	# Nor does it for somebody who is only a light in the mist (wisp_view.gd).
	if coast.get("drift") and coast.drift.out():
		return true
	var fight = coast.get("fight")
	# Nor while something stands round them in the dark, as far as they can see it.
	if fight!=null and beset:
		return true
	return fight!=null and (fight.engaged!=null or (fight.archery!=null and fight.archery.stance>0))

func update(p: Vector2,dt: float):
	if not map or not map.has_any_chunks():
		return
	_clock += dt
	if _clock>=.1:
		_clock = 0.0
		beset = Shun.about(coast.get("fight"),p)
		prominence = measure(p,storey() if gallery(p) else 0)
	come_round(p,dt)
	rested = rested+dt if resting() else 0.0
	if rested>PAUSE and p.distance_squared_to(_seen)>1.0:
		_seen = p
		fall = outlook(p)
	var goal := smoothstep(RISE_FROM,RISE_FULL,prominence)
	if fighting():
		goal = 0.0
	if gallery(p):
		goal = 1.0
	elif map.building_at(p)!=null:
		goal = 0.0
	elif rested>PAUSE and bench(p):
		goal = 1.0
	elif rested>PAUSE:
		goal = maxf(goal,smoothstep(FALL_FROM,FALL_FULL,fall))
	goal = maxf(goal,invited)
	var here := bench(p)
	low = move_toward(low,here[3] if here and not gallery(p) else GAZE,dt*4.0)
	lift = lerpf(lift,goal,1.0-exp(-dt*EASE))
	if absf(lift-goal)<.0005:
		lift = goal
	var up: bool = lift>.75 and rested>DWELL and coast.get("skies")!=null and coast.skies.signs.worth_a_look()
	starward = move_toward(starward,1.0 if up else 0.0,dt*(.16 if up else .7))
	if coast.stream:
		coast.stream.far = REACH*lift

func storey() -> int:
	return coast.motion.storey

# Whether this is a floor under the open sky at the top of something.
func gallery(p: Vector2) -> bool:
	if storey()==0:
		return false
	var plan = map.building_at(p)
	return plan!=null and plan.open==storey()

# Whether the traveller stands where far woods and houses show (farland.gd), or
# is on the stairs up to it, so that they are there in time.
func sees_far(p: Vector2) -> bool:
	if not map:
		return false
	if storey()==0:
		return not bench(p).is_empty()
	var plan = map.building_at(p)
	return plan!=null and plan.open>=0 and storey()>0

# Round the gallery the view follows, always outward from the middle.
func come_round(p: Vector2,dt: float):
	var out := false
	if gallery(p):
		var from: Vector2 = p-map.building_at(p).centre
		out = from.length()>RAILS[1 if swung>0 else 0]
		if out:
			var way := rad_to_deg(atan2(-from.x,from.y))
			if swung<=0:
				facing = coast.usual()
			var short := wrapf(way-facing,-180.0,180.0)
			facing += clampf(short*(1.0-exp(-dt*TURNS)),-SWIFTEST*dt,SWIFTEST*dt)
	if swung>0 and not out:
		# Back to the usual view, the short way round.
		var home := wrapf(coast.usual()-facing,-180.0,180.0)
		facing += clampf(home*(1.0-exp(-dt*TURNS*1.4)),-SWIFTEST*dt,SWIFTEST*dt)
		if absf(home)<.2:
			swung = 0.0
	elif out:
		swung = 1.0

func bench(p: Vector2) -> Array:
	for b in BENCHES:
		if p.distance_squared_to(Vector2(b[0],b[1]))<b[2]*b[2]:
			return b
	return []

func boom() -> float:
	return lerpf(REST,BOOM,eased())
func gaze() -> float:
	return lerpf(REST,low,eased())-STARWARD*upward()
func lens() -> float:
	return LENS+WIDER*upward()
func upward() -> float:
	return starward*starward*(3.0-2.0*starward)*lift
func pull() -> float:
	return lerpf(1.0,CLOSE if swung>0 else PULL,eased())
func eased() -> float:
	return lift*lift*(3.0-2.0*lift)

# Refresh only on placement or eviction. A pending load must still show
# distant ground. The mask uses the same north-at-top UVs as the paint.
func sync_ground():
	_coverage.fill(Color.BLACK)
	var places := PackedVector3Array()
	var uvs := PackedVector2Array()
	var shown: Dictionary = coast.stream.shown
	for key in shown:
		var tile = map.tiles.get(key)
		if not tile or Ground.deep(key):
			continue
		var corner := Map.origin(key)
		var cell := Vector2i((corner-_vista_extent.position)/Map.TILE)
		_coverage.set_pixel(cell.x,_coverage.get_height()-1-cell.y,Color.WHITE)
		for side in SIDES:
			if not shown.has(key+side):
				if tile.rims.is_empty():
					tile.rims = rims(tile.posts,key,_vista_extent)
				places.append_array(tile.rims[side][0])
				uvs.append_array(tile.rims[side][1])
	_mask.update(_coverage)
	if places.is_empty():
		_edges.mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	var up := PackedVector3Array()
	up.resize(places.size())
	up.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = laces(places.size()/(2*Ground.POSTS))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_edges.mesh = mesh

const SIDES := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var _laces := PackedInt32Array()

# The triangles of so many edges in a row.
func laces(count: int) -> PackedInt32Array:
	var each := (Ground.POSTS-1)*6
	for edge in range(_laces.size()/each,count):
		for i in range(1,Ground.POSTS):
			for offset in [-2,-1,0,0,-1,1]:
				_laces.append((edge*Ground.POSTS+i)*2+offset)
	return _laces.slice(0,count*each)

func extent() -> Rect2:
	return _vista_extent

# What closes the vertical gap at each side of a tile: [places, picture places].
# Each coarse edge spans 24 detailed segments. Interpolate its actual endpoints,
# since the relief between them may be several metres above or below the
# straight line. Any thread (world/tile_maker.gd), once Ground is primed.
static func rims(posts: PackedFloat32Array,key: Vector2i,area: Rect2) -> Dictionary:
	var out := {}
	var corner := Map.origin(key)
	var stride := int(STEP/Ground.POST_STEP)
	for side in SIDES:
		var start := Vector2(maxi(side.x,0),maxi(side.y,0))*Map.TILE
		var along := Vector2(abs(side.y),abs(side.x))
		var low := 0.0
		var high := 0.0
		var places := PackedVector3Array()
		var uvs := PackedVector2Array()
		for i in Ground.POSTS:
			var local := start+along*i*Ground.POST_STEP
			var p := corner+local
			if i%stride==0:
				low = Ground.relief_at(p.x,p.y)-SINK
				var next := p+along*STEP
				high = Ground.relief_at(next.x,next.y)-SINK
			var coarse := lerpf(low,high,float(i%stride)/stride)
			var detail := Ground.height(posts,local.x,local.y)
			var uv := (p-area.position)/area.size
			places.append(Vector3(p.x,minf(detail,coarse),-p.y))
			places.append(Vector3(p.x,maxf(detail,coarse),-p.y))
			uvs.append(Vector2(uv.x,1.0-uv.y))
			uvs.append(Vector2(uv.x,1.0-uv.y))
		out[side] = [places,uvs]
	return out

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

# Paint texture for the full regional macro canvas (macro_ground.png, 4 m/px).
func paint() -> ImageTexture:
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
	var rgb := []
	for c in colours:
		var shown: Color = c*tint
		rgb.append([clampi(int(shown.r*255),0,255),clampi(int(shown.g*255),0,255),clampi(int(shown.b*255),0,255)])
	if FileAccess.file_exists(Ground.MACRO_GROUND):
		var macro := Image.new()
		if macro.load(ProjectSettings.globalize_path(Ground.MACRO_GROUND))==OK:
			if macro.get_width()>512 or macro.get_height()>512:
				macro.resize(maxi(2,macro.get_width()/4),maxi(2,macro.get_height()/4),Image.INTERPOLATE_NEAREST)
			var cols := macro.get_width()
			var rows := macro.get_height()
			var kinds := Ground.classify(macro)
			var bytes := PackedByteArray()
			bytes.resize(cols*rows*4)
			for k in cols*rows:
				var paint_: Array = rgb[kinds[k]]
				bytes[k*4] = paint_[0]
				bytes[k*4+1] = paint_[1]
				bytes[k*4+2] = paint_[2]
				# Water is clear: the shader draws the sea there.
				bytes[k*4+3] = 0 if kinds[k] in [Ground.WATER,Ground.DECK] else 255
			var out_img := Image.create_from_data(cols,rows,false,Image.FORMAT_RGBA8,bytes)
			out_img.generate_mipmaps()
			return ImageTexture.create_from_image(out_img)
	# Fallback when no macro_ground.png exists (e.g. small test worlds).
	var cols := maxi(2,int(_vista_extent.size.x/8.0))
	var rows := maxi(2,int(_vista_extent.size.y/8.0))
	var bytes := PackedByteArray()
	bytes.resize(cols*rows*3)
	for k in cols*rows:
		bytes[k*3] = rgb[4][0]; bytes[k*3+1] = rgb[4][1]; bytes[k*3+2] = rgb[4][2]
	var out_img := Image.create_from_data(cols,rows,false,Image.FORMAT_RGB8,bytes)
	out_img.generate_mipmaps()
	return ImageTexture.create_from_image(out_img)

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

# Coarse macro terrain mesh sampled from relief.png at STEP (48 m/post).
func land_mesh() -> ArrayMesh:
	var cols := int(_vista_extent.size.x/STEP)+1
	var rows := int(_vista_extent.size.y/STEP)+1
	var high := PackedFloat32Array()
	high.resize(cols*rows)
	for j in rows:
		var n := _vista_extent.position.y+j*STEP
		for i in cols:
			var e := _vista_extent.position.x+i*STEP
			high[j*cols+i] = Ground.relief_at(e,n)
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

# What lies outside the macro canvas, to the horizon: sea to the west, rising
# hills elsewhere. A vertex every 192 m.
const CELL := 192.0
const OUT := 18
func beyond_mesh() -> ArrayMesh:
	var cols := int(_vista_extent.size.x/CELL)+1+OUT*2
	var rows := int(_vista_extent.size.y/CELL)+1+OUT*2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var area: Rect2 = _vista_extent
	var inner := area.grow(-1.0)
	var sea := Color(.105,.33,.305,0)
	for j in rows:
		for i in cols:
			var p: Vector2 = area.position+Vector2(i-OUT,j-OUT)*CELL
			var q: Vector2 = p.clamp(inner.position,inner.end)
			var d: float = p.distance_to(q)
			var h := -8.0
			var colour := sea
			if d>.5 or not area.grow(-2.0).has_point(p):
				var wet: bool = p.x<area.position.x+.5
				if wet:
					h = -Ground.WATER_DIP
				else:
					var edge: float = Ground.relief_at(q.x,q.y)
					var swell := smoothstep(0.0,400.0,d)
					h = edge-.5+32.0*(1.0-exp(-d/620.0))+swell*(14.0*sin(p.x/310.0+1.0)*sin(p.y/270.0)+7.0*sin(p.x/131.0)*sin(p.y/157.0+2.0))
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
