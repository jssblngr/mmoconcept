# Barrow as two real clients meet him (tools/coach.sh): walking, lying there, and put back
# on his feet by the one who is a Healer.
extends SceneTree

const Residents = preload("res://residents.gd")
const Haul = preload("res://haul.gd")
const Clock = preload("res://clock.gd")
const WHO := "carrier"
var coast
var net
var root_path := ""
var press := false
var me: Dictionary = Residents.PEOPLE[WHO]

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

func mark(label: String,words:=""):
	var f := FileAccess.open(root_path+"/"+label,FileAccess.WRITE)
	f.store_string(words)
	f.close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func step():
	if not net.get("world") and net.online:
		coast.following = press
		net.play(coast.motion.point.direction_to(me.place) if press else Vector2.ZERO,1./60)
		coast.neighbors.day = coast.clock.day
		coast.neighbors.animate(coast.motion.point,1./60)
	await physics_frame

func until(test: Callable,label: String):
	for i in 1800:
		if test.call():
			print("Pass ",label)
			return
		await step()
	check(false,label)

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		await serve()
		return
	coast.set_physics_process(false)
	await until(func(): return net.online,"join")
	mark(net.who)
	check(coast.coach==null,"a client doesn't decide where he is")
	await until(func(): return seen("there") and me.walking and coast.motion.point.distance_to(me.place)<9,"walking beside him")
	coast.neighbors.somebody(WHO)
	var from: Vector2 = me.place
	for i in 120:
		await step()
	check(me.place.distance_to(from)>1.0 and me.place.distance_to(from)<6.0,"he goes on (%.1f m)" % me.place.distance_to(from))
	var coach = coast.neighbors.carts.get(WHO)
	check(coach!=null and coach.visible and coach.driver.hold>.9 and coach.rolled>0,"with his coach")
	check(coach.aboard==Haul.aboard(900,true,coast.clock.day,coach.SEATS.size()+1,0),"and everybody on it (%d)" % coach.aboard)
	# What a changed client might ask for.
	net.send("use","bandage")
	net.send("answer","quartermaster","bandage")
	net.send("answer",WHO,"leave")
	mark(net.who+" walked")
	await until(func(): return seen("down") and me.fallen,"he has fallen")
	check(me.solid and not me.walking,"and lies in the road")
	for i in 90:
		await step()
	check(coast.neighbors.actors[WHO].fallen==1.0 and coach.driver.hold==0.0,"which can be seen")
	coast.hud.healer = net.who=="Mara"
	check(("raise" in coast.down_here()) and (("Press" in coast.down_here())==(net.who=="Mara")),"and is told: "+coast.down_here())
	mark(net.who+" found")
	if net.who=="Mara":
		await until(func(): return seen("healer"),"by him")
		press = true
	await until(func(): return not me.fallen,"he is up again")
	press = false
	await until(func(): return me.walking,"and goes on")
	check(coast.book.bag.get("bandage",0)==0,"nothing was given to whoever only asked")
	mark(net.who+" done")
	await until(func(): return seen("Mara done") and seen("Thorn done"),"both have")
	quit()

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var w = net.world
	w.clock.running = false
	w.clock.day = 100+9.0/24
	w.clock.hour = 9.0
	w.habitat.only([])
	var here := Haul.point(Haul.when(w.clock.day).s)
	var ready_ := false
	var lay := false
	var up := false
	w.people.Mara.book.profession = "Healer"
	w.people.Mara.book.stone = true
	w.people.Mara.book.apply_training()
	for k in 60*70:
		w.clock.day += 1.0/60/Clock.DAY
		w.clock.hour = fposmod(w.clock.day,1.0)*24.0
		if not ready_:
			var i := 0
			for who in ["Mara","Thorn"]:
				var g = w.people[who]
				g.halt()
				g.fight.motion.ensure_at(here)
				g.fight.motion.point = g.fight.motion.free_spot(here+Vector2(5.0,3.0+i*2))
				i += 1
			mark("there")
			ready_ = true
		if not lay and seen("Mara walked") and seen("Thorn walked"):
			var p = w.coach.fight.player
			p.health = 0
			p.blow = 40
			w.coach.hurt(1)
			lay = true
			var i := 0
			for who in ["Mara","Thorn"]:
				w.people[who].fight.motion.point = me.place+Vector2(1.0+i,2.0)
				i += 1
			mark("down")
		if lay and not seen("healer") and seen("Mara found") and seen("Thorn found"):
			var m = w.people.Mara.fight.motion
			m.point = me.place+Vector2(-1.4,0)
			mark("healer")
		if lay and not up and not w.coach.lies():
			up = true
			check(w.coach.short.since<w.clock.day and w.coach.short.raised<=w.clock.day,"raised, and written down: %s" % w.coach.short)
			# Near him while he is hurt, they would keep him: he hopes for a Healer.
			for who in ["Mara","Thorn"]:
				w.people[who].fight.motion.point = me.place+Vector2(0,4.0)
			check(w.news.any(func(n): return n.kind=="raised" and n.words.get("who","")=="Barrow"),"and talked of")
		if seen("Mara done") and seen("Thorn done") or seen("stop"):
			break
		await physics_frame
	check(up,"a Healer raised him")
	# Their goodbyes need somebody to hear them.
	for k in 600:
		if w.people.is_empty():
			break
		await physics_frame
	quit()
