extends SceneTree

# Chum, who fishes, and the errand to see him (0.64):
#   godot --headless -s tests/mayor.gd
const Residents = preload("res://residents.gd")
const Services = preload("res://services.gd")
const Folk = preload("res://folk.gd")
const Voices = preload("res://voices.gd")
const Content = preload("res://content.gd")
const Plan = preload("res://voyage/plan.gd")
const DT := 1/60.0
var checks := 0
var failures := 0

func check(ok: bool,label: String):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label)

func _initialize():
	go()

func go():
	await process_frame
	var scene = load("res://coast.tscn").instantiate()
	scene.set_physics_process(false)
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	his_day(scene)
	his_line(scene)
	the_errand(scene)
	off_the_boat(scene)
	what_he_says()
	print("Mayor: ",checks," checks, failures ",failures)
	scene.queue_free()
	await process_frame
	quit(1 if failures else 0)

func his_day(scene):
	var folk = scene.folk
	var chum: Dictionary = Residents.PEOPLE.chum
	var keg: Dictionary = Folk.ROUTINES.spots["mayor’s keg"]
	check(scene.motion.clear_spot(chum.home,0) and scene.motion.map.building_at(chum.home)!=null,"he lives in the mayor's house")
	check(scene.motion.clear_spot(keg.at,0),"there is room for a keg on the pier")
	check(scene.motion.map.kind_at(keg.face)==scene.motion.map.Ground.WATER and not scene.motion.clear_spot(keg.face,0),"his float lies on water")
	for hour in [7.0,12.0,19.5]:
		folk.start(hour)
		check(chum.place.distance_to(keg.at)<.1 and Folk.manner(chum.place).get("manner","")=="line","at %.1f he is fishing" % hour)
	folk.start(23.0)
	check(chum.place.distance_to(chum.home)<.1,"at night he is at home")
	# And on his own feet from the one to the other, watched all the way.
	folk.clock = null
	folk.start(5.4)
	check(chum.place.distance_to(chum.home)<.1,"early he is still in bed")
	var near: Vector2 = Vector2(1360,3950)
	var steps := 0
	# First to the coach, which nobody has asked him to send off (coach.gd).
	var coach: Dictionary = Folk.ROUTINES.spots["by the coach"]
	while chum.place.distance_to(coach.at)>.1 and steps<60*420:
		folk.step(DT,6.0,[near],{})
		steps += 1
	check(chum.place.distance_to(coach.at)<.1,"he is up to see the coach leave (%d s)" % (steps*DT))
	steps = 0
	while chum.place.distance_to(keg.at)>.1 and steps<60*420:
		folk.step(DT,7.1,[near],{})
		steps += 1
	check(chum.place.distance_to(keg.at)<.1,"and then goes down the pier (%d s)" % (steps*DT))
	folk.home()

func his_line(scene):
	var folk = scene.folk
	folk.start(12.0)
	var chum: Dictionary = Residents.PEOPLE.chum
	var actor = scene.neighbors.somebody("chum")
	var beside: Vector2 = chum.place+Vector2(1.4,-1.0)
	for i in 240:
		scene.neighbors.animate(beside,DT)
	check(actor.visible and actor.acting!=null and actor.acting.get("keg")!=null,"he sits and fishes")
	var act = actor.acting
	check(act.keg.visible and act.line.visible and act.float_.visible,"keg, line and float are there")
	var face: Vector2 = Folk.ROUTINES.spots["mayor’s keg"].face
	check(Vector2(act.float_.global_position.x,-act.float_.global_position.z).distance_to(face)<.4,"the float lies where he looks")
	var out: Vector2 = chum.place.direction_to(face)
	check(Vector2(-sin(actor.rotation.y),cos(actor.rotation.y)).dot(out)>.98,"and he looks there, whoever stands beside him")
	var hips: float = actor.skeleton.get_bone_pose_position(actor.skeleton.find_bone("Hips")).y
	check(hips<.6,"he sits (%.2f m)" % hips)
	var tip: Vector3 = act.tip.global_position
	check(tip.y>actor.global_position.y+.3 and Vector2(tip.x,-tip.z).distance_to(face)<chum.place.distance_to(face)-1.2,"the rod is out over the water (%s)" % tip)
	# Off home: he gets up, and nothing is left behind on the pier.
	folk.start(23.0)
	Residents.put("chum",Folk.ROUTINES.spots["mayor’s keg"].at+Vector2(1.0,-1.0))
	for i in 240:
		scene.neighbors.animate(chum.place+Vector2(1,0),DT)
	check(actor.acting==null and actor.tool==null,"on his feet he has put it all away")
	folk.home()

