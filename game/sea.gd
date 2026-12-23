extends Node

# The sea's clock, and how high the water stands (0.45). Water never decides
# where anyone can walk. The server reads the tide and the chart here
# (making/water.gd) and builds none of it, so whatever only a client draws is
# fetched with load() when the sea is built, not with preload.
#
# Each frame this tells every water shader the time, how far the tide is in
# and the strength of the swell. The surf_* and height functions repeat
# art/water.gdshaderinc, for the few things that ride on the surface: boats
# at their moorings and travellers who know a way across. Change both together.
#
# The tide follows the world's hour (clock.gd), so everyone in shared play
# sees the same one and it can be learned: in at three, out at nine.

const Ground = preload("res://world/ground.gd")
const Clock = preload("res://clock.gd")
const HIGH := 3.0            # hours, night and afternoon
const OMEGA := .9666
const LOW := -.45
const RANGE := .57
const FLOOD := 6.5
const RUNUP := 3.2
const SHELF := .03
const WADE := .34            # how deep a traveller stands in open water
# Where a sandbar carries the way across instead: Seren's causeway. x, n, radius.
const BAR := Vector3(1440,6020,34)
# The wind's waves (0.54, art/waves.gdshader): how many, the metres one picture
# of them covers, their longest and shortest, and how steep they are together.
const SIZE := 256
const LONG := {"count":18,"tile":17.0,"from":17.0,"to":1.5,"steep":.30,"spread":1.25}
const SHORT := {"count":26,"tile":4.3,"from":1.45,"to":.13,"steep":.40,"spread":1.9}
const WIND := .22            # radians south of east: the way the waves go
const HOUR := 3600.0         # `seconds` starts over then, and every wave with it

var coast
var seconds := 0.0
var tide := .9
var swell := 1.0
var drift := 0.0             # metres the water has run past a ship under way (voyage/)
var boats := []              # [node, where it was put]
var ripples                  # ripples.gd
var fish                     # fish.gd
var piles := []              # [place, how the water stood there last]
var _strides := {}           # traveller -> where they last pushed the water
var _sunk := {}               # how the ground lies there -> what is laid over it
var _pile := 0

# How far in the tide is at an hour of the world's day, 0 (out) to 1 (in).
static func tide_at(hour: float) -> float:
	return .5+.5*cos((hour-HIGH)*TAU/12.0)

func build(owner_):
	coast = owner_
	if coast.stream:
		coast.stream.coverage_changed.connect(gather)
		gather()
	if DisplayServer.get_name()!="headless":
		ripples = load("res://ripples.gd").new()
		ripples.name = "Ripples"
		add_child(ripples)
		ripples.build()
	fish = load("res://fish.gd").new()
	fish.name = "Fish"
	add_child(fish)
	fish.build(self)
	raise_wind()
	var lagoon = coast.lagoon_view
	if lagoon and lagoon.bar:
		# Seren's sandbar and its stones come up through the water.
		for part in [lagoon.bar]+lagoon.steps:
			sink(part,part,Vector2(part.position.x,-part.position.z))

# Boats on the water near by. One drawn up on the sand stays where it is.
func gather():
	boats = boats.filter(func(b): return is_instance_valid(b[0]) and b[0].is_inside_tree())
	piles = piles.filter(func(d): return is_instance_valid(d[2]) and d[2].is_inside_tree())
	for tile in coast.stream.shown.values():
		if not tile.is_queued_for_deletion():
			if not tile.has_meta("soaked"):
				tile.set_meta("soaked",true)
				soak(tile)
			moor(tile)

# Whatever stands in the water shows through it, dimmer the deeper it goes
# (art/sunken.gdshader).
func soak(node: Node):
	for child in node.get_children():
		if child.name=="Ground":
			continue
		if child is Node3D and child.scene_file_path!="":
			var p := Vector2(child.global_position.x,-child.global_position.z)
			if chart_at(p).z<-1.5 or child.global_position.y>2.5:
				continue
			for part in ([child] if child is GeometryInstance3D else [])+child.find_children("*","GeometryInstance3D",true,false):
				sink(part,child,p)
			child.position.y -= seat(child.scene_file_path,child.global_position.y,p)
			if child.get("above")!=null and child.get("style")=="pier":
				stand(child)
		elif not child is GeometryInstance3D:
			soak(child)

# How far to let a stone down in a lake or a river, so that it stands on the
# bed and not on the water. Those already laid deep stay where they are, and so
# does everything that floats or has legs of its own. Only drawn: the ground a
# traveller walks round is the same.
func seat(path: String,y: float,p: Vector2) -> float:
	var w := chart_at(p)
	if not "/rocks/" in path or "/crags" in path or y<-.1 or w.z<=0 or tidal(w.w)>0:
		return 0.0
	return bed(w)

