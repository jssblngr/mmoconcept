# The passage from the mainland (0.58), played through from the bunk to the
# pier on the real coast scene: every door on foot, every choice, five rats with
# the dagger, the sleep, the review and the gangway. Then the parts that must
# not trust anybody: what a save or a client may claim.
# Solo saves go to user://, so run it with its own XDG_DATA_HOME.
extends SceneTree

const DT := 1.0/60
const Wardrobe = preload("res://wardrobe.gd")
const Plan = preload("res://voyage/plan.gd")
const World = preload("res://world.gd")
const Painted = preload("res://painted.gd")
const Voyage = preload("res://voyage/voyage.gd")
const Guise = preload("res://guise.gd")
const Ship = preload("res://voyage/ship.gd")
const Clock = preload("res://clock.gd")
const Soundscape = preload("res://audio/soundscape.gd")
# Through each door, aboard.
const LOBBY := Vector2(0,-10.4)
const OUT := {"cabin": [Vector2(-3.0,-13.2),Vector2(-3.0,-11.1)],"men": [Vector2(.6,-13.2),Vector2(.6,-11.1)],"women": [Vector2(3.8,-13.2),Vector2(3.8,-11.1)]}
const CLOSET := Vector2(-4.9,-13.8)
const HALL := Vector2(-1.6,4.2)
const SHOP := Vector2(2.4,6.4)
const WHEEL := Vector2(1.3,-14.6)
# From the barber's door to the head of the way down, and to the way up.
const FORWARD := [Vector2(-.6,10.0),Vector2(.85,12.8),Vector2(1.0,16.4),Vector2(2.65,16.3)]
const HOLD := Vector2(2.65,9.6)
var failures := 0
var scene
var v
var ears     # what is heard, which headless runs otherwise go without

func _initialize():
	run.call_deferred()

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	plans()
	hours()
	claims()
	served()
	await solo()
	print("Voyage checks, failures = ",failures)
	quit(1 if failures else 0)

# ---------------------------------------------------------------- the ship

func plans():
	# Nobody below sees the water, and it opens as they climb out into it.
	for storey in [Plan.HOLD,Plan.BELOW]:
		check(Ship.shut(storey,Plan.DECK)==1.0,"shut in on floor %d" % storey)
	check(Ship.shut(Plan.ABOVE,Plan.DECK)==0.0 and Ship.shut(Plan.ABOVE,Plan.DECK+Plan.POOP)==0.0,"open on deck")
	check(Ship.shut(Plan.ABOVE,Plan.DECK-Plan.RISE*.5)==1.0,"still shut half way up")
	# Where the room gives way to the deck neither can be seen, so there is no flash.
	for from in [Plan.BILGE,Plan.LOWER]:
		check(Ship.dip(from+Plan.RISE*.49)==1.0 and Ship.dip(from+Plan.RISE*.51)==1.0,"dark on both sides of the change")
	for level in [Plan.BILGE,Plan.LOWER,Plan.DECK,Plan.DECK+Plan.POOP]:
		check(Ship.dip(level)==0.0,"and on no floor")
	# Nobody aboard can know what hour it will be ashore (creator).
	for line in lines(Voyage.Content.data("voyage")):
		for word in ["islands by","before dark","by dark","by morning","by noon","tonight","tomorrow","by nightfall","before night","by sundown"]:
			check(not word in line.to_lower(),"a promise nobody can keep: "+line)
	var plan := Plan.new()
	var saw := {}
	for stage in Voyage.RESUME.size():
		saw[plan.room(plan.place(Voyage.RESUME[stage]),Plan.BELOW)] = true
	check(saw.has("cabin") and saw.has("lobby"),"she is woken in a cabin")
	check(Voyage.SHUT.size()==Wardrobe.STAGES.size() and Voyage.HOURS.size()==Wardrobe.STAGES.size() and Voyage.RESUME.size()==Wardrobe.STAGES.size(),"a line for every stage")
	for id in Wardrobe.PEOPLES:
		check(Voyage.TABLE.has(id) and plan.room(plan.place(Voyage.TABLE[id][0]),Plan.BELOW)=="mess","%s is at breakfast" % id)
		for sex in ["m","f"]:
			check(Painted.CAST.has(id+"_"+sex) and Wardrobe.chosen(id+"_"+sex),"there is a figure for %s_%s" % [id,sex])
	# The water never shows inside, even in the hold, and there are three floors.
	check(plan.height(plan.place(Vector2(0,1)),Plan.HOLD)==Plan.BILGE and Plan.BILGE>.5,"a dry hold")
	check(is_equal_approx(plan.height(plan.place(Vector2(0,-4)),Plan.BELOW),Plan.LOWER) and is_equal_approx(plan.height(plan.place(Vector2(0,1)),Plan.ABOVE),Plan.DECK),"two decks over it")
	check(plan.height(plan.place(Vector2(1.5,-14)),Plan.ABOVE)>Plan.DECK+.8,"and a quarterdeck")
	# Room to learn to walk in (creator): how much of each floor a traveller can
	# stand on, in square metres, and a clear run through the hold.
	var open := {}
	for level in [Plan.HOLD,Plan.BELOW,Plan.ABOVE]:
		for n in range(-84,96):
			for e in range(-28,29):
				var p := plan.place(Vector2(e,n)*.25)
				if n*.25>(Plan.HOLD_AFT if level==Plan.HOLD else Plan.STERN if level==Plan.ABOVE else Plan.AFT) and n*.25<(Plan.BOW-2.0 if level==Plan.ABOVE else Plan.FORE) and absf(e*.25)<Plan.half(n*.25) and plan.decks.clear(p,level):
					var id: String = plan.room(p,level)
					open[id] = open.get(id,0.0)+.0625
	for need in [["cabin",14],["men",8],["women",8],["lobby",30],["mess",75],["barber",14],["passage",45],["stores",220],["deck",200],["poop",60]]:
		check(open.get(need[0],0.0)>=need[1],"%s has %d square metres open, not %.1f" % [need[0],need[1],open.get(need[0],0.0)])
	print("Open floor aboard: ",open)
	for spot in Voyage.RATS_AT:
		check(plan.decks.clear(plan.place(spot),Plan.HOLD),"a rat fits at %s" % spot)
	var shore = preload("res://world/map.gd").shared()
	check(not shore.blocked(Plan.ASHORE) and shore.kind_at(Plan.ASHORE)!=shore.Ground.WATER,"the gangway comes down on the pier")

