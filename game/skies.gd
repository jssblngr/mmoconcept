extends Node3D

# What the weather looks like (0.59): cloud, the shadows of clouds, rain and
# snow in the air, what lies on the ground, the leaves of the season and the
# signs in the stars. Client only, and only to look at: weather.gd says what
# the weather is, and online that comes from the server.
#
# Most of it is a few numbers set for all shaders at once (weather.gdshaderinc)
# so that the ground, the plants, the far hills and the water agree. Nothing
# reads the screen back or keeps a picture of its own, for the M1 Air's sake.
#
# The clouds go by the day of the world, so in shared play everybody sees the
# same shadow cross the same field.

const Weather = preload("res://weather.gd")
const Ground = preload("res://world/ground.gd")
const Trails = preload("res://trails.gd")
const Roofs = preload("res://world/roofs.gd")
const Map = preload("res://world/map.gd")
const Thunder = preload("res://thunder.gd")
const PACE := Vector2(3.1,-1.7)      # how fast clouds go, metres a second east and south
const ROUND := 1026528.0             # metres after which their pattern starts over
const DARK := .74                    # how much of the sun a cloud takes
const CARDS := 2600                  # drops or flakes in the air at the very most
const BOX := Vector3(46,24,46)       # the same as in falling.gdshader
const RAIN_FALLS := 15.0             # metres a second
const SNOW_FALLS := 1.7
const PRINTS := 1200                 # steps in the snow kept at once
const PRINT_LASTS := 240.0           # seconds, and a fifth of that while it snows hard

var coast
var weather
var cloud := 0.0                     # these ease toward what weather.gd says
var fall := 0.0
var white := 0.0                     # how much of what falls here is snow
var wind := Vector2(2,0)
var wet := 0.0
var open := 1.0                      # 1 under the sky, 0 under a roof
var air := 1.0                       # how much of what falls is seen: none from indoors
var shade := 0.0                     # of a cloud, where the traveller is
var lying := 0.0                     # snow under the traveller, cm
var flash := 0.0                     # of lightning, this moment (daylight.gd)
var flashes := true                  # may be shown at all (system.gd)
var _bolt := {"age":INF,"far":0.0}
var _strike := -1
var _claps := []                     # thunder on its way here: seconds yet, and metres
var signs                            # star_signs.gd
var _seconds := 0.0                  # the clouds' own clock
var _day := -1.0
var _stood := 0.0
var _seen := -1
var _begun := false
var _run := [Vector3.ZERO,Vector3.ZERO]
var _air: Array[MeshInstance3D] = []
var _look := 0.0
var _laid := []                      # what wears a coat of snow (snowed.gdshader)
var _coat: ShaderMaterial
var _steps: MultiMeshInstance3D
var _next := 0
var _strides := {}
var _paths := {}                     # trodden snow (trails.gd), a mesh to a patch
var _path_look: ShaderMaterial
var _clock := 0.0

func build(owner_):
	coast = owner_
	weather = coast.weather
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cards := loose_cards()
	for flakes in 2:
		var sheet := MeshInstance3D.new()
		sheet.name = ["Rain","Snow"][flakes]
		sheet.mesh = cards
		var look := ShaderMaterial.new()
		look.shader = preload("res://art/falling.gdshader")
		look.set_shader_parameter("flakes",float(flakes))
		look.render_priority = 2
		sheet.material_override = look
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.custom_aabb = AABB(Vector3(-2e4,-2e3,-2e4),Vector3(4e4,4e3,4e4))
		sheet.visible = false
		add_child(sheet)
		_air.append(sheet)
	_coat = ShaderMaterial.new()
	_coat.shader = preload("res://art/snowed.gdshader")
	_path_look = ShaderMaterial.new()
	_path_look.shader = preload("res://art/trail.gdshader")
	lay_steps()
	lay_rings()
	signs = preload("res://star_signs.gd").new()
	signs.name = "Signs"
	add_child(signs)
	signs.build(coast)
	if coast.stream:
		coast.stream.coverage_changed.connect(func():
			_look = 0.0
			_about = Vector2(INF,INF))

