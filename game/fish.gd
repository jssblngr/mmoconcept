extends Node3D

# Fish under the surface (0.54). Client only: they are part of the look of the
# water, cannot be caught, touch nothing and mean nothing to the server.
#
# Where they live follows from the water itself (sea.gd's chart): little silver
# shoals in the clear shallows by the shore, trout holding their place in a
# river with their noses to the current, and big slow ones in still pools. None
# in the surf, the rapids, or water too thin to hide them. The same places
# always have them, so somebody who finds a good pool can come back to it.
#
# Each shoal has a place it keeps to and wanders about it. Every fish swims
# after its own spot in the shoal, so the shoal stretches as it goes and bunches
# as it turns. Someone coming close sends them off into deeper water.
#
# Where people fish (making/fishing.gd) there are none of these at all: every
# fish an angler can see there is one they can catch.

const Hands = preload("res://making/hands.gd")
const MOST := 72             # fish drawn at once
const SHOALS := 7            # and shoals
const CELL := 21.0           # at most one shoal in each square of this many metres
const NEAR := 31.0           # shoals within this of the traveller are awake
const SCARE := 4.2           # how near a traveller may come
const BOLT := 1.3            # seconds they flee for
const SHY := 4.0             # how far past the longest cast they keep
# many, length in metres, pace in metres a second, room between them, how deep
# they like it, back colour with how silver the sides are in its alpha
const KINDS := {
	"smelt":{"many":[9,15],"long":[.30,.42],"pace":.75,"room":.62,"deep":.30,"back":Color(.05,.10,.11,1.0)},
	"bass":{"many":[2,3],"long":[.62,.85],"pace":.6,"room":1.2,"deep":.60,"back":Color(.07,.12,.12,.6)},
	"trout":{"many":[2,5],"long":[.46,.72],"pace":.5,"room":1.0,"deep":.42,"back":Color(.23,.20,.11,.35)},
	"carp":{"many":[3,5],"long":[.60,.92],"pace":.28,"room":1.0,"deep":.40,"back":Color(.36,.25,.10,.25)},
}

var sea
var shoals := {}             # cell -> shoal, or null where there is none
var school: MultiMesh
var body: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()
var _clock := 9.0
var _time := 0.0

func build(sea_):
	sea = sea_
	rng.seed = 7
	school = MultiMesh.new()
	school.transform_format = MultiMesh.TRANSFORM_3D
	school.use_colors = true
	school.use_custom_data = true
	school.mesh = fish_mesh()
	school.instance_count = MOST
	school.visible_instance_count = 0
	body = MultiMeshInstance3D.new()
	body.multimesh = school
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/fish.gdshader")
	preload("res://world/ground.gd").wet(look)
	body.material_override = look
	add_child(body)

# The lines anglers stand along and the ways their fish keep to, from
# data/making.json, so a new fishing water clears itself: [from, to, how far].
static var _waters := []
static var _known := {}
static func fished(p: Vector2) -> bool:
	if not is_same(_known,Hands.KINDS):
		_known = Hands.KINDS
		_waters = []
		for place in Hands.listed():
			if place.kind!="fishing":
				continue
			var far: float = place.tuning.far+SHY
			for bank in place.tuning.banks:
				fence(bank,far)
			for d in place.tuning.decks:
				fence([[d[0],d[1]],[d[2],d[1]],[d[2],d[3]],[d[0],d[3]],[d[0],d[1]]],far)
			for stock in place.tuning.stock:
				fence(stock.get("path",[]),far*.5)
				for home in stock.get("homes",[]):
					fence([home],far*.5)
	for w in _waters:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,w[0],w[1]))<w[2]:
			return true
	return false

static func fence(points: Array,far: float):
	for i in points.size():
		var next: Array = points[mini(i+1,points.size()-1)]
		_waters.append([Vector2(points[i][0],points[i][1]),Vector2(next[0],next[1]),far])

