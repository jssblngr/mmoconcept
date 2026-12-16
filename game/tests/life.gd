# Run via tools/life.sh only. Exercise the actual entry scene over three processes.
extends SceneTree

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

func walk(target: Vector2):
	for i in 480:
		var point: Vector2 = scene.motion.point
		if point.distance_to(target)<.15:
			scene.stop()
			return
		step(point.direction_to(target))
	check(false,"walk to %s ended %s"%[target,scene.motion.point])

func speak(id,key):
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
		check(scene.fight.actors.any(func(s): return s.den!=s.habitat),"entry scene scatters wildlife")
		scene.fight.spawn_rng.seed = 328
		scene.fight.populate()
		scene.fight.rng.seed = 123
		book.rolls.seed = 23
		walk(Vector2(38,20.7))
		book.profession = "Fighter"
		walk(Vector2(37,16.25))
		speak("captain","Endurance")
		scene.manage_lesson("Endurance","train")
		walk(Vector2(38,20.7))
		walk(Vector2(50,22))
		for i in range(2,7):
			var enemy = scene.fight.actors[i]
			for tick in 500:
				step(m.point.direction_to(enemy.point))
				if enemy.health==0:
					if scene.bundles.any(scene.nearby):
						scene.collect()
					break
		check(book.rats==5 and p.vitality==108 and p.health==100,"passive hunt and improve")
		walk(Vector2(48,22))
		speak("care","aid")
		for i in 700:
			step(Vector2.ZERO)
		check(p.health==108,"resident healing")
		walk(Vector2(38,20.7))
		walk(Vector2(33,16.25))
		speak("guard","Poise")
		scene.manage_lesson("Poise","train")
		check(book.lessons.Endurance>40 and book.focus=="Poise","retain investment")
		walk(Vector2(29.55,21))
		walk(Vector2(29.55,24.15))
		speak("host","pay")
		speak("host","pay")
		check(book.glints==3,"wages once")
		walk(Vector2(29.55,21))
		walk(Vector2(22,21))
		book.visits.append("pattern")
		speak("loom","fern")
		check(book.change("fern",false),"equip purchase")
		scene.equip()
		check(not book.trade("loom","fern"),"cannot buy worn")
		walk(Vector2(40,21))
		book.add("grain")
		var supply: int = book.bag.grain
		for i in supply+1:
			speak("factor","grain")
		check(book.glints==2*supply and not book.bag.has("grain"),"sell only owned")
		check(not book.trade("master","tide"),"foreign stock")
		walk(Vector2(50,22))
		walk(Vector2(50,36))
		var spider = scene.fight.spiders[0]
		for i in 900:
			step(m.point.direction_to(spider.point))
			if spider.health==0:
				break
		check(spider.health==0 and book.lessons.Poise>0,"second hunt")
		walk(Vector2(50,36))
		walk(Vector2(50,31))
		m.point = Vector2(50,31)
		p.health = 39.25
		p.balance = 18.5
		p.facing = Vector2.LEFT
		p.cooldown = .65
	elif phase=="resume":
		check(m.point==Vector2(50,31) and p.facing==Vector2.LEFT,"exact position and facing")
		check(p.health==39.25 and p.balance==18.5 and is_equal_approx(p.cooldown,.65),"no free recovery")
		check(book.glints>=2 and book.paid and book.worn.Mantle=="fern" and not book.bag.has("ember"),"trade and equipment survive")
		check(book.visits.size()==7 and book.focus=="Poise" and p.vitality==108,"discovery and lessons")
		p.health = 0
		scene._physics_process(DT)
	elif phase=="fallen":
		check(p.health==0 and m.point==Vector2(50,31),"still fallen")
		scene.interact()
		check(scene.fight.player.health==25 and m.point==m.START,"explicit wounded return")
		scene.reset(true)
		check(scene.book.visits.is_empty() and scene.book.glints==0 and scene.book.practice==0,"wipe")
	else:
		failures += 1
	print(phase," failures ",failures)
	quit(failures)
