# The peoples in shared play (0.82): a real server and two real clients
# (tools/born.sh). Thorn lands as a Halfling and is one. Mara comes as in the windows
# of Kettlewick.command, ashore at once, as a Human. Then the server makes her
# somebody from before, and she asks Tarn for one more crossing: out of the world,
# aboard, in port, where nothing hurries her, and ashore again as a Knott with all
# she had. Thorn stands by and sees her go and come back. At sea, before he lands, he
# catches the last rat below deck and hears it.
extends "res://tests/ember_peers.gd"

const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Guise = preload("res://guise.gd")
const Plan = preload("res://voyage/plan.gd")
const Voyage = preload("res://voyage/voyage.gd")
const Soundscape = preload("res://audio/soundscape.gd")

func start():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net

func run():
	# Headless runs otherwise go without, and so does a server.
	Soundscape.force = "aboard" in OS.get_cmdline_user_args()
	await start()
	if net.world:
		await serve()
		return
	coast.set_physics_process(false)
	check(coast.births(),"in a world with births")
	if "aboard" in OS.get_cmdline_user_args():
		await until(func(): return coast.voyage!=null and net.phase=="voyage","at sea")
		await rat()
		net.land("halfling_f",Guise.plain("halfling_f"))
	await until(func(): return net.online,"ashore")
	mark(net.who)
	coast.following = true
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	mark(net.who+" done")
	quit()

# Whoever is at sea isn't in the shared world yet, and hears what they do all the same.
func rat():
	coast.disembark()
	var all: int = preload("res://content.gd").data("voyage").rats
	coast.sail(coast.Wardrobe.passage({"stage":Voyage.RATS,"sex":"f","people":"halfling","rats":all-1}))
	var v = coast.voyage
	v.put_at(Vector2(2.65,9.6),Plan.HOLD)
	var ears = coast.get_node("Soundscape")
	for i in 90:
		v.advance(Vector2.ZERO,1./60)
		await physics_frame
	check(not net.online and v.fight.actors.size()==1,"in the hold with a rat, and not in the world")
	coast.following = true
	var last = v.fight.actors[0]
	for i in 60*15:
		if last.health<=0:
			break
		v.advance(v.motion.point.direction_to(last.point),1./60)
		await physics_frame
	coast.stop()
	for i in 20: await physics_frame      # the last blow is still on its way
	var heard: Array = ears.trace.map(func(t): return t[1])
	check(v.stage()==Voyage.REPORT,"caught")
	check(heard.count("rat_die")==1 and heard.count("strike")>=1,"heard to be struck and to squeal: %d, %d" % [heard.count("strike"),heard.count("rat_die")])
	check(heard.has("step_wood"),"and their own feet on the planks")

func fits(vitality: float) -> bool:
	return absf(coast.fight.player.vitality-vitality)<.7

func mara():
	await until(func(): return fits(106) and coast.book.body=="human_m","told that she is a Human")
	mark("human")
	await until(func(): return seen("before") and fits(100),"and then somebody from before")
	await until(func(): return coast.nearby_resident()=="quay","beside Tarn")
	coast.converse("quay")
	await until(func(): return coast.talk.offers.any(func(o): return o[0]==Services.CROSS),"who can be asked")
	coast.respond(Services.CROSS)
	await until(func(): return coast.talk.message==Training.PEOPLES.crossing.warns,"and says what it means")
	coast.respond(Services.CROSS+" yes")
	await until(func(): return coast.voyage!=null and net.phase=="voyage" and coast.voyage.ported(),"aboard again, in port")
	check(not net.online and net.others.is_empty() and net.who=="","and nowhere in the world")
	check(coast.voyage.trip.people=="human" and coast.voyage.trip.sex=="m","as who she is")
	await create_timer(1.0).timeout
	check(coast.voyage!=null and net.phase=="voyage","and nobody sends her ashore before she has chosen")
	mark("aboard")
	await until(func(): return seen("saw her go"),"Thorn sees her gone")
	net.land("zo_f",Guise.plain("zo_f"))
	await until(func(): return net.online and coast.voyage==null and coast.book.body=="zo_f","ashore as a Knott")
	await until(func(): return fits(139),"and as strong as one")
	check(coast.book.bag.get("grain")==7 and coast.book.glints==41 and coast.book.profession=="Fighter","with everything she had")
	mark("back")
	await until(func(): return seen("saw her back"),"seen by others")

func thorn():
	await until(func(): return fits(75) and coast.book.body=="halfling_f","told that she is a Halfling")
	mark("halfling")
	await until(func(): return seen("before") and net.others.has("Mara"),"beside Mara")
	await until(func(): return seen("aboard") and not net.others.has("Mara"),"who is gone")
	mark("saw her go")
	await until(func(): return seen("back") and net.others.has("Mara") and net.others.Mara.samples.back()[1][25]=="zo_f","and comes back a Knott")
	mark("saw her back")

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two landed")
	var m = w.people.Mara
	check(m.book.birth()==Training.PEOPLES.born.human and w.people.Thorn.book.birth()==Training.PEOPLES.born.halfling,"born on the server")
	await until(func(): return seen("human") and seen("halfling"),"and told so")
	m.book.visits.erase(Training.BORN)
	m.book.lessons["Force"] = Training.threshold(20)
	m.book.practice = m.book.lessons.values().reduce(func(a,b): return a+b)
	m.book.profession = "Fighter"
	m.book.bag["grain"] = 7
	m.book.glints = 41
	m.book.apply_training()
	m.changed = true
	var pier: Vector2 = preload("res://residents.gd").PEOPLE.quay.place
	put(m,pier+Vector2(1.2,0),0)
	put(w.people.Thorn,pier+Vector2(3,1),0)
	mark("before")
	await until(func(): return seen("aboard"),"off she goes")
	check(not w.people.has("Mara"),"out of the world")
	await until(func(): return seen("back"),"and back")
	m = w.people.Mara
	check(m.book.birth()==Training.PEOPLES.born.zo and m.book.level("Force")==20 and m.book.bag.get("grain")==7,"born a Knott, with all she had learned")
	check(not m.book.could_cross(true),"she won’t do it twice")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both are done",4800)
