# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/mayors_house.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const CENTER := Vector2(1424,3982)
const NORTH := Vector2(0,1)

class Viewer extends Node3D:
	var point: Vector2
	var level := 0
	var house
	func focus_storey() -> int:
		return level
	var map
	func focus() -> Vector2:
		return point
	func steps_in() -> Vector2:
		return point

var failures := 0
var world
var guest
var walker

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

# Use real server steering, including braking and the uphill speed limit.
func walk(offset: Vector2):
	var target := CENTER+offset
	for i in 260:
		var before: float = walker.height_at(walker.point)
		var delta: Vector2 = target-walker.point
		world.steer(guest,guest.sequence+1,delta.limit_length(),true)
		world.step()
		check(absf(before-walker.height_at(walker.point))<.1,"height jump at "+str(walker.point))
		if walker.point.distance_to(target)<.08:
			return
	check(false,"blocked going to %s at %s" % [target,walker.point])

func resume_here():
	var level: int = walker.storey
	var saved: Vector2 = walker.point
	world.leave("Finn")
	check(world.join("Finn",2)=="","rejoin")
	guest = world.people.Finn
	walker = guest.fight.motion
	check(walker.storey==level and walker.point.distance_to(saved)<.01,"resume at "+str(saved))

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var m := Motion.new()
	m.index_map()
	world = World.new(m,"user://mayor")
	check(world.join("Finn",2)=="","join")
	guest = world.people.Finn
	walker = guest.fight.motion
	walker.point = CENTER+Vector2(0,-11)
	walk(Vector2.ZERO)
	check_level(0)
	# Walk behind the benches under the upstairs map table, then return.
	for stop in [Vector2(3.1,3),Vector2(3.1,5.8),Vector2(0,5.8),Vector2(-3.1,5.8),Vector2(-3.1,3),Vector2.ZERO]:
		walk(stop)
		check_level(0)
	resume_here()
	for level in [1,-1]:
		var x: float = -level*4.7
		walk(Vector2(0,-4))
		walk(Vector2(x,-4))
		walk(Vector2(x,1))
		check(walker.storey==level,"crossed midpoint")
		resume_here()
		walk(Vector2(x,-1))
		check(walker.storey==0,"reversed on stairs")
		walk(Vector2(x,3.05))
		check_level(level)
		walk(Vector2(0,3.05))
		walk(Vector2.ZERO)
		check_level(level)
		resume_here()
		check_overlap(level)
		walk(Vector2(0,-5))
		walk(Vector2(x,-5))
		press(NORTH,60)
		check_level(level)
		check((walker.point-CENTER).y < -2.8,"closed end of well")
		walk(Vector2(0,-4))
		walk(Vector2(0,3.05))
		walk(Vector2(x,3.05))
		walk(Vector2(x,-4))
		check_level(0)
		walk(Vector2(0,-4))
	walk(Vector2(0,-11))
	check_level_outside()
	check_view(m.map)
	check_more_levels()
	print("Mayor's house failures ",failures)
	quit(1 if failures else 0)

func press(direction: Vector2,ticks: int):
	for i in ticks:
		world.steer(guest,guest.sequence+1,direction,true)
		world.step()

func check_level(level: int):
	check(walker.storey==level and absf(walker.height_at(walker.point)-(3.92+level*3.2))<.01,"level %d at %s" % [level,walker.point])

func check_level_outside():
	check(walker.storey==0 and walker.map.building_at(walker.point)==null,"back outside")
	for pair in [[Vector2(2.8,0),Vector2.RIGHT],[Vector2(-4.1,-.5),Vector2.RIGHT],
			[Vector2(-4.7,3.4),-NORTH],[Vector2(4.7,3.4),-NORTH]]:
		walker.point = CENTER+pair[0]
		walker.velocity = Vector2.ZERO
		press(pair[1],60)
		check(walker.point.distance_to(CENTER+pair[0])<1.0 and walker.storey==0,"rail at %s reached %s level %d" % [pair,walker.point-CENTER,walker.storey])
	check(walker.resume(walker.START,1)==walker.START and walker.storey==0,"removed floor falls back to street")

