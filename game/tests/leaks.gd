# Objects and memory over long play (0.40). Each traveller who joined a
# server used to leave the 91 creatures of a throwaway encounter behind
# (they held each other in their neighbour and den-mate lists, a reference
# cycle), about 0.4 MB a join; so did every press of Sella's sore hand and
# every R. Checks that joins, leaves, practice and resets now return to the
# same object count, and that walking a loop of the region with tiles
# streaming in and out stays bounded. LEAK_MINUTES sets the walk (default 3).
extends SceneTree

var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_COUNT))

func objects() -> String:
	return "objects %d nodes %d resources %d static %.1f MB" % [count(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0]

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	for i in 5:
		await process_frame
	print("start ",objects())
	var World = load("res://world.gd")
	var w = World.new(scene.motion)
	w.join("Warm",2)
	w.step()                     # what is read once and kept, like the way of the great herd
	w.leave("Warm")
	w.people.erase("Warm")
	var before := count()
	var memory: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	for i in 100:
		var who := "Leak"+"abcdefghijklmnopqrstuvwxyz"[i%26]+"abcdefghijklmnopqrstuvwxyz"[i/26%26]
		w.join(who,i+2)
		w.step()
		w.leave(who)
		w.people.erase(who)
	# Who is near whom is kept until the next step, and with it whoever left last.
	w.step()
	print("after 100 joins and leaves ",objects())
	check(count()-before<=2,"joins and leaves keep no objects (%d more)" % (count()-before))
	check(Performance.get_monitor(Performance.MEMORY_STATIC)-memory<2e6,"joins and leaves keep no memory")
	before = count()
	for i in 30:
		scene.fight.care.practice()
	scene.fight.care.practice_patient = null
	check(count()-before<=2,"Sella's hand keeps no objects (%d more)" % (count()-before))
	before = count()
	for i in 5:
		scene.reset(false)
	check(count()-before<=10,"R keeps no creatures (%d more)" % (count()-before))
	# A loop of the region: north farms, the Highsward, the bridge, the
	# forest edge, the Reedsward, the south farms, the harbour, home.
	var route := [scene.motion.START,Vector2(300,800),Vector2(700,900),Vector2(930,608),Vector2(990,640),Vector2(700,350),Vector2(350,250),Vector2(160,560),scene.motion.START]
	var minutes := float(OS.get_environment("LEAK_MINUTES")) if OS.get_environment("LEAK_MINUTES") else 3.0
	var leg := 0
	var p: Vector2 = route[0]
	var most := 0
	var start_count := count()
	for frame in int(minutes*3600):
		var target: Vector2 = route[leg+1]
		p = p.move_toward(target,6.5/60)
		if p.distance_to(target)<.01:
			leg = (leg+1)%(route.size()-1)
		scene.motion.point = p
		scene.fight.step(Vector2.ZERO,false,1.0/60)
		scene.present(Vector2.ZERO,1.0/60)
		if frame%4==0:
			await process_frame
		most = maxi(most,count())
		if frame%7200==0:
			print("walk minute %d " % (frame/3600),objects()," tiles ",scene.stream.shown.size())
	print("walk most objects %d, tiles shown at most 25" % most)
	check(scene.stream.shown.size()<=25,"tiles are freed behind the traveller")
	# Undergrowth and new trees make the busiest country 4,050 (0.56); it was
	# 2,400. It all goes again: over 14 minutes the count ends below the start.
	check(most-start_count<5000,"walking keeps objects bounded")
	scene.queue_free()
	await process_frame
	print("Leak failures ",failures)
	quit(failures)
