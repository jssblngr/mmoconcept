# Exercise the actual baked doorways with shared-world movement and a save.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const CENTER := Vector2(1474,3978)
const SOUTH := Vector2(-.258819,-.965926)
const EAST := Vector2(.965926,-.258819)
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var m := Motion.new()
	m.index_map()
	var w := World.new(m,"user://tavern")
	check(w.join("Finn",2)=="","join")
	var g = w.people.Finn
	var walker = g.fight.motion
	check(is_equal_approx(m.map.height(CENTER),4.95),"level floor")
	for i in range(-80,81):
		check(walker.clear_spot(CENTER+SOUTH*i*.1),"open aisle at %s" % i)
	for side in [-1,1]:
		check(not walker.clear_spot(CENTER+EAST*5*side),"side wall")
		check(not walker.clear_spot(CENTER+EAST*3*side+SOUTH*1.6),"table")
		walker.point = CENTER+SOUTH*8*side
		walker.velocity = Vector2.ZERO
		for i in 500:
			w.steer(g,g.sequence+1,-SOUTH*side,true)
			w.step()
			if (walker.point-CENTER).dot(SOUTH)*side <= -8:
				break
		check(walker.point.distance_to(CENTER-SOUTH*8*side)<.25,"cross both thresholds %s" % side)
	walker.point = CENTER
	w.leave("Finn")
	check(w.join("Finn",3)=="","return")
	check(w.people.Finn.fight.motion.point.distance_to(CENTER)<.01,"resume inside")
	print("Tavern failures ",failures)
	quit(1 if failures else 0)
