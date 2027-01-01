extends "res://voyage/manners.gd"

# Somebody fishing from an upturned keg: Chum, off the end of the pier. Only a
# picture. Where he sits is a spot in data/routines.json marked "line", and
# the float lies on the place that spot looks at (folk.gd manner).
#
# He has a bite now and then. He has never been seen to do anything about it.

const SEAT := .43            # how high the hips are on the keg, m, for a tall figure
const DOWN := 1.2            # seconds to sit, and to get up
const ROD := 2.7
const KEG := Color("6d5335")
const HOOP := Color("3b3430")
var sat := true
var spot := Vector3.ZERO     # where the float lies, in the world
var sea                      # sea.gd, for how the water moves there. May be null
var rod: Node3D
var tip: Node3D
var line: MeshInstance3D
var float_: MeshInstance3D
var keg: MeshInstance3D
var nibble := 12.0           # seconds until the next bite
var _part := 0.0
static var _made := {}

func begin(actor,at: Vector2,water):
	sat = true
	sea = water
	spot = Vector3(at.x,0,-at.y)
	actor.acting = self
	if rod:
		return
	rod = Node3D.new()
	rod.add_child(piece("rod"))
	tip = Node3D.new()
	tip.position = Vector3(0,0,-ROD)
	rod.add_child(tip)
	actor.wield(rod)
	actor.tool_pose = Vector2(.26,.60)
	# These lie in the world, wherever he turns.
	line = piece("line")
	float_ = piece("float")
	keg = piece("keg")
	for thing in [line,float_,keg]:
		thing.top_level = true
		actor.add_child(thing)
		thing.hide()

func rise():
	sat = false

func away(actor):
	for thing in [line,float_,keg]:
		thing.queue_free()
	actor.wield(null)
	rod = null
	actor.acting = null

func act(actor,dt: float):
	_part = move_toward(_part,1.0 if sat else 0.0,dt/DOWN)
	if not sat and _part<=0:
		away(actor)
		return
	var x := smoothstep(0.0,1.0,_part)
	var s: Skeleton3D = actor.skeleton
	var hips := s.find_bone("Hips")
	var stands: Vector3 = s.get_bone_rest(hips).origin
	s.set_bone_pose_position(hips,Vector3(stands.x,lerpf(stands.y,SEAT,x),stands.z+.06*x))
	for side in ["L","R"]:
		var apart := .30 if side=="L" else -.24
		swing(s,s.find_bone("Thigh"+side),Quaternion(Vector3.UP,apart*x)*Quaternion(Vector3.RIGHT,1.42*x))
		swing(s,s.find_bone("Shin"+side),Quaternion(Vector3.RIGHT,(-1.06 if side=="L" else -1.30)*x))
		var boot := s.find_bone("Boot"+side)
		if boot>=0:
			swing(s,boot,Quaternion(Vector3.RIGHT,(-.36 if side=="L" else -.12)*x))
	lean = .20*x
	super(actor,dt)
	cast(actor,dt,x)

# The line from the rod's tip to the float, and the float on the water.
func cast(actor,dt: float,x: float):
	var here: Vector3 = actor.global_position
	keg.show()
	keg.global_transform = Transform3D(Basis(Vector3.UP,actor.rotation.y),here+actor.global_basis.z.normalized()*.10)
	line.visible = x>.8
	float_.visible = line.visible
	if not line.visible or not tip.is_inside_tree():
		return
	nibble -= dt
	if nibble<-1.6:
		nibble = randf_range(18.0,70.0)
	var bite := .10*absf(sin(nibble*5.0)) if nibble<0 else 0.0
	var level: float = sea.height(Vector2(spot.x,-spot.z)) if sea else 0.0
	var end := Vector3(spot.x+sin(time*.31)*.12,level+.05-bite+sin(time*1.3)*.015,spot.z+cos(time*.23)*.12)
	float_.global_transform = Transform3D(Basis(Vector3.RIGHT,.25*sin(time*.9)),end)
	var from := tip.global_position
	var along := end+Vector3.UP*.10-from
	var long := along.length()
	if long<.1:
		return
	var up := along/long
	var side := up.cross(Vector3.FORWARD if absf(up.z)<.9 else Vector3.RIGHT).normalized()
	line.global_transform = Transform3D(Basis(side,up*long,side.cross(up)),from)

static func piece(what: String) -> MeshInstance3D:
	if not _made.has(what):
		_made[what] = make(what)
	var out := MeshInstance3D.new()
	out.name = "Angler"+what.to_pascal_case()
	out.mesh = _made[what]
	if what in ["line","float"]:
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

static func make(what: String) -> ArrayMesh:
	var f := Forge.new(3)
	match what:
		# Thicker than a rod is, like everybody's: a real one is no pixel wide from up here.
		"rod","ash_rod":
			var woods: Array = ["8a5a34","9a6b38","c49a5c"] if what=="rod" else ["a98250","d9bd86","f3e6c0"]
			f.stick(Vector3(0,0,.34),Vector3(0,0,-.05),.030,.028,Color(woods[0]),7)
			f.stick(Vector3(0,0,-.05),Vector3(0,0,-ROD*.55),.024,.018,Color(woods[1]),6)
			f.stick(Vector3(0,0,-ROD*.55),Vector3(0,0,-ROD),.018,.009,Color(woods[2]),6)
		"line":
			f.stick(Vector3.ZERO,Vector3(0,1,0),.009,.009,Color("d9d6c4"),4)
		"float":
			f.stick(Vector3(0,-.05,0),Vector3(0,.05,0),.05,.085,Color("efe9d8"),8)
			f.stick(Vector3(0,.05,0),Vector3(0,.14,0),.085,.03,Color("c2402c"),8)
		"keg":
			f.stick(Vector3(0,.0,0),Vector3(0,.17,0),.185,.215,KEG,11)
			f.stick(Vector3(0,.17,0),Vector3(0,.34,0),.215,.185,KEG,11)
			for y in [.05,.265]:
				f.stick(Vector3(0,y,0),Vector3(0,y+.03,0),.207,.207,HOOP,11)
			# A bucket beside it, with whatever came of it all.
			var at := Vector3(.52,0,.05)
			f.stick(at,at+Vector3(0,.25,0),.125,.160,Color("7b6a52"),10)
			f.stick(at+Vector3(0,.19,0),at+Vector3(0,.215,0),.158,.160,HOOP,10)
			f.stick(at+Vector3(0,.252,0),at+Vector3(0,.254,0),.145,.145,Color("2c4650"),10)
			f.stick(at+Vector3(.03,.22,.02),at+Vector3(.09,.40,.05),.045,.016,Color("8fa3a8"),6)
			f.stick(at+Vector3(.09,.40,.05),at+Vector3(.12,.47,.06),.012,.055,Color("7d9197"),4)
	return f.finish()
