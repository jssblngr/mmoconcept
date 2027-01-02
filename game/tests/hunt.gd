extends SceneTree

const Wardrobe = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Places = preload("res://tests/places.gd")
const Training = preload("res://training.gd")
const DT := 1.0/60
var scene
var failures := 0
var elapsed := 0

func check(ok: bool,label: String):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	run.call_deferred()

func tick(direction: Vector2):
	var p: Vector2 = scene.motion.point
	scene.fight.step(direction,true,DT)
	scene.recover(DT)
	scene.present(scene.motion.point-p,DT)
	elapsed += 1

# The old town's walks were a few metres in a straight line. In the west
# region the same walks follow the streets (tests/places.gd route), each
# straight leg with the old five-second allowance or the time it needs at
# top speed with half again to spare, whichever is longer.
func walk(goal: Vector2):
	var legs := Places.route(scene.motion,scene.motion.point,goal)
	if legs.is_empty():
		check(false,"route to "+str(goal)+" from "+str(scene.motion.point))
		return
	for leg in legs:
		var budget := maxi(300,int(scene.motion.point.distance_to(leg)/6.5*60*1.5))
		for i in budget+1:
			if scene.motion.point.distance_to(leg)<.27:
				break
			if i==budget:
				check(false,"reach "+str(goal)+" from "+str(scene.motion.point))
				return
			tick(scene.motion.point.direction_to(leg))
	scene.stop()

# The rats of the yard nearest the font, as the old town's five were.
func yard(fight) -> Array:
	var rats: Array = fight.actors.filter(func(s): return s.definition==Encounter.FORMS.rat)
	rats.sort_custom(func(a,b): return a.habitat.distance_to(scene.motion.START)<b.habitat.distance_to(scene.motion.START))
	return rats.filter(func(s): return s.habitat.distance_to(rats[0].habitat)<6)

# Open ground beside the den of the bristleback nearest the font, as (50,36)
# was beside the old town's first spider.
func roadside(fight) -> Vector2:
	return scene.motion.resume(Places.first_beast(fight).home+Vector2(-3.6,0))

