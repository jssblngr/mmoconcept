extends SceneTree

const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Amulet = preload("res://amulet.gd")
const Coal = preload("res://coal.gd")
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var b = scene.book
	var f = scene.fight
	var p = f.player
	b.collect("guard","Poise")
	check(not b.materials and not b.manage("Poise","train"),"Traveller refused")
	b.profession = "Fighter"
	b.collect("captain","Vanguard")
	b.collect("spring","Endurance")
	check(not b.materials,"prerequisite and wrong teacher")
	b.collect("guard","Footwork")
	b.collect("guard","Poise")
	b.collect("master","Fitness")
	b.collect("captain","Aim")
	# 0.40: five sets fit in the ledger (three before).
	b.collect("captain","Force")
	b.collect("captain","Endurance")
	check(not b.focus and b.materials.size()==5 and "Aim" in b.materials and "Endurance" not in b.materials,"capacity and no auto-study")
	b.manage("Force","remove")
	b.manage("Aim","remove")
	check(b.materials.size()==3,"back to the three the rest of this test expects")
	scene.open_bag(true)
	var panel = scene.windows.skills
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var aim := func(subject: String,verb: String):
		for rect in panel.controls:
			if panel.controls[rect]==[subject,verb]:
				click.position = rect.get_center()
				return
		check(false,"no button to %s %s" % [verb,subject])
	aim.call("Footwork","train")
	panel._gui_input(click)
	check(b.focus=="Footwork","ledger click")
	b.absorb(20)
	b.manage("Poise","train")
	check(b.lessons.Poise==0 and b.lessons.Footwork==20,"independent progress")
	b.absorb(40)
	b.manage("Footwork","train")
	check(b.lessons[b.focus]==20 and p.capacity>101.9 and p.capacity<102,"resume")
	if DisplayServer.get_name()!="headless":
		panel.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/ledger.png")
	check(b.materials.Fitness==7 and b.materials.Footwork==5,"teacher-specific sets")
	b.absorb(585)
	check(not b.focus and not b.reserve and b.completed("Footwork")==5 and not b.manage("Footwork","train"),"exhaustion and overflow")
	check(b.practice==640 and b.exhausted=="Footwork" and "Footwork" in f.events.back(),"named warning")
	var saved = JSON.parse_string(JSON.stringify(b.record()))
	check(b.archive.valid_ledger(saved),"exhausted material is valid")
	var resumed := Book.new()
	resumed.restore_record(saved)
	check(resumed.learn(f.FORMS.bristleback)==0 and resumed.absorb(10)==0 and resumed.practice==640 and not resumed.reserve,"no gains after restore")
	b.collect("guard","Footwork")
	check(b.completed("Footwork")==0 and not b.absorb(20),"renewal resets set only and requires activation")
	b.manage("Footwork","train")
	b.absorb(5)
	b.collect("guard","Footwork")
	check(b.lessons.Footwork==605 and b.materials.Footwork==10,"renew and no stacking")
	panel.queue_redraw()
	await process_frame
	aim.call("Footwork","remove")
	panel._gui_input(click)
	check("Footwork" in b.materials and panel.confirm=="Footwork","confirm before discarding")
	await process_frame
	aim.call("Footwork","remove")
	panel._gui_input(click)
	b.collect("guard","Footwork")
	check(b.lessons.Footwork==600 and not b.focus and b.reserve==0 and p.recovery>15.5,"only partial rank lost")
	b.manage("Fitness","train")
	b.absorb(840)
	b.collect("captain","Vanguard")
	check("Vanguard" not in b.materials and b.completed("Fitness")==6,"six lessons insufficient")
	b.absorb(280)
	b.collect("master","Fitness")
	check(not b.manage("Fitness","train") and p.dodge>0 and p.bonus_hit>0 and p.miss<.08,"Fitness cap and benefits")
	b.manage("Fitness","remove")
	b.collect("captain","Vanguard")
	check(b.manage("Vanguard","train"),"permanent unlock")
	# The available prey must support both sets without synthetic awards.
	# Since 0.39 creatures stop teaching as standing grows, so the novice
	# climbs a ladder: each kill is the weakest creature that still teaches
	# its full amount (the strongest if none does).
	var novice := Book.new()
	novice.profession = "Fighter"
	var ladder := {}
	for pair in [["master","Fitness"],["captain","Vanguard"]]:
		novice.collect(pair[0],pair[1])
		check(novice.manage(pair[1],"train"),"start "+pair[1])
		for i in 400:
			var prey := weakest_teacher(novice,f.FORMS)
			ladder[prey.kind] = true
			novice.learn(prey)
			if not novice.focus:
				break
		check(novice.exhausted==pair[1],"reachable on the region's creatures "+pair[1])
	check(ladder.size()>=4 and ladder.has("rat"),"the ladder climbs through several kinds")
	var h := Book.new()
	h.bind(Encounter.new())
	h.profession = "Healer"
	h.collect("hospice","Stewardship")
	h.manage("Stewardship","train")
	h.absorb(40)
	var q = h.fight.player
	check(absf(q.spirit_max-101.223)<.001 and q.spirit_rate>Training.SPIRIT.returns and q.ally_rate>Training.MENDING.first and q.vitality>100.4 and q.self_speed==1,"balanced care")
	h.collect("master","Renewal")
	h.manage("Renewal","train")
	h.absorb(41)
	q.health = 0
	h.fight.care.advance(q,60)
	check(q.health==0,"no passive raising")
	q.health = 50
	h.fight.care.advance(q,60)
	check(is_equal_approx(q.health,51.2) and q.spirit==q.spirit_max,"slow recovery")
	h.file = "user://ledger-%d.json"%Time.get_ticks_usec()
	var copy := Book.new()
	copy.bind(Encounter.new())
	check(h.save() and copy.restore(h.file) and copy.materials==h.materials and copy.lessons==h.lessons and copy.focus==h.focus and copy.fight.player.spirit>100,"ledger round trip")
	h.collect("hospice","Solace")
	h.manage("Solace","train")
	h.absorb(40)
	var before: float = q.health
	h.fight.care.mend_self(h.fight,1.0)
	check(absf(q.health-before-4.1191)<.001,"trained self care")
	p.health = 50
	h.fight.care.transfer(h.fight,f,1.0)
	check(absf(p.health-50-2-.0367)<.001,"trained contact healing")
	var d = JSON.parse_string(FileAccess.get_file_as_string(h.file))
	var old = d.duplicate(true)
	old.version = 6.0
	preload("res://tests/places.gd").before_hands(old)
	old.erase("starts")
	old.erase("exhausted")
	old.materials = {"Renewal":2.0,"Stewardship":2.0}
	var migrated := Book.new()
	migrated.restore_record(old)
	check(migrated.completed("Renewal")==1 and migrated.materials.Renewal==7 and migrated.lessons.Renewal==41,"expand old set without losing progress")
	d.materials.Renewal = 99.0
	check(not h.archive.valid(d,h.ITEMS,h.LESSONS),"reject counterfeit material")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(h.file))
	for skill in ["Reach","Surge","Challenge","Pathfinding","Fury","Renewal"]:
		var end := Training.cap(skill)
		check(Training.remaining(skill,{skill:Training.threshold(end)})==0,"master "+skill)
	check(Training.remaining("Renewal",{"Renewal":Training.threshold(24),"Tidewalking":400})==0,"blended ceiling")
	var legacy := Book.new()
	legacy.bind(Encounter.new())
	legacy.file = "user://old-way.json"
	legacy.lessons.Pathfinding = 133
	legacy.practice = 133
	legacy.materials.Pathfinding = 4
	legacy.starts.Pathfinding = 2
	legacy.focus = "Pathfinding"
	var newer := Book.new()
	newer.bind(Encounter.new())
	check(legacy.save() and newer.restore(legacy.file) and newer.reserve==13 and not newer.focus and newer.save(),"old unfinished set refunded once")
	for slot in b.worn:
		b.worn[slot] = ""
	for item in Book.ITEMS:
		b.bag[item] = 1
	panel.close()
	panel = scene.panel
	panel.open("satchel")
	panel.selected = b.bag.keys()[0]
	panel.refresh(b)
	var seen := {}
	for page in panel.page_count():
		await process_frame
		for slot in panel.slots.values():
			if slot[0]:
				seen[slot[0]] = true
		click.position = panel.TURN.get_center()
		panel._gui_input(click)
	check(seen.has_all(Book.ITEMS.keys()),"all possessions selectable")
	panel.hide()
	scene.talk.begin("factor",b)
	seen.clear()
	for page in ceili(Book.PRICES.size()/2.0):
		await process_frame
		for rect in scene.talk.choices:
			var key = scene.talk.choices[rect]
			seen[key] = true
			if key=="next_goods":
				click.position = rect.get_center()
		scene.talk._gui_input(click)
	check(seen.has_all(Book.PRICES.keys()) and b.bag.size()==Book.ITEMS.size(),"browse every sale without selling")
	rested()
	run_out(f)
	crammed()
	asked(scene)
	print("Training failures ",failures)
	quit(failures)