func sink(part: GeometryInstance3D,prop: Node3D,p: Vector2):
	var box: AABB = part.global_transform*part.get_aabb()
	if box.position.y>.2 or part.material_overlay:
		return
	# Shared, to the nearest five centimetres. There is room for only about 250
	# things with a value of their own (docs/technical-architecture.md, 0.56),
	# and 150 posts, stones and hulls stand in the water by some lakes.
	var laid := snappedf(clampf(prop.global_position.y,LOW,.4),.05) if tidal(chart_at(p).w)<=0 else LOW
	if not _sunk.has(laid):
		var over := ShaderMaterial.new()
		over.shader = load("res://art/sunken.gdshader")
		over.render_priority = -110
		over.set_shader_parameter("laid",laid)
		Ground.wet(over)
		_sunk[laid] = over
	part.material_overlay = _sunk[laid]

# Where a pier's piles meet the water (world/pieces/jetty.gd).
func stand(pier: Node3D):
	var rows := maxi(2,roundi((pier.length-pier.gangway-.7)/3.5)+1)
	for i in rows:
		for side in [-1,1]:
			var at: Vector3 = pier.global_transform*Vector3(side*(pier.width*.5+.16),0,lerpf(-pier.length*.5+.35,pier.length*.5-pier.gangway-.35,float(i)/(rows-1)))
			var p := Vector2(at.x,-at.z)
			if chart_at(p).z>-5:
				piles.append([p,0.0,pier])

func moor(node: Node):
	for child in node.get_children():
		if "/rowboat_" in child.scene_file_path:
			if not boats.any(func(b): return b[0]==child):
				var at: Vector3 = child.global_position
				if at.y<0 and chart_at(Vector2(at.x,-at.z)).z>1.0:
					child.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
					boats.append([child,child.global_transform])
		elif child.scene_file_path=="" and not child is GeometryInstance3D:
			moor(child)

# Two small pictures drawn afresh each frame that every water surface reads:
# how the waves slope, and how they gather light on the bed.
var pictures := []
func raise_wind():
	if DisplayServer.get_name()=="headless":
		return
	var waves := painted("Waves",false)
	var glare := painted("Glare",true)
	Ground.stir(waves,glare)
	var others: Array = [fish.body.material_override]
	if coast.vista:
		others.append_array(coast.vista.seas)
	for mat in others:
		mat.set_shader_parameter("waves",waves)

func painted(name_: String,glare: bool) -> Texture2D:
	var view := SubViewport.new()
	view.name = name_
	view.size = Vector2i(SIZE,SIZE)
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	pictures.append(view)
	var paper := ColorRect.new()
	paper.size = Vector2(SIZE,SIZE)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://art/waves.gdshader")
	mat.set_shader_parameter("glare",glare)
	for part in [["long_",LONG],["short_",SHORT]]:
		var made := blow(part[1])
		mat.set_shader_parameter(part[0],made[0])
		mat.set_shader_parameter(part[0].trim_suffix("_")+"_rate",made[1])
	paper.material = mat
	view.add_child(paper)
	add_child(view)
	return view.get_texture()