func lines(thing) -> Array:
	var out := []
	if thing is String:
		out.append(thing)
	elif thing is Array or thing is Dictionary:
		for part in thing if thing is Array else thing.keys()+thing.values():
			out.append_array(lines(part))
	return out

# The server's clock, as told to somebody who is still at sea.
func hours():
	var now := Time.get_unix_time_from_system()
	for case in [0.0,2.5,-7.0]:
		var there := Clock.new()
		there.running = true
		there.ahead = case*Clock.DAY
		there.advance()
		var here := Clock.new()
		here.follow(there.hour,there.moon)
		check(here.running and absf(here.hour-there.hour)<.01 and absf(here.moon-there.moon)<.01,"the world's hour, %.1f days on" % case)
		check(absf(fposmod(now+here.ahead,Clock.DAY)/Clock.DAY*24.0-there.hour)<.05,"which goes on from there")
	# A server held at an hour (development) stays there.
	var held_ := Clock.new()
	held_.follow(22.0,14.0)
	held_.advance()
	check(not held_.running and held_.hour==22.0 and held_.moon==14.0,"a held clock is held")

# ---------------------------------------------------------------- who to believe

func claims():
	var at := Wardrobe.embark()
	check(Wardrobe.passage(at)==at,"a fresh passage")
	for wrong in [null,[],{},{"stage":0},{"stage":-1,"sex":"","people":"","rats":0},{"stage":8,"sex":"m","people":"elf","rats":0},
			{"stage":.5,"sex":"m","people":"elf","rats":0},{"stage":1,"sex":"","people":"","rats":0},{"stage":2,"sex":"m","people":"","rats":0},
			{"stage":7,"sex":"x","people":"elf","rats":0},{"stage":7,"sex":"m","people":"giant","rats":0},{"stage":4,"sex":"m","people":"elf","rats":6},
			{"stage":4,"sex":"m","people":"elf","rats":-1},{"stage":4,"sex":["m"],"people":"elf","rats":1},{"stage":"4","sex":"m","people":"elf","rats":1},
			{"stage":4,"sex":"m","people":"elf","rats":1,"glints":900}]:
		check(Wardrobe.passage(wrong)=={},"not a passage: %s" % [wrong])
	for id in Wardrobe.BODIES:
		check(Wardrobe.chosen(id)==(id not in ["cloaked","gamemaster"]),"may be chosen: "+id)
	for wrong in ["giant","","human",7,null,"cloaked","gamemaster"]:
		check(not Wardrobe.chosen(wrong),"may not be chosen: %s" % [wrong])
	# The landing: once, the same for everybody, and never without a passage.
	var b := Wardrobe.new()
	check(not b.land("elf_f") and b.body==Wardrobe.PERSON,"no landing for those already ashore")
	b.voyage = Wardrobe.embark()
	var had: int = b.glints
	check(not b.land("cloaked") and not b.land("gamemaster") and not b.land("giant") and b.voyage,"nobody lands as nobody")
	check(b.land("elf_f") and b.body=="elf_f" and b.voyage.is_empty() and b.blade=="Dagger","ashore as an elf with a dagger")
	check(b.glints==had+Wardrobe.CAPTAINS_PAY and b.sailed,"paid off")
	check(b.geared,"a newcomer is seen in their own clothes")
	b.geared = false
	check(not b.land("zo_m") and b.body=="elf_f","and that is that")
	# The host may send somebody round again, to choose again, not to be paid again.
	check(b.sail_again() and b.voyage.stage==Wardrobe.STAGES.size()-1 and Wardrobe.choice(b.voyage)=="elf_f","in port, as they were")
	check(b.land("zo_m") and b.body=="zo_m" and b.glints==had+Wardrobe.CAPTAINS_PAY,"another choice, no more pay")
	check(not b.geared,"and somebody who showed the painted outfit still does")
	# Kept in a record, and older records read well.
	b.voyage = {"stage":4,"sex":"f","people":"fen","rats":3,"guise":[3,2,0,0,0,0,5,0,0,0]}
	var copy := Wardrobe.new()
	copy.restore_record(bytes_to_var(var_to_bytes(b.record())))
	check(copy.voyage==b.voyage and copy.blade=="Dagger" and copy.sailed,"kept in a record")
	var tampered: Dictionary = b.record().duplicate(true)
	tampered.voyage = {"stage":99,"sex":"f","people":"fen","rats":3}
	copy.restore_record(tampered)
	check(copy.voyage.is_empty(),"a spoilt passage is no passage")
	var older: Dictionary = b.record().duplicate(true)
	for key in ["voyage","sailed","blade","under"]:
		older.erase(key)
	older.body = "human_new"
	copy = Wardrobe.new()
	copy.restore_record(older)
	check(copy.voyage.is_empty() and copy.body=="human_m" and copy.blade=="Sword","an older traveller is ashore, whole, with their sword")
	# A game master's look goes over who they are, and stays on when they come back.
	check(copy.cloak(true) and copy.body=="gamemaster" and copy.under=="human_m" and not copy.cloak(true),"a game master")
	check(copy.shown_guise()==Wardrobe.Guise.PLAIN,"and nobody can tell who")
	var kept := Wardrobe.new()
	kept.restore_record(bytes_to_var(var_to_bytes(copy.record())))
	check(kept.body=="gamemaster" and kept.under=="human_m","the same after a night away")
	# Before 0.111 they had the newcomers' hood on.
	var hooded: Dictionary = copy.record().duplicate(true)
	hooded.body = "cloaked"
	kept = Wardrobe.new()
	kept.restore_record(hooded)
	check(kept.body=="gamemaster" and kept.cloak(false) and kept.body=="human_m","one from before is given the new look, and can take it off")
	check(copy.cloak(false) and copy.body=="human_m" and copy.under=="","and themselves again")

