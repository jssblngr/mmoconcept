# Run via tools/life.sh only. Exercise the actual entry scene over three processes.
extends SceneTree

const Places = preload("res://tests/places.gd")
var scene
var failures := 0
const DT := 1./60

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	var sandbox := OS.get_environment("LIFE_TEST")
	if not sandbox.begins_with("/tmp/kettlewick.") or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		quit(2)
		return
	run.call_deferred()

func step(direction):
	scene.fight.step(direction,true,DT)
	scene.recover(DT)
	scene.update_actions(DT)

# The old town's walks were short straight lines; in the west region they
# follow the streets (tests/places.gd route), each leg with the old 8 s
# allowance or twice its time at top speed, whichever is longer.
func walk(target: Vector2):
	var legs := Places.route(scene.motion,scene.motion.point,target)
	for n in legs.size():
		var leg: Vector2 = legs[n]
		var near := .15 if n==legs.size()-1 else .5
		var budget := maxi(480,int(scene.motion.point.distance_to(leg)/6.5*60*2))
		for i in budget:
			var point: Vector2 = scene.motion.point
			if point.distance_to(leg)<near:
				break
			step(point.direction_to(leg))
	if legs.is_empty() or scene.motion.point.distance_to(target)>=.15:
		check(false,"walk to %s ended %s"%[target,scene.motion.point])
		return
	scene.stop()

# Where to stand to talk to a resident: just in front of them on open ground.
# For Sella, inside the font's ring where her care works, as (48, 22) was.
func beside(id: String) -> Vector2:
	var place: Vector2 = scene.Residents.PEOPLE[id].place
	if id=="care":
		return place+Vector2(1.45,-.7)
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		if scene.motion.clear_spot(place+offset):
			return place+offset
	return scene.motion.resume(place+Vector2(0,1.25))

func speak(id,key):
	# Something somebody has lost may lie at their feet, and comes first (0.62).
	if scene.lost_here():
		scene.interact()
	scene.interact()
	check(scene.talk.visible and scene.talk.speaker==id,"conversation "+id)
	scene.respond(key)
	scene.respond("leave")

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	var book = scene.book
	var p = scene.fight.player
	var m = scene.motion
	check(book.file==book.SAVE,"real save active")
	var phase := OS.get_cmdline_user_args()[0]
	if phase=="hunt":
		# Since 0.48 each is given its place when somebody first comes near.
		scene.fight.settle_all()
		check(scene.fight.actors.any(func(s): return s.den!=s.habitat),"entry scene scatters wildlife")
		scene.fight.spawn_rng.seed = 328
		scene.fight.populate()
		scene.fight.rng.seed = 123
		book.rolls.seed = 23
		book.profession = "Fighter"
		walk(beside("captain"))
		speak("captain","Endurance")
		scene.manage_lesson("Endurance","train")
		# The malt yard's rats, as the old town's five: five kills, waiting
		# for the four to return when needed.
		var rats: Array = scene.fight.actors.filter(func(s): return s.definition==scene.fight.FORMS.rat)
		rats.sort_custom(func(a,b): return a.habitat.distance_to(m.START)<b.habitat.distance_to(m.START))
		rats = rats.filter(func(s): return s.habitat.distance_to(rats[0].habitat)<6)
		walk(m.resume(rats[0].habitat))
		for round in 4:
			for enemy in rats:
				if book.rats==5 or enemy.health==0:
					continue
				for tick in 500:
					step(m.point.direction_to(enemy.point))
					if enemy.health==0:
						if scene.bundles.any(scene.nearby):
							scene.collect()
						break
			for tick in 1800:
				if book.rats==5 or rats.any(func(s): return s.health>0):
					break
				step(Vector2.ZERO)
		check(book.rats==5 and absf(p.vitality-102.98)<.01 and p.health==100,"passive hunt and improve")
		walk(beside("care"))
		speak("care","aid")
		for i in 700:
			step(Vector2.ZERO)
		check(p.health==p.vitality,"resident healing")
		walk(beside("guard"))
		speak("guard","Poise")
		scene.manage_lesson("Poise","train")
		check(book.lessons.Endurance>40 and book.focus=="Poise","retain investment")
		walk(beside("host"))
		speak("host","pay")
		speak("host","pay")
		check(book.glints==3,"wages once")
		walk(beside("loom"))
		speak("loom","fern")
		check(not book.bag.has("fern") and book.glints==3,"nobody sells a mantle")
		walk(beside("quay"))
		book.glints += 10
		speak("quay","rust")
		check(book.glints==3 and book.change("rust",false),"equip purchase")
		scene.equip()
		check(not book.trade("quay","rust"),"cannot buy worn")
		walk(beside("factor"))
		book.add("grain")
		var supply: int = book.bag.grain
		for i in supply+1:
			speak("factor","grain")
		check(book.glints==3+2*supply and not book.bag.has("grain"),"sell only owned")
		check(not book.trade("master","tide"),"foreign stock")
		var spider = Places.first_beast(scene.fight)
		walk(m.resume(spider.home+Vector2(-3.6,0)))
		for i in 900:
			step(m.point.direction_to(spider.point))
			if spider.health==0:
				break
		check(spider.health==0 and book.lessons.Poise>0,"second hunt")
		walk(m.resume(spider.home+Vector2(-3.6,0)))
		# Rest a little way off on the Highsward green and save there.
		m.point = Places.OPEN
		p.health = 39.25
		p.balance = 18.5
		p.facing = Vector2.LEFT
		p.cooldown = .65
	elif phase=="resume":
		check(m.point==Places.OPEN and p.facing==Vector2.LEFT,"exact position and facing")
		check(p.health==39.25 and p.balance==18.5 and is_equal_approx(p.cooldown,.65),"no free recovery")
		check(book.glints>=2 and book.paid and book.worn.Shirt=="rust" and book.bag.get("flax")==1,"trade and equipment survive")
		# Not counting that they have heard about the Marigold (0.82, services.gd hail).
		check(book.visits.filter(func(id): return id!="hailed").size()==7 and book.focus=="Poise" and absf(p.vitality-102.98)<.01,"discovery and lessons")
		p.health = 0
		scene._physics_process(DT)
	elif phase=="fallen":
		check(p.health==0 and m.point==Places.OPEN,"still fallen")
		scene.go_to_ground()
		check(scene.fight.player.health==25 and m.point.distance_to(preload("res://earth.gd").lap(preload("res://earth.gd").STATUES[0]))<1.5,"explicit wounded return")
		scene.reset(true)
		check(scene.book.visits.is_empty() and scene.book.glints==0 and scene.book.practice==0,"wipe")
	else:
		failures += 1
	print(phase," failures ",failures)
	quit(failures)
