extends SceneTree

# Scripted check that each sound fires on the right event. It plays a solo
# route headless with the soundscape forced on and records every trigger.
# Nothing is heard; this checks wiring, not the mix. From game/:
#   XDG_DATA_HOME=$(mktemp -d) godot --headless -s audio/trace.gd
# A second pass confirms that without the force flag a headless run removes
# the soundscape, as the dedicated server and the test suites rely on.

const Soundscape = preload("res://audio/soundscape.gd")
const DT := 1.0/60
var scene
var sound
var failures := 0

func check(ok: bool,label: String):
	print(("ok    " if ok else "FAIL  ")+label)
	if not ok:
		failures += 1

func _initialize():
	run.call_deferred()

func tick(direction: Vector2,active:=true):
	var p: Vector2 = scene.motion.point
	scene.fight.step(direction,active,DT)
	if scene.fight.care.self_active:
		scene.fight.care.press(scene.book,direction,active,[],DT)
	scene.recover(DT)
	scene.present(scene.motion.point-p,DT)
	sound.observe(DT)

func idle(n: int):
	for i in n:
		tick(Vector2.ZERO,false)

func walk(goal: Vector2):
	for i in 900:
		if scene.motion.point.distance_to(goal)<.3:
			break
		tick(scene.motion.point.direction_to(goal))
	scene.stop()

func since(mark: int) -> Array:
	return sound.trace.filter(func(t): return t[0]>mark).map(func(t): return t[1])