# What lives in the water here, or "" for nothing.
func kind_at(p: Vector2) -> String:
	if fished(p):
		return ""
	var w: Vector4 = sea.chart_at(p)
	var speed := Vector2(w.x,w.y).length()
	if w.z<4.0 or w.w<-.10:
		return ""
	if w.w>.02:
		# Past the breakers' reach, but where the bed can still be seen.
		return ("smelt" if hash(Vector2i(p*.05))%5 else "bass") if w.z>7.0 and w.z<30.0 else ""
	if speed>.22:
		return "trout" if speed<2.3 else ""
	return "carp" if w.z>5.0 else ""

# One place in each square of the water, always the same.
func found(cell: Vector2i):
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell)
	for i in 5:
		var home := (Vector2(cell)+Vector2(dice.randf(),dice.randf()))*CELL
		var kind := kind_at(home)
		if kind=="" or not sea.coast.motion.map.has_chunk(Vector2i((home/192.0).floor())):
			continue
		if dice.randf()<.25:
			return null
		var look: Dictionary = KINDS[kind]
		var shoal := {"kind":kind,"home":home,"at":home,"goal":home,"way":dice.randf()*TAU,"rest":0.0,"bolt":0.0,"fish":[]}
		for k in dice.randi_range(look.many[0],look.many[1]):
			var spot: Vector2 = Vector2.from_angle(dice.randf()*TAU)*sqrt(dice.randf()+.05)*float(look.room)*sqrt(look.many[1])*.62
			spot.x *= .62
			shoal.fish.append({"spot":spot,"at":home+spot,"y":0.0,"go":Vector2.ZERO,"way":shoal.way,"beat":dice.randf(),"long":dice.randf_range(look.long[0],look.long[1]),"deep":look.deep*dice.randf_range(.75,1.35),"shade":dice.randf_range(.8,1.2),"lag":dice.randf()})
		return shoal
	return null

func advance(hour: float,dt: float):
	if not sea.coast.motion or dt<=0:
		return
	var p: Vector2 = sea.coast.motion.point
	_time += dt
	_clock += dt
	if _clock>.5:
		_clock = 0.0
		look_round(p)
	var shown := 0
	if sea.coast.motion.storey==0:
		var frights := people(p)
		for cell in shoals:
			var shoal = shoals[cell]
			if shoal==null or shown+shoal.fish.size()>MOST:
				continue
			lead(shoal,frights,minf(dt,.05))
			shown = swim(shoal,shown,minf(dt,.05))
	school.visible_instance_count = shown
	body.visible = shown>0
	# Rises, as the light goes and comes: a ring where one took a fly.
	if sea.ripples and shown and hour>4.5 and (hour<8.5 or hour>17.0) and hour<21.5 and rng.randf()<dt*.16:
		var awake := shoals.values().filter(func(s): return s!=null)
		sea.ripples.drop(awake.pick_random().fish.pick_random().at,.22,.16)

# Wake the squares near by and let the far ones go.
func look_round(p: Vector2):
	for cell in shoals.keys():
		if (Vector2(cell)+Vector2(.5,.5)).distance_to(p/CELL)*CELL>NEAR+CELL*1.6:
			shoals.erase(cell)
	var here := Vector2i((p/CELL).floor())
	var awake := shoals.values().filter(func(s): return s!=null).size()
	for y in range(-2,3):
		for x in range(-2,3):
			var cell := here+Vector2i(x,y)
			if shoals.has(cell) or awake>=SHOALS:
				continue
			var made = found(cell)
			if made==null or made.home.distance_to(p)<NEAR:
				shoals[cell] = made
				awake += int(made!=null)

