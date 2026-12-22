# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/mayors_house.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const CENTER := Vector2(1424,3982)
const NORTH := Vector2(0,1)

class Viewer extends Node3D:
	var point: Vector2
	var map
	func focus() -> Vector2:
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
		var before: float = walker.map.height(walker.point)
		var delta: Vector2 = target-walker.point
		world.steer(guest,guest.sequence+1,delta.limit_length(),true)
		world.step()
		check(absf(before-walker.map.height(walker.point))<.1,"height jump at "+str(walker.point))
		if walker.point.distance_to(target)<.08:
			return
	check(false,"blocked going to %s at %s" % [target,walker.point])

func resume_here():
	var saved: Vector2 = walker.point
	world.leave("Finn")
	check(world.join("Finn",2)=="","rejoin")
	guest = world.people.Finn
	walker = guest.fight.motion
	check(walker.point.distance_to(saved)<.01,"resume at "+str(saved))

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
	for side in [-1,1]:
		var x: float = side*4.7
		walk(Vector2(0,-5))
		check(is_equal_approx(m.map.height(walker.point),3.92),"ground floor")
		walk(Vector2(x,-5))
		walk(Vector2(x,-1))
		check(absf(m.map.height(walker.point)-5.52)<.08,"halfway up")
		resume_here()
		walk(Vector2(x,2.35))
		walk(Vector2(0,2.35))
		check(is_equal_approx(m.map.height(walker.point),7.12),"upstairs")
		resume_here()
		walk(Vector2(-x,2.35))
		walk(Vector2(-x,-5))
		walk(Vector2(0,-5))
		walk(Vector2(0,-11))
	# Push into the stair rail and gallery edge from both sides, then
	# the east wall and map table.
	for pair in [[Vector2(2.8,0),Vector2.RIGHT],[Vector2(4.1,0),Vector2.LEFT],
			[Vector2(0,2.35),-NORTH],[Vector2(0,.8),NORTH],
			[Vector2(4.7,3),Vector2.RIGHT],[Vector2(0,2.35),NORTH]]:
		walker.point = CENTER+pair[0]
		walker.velocity = Vector2.ZERO
		for i in 60:
			walker.step(pair[1],true,1.0/60)
		check(walker.point.distance_to(CENTER+pair[0])<1.0,"barrier at "+str(pair))
	check_view(m.map)
	print("Mayor's house failures ",failures)
	quit(1 if failures else 0)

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
	local.stream.point = CENTER-11*NORTH
	local._process(.25)
	check(local.shell.visible and not local.room.visible,"closes on exit")
	for house in houses:
		house.stream.free()
