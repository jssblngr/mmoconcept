extends Node3D
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
var sella_glow := 0.0
var actors := {}
var state = preload("res://player.gd").new()
var elapsed := 0.0
var clock := 0.0

# visuals is false on the server: residents standing on workshop tiles are
# then pure data (their solid circle is in the tile's bake).
func populate(land,visuals:=true):
	for id in Residents.PEOPLE:
		var person = Residents.PEOPLE[id]
		var p: Vector2 = person.place
		if Residents.ON_TILES.has(id):
			if not visuals:
				continue
		var actor := Traveler.new()
		add_child(actor)
		actor.beard = id in ["host","master"]
		actor.look = person.get("look",[])
		actor.dress(person.cut,"")
		actor.position = land.at(p.x,p.y)
		actor.rotation.y = PI
		actor.scale = person.size
		actor.time = p.x
		actors[id] = actor
		if not Residents.ON_TILES.has(id):
			land.solid(p.x,p.y,.24)

func animate(point: Vector2,dt: float):
	elapsed += dt
	clock += dt
	if elapsed<.05:
		return
	for id in actors:
		var actor = actors[id]
		var p: Vector2 = Residents.PEOPLE[id].place
		var distance := point.distance_to(p)
		actor.visible = distance<30
		if not actor.visible:
			continue
		var look := p.direction_to(point)
		var angle := -atan2(look.x,look.y) if distance<3.4 else PI+sin(clock*.68+p.x)*.43
		actor.rotation.y = lerp_angle(actor.rotation.y,angle,.24)
		state.mending = sella_glow if id=="care" else 0.0
		actor.pose(Vector2.ZERO,elapsed,state,false)
		var rig: Skeleton3D = actor.skeleton
		var bone := rig.find_bone("Head")
		var nod := .13*sin(clock*4) if distance<3 else .06*cos(clock+p.x)
		rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,nod))
	elapsed = 0
