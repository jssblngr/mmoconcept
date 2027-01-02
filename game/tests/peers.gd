extends SceneTree

const Places = preload("res://tests/places.gd")
const Residents = preload("res://residents.gd")
const Archery = preload("res://archery.gd")
const Services = preload("res://services.gd")
# Open ground beside Linnet in the Fighter's Yard, for a bow (0.57).
const SPOT := Vector2(1490.5,3927.0)
var coast
var net
var lead := false
var buddy := ""
var root_path := ""
# 0.39: what the server's records carried into this client's log. Lines
# about creatures, learning or teaching are words only (presses such as the next body
# and item pickups such as "+ 1  silk" may show digits).
var subjects := []
var heard := {}
var digits := RegEx.create_from_string("[0-9]")

func _initialize():
	# This is about two people meeting. The training Varn asks for first is in
	# teachers.gd.
	preload("res://training.gd").CHAMPION.ranks = 0
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

# Speech only: social notices (✦) share the conversation panel.
func spoken() -> Array:
	return net.lobby.lines.filter(func(line): return not line.begins_with("✦"))

func mark(label):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label):
	return FileAccess.file_exists(root_path+"/"+label)

func until(test: Callable,label: String):
	for i in 1050:
		if net.online:
			net.play(Vector2.ZERO,1./60)
		if not net.get("world") and not audit():
			return
		if test.call():
			print("Pass ",label)
			return
		await physics_frame
	if net.get("world"):
		for who in net.world.people:
			var g = net.world.people[who]
			printerr("  server ",who," at ",g.fight.motion.point," velocity ",g.fight.motion.velocity," seq ",g.sequence," health ",g.fight.player.health)
	else:
		printerr("  client prediction correction ",net.prediction.correction," offset ",net.prediction.offset," history ",net.prediction.history.size()," following ",coast.following)
	printerr("FAIL ",label," ",coast.motion.point," ",net.get("who")," ",net.others.keys() if net.get("others") is Dictionary else ""," practice ",coast.book.practice," spider ",coast.fight.at_den("ReedSouth").health if coast.fight.at_den("ReedSouth") else -1)
	quit(1)
	await process_frame

# Every log line received so far: no hidden number in words about
# creatures, learning or teaching.
func audit() -> bool:
	if not subjects:
		subjects = preload("res://content.gd").names().creatures.values()
		subjects.append_array(["learn","teach"])
	for line in coast.fight.events:
		heard[line] = true
		if not line.begins_with("+ ") and digits.search(line) and subjects.any(func(w): return w in line.to_lower()):
			printerr("FAIL number in a log line from the server: ",line)
			quit(1)
			return false
	return true

# Since 0.40 a client is never told its experience (wardrobe.gd view()).
# The test reads the dev server's save in the shared test storage instead.
func kept() -> Dictionary:
	var text := FileAccess.get_file_as_string("user://dev-world/characters/%s.json" % net.who)
	var data = JSON.parse_string(text) if text else null
	return data if data is Dictionary else {}

# The client holds the server's view, never exact experience.
func blind() -> bool:
	return coast.book.viewing and not coast.book.practice and not coast.book.reserve and coast.book.lessons.values().all(func(v): return v==0)

func kill_line_heard() -> bool:
	var lines: Dictionary = preload("res://content.gd").data("creatures").kill_lines
	for key in lines:
		if heard.has(lines[key].format({"name":"bristleback"})):
			return true
	return false

# Places in the west region, worked out the same way by the server and both
# clients (they read the same tiles). The old map's staging used fixed spots
# in Kettlewick and at the Gullcross pump bridge.
# The three rats of the malt yard nearest the font.
func yard(fight) -> Array:
	var rats: Array = fight.actors.filter(func(s): return s.definition.id=="rat")
	rats.sort_custom(func(a,b): return a.habitat.distance_to(fight.motion.START)<b.habitat.distance_to(fight.motion.START))
	rats = rats.filter(func(s): return s.habitat.distance_to(rats[0].habitat)<6)
	return rats.slice(0,3)

