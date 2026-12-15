extends Node3D
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
var sella_glow := 0.0
var actors := {}
var state = preload("res://player.gd").new()
var elapsed := 0.0
var clock := 0.0

func populate(land):
	for id in Residents.PEOPLE:
		var person = Residents.PEOPLE[id]
		var p: Vector2 = person.place
		var actor := Traveler.new()
		add_child(actor)
		actor.dress(person.cut,"")
		actor.position = land.at(p.x,p.y)
		actor.rotation.y = PI
		actor.scale = person.size
		actor.time = p.x
		actors[id] = actor
		land.solid(p.x,p.y,.24)
		var head := BoneAttachment3D.new()
		actor.skeleton.add_child(head)
		head.bone_name = "Head"
		if id in ["reed","factor","loom"]:
			var tint := "54375e" if id=="reed" else "a55527" if id=="factor" else "29706c"
			land.part(head,SphereMesh.new(),Vector3(.025,.236,0),Vector3(.39,.19,.38),tint).rotation.z=.18
			land.part(head,CylinderMesh.new(),Vector3(0,.192,0),Vector3(.67 if id=="reed" else .38,.038,.59 if id=="reed" else .41),"e3ad54")
			land.part(head,SphereMesh.new(),Vector3(.127,.35,0),Vector3(.069,.32,.043),"ffe4a3").rotation.z=-.47
		if id in ["host","master"]:
			land.part(head,SphereMesh.new(),Vector3(0,.031,-.088),Vector3(.186,.25,.146),"d7ad78" if id=="host" else "5a3928")
		if id=="care":
			land.part(head,SphereMesh.new(),Vector3(0,.213,.117),Vector3(.25,.24,.23),"c7b98f")
			land.part(head,CylinderMesh.new(),Vector3(0,.19,0),Vector3(.254,.07,.273),"ede9c7")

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