# The server's half without a socket: a newcomer is kept off the map until
# they land.
func served():
	var place := "user://voyage-test/"
	DirAccess.make_dir_recursive_absolute(place)
	var w = World.new(preload("res://motion.gd").new(),place)
	check(w.create("Mara","acct") and not w.create("Mara","acct"),"a berth is booked")
	check(w.passenger("Mara","somebody else")==null,"not for other accounts")
	var g = w.passenger("Mara","acct")
	var stale = w.passenger("Mara","acct")
	check(g!=null and w.people.is_empty() and w.snapshot()[1].is_empty(),"at sea they are nowhere in the world")
	check(not w.sail_on(g,Wardrobe.passage({"stage":7,"sex":"","people":"","rats":0})),"no bookmark without its choices")
	check(w.sail_on(g,Wardrobe.passage({"stage":4,"sex":"m","people":"zo","rats":2})),"a bookmark")
	check(w.passenger("Mara","acct").book.voyage.rats==2,"to come back to")
	check(not w.land(g,"cloaked") and not w.land(g,"gamemaster") and not w.land(g,"giant"),"only as somebody")
	check(w.land(g,"zo_m"),"landed")
	check(w.passenger("Mara","acct")==null,"and no longer at sea")
	# A second session of the same traveller, still at sea in its own memory,
	# must not bring the old save back.
	stale.book.glints = 5000
	check(not w.land(stale,"elf_f") and not w.sail_on(stale,Wardrobe.passage({"stage":5,"sex":"m","people":"zo","rats":5})),"nobody lands twice")
	check(w.join("Mara",2,"acct")=="","into the world")
	var book = w.people.Mara.book
	check(book.body=="zo_m" and book.blade=="Dagger" and book.glints==Wardrobe.CAPTAINS_PAY,"as they landed")
	check(w.people.Mara.fight.motion.point.distance_to(Plan.ASHORE)<3,"on the pier")
	var row: Array = w.snapshot()[1].Mara
	check(row[25]=="zo_m" and row[33]==1,"seen as a zo with a dagger")
	w.action(w.people.Mara,1,"body","","elf_f")
	check(book.body=="zo_m","for good")

# ---------------------------------------------------------------- played through

func step(q: Vector2):
	var here: Vector2 = v.plan.local(v.motion.point)
	scene.following = true
	# Slower as they come up to it, as with the pointer nearer.
	v.advance(here.direction_to(q)*clampf(here.distance_to(q)/1.4,.3,1),DT)
	if ears:
		ears.observe(DT)

func go(points: Array,label: String,budget:=600) -> bool:
	for q in points:
		var left := budget
		while v.plan.local(v.motion.point).distance_to(q)>.16 and left>0:
			step(q)
			left -= 1
		if left<=0:
			check(false,"%s: could not reach %s, stopped at %s on %d" % [label,q,v.plan.local(v.motion.point),v.motion.storey])
			scene.stop()
			return false
	scene.stop()
	v.advance(Vector2.ZERO,DT)
	return true

# Walk at something shut for a second. It must hold.
func held(door: String,from: Vector2,beyond: Vector2,label: String):
	go([from],label)
	for i in 90:
		step(beyond)
	scene.stop()
	var q: Vector2 = v.plan.local(v.motion.point)
	check(v.plan.shut.has(door) and q.distance_to(from)<1.2 and (q-Plan.DOORS[door][0]).dot(beyond-from)<0,label)
	check(v.whisper.text!="" and v.hushed>0,"says why: "+door)
	go([from],label)

func keys() -> Array:
	return v.parley.page.get("rows",[]).map(func(r): return r.key)

func pick(key: String,label: String):
	check(v.parley.visible and key in keys(),"%s offers %s" % [label,key])
	v.answer(key)

func settled(label: String):
	for i in 4000:
		if not v or not v.busy:
			break
		await process_frame
	check(not v or not v.busy,label+" ends")