func loose_cards() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 59
	var places := PackedVector3Array()
	var corners := PackedVector2Array()
	var own := PackedVector2Array()
	var order := PackedInt32Array()
	for i in CARDS:
		var at := Vector3(rng.randf(),rng.randf(),rng.randf())
		var mark := Vector2((i+.5)/CARDS,rng.randf())
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			places.append(at)
			corners.append(corner)
			own.append(mark)
		for k in [0,1,2,0,2,3]:
			order.append(i*4+k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_TEX_UV2] = own
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func put(name_: String,value):
	RenderingServer.global_shader_parameter_set(name_,value)

static func four(kept: PackedFloat32Array,from: int) -> Vector4:
	return Vector4(kept[from],kept[from+1],kept[from+2],kept[from+3])

# ------------------------------------------------------------ each frame

# At sea on the way over (voyage/voyage.gd) it is always fair, whatever the day is
# ashore. The world's own weather is there at once when she has landed.
func calm():
	_begun = false
	_seen = -1
	cloud = 0.0
	fall = 0.0
	wet = 0.0
	shade = 0.0
	flash = 0.0
	_bolt.age = INF
	_claps.clear()
	signs.shown = 0.0
	signs.hide()
	for cards in _air:
		cards.visible = false

# shut is how far the ship's rooms are closed about them, in port.
func advance(dt: float,shut:=0.0):
	var p: Vector2 = coast.motion.point
	var height: float = coast.motion.height_at(p)
	var part := 1.0-exp(-dt*.6)
	if not _begun:
		part = 1.0
		_begun = true
	cloud = lerpf(cloud,weather.cloud,part)
	fall = lerpf(fall,weather.fall,part)
	wet = lerpf(wet,weather.wet,part)
	wind = wind.lerp(weather.wind,part)
	white = lerpf(white,Weather.white(weather.warmth_at(p,height)),part)
	open = move_toward(open,1.0 if coast.motion.open_sky() and shut<.5 else 0.0,dt*2.5)
	# Under a tent or a porch it still falls all round (roofs.gd). In a house or
	# a cave nothing outside is seen.
	var walls: float = maxf(coast.stream.housed() if coast.stream else 0.0,coast.light.shelter if coast.light else 0.0)
	air = move_toward(air,0.0 if Ground.under(p) else 1.0-maxf(walls,shut),dt*5.0)
	carry_clouds(dt)
	shade = shade_at(p)
	lightning(dt,p)
	_clock += dt*(1.0+4.0*fall*white)
	if weather.told!=_seen:
		_seen = weather.told
		show_snow()
	lying = weather.snow_at(p,height) if coast.motion.open_sky() else 0.0
	blow(dt)
	leave_steps(dt)
	draw_paths()
	coat(dt)

# How far the clouds have come. weather.day moves on with the world's clock and
# is told every couple of seconds; when it stands still (a held hour, a test)
# they drift on by themselves.
func carry_clouds(dt: float):
	_seconds += dt
	if weather.day!=_day:
		var due: float = weather.day*coast.clock.DAY
		if _day<0 or absf(due-_seconds)>4.0:
			_seconds = due
		else:
			_seconds = lerpf(_seconds,due,.1)
		_day = weather.day

# A strike when its moment comes, seen at once and heard when it gets here.
func lightning(dt: float,p: Vector2):
	var n := Thunder.stretch(_seconds)
	var late := _seconds-Thunder.strikes_at(n)
	if n!=_strike and late>=0:
		_strike = n
		if late<1.0 and _bolt.age>=Thunder.REST and Thunder.strikes(n,weather.thunder):
			_bolt = {"age":0.0,"far":Thunder.metres(n,p)}
			_claps.append([Thunder.delay(_bolt.far),_bolt.far])
	_bolt.age += dt
	# No window lets it down into a cellar.
	flash = Thunder.glow(_bolt.age,_bolt.far) if flashes and coast.motion.storey>=0 else 0.0
	for clap in _claps:
		clap[0] -= dt
	while _claps and _claps[0][0]<-2.0:
		_claps.pop_front()       # with nobody to hear it

