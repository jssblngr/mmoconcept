# The coal and the lighthouse in shared play (0.62): a real server and two real
# clients (tools/ember.sh). Mara stands in the hall with a coal that is awake,
# Thorn is up at the glass. Each goes only by what their own client is told.
# Then both are Healers, Mara goes home the hard way, and Thorn lights her
# ember from theirs. Last (0.68), Mara runs out of Spirit beside Thorn, who is
# hurt, lets go, presses again and gives of herself. And Thorn, as a Fighter
# with a small ember (0.80), mends Mara a little.
extends SceneTree

const Coal = preload("res://coal.gd")
const Lighthouse = preload("res://world/pieces/lighthouse.gd")
const GREEN := Vector2(1440,3925)
var coast
var net
var root_path := ""

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

func mark(label: String):
	var f := FileAccess.open(root_path+"/"+label,FileAccess.WRITE)
	f.store_string("")
	f.close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func play(heading:=Vector2.ZERO):
	if net.online:
		net.play(heading,1./60)
	await physics_frame

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		mark("failed")
		quit(1)

func until(test: Callable,label: String,most:=1800,heading:=Callable()):
	for i in most:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if test.call():
			print("Pass ",label," (%.0f s)" % (i/60.0))
			return
		if net.world:
			await physics_frame
		else:
			await play(heading.call() if heading.is_valid() else Vector2.ZERO)
	check(false,label+" at %s" % coast.motion.point)
	await process_frame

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
	coast.following = true
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	mark(net.who+" done")
	quit()

func toward(at: Vector2) -> Vector2:
	var way: Vector2 = at-coast.motion.point
	return way.normalized()*clampf(way.length()*1.1,.2,.7) if way.length()>.15 else Vector2.ZERO

func glass() -> Array:
	return coast.lighthouse_view.glass_state

func to_the_light() -> Vector2:
	return toward(coast.lighthouse_view.centre+coast.lighthouse_view.light_at()) if glass().size()==6 else Vector2.ZERO

func to_the_gleam() -> Vector2:
	return toward(coast.lighthouse_view.centre+Lighthouse.way(glass()[2],2.7)) if glass().size()==6 and glass()[2]>=0 else Vector2.ZERO

func mara():
	await until(func(): return seen("tower") and coast.motion.point.distance_to(coast.lighthouse_view.centre)<6 and coast.motion.storey==0,"in the hall")
	await until(func(): return coast.book.coal_title()==Coal.DATA.coal[-1].title,"told that the coal is awake")
	await until(func(): return glass().size()==6 and glass()[0]>.6,"told that light comes down")
	await until(func(): return glass().size()==6 and glass()[4]>.4,"the coal grows hot",4800,to_the_light)
	await until(func(): return Coal.lit(coast.book),"and is lit",4800,to_the_light)
	check(coast.book.coal_title()=="","it is no coal any more")
	mark("lit")
	await until(func(): return seen("healers") and coast.book.profession=="Healer" and coast.motion.point.distance_to(GREEN)<8,"a Healer on the green")
	check(coast.book.ember()>0,"whose ember burns")
	mark("ready to fall")
	await until(func(): return seen("fell") and coast.fight.player.health<=0,"down")
	net.send("return")
	await until(func(): return coast.book.dark and coast.fight.player.health>0,"home again, and the ember is dark")
	mark("dark")
	await until(func(): return not coast.book.dark,"lit again from another’s")
	mark("Mara lit")
	await until(func(): return seen("spent") and coast.fight.player.spirit<1 and net.others.has("Thorn"),"out of Spirit beside somebody hurt")
	var to_thorn := func(): return coast.motion.point.direction_to(net.others.Thorn.point)
	var giving: Dictionary = coast.book.Training.GIVING
	coast.following = true      # they fell since they last walked
	await until(func(): return giving.spent in coast.fight.events,"the hand lets go",600,to_thorn)
	var hp: float = coast.fight.player.health
	for i in 90:
		await play(to_thorn.call())
	check(coast.fight.player.beats==0 and hp-coast.fight.player.health<.5,"and going on pressing costs nothing")
	coast.following = false
	for i in 20:
		await play()
	coast.following = true
	await until(func(): return coast.fight.player.giving>0 and coast.fight.player.beats>=3,"pressed again, three heartbeats",600,to_thorn)
	check(giving.yours in coast.fight.events and hp-coast.fight.player.health>9,"of her own Health")
	coast.following = false
	for i in 40:
		await play()
	hp = coast.fight.player.health
	for i in 60:
		await play()
	check(coast.fight.player.giving==0 and coast.fight.player.health==hp,"until she lets go")
	mark("Mara gave")
	await until(func():
		var state = net.others.Thorn.state if net.others.has("Thorn") else null
		return seen("small") and state and state.ember>.2 and state.ember<.5,"sees how small Thorn’s ember is")
	hp = coast.fight.player.health
	await until(func(): return coast.fight.player.health>hp+4,"and is mended by it all the same",2400)
	mark("Mara mended")