# Who is about, and how near each may come. Someone up on a pier or a bridge
# hardly bothers them.
func people(p: Vector2) -> Array:
	var out := [Vector3(p.x,p.y,SCARE if sea.coast.motion.map.height(p)<.6 else SCARE*.35)]
	var net = sea.coast.net
	if net and net.get("others"):
		for actor in net.others.values():
			if is_instance_valid(actor) and actor.visible:
				out.append(Vector3(actor.position.x,-actor.position.z,SCARE if actor.position.y<.6 else SCARE*.35))
	return out

# Where the shoal as a whole is going.
func lead(shoal: Dictionary,frights: Array,dt: float):
	var look: Dictionary = KINDS[shoal.kind]
	shoal.bolt = maxf(shoal.bolt-dt,0)
	for who in frights:
		var off: Vector2 = shoal.at-Vector2(who.x,who.y)
		if off.length()<who.z and shoal.bolt<=.4:
			# Away, and out from the bank.
			var out := outward(shoal.at)
			var away: Vector2 = (off.normalized()+out*.9).normalized()
			for reach in [6.5,4.0,2.0]:
				if fits(shoal.kind,shoal.at+away*reach):
					shoal.goal = shoal.at+away*reach
					break
			shoal.bolt = BOLT
	shoal.rest -= dt
	if shoal.bolt<=0 and (shoal.rest<=0 or shoal.at.distance_to(shoal.goal)<.6):
		shoal.rest = rng.randf_range(3.0,9.0)
		for i in 6:
			var goal: Vector2 = shoal.home+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.0,3.0 if shoal.kind=="trout" else 8.0)
			if fits(shoal.kind,goal):
				shoal.goal = goal
				break
	var pace: float = look.pace*(4.2 if shoal.bolt>0 else 1.0)
	var to: Vector2 = shoal.goal-shoal.at
	if to.length()>.05:
		shoal.at += to.normalized()*minf(pace*dt*clampf(to.length(),.25,1.0),to.length())
	var w: Vector4 = sea.chart_at(shoal.at)
	var face := to.angle() if to.length()>.3 else float(shoal.way)
	if shoal.kind=="trout" and shoal.bolt<=0:
		face = Vector2(-w.x,-w.y).angle()
	shoal.way = lerp_angle(shoal.way,face,1.0-exp(-dt*1.6))

func fits(kind: String,p: Vector2) -> bool:
	var w: Vector4 = sea.chart_at(p)
	return w.z>3.2 and w.w>-.14 and (w.z<36 if w.w>.02 else true) and (kind in ["trout","carp"])==(w.w<=.02) and not fished(p)

func outward(p: Vector2) -> Vector2:
	var out := Vector2(sea.chart_at(p+Vector2(3,0)).z-sea.chart_at(p-Vector2(3,0)).z,sea.chart_at(p+Vector2(0,3)).z-sea.chart_at(p-Vector2(0,3)).z)
	return out.normalized() if out.length()>.01 else Vector2.ZERO

