extends Node3D

# Barrow's coach (0.70): the village's cart, but going somewhere. Only a picture. Where he is,
# which way he looks and whether he walks or lies there comes from coach.gd, here or on the
# server; everything about the coach follows from that and from the clock (haul.gd), so nothing
# is ever sent for it. It is made and put away with his figure (neighbors.gd).

const Haul = preload("res://haul.gd")
const Forge = preload("res://world/pieces/forge.gd")
const CART := "res://art/props/village/cart.glb"
const BODY := "res://art/props/village/coach_body.res"      # tools/looks/coach.gd
const WHEELS := "res://art/props/village/coach_wheels.res"
const GOODS := "res://art/props/goods/"
const SIZE := 1.8                        # against 2.1 for those at rest: he has to reach the shafts
const AXLE := Vector3(0,.35,-.67)        # in the cart's own measure
const WHEEL := .35
const GRIP := Vector3(.30,.70,.90)       # where his right hand holds
const FLOOR := .395
const LIFT := .045                       # radians: off its legs, as he walks
const SWING := .85                       # radians a second when he brings it round
# From his feet back to the axle, and the bed's middle.
const REACH := (GRIP.z-AXLE.z)*SIZE+.10
# Who rides: file, metres from the middle of the floor, turned by, size. In the order they get on.
const SEATS := [
	["barrel_b",Vector3(-.31,0,-.76),.4,.80],
	["barrel_a",Vector3(.31,0,-.74),2.1,.80],
	["crate_b",Vector3(-.33,0,.03),.03,.85],
	["crate_a",Vector3(.36,0,.12),PI*.5-.04,1.0],
	["barrel_a",Vector3(-.32,0,.80),1.2,.74],
	["crate_a",Vector3(-.31,.396,.02),PI*.5+.13,.92],
	["crate_a",Vector3(.02,.735,-.76),.06,.95],
	["basket_lidded",Vector3(.33,.365,.02),.5,1.7],
]
const ODD_SEAT := Vector3(-.32,.68,.80) # on the front barrel, with a view

var body: Node3D
var wheels: Node3D
var riders: Array[Node3D] = []
var odd: Node3D
var driver                   # Driver, his arms
var way := Vector2.RIGHT     # from the axle to him
var axle := Vector2.ZERO
var rolled := 0.0
var lifted := 0.0
var aboard := -1
var odd_day := -1
var stood := 0.0             # seconds at the end of the road
var s := 0.0                 # metres along it, and whether outward (neighbors.gd)
var out := true
var turning := false
var back := 0.0              # metres it has rolled away from him, as he lies there
var lantern: Node3D

# ------------------------------------------------------------ making it

# [everything else, the wheels with their axle, whose middle is the origin]
static func apart(mesh: ArrayMesh) -> Array:
	var from := mesh.surface_get_arrays(0)
	var at: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	# Which corners hang together. Corners at the same place are one.
	var place := {}
	var up := PackedInt32Array()
	var id := PackedInt32Array()
	id.resize(at.size())
	for i in at.size():
		var key := at[i].snapped(Vector3.ONE*.0005)
		if not place.has(key):
			place[key] = up.size()
			up.append(up.size())
		id[i] = place[key]
	var top := func(x: int) -> int:
		while up[x]!=x:
			up[x] = up[up[x]]
			x = up[x]
		return x
	for t in range(0,index.size(),3):
		var root: int = top.call(id[index[t]])
		for k in [1,2]:
			up[top.call(id[index[t+k]])] = root
	var box := {}
	for i in at.size():
		var root: int = top.call(id[i])
		box[root] = box[root].expand(at[i]) if box.has(root) else AABB(at[i],Vector3.ZERO)
	var out := []
	for rolls in [false,true]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var tangents := PackedFloat32Array()
		var uvs := PackedVector2Array()
		var corners := PackedInt32Array()
		var known := {}
		for t in range(0,index.size(),3):
			var b: AABB = box[top.call(id[index[t]])]
			var centre := b.get_center()
			# A wheel's part lies in its plane; the axle goes right across.
			var one := absf(centre.x)>.40 and b.size.x<.08 and Vector2(centre.y-AXLE.y,centre.z-AXLE.z).length()<WHEEL or b.size.x>.95 and b.size.y<.1
			if one!=rolls:
				continue
			for k in 3:
				var i := index[t+k]
				if not known.has(i):
					known[i] = points.size()
					points.append(at[i]-(AXLE if rolls else Vector3.ZERO))
					normals.append(from[Mesh.ARRAY_NORMAL][i])
					uvs.append(from[Mesh.ARRAY_TEX_UV][i])
					for n in 4:
						tangents.append(from[Mesh.ARRAY_TANGENT][i*4+n])
				corners.append(known[i])
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = corners
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.append(made)
	return out