func solo():
	check(not FileAccess.file_exists(Wardrobe.SAVE),"run this with its own XDG_DATA_HOME")
	Engine.time_scale = 6
	# Nothing saved: the game itself starts at sea.
	Soundscape.force = true
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	ears = scene.get_node("Soundscape")
	scene.set_physics_process(false)
	scene.clock.running = false
	scene.clock.hour = 12.0
	v = scene.voyage
	check(v!=null,"a new traveller starts aboard")
	if not v:
		return
	var home = v.home_motion
	var fight = v.home_fight
	var stood: Vector2 = home.point
	check(scene.motion==v.motion and scene.fight==v.fight and scene.motion!=home,"the ship stands in for the coast")
	check(scene.hero.body=="cloaked" and scene.hero.painted=="cloaked" and scene.hero.made==null or not scene.hero.made.visible,"hooded, empty-handed")
	check(v.room()=="cabin" and v.motion.storey==Plan.BELOW,"in their quarters")
	# It is always fair on the way over, whatever the day is ashore.
	scene.weather.running = false
	scene.weather.cloud = 1.0
	scene.weather.fall = 1.0
	# Rain and not snow, whatever the season is today.
	scene.weather.warmth = 14.0
	v.frame(DT)
	check(scene.skies.cloud==0.0 and scene.skies.fall==0.0 and not scene.skies._air.any(func(a): return a.visible),"fair at sea")
	check(v.people.keys()==["barber","captain"],"the mess waits to know which mess it is")

	v.frame(DT)
	check(v.ship.closed==1.0 and v.ship.curtain.visible and not v.ship.foam.visible,"and no sea to be seen from it")
	check(v.ship.shafts.visible and v.ship.roofing.material_override.get_shader_parameter("windows")==v.ship.openings[0].size() and v.ship.openings[0].size()<=28,"only the light of the portholes")
	check(scene.light.housed>.5 and ears.bed_gains(v.motion.point).bed_coast<.5,"dim, and quieter than on deck")

	# An empty peg, while the cloak is on.
	check(not v.ship.cloak.visible,"nothing hangs in the closet yet")
	go([CLOSET],"to the closet")
	check(v.at_hand()=="closet","the closet is at hand")
	scene.interact()
	check(v.speaking=="closet" and keys()==[],"and nothing to be done with it")
	v.close()
	# A washroom each. Whose they walk into is who they are, and they may think
	# again as often as they like.
	go([OUT.cabin[0],OUT.cabin[1]],"out of the cabin")
	held("mess",Vector2(0,-9.3),Vector2(0,-7),"the mess is shut before a wash")
	await wash("women","f","cabin")
	check(v.trip.sex=="f" and v.stage()==Voyage.MESS and scene.hero.body=="cloaked","found out, and still hooded")
	check(v.people.zo.body=="zo_f" and v.people.size()==9,"the seven peoples, a barber and a captain")
	await wash("men","m","women")
	check(v.trip.sex=="m" and v.people.zo.body=="zo_m" and v.stage()==Voyage.MESS,"and the mess is who they might be")
	await wash("women","f","men")
	scene.interact()
	check(v.speaking=="women" and keys()==[],"nothing to change in one's own glass")
	scene.interact()
	check(not v.parley.visible,"E leaves")

	# Seven at breakfast, each with a guess.
	go([OUT.women[0],OUT.women[1],LOBBY,Vector2(0,-7.0)],"into the mess")
	check(v.room()=="mess","in the mess")
	v.next_words = 0
	v.advance(Vector2.ZERO,DT)
	check(v.bubbles.size()==1,"they talk among themselves")
	held("passage",Vector2(-1.6,2.1),Vector2(-1.6,4.4),"no further until somebody knows you")
	var told := {}
	for id in Wardrobe.PEOPLES:
		var at: Vector2 = Voyage.TABLE[id][0]
		# On the side away from whoever they are eating with.
		var facing: Vector2 = Voyage.TABLE[Voyage.TABLE[id][1]][0] if Voyage.TABLE[id][1] is String else Vector2(-2,-2)
		v.put_at(at-at.direction_to(facing)*.9,Plan.BELOW)
		v.advance(Vector2.ZERO,DT)
		v.present(Vector2.ZERO,0)
		var middle: Vector2 = scene.camera.unproject_position(v.people[id].actor.position+Vector3.UP)
		check(v.clicked(middle)==id,"a click on %s is for them" % id)
		check(v.at_hand()==id,"%s is at hand, not %s" % [id,v.at_hand()])
		scene.interact()
		check(v.speaking==id and "claim" in keys(),"%s asks" % id)
		told[v.parley.page.text] = true
		v.answer("claim")
		check(keys()==["sure","unsure"] and v.trip.people=="","%s asks twice" % id)
		v.answer("unsure")
		check("claim" in keys() and v.trip.people=="" and v.stage()==Voyage.MESS,"%s waits" % id)
		v.close()
	check(told.size()==7,"seven different guesses")
	# Nothing can be answered that was not asked.
	v.answer("sure")
	v.talk("zo")
	v.answer("sure")
	check(v.trip.people=="","no short cuts")
	v.close()
	v.put_at(Voyage.TABLE.elf[0]+Vector2(.9,.5),Plan.BELOW)
	v.talk("elf")
	pick("claim","the elf")
	pick("sure","the elf")
	check(v.trip.people=="elf" and v.stage()==Voyage.BARBER and scene.hero.body=="cloaked","an elf, under a hood")
	v.close()

	v.talk("fen")
	check("claim" in keys(),"while the hood is up they may still think again")
	v.close()

	# The barber takes the hood down.
	v.put_at(Vector2(-1.6,2.1),Plan.BELOW)
	go([HALL,Vector2(-.6,6.4),SHOP],"to the barber")
	check(v.room()=="barber" and v.at_hand()=="barber","in the barber's")
	scene.interact()
	check(not "style" in v.parley.live(),"nothing to see in the mirror while the hood is up")
	pick("trim","the barber")
	await settled("the haircut")
	check(v.stage()==Voyage.CAPTAIN and scene.hero.body=="elf_f","themselves at last")
	# And straight to the mirror (0.60), to say what colour that is.
	check(v.mirror.visible and v.mirror.body=="elf_f" and not v.parley.visible and v.engaged(),"in front of the glass")
	v.mirror.choose(Guise.SKIN,13)
	v.mirror.choose(Guise.TONE,11)
	check(scene.hero.guise==[1,13,0,11,0,0,0,0,0,0] and v.trip.guise==scene.hero.guise,"what they pick is what they are")
	var press := InputEventKey.new()
	press.pressed = true
	press.keycode = KEY_E
	v.input(press)
	check(not v.mirror.visible and v.parley.visible and v.speaking=="barber","up out of the chair")
	check(Wardrobe.passage(JSON.parse_string(FileAccess.get_file_as_string(Wardrobe.SAVE)).voyage).guise==v.trip.guise,"written down")
	check(v.says.barber.jokes.tall in v.parley.page.text,"the barber looks up at them")
	v.close()
	await closet_and_back()

	# Up the companion stair, to the captain at the wheel.
	go([SHOP,Vector2(-.6,6.4)]+FORWARD,"out of the shop and forward",900)
	held("stores",FORWARD[3],Vector2(2.65,13.5),"the hold is none of their business yet")
	go([FORWARD[2],FORWARD[1],FORWARD[0],Vector2(-2.6,4.5),Vector2(-4.7,4.5)],"to the foot of the stair",900)
	check(v.ship.closed==1.0 and not v.greeted,"nothing of the sea yet")
	var shut := 1.0
	var steepest := 0.0
	for i in 400:
		if v.plan.local(v.motion.point).y>11.1: break
		step(Vector2(-4.7,11.2))
		check(v.ship.closed<=shut+.0001,"it only opens on the way up")
		steepest = maxf(steepest,shut-v.ship.closed)
		shut = v.ship.closed
	scene.stop()
	check(v.motion.storey==Plan.ABOVE and shut==0.0 and not v.ship.curtain.visible and v.ship.foam.visible,"on deck, with the whole sea to look at")
	check(steepest<.12,"which came by degrees (%.3f a step)" % steepest)
	check(v.greeted and v.whisper.text==v.says.deck,"and the wind to meet them")
	var close_: float = scene.zoom
	for i in 300: v.make_room(DT)
	check(scene.zoom>close_+1 and scene.zoom<=Voyage.OPEN,"the view stands back")
	scene.zoom = 12.0
	for i in 60: v.make_room(DT)
	check(scene.zoom==12.0,"unless they set it themselves")
	check(v.room()=="deck","in the open")
	go([Vector2(-2.6,11.0),Vector2(-2.6,1.0),Vector2(-4.1,-8.2),Vector2(-4.1,-11.4),Vector2(-1.5,-13.2),Vector2(1.3,-13.2),WHEEL],"up to the wheel",900)
	check(v.room()=="poop" and v.at_hand()=="captain","by the captain")
	scene.interact()
	check(v.says.captain.jokes.short in v.parley.page.text,"and the captain looks down")
	pick("yes","the captain")
	check(v.stage()==Voyage.RATS and scene.hero.weapon=="Dagger","a dagger, and a job")
	v.close()
	go([Vector2(4.1,-11.4),Vector2(4.1,-8.2)],"down from the wheel",900)
	held("gangway",Vector2(5.1,-6.2),Vector2(7.5,-6.2),"nowhere to go ashore at sea")

	# Down two floors to the hold. Five of them, with real blows.
	go([Vector2(3.0,0),Vector2(2.6,6.8),Vector2(-2.6,11.0),Vector2(-4.7,11.2),Vector2(-4.7,4.5),Vector2(-2.6,4.5)]+FORWARD+[HOLD],"down to the hold",900)
	check(v.motion.storey==Plan.HOLD and v.room()=="stores","in the hold")
	check(v.ship.hold.visible and not v.ship.under.visible and not v.ship.above.visible,"which is all they see of her")
	check(v.fight.actors.size()==v.says.rats,"five rats")
	check(not v.ship.shafts.visible and v.ship.roofing.material_override.get_shader_parameter("windows")==0,"and no daylight")
	# Leaving in the middle keeps the count.
	await hunt(2)
	# One good swing can take two.
	var down: int = v.trip.rats
	check(down in [2,3] and v.stage()==Voyage.RATS,"some down: %s" % v.trip)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Wardrobe.SAVE))
	check(Wardrobe.passage(saved.get("voyage"))==v.trip,"written down")
	scene.disembark()
	check(scene.voyage==null and scene.motion==home and scene.fight==fight and home.point==stood,"off the ship everything is as it was")
	scene.sail(Wardrobe.passage(saved.voyage))
	v = scene.voyage
	check(v.stage()==Voyage.RATS and v.trip.rats==down and scene.hero.body=="halfling_f" and scene.hero.weapon=="Dagger","back where they were")
	v.advance(Vector2.ZERO,DT)
	check(v.fight.actors.size()==5-down,"with the rest to go")
	go([FORWARD[3],HOLD],"back to the hold",900)
	await hunt(5-down)
	check(v.trip.rats==5 and v.stage()==Voyage.REPORT,"five down")
	for i in 30: v.advance(Vector2.ZERO,DT)
	check(v.trip.rats==5,"and no more")
	# Each of them heard and seen to be struck, down here and not on the sea bed.
	var struck: Array = ears.trace.filter(func(t): return t[1]=="strike")
	check(struck.size()>=5 and struck.all(func(t): return absf(t[2].y-Plan.BILGE-1.0)<.05),"every blow is heard in the hold: %d" % struck.size())
	check(ears.trace.filter(func(t): return t[1]=="rat_die").size()==5,"and so is every rat")
	var stains: Array = scene.blows.stains
	check(stains.size()>5 and stains.all(func(m): return absf(m[0].origin.y-Plan.BILGE)<.1),"marks on the planks: %d" % stains.size())
	check(scene.book.glints==0 and scene.book.practice==0 if "practice" in scene.book else true,"nothing is earned from rats aboard")

	# Paid, and to bed.
	# And up out of it by the same stair.
	v.put_at(HOLD,Plan.HOLD)
	go([FORWARD[3],FORWARD[2]],"up from the hold",900)
	check(is_equal_approx(v.hour,Voyage.HOURS[Voyage.REPORT]),"and the day has gone by meanwhile: %.1f" % v.hour)
	check(v.motion.storey==Plan.BELOW and v.room()=="passage","among the hammocks")
	v.put_at(WHEEL,Plan.ABOVE)
	v.advance(Vector2.ZERO,DT)
	scene.interact()
	scene.set_view(0)
	pick("thanks","the captain")
	# The end of the day, from the rail (creator). It is written down already.
	saved = JSON.parse_string(FileAccess.get_file_as_string(Wardrobe.SAVE))
	check(v.stage()==Voyage.BUNK and saved.voyage.stage==Voyage.BUNK,"off to bed, and whoever leaves now only misses the view")
	check(v.looking>=0 and v.busy and not v.parley.visible,"but first a look at the sun going down")
	var heard := {}
	var stood_at: Vector2 = v.motion.point
	for i in int(Voyage.LOOKS/DT)+5:
		if v.looking<0: break
		step(Vector2(3,5))
		v.frame(DT)
		if v.bubbles.has("captain"): heard[v.bubbles.captain.text] = true
		if v.looking>6.0 and v.looking<6.0+DT:
			check(scene.vista.lift>.9 and absf(scene.VIEWS[0]+scene.swing-Voyage.WEST)<1.0,"the camera has found it from any view: %.2f, %.1f" % [scene.vista.lift,scene.swing])
			check(not v.banner.visible and not scene.action.visible,"with nothing written over it")
			check(v.fight.player.facing.y>.7 and v.fight.player.facing.x<0,"and the traveller looks that way")
	check(v.looking<0 and not v.busy,"which ends by itself")
	check(v.motion.point==stood_at,"where they stood")
	check(heard.size()==4,"four things she says: %s" % [heard.keys()])
	check(v.hour>20.0 and v.hour<=Voyage.HOURS[Voyage.BUNK],"and it is dusk: %.2f" % v.hour)
	for i in 400: v.frame(DT)
	check(scene.swing==0.0 and scene.vista.invited==0.0 and scene.vista.lift<.1,"the camera comes back")
	# Or as soon as they have seen enough.
	scene.steer(true)
	v.motion.velocity = Vector2(3,0)
	v.watch_sunset()
	check(not scene.following and v.motion.velocity==Vector2.ZERO,"it is watched standing still, even by whoever came at a run")
	step(WHEEL)
	scene.interact()
	check(v.looking<0 and not v.busy,"E ends it")
	v.watch_sunset()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	v.input(esc)
	check(v.looking<0 and not scene.system.visible,"and so does Esc, which does nothing else")
	scene.interact()
	check(v.speaking=="captain" and v.parley.page.text==v.says.captain.rest,"she sends them to bed")
	check("ask When do we land?" in keys() and "ask What are the islands like?" in keys() and not "ask Where does she go now?" in keys(),"at sea they can ask when she lands: %s" % [keys()])
	v.close()
	scene.set_view(1)
	v.put_at(Voyage.BEDSIDE,Plan.BELOW)
	v.advance(Vector2.ZERO,DT)
	check(v.at_hand()=="bunk","the bunk is at hand")
	scene.interact()
	pick("sleep","the bunk")
	check(v.busy,"asleep")
	var picture: Rect2 = v.painting.get_global_rect()
	var stirred := false
	for i in 4000:
		if not v.busy: break
		stirred = stirred or v.painting.get_global_rect()!=picture
		await process_frame
	check(not stirred,"and the picture stands still")
	await settled("the night")
	check(v.hour==scene.clock.hour,"at whatever hour it is ashore")
	check(v.stage()==Voyage.PORT and v.ported() and v.plan.at==Plan.IN_PORT and v.room()=="cabin","awake in port")

	# It rains in Pebblewick today, on the deck and not in the cabin.
	for i in 40:
		v.frame(DT)
	check(scene.skies.cloud==1.0 and scene.skies.fall==1.0,"the world's own weather in port")
	check(not scene.skies._air[0].visible,"which stays out of the cabin")
	v.put_at(Vector2(1,-6.2),Plan.ABOVE)
	for i in 40:
		v.advance(Vector2.ZERO,DT)
		v.frame(DT)
	check(scene.skies._air[0].visible,"and is met on deck")
	v.put_at(Voyage.RESUME[Voyage.PORT],Plan.BELOW)
	v.advance(Vector2.ZERO,DT)

	# Out of the door they are asked whether this is who they are.
	go([OUT.cabin[0],OUT.cabin[1]],"out of the cabin")
	check(v.parley.visible and v.speaking=="review" and "yes" in keys() and "change" in keys(),"asked to look again")
	pick("change","the review")
	v.close()
	go([LOBBY],"the lobby")
	check(not v.parley.visible,"asked once")
	# Everything can still be changed: the other washroom, then the cloak.
	await wash("men","m","cabin")
	check(scene.hero.body=="halfling_m" and v.stage()==Voyage.PORT,"a man after all")
	v.talk("dwarf")
	check(not "claim" in keys(),"nobody can be talked round to a face")
	v.close()
	await change_to("dwarf")
	check(scene.hero.body=="dwarf_m" and v.stage()==Voyage.PORT,"no, a dwarf")
	# Nobody asks the captain when they will land once they have (creator).
	v.talk("captain")
	check(v.parley.page.text==v.says.captain.port and not "ask When do we land?" in keys() and "ask What are the islands like?" in keys(),"she has landed, and isn't asked when: %s" % [keys()])
	pick("ask Where does she go now?","the captain in port")
	check(v.parley.page.text==v.says.captain.asks_in_port["Where does she go now?"],"but where she goes next")
	v.close()
	# Whoever comes in at night finds the deck lit, and by day the lanterns are out.
	for h in [[23.0,true],[12.0,false]]:
		scene.clock.hour = h[0]
		v.put_at(Vector2(1,-6.2),Plan.ABOVE)
		v.advance(Vector2.ZERO,DT)
		var lanterns: Array = v.ship.lamps.filter(func(l): return l[2]==Plan.ABOVE)
		check(lanterns.size()==4 and lanterns.all(func(l): return l[0].visible==h[1] and (l[0].light_energy>1.5 or not h[1])),"the deck lanterns at %d o'clock" % h[0])
	# In the cloak again and on the way out: it is who they are that lands.
	v.put_at(CLOSET,Plan.BELOW)
	v.talk("closet")
	pick("wear","the closet")
	await settled("the cloak")
	check(scene.hero.body=="cloaked" and v.trip.people=="dwarf","hooded, and a dwarf underneath")

	# Out on deck, and down the plank.
	v.put_at(Vector2(5.0,-6.2),Plan.ABOVE)
	v.advance(Vector2.ZERO,DT)
	check(v.at_hand()=="gangway","the gangway is at hand")
	for i in 60: step(Vector2(8,-6.2))
	check(v.motion.storey==Plan.ABOVE and v.plan.local(v.motion.point).x<Plan.BEAM and scene.voyage,"nobody wanders ashore without being asked")
	var steps: Array = ears.trace.map(func(t): return t[1]).filter(func(id): return id.begins_with("step_"))
	check(steps.size()>50 and steps.all(func(id): return id=="step_wood"),"every step aboard is on timber: %d" % steps.size())
	check(ears.map==v.plan,"and heard aboard")
	scene.interact()
	check(v.parley.page.warning!="" and keys()==["yes"],"told that it is for good")
	v.answer("leave")
	check(not v.busy and scene.voyage==v,"stayed aboard")
	scene.interact()
	pick("yes","the gangway")
	await settled("going ashore")
	for i in 400:
		if scene.voyage==null: break
		await process_frame
	check(scene.voyage==null and scene.motion==home and scene.fight==fight,"ashore")
	check(scene.swing==0.0 and scene.vista.invited==0.0 and scene.light.housed==0.0 and scene.camera.rotation.z==0.0,"and the camera and the light with them")
	check(scene.book.body=="dwarf_m" and scene.hero.body=="dwarf_m" and scene.book.voyage.is_empty(),"as a dwarf")
	check(scene.book.blade=="Dagger" and scene.hero.weapon=="Dagger" and scene.book.glints==Wardrobe.CAPTAINS_PAY,"with a dagger and the captain's pay")
	check(home.point.distance_to(Plan.ASHORE)<3 and home.storey==0,"on the pier")
	saved = JSON.parse_string(FileAccess.get_file_as_string(Wardrobe.SAVE))
	check(saved.body=="dwarf_m" and saved.get("voyage",{}).is_empty(),"and saved")
	v = null
	# The first steps ashore are the ordinary game.
	scene.set_physics_process(true)
	for i in 30: await physics_frame
	check(scene.motion==home and scene.fight.player.health>0,"and off they go")
	check(ears.map==home.map,"hearing the shore, not the ship")
	ears = null
	Soundscape.force = false
	# And the next time the game starts, it starts there.
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	check(scene.voyage==null and scene.book.body=="dwarf_m" and scene.hero.painted=="dwarf_m" and scene.hero.weapon=="Dagger","the same dwarf next time")
	# Sailing in again with a bow in hand: it stays ashore, and so does the
	# captain's pay.
	scene.book.add(scene.fight.archery.LOAN)
	scene.book.take_tool("practice_bow")
	scene.refresh()
	check(scene.hero.bow!=null,"a bow in hand")
	var purse: int = scene.book.glints
	scene.dev.use("sail")
	v = scene.voyage
	check(v!=null and scene.hero.bow==null and not scene.fight.archery.bow,"no bow aboard")
	scene.refresh()
	for i in 20: await physics_frame
	check(scene.hero.body=="cloaked","hooded again")
	scene.land_as("fen_f",[2,9,0,0,0,0,3,11,0,0])
	check(scene.voyage==null and scene.book.body=="fen_f" and scene.hero.painted=="fen_f" and scene.book.glints==purse,"ashore as a fen, not paid twice")
	check(scene.book.guise==[2,9,0,0,0,0,3,11,0,0] and scene.hero.guise==scene.book.guise and scene.panel.actor.guise==scene.book.guise and scene.panel.actor.body=="fen_f","in a black coat with a white front")
	check(not scene.fight.archery.bow and scene.book.bag.has(scene.fight.archery.LOAN),"the bow still theirs to take up")
	v = null
	Engine.time_scale = 1
	unload_current_scene()
	await process_frame

