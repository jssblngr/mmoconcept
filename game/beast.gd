extends MultiMeshInstance3D

# A single batch per animal. All dimensions below are local metres, nose toward -Z.
static var shape: SphereMesh
# The kind's shape (creatures.json), and the size it is drawn at before a
# variant's scale: the rat model is built large and drawn at .39.
var form := "weaver"
var pace := 5.6
var base := 1.0
var coat := Color.WHITE
var size := 1.0
# Shadow footprint and how many spheres each shape needs at most.
const SHAPES := {
	"rodent":{"base":.39,"pace":31.0,"shadow":[1.25,.42],"parts":48},
	"weaver":{"base":1.0,"pace":5.6,"shadow":[1.7,.55],"parts":112},
}
var last := Vector2.ZERO
var stride := 0.0
var moving := 0.0
var index := 0
var collapse := 0.0
var tint := 0.0
var offset := Vector3.ZERO

func build(definition: Dictionary):
	form = definition.shape if SHAPES.has(definition.shape) else "weaver"
	var look: Dictionary = SHAPES[form]
	base = look.base
	pace = look.pace
	preload("res://daylight.gd").footing(self,look.shadow[0]*definition.scale,look.shadow[1]*definition.scale)
	if not shape:
		shape = SphereMesh.new()
		shape.radial_segments = 10
		shape.rings = 5
		var skin := StandardMaterial3D.new()
		skin.vertex_color_use_as_albedo = true
		skin.roughness = .78
		shape.material = skin
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = look.parts

func reset_stride():
	last = Vector2.ZERO
	stride = 0
	moving = 0
	rotation = Vector3.ZERO

func oval(p: Vector3, dims: Vector3, color: String, axis := Basis.IDENTITY):
	multimesh.set_instance_transform(index,Transform3D(axis.scaled_local(dims),p))
	multimesh.set_instance_color(index,(Color(color)*coat).lerp(Color("ffc082"),tint))
	index += 1