# How far off each clap is that is heard now (audio/soundscape.gd).
func claps() -> Array:
	var now := _claps.filter(func(c): return c[0]<=0)
	_claps = _claps.filter(func(c): return c[0]>0)
	return now.map(func(c): return c[1])

func gone() -> Vector2:
	return drifted(_seconds)

static func drifted(seconds: float) -> Vector2:
	return Vector2(fposmod(seconds*PACE.x,ROUND),fposmod(seconds*PACE.y,ROUND))

# The edge of a cloud in the pattern: the lower, the more of them. EDGES is
# measured from the pattern itself, for a tenth more of the ground at a time.
const EDGES := [.98,.711,.643,.592,.545,.501,.456,.409,.357,.288,.012]
func edge() -> float:
	return edge_of(cloud)

static func edge_of(cover: float) -> float:
	var x := clampf(cover*.9,0.0,1.0)*10.0
	return lerpf(EDGES[int(x)],EDGES[mini(int(x)+1,10)],fposmod(x,1.0))

# Shadows with edges need some sun: none under a clear sky or a whole one.
func contrast() -> float:
	return edged(cloud)

static func edged(cover: float) -> float:
	return smoothstep(.04,.20,cover)*(1.0-smoothstep(.68,.94,cover))

# The same sums as weather.gdshaderinc, for the one place the sun is set by.
static func draw(x: float,y: float) -> float:
	var m := fposmod(x,289.0)
	var a := fmod((34.0*m+1.0)*m,289.0)+fposmod(y,289.0)
	return fmod((34.0*a+1.0)*a,289.0)/289.0

static func noise(p: Vector2) -> float:
	var i := p.floor()
	var f := p-i
	f = f*f*(Vector2(3,3)-2.0*f)
	return lerpf(lerpf(draw(i.x,i.y),draw(i.x+1,i.y),f.x),lerpf(draw(i.x,i.y+1),draw(i.x+1,i.y+1),f.x),f.y)

func shade_at(p: Vector2) -> float:
	return shade_over(p,cloud,_seconds)

# The same from the weather alone, for whoever decides (sunglass.gd).
static func shade_over(p: Vector2,cover: float,seconds: float) -> float:
	var at := Vector2(p.x,-p.y)-drifted(seconds)
	var n := noise(at/96.0)*.66+noise(at/37.0+Vector2(19,19))*.34
	var from := edge_of(cover)
	return smoothstep(from-.07,from+.09,n)

# Called by daylight.gd as it sets the sun, so that the shadows on the ground
# and the light on the traveller are always of the same moment.
func cast(sun_part: float):
	var way := gone()
	put("cloud_cast",Vector4(way.x,way.y,edge(),DARK*sun_part*contrast()))
	put("sky_state",Vector4(cloud,fall*(1.0-white)*air,fall*white*air,shade))
	put("air_cover",cloud)

func show_snow():
	put("snow_low",four(weather.snow,0))
	put("snow_high",four(weather.snow,4))
	put("drift_low",four(weather.drifts,0))
	put("drift_high",four(weather.drifts,4))
	put("ice_low",four(weather.ice,0))
	put("ice_high",four(weather.ice,4))
	var leaves := Weather.leaves(weather.day)
	put("year_state",Vector4(leaves.x,leaves.y,Weather.faded(weather.day),wet))

# ------------------------------------------------------------ in the air

func blow(dt: float):
	shelter(coast.motion.point)
	var focus: Vector3 = coast.hero.get_global_transform_interpolated().origin if coast.hero.is_inside_tree() else Vector3.ZERO
	for flakes in 2:
		var falls: float = fall*air*(white if flakes else 1.0-white)
		var cards := _air[flakes]
		cards.visible = falls>.015
		if not cards.visible:
			continue
		var way := Vector3(wind.x,0,-wind.y)*(.55 if flakes else .42)-Vector3.UP*(SNOW_FALLS if flakes else RAIN_FALLS)
		var run: Vector3 = _run[flakes]+way*dt
		_run[flakes] = Vector3(fposmod(run.x,BOX.x),fposmod(run.y,BOX.y),fposmod(run.z,BOX.z))
		var look: ShaderMaterial = cards.material_override
		look.set_shader_parameter("focus",focus)
		look.set_shader_parameter("run",_run[flakes])
		look.set_shader_parameter("along",way.normalized())
		look.set_shader_parameter("amount",pow(falls,.8))