func check_overlap(level: int):
	var protocol = preload("res://protocol.gd")
	check(world.join("May",3)=="","second traveller")
	var other = world.people.May
	var m = other.fight.motion
	m.storey = 0
	m.point = walker.point
	check(world.neighbors(guest).is_empty() and world.context(guest).company==0,"independent floors at same coordinates")
	other.fight.player.health = 50
	m.point += Vector2(.82,0)
	check(guest.fight.care.select_patient(guest.fight,Vector2.RIGHT,[other.fight])==null,"no healing through floor")
	var saved: Vector2 = walker.point
	world.pull(guest)
	check(walker.point==saved,"no swap through floor")
	var bytes = protocol.encode_snapshot(world.snapshot(guest),world.habitat.actors)
	var frame = protocol.decode_snapshot(bytes,world.habitat.actors)
	check(frame[1].Finn[26]==level and frame[1].May[26]==0,"signed floors on wire")
	var f = preload("res://encounter.gd").new()
	f.motion.share_map(walker)
	var pred = preload("res://prediction.gd").new()
	pred.accept(f,frame,"Finn")
	for i in 22:
		pred.predict(f,Vector2.RIGHT,true)
	check(f.motion.storey==level and f.motion.point.x>m.point.x,"prediction walks past other floor")
	m.storey = level
	check(world.neighbors(guest).size()==1,"same floor blocks")
	m.point = CENTER+Vector2(-level*4.7,-.2)
	m.storey = 0
	walker.point = CENTER+Vector2(-level*4.7,.2)
	check(world.neighbors(guest).size()==1,"meet across stair midpoint")
	walker.point = saved
	world.leave("May")

# A second viewer on the lane keeps a closed roof during the whole trip.
func check_view(map):
	var houses := []
	for i in 2:
		var view := Viewer.new()
		view.point = CENTER-11*NORTH
		view.map = map
		root.add_child(view)
		var house = preload("res://props/buildings/mayors_house.tscn").instantiate()
		house.position = Vector3(CENTER.x,3.92,-CENTER.y)
		view.add_child(house)
		houses.append(house)
		check(house.shell.visible and not house.room.mesh,"closed from lane")
	var local = houses[0]
	for offset in [Vector2(0,-9),Vector2(0,-5),Vector2(-4.7,-1),Vector2(0,2.35),Vector2(4.7,-1)]:
		local.stream.point = CENTER+offset
		local._process(.25)
		check(local.room.visible and not local.shell.visible,"cutaway at "+str(offset))
		check(houses[1].shell.visible and not houses[1].room.visible,"other viewer stays outside")
	for level in [1,-1,0]:
		local.stream.point = CENTER
		local.stream.level = level
		local._process(.25)
		check(local.shown_level==level and local.room.mesh==local.rooms[level],"local cutaway follows floor")
		check(houses[1].shell.visible,"other viewer independent")
	local.stream.point = CENTER-11*NORTH
	local._process(.25)
	check(local.shell.visible and not local.room.visible,"closes on exit")
	for house in houses:
		house.stream.free()

# The same plan format accepts more stories in either direction.
func check_more_levels():
	var plan = preload("res://world/floor_plan.gd")
	var data := {"at":[0,0,5],"half":[10,10],"rise":3,"bottom":-2,"top":2,
		"walls":[],"stairs":[]}
	check(not plan.problem(data).is_empty(),"missing floor links refused")
	for low in range(-2,2):
		data.stairs.append([low,-3,low*3,3,low*3,2])
	check(plan.problem(data).is_empty(),"connected floors")
	var building = plan.new(data,.28)
	for low in range(-2,2):
		var p := Vector2(1,low*3)
		check(building.level_at(p,low)==low+1,"up from %d" % low)
		check(building.level_at(p-Vector2(2,0),low+1)==low,"down to %d" % low)
		check(is_equal_approx(building.height(p,low),building.height(p,low+1)),"same flight height")