static func files() -> Array:
	var out := [CART,BODY,WHEELS,GOODS+"lantern.glb"]
	for seat in SEATS:
		var path: String = GOODS+seat[0]+".glb"
		if path not in out:
			out.append(path)
	return out

func build():
	var cart: Node = load(CART).instantiate()
	var paint: Material = cart.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_material(0)
	cart.free()
	# The whole of it hangs on the axle.
	body = Node3D.new()
	add_child(body)
	var bed := part(BODY,paint,body)
	bed.scale = Vector3.ONE*SIZE
	bed.position = -AXLE*SIZE
	wheels = Node3D.new()
	add_child(wheels)
	part(WHEELS,paint,wheels).scale = Vector3.ONE*SIZE
	for seat in SEATS:
		var one: Node3D = load(GOODS+seat[0]+".glb").instantiate()
		body.add_child(one)
		one.position = seat_at(seat[1])
		one.rotation.y = seat[2]
		one.scale = Vector3.ONE*seat[3]
		one.visible = false
		riders.append(one)
	# On the near post, over his shoulder.
	lantern = load(GOODS+"lantern.glb").instantiate()
	body.add_child(lantern)
	lantern.position = (Vector3(.37,1.02,.24)-AXLE)*SIZE
	lantern.scale = Vector3.ONE*.62
	driver = Driver.new()
	driver.coach = self

func seat_at(p: Vector3) -> Vector3:
	return (Vector3(0,FLOOR,-.37)-AXLE)*SIZE+p