func the_errand(scene):
	var book = scene.book
	book.visits.clear()
	check(Services.greet(book,"chum",{}).message==Residents.PEOPLE.chum.hello,"whoever wasn't sent disturbs him")
	book.visits.clear()
	check("mayor" in Services.greet(book,"quay",{}).message,"Tarn sends whoever is new to the mayor")
	check("quay" in book.visits,"and has met them")
	check(Services.greet(book,"quay",{}).message!=Content.hint("mayor_approved"),"he doesn't ask about it before they have been")
	check(Services.greet(book,"chum",{}).message==Content.hint("mayor_found"),"found, and approved")
	check(Services.greet(book,"chum",{}).message!=Content.hint("mayor_found"),"once")
	check(Content.hint("mayor_approved") in Services.greet(book,"quay",{}).message,"Tarn asks how it went")
	check(not Content.hint("mayor_approved") in Services.greet(book,"quay",{}).message,"once")
	var answer: Dictionary = Residents.PEOPLE.quay.topics
	check(answer.has("Where do I find the mayor?") and not "pier" in answer["Where do I find the mayor?"] and not "Chum" in answer["Where do I find the mayor?"],"and gives no details")

func off_the_boat(scene):
	var folk = scene.folk
	var off := []      # how far off Tarn was when he said it
	var heard := func(seconds: float,hour: float,people: Array) -> Array:
		var lines := []
		for i in int(seconds/DT):
			folk.step(DT,hour,people,{})
			if folk.said.any(func(l): return l[1]==Content.hint("mayor_first")):
				off.append(Residents.PEOPLE.quay.place.distance_to(Plan.ASHORE))
			lines.append_array(folk.said)
			folk.said.clear()
		return lines
	for where in ["pier end","pier middle","pier foot"]:
		folk.start(12.0)
		folk.lives.quay.spot = where
		folk.settle(folk.lives.quay,folk.spots[where].at,Vector2.DOWN)
		folk.welcome()
		off.clear()
		var lines: Array = heard.call(50.0,12.0,[Plan.ASHORE])
		check(lines.any(func(l): return l==["quay",Content.hint("mayor_first")]),"from the %s he comes and says it" % where)
		check(off and off[0]<Folk.GREETS+.5,"within hearing (%s)" % [off])
		check(lines.filter(func(l): return l[1]==Content.hint("mayor_first")).size()==1,"once")
	# In the tavern of an evening he leaves them be.
	folk.start(21.0)
	folk.welcome()
	check(folk.greeting<=0,"nobody is called out of the tavern")
	folk.home()
	folk.welcome()
	check(folk.greeting<=0,"nor in a world that stands still")

func what_he_says():
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var said := {}
	for i in 400:
		var line := Voices.aside("chum",{"hour":12.0},[],rng)
		said[line] = true
	check(said.size()>=10 and "The mayor isn’t in. Try the pier." in said,"he has %d things to say to his float" % said.size())
	check(not "Office hours are over." in said,"and others for the night")
	# Nobody says who his father was, why Sella feeds them, or who gets the toll.
	check(Residents.PEOPLE.tollkeeper.topics["Where does the toll go?"]=="It goes to the mayor." and Residents.PEOPLE.tollkeeper.topics["Have you met the mayor?"]=="No.","Tolliver has not met him")
