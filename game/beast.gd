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
# Pace is stride per metre walked. The rodent and weaver are the 0.38
# models; the rest are placeholders built from the same stretched spheres
# until creature models resume.
const SHAPES := {
	"rodent":{"base":.39,"pace":31.0,"shadow":[1.25,.42],"parts":48},
	"weaver":{"base":1.0,"pace":5.6,"shadow":[1.7,.55],"parts":112},
	"hopper":{"base":.8,"pace":7.0,"shadow":[1.1,.45],"parts":20},
	"crab":{"base":1.0,"pace":9.0,"shadow":[1.5,.5],"parts":28},
	"stoat":{"base":1.0,"pace":8.0,"shadow":[1.2,.45],"parts":26},
	"strider":{"base":1.0,"pace":3.2,"shadow":[1.0,.5],"parts":22},
	"hound":{"base":1.0,"pace":4.2,"shadow":[1.5,.5],"parts":30},
	"mossback":{"base":1.0,"pace":2.4,"shadow":[2.4,.6],"parts":26},
	"ant":{"base":1.0,"pace":7.5,"shadow":[1.35,.5],"parts":72},
}
# What sets the castes of a hive apart (0.49), by variant: how big the head and
# jaws are, how long the legs and feelers, how long the body behind, and how
# many spines stand along its back. The first is anyone else's.
const CASTES := {
	"":[1.0,1.0,1.0,0],
	"redjaw_scout":[.82,1.28,.85,0],
	"redjaw_warrior":[1.25,1.0,.95,2],
	"redjaw_maw":[1.75,.9,.85,0],
	"redjaw_guard":[1.45,.9,1.0,3],
	"redjaw_warden":[1.4,1.0,1.0,4],
	"redjaw_broodling":[1.15,.85,.75,0],
	"redjaw_queen":[.95,1.0,1.75,4],
}
var last := Vector2.ZERO
var stride := 0.0
var moving := 0.0
var index := 0
var collapse := 0.0
var tint := 0.0
var offset := Vector3.ZERO
# An ambusher lying in wait sinks and takes on the colour of the ground.
var hide := 1.0
var mud := 0.0
var dust := Color("8c7f66")
var lunging := 0.0
# The hive's own (0.49): which caste, whether its den is restless, how ready its
# jaws are, and how far it is out of its egg.
var caste: Array = CASTES[""]
var restless := false
var roused := 0.0
var egg := false
var shell: MeshInstance3D
var struck: ShaderMaterial

func build(definition: Dictionary):
	form = definition.shape if SHAPES.has(definition.shape) else "weaver"
	var look: Dictionary = SHAPES[form]
	base = look.base
	pace = look.pace
	# The footing is a child, so it grows with the variant's scale.
	preload("res://daylight.gd").footing(self,look.shadow[0],look.shadow[1])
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
	multimesh.set_instance_color(index,shade(color))
	index += 1

# A variant's tint shades the coat toward it, keeping light parts lighter
# than dark ones; white leaves the coat alone.
func shade(color: String) -> Color:
	var c := Color(color)
	if coat!=Color.WHITE:
		c = c.lerp(coat*(.55+.9*c.get_luminance()),.6)
	if mud>0:
		c = c.lerp(dust,mud)
	return c.lerp(Color("ffc082"),tint)

