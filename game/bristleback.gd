extends Node3D

var legs := []
var last := Vector2.ZERO
var stride := 0.0

func build(land):
	land.part(self,SphereMesh.new(),Vector3(0,.58,.38),Vector3(1.08,1.05,1.32),"382338")
	land.part(self,SphereMesh.new(),Vector3(0,.52,-.38),Vector3(.87,.76,.83),"211c31")
	for side in [-1,1]:
		land.part(self,SphereMesh.new(),Vector3(.16*side,.64,-.76),Vector3.ONE*.16,"ff6323")
		for j in 3:
			land.part(self,SphereMesh.new(),Vector3(side*.23,1.02-abs(j-1)*.06,.18+.22*j),Vector3(.24,.12,.15),"e15826")
		for i in 4:
			var joint := Node3D.new()
			add_child(joint)
			legs.append(joint)
			joint.position = Vector3(.24*side,.45,.12)
			joint.rotation.y = (i-1.5)*.55*side
			var upper = land.part(joint,BoxMesh.new(),Vector3(.34*side,.14,0),Vector3(.8,.14,.14),"493149")
			upper.rotation.z = .4*side
			var lower = land.part(joint,BoxMesh.new(),Vector3(.88*side,-.08,0),Vector3(.13,.94,.13),"20182a")
			lower.rotation.z = .43*side

func reset_stride():
	last = Vector2.ZERO
	stride = 0.0

func show_state(s,land):
	visible = s.health>0
	if not visible:
		return
	stride += last.distance_to(s.point)*6
	last = s.point
	position = land.at(s.point.x,s.point.y,s.lunge*.9)
	rotation.y = -atan2(s.facing.x,s.facing.y)
	rotation.x = s.lunge*1.3
	scale.y = 1-s.flash*2.5
	for i in legs.size():
		legs[i].rotation.z = sin(stride+i*PI)*.13
