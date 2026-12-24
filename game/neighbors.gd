extends Node3D
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Kit = preload("res://kit.gd")
const Headgear = preload("res://headgear.gd")
var sella_glow := 0.0
var dark := 0.0         # coast.gd: 0 by day, 1 at night
var actors := {}
var state = preload("res://player.gd").new()
var clock := 0.0
var beat := 0
var ground
var sea             # sea.gd, for a float on the water. Null in previews

# Where each is drawn, following where they are (folk.gd or the server).
var drawn := {}
var last := {}      # the place last heard of, and how long ago
var since := {}
var walked := {}    # ground covered and time passed since their last pose
var owed := {}
var few := []       # who they are just now
const Folk = preload("res://folk.gd")
const Angler = preload("res://angler.gd")
const SIGHT := 30.0
const UPWARD := .55     # how far back a head goes to look at the sky
const FACING := 3.4     # a resident standing still turns to you this near
const LIVE := 11.0      # and this near, the capes and hair of the nearest few are worked out
const FEW := 4

# Who it is, before the actor joins the tree.
static func likeness(actor,id: String):
	actor.play(Residents.PEOPLE[id].look)

# How a resident looks, here and in the conversation window alike. The actor
# must already be in the tree.
static func figure(actor,id: String):
	var person: Dictionary = Residents.PEOPLE[id]
	var wears: Dictionary = person.get("wears",{})
	actor.dress("",wears.get("Head",""),wears.get("Shirt","npc"),wears.get("Pants",""),wears.get("Boots",""))
	if person.get("kit",""):
		Kit.equip(actor,person.kit)
	actor.scale = person.size
	if id=="unweaver":
		head_mirror(actor)

# A surgeon's mirror on a brass band, polished with great care and worn at
# the wrong angle.
static func head_mirror(actor):
	var rig: Skeleton3D = actor.skeleton
	var skull := Headgear.skull(actor.body,actor.guise[0])
	var brow := BoneAttachment3D.new()
	rig.add_child(brow)
	brow.bone_name = "Head"
	# Everything below is where it lies on the resting head.
	var seat := Node3D.new()
	brow.add_child(seat)
	seat.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()*Transform3D(Basis(Vector3.RIGHT,.16),Vector3(skull[0],skull[1]-.052,skull[2]))
	var band := TorusMesh.new()
	band.inner_radius = .97
	band.outer_radius = 1.05
	band.rings = 32
	band.ring_segments = 6
	actor.ornament(band,Vector3.ZERO,Vector3(skull[3]+.022,.16,skull[4]+.024),"6b4a2c",seat)
	# Faces look along -Z.
	for part in [[.026,.008,"e6edee",-.007],[.031,.006,"b08a45",-.002]]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = part[1]
		actor.ornament(disc,Vector3(.024,.016,-skull[4]-.030+part[3]),Vector3.ONE,part[2],seat).rotation = Vector3(-1.40,0,.20)

# visuals is false on the server, where residents are pure data. Whoever
# stands in the way is in motion.bodies, never in the land's collision.
func populate(land,visuals:=true):
	if not visuals:
		return
	ground = land
	for id in Residents.PEOPLE:
		var person = Residents.PEOPLE[id]
		var p: Vector2 = person.place
		var actor := Traveler.new()
		likeness(actor,id)
		add_child(actor)
		figure(actor,id)
		actor.position = land.at(p.x,p.y)
		actor.rotation.y = PI
		actor.time = p.x
		actors[id] = actor
		drawn[id] = p
		last[id] = p
		since[id] = 0.0
		walked[id] = Vector2.ZERO
		owed[id] = 0.0