# The roofs near enough to fall on, the nearest first.
const ABOUT := 40.0
var _about := Vector2(INF,INF)
func shelter(p: Vector2):
	if p.distance_to(_about)<4.0:
		return
	_about = p
	var near := []
	for y in [-1,0,1]:
		for x in [-1,0,1]:
			var tile = coast.motion.map.tiles.get(Map.key_at(p)+Vector2i(x,y)) if coast.motion.map.get("tiles") else null
			if tile and tile.data.has("roofs"):
				near.append_array(tile.data.roofs)
	var far := func(b): return p.distance_to(Vector2(b[0],b[1]))-maxf(b[4],b[5])
	near = near.filter(func(b): return far.call(b)<ABOUT)
	near.sort_custom(func(a,b): return far.call(a)<far.call(b))
	for cards in _air:
		Roofs.tell(cards.material_override,near)

# ------------------------------------------------------------ puddles

# The same sums as weather.gdshaderinc: how deep the water stands at a place, 0
# to 1. Only for looks and sound. Nobody is slowed by it.
static func puddle_bed(p: Vector2) -> float:
	var q := Vector2(p.x*.82-p.y*.57,-p.y*.82-p.x*.57)
	return noise(q/2.9)*.52+noise(q/1.3+Vector2(31,31))*.20+noise(q/26.0+Vector2(7,7))*.28

static func puddle_edge(wet_: float) -> float:
	return lerpf(.84,.635,pow(clampf(wet_*1.06-.06,0.0,1.0),.6))

const HOLDS := {Ground.EARTH:0.0,Ground.COBBLES:.035,Ground.GRASS:.12}
const LEVEL := .19                   # metres down for each metre along
func puddle_at(p: Vector2,level:=0) -> float:
	if wet<.1 or level!=0 or Ground.under(p):
		return 0.0
	var map = coast.motion.map
	var kind: int = map.kind_at(p)
	if not HOLDS.has(kind) or map.on_boards(p) or map.building_at(p) or map.roofed(p):
		return 0.0
	var deep: float = puddle_bed(p)-puddle_edge(wet)-HOLDS[kind]
	if deep<=0 or coast.motion.slope_at(p).length()>LEVEL or coast.motion.snowed(p,level).x>.5:
		return 0.0
	return clampf(deep*9.0,.1,1.0)

const SPLASHES := 48
var _rings: MultiMeshInstance3D
var _ring := 0
func lay_rings():
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var way := Vector2.from_angle(k*2.4)*(.55+.45*draw(k,3))
		var tone := Color(way.x*.5+.5,way.y*.5+.5,draw(k,9),1.0) if k else Color(0,0,0,0)
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			made.set_color(tone)
			made.set_uv(corner)
			made.add_vertex(Vector3(corner.x-.5,0,corner.y-.5))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = made.commit()
	many.instance_count = SPLASHES
	for i in SPLASHES:
		many.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,-500,0)))
		many.set_instance_custom_data(i,Color(0,-1000,0,0))
	_rings = MultiMeshInstance3D.new()
	_rings.name = "Splashes"
	_rings.multimesh = many
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.custom_aabb = AABB(Vector3(-2e4,-2e3,-2e4),Vector3(4e4,4e3,4e4))
	_rings.material_override = ShaderMaterial.new()
	_rings.material_override.shader = preload("res://art/splash.gdshader")
	_rings.visible = false
	add_child(_rings)

func splash(p: Vector2,size: float):
	var place := Vector3(p.x,coast.motion.map.height(p)+.035,-p.y)
	_rings.multimesh.set_instance_transform(_ring,Transform3D(Basis.IDENTITY,place))
	_rings.multimesh.set_instance_custom_data(_ring,Color(size,_clock,0,0))
	_ring = (_ring+1)%SPLASHES

