extends Node3D

# What a bow shows on the ground and in the air (archery.gd): the curved line
# an arrow would take, where it would come down, arrows on their way, and the
# spent ones standing where they fell. It only looks; nothing here decides.

const Archery = preload("res://archery.gd")
const Bow = preload("res://bow.gd")
const READY := Color("ffedb8")
const MARKED := Color("ff9d4d")     # something is standing in its way
const SHADE := Color("241509")      # behind the bright ones, to tell on bare earth
const IDLE := Color("b9bbb4")       # not drawn yet, winded or out of arrows
const SEGMENTS := 26
const SHOWN := 1.0                  # metres drawn before its own line is seen
const TAIL := 1.5                   # metres of streak behind an arrow
const STRAW := .74                  # the ring round a training target's feet

var lines := ImmediateMesh.new()
var arrows := {}                    # shot's number -> its arrow
var camera: Camera3D
var zoom := 18.0
var drawing := false

func _ready():
	var board := MeshInstance3D.new()
	board.mesh = lines
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	board.extra_cull_margin = 40
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Grass and slopes never hide where a shot will go.
	paint.no_depth_test = true
	paint.render_priority = 3
	board.material_override = paint
	add_child(board)

func advance(fight,eye: Camera3D,close: float):
	camera = eye
	zoom = close
	lines.clear_surfaces()
	drawing = false
	var archery = fight.archery
	if archery.aiming and archery.bow:
		sight(fight)
	fly(archery)
	if drawing:
		lines.surface_end()

func sight(fight):
	var archery = fight.archery
	var shot: Dictionary = archery.sight(fight)
	var good: bool = archery.ready(fight)
	var paint := (MARKED if shot.met or shot.end==Archery.BUTT else READY) if good else IDLE
	paint.a = .95 if good else .55
	if archery.pull<=0:
		return
	# The whole of the shot is there from the first moment, faint: where the
	# cursor asks for. The bright one grows along to it as the bow is drawn.
	if archery.asked()>archery.reach()+.05:
		var hoped: Dictionary = archery.hoped(fight)
		var way := along(hoped,hoped.reach)
		var able: bool = archery.arrows>0 and not fight.player.exhausted
		var faint := READY if able else IDLE
		ribbon(way,Color(faint,.15),Color(faint,.55),.05)
		if hoped.end==Archery.BUTT:
			ring(feet(fight,hoped.butt.at),STRAW,Color(faint,.65))
		else:
			ring(way[way.size()-1],.30,Color(faint,.65))
	if archery.reach()<SHOWN:
		return
	var stop: float = shot.reach
	if shot.met:
		# Down onto its body, not to where the shot passes over its head.
		stop = clampf((shot.met.point-shot.from).dot(shot.way),.6,shot.reach)
		shot.far = stop
		shot.low = fight.motion.height_at(shot.met.point)+.45
	var points := along(shot,stop)
	ribbon(points,Color(SHADE,.05),Color(SHADE,.38),.10)
	ribbon(points,Color(paint,.15),paint,.055)
	var foot := points[points.size()-1]
	if shot.met:
		circle(feet(fight,shot.met.point),maxf(.42,shot.met.definition.radius+.2),paint)
	elif shot.end==Archery.BUTT:
		# The same ring a creature gets: let go now and the arrow finds it.
		circle(feet(fight,shot.butt.at),STRAW,paint)
	elif shot.end==Archery.SOLID:
		ring(foot,.16,paint)
	else:
		ring(foot,.30,paint)

func feet(fight,at: Vector2) -> Vector3:
	return Vector3(at.x,fight.motion.height_at(at),-at.y)