func link(a: Vector3,b: Vector3,r: float,c: String,overlap:=1.24):
	oval(a.lerp(b,.5),Vector3(r,a.distance_to(b)*overlap,r),c,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func show_state(s,land,dt:=0.0):
	visible = s.health>0 or (s.dead_time<.86 and s.flash>0)
	coat = s.definition.tint
	size = s.definition.scale
	if not visible:
		reset_stride()
		return
	var yaw := -atan2(s.facing.x,s.facing.y)
	if last == Vector2.ZERO:
		last = s.point
		rotation.y = yaw
	var travel := last.distance_to(s.point)
	stride += travel*pace
	moving = move_toward(moving,1 if travel>.001 else 0,dt*9)
	last = s.point
	var spot: Vector3 = land.at(s.point.x,s.point.y)
	var jumped := position.distance_squared_to(spot)>2.25
	position = spot
	if jumped:
		reset_physics_interpolation()
	rotation.y = lerp_angle(rotation.y,yaw,minf(1,dt*14))
	collapse = smoothstep(.02,.57,s.dead_time)
	tint = .65*maxf(0,s.flash-s.dead_time)/.16
	var bite := sin(PI*s.lunge/.28)*(1-collapse)
	offset = Vector3(0,.011*sin(s.clock*4)+.07*bite-.06*tint,-.32*bite+.15*tint)
	index = 0
	match form:
		"rodent": rodent(s.clock)
		_: weaver(s.clock)
	multimesh.visible_instance_count = index
	scale = Vector3.ONE*base*size*(1-.99*smoothstep(.63,.86,s.dead_time))

func rodent(t: float):
	# A sloping back, heavy haunches and a low wedge of a muzzle.
	var hip := offset*.62 + Vector3(0,.174+.018*moving*sin(stride)-.105*collapse,.12)
	var head := hip+Vector3(.024*sin(t*6),-.043+.016*sin(t*7),-.395)
	oval(hip,Vector3(.326,.34,.46),"635247")
	oval(hip+Vector3(0,.014,-.135),Vector3(.278,.262,.51),"4c443e",Basis(Vector3.RIGHT,-.16))
	oval(hip+Vector3(0,.107,-.04),Vector3(.22,.124,.422),"393330",Basis(Vector3.RIGHT,-.16))
	oval(head,Vector3(.205,.191,.265),"6b5949")
	var nose := head+Vector3(0,-.056,-.24)
	link(head,nose,.116,"897260")
	oval(nose,Vector3(.056,.039,.042),"372627")
	for side in [-1,1]:
		var ear := head+Vector3(.093*side,.077,.039)
		oval(ear,Vector3(.085,.098,.054),"45372f",Basis(Vector3.BACK,-side*.52))
		oval(ear+Vector3(0,.002,-.017),Vector3(.055,.068,.031),"987463")
		oval(head+Vector3(.079*side,.012,-.077),Vector3.ONE*.034,"141212")
		for j in 2:
			link(nose+Vector3(0,0,.045),nose+Vector3(.189*side,.035*j,.06+j*.085),.006,"c2b59f")
			var phase: float = stride+PI*j+side*PI*.5
			var foot := Vector3(side*.114,.032+maxf(0,sin(phase))*.051*moving,.2-j*.46+.097*cos(phase)*moving)
			link(foot,hip+Vector3(.105*side,0,.06-.34*j),.106 if j==0 else .057,"57463d")
			oval(foot,Vector3(.055,.037,.134),"a57b6d")
	var tail := hip+Vector3(0,-.055,.186)
	for j in 13:
		var end := tail+Vector3(.039*sin(t*2-j*.41+stride*.12),(.027-tail.y)*.52,.062)
		link(tail,end,.048-.003*j,"987165",2.1)
		tail = end

func weaver(t: float):
	var body := offset+Vector3(0,.49+.033*moving*cos(stride*2)-.31*collapse,-.21)
	var sac := body+Vector3(0,.14+.029*sin(t*3),.69)
	oval(sac,Vector3(.99,.92,1.23),"452435")
	oval(body,Vector3(.82,.67,.83),"281d29")
	oval(body+Vector3(0,.129,-.038),Vector3(.71,.513,.74),"703a31")
	for side in [-1,1]:
		for i in 4:
			# Paired amber chevrons and guard hairs on the abdomen.
			var z := -.26+i*.177
			var top := sac+Vector3(.018*side,.462-z*z*.7,z)
			var end := sac+Vector3(.347*side,.32-z*z*.7,z-.144)
			link(top,end,.107,"e67c33" if i<3 else "aa4326")
			link(end,end+Vector3(.108*side,.137,.147),.04,"b65a31")
			var phase: float = stride+PI*((i+int(side>0))%2)+i*.26
			var reach := Vector3(side*(1.32-.13*absf(i-1.5)),0,(i-1.52)*.727)
			var foot := reach+Vector3(0,.042+.21*moving*maxf(0,sin(phase)),.29*moving*cos(phase))
			var root := body+Vector3(side*.24,0,i*.116-.149)
			var knee := reach*.66+Vector3(0,.89+.09*sin(i*2.0)+.055*sin(t*3+i)+foot.y*.5,0)
			knee = knee.lerp(root+Vector3(.32*side,.25,.06),collapse)
			foot = foot.lerp(root+Vector3(.08*side,.19,-.1),collapse)
			var ankle := knee.lerp(foot,.66)+Vector3(side*.092,0,.03)
			link(root,knee,.157,"68372c")
			link(knee,ankle,.121,"36202c")
			link(ankle,foot,.067,"211728")
			oval(knee,Vector3.ONE*.148,"c56630")
			link(knee,knee.lerp(ankle,.31),.136,"9e4425")
			link(knee,knee+Vector3(side*.078,.157,.074),.035,"e2a054")
		for j in 3:
			var eye := body+Vector3(side*(.092+.088*j),.112+j*.021,-.39+.047*j)
			oval(eye,Vector3.ONE*(.119-.024*j),"ff8128")
			oval(eye+Vector3(0,.021,-.026),Vector3.ONE*.044,"fff09b")
		var jaw := body+Vector3(.147*side,-.058,-.381)
		link(jaw,jaw+Vector3(.048*side,-.053,-.182),.137,"8b3f25")
		link(jaw+Vector3(.048*side,-.053,-.182),jaw+Vector3(0,-.191,-.201),.064,"ffcb89")