func thorn():
	await until(func(): return seen("tower") and coast.motion.storey==Lighthouse.GALLERY,"on the gallery")
	await until(func(): return glass().size()==6 and glass()[2]>=0,"told where the gleam is")
	await until(func(): return seen("lit"),"holding the glass until it is done",9600,to_the_gleam)
	await until(func(): return seen("healers") and coast.book.profession=="Healer","a Healer as well")
	await until(func(): return seen("together") and net.others.has("Mara"),"beside Mara")
	await until(func(): return seen("Mara lit"),"holding the ember to hers",1200,func(): return coast.motion.point.direction_to(net.others.Mara.point))
	coast.following = false
	var hurt := [0.0]
	await until(func():
		hurt[0] = coast.fight.player.health
		return seen("spent") and hurt[0]<60,"hurt, beside Mara")
	await until(func():
		var state = net.others.Mara.state
		return state.giving>0 and state.for_me and state.beats>=3,"told that Mara gives of herself, and to them",3600)
	check(coast.fight.player.health>hurt[0]+3,"and feels it")
	await until(func(): return seen("Mara gave"),"and when she stops")
	await until(func(): return seen("small") and coast.book.profession=="Fighter" and coast.book.has_ember(),"a Fighter with an ember")
	check(coast.book.ember()>.2 and coast.book.ember()<.5 and coast.fight.player.spirit_rate>0,"which is small (%.2f)" % coast.book.ember())
	coast.following = true
	await until(func(): return seen("Mara mended"),"pressing toward Mara",2400,func(): return coast.motion.point.direction_to(net.others.Mara.point))

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var m = w.people.Mara
	var t = w.people.Thorn
	m.book.profession = "Traveller"
	m.book.coal = Coal.enough()
	m.changed = true
	put(m,w.glass.centre+Vector2(-1.5,-1.5),0)
	put(t,w.glass.centre+Lighthouse.way(170,2.7),Lighthouse.GALLERY)
	mark("tower")
	await until(func(): return seen("lit"),"lit on the server too",12000)
	check(Coal.lit(m.book) and not Coal.lit(t.book),"and only hers")
	for g in [m,t]:
		g.book.profession = "Healer"
		g.book.visits.erase(Coal.LIT)
		g.book.show_stone(true)
		g.changed = true
	put(m,GREEN,0)
	put(t,GREEN+Vector2(5,0),0)
	mark("healers")
	await until(func(): return seen("ready to fall"),"Mara is ready")
	m.fight.player.health = 0
	m.dirty = true
	mark("fell")
	await until(func(): return seen("dark"),"gone home")
	check(m.book.dark and not t.book.dark,"only hers is dark")
	put(m,GREEN,0)
	put(t,GREEN+Vector2(1.2,0),0)
	mark("together")
	await until(func(): return seen("Mara lit"),"lit again")
	check(not m.book.dark,"and it burns on the server")
	put(m,GREEN,0)
	put(t,GREEN+Vector2(.82,0),0)
	m.fight.player.spirit = 0
	m.fight.player.quiet = 3
	m.fight.player.health = m.fight.player.vitality
	t.fight.player.health = 30
	m.dirty = true
	t.dirty = true
	mark("spent")
	await until(func():
		if seen("Mara gave") and not seen("small"):
			small(m,t)
		# Whatever comes back by itself is taken again, so that it stays out.
		if m.fight.player.beats==0:
			m.fight.player.spirit = minf(m.fight.player.spirit,.5)
		return seen("Mara done") and seen("Thorn done"),"both are done",4800)
	check(m.fight.player.health>1 and t.fight.player.health>30,"both on their feet")
	check(t.book.profession=="Fighter" and t.fight.player.spirit<t.fight.player.spirit_max,"and it cost Thorn some Spirit")

func small(m,t):
	var T = t.book.Training
	t.book.profession = "Fighter"
	t.book.visits.append(Coal.LIT)
	t.book.lessons.merge({"Force":T.threshold(40),"Mending":T.threshold(40),"Kindling":T.threshold(30)},true)
	t.book.practice = 0
	for skill in t.book.lessons:
		t.book.practice += t.book.lessons[skill]
	t.book.apply_training()
	t.book.show_stone(true)
	t.fight.player.health = t.fight.player.vitality
	t.fight.player.spirit = t.fight.player.spirit_max
	t.changed = true
	t.dirty = true
	put(m,GREEN,0)
	put(t,GREEN+Vector2(.82,0),0)
	m.fight.player.health = 30
	mark("small")

func put(g,at: Vector2,level: int):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = level
	g.fight.motion.point = at
	g.dirty = true