func swim(shoal: Dictionary,shown: int,dt: float) -> int:
	var look: Dictionary = KINDS[shoal.kind]
	var w: Vector4 = sea.chart_at(shoal.at)
	var level: float = sea.height(shoal.at) if w.w>.02 else sea.coast.motion.map.height(shoal.at)
	# How deep the water is.
	var column: float = sea.bed(w)+(level-sea.LOW if w.w>.02 else 0.0)
	var held: bool = shoal.kind=="trout" and shoal.bolt<=0
	for one in shoal.fish:
		# Its spot in the shoal drifts, or they would move like one stiff thing.
		var wander: Vector2 = Vector2(sin(_time*.41+one.lag*40.0),cos(_time*.33+one.lag*71.0))*float(look.room)*.5
		var spot: Vector2 = shoal.at+(one.spot*(1.7 if shoal.bolt>0 else 1.0)+wander).rotated(shoal.way)
		var to: Vector2 = spot-one.at
		var top: float = look.pace*(5.0 if shoal.bolt>0 else 1.7)
		one.go = one.go.lerp((to*(3.4 if shoal.bolt>0 else 1.1)).limit_length(top),1.0-exp(-dt*(7.0 if shoal.bolt>0 else 2.2)))
		one.at += one.go*dt
		var speed: float = one.go.length()
		var face: float = one.go.angle() if speed>.10 and not held else float(shoal.way)
		var turned: float = wrapf(face-one.way,-PI,PI)
		one.way = lerp_angle(one.way,face,1.0-exp(-dt*(9.0 if shoal.bolt>0 else 2.6)))
		# A trout beats to stay where it is.
		var effort: float = speed/float(look.pace)+(1.1 if held else .25)
		one.beat = fposmod(one.beat+dt*(1.1+1.5*effort)*(.5/one.long+.35),1000.0)
		var deep: float = clampf(one.deep+.08*sin(_time*.5+one.lag*20.0)+(.25 if shoal.bolt>0 else 0.0),.16,maxf(column*.62,.16))
		var forward := Vector3(cos(one.way),0,-sin(one.way))
		var basis_ := Basis(Vector3.UP.cross(-forward).normalized(),Vector3.UP,-forward)*Basis(Vector3.BACK,clampf(turned,-.7,.7))
		one.y = level-deep
		school.set_instance_transform(shown,Transform3D(basis_.scaled_local(Vector3.ONE*one.long),Vector3(one.at.x,one.y,-one.at.y)))
		var back: Color = look.back
		school.set_instance_color(shown,Color(back.r*one.shade,back.g*one.shade,back.b*one.shade,back.a))
		school.set_instance_custom_data(shown,Color(one.beat,clampf(.45+effort*.35,0,1.6),turned,smoothstep(.25,.6,column)))
		shown += 1
	return shown

# A fish one metre long, nose toward -z: a body of eight ribs, a forked tail,
# and fins. uv.x runs from the back (0) to the belly (1), uv.y along it.
static func fish_mesh() -> ArrayMesh:
	# along, half height, half width, how the middle sits
	var ribs := [[-.50,.004,.004,-.005],[-.44,.045,.034,-.004],[-.33,.085,.060,0.0],[-.17,.112,.074,.002],[.02,.104,.066,.002],[.18,.070,.044,.002],[.30,.036,.022,.002],[.38,.026,.012,.002]]
	var sides := 8
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(0)
	for r in ribs:
		for i in sides:
			var a := i*TAU/sides
			mesh.set_uv(Vector2(.5-.5*cos(a),r[0]+.5))
			mesh.add_vertex(Vector3(sin(a)*r[2],cos(a)*r[1]+r[3],r[0]))
	for r in ribs.size()-1:
		for i in sides:
			var a := r*sides+i
			var b := r*sides+(i+1)%sides
			for k in [a,b,b+sides,a,b+sides,a+sides]:
				mesh.add_index(k)
	var at := ribs.size()*sides
	# Fins are thin and seen from both sides.
	for fin in [
		[Vector3(0,.024,.37),Vector3(0,.135,.54),Vector3(0,.012,.46)],
		[Vector3(0,-.020,.37),Vector3(0,.012,.46),Vector3(0,-.125,.53)],
		[Vector3(0,.024,.37),Vector3(0,.012,.46),Vector3(0,-.020,.37)],
		[Vector3(0,.108,-.10),Vector3(0,.165,.05),Vector3(0,.085,.10)],
		[Vector3(0,-.080,.10),Vector3(0,-.120,.21),Vector3(0,-.055,.20)],
		[Vector3(.060,-.045,-.22),Vector3(.150,-.085,-.08),Vector3(.062,-.050,-.12)],
		[Vector3(-.060,-.045,-.22),Vector3(-.062,-.050,-.12),Vector3(-.150,-.085,-.08)]]:
		for v in fin:
			mesh.set_uv(Vector2(.16,v.z+.5))
			mesh.add_vertex(v)
			mesh.add_index(at)
			at += 1
	mesh.generate_normals()
	return mesh.commit()
