extends Node3D
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
const Kit = preload("res://kit.gd")
var sella_glow := 0.0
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
const FACING := 3.4     # a resident standing still turns to you this near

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
		add_child(actor)
		actor.beard = id in ["host","master"]
		actor.look = person.get("look",[])
		actor.dress(person.cut,"")
		if person.get("kit",""):
			Kit.equip(actor,person.kit)
		actor.position = land.at(p.x,p.y)
		actor.rotation.y = PI
		actor.scale = person.size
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
		if (beat+hash(id))%(2 if stride>.0001 else 3)!=0 and not jumped:
			continue
		var distance := point.distance_to(drawn[id])
		var angle := -atan2(person.heading.x,person.heading.y)
		var still: bool = not person.walking and stride<.004
		if still:
			var look: Vector2 = drawn[id].direction_to(point)
			angle = -atan2(look.x,look.y) if distance<FACING else angle+sin(clock*.68+id.hash()%64)*.3
		actor.rotation.y = angle if jumped else lerp_angle(actor.rotation.y,angle,1.0-exp(-owed[id]*(5.5 if still else 9.0)))
		state.mending = sella_glow if id=="care" else 0.0
		actor.pose(walked[id],owed[id],state,false)
		if still:
			var rig: Skeleton3D = actor.skeleton
			var bone := rig.find_bone("Head")
			var nod := .13*sin(clock*4) if distance<3 else .06*cos(clock+id.hash()%64)
			rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,nod))
		walked[id] = Vector2.ZERO
		owed[id] = 0.0
		if jumped:
			actor.reset_physics_interpolation()