# Into one of the washrooms on foot, from the door of another room.
func wash(id: String,sex: String,from: String):
	if v.room()!="lobby":
		go(OUT[from],"out of the "+from)
	go([OUT[id][1],OUT[id][0],Plan.basin(id)],"to the washroom: "+id)
	check(v.room()==id and v.at_hand()==id,"the basin is at hand: "+id)
	scene.interact()
	check(v.parley.visible and v.speaking==id,"at the glass: "+id)
	pick("wash","the glass: "+id)
	await settled("the washing")
	check(v.trip.sex==sex,"%s is %s" % [id,sex])
	v.close()

# Out of one's face and into another: the closet, then one of the mess.
func change_to(people: String):
	v.put_at(CLOSET,Plan.BELOW)
	v.advance(Vector2.ZERO,DT)
	check(v.at_hand()=="closet" and v.ship.cloak.visible,"the cloak is in the closet")
	scene.interact()
	pick("wear","the closet")
	await settled("the cloak")
	check(scene.hero.body=="cloaked" and v.hooded() and not v.ship.cloak.visible,"nobody again")
	check(not v.trip.has("cloaked") and Wardrobe.passage(v.trip)==v.trip,"which is between them and the closet")
	v.put_at(Voyage.TABLE[people][0]+Vector2(-1.0,.3),Plan.BELOW)
	v.talk(people)
	check(v.parley.page.text==v.says.people[people].back,"%s guesses again" % people)
	pick("claim",people)
	pick("sure",people)
	await settled("the change")
	check(v.trip.people==people and not v.hooded() and v.ship.cloak.visible,"%s, and the cloak hung up" % people)
	v.close()