# A spread of waves going roughly downwind, each at the speed its length gives
# it on deep water, with the skin of the water pulling on the smallest. The
# same ones every time, and all of them whole within HOUR.
static func blow(sort: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 49+int(sort.count)
	var waves := PackedVector4Array()
	var rates := PackedFloat32Array()
	var total := 0.0
	while waves.size()<sort.count:
		var share: float = (waves.size()+rng.randf())/sort.count
		var length: float = sort.from*pow(sort.to/sort.from,share)
		var way := WIND+(rng.randf()+rng.randf()-1.0)*float(sort.spread)
		var across := Vector2(roundf(cos(way)*sort.tile/length),roundf(sin(way)*sort.tile/length))
		if across==Vector2.ZERO or waves.has(Vector4(across.x,across.y,0,0)):
			continue
		var k: float = across.length()*TAU/sort.tile
		var steep := lerpf(1.0,.75,share)
		total += steep*steep*.5
		waves.append(Vector4(across.x,across.y,steep,rng.randf()*TAU))
		rates.append(roundf(sqrt(9.81*k+.000074*k*k*k)*HOUR/TAU)*TAU/HOUR)
	for i in waves.size():
		waves[i].z *= sort.steep*.42/sqrt(total)
	return [waves,rates]

func advance(hour: float,dt: float):
	seconds = fmod(seconds+dt,HOUR)
	tide = tide_at(hour)
	# The wind gets up a little toward evening.
	swell = .88+.18*sin((hour-13.0)*TAU/24.0)
	RenderingServer.global_shader_parameter_set("sea_state",Vector4(seconds,tide,swell,drift))
	# Painted afresh each time and never otherwise, so under the ground, where
	# nobody calls this, they cost nothing.
	for picture in pictures:
		picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	for boat in boats:
		if is_instance_valid(boat[0]):
			ride(boat[0],boat[1],dt)
	fish.advance(hour,dt)
	hush = move_toward(hush,float(angling()),dt*.9)
	if ripples:
		wash(dt)
		ripples.advance(coast.motion.point,FLOOD*tide,dt)
		light_up(hour)

# While this player's own line is out the moon in the water dims: the rings and
# the wake an angler reads (making/fishing_view.gd) are as pale as it is.
var hush := 0.0
func angling() -> bool:
	var stage = coast.get("stage")
	return stage!=null and stage.at_it and stage.about>=0 and stage.places[stage.about].kind=="fishing"

# The swell climbs and falls round every pile, and sends a ring out from it.
func wash(dt: float):
	if piles.is_empty() or dt<=0:
		return
	for i in mini(6,piles.size()):
		_pile = (_pile+1)%piles.size()
		var pile: Array = piles[_pile]
		if pile[0].distance_to(coast.motion.point)>18:
			continue
		var now := height(pile[0])
		var rose: float = now-pile[1]
		pile[1] = now
		if absf(rose)<.2:
			ripples.drop(pile[0],.26,clampf(rose*.5,-.03,.03))

# What the surface mirrors besides the sky: the fires and lanterns near by, and
# the moon. The painted moon keeps low over the horizon (daylight.gd), where
# the play camera never looks, so the water has one of its own that crosses the
# same view: up from the right as the moon rises, nearest at its highest, and
# away to the left. It is the same moon, with the same phase, and it goes as
# the view opens and the painted one comes into sight.
const MOON_NEAR := 40.0      # degrees up at its highest: a little below the traveller
const MOON_FAR := 27.0
const MOON_SWING := 15.0
# Where it is seen (x, y, z) and how bright (w).
func moon_seen(hour: float) -> Vector4:
	var angle_: float = Clock.moon_angle(hour,coast.clock.moon)/Clock.UP
	var up := maxf(1.0-smoothstep(.86,1.0,absf(angle_)),0.0)
	var lift: float = coast.vista.lift if coast.vista else 0.0
	var bright: float = Clock.dark(hour)*up*(1.0-smoothstep(.0,.35,lift))*(1.0-coast.light.shelter)
	var climb := deg_to_rad(lerpf(MOON_FAR,MOON_NEAR,cos(clampf(angle_,-1,1)*PI*.5)))
	var turn := deg_to_rad(coast.VIEWS[coast.view_index]+angle_*MOON_SWING)
	return Vector4(-sin(turn)*cos(climb),sin(climb),-cos(turn)*cos(climb),bright)

func light_up(hour: float):
	var skin := Ground.surface()
	var moon := moon_seen(hour)
	moon.w *= 1.0-.72*hush
	RenderingServer.global_shader_parameter_set("air_moon",moon)
	RenderingServer.global_shader_parameter_set("air_age",coast.clock.moon/Clock.MONTH*TAU)
	var near := []
	if coast.lamps:
		for slot in coast.lamps.slots:
			var lamp: OmniLight3D = slot.lamp
			if lamp.visible and lamp.global_position.y<9 and chart_at(Vector2(lamp.global_position.x,-lamp.global_position.z)).z>-14:
				near.append(lamp)
	var places := PackedVector4Array()
	var looks := PackedVector4Array()
	places.resize(4)
	looks.resize(4)
	for i in mini(near.size(),4):
		var at: Vector3 = near[i].global_position
		var c: Color = near[i].light_color
		places[i] = Vector4(at.x,at.y,at.z,clampf(near[i].light_energy*.42,0,1.6))
		looks[i] = Vector4(c.r,c.g,c.b,0)
	skin.set_shader_parameter("lamps",places)
	skin.set_shader_parameter("lamp_looks",looks)

func ride(boat: Node3D,moored: Transform3D,dt:=0.0):
	var p := Vector2(moored.origin.x,-moored.origin.z)
	var here := height(p)
	var east := height(p+Vector2(1.2,0))-height(p-Vector2(1.2,0))
	var north := height(p+Vector2(0,1.2))-height(p-Vector2(0,1.2))
	var up := Vector3(-east/2.4,1,north/2.4).normalized()
	var lean := Basis(Quaternion(Vector3.UP,up.slerp(Vector3.UP,.45)))
	var was := boat.global_position.y
	boat.global_transform = Transform3D(lean*moored.basis,moored.origin+Vector3.UP*(here-LOW))
	# Its hull slaps the water at either end as it goes.
	if ripples and dt>0 and p.distance_to(coast.motion.point)<20:
		var fell := was-boat.global_position.y
		if absf(fell)<.1:
			var along := Vector2(boat.global_basis.z.x,-boat.global_basis.z.z).normalized()
			var end := 1.0 if Engine.get_process_frames()%2 else -1.0
			ripples.drop(p+along*end*1.5,.8,clampf(fell*.8,-.03,.03))

# ---------------------------------------------------------------- the surface

# x, y the current (east, north, metres a second), z metres out from the shore,
# w how open to the ocean, or below 0 how broken the river is.
func chart_at(p: Vector2) -> Vector4:
	return Ground.water_here(p)

static func tidal(open: float) -> float:
	return smoothstep(0.0,.12,open)

func surf_phase(to_shore: float,p: Vector2) -> float:
	var x := p.x
	var z := -p.y
	var late := 1.5*sin(x*.019+z*.013)+1.1*sin(z*.031-x*.011+2.0)+z*.02
	return OMEGA*(seconds+2.6*(sqrt(maxf(to_shore,0)+.3)-.548))+late

func surf_sets(p: Vector2) -> float:
	return .72+.28*sin(seconds*.151+p.x*.017+p.y*.012)

func sea_height(to_shore: float,p: Vector2,open: float) -> float:
	var phase := surf_phase(to_shore,p)
	var shape := sin(phase+.5*sin(phase))
	var crest := (.5+.5*shape)*(.5+.5*shape)
	var steep := smoothstep(26.0,9.0,to_shore)*smoothstep(-.5,5.0,to_shore)
	var near := smoothstep(44.0,24.0,to_shore)
	var h := (.13*shape*smoothstep(1.0,12.0,to_shore)+.46*steep*(crest-.3))*surf_sets(p)*near
	var far := .15*sin(OMEGA*seconds-p.x*.157-p.y*.031)+.07*sin(seconds*1.57-p.x*.24+p.y*.16)
	return (h+far*(1.0-near))*maxf(open,0)*swell

# Metres the surface at p stands above the ground laid there. 0 on dry land.
func rise(p: Vector2,ground: float) -> float:
	var w := chart_at(p)
	var held := tidal(w.w)
	var shore := w.z+FLOOD*tide*held
	if held<=0 or shore<=0 or ground>1.0:
		return 0.0
	var y := maxf(ground,minf(LOW+RANGE*tide*held,SHELF*shore))
	return maxf(y+sea_height(shore,p,w.w),ground-.3)-ground

# The surface itself, for something afloat.
func height(p: Vector2) -> float:
	return LOW+rise(p,LOW)

# How far above the ground laid there a traveller is drawn: 0, unless they are
# crossing water by a way they know. Then they wade, deeper toward the middle,
# and rise and fall with the sea.
func footing(p: Vector2,ground: float) -> float:
	if ground>-.05 or p.distance_to(Vector2(BAR.x,BAR.y))<BAR.z:
		return 0.0
	var w := chart_at(p)
	return rise(p,ground)-WADE*smoothstep(0.0,5.0,w.z)

# How far the bed lies under still water, as bed_drop in water.gdshaderinc.
static func bed(w: Vector4) -> float:
	var out := maxf(w.z,0)
	return lerpf(1.35*(1.0-exp(-out*.22)),minf(out*.078+out*out*.0009,4.2),tidal(w.w))

# Whether the sea ever covers this place: beach plants keep above it.
func floods(p: Vector2) -> bool:
	var w := chart_at(p)
	return w.w>.02 and w.z>-(FLOOD+1.2+RUNUP*.6*w.w)*tidal(w.w)

# Whoever walks through water pushes it before them, harder the faster they
# go, and leaves a wake.
func wade(who: Object,p: Vector2,ground: float):
	if not ripples or ground>LOW+RANGE+.2:
		return
	var w := chart_at(p)
	if w.z+FLOOD*tide*tidal(w.w)<.4:
		return
	var id := who.get_instance_id()
	var last: Vector2 = _strides.get(id,Vector2.INF)
	if _strides.size()>64:
		_strides.clear()
	_strides[id] = p
	var gone := last.distance_to(p)
	if last.is_finite() and gone>.004 and gone<1.0:
		# One foot, then the other.
		var side := (p-last).orthogonal().normalized()*.13*signf(sin(seconds*11.0))
		ripples.drop(p+side,.30,clampf(gone*.30,0,.036))
