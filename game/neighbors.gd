extends Node3D
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Kit = preload("res://kit.gd")
var sella_glow := 0.0
var dark := 0.0         # coast.gd: 0 by day, 1 at night
var actors := {}
var state = preload("res://player.gd").new()
var clock := 0.0
var beat := 0
var ground

# Where each is drawn, following where they are (folk.gd or the server).
var drawn := {}
var last := {}      # the place last heard of, and how long ago
var since := {}
var walked := {}    # ground covered and time passed since their last pose
var owed := {}
const Folk = preload("res://folk.gd")
const SIGHT := 30.0
const UPWARD := .55     # how far back a head goes to look at the sky
const FACING := 3.4     # a resident standing still turns to you this near

# Whose body it is, before the actor joins the tree.
static func likeness(actor,id: String):
	var person: Dictionary = Residents.PEOPLE[id]
	actor.look = person.get("look",[])
	actor.suit(person.cut)

# How a resident looks, here and in the conversation window alike. The actor
# must already be in the tree.
static func figure(actor,id: String):
	var person: Dictionary = Residents.PEOPLE[id]
	actor.beard = id in ["host","master"]
	actor.look = person.get("look",[])
	var wears: Dictionary = person.get("wears",{})
	actor.dress(person.cut,wears.get("Head",""),wears.get("Shirt","npc"),wears.get("Pants",""),wears.get("Boots",""))
	if actor.painted=="cloaked":
		Painted.blankets(actor,actor.look)
	if person.get("kit",""):
		Kit.equip(actor,person.kit)
	actor.scale = person.size
	if id=="unweaver":
		head_mirror(actor)

# A surgeon's mirror on a brass band, polished with great care and worn at
# the wrong angle.
static func head_mirror(actor):
	var brow := BoneAttachment3D.new()
	actor.skeleton.add_child(brow)
	brow.bone_name = "Head"
	var band := TorusMesh.new()
	band.inner_radius = .101
	band.outer_radius = .113
	band.rings = 28
	band.ring_segments = 6
	actor.ornament(band,Vector3(0,.172,-.030),Vector3(.98,1,1.04),"6b4a2c",brow).rotation = Vector3(.10,0,.10)
	# Faces look along -Z.
	for part in [[.040,.010,"eef4f5"],[.049,.007,"d6ae64"]]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = part[1]
		actor.ornament(disc,Vector3(.030,.203,-.150 if part[0]<.045 else -.147),Vector3.ONE,part[2],brow).rotation = Vector3(-1.45,0,.15)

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
func animate(point: Vector2,dt: float):
	clock += dt
	beat += 1
	for id in actors:
		var actor = actors[id]
		var person: Dictionary = Residents.PEOPLE[id]
		var place: Vector2 = person.place
		if place!=last[id]:
			last[id] = place
			since[id] = 0.0
		else:
			since[id] += dt
		if point.distance_to(place)>=SIGHT:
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
		if still:
			var look: Vector2 = drawn[id].direction_to(point)
			if person.sits:
				# By the fire they turn their head to you, not all of themselves.
				if actor.acting:
					actor.acting.gaze = ground.at(point.x,point.y)+Vector3.UP*1.5 if distance<FACING else null
			else:
				angle = -atan2(look.x,look.y) if distance<FACING and not person.apart else angle+sin(clock*.68+id.hash()%64)*.3
		actor.rotation.y = angle if jumped else lerp_angle(actor.rotation.y,angle,1.0-exp(-owed[id]*(5.5 if still else 9.0)))
		var sits: bool = person.get("seated",false)
		if sits and not actor.acting and actor.painted:
			preload("res://sitting.gd").new().begin(actor)
			if person.sits:
				actor.acting.settled()
		elif not sits and actor.acting:
			actor.acting.rise()
		state.mending = sella_glow if id=="care" else 0.0
		if person.shivers and actor.acting:
			actor.acting.shiver = lerpf(.6,1.0,dark)
		actor.pose(walked[id],owed[id],state,false)
		if still and not actor.acting:
			var rig: Skeleton3D = actor.skeleton
			var bone := rig.find_bone("Head")
			var nod := .13*sin(clock*4) if distance<3 and not person.apart else .06*cos(clock+id.hash()%64)
			if Folk.gazing(place):
				nod += UPWARD
			rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,nod))
		walked[id] = Vector2.ZERO
		owed[id] = 0.0
		if jumped:
			actor.reset_physics_interpolation()
