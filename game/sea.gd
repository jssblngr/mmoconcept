extends Node

# The sea's clock, and how high the water stands (0.45). Client only: water
# never decides where anyone can walk, so the server knows nothing of it.
#
# Each frame this tells every water shader the time, how far the tide is in
# and the strength of the swell. The surf_* and height functions repeat
# art/water.gdshaderinc, for the few things that ride on the surface: boats
# at their moorings and travellers who know a way across. Change both together.
#
# The tide follows the world's hour (clock.gd), so everyone in shared play
# sees the same one and it can be learned: in at three, out at nine.

const Ground = preload("res://world/ground.gd")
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
const RINGS := 10            # ripples kept for those who wade nearby
const MAP := Rect2(384,1728,2112,4800)
const REGION := Rect2(0,0,7680,10752)

var coast
var seconds := 0.0
var tide := .9
var swell := 1.0
var chart: Image
var chart_far: Image         # the whole region, coarser (0.46)
var boats := []              # [node, where it was put]
var rings: Array[MeshInstance3D] = []
var _next := 0
var _strides := {}           # traveller -> where the last ripple was left

# How far in the tide is at an hour of the world's day, 0 (out) to 1 (in).
static func tide_at(hour: float) -> float:
	return .5+.5*cos((hour-HIGH)*TAU/12.0)

func build(owner_):
	coast = owner_
	chart = Ground.water_map().get_image()
	if chart.is_compressed():
		chart.decompress()
	if Ground.water_far():
		chart_far = Ground.water_far().get_image()
	if coast.stream:
		coast.stream.coverage_changed.connect(gather)
		gather()
	var ripple := QuadMesh.new()
	ripple.orientation = PlaneMesh.FACE_Y
	ripple.size = Vector2(1.7,1.7)
	for i in RINGS:
		var ring := MeshInstance3D.new()
		ring.mesh = ripple
		ring.material_override = ShaderMaterial.new()
		ring.material_override.shader = preload("res://art/ripple.gdshader")
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		ring.visible = false
		ring.set_meta("born",-9.0)
		add_child(ring)
		rings.append(ring)

# Boats on the water near by. One drawn up on the sand stays where it is.
func gather():
	boats = boats.filter(func(b): return is_instance_valid(b[0]) and b[0].is_inside_tree())
	for tile in coast.stream.shown.values():
		if not tile.is_queued_for_deletion():
			moor(tile)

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

func advance(hour: float,dt: float):
	seconds = fmod(seconds+dt,3600.0)
	tide = tide_at(hour)
	# The wind gets up a little toward evening.
	swell = .88+.18*sin((hour-13.0)*TAU/24.0)
	RenderingServer.global_shader_parameter_set("sea_state",Vector4(seconds,tide,swell,0))
	for boat in boats:
		if is_instance_valid(boat[0]):
			ride(boat[0],boat[1])
	for ring in rings:
		var age: float = seconds-ring.get_meta("born")
		ring.visible = age>=0 and age<1.6
		if ring.visible:
			ring.material_override.set_shader_parameter("age",age/1.6)
			ring.position.y = ring.get_meta("ground")+rise(ring.get_meta("at"),ring.get_meta("ground"))+.03

func ride(boat: Node3D,moored: Transform3D):
	var p := Vector2(moored.origin.x,-moored.origin.z)
	var here := height(p)
	var east := height(p+Vector2(1.2,0))-height(p-Vector2(1.2,0))
	var north := height(p+Vector2(0,1.2))-height(p-Vector2(0,1.2))
	var up := Vector3(-east/2.4,1,north/2.4).normalized()
	var lean := Basis(Quaternion(Vector3.UP,up.slerp(Vector3.UP,.45)))
	boat.global_transform = Transform3D(lean*moored.basis,moored.origin+Vector3.UP*(here-LOW))

# ---------------------------------------------------------------- the surface

# x, y the current (east, north, metres a second), z metres out from the shore,
# w how open to the ocean, or below 0 how broken the river is.
func chart_at(p: Vector2) -> Vector4:
	# The finer picture where there is one, short of the seam the shader blends.
	var fine := MAP.grow(-12).has_point(p)
	if not fine and (not chart_far or not REGION.has_point(p)):
		return Vector4(0,0,47,1.0 if p.x<MAP.position.x else 0.0)
	var over: Rect2 = MAP if fine else REGION
	var from: Image = chart if fine else chart_far
	var c := from.get_pixel(int((p.x-over.position.x)/over.size.x*from.get_width()),int((over.end.y-p.y)/over.size.y*from.get_height()))
	return Vector4((c.r8-128)*.0315,(c.g8-128)*.0315,c.b8*.25-16.0,(c.a8-128)/127.0)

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

# Whether the sea ever covers this place: beach plants keep above it.
func floods(p: Vector2) -> bool:
	var w := chart_at(p)
	return w.w>.02 and w.z>-(FLOOD+1.2+RUNUP*.6*w.w)*tidal(w.w)

# Ripples spread from whoever walks through water.
func wade(who: Object,p: Vector2,ground: float):
	if ground>LOW+RANGE+.2 or rings.is_empty():
		return
	var w := chart_at(p)
	if w.z+FLOOD*tide*tidal(w.w)<.4:
		return
	var last: Vector2 = _strides.get(who.get_instance_id(),Vector2.INF)
	if last.is_finite() and last.distance_to(p)<.85:
		return
	if not last.is_finite():
		_strides[who.get_instance_id()] = p
		return
	if _strides.size()>64:
		_strides.clear()
	_strides[who.get_instance_id()] = p
	var ring := rings[_next]
	_next = (_next+1)%RINGS
	ring.set_meta("born",seconds)
	ring.set_meta("ground",ground)
	ring.set_meta("at",p)
	ring.position = Vector3(p.x,ground,-p.y)