func hunt(s):
	for i in 800:
		tick(scene.motion.point.direction_to(s.point))
		if s.health==0:
			scene.interact()
			return
	check(false,"hunt "+s.definition.name)

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var fight = scene.fight
	var book = scene.book
	check(book.file=="","tests isolated from character save")
	var path := "user://test-hunt-%s.json"%Time.get_ticks_usec()
	book.file = path
	fight.rng.seed = 123
	book.rolls.seed = 23
	# The old map's 881 code-built obstacles and 54 walls are gone: every solid
	# thing now comes from the baked tiles.
	check(scene.motion.obstacles.is_empty() and scene.motion.walls.is_empty() and (scene.motion.map.circles.size()>1000 or scene.motion.indexed_chunks.size()>0),"terrain collision count")
	var rats := yard(fight)
	var outfit = scene.hero.skeleton.get_node("Outfit")
	var original = outfit.mesh
	check(not book.change("tide",false),"cannot equip an absent cape")
	check(not book.change("grain",true),"cannot wear food")
	for i in 140:
		tick(Vector2.ZERO)
	check(fight.player.health==100 and not rats[0].alert,"start safe")
	# Since 0.39 a creature this far from every traveller sleeps (the yard is
	# about 96 m from the font): it keeps its place until someone comes near.
	check(rats[0].asleep and rats[0].point==rats[0].den,"a yard out of sight sleeps")
	walk(rats[0].home)
	check(not rats[0].asleep and rats[0].point!=rats[0].den,"rat forages")
	for rat in rats:
		hunt(rat)
	print("Yard cleared at ",elapsed*DT," health ",fight.player.health," practice ",book.practice)
	check(book.bag.get("grain",0)<5 and not book.bag.has("tide"),"scarce forage")
	book.glints = 11
	check(not book.trade("loom","tide") and book.glints==11,"nobody sells a cape")
	book.add("tide")
	scene.panel.selected = "tide"
	scene.refresh()
	check(book.practice>0 and fight.player.health>0,"survive and learn")
	check(fight.player.health==100,"foraging rats do not bite")
	fight.player.health = 87 # Exercise field and font recovery independently.
	for i in 60:
		tick(Vector2.ZERO)
	check(not scene.creatures.has(rats[-1].place),"death completes")
	scene.open_bag()
	check(scene.panel.position.x>0 and scene.panel.position.y>0,"satchel inside viewport")
	check(scene.action.position.y>0,"context prompt inside viewport")
	check(scene.panel.selected=="tide" and not scene.panel.worn,"new wearable selected")
	var click := InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=scene.panel.ACTION.get_center()
	# The buttons are those last drawn.
	await process_frame
	scene.panel._gui_input(click)
	check(book.worn.Mantle=="tide" and not book.bag.has("ember"),"panel swaps mantles")
	for figure in [scene.hero,scene.panel.actor]:
		check(figure.skeleton.get_node("Outfit").mesh!=original and "Tide" in figure.wearing,"a cape put on shows")
	await process_frame
	scene.panel._gui_input(click)
	check(book.worn.Mantle=="" and book.bag.has("tide"),"unequip to tunic")
	await process_frame
	scene.panel._gui_input(click)
	scene.open_bag()
	var wounded: float = fight.player.health
	scene.interact()
	tick(Vector2.ZERO)
	check(fight.player.health==wounded,"no field healing")
	walk(scene.motion.START)
	scene.interact()
	check(scene.tending,"font starts")
	scene.following=true
	tick(Vector2.RIGHT)
	check(not scene.tending,"leaving breaks recovery")
	scene.stop()
	scene.interact()
	for i in 1600:
		tick(Vector2.ZERO)
	check(fight.player.health==100 and fight.player.balance==100,"recover at font")
	for rat in rats:
		check(rat.health==1 and not rat.alert,"rat repopulation")
	walk(roadside(fight))
	hunt(Places.first_beast(fight))
	print("Spider down at ",elapsed*DT," health ",fight.player.health," practice ",book.practice)
	check(book.trade("factor","crown") and book.change("crown",false),"buy circlet")
	scene.equip()
	check(book.worn.Head=="crown","circlet worn")
	var restored := Wardrobe.new()
	check(restored.restore(path) and restored.worn==book.worn and restored.bag==book.bag and restored.practice==book.practice,"save round trip")
	walk(roadside(fight))
	walk(scene.motion.START)
	scene.interact()
	for i in 2800:
		tick(Vector2.ZERO)
	check(Places.first_beast(fight).health==5 and fight.player.health==100,"return and repeat")
	fight.player.health=0
	scene.go_to_ground()
	check(fight.player.health==25 and scene.motion.point.distance_to(preload("res://earth.gd").lap(preload("res://earth.gd").STATUES[0]))<1.5,"wounded return")
	scene.reward(Encounter.FORMS.rat,scene.motion.point)
	scene.reset(false)
	check(scene.book.worn.Head=="crown" and scene.bundles.is_empty(),"encounter reset")
	scene.reset(true)
	check(restored.restore(path) and restored.practice==0 and restored.bag=={"torch":3} and restored.worn.Mantle=="","full reset")
	scene.reward(Encounter.FORMS.rat,scene.motion.point)
	scene.reward(Encounter.FORMS.rat,scene.motion.point)
	scene.collect()
	check(not scene.book.bag.has("tide"),"no rat cape")
	scene.reward({"name":"fixture","xp":1,"lesson":99.0,"drops":{"silk":1.0}},scene.motion.point)
	check(not scene.bundles.is_empty(),"fixture drops silk")
	scene.update_actions(91)
	check(scene.bundles.is_empty() and not scene.book.bag.has("silk"),"expired drops")
	# Since 0.39 rats stop teaching once standing is fade_over beyond their
	# lesson level; savings worth a few ranks in many skills are enough.
	restored.reserve = 8*Training.threshold(5)
	check(restored.learn(Encounter.FORMS.rat)==0 and restored.learn(Encounter.FORMS.bristleback)>0,"outgrow rats")
	var bad := FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("{}")
	bad.close()
	check(restored.restore(path),"recover previous save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".bak"))
	check(not restored.restore(path),"reject damaged save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	scene.book.file = ""
	print("Hunt checks, failures = ",failures)
	quit(failures)
