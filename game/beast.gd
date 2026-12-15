extends MultiMeshInstance3D

# A single batch per animal. All dimensions below are local metres, nose toward -Z.
static var shape: SphereMesh
var rat := false
var last := Vector2.ZERO
var stride := 0.0
var moving := 0.0
var index := 0
var collapse := 0.0
var tint := 0.0
var offset := Vector3.ZERO

func build(small: bool):
	rat = small
	if not shape:
		shape = SphereMesh.new()
		shape.radial_segments = 10
		shape.rings = 5
		var coat := StandardMaterial3D.new()
		coat.vertex_color_use_as_albedo = true
		coat.roughness = .78
		shape.material = coat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = 48 if rat else 112

func reset_stride():
	last = Vector2.ZERO
	stride = 0
	moving = 0
	rotation = Vector3.ZERO

func oval(p: Vector3, dims: Vector3, color: String, axis := Basis.IDENTITY):
	multimesh.set_instance_transform(index,Transform3D(axis.scaled_local(dims),p))
	multimesh.set_instance_color(index,Color(color).lerp(Color("ffc082"),tint))
	index += 1

func link(a: Vector3,b: Vector3,r: float,c: String):
	oval(a.lerp(b,.5),Vector3(r,a.distance_to(b)*1.24,r),c,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func show_state(s,land,dt:=0.0):
	visible = s.health>0 or (s.dead_time<.86 and s.flash>0)
	if not visible:
		reset_stride()
		return
	var yaw := -atan2(s.facing.x,s.facing.y)
	if last == Vector2.ZERO:
		last = s.point
		rotation.y = yaw
	var travel := last.distance_to(s.point)
	stride += travel*(15 if rat else 5.6)
	moving = move_toward(moving,1 if travel>.001 else 0,dt*9)
	last = s.point
	position = land.at(s.point.x,s.point.y)
	rotation.y = lerp_angle(rotation.y,yaw,minf(1,dt*14))
	collapse = smoothstep(.02,.57,s.dead_time)
	tint = .65*maxf(0,s.flash-s.dead_time)/.16
	var bite := sin(PI*s.lunge/.28)*(1-collapse)
	offset = Vector3(0,.011*sin(s.clock*4)+.07*bite-.06*tint,-.32*bite+.15*tint)
	index = 0
	if rat:
		rodent(s.clock)
	else:
		weaver(s.clock)
	multimesh.visible_instance_count = index
	scale = Vector3.ONE*(1-.99*smoothstep(.63,.86,s.dead_time))

func rodent(t: float):
	var hip := offset*.62 + Vector3(0,.21+.038*moving*sin(stride)-.12*collapse,.065)
	var head := hip+Vector3(.027*sin(t*6),.008+.023*sin(t*7),-.31)
	oval(hip,Vector3(.39,.39,.62),"875239")
	oval(hip+Vector3(0,.09,.06),Vector3(.32,.27,.48),"593428")
	oval(head,Vector3(.298,.29,.35),"a16a48")
	var nose := head+Vector3(0,-.043,-.245)
	link(head,nose,.188,"deb181")
	oval(nose,Vector3.ONE*.07,"6a3030")
	for side in [-1,1]:
		var ear := head+Vector3(.143*side,.128,.053)
		oval(ear,Vector3(.149,.166,.086),"66372d")
		oval(ear+Vector3(0,.008,-.023),Vector3(.114,.131,.064),"e8997c")
		oval(head+Vector3(.1*side,.032,-.116),Vector3(.061,.067,.066),"1e1420")
		for j in 2:
			link(nose+Vector3(0,0,.05),nose+Vector3(.21*side,.028*j,.034+j*.06),.009,"ffe4b9")
			var phase: float = stride+PI*j+side*PI*.5
			var foot := Vector3(side*.14,.051+maxf(0,sin(phase))*.08*moving,.2-j*.42+.11*cos(phase)*moving)
			link(foot,hip+Vector3(.12*side,0,.14-.3*j),.124 if j==0 else .082,"71402e")
			oval(foot,Vector3(.078,.062,.147),"e29775")
	var tail := hip+Vector3(0,-.045,.19)
	for j in 10:
		var end := tail+Vector3(.045*sin(t*4-j*.55+stride*.3),(.046-tail.y)*.48,.072)
		link(tail,end,.056-.004*j,"ce8260" if j%2 else "b87058")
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