func run():
	# Pass 1: without the flag a headless scene drops its soundscape.
	Soundscape.force = false
	var quiet = load("res://coast.tscn").instantiate()
	root.add_child(quiet)
	await process_frame
	await process_frame
	var leftover = quiet.get_node_or_null("Soundscape")
	check(leftover==null or leftover.is_queued_for_deletion(),"headless run removes the soundscape")
	quiet.free()

	# Pass 2: forced on, solo route.
	Soundscape.force = true
	scene = load("res://coast.tscn").instantiate()
	sound = scene.get_node_or_null("Soundscape")
	if not sound:
		# Before the wiring commit the scene has no soundscape; add one here.
		sound = Soundscape.new()
		sound.name = "Soundscape"
		scene.add_child(sound)
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	sound.set_physics_process(false)
	sound.rng.seed = 5
	scene.book.file = "user://trace-%s.json"%Time.get_ticks_usec()
	scene.fight.rng.seed = 123
	check(not sound.library.is_empty(),"manifest and streams load (%d sounds)"%sound.library.size())
	for id in ["bed_country","bed_coast","bed_town","bird","step_grass","step_stone","step_wood","swing","miss","hit",
			"glance","fall","rat_hurt","rat_die","bristle_stir","bristle_bite","bristle_die","care","raise","lesson",
			"ui_satchel","ui_ledger_open","ui_ledger_close","ui_page","town_hammer","town_creak"]:
		check(sound.library.has(id),"library has "+id)
	check(sound.library.bed_country.streams[0].loop and not sound.library.swing.streams[0].loop,"loop flags applied")
	idle(120)

	var g: Dictionary = Soundscape.bed_gains(Vector2(50,22))
	print("beds at spawn ",g)
	check(g.bed_country>.5 and g.bed_coast<.05,"spawn: country bed, no surf")
	g = Soundscape.bed_gains(Vector2(9,40))
	print("beds on the shore ",g)
	check(g.bed_coast>.95 and g.bed_country<.4,"shore: surf leads")
	g = Soundscape.bed_gains(Vector2(28,20))
	print("beds in Kettlewick ",g)
	check(g.bed_town>.9 and g.bed_country<.05,"Kettlewick: settlement bed")
	g = Soundscape.bed_gains(Vector2(40,-169))
	check(g.bed_town>.9,"Gullcross: settlement bed")
	g = Soundscape.bed_gains(Vector2(50,85))
	check(g.bed_country>.99,"northern firs: country bed only")
	check(Soundscape.surface(Vector2(50,30))=="stone" and Soundscape.surface(Vector2(50,55))=="wood"
		and Soundscape.surface(Vector2(60,22))=="grass" and Soundscape.surface(Vector2(179,-155))=="wood"
		and Soundscape.surface(Vector2(179,-189))=="stone","surfaces")

	# Rats: swing, hit and the rat's voice.
	var mark: int = sound.frame
	for i in range(2,7):
		var rat = scene.fight.actors[i]
		var before: int = sound.frame
		for t in 900:
			tick(scene.motion.point.direction_to(rat.point))
			if rat.health==0:
				break
		idle(20)
		print("  rat ",i," health ",rat.health," heard ",since(before).filter(func(id): return not id.begins_with("step")))
		scene.interact()
	var heard := since(mark)
	print("rat hunt: ",heard)
	check(heard.count("rat_die")==5,"five rats, five death squeaks")
	check(heard.count("hit")>=5,"each kill lands a hit")
	check(heard.count("swing")+heard.count("miss")>=5,"each attack swings")
	var first_hit: Array = sound.trace.filter(func(t): return t[0]>mark and t[1]=="hit")[0]
	check(sound.trace.any(func(t): return t[1]=="swing" and t[0]==first_hit[0]),"the swing sounds on the same step as the hit")
	check(heard.count("step_grass")+heard.count("step_stone")>0,"footfalls while hunting")

	walk(Vector2(50,24))
	mark = sound.frame
	walk(Vector2(50,34))
	heard = since(mark)
	print("walk the road: ",heard.count("step_stone")," stone steps, ",heard.count("step_grass")," grass")
	check(heard.count("step_stone")>=6 and heard.count("step_grass")==0,"paved road gives stone footfalls")
	mark = sound.frame
	walk(Vector2(45.6,34))
	walk(Vector2(45.6,46))
	heard = since(mark)
	check(heard.count("step_grass")>=5,"grass footfalls off the road")
	var steps: Array = sound.trace.filter(func(t): return t[0]>mark and t[1]=="step_grass").map(func(t): return t[0])
	var gaps := []
	for i in range(1,steps.size()):
		gaps.append(steps[i]-steps[i-1])
	print("frames between grass footfalls ",gaps)
	check(gaps.size()>2 and gaps.min()>=12 and gaps.max()<=40,"footfalls are evenly spaced at walking pace")

	# Satchel, ledger and a conversation.
	mark = sound.frame
	scene.open_bag()
	idle(2)
	scene.open_bag()
	idle(2)
	scene.open_bag(true)
	idle(2)
	scene.open_bag(true)
	idle(2)
	heard = since(mark)
	print("satchel and ledger: ",heard)
	check(heard==["ui_satchel","ui_satchel","ui_ledger_open","ui_ledger_close"],"satchel and ledger sounds")
	walk(Vector2(46.5,21.6))
	mark = sound.frame
	scene.converse("care")
	idle(2)
	check(since(mark).has("ui_page"),"conversation opens with a page")
	scene.talk.hide()
	idle(2)

	# A lesson completes (state set directly: the hunt's progress is hidden).
	mark = sound.frame
	scene.book.lessons["Endurance"] = scene.book.lessons.get("Endurance",0)+5000
	idle(2)
	check(since(mark).count("lesson")==1,"one soft cue when a lesson completes")

	# Moonstone self-care: the care loop swells and fades.
	scene.book.profession = "Healer"
	scene.book.stone = true
	scene.fight.player.health = 60
	mark = sound.frame
	scene.fight.care.self_care(scene.book,true)
	idle(30)
	check(since(mark).has("care") and sound.care.playing and sound.care_gain>.9,"care loop plays while mending")
	scene.fight.care.release()
	idle(90)
	check(since(mark).has("care_end") and not sound.care.playing,"care loop fades out when the glow ends")

	# A bristleback: it stirs, bites, the hero is struck and falls.
	scene.book.stone = false
	scene.fight.player.health = 100
	mark = sound.frame
	var spider = scene.fight.actors[0]
	walk(spider.point+Vector2(0,-2.5))
	for i in 1800:
		tick(Vector2.ZERO,false)
		if scene.fight.player.health<=0:
			break
	idle(10)
	heard = since(mark)
	print("bristleback: ",heard.filter(func(id): return not id.begins_with("step") and id!="bird"))
	check(heard.has("bristle_stir"),"bristleback stirs with a hiss")
	check(heard.count("bristle_bite")>=2,"bites are voiced")
	check(heard.has("hit") or heard.has("glance"),"bites land or are evaded audibly")
	check(heard.count("fall")==1,"one fall")

	# A raise by moonstone (emulated: solo has no fallen companion).
	mark = sound.frame
	scene.fight.player.health = 20
	scene.fight.player.glow()
	idle(3)
	check(since(mark).has("raise"),"rising while the glow is on plays the raise")
	scene.reset(false)
	idle(80)

	# Leaning on the wind: a minute in the meadow, then in Kettlewick.
	mark = sound.frame
	idle(3600)
	heard = since(mark)
	print("a minute at the spawn: ",heard.count("bird")," birds, ",heard.count("town_hammer")," hammer strikes")
	check(heard.count("bird")>=1 and heard.count("bird")<=14,"sparse birds in the meadow")
	walk(Vector2(30,24))
	mark = sound.frame
	idle(3600)
	heard = since(mark)
	print("a minute in Kettlewick: ",heard.count("bird")," birds, ",heard.count("town_hammer")," hammer, ",heard.count("town_creak")," creaks")
	check(heard.count("town_hammer")>=2 and heard.count("town_creak")>=1,"town spots heard in town")
	check(heard.count("bird")<=2,"birds thin out in town")
	print("Trace failures ",failures)
	scene.free()
	quit(failures)