# Where to stand to talk to a resident. For Sella, inside the font's ring
# where her care works, as the old (48, 22) was.
func beside(motion,id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	if id=="care":
		return place+Vector2(1.45,-.7)
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		if motion.clear_spot(place+offset):
			return place+offset
	return motion.resume(place+Vector2(0,1.25))

# Pebblewick's West Pier deck over the bay: [west deck start, shoreline].
func wend(_motion) -> Vector2:
	return Vector2(1308.0,1322.0)

# Where Thorn waits while Mara does her errands: within sight (50 m) of
# every village shop, >30 m from Sella and so out of earshot there.
const WAIT := Vector2(1446,3964)

# A doorway-like spot on the open meadow for the pull test.
const DOOR := Places.OPEN+Vector2(0,10)

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		if "stage" in OS.get_cmdline_user_args():
			await stage_hunt()
		return
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	lead = net.who=="Mara"
	buddy = "Thorn" if lead else "Mara"
	if "resume" in OS.get_cmdline_user_args():
		await until(func():return coast.book.worn.Pants=="" and coast.book.bag.has("slate") and coast.book.worn.Boots=="hide","layer changes saved")
		if lead:
			await until(func():return kept().get("practice")==136 and coast.book.profession=="Fighter" and coast.book.worn.Mantle=="fern" and coast.book.hood and kept().get("lessons",{}).get("Renewal")==136 and coast.book.glints==4 and coast.hero.body=="elf_m" and coast.book.bag.has(Archery.LOAN) and not coast.fight.archery.bow,"resume after restart")
		else:
			await until(func():return kept().get("practice")==99 and coast.book.profession=="Healer" and coast.book.worn.Shirt=="white" and coast.book.stone and coast.fight.player.spirit<coast.fight.player.spirit_max and coast.fight.player.health<coast.fight.player.vitality and coast.hero.body=="dwarf_f","resume healer after restart")
		quit()
		return
	await until(func():return net.others.has(buddy),"meet")
	var sent := Time.get_ticks_usec()
	net.send("say","","By the well, café ☀")
	await until(func():return spoken().any(func(line):return line.begins_with(net.who)),"local echo")
	print("Speech round trip us ",Time.get_ticks_usec()-sent)
	net.send("wear","hide","off")
	await until(func():return spoken().size()==2 and net.others[buddy].clothing==["","","flax","slate","",false,false,""],"speech and equipment")
	# The development panel on a development server: a request the server answers; the choice is kept and shown.
	if lead:
		coast.dev.use("body")
		await until(func():return coast.book.body=="human_f" and coast.hero.body=="human_f","another body online human_f")
		coast.dev.use("body")
		await until(func():return coast.book.body=="elf_m" and coast.hero.body=="elf_m" and coast.panel.actor.body=="elf_m","another body online elf_m")
	else:
		await until(func():return net.others[buddy].body=="elf_m","companion body")
		net.send("body","","giant")
		net.send("body","","dwarf_f")
		await until(func():return coast.book.body=="dwarf_f" and coast.hero.body=="dwarf_f","unknown body refused, dwarf kept")
	await until(func():return net.others[buddy].body==("dwarf_f" if lead else "elf_m"),"both bodies seen")
	var start: Vector2 = coast.motion.point
	for i in 28:
		net.play(Vector2(0,-1),1./60)
		coast.following = true
		await physics_frame
	coast.stop()
	await until(func():return coast.motion.point.distance_to(start)>1,"movement")
	mark(net.who)
	var rats := yard(coast.fight)
	await until(func():return coast.motion.point.distance_to(rats[0].habitat)<4,"malt house")
	for i in 3:
		var rat = rats[i]
		if lead:
			for j in 250:
				if not rat.health:
					break
				coast.following = true
				net.play(coast.motion.point.direction_to(rat.point),1./60)
				await physics_frame
			coast.stop()
		await until(func():return rat.health==0,"shared rat "+str(i))
	mark(net.who+"rats")
	if lead:
		await until(func():return coast.motion.point.distance_to(beside(coast.motion,"host"))<.3,"inn")
		coast.interact()
		coast.respond("pay")
		await until(func():return coast.book.glints==7,"inn wages")
		await until(func():return coast.motion.point.distance_to(beside(coast.motion,"factor"))<.3,"shop")
		coast.converse("factor")
		sent = Time.get_ticks_usec()
		coast.respond("crown")
		await until(func():return coast.book.bag.has("crown") and coast.book.glints==2,"purchase")
		print("Purchase to ledger us ",Time.get_ticks_usec()-sent)
		await until(func():return coast.book.bag.has("fern"),"a mantle from before")
		net.send("wear","fern","on")
		net.send("wear","hood","on")
		await until(func():return coast.motion.point.distance_to(beside(coast.motion,"master"))<.3,"fence")
		coast.converse("master")
		coast.respond("Renewal")
		await until(func():return "Renewal" in coast.book.materials,"lesson collected")
		coast.manage_lesson("Renewal","train")
		await until(func():return coast.book.focus=="Renewal","study")
		await until(func():return not coast.bundles.is_empty() and coast.motion.point.distance_to(beside(coast.motion,"factor"))<.3,"bundle")
		coast.interact()
		await until(func():return coast.book.bag.has("grain"),"gather")
		coast.converse("factor")
		coast.respond("grain")
		await until(func():return coast.book.glints==4,"sale")
		await until(func():return coast.motion.point.distance_to(beside(coast.motion,"care"))<.3,"well")
		coast.converse("care")
		coast.respond("aid")
		# Whoever comes ashore is born to their people since 0.91, so full isn't 100 for all.
		await until(func():return coast.fight.player.health>=coast.fight.player.vitality,"care")
	else:
		await until(func():return net.others.has(buddy) and net.others[buddy].clothing==["fern","","flax","slate","",true,false,""],"other mantle")
		await until(func():return seen("distant"),"outside earshot")
		net.send("say","","Out of earshot")
		await until(func():return spoken().size()==3,"speaker echo")
		mark("spoke")
	await until(func():return coast.motion.point.distance_to(Places.BEAST)<3,"staged at hunt")
	if lead and spoken().size()!=2:
		printerr("FAIL distant chat")
		quit(1)
		return
	var spider = coast.fight.at_den("ReedSouth")
	for i in 600:
		coast.following = true
		net.play(coast.motion.point.direction_to(spider.point),1./60)
		await physics_frame
		if spider.health>1:
			printerr("FAIL creature health beyond standing or fallen in a snapshot")
			quit(1)
			return
		if spider.health==0:
			break
	coast.stop()
	net.play(Vector2.ZERO,1./60)
	# 0.39: a bristleback teaches these fresh travellers its 40 and the
	# capped bonus for a creature above them (25%), so 50 each (0.38: 40).
	await until(func():return kept().get("practice")==(86 if lead else 50) and spider.health==0,"shared kill and XP")
	if not blind():
		printerr("FAIL the client was told its experience")
		quit(1)
		return
	mark(net.who+"kill")
	audit()
	if kill_line_heard():
		mark(net.who+"line")
	# Varn makes Fighters and Sella makes Healers (0.48).
	var role := "Fighter" if lead else "Healer"
	var who := "hollow" if lead else "care"
	await until(func():return coast.motion.point.distance_to(beside(coast.motion,who))<1.5,"back to "+who)
	coast.converse(who)
	coast.respond(role)
	await until(func():return coast.talk.review==role,"informed review")
	coast.respond("pledge "+role)
	await until(func():return coast.book.profession==role,"chose "+role)
	await until(func():return coast.motion.point.distance_to(DOOR+Vector2(0 if lead else .9,0))<.3,"doorway")
	mark(net.who+"stands")
	if lead:
		# Not before the other has seen itself there: the swap moves both.
		await until(func():return seen(buddy+"stands"),"both in the doorway")
		net.send("pull")
	await until(func():return absf(coast.motion.point.x-(DOOR.x+.9 if lead else DOOR.x))<.05,"doorway swap")
	mark(net.who+"door")
	await until(func():return coast.motion.point.distance_to(Places.BEAST)<3,"paired hunt")
	var started := false
	var confirmed := false
	var saw_pair := false
	var saw_blow := false      # the Fighter's, on both their screens (blows.gd)
	for i in 700:
		if not lead and not started and coast.fight.player.spirit<99:
			var key := InputEventKey.new()
			key.keycode = KEY_5
			key.pressed = true
			coast._unhandled_input(key)
			started = true
		if not lead and coast.fight.care.self_active:
			confirmed = true
		coast.following = true
		net.play(coast.motion.point.direction_to(spider.point if lead else net.others[buddy].point),1./60)
		var healer = net.others[buddy] if lead else coast.hero
		var patient = coast.hero if lead else net.others[buddy]
		if healer.halo and healer.halo.visible and patient.halo and patient.halo.visible:
			# The Healer approaches the Fighter from the west in this yard.
			if -sin(healer.rotation.y)>.99:
				saw_pair = true
		var hitter = coast.hero if lead else net.others[buddy]
		saw_blow = saw_blow or coast.blows.coming.any(func(b): return b.by==hitter.get_instance_id())
		await physics_frame
		if spider.health==0:
			break
	coast.stop()
	if not saw_blow:
		printerr("FAIL the Fighter's blows shown to ",net.who)
		quit(1)
		return
	if not saw_pair:
		printerr("FAIL facing and shared glow on ",net.who)
		quit(1)
		return
	if not lead and not confirmed:
		printerr("FAIL self care during contact")
		quit(1)
		return
	# 0.39: Mara (Renewal, standing near 0) learns 50 again; Thorn, now a
	# little stronger, 48 (0.38: 114 and 80). 0.40: saved experience counts
	# as if spread over two skills, so Thorn's 50 saved no longer lifts his
	# standing and he learns 50 again. 0.48: it counts smoothly from the
	# first point, so he learns 49.
	await until(func():return kept().get("practice")==(136 if lead else 99) and spider.health==0,"support and fighter credit")
	mark(net.who+"pair")
	var water := wend(coast.motion)
	await until(func():return absf(coast.motion.point.x-(water.x-2))<2 and net.others.has(buddy) and absf(net.others[buddy].point.x-(water.x-2))<2,"pump approach")
	await until(func():return net.others[buddy].clothing[2]==("white" if lead else "flax"),"companion shirt")
	for i in 215:
		coast.following = true
		net.play(Vector2.RIGHT,1./60)
		if i==30:
			net.send("wear","slate","off")
			net.send("wear","hide","on")
		if i==65:
			net.send("say","","Crossing at the pump")
		await physics_frame
		if coast.motion.point.x>=water.y+2:
			break
	coast.stop()
	await until(func():return coast.motion.point.x>water.y+1 and net.others[buddy].point.x>water.y+1,"far bank")
	await until(func():return spoken().any(func(line):return line.begins_with(buddy) and line.ends_with("pump")),"bridge speech")
	await until(func():return net.others[buddy].clothing.slice(3,5)==["","hide"] and coast.book.worn.Pants=="" and coast.book.worn.Boots=="hide","clothes while moving")
	mark(net.who+"cross")
	await yard_bow()
	# 0.49.1: a rare find, reached for with the ordinary key by both.
	await until(func():return coast.find_here()!=null and coast.find_here().find[1]==1,"a find to reach for")
	coast.interact()
	await until(func():return coast.bundles.is_empty(),"drawn")
	await until(func():return coast.book.bag.has("queens_amber") or coast.fight.events.any(func(l):return str(l).contains("comes to "+buddy)),"one of us has it")
	mark(net.who+("won" if coast.book.bag.has("queens_amber") else "lost"))
	await until(func():return coast.fight.player.health<=0 if lead else buddy in net.others and net.others[buddy].state.health<=0,"light fall")
	if not lead:
		await until(func():return coast.fight.player.spirit>=32,"ready to raise")
		for i in 140:
			coast.following = true
			net.play(coast.motion.point.direction_to(net.others[buddy].point),1./60)
			await physics_frame
			if net.others[buddy].state.health>0:
				break
		coast.stop()
	await until(func():return coast.fight.player.health>=20 if lead else net.others[buddy].state.health>=20,"raised")
	mark(net.who+"rise")
	await until(func():return seen(buddy+"rise"),"both saw rescue")
	if lead:
		await until(func():return seen("Thornkill"),"both credited")
		await until(func():return seen("Maraline") or seen("Thornline"),"the finisher's kill line, in words")
		net.disconnect_user("test")
		await create_timer(1).timeout
		net.quick_login("Mara")
		await until(func():return net.online and net.others.has(buddy) and kept().get("practice")==136 and coast.book.profession=="Fighter" and coast.motion.point.x>wend(coast.motion).y+1 and coast.book.hood and coast.hero.body=="elf_m","reconnected")
		mark("returned")
	else:
		await until(func():return not net.others.has(buddy),"departure")
		await until(func():return net.others.has(buddy),"return")
		await until(func():return seen("returned"),"state restored")
	quit()

# 0.57: Mara borrows a bow from Linnet and sends an arrow into the farthest
# straw. Thorn, who has none, watches it drawn and sees where it goes.
func yard_bow():
	await until(func():return coast.motion.point.distance_to(SPOT)<2.5 and net.others.has(buddy) and net.others[buddy].point.distance_to(SPOT)<2.5,"the archery yard")
	var bow = coast.fight.archery
	press(KEY_Q,true)
	await until(func():return coast.fight.events.any(func(l):return "Linnet" in str(l)),"told who lends a bow")
	var straw: Vector2 = coast.motion.map.targets.filter(func(b):return b.name=="StrawFarthest")[0].at
	if lead:
		coast.converse(Services.ARCHER)
		coast.respond(Services.BOW_TOPIC)
		await until(func():return bow.bow and bow.arrows==Archery.QUIVER and coast.hero.bow!=null,"lent a bow")
		coast.talk.hide()
		await until(func():return seen("Thornwatching"),"somebody watching")
		press(KEY_SPACE,true)
		# The arrow leaves a little after the hand lets go, as the server has it.
		for i in 115:
			net.play(straw.direction_to(coast.motion.point),1./60)
			await physics_frame
		if not bow.aiming or bow.reach()<Archery.FARTHEST-.01:
			printerr("FAIL the bow is drawn on the client (%.1f m)" % bow.reach())
			quit(1)
			return
		press(KEY_SPACE,false)
		await until(func():return bow.arrows==Archery.QUIVER-1 and coast.fight.events.any(func(l):return "Dead centre." in str(l)),"an arrow in the straw, by the server's word")
		await until(func():return seen("Thornsaw"),"and Thorn saw it")
		# The same from the bar, where a bow is on 4 from the start (bar.gd).
		press(KEY_4,true)
		await until(func():return not bow.bow and coast.hero.bow==null,"the bow put away")
	else:
		await until(func():return net.others[buddy].bow!=null,"a bow in Mara's hands")
		mark("Thornwatching")
		await until(func():return net.others[buddy].bow_drawn>.5,"seen to be drawn")
		await until(func():return bow.spent.any(func(shot):return shot.end==Archery.BUTT and shot.butt.at==straw),"seen to hit the same straw")
		if bow.bow or bow.arrows!=Archery.QUIVER:
			printerr("FAIL watching gives nobody a bow")
			quit(1)
			return
		mark("Thornsaw")
		await until(func():return net.others[buddy].bow==null,"seen put away")
	mark(net.who+"bow")

func press(code: int,down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	coast._unhandled_input(event)

# Staged teleports must not race inputs still crossing a slow link
# (tools/shared.sh with NETEM). Real play never teleports.
func settle():
	await create_timer(.8).timeout

func stage_hunt():
	await until(func():return seen("Mara") and seen("Thorn"),"two travelers ready")
	await settle()
	var w = net.world
	var a = w.people.Mara
	var m = a.fight.motion
	# Deterministic yard. Both clients observe the same three deaths.
	w.habitat.spawn_rng.seed = 328
	w.habitat.populate()
	a.fight.rng.seed = 123
	a.book.rolls.seed = 23
	a.halt()
	var rats := yard(w.habitat)
	# The old yard had room between its nests; here the fourth rat of the
	# malt yard sits out the test so a swing never takes it by chance.
	for s in w.habitat.actors:
		if s.definition.id=="rat" and not s in rats and s.habitat.distance_to(rats[0].habitat)<6:
			s.health = 0
			s.dead_time = -3600.0
	m.point = m.resume(rats[0].habitat+Vector2(-1.7,0))
	w.people.Thorn.halt()
	w.people.Thorn.fight.motion.point = m.resume(rats[0].habitat+Vector2(-2.7,-1))
	var t = w.people.Thorn
	await until(func():return seen("Mararats") and seen("Thornrats") and a.book.rats+t.book.rats==3,"three rats")
	await settle()
	# Over a slow, lossy link Thorn can land a finishing blow first. The inn
	# step checks the payment, so credit Mara with the yard either way.
	a.book.rats = 3
	w.drops.clear()
	# Supply one drop and cut the walks between services.
	a.halt()
	w.people.Thorn.halt()
	w.people.Thorn.fight.motion.point = m.resume(WAIT)
	m.point = beside(m,"host")
	await until(func():return a.book.paid,"paid")
	m.point = beside(m,"factor")
	await until(func():return a.book.bag.has("crown"),"bought")
	# Nobody sells a mantle (0.114.1). This one is from before.
	a.book.add("fern")
	a.changed = true
	await until(func():return a.book.worn.Mantle=="fern","dressed")
	m.point = beside(m,"master")
	await until(func():return a.book.focus=="Renewal","enrolled")
	m.point = beside(m,"factor")
	w.drops[85] = {"point":m.point,"items":["grain"],"until":w.tick+900}
	await until(func():return a.book.glints==4,"paid for grain")
	m.point = beside(m,"care")
	a.fight.player.health = a.fight.player.vitality-7
	w.people.Thorn.fight.motion.point = m.resume(WAIT)
	await create_timer(.75).timeout
	mark("distant")
	await until(func():return seen("spoke") and a.fight.player.health==a.fight.player.vitality,"out of range and healed")
	await settle()
	var s = w.habitat.at_den("ReedSouth")
	s.point = Places.BEAST
	s.home = s.point
	for who in ["Mara","Thorn"]:
		var g = w.people[who]
		g.halt()
		g.fight.motion.point = s.point+Vector2(-1.3 if who=="Mara" else 1.3,0)
		g.fight.rng.seed = 123
	await until(func():return seen("Marakill") and seen("Thornkill"),"first hunt")
	await settle()
	var b = w.people.Thorn
	# Stage the return from Pip. The three-person crossing runs in moonstone.gd.
	b.book.visits.append(b.book.RAW_STONE)
	b.changed = true
	a.halt()
	b.halt()
	m.point = beside(m,"hollow")
	b.fight.motion.point = m.resume(beside(m,"care")+Vector2(-1,-.7))
	await until(func():return a.book.profession=="Fighter" and b.book.stone,"both initiated")
	m.point = DOOR
	b.fight.motion.point = DOOR+Vector2(.9,0)
	await until(func():return seen("Maradoor") and seen("Thorndoor"),"pulled at inn")
	await settle()
	s.point = s.home
	s.health = s.definition.health
	s.dead_time = 0
	s.cooldown = .3
	s.alert = true
	s.quarry = "Mara"
	m.point = s.point+Vector2.LEFT*1.25
	b.fight.motion.point = m.point+Vector2.LEFT*.82
	a.fight.rng.seed = 123
	a.fight.player.balance = 100
	b.fight.player.balance = 100
	a.fight.player.cooldown = 0
	b.fight.player.health = 80
	# As quick as after some lessons, to close a wound while the fight lasts
	# (0.68: a new Healer's hand is slower than that).
	b.fight.player.ally_rate = 5.0
	b.fight.player.ally_cost = 1.2
	await until(func():return seen("Marapair") and seen("Thornpair"),"support earned")
	await settle()
	if b.fight.player.balance<100 or b.fight.player.spirit>=b.fight.player.spirit_max:
		printerr("FAIL support must pay and never swing")
		quit(1)
		return
	a.halt()
	b.halt()
	var water := wend(m)
	m.point = Vector2(water.x-2,3928.6)
	b.fight.motion.point = Vector2(water.x-2,3927.4)
	await until(func():return seen("Maracross") and seen("Thorncross"),"both crossed")
	await settle()
	a.halt()
	b.halt()
	var banks := [m.point,b.fight.motion.point]
	m.point = SPOT
	b.fight.motion.point = SPOT+Vector2(-1.4,-.9)
	await until(func():return seen("Marabow") and seen("Thornbow"),"a bow borrowed, drawn and seen")
	await settle()
	a.halt()
	b.halt()
	m.point = banks[0]
	b.fight.motion.point = banks[1]
	s.point = (m.point+b.fight.motion.point)*.5
	s.began = w.draw.beat(w.tick)
	s.part = {"Mara":[1,s.began],"Thorn":[1,s.began]}
	w.draw.open(s,"queens_amber","Mara")
	await until(func():return (seen("Marawon") and seen("Thornlost")) or (seen("Maralost") and seen("Thornwon")),"exactly one was drawn")
	s.forget_fight()
	a.fight.player.health = 0
	a.fight.player.blow = 10