func weakest_teacher(book,forms: Dictionary) -> Dictionary:
	var best := {}
	var strongest := {}
	for id in forms:
		var form: Dictionary = forms[id]
		if not strongest or form.lesson>strongest.lesson:
			strongest = form
		if Training.teaching(book.standing(),form.lesson)>=1.0 and (not best or form.lesson<best.lesson):
			best = form
	return best if best else strongest

# A Healer who signs out with all their Spirit can always sign in again,
# whatever they have trained. For some ranks the number read back is a hair
# more than the most they can have, and 0.62 refused those travellers.
func rested():
	var shut := []
	var scene := Encounter.new()
	for n in 121:
		var h := Book.new()
		h.bind(scene)
		h.profession = "Healer"
		h.stone = true
		h.lessons["Stewardship"] = Training.threshold(n)
		h.lessons["Wellspring"] = Training.threshold(n/3)
		h.practice = h.lessons.Stewardship+h.lessons.Wellspring
		h.apply_training()
		h.fight.player.spirit = h.fight.player.spirit_max
		h.file = "user://rested.json"
		check(h.save(),"saved")
		var full: float = scene.player.spirit_max
		var again := Book.new()
		again.bind(scene)
		if not again.restore(h.file) or again.practice!=h.practice or absf(scene.player.spirit-full)>1e-6 or scene.player.spirit>scene.player.spirit_max:
			shut.append(n)
		for ending in ["",".bak",".new"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://rested.json"+ending))
	check(shut.is_empty(),"every rested Healer comes back as they were, not %s" % [shut])

# Whether they can sign out and in again as they are, with nothing lost.
func kept(book) -> bool:
	return book.archive.valid_ledger(JSON.parse_string(JSON.stringify(book.record())))

# Solo's S key (wardrobe.gd cram): lessons for the asking, in any skill there is,
# past the end of a set and up to a cap, and always a traveller who can be saved.
# What the log says when a set runs out, and when something is lost for it (0.119): what ran
# out, who has more, and whether anything else in the ledger could be trained.
func run_out(f):
	var b := Book.new()
	b.fight = f
	b.worn.erase(Amulet.NECK)
	b.profession = "Fighter"
	var said := func() -> String: return f.events.back()
	b.collect("guard","Poise")
	b.manage("Poise","train")
	b.absorb(Training.threshold(5)+30)
	check(b.exhausted=="Poise" and said.call()=="You’ve run out of Poise training materials. Return to Kest for more, or learn something from somebody else.","the log says so: "+said.call())
	var before: int = b.practice
	check(b.absorb(10)==0 and b.practice==before,"what is learned then is lost")
	check(said.call()=="Experience lost: you have no Poise training materials left. Return to Kest for more, or learn something from somebody else.","and it says that too: "+said.call())
	b.collect("captain","Force")
	b.absorb(10)
	check(said.call().ends_with("Return to Kest for more, or train something else in your ledger (L)."),"with something else in the ledger: "+said.call())
	f.log_event("-")
	b.absorb(0)
	check(said.call()=="-","nothing to learn is nothing lost")
	b.manage("Force","train")
	check(b.absorb(10)==10 and not "lost" in said.call(),"and that one goes on")
	# The last of it.
	var m := Book.new()
	m.fight = f
	m.worn.erase(Amulet.NECK)
	m.profession = "Fighter"
	m.lessons.Fitness = Training.threshold(Training.FITNESS_CAP-1)
	m.practice = m.lessons.Fitness
	m.collect("master","Fitness")
	m.manage("Fitness","train")
	m.absorb(Training.threshold(Training.FITNESS_CAP))
	check(m.exhausted=="Fitness" and said.call()=="You’ve run out of Fitness training materials. There is no more of it to learn. Get materials for something else.","nobody is sent back for what isn’t there: "+said.call())
	m.collect("guard","Poise")
	m.absorb(10)
	check(said.call().ends_with("There is no more of it to learn. Train something else in your ledger (L)."),"but to the ledger: "+said.call())
	for line in f.events:
		check(not "{" in line and not "<" in line,"every word is filled in: "+line)
	# The amulet loses nothing, and says so.
	m.worn[Amulet.NECK] = Amulet.ITEM
	m.early = 25
	m.materials.erase("Poise")
	before = m.practice
	check(m.absorb(10)>0 and m.practice>before and not "lost" in said.call(),"with the amulet it is saved: "+said.call())

func crammed():
	for role in ["Fighter","Healer"]:
		for id in Training.COURSES:
			for skill in Training.COURSES[id].skills:
				if Training.teacher(role,skill)!=id:
					continue
				var b := Book.new()
				b.bind(Encounter.new())
				b.profession = role
				# Nobody has to forget anything here: they know only what they are taught. A
				# Fighter needs an ember for a Healers' teacher (tests/turning.gd).
				if b.barehanded(id):
					check(not b.collect(id,skill) in ["",null] and skill not in b.materials,"%s gives a Fighter without an ember nothing" % id)
					b.visits.append(Coal.LIT)
				if skill=="Vanguard":
					b.lessons["Fitness"] = Training.threshold(Training.FITNESS_CAP)
					b.practice = b.lessons.Fitness
				b.collect(id,skill)
				check(b.manage(skill,"train"),"start "+skill)
				b.absorb(7)
				var most := Training.cap(skill)
				b.cram(1)
				check(b.level(skill)==1 and kept(b),"one lesson in "+skill)
				b.cram(10)
				check(b.level(skill)==(mini(11,most) if most else 11) and kept(b),"ten more in %s, not %d" % [skill,b.level(skill)])
				for i in 5:
					b.cram(10)
				check(b.level(skill)==(mini(61,most) if most else 61) and kept(b),"and on, in %s, not %d" % [skill,b.level(skill)])
				if most:
					check(not b.focus and b.reserve>0,"past the cap of %s it is saved" % skill)
				else:
					check(b.focus==skill and not b.reserve and b.ledger_rows()[0][2]<4,"%s goes on by itself" % skill)
					var had: int = b.lessons[skill]
					b.absorb(20)
					check(b.lessons[skill]==had+20 and kept(b),"and creatures still teach "+skill)
	# A set spent the usual way goes on too, and what was saved is not lost.
	var spent := Book.new()
	spent.bind(Encounter.new())
	spent.profession = "Fighter"
	spent.cram(10)
	check(spent.reserve==2200 and spent.ranks()==0 and kept(spent),"nothing in training: saved")
	spent.collect("guard","Poise")
	spent.manage("Poise","train")
	check(spent.level("Poise")==5 and spent.exhausted=="Poise" and spent.reserve==1600,"a set takes what it holds")
	spent.cram(1)
	check(spent.level("Poise")>=6 and spent.practice==spent.lessons.Poise+spent.reserve and kept(spent),"a spent set goes on")

# The key itself. Online it does nothing: the server would never be asked.
func asked(scene):
	var b := Book.new()
	b.bind(scene.fight)
	b.profession = "Fighter"
	scene.book = b
	b.collect("guard","Poise")
	b.manage("Poise","train")
	scene.dev.use("lesson")
	check(b.level("Poise")==1 and "Poise 1" in scene.fight.events.back(),"the panel teaches a lesson and says so")
	scene.dev.use("lessons")
	check(b.level("Poise")==11 and scene.fight.player.capacity>100,"or ten, and they count at once")
	scene.fight.player.health = 0
	scene.dev.use("lessons")
	check(b.level("Poise")==11,"not for the fallen")
	scene.fight.player.health = 50
	scene.net = RefCounted.new()
	scene.cram(1)
	check(b.level("Poise")==11,"nor online")
	scene.net = null