func part(path: String,paint: Material,onto: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load(path)
	m.material_override = paint
	onto.add_child(m)
	return m

# Where he takes hold of it, 1 for the shaft on his left. A little above, for his wrist.
func shaft(side: float) -> Vector3:
	return body.global_transform*((Vector3(GRIP.x*side,GRIP.y,GRIP.z)-AXLE)*SIZE+Vector3(0,.05,0))

func light_point() -> Vector3:
	return lantern.global_position+Vector3(0,.25,0)

# ------------------------------------------------------------ following him

# Straight behind him.
func hitch(at: Vector2,heading: Vector2,lies: bool):
	way = heading
	back = Haul.ROLLS if lies else 0.0
	axle = at-way*(REACH+back)
	turning = false
	stood = 1000.0

# at is where he is drawn, heading the way he looks. s metres along the road, day the clock's.
func follow(ground,at: Vector2,heading: Vector2,walks: bool,lies: bool,dt: float):
	var before := axle
	var drag := (at-axle).normalized()
	# He has turned round: he brings it about him. Otherwise the wheels go where they are drawn.
	var off := way.angle_to(heading)
	if absf(off)>1.1:
		turning = true
	if turning:
		var step := clampf(off,-SWING*dt,SWING*dt)
		way = way.rotated(step)
		turning = absf(off-step)>.03
	else:
		way = drag
	back = lerpf(back,Haul.ROLLS,1.0-exp(-dt*2.2)) if lies else move_toward(back,0.0,dt*.7)
	axle = at-way*(REACH+back)
	rolled += (axle-before).dot(way)/(WHEEL*SIZE) if not turning else 0.0
	lifted = move_toward(lifted,0.0 if lies else 1.0 if walks or turning else .35,dt*(3.5 if lies else 1.4))
	# As it stands on the ground: the axle's middle, the lie of the land across it and ahead.
	var here: Vector3 = ground.at(axle.x,axle.y)
	var ahead: Vector3 = ground.at(at.x,at.y)
	var side := way.orthogonal()*.41*SIZE
	var left: Vector3 = ground.at(axle.x-side.x,axle.y-side.y)
	var right: Vector3 = ground.at(axle.x+side.x,axle.y+side.y)
	here.y = (left.y+right.y)*.5
	var z := (ahead-here).normalized()
	var x := (left-right).normalized()
	x = (x-z*x.dot(z)).normalized()
	if z.cross(x).y<0:
		x = -x
	transform = Transform3D(Basis(x,z.cross(x),z),here)
	var rough := sin(rolled*2.3)*.5+sin(rolled*5.1+1.0)*.5
	var goes := 1.0 if walks else 0.0
	body.position.y = AXLE.y*SIZE+rough*.006*goes
	body.rotation = Vector3(-LIFT*lifted+rough*.005*goes,0,sin(rolled*1.7)*.006*goes)
	wheels.position.y = AXLE.y*SIZE
	wheels.rotation.x = rolled

# Who is aboard, and with whom it began that day.
func seats(at: float,outward: bool,day: float,dt: float):
	var end := at>Haul.LENGTH-1.0
	stood = stood+dt if end and outward else 0.0
	var n := Haul.aboard(at,outward,day,SEATS.size()+1,stood)
	if n!=aboard:
		aboard = n
		for i in riders.size():
			riders[i].visible = i<n
	var today := floori(day)
	if today!=odd_day:
		odd_day = today
		if odd:
			odd.queue_free()
			odd = null
		if Haul.outward(day):
			odd = Node3D.new()
			body.add_child(odd)
			sit(odd,Haul.passengers(day).thing)
	if odd:
		odd.visible = n>SEATS.size()

# The one who is counted by itself, made here: there is one of each a season.
static func sit(on: Node3D,thing: String):
	var f := Forge.new(11)
	match thing:
		"ham":
			f.stick(Vector3(0,.10,0),Vector3(.02,.22,0),.09,.15,Color("9a4a34"),10)
			f.stick(Vector3(.02,.22,0),Vector3(.05,.38,0),.15,.05,Color("8a4030"),10)
			f.stick(Vector3(.05,.36,0),Vector3(.07,.50,0),.022,.026,Color("e2d4b4"),7)
			f.stick(Vector3(0,.09,0),Vector3(0,.10,0),.075,.09,Color("d9b49a"),10)
		"anchor":
			f.stick(Vector3(0,.10,0),Vector3(0,1.05,-.10),.035,.030,Color("4a4e50"),7)
			f.stick(Vector3(-.26,.92,-.09),Vector3(.26,.92,-.09),.026,.026,Color("5a4632"),6)
			for x in [-1,1]:
				f.stick(Vector3(0,.10,0),Vector3(.19*x,.17,0),.036,.030,Color("474b4d"),6)
				f.stick(Vector3(.19*x,.17,0),Vector3(.29*x,.36,0),.045,.008,Color("515557"),5)
			for i in 8:
				var a := TAU*i/8
				var b := TAU*(i+1)/8
				f.stick(Vector3(cos(a)*.065,1.11+sin(a)*.065,-.105),Vector3(cos(b)*.065,1.11+sin(b)*.065,-.105),.013,.013,Color("4a4e50"),5)
		"cheese":
			f.stick(Vector3(0,.0,0),Vector3(0,.19,0),.235,.245,Color("d8a84a"),16)
			f.stick(Vector3(0,.19,0),Vector3(0,.20,0),.245,.225,Color("e3bb62"),16)
		"ladder":
			# It has taken the whole coach, front to back, and still it sticks out.
			for x in [-.17,.17]:
				f.stick(Vector3(x+.32,.21,.95),Vector3(x+.32,.36,-3.55),.030,.028,Color("8c6c46"),6)
			for i in 13:
				var z := lerpf(.80,-3.42,i/12.0)
				var y := lerpf(.215,.356,i/12.0)
				f.stick(Vector3(.14,y,z),Vector3(.50,y,z),.017,.017,Color("7a5c3a"),5)
		"goose":
			f.stick(Vector3(0,.13,-.20),Vector3(0,.17,-.05),.05,.125,Color("e9e6da"),9)
			f.stick(Vector3(0,.17,-.05),Vector3(0,.19,.13),.125,.095,Color("f1eee4"),9)
			f.stick(Vector3(0,.19,.13),Vector3(0,.30,.19),.085,.040,Color("f1eee4"),8)
			f.stick(Vector3(0,.30,.19),Vector3(0,.50,.17),.036,.032,Color("f4f1e8"),7)
			f.stick(Vector3(0,.49,.15),Vector3(0,.52,.24),.044,.036,Color("f4f1e8"),8)
			f.stick(Vector3(0,.515,.23),Vector3(0,.495,.32),.024,.008,Color("d98a34"),5)
			for x in [-1,1]:
				f.stick(Vector3(.10*x,.19,.08),Vector3(.075*x,.19,-.24),.060,.012,Color("dcd8ca"),6)
				f.stick(Vector3(.034*x,.525,.19),Vector3(.040*x,.527,.192),.008,.008,Color("20201e"),5)
		"bell":
			f.stick(Vector3(0,.02,0),Vector3(0,.07,0),.21,.185,Color("a5803c"),14)
			f.stick(Vector3(0,.07,0),Vector3(0,.24,0),.185,.13,Color("b18a44"),14)
			f.stick(Vector3(0,.24,0),Vector3(0,.34,0),.13,.055,Color("b9924c"),14)
			f.stick(Vector3(0,.34,0),Vector3(0,.42,0),.030,.030,Color("6a5230"),7)
			f.stick(Vector3(-.09,.42,0),Vector3(.09,.42,0),.024,.024,Color("5a4632"),6)
		"hat":
			f.stick(Vector3(0,.0,0),Vector3(0,.012,0),.19,.185,Color("3e3a44"),14)
			f.stick(Vector3(0,.012,0),Vector3(0,.13,0),.105,.095,Color("46424c"),14)
			f.stick(Vector3(0,.02,0),Vector3(0,.045,0),.108,.107,Color("8a3a30"),14)
			f.stick(Vector3(0,.13,0),Vector3(0,.145,0),.095,.070,Color("4a4650"),14)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = .8
	var m := MeshInstance3D.new()
	m.mesh = f.finish(look)
	on.add_child(m)
	on.position = (Vector3(0,FLOOR,-.37)-AXLE)*SIZE+ODD_SEAT

# ------------------------------------------------------------ his hands

class Driver extends "res://voyage/manners.gd":
	var hold := 1.0       # 0 empty hands, 1 on the shafts
	var pulls := 0.0
	var coach
	func act(actor,dt: float):
		lean = .13*pulls
		super(actor,dt)
		if hold<=.01:
			return
		# The coach leans with the road and he doesn't, so his hands go where the shafts are.
		var rig: Skeleton3D = actor.skeleton
		var turn: Basis = (actor.model.transform.basis*actor.skeleton_turn()).orthonormalized()
		for side in ["L","R"]:
			var out := 1.0 if side=="R" else -1.0
			var arm: Transform3D = rig.get_bone_global_pose(rig.find_bone("Arm"+side))
			var elbow: Vector3 = rig.get_bone_global_pose(rig.find_bone("Elbow"+side)).origin
			var wrist: Vector3 = rig.get_bone_global_pose(rig.find_bone("Hand"+side)).origin
			var long := arm.origin.distance_to(elbow)+elbow.distance_to(wrist)
			var to: Vector3 = turn*(rig.global_transform.affine_inverse()*coach.shaft(-out)-arm.origin)/(long/.515)
			actor.hold_out(side,Vector3(to.x*out,to.y,to.z),Vector3(0,.25,-1),hold,Vector3(.45,-.6,.9))