# Called every step. Walkers are posed every other step and the rest every
# third, which reads the same and costs half as much.
func animate(point: Vector2,dt: float,stream: Node=null):
	clock += dt
	beat += 1
	if beat%12==1:
		var near := actors.keys().filter(func(id): return point.distance_squared_to(drawn[id])<LIVE*LIVE)
		near.sort_custom(func(a,b): return point.distance_squared_to(drawn[a])<point.distance_squared_to(drawn[b]))
		few = near.slice(0,FEW)
	for id in actors:
		var actor = actors[id]
		var person: Dictionary = Residents.PEOPLE[id]
		var place: Vector2 = person.place
		if place!=last[id]:
			last[id] = place
			since[id] = 0.0
		else:
			since[id] += dt
		if point.distance_to(place)>=SIGHT or stream and stream.hides(place):
			if actor.visible:
				actor.visible = false
			drawn[id] = place
			walked[id] = Vector2.ZERO
			owed[id] = 0.0
			continue
		# Places arrive twenty times a second online. Carry a walker on
		# between them, and ease toward the truth.
		var aim := place
		if person.walking:
			aim += person.heading*Folk.PACE*minf(since[id],.15)
		var before: Vector2 = drawn[id]
		var jumped: bool = not actor.visible or before.distance_squared_to(aim)>9.0
		drawn[id] = aim if jumped else before.lerp(aim,1.0-exp(-dt*12.0))
		if not jumped and not person.walking and drawn[id].distance_squared_to(aim)<.0001:
			drawn[id] = aim
		if jumped or drawn[id]!=before:
			actor.position = ground.at(drawn[id].x,drawn[id].y)
		if not jumped:
			walked[id] += drawn[id]-before
		actor.visible = true
		owed[id] += dt
		var stride: float = walked[id].length()
		if (beat+hash(id))%(2 if stride>.0001 else 3)!=0 and not jumped and not person.shivers:
			continue
		var distance := point.distance_to(drawn[id])
		var angle := -atan2(person.heading.x,person.heading.y)
		var still: bool = not person.walking and stride<.004
		var manner: Dictionary = Folk.manner(place) if still else {}
		var fishes: bool = manner.get("manner","")=="line" and actor.painted
		if fishes:
			# He stays as he is, whoever comes, and only turns his head.
			var out: Vector2 = manner.at.direction_to(manner.face)
			angle = -atan2(out.x,out.y)
		elif still:
			var look: Vector2 = drawn[id].direction_to(point)
			if person.sits:
				# By the fire they turn their head to you, not all of themselves.
				if actor.acting:
					actor.acting.gaze = ground.at(point.x,point.y)+Vector3.UP*1.5 if distance<FACING else null
			else:
				angle = -atan2(look.x,look.y) if distance<FACING and not person.apart else angle+sin(clock*.68+id.hash()%64)*.3
		actor.rotation.y = angle if jumped else lerp_angle(actor.rotation.y,angle,1.0-exp(-owed[id]*(5.5 if still else 9.0)))
		var sits: bool = person.get("seated",false)
		if fishes and not actor.acting:
			Angler.new().begin(actor,manner.face,sea)
		elif sits and not actor.acting and actor.painted:
			preload("res://sitting.gd").new().begin(actor)
			if person.sits:
				actor.acting.settled()
		elif not sits and not fishes and actor.acting:
			actor.acting.rise()
		if fishes:
			actor.acting.gaze = Vector3(point.x,actor.position.y+1.5,-point.y) if distance<FACING else null
		state.mending = sella_glow if id=="care" else 0.0
		actor.distant = id not in few
		if person.shivers and actor.acting:
			actor.acting.shiver = lerpf(.6,1.0,dark)
		actor.pose(walked[id],owed[id],state,false)
		if still and not actor.acting:
			var rig: Skeleton3D = actor.skeleton
			var bone := rig.find_bone("Head")
			var nod := .13*sin(clock*4) if distance<3 and not person.apart else .06*cos(clock+id.hash()%64)
			if manner.get("manner","")=="up":
				nod += UPWARD
			rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,nod))
		walked[id] = Vector2.ZERO
		owed[id] = 0.0
		if jumped:
			actor.reset_physics_interpolation()