# ------------------------------------------------------------ steps in the snow

func lay_steps():
	var quad := PlaneMesh.new()
	quad.size = Vector2(1,1)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = PRINTS
	for i in PRINTS:
		many.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,-500,0)))
		many.set_instance_custom_data(i,Color(0,-1000,0,0))
	_steps = MultiMeshInstance3D.new()
	_steps.name = "Steps"
	_steps.multimesh = many
	_steps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steps.custom_aabb = AABB(Vector3(-2e4,-2e3,-2e4),Vector3(4e4,4e3,4e4))
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/footprints.gdshader")
	look.set_shader_parameter("lasts",PRINT_LASTS)
	_steps.material_override = look
	_steps.visible = false
	add_child(_steps)

func leave_steps(_dt: float):
	_steps.visible = not weather.bare
	_rings.visible = wet>=.1
	_rings.material_override.set_shader_parameter("clock",_clock)
	if weather.bare and wet<.1:
		return
	_steps.material_override.set_shader_parameter("clock",_clock)
	tread("",coast.motion.point,coast.motion.storey,.34,false)
	if coast.net and coast.net.get("others"):
		for who in coast.net.others:
			tread(who,coast.net.others[who].point,0,.34,false)
	for place in coast.creatures:
		var animal = coast.fight.actors[place]
		if animal.health>0:
			tread(place,animal.point,0,clampf(animal.definition.radius*.42,.14,.42),true)
	if _strides.size()>120:
		_strides.clear()

# One print for each stride somebody has gone, left and right by turns.
func tread(id,p: Vector2,level: int,size: float,paw: bool):
	var last: Array = _strides.get(id,[p,1.0])
	var by: Vector2 = p-last[0]
	var stride := size*(1.5 if paw else 2.1)
	if by.length()<stride and _strides.has(id):
		return
	_strides[id] = [p,-last[1]]
	if by.length()>stride*3 or level!=0:
		return
	var under: Vector2 = coast.motion.underfoot(p,level)
	var way := by.normalized()
	var at: Vector2 = p+way.orthogonal()*last[1]*size*(.5 if paw else .34)
	if under.x<1.5:
		if puddle_at(at,level)>0:
			splash(at,size*(1.4 if paw else 1.0))
		return
	var tilt: Vector2 = coast.motion.slope_at(at)
	var up := Vector3(-tilt.x,1,tilt.y).normalized()
	var ahead := Vector3(way.x,tilt.dot(way),-way.y).normalized()
	var side := ahead.cross(up).normalized()
	var place := Vector3(at.x,coast.motion.map.height(at)+.03,-at.y)
	var many := _steps.multimesh
	many.set_instance_transform(_next,Transform3D(Basis(side*size*(1.0 if paw else .52),up,-ahead*size),place))
	many.set_instance_custom_data(_next,Color(smoothstep(1.0,8.0,under.x),_clock,1.0 if paw else 0.0,0))
	_next = (_next+1)%PRINTS

