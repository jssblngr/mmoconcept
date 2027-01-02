extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
var failures := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	# Beside Sella, as (48,22) was on the old map.
	var beside: Vector2 = scene.Residents.PEOPLE.care.place+Vector2(1.45,-.7)
	root.add_child(scene)
	scene.set_physics_process(false)
	var w = World.new(scene.motion)
	for role in ["Healer","Fighter"]:
		w.join(role,w.people.size()+2)
		var g = w.people[role]
		var b = g.book
		var f = g.fight
		# Sella makes Healers and Varn Fighters (0.48).
		var who := "care" if role=="Healer" else "hollow"
		var near: Vector2 = beside if role=="Healer" else scene.Residents.PEOPLE.hollow.place+Vector2(-1.25,0)
		f.motion.point = near
		w.action(g,1,"meet",who,"")
		w.action(g,2,"answer",who,role)
		w.action(g,3,"answer",who,"pledge "+role)
		check(b.profession=="Traveller" and not b.stone,"early refusal")
		b.learn(f.FORMS.rat)
		b.collect("master","Renewal")
		b.manage("Renewal","train")
		if role=="Fighter":
			# Varn asks for some training first; teachers.gd tests how much.
			b.lessons.Endurance = b.Training.threshold(int(b.Training.CHAMPION.ranks))
			b.practice += b.lessons.Endurance
		w.action(g,4,"answer",who,"pledge "+role)
		check(b.profession=="Traveller","no review")
		w.action(g,5,"answer",who,role)
		w.action(g,6,"answer",who,"later")
		w.action(g,7,"answer",who,"pledge "+role)
		check(b.profession=="Traveller","postpone")
		if role=="Healer":
			# Test the pledge step with a harvested stone. The cooperative
			# route and pickup are exercised end to end by moonstone.gd.
			b.visits.append(b.RAW_STONE)
		w.action(g,8,"answer",who,role)
		f.motion.point = Places.OPEN
		w.step()
		f.motion.point = near
		w.action(g,9,"answer",who,"pledge "+role)
		check(b.profession=="Traveller","stale review")
		w.action(g,10,"meet",who,"")
		w.action(g,11,"answer",who,role)
		w.action(g,11,"answer",who,"pledge "+role)
		check(b.profession=="Traveller","stale request")
		w.action(g,12,"answer",who,"pledge "+role)
		w.action(g,13,"answer",who,"Healer")
		w.action(g,14,"answer",who,"pledge Healer")
		b.collect("master","Fitness")
		b.manage("Fitness","train")
		check(b.profession==role and b.stone==(role=="Healer") and b.lessons.Renewal==12,"permanent")
		w.leave(role)
		w.join(role,7)
		check(w.people[role].book.profession==role,"rejoin")
	var fighter = w.people.Fighter.fight.player
	var healer = w.people.Healer.fight.player
	check(fighter.recovery>healer.recovery and fighter.swing_cost<healer.swing_cost,"sustain")
	w.people.Healer.book.lessons.Mending = 202000
	w.people.Healer.book.apply_training()
	check(is_equal_approx(healer.swing_cost,34),"growing tradeoff")
	# Solo, including full v2 ledger and real Sella collision.
	var b = scene.book
	var f = scene.fight
	b.file = "user://legacy.json"
	b.visits = ["master"]
	b.glints = 9
	b.add("fern")
	b.profession = "Fighter"
	b.collect("guard","Poise")
	b.manage("Poise","train")
	b.learn(f.FORMS.rat)
	f.motion.point = beside
	f.player.health = 41
	b.save()
	var d = b.record()
	d.version = 2
	d.worn = {"Mantle":"ember","Head":""}
	Places.before_hands(d)
	d.erase("hood")
	for key in ["profession","stone"]:
		d.erase(key)
	for key in ["spirit","pulse","quiet","blow"]:
		d.state.erase(key)
	FileAccess.open(b.file,FileAccess.WRITE).store_string(JSON.stringify(d))
	scene.book = scene.Wardrobe.new()
	b = scene.book
	b.bind(f)
	check(b.restore("user://legacy.json") and b.profession=="Traveller" and b.visits==["master"] and b.glints==9 and b.bag.fern==1 and b.lessons.Poise==12 and f.player.health==41 and f.motion.point==scene.motion.START,"migrate v2")
	# The old position belonged to the retired map, so the traveller woke at
	# the font; walk back to Sella's side for the practice that follows.
	f.motion.point = beside
	scene.converse("care")
	scene.respond("Healer")
	scene.respond("pledge Healer")
	check(b.profession=="Traveller" and not b.stone,"cannot skip the expedition")
	b.visits.append(b.RAW_STONE)
	scene.respond("Healer")
	scene.respond("pledge Healer")
	scene.respond("practice")
	for i in 430:
		var heading = scene.motion.point.direction_to(scene.Residents.PEOPLE.care.place)
		f.step(heading,true,w.DT)
		f.care.press(b,heading,true,[f.care.practice_patient],w.DT)
	check(f.care.practice_patient.player.health==100 and is_equal_approx(f.player.health,39.8),"practice")
	for i in 55:
		f.step(Vector2.ZERO,false,w.DT)
	scene.present(Vector2.ZERO,1./60)
	scene.bar.use(scene.bar.key_of("mend")-1)
	for i in 60:
		scene._physics_process(w.DT)
	check(is_equal_approx(f.player.health,43.8) and is_equal_approx(f.player.spirit,60.8),"self-care from the bar")
	scene.bar.use(scene.bar.key_of("mend")-1)
	scene._physics_process(w.DT)
	check(not f.care.self_active and is_equal_approx(f.player.health,43.8),"stop mending")
	scene.persist()
	var restored = scene.Wardrobe.new()
	restored.bind(scene.Encounter.new())
	check(restored.restore(b.file) and restored.profession=="Healer" and restored.stone and is_equal_approx(restored.fight.player.health,43.8) and is_equal_approx(restored.fight.player.spirit,60.8),"solo reopen")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(b.file))
	for value in [-1,101,"100",null]:
		saved.state.spirit = value
		check(not b.archive.valid(saved,b.ITEMS,b.LESSONS),"invalid Spirit")
	saved.state.spirit = 50.0
	saved.profession = "Fighter"
	check(not b.archive.valid(saved,b.ITEMS,b.LESSONS),"invalid stone")
	scene.toggle_stone()
	scene.reset(false)
	check(b.profession=="Healer" and not b.stone,"ordinary restart")
	print("Identity failures ",failures)
	quit(failures)