# Its way as far as there, from just clear of the hands.
func along(shot: Dictionary,stop: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in SEGMENTS+1:
		points.append(Archery.place(shot,lerpf(minf(.55,stop*.5),stop,i/float(SEGMENTS))))
	return points

func fly(archery):
	var live := {}
	for shot in archery.flights+archery.spent:
		live[shot.id] = true
	for id in arrows.keys():
		if not live.has(id):
			arrows[id].queue_free()
			arrows.erase(id)
	for shot in archery.flights:
		var arrow := one(shot)
		lay(arrow,shot,shot.gone)
		var points := PackedVector3Array()
		for i in 7:
			points.append(Archery.place(shot,maxf(0,shot.gone-TAIL+TAIL*i/6.0)))
		ribbon(points,Color(READY,0),Color(READY,.6),.05)
	for shot in archery.spent:
		if shot.end==Archery.BUTT and not shot.has("felt"):
			shot.felt = true
			shake(shot.butt.at)
		var arrow := one(shot)
		lay(arrow,shot,shot.reach)
		arrow.scale = Vector3.ONE*smoothstep(0,.6,shot.left)

# The straw it has just gone into trembles (world/markers/target.gd).
func shake(at: Vector2):
	for target in get_tree().get_nodes_in_group("targets"):
		if Vector2(target.global_position.x,-target.global_position.z).distance_to(at)<.3:
			target.struck()

func one(shot: Dictionary) -> MeshInstance3D:
	if arrows.has(shot.id):
		return arrows[shot.id]
	var arrow := MeshInstance3D.new()
	arrow.mesh = Bow.arrow()
	add_child(arrow)
	arrows[shot.id] = arrow
	lay(arrow,shot,0)
	arrow.reset_physics_interpolation()
	return arrow

# Its head at that distance along its way, pointing where it is going.
func lay(arrow: Node3D,shot: Dictionary,d: float):
	var head := Archery.place(shot,d)
	var way := (Archery.place(shot,d+.1)-head).normalized()
	arrow.transform = Transform3D(Basis.looking_at(way),head-way*(Bow.SHAFT-.14))

# ------------------------------------------------------------ lines

func begin():
	if not drawing:
		lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		drawing = true

func corner(p: Vector3,paint: Color):
	lines.surface_set_color(paint)
	lines.surface_add_vertex(p)

# Its flat side always to the camera, and as wide on screen at any zoom.
func ribbon(points: PackedVector3Array,from: Color,to: Color,wide: float):
	begin()
	wide *= zoom/18.0
	var last := points.size()-1
	var sides := PackedVector3Array()
	for i in points.size():
		var along := points[mini(i+1,last)]-points[maxi(i-1,0)]
		sides.append(along.cross(points[i]-camera.global_position).normalized()*wide*.5)
	for i in last:
		var a := from.lerp(to,i/float(last))
		var b := from.lerp(to,(i+1)/float(last))
		corner(points[i]-sides[i],a)
		corner(points[i]+sides[i],a)
		corner(points[i+1]+sides[i+1],b)
		corner(points[i]-sides[i],a)
		corner(points[i+1]+sides[i+1],b)
		corner(points[i+1]-sides[i+1],b)

# Round the feet of what would be struck: bolder than a ring on the ground, as
# it is the one to wait for.
func circle(at: Vector3,radius: float,paint: Color):
	ring(at,radius,Color(paint,paint.a*.20),radius)
	ring(at,radius+.045*zoom/18.0,Color(SHADE,paint.a*.45),.19)
	ring(at,radius,paint,.10)

func ring(at: Vector3,radius: float,paint: Color,wide:=.055):
	begin()
	at.y += .06
	var inner := maxf(0,radius-wide*zoom/18.0)
	for i in 28:
		var a := Vector3(cos(i*TAU/28),0,sin(i*TAU/28))
		var b := Vector3(cos((i+1)*TAU/28),0,sin((i+1)*TAU/28))
		corner(at+a*inner,paint)
		corner(at+a*radius,paint)
		corner(at+b*radius,paint)
		corner(at+a*inner,paint)
		corner(at+b*radius,paint)
		corner(at+b*inner,paint)