func link(a: Vector3,b: Vector3,r: float,c: String,overlap:=1.24):
	oval(a.lerp(b,.5),Vector3(r,a.distance_to(b)*overlap,r),c,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func show_state(s,land,dt:=0.0):
	if not multimesh:
		build(s.definition)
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
	lunging = bite
	offset = Vector3(0,.011*sin(s.clock*4)+.07*bite-.06*tint,-.32*bite+.15*tint)
	# Clients know only whether it stands (0.39), not how hurt it is.
	var lurking: bool = (s.definition.habit=="ambusher" or s.definition.get("lies_low",0.0)==1) and not s.alert and s.flash<=0 and moving<.2
	hide = move_toward(hide,1.0 if lurking else 0.0,dt*(1.2 if lurking else 6.0))
	mud = 0.0
	index = 0
	if form=="ant":
		caste = CASTES.get(s.definition.id,CASTES[""])
		restless = s.restless
		roused = move_toward(roused,1.0 if s.alert or restless else 0.0,dt*5)
		egg = s.in_egg()
	match form:
		"rodent": rodent(s.clock)
		"hopper": hopper(s.clock)
		"crab": crab(s.clock)
		"stoat": stoat(s.clock)
		"strider": strider(s.clock)
		"hound": hound(s.clock)
		"mossback": mossback(s.clock)
		"ant": ant(s.clock)
		_: weaver(s.clock)
	if shell and shell.visible!=egg:
		shell.visible = egg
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

# Low, round and quick: long ears and big hind legs, moving in bounds.
func hopper(t: float):
	var bound := absf(sin(stride*.5))*moving
	var body := offset+Vector3(0,.3+.22*bound-.2*collapse,.05)
	oval(body+Vector3(0,0,.12),Vector3(.42,.4,.5),"8a6a4c")
	oval(body+Vector3(0,.04,-.14),Vector3(.32,.34,.42),"94744f")
	oval(body+Vector3(0,-.1,-.04),Vector3(.26,.16,.4),"d8c6a4")
	var head := body+Vector3(0,.2+.03*sin(t*5),-.36)
	oval(head,Vector3(.24,.24,.3),"9a7a55")
	oval(head+Vector3(0,-.05,-.15),Vector3(.13,.1,.1),"c8b08c")
	oval(body+Vector3(0,.07,.4),Vector3.ONE*.15,"f4efe6")
	for side in [-1,1]:
		oval(head+Vector3(.09*side,.03,-.07),Vector3.ONE*.06,"1a1410")
		var ear := head+Vector3(.05*side,.1,.05)
		link(ear,ear+Vector3(.06*side,.33-.12*bound-.2*collapse,.12+.14*bound),.09,"7e5e42")
		var hip := body+Vector3(.15*side,-.05,.2)
		var foot := Vector3(.15*side,.04+.1*bound,.2-.22*bound*sin(stride*.5))
		foot = foot.lerp(hip+Vector3(0,-.12,0),collapse)
		link(hip,foot,.12,"7a5a3e")
		oval(foot,Vector3(.09,.06,.24),"6a4c36")
		var shoulder := body+Vector3(.09*side,-.05,-.22)
		link(shoulder,Vector3(.09*side,.03,-.27+.12*bound).lerp(shoulder,collapse*.6),.06,"8a6a4c")

# Wide and flat with a pair of claws. Lying in wait it sinks into the
# ground and takes its colour, eyes just showing.
func crab(t: float):
	mud = .6*hide
	var body := offset+Vector3(0,.22+.02*sin(t*3)*(1-hide)+.03*moving*absf(sin(stride*2))-.15*hide-.14*collapse,0)
	oval(body,Vector3(.86,.3,.66),"6e5e4e")
	oval(body+Vector3(0,.07,.02),Vector3(.74,.2,.56),"8a7864")
	oval(body+Vector3(0,-.07,0),Vector3(.7,.15,.5),"d8c0a0")
	for side in [-1,1]:
		for i in 3:
			var root := body+Vector3(.3*side,-.02,-.12+i*.14)
			var phase := stride*2+i*1.9+(PI if side>0 else 0.0)
			var knee := root+Vector3(.26*side,.16+.04*sin(phase)*moving-.1*hide,0)
			var tip := Vector3(.62*side,.02+.05*maxf(0,sin(phase))*moving,-.16+i*.17+.06*cos(phase)*moving)
			knee = knee.lerp(root+Vector3(.12*side,.06,0),collapse)
			tip = tip.lerp(root+Vector3(.2*side,-.05,0),collapse)
			link(root,knee,.06,"6a5848")
			link(knee,tip,.045,"5a4a3c")
		var shoulder := body+Vector3(.26*side,0,-.24)
		var elbow := shoulder+Vector3(.16*side,.06-.08*hide,-.16-.1*lunging)
		var claw := elbow+Vector3(-.06*side,.02,-.2-.12*lunging)
		link(shoulder,elbow,.09,"7a5e4c")
		oval(claw,Vector3(.2,.14,.26),"9a6650")
		oval(claw+Vector3(.03*side,.06+.07*lunging,-.1),Vector3(.08,.06,.16),"b07a5e")
		var stalk := body+Vector3(.08*side,.12,-.26)
		var eye := stalk+Vector3(0,.15-.06*hide,-.02)
		link(stalk,eye,.035,"5a4a3c")
		oval(eye,Vector3.ONE*.065,"141010")

# Long and low, flowing like a ribbon; a black-tipped tail.
func stoat(t: float):
	var lift := .17+.03*absf(sin(stride))*moving-.1*collapse
	var spine: Array[Vector3] = []
	for i in 5:
		var p := offset+Vector3(.035*sin(stride+i*.9)*moving,lift+.025*sin(stride*2+i)*moving,.4-i*.2)
		spine.append(p)
		oval(p,Vector3(.21,.19,.3),"a8743e")
		if i>0 and i<4:
			oval(p+Vector3(0,-.06,0),Vector3(.16,.1,.26),"eadab8")
	var head := spine[4]+Vector3(.02*sin(t*4),.09+.02*sin(t*5),-.2)
	link(spine[4],head,.13,"a8743e")
	oval(head,Vector3(.17,.15,.24),"b07a42")
	oval(head+Vector3(0,-.03,-.13),Vector3(.1,.08,.1),"eadab8")
	var tail := spine[0]+Vector3(.06*sin(t*3),.05,.33)
	link(spine[0],tail,.07,"a8743e")
	oval(tail+Vector3(0,.01,.09),Vector3(.08,.08,.14),"2a2018")
	for side in [-1,1]:
		oval(head+Vector3(.06*side,.04,-.06),Vector3.ONE*.045,"141010")
		oval(head+Vector3(.07*side,.08,.04),Vector3(.06,.06,.03),"8a5a2e")
		for j in 2:
			var root: Vector3 = spine[3 if j==0 else 0]+Vector3(.08*side,-.04,0)
			var phase: float = stride+PI*j+(PI*.5 if side>0 else 0.0)
			var paw := Vector3(.09*side,.03+.06*maxf(0,sin(phase))*moving,root.z-offset.z+.08*cos(phase)*moving)
			paw = paw.lerp(root,collapse*.7)
			link(root,paw,.055,"8a5a2e")

# Tall and narrow: a small body high on two long legs, a long neck.
func strider(t: float):
	var body := offset+Vector3(0,1.25+.05*absf(sin(stride))*moving-.85*collapse,0)
	oval(body,Vector3(.36,.4,.62),"7e868e")
	oval(body+Vector3(0,.08,.12),Vector3(.32,.28,.48),"969ca4")
	oval(body+Vector3(0,.02,.38),Vector3(.2,.14,.3),"5a6068")
	var head := body+Vector3(.03*sin(t*1.7),.62-.25*collapse+.03*sin(t*2.3),-.44)
	link(body+Vector3(0,.12,-.2),head,.08,"8a9098")
	oval(head,Vector3(.16,.16,.22),"8a9098")
	link(head,head+Vector3(0,-.05,-.34),.05,"c8a040")
	link(head+Vector3(0,.06,.04),head+Vector3(0,.22,.16),.07,"c8643a")
	for side in [-1,1]:
		oval(head+Vector3(.06*side,.03,-.04),Vector3.ONE*.04,"141010")
		var hip := body+Vector3(.1*side,-.15,.04)
		var phase: float = stride+(PI if side>0 else 0.0)
		var foot := Vector3(.14*side,.03+.18*maxf(0,sin(phase))*moving,.25*cos(phase)*moving)
		foot = foot.lerp(hip+Vector3(.1*side,-.3,0),collapse)
		var knee := hip.lerp(foot,.5)+Vector3(0,.08,.16)
		link(hip,knee,.07,"c8a040")
		link(knee,foot,.045,"c8a040")
		oval(foot,Vector3(.14,.03,.2),"a8822e")

# A rangy runner on four long legs, ears up.
func hound(t: float):
	var body := offset+Vector3(0,.62+.04*sin(stride*2)*moving-.45*collapse,0)
	oval(body+Vector3(0,0,-.18),Vector3(.38,.44,.5),"8a6e4e")
	oval(body+Vector3(0,.02,.22),Vector3(.32,.34,.5),"7e6446")
	oval(body+Vector3(0,.13,0),Vector3(.24,.14,.72),"5e4a36")
	var head := body+Vector3(.02*sin(t*2),.28+.02*sin(t*3)-.2*collapse,-.54)
	link(body+Vector3(0,.1,-.34),head,.15,"8a6e4e")
	oval(head,Vector3(.24,.24,.3),"8a6e4e")
	var nose := head+Vector3(0,-.07,-.26)
	link(head,nose,.12,"6a5038")
	oval(nose,Vector3(.07,.06,.06),"141010")
	link(body+Vector3(0,.12,.44),body+Vector3(.04*sin(t*3),.32,.74),.05,"5e4a36")
	for side in [-1,1]:
		oval(head+Vector3(.08*side,.05,-.1),Vector3.ONE*.05,"e0a040")
		link(head+Vector3(.08*side,.1,.04),head+Vector3(.11*side,.3-.15*collapse,.08),.06,"5e4a36")
		for j in 2:
			var root := body+Vector3(.12*side,-.12,-.3+.56*j)
			var phase: float = stride+PI*j+(PI*.5 if side>0 else 0.0)
			var paw := Vector3(.13*side,.04+.12*maxf(0,sin(phase))*moving,root.z-offset.z+.22*cos(phase)*moving)
			paw = paw.lerp(root+Vector3(0,-.2,0),collapse)
			var knee := root.lerp(paw,.5)+Vector3(0,0,.06 if j==0 else -.06)
			link(root,knee,.08,"7e6446")
			link(knee,paw,.05,"6a5038")

# Broad and heavy under a mossy dome; plants itself and watches.
func mossback(t: float):
	var body := offset*.5+Vector3(0,.5+.012*sin(t*1.1)-.3*collapse,0)
	oval(body+Vector3(0,-.18,0),Vector3(1.72,.26,1.82),"4a4a3a")
	oval(body,Vector3(1.6,.9,1.7),"5e6a4a")
	oval(body+Vector3(0,.2,0),Vector3(1.28,.6,1.38),"6e7e52")
	for i in 6:
		var a := i*TAU/6+.4
		oval(body+Vector3(cos(a)*.42,.42-.06*absf(sin(a)),sin(a)*.46),Vector3(.34,.18,.34),"7a9a4a")
	var head := body+Vector3(0,-.04+.05*sin(t*1.3)+.08*lunging,-.95-.15*lunging)
	link(body+Vector3(0,-.1,-.6),head,.24,"5a5a44")
	oval(head,Vector3(.36,.3,.4),"6a6a50")
	oval(head+Vector3(0,-.06,-.2),Vector3(.2,.12,.14),"3a3a30")
	oval(body+Vector3(0,-.12,.9),Vector3(.2,.16,.26),"5a5a44")
	for side in [-1,1]:
		oval(head+Vector3(.12*side,.05,-.1),Vector3.ONE*.07,"d8c060")
		for j in 2:
			var phase: float = stride+PI*j+(PI if side>0 else 0.0)
			var foot := body+Vector3(.62*side,-.34+.06*maxf(0,sin(phase))*moving+.2*collapse,-.55+1.1*j+.1*cos(phase)*moving)
			oval(foot,Vector3(.3,.36,.3),"4e4e3e")

# The Redjaw (0.49): three parts, six legs, two feelers and the jaws they are
# named for. Calm, its feelers sweep the floor and its jaws are shut. One that
# has noticed somebody, or whose den is about to boil over, lifts its head,
# lays its feelers back and opens its jaws, so a traveller can read it.
func ant(t: float):
	if egg:
		clutch(t)
		return
	var big: float = caste[0]
	var long: float = caste[1]
	var rear: float = caste[2]
	dust = Color("4f2c22")
	mud = .72*hide
	var shake := .012*sin(t*61.0) if restless else 0.0
	var body := offset+Vector3(shake,.36*long+.02*absf(sin(stride*2))*moving-.24*hide-.24*collapse,0)
	# Thorax and the narrow waist behind it.
	oval(body,Vector3(.27,.25,.46),"b8412a")
	oval(body+Vector3(0,.05,-.04),Vector3(.2,.19,.32),"d2583a")
	oval(body+Vector3(0,-.01,.27),Vector3(.1,.12,.14),"7c2a1e")
	# The body behind, banded, longer the more it carries.
	var rise := .06-.03*(rear-1.0)
	var last := body+Vector3(0,rise,.36)
	for i in 4:
		var u := i/3.0
		var wide: float = (.40+.10*sin(u*PI))*lerpf(1.0,1.18,(rear-1.0))*(1.0-.42*u*u)
		var at := body+Vector3(.02*sin(t*2.1-i*.5)+.03*sin(stride-i)*moving,rise+.035*sin(u*PI),.42+.27*rear*u)
		oval(at,Vector3(wide,wide*.88,.30*rear),"9c3020" if i%2==0 else "c65a34")
		last = at
	oval(last+Vector3(0,-.01,.12*rear),Vector3(.1,.1,.14),"5a1c18")
	if rear>1.5:
		# A Queen's is heavy with eggs: amber shows between the plates.
		for i in 3:
			for side in [-1,1]:
				oval(body+Vector3(.23*side,rise+.02+.02*sin(t*3+i),.52+i*.2),Vector3(.12,.24,.12),"ffb648")
	# Head up when roused, down when calm.
	var head := body+Vector3(.02*sin(t*1.9)*(1-roused),.05+.09*roused-.02*(1-roused)*absf(sin(t*2.3))-.05*lunging,-.33-.06*big)
	link(body+Vector3(0,.02,-.2),head,.12,"7c2a1e")
	oval(head,Vector3(.27*big,.21*big,.29*big),"c4482e")
	oval(head+Vector3(0,.045*big,.01),Vector3(.21*big,.15*big,.21*big),"dc6440")
	var gape: float = .10+.55*maxf(roused*(.75+.25*sin(t*(23.0 if restless else 7.0))),lunging)
	for side in [-1,1]:
		oval(head+Vector3(.115*big*side,.05*big,-.06*big),Vector3.ONE*.062*big,"1a0d0c")
		var root := head+Vector3(.075*big*side,-.03*big,-.11*big)
		var elbow := root+Vector3((.05+.12*gape)*big*side,-.01,-.13*big)
		var tip := elbow+Vector3((-.075+.10*gape)*big*side,-.012,-.12*big)
		link(root,elbow,.075*big,"e2321c")
		link(elbow,tip,.05*big,"ff5a34")
		oval(tip,Vector3.ONE*.03*big,"ffd9b0")
		# Feelers: sweeping when calm, laid back when roused.
		var brow := head+Vector3(.06*big*side,.07*big,-.08*big)
		var sweep := sin(t*3.1+side)*.09*(1-roused)
		var bend := brow+Vector3((.12+sweep)*side*long,.13+.10*roused,-.12+.10*roused)
		var end := bend+Vector3((.05+sweep)*side*long,-.13+.28*roused,-.21+.32*roused)
		link(brow,bend,.028,"7c2a1e")
		link(bend,end.lerp(brow,collapse*.5),.022,"9c3a26")
		for i in 3:
			# Legs move three and three.
			var phase: float = stride+PI*((i+int(side>0))%2)
			var hip := body+Vector3(.1*side,-.02,-.13+.13*i)
			var foot := Vector3((.44+.05*(i%2))*side*long,.02+.10*maxf(0,sin(phase))*moving,(-.40+.42*i)*long+.13*cos(phase)*moving)
			var knee := hip.lerp(foot,.45)+Vector3(.03*side,.17*long,0)
			knee = knee.lerp(hip+Vector3(.15*side,.02,0),maxf(collapse,hide*.8))
			foot = foot.lerp(hip+Vector3(.1*side,-.1,.05),collapse)
			link(hip,knee,.062,"8a2f20")
			link(knee,foot,.042,"5e2018")
	for i in int(caste[3]):
		var root := body+Vector3(0,.10+rise*.5,-.12+.15*i)
		link(root,root+Vector3(0,.17,.07),.05,"3a1414")

# An egg, a little taller than a boot, with something turning over in it: the
# one creature with a sculpted model yet (world/pieces/hive.gd). It rocks, jumps
# and flashes when it is struck, and falls in on itself when it is broken.
func clutch(t: float):
	var Piece = preload("res://world/pieces/hive.gd")
	if not shell:
		shell = MeshInstance3D.new()
		shell.mesh = Piece.model("broodling",1+int(absf(position.x)*7)%2)
		shell.material_override = Piece.skin("broodling","brood")
		add_child(shell)
	if tint>0 and not struck:
		struck = Piece.skin("broodling","brood").duplicate()
	if struck:
		struck.set_shader_parameter("flash",Color(1,.76,.51,tint))
		shell.material_override = struck
	shell.position = offset*Vector3(.2,1,.2)-Vector3(0,.14*collapse,0)
	shell.rotation = Vector3(.030*sin(t*1.7+position.x)+.25*tint,position.x*3,.026*sin(t*1.3+position.z))
	shell.scale = Vector3(1+.30*collapse,1-.70*collapse,1+.30*collapse)
