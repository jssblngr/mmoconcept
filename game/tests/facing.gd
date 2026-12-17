# One server, local prediction and a remote view of the same Healer.
extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
const Prediction = preload("res://prediction.gd")
const DT := World.DT
var failures := 0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func looking(actor,heading):
	return Vector2(-sin(actor.rotation.y),cos(actor.rotation.y)).dot(heading)>.999

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var observer = preload("res://companion.gd").new()
	scene.add_child(observer)
	var world = World.new(scene.motion)
	world.join("Mara",2)
	world.join("Thorn",3)
	var a = world.people.Mara
	var b = world.people.Thorn
	a.book.profession = "Healer"
	a.book.stone = true
	var p = a.fight.player
	b.fight.player.health = 40
	a.fight.motion.point = Places.OPEN+Vector2(1,1)
	b.fight.motion.point = Places.OPEN+Vector2(1.81,1)
	var prediction = Prediction.new()
	var frame = world.snapshot()
	observer.setup("Mara",frame[1].Mara)
	prediction.accept(scene.fight,frame,"Mara")
	for i in 90:
		var dir := Vector2.RIGHT
		prediction.predict(scene.fight,dir,true)
		world.steer(a,i+1,dir,true)
		world.step()
		if i%3==0:
			frame = world.snapshot()
			prediction.accept(scene.fight,frame,"Mara")
			observer.receive(frame[1].Mara,world.tick)
		# Position smoothing can point backward against a solid body.
		scene.present(Vector2.LEFT*.002 if i<60 else Vector2.ZERO,DT)
		observer.animate(scene,DT)
	check(p.facing==Vector2.RIGHT,"server contact direction")
	check(looking(scene.hero,p.facing),"local faces patient after correction")
	check(looking(observer,p.facing),"remote faces patient")
	check(p.mending>0 and b.fight.player.mending>0,"both sides glow without self-care")
	check(scene.fight.player.mending>0 and observer.state.mending>0,"confirmed glow on both clients")
	prediction.predict(scene.fight,Vector2.UP,true)
	check(scene.fight.player.facing==Vector2.UP,"predict turn before acknowledgement")
	prediction.accept(scene.fight,world.snapshot(),"Mara")
	check(scene.fight.player.facing==Vector2.UP,"replay outstanding turn")
	for i in 30:
		world.steer(a,91+i,Vector2.ZERO,false)
		world.step()
	check(p.mending==0 and b.fight.player.mending==0,"release fades both")
	world.action(a,1,"mend","","on")
	world.step()
	check(p.mending>0 and b.fight.player.mending==0,"self-care alone")
	print("Facing and healing feedback failures ",failures)
	quit(failures)