# With their face showing, everybody has something to say about it. Only the
# cloak lets them be somebody else.
func closet_and_back():
	var said := {}
	for people in ["halfling","elf","fen"]:
		var build: String = v.says.people[people].build
		v.trip.people = people
		v.show_self()
		for id in Wardrobe.PEOPLES:
			v.talk(id)
			if id==people:
				check(v.parley.page.text==v.says.people[id].again and not "claim" in keys() and not "cloak" in keys(),"%s knows their own" % id)
				continue
			check(v.parley.page.text==v.says.people[id].jokes[build]+" "+v.says.people[id].wish,"%s remarks on somebody %s" % [id,build])
			said[v.parley.page.text] = true
			check(not "claim" in keys(),"%s will not be told" % id)
			v.answer("claim")
			v.answer("sure")
			check(v.trip.people==people,"%s is not talked round" % id)
			pick("cloak",id)
			check(v.parley.page.text==v.says.choices.closet,"%s remembers the closet" % id)
			v.close()
	check(said.size()==18,"and no two of them say the same: %d" % said.size())
	v.trip.people = "elf"
	v.show_self()
	await change_to("zo")
	check(scene.hero.body=="zo_f" and v.stage()==Voyage.CAPTAIN,"a zo, and no further back")
	# Put on and hung up again, nothing has changed. She will not talk to a hood.
	v.put_at(CLOSET,Plan.BELOW)
	v.talk("closet")
	pick("wear","the closet")
	await settled("the cloak")
	v.talk("captain")
	check(v.parley.page.text==v.says.captain.hooded and not "yes" in keys(),"the captain wants a face")
	v.put_at(CLOSET,Plan.BELOW)
	v.talk("closet")
	pick("hang","the closet")
	await settled("the cloak")
	check(scene.hero.body=="zo_f" and v.trip.people=="zo","as they were")
	await change_to("halfling")
	check(scene.hero.body=="halfling_f","and a halfling in the end")
	v.put_at(SHOP,Plan.BELOW)

# Chase the nearest until so many are down.
func hunt(want: int):
	var goal: int = v.trip.rats+want
	var taken := 0
	for i in 60*40:
		if v.trip.rats>=goal:
			break
		var here: Vector2 = v.motion.point
		var best = null
		for s in v.fight.actors:
			if s.health>0 and (best==null or s.point.distance_to(here)<best.point.distance_to(here)):
				best = s
		if best==null:
			break
		scene.following = true
		v.advance(here.direction_to(best.point),DT)
		if ears:
			ears.observe(DT)
		taken = i
		if i%600==599: await process_frame
	scene.stop()
	if ears:
		for i in 12: ears.observe(DT)      # the last blow is still on its way
	check(v.trip.rats>=goal,"caught %d of %d" % [v.trip.rats,goal])
	print("Rats: %d in %.1f s" % [want,taken*DT])
	check(v.fight.player.health>0,"and none the worse")