# Snow trodden down: a sheet laid over the ground, one corner to each cell of a
# patch, that shows only as far as it is packed. A patch is made again when it
# or the one beside it has changed, and at most two in a frame.
const SIDE := Trails.SIDE
func draw_paths():
	var trails = weather.trails
	if trails.patches.is_empty() and _paths.is_empty():
		return
	var p: Vector2 = coast.motion.point
	var mid := Trails.key_at(Vector2i(p.floor()))
	for key in _paths.keys():
		if maxi(absi(key.x-mid.x),absi(key.y-mid.y))>Trails.NEAR+1:
			_paths[key].node.queue_free()
			_paths.erase(key)
	var made := 0
	for y in range(-Trails.NEAR,Trails.NEAR+1):
		for x in range(-Trails.NEAR,Trails.NEAR+1):
			var key := mid+Vector2i(x,y)
			var stamp := 0
			for by in [Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var patch = trails.patches.get(key+by)
				stamp = stamp*31+(patch.changed if patch else 0)
			if stamp==(_paths[key].stamp if _paths.has(key) else 0):
				continue
			if stamp==0:
				_paths[key].node.queue_free()
				_paths.erase(key)
				continue
			lay_path(key,stamp)
			made += 1
			if made==2:
				return

func lay_path(key: Vector2i,stamp: int):
	var from := key*SIDE
	var wide := SIDE+1
	if not _paths.has(key):
		var heights := PackedFloat32Array()
		for y in wide:
			for x in wide:
				heights.append(coast.motion.map.height(Vector2(from)+Vector2(x+.5,y+.5)))
		var node := MeshInstance3D.new()
		node.material_override = _path_look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(from.x,0,-from.y)
		add_child(node)
		_paths[key] = {"node":node,"heights":heights,"stamp":0}
	var path: Dictionary = _paths[key]
	path.stamp = stamp
	var places := PackedVector3Array()
	var packed := PackedColorArray()
	var order := PackedInt32Array()
	for y in wide:
		for x in wide:
			places.append(Vector3(x+.5,path.heights[y*wide+x]+.05,-y-.5))
			packed.append(Color(1,1,1,weather.trails.value(from+Vector2i(x,y))/255.0))
	for y in SIDE:
		for x in SIDE:
			var i := y*wide+x
			if packed[i].a+packed[i+1].a+packed[i+wide].a+packed[i+wide+1].a>0:
				order.append_array([i,i+wide,i+1,i+1,i+wide,i+wide+1])
	if order.is_empty():
		path.node.mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_COLOR] = packed
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	path.node.mesh = mesh

# ------------------------------------------------------------ a coat of snow

# Things painted with a plain material get their snow as a second pass, only
# in tiles where some lies. The world's own shaders draw theirs themselves.
func coat(dt: float):
	_look -= dt
	# Nor while nothing outside is to be seen: some of it is put away (walk_in.gd).
	if _look>0 or not coast.stream or coast.stream.housed()>=1.0:
		return
	_look = 1.5
	for tile in coast.stream.shown.values():
		if tile.is_queued_for_deletion() or Ground.deep(coast.motion.map.key_at(Vector2(tile.position.x+1,1-tile.position.z))):
			continue
		var c := Weather.coldness(Vector2(tile.position.x+96,-tile.position.z+192),30.0)
		var wanted: bool = not weather.bare and Weather.look(weather.snow,c)>.3
		if tile.get_meta("snowed",false)!=wanted:
			tile.set_meta("snowed",wanted)
			cover_up(tile,wanted)

func cover_up(tile: Node,on: bool):
	var coat_ := coat_for(tile)
	for thing in tile.find_children("*","GeometryInstance3D",true,false):
		if on:
			if thing.material_overlay==null and wears(thing):
				thing.material_overlay = coat_
		elif thing.material_overlay==coat_:
			thing.material_overlay = null

# A tile with roofs in it has a coat of its own, which knows where they are.
func coat_for(tile: Node) -> ShaderMaterial:
	if not tile.has_meta("coat"):
		var known = coast.motion.map.tiles.get(Map.key_at(Vector2(tile.position.x+1,1-tile.position.z)))
		var own := _coat
		if known and known.data.has("roofs"):
			own = _coat.duplicate()
			Roofs.tell(own,known.data.roofs)
		tile.set_meta("coat",own)
	return tile.get_meta("coat")

func wears(thing: GeometryInstance3D) -> bool:
	if not thing.visible or thing.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return false
	for up in [thing,thing.get_parent()]:
		if up.name in ["Ground","Water","_Room"]:
			return false
	var look: Material = thing.material_override
	if look==null and thing is MeshInstance3D and thing.mesh and thing.mesh.get_surface_count()>0:
		look = thing.get_active_material(0)
	elif look==null and thing is MultiMeshInstance3D and thing.multimesh and thing.multimesh.mesh and thing.multimesh.mesh.get_surface_count()>0:
		look = thing.multimesh.mesh.surface_get_material(0)
	if look is BaseMaterial3D:
		return look.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and look.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED
	return look is ShaderMaterial and look.shader and look.shader.resource_path.get_file() in ["timber.gdshader","bark.gdshader"]
