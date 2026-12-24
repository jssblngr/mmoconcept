# SPOILERS (docs/teachers.md). The lagoon and the pool on the hill in shared
# play: a real server and two real clients (tools/moon.sh). Mara walks over the
# water by night, up the hill and into the pool, and stands still.
# Thorn stands by with a torch at first, puts it out, and sees all of it. Then
# Mara signs out with the light on her and comes back. Last, the server gives her
# ten lessons, and she lights her own. Each goes only by what their own client is
# told.
extends SceneTree

const Moonlight = preload("res://moonlight.gd")
const Training = preload("res://training.gd")
const Places = preload("res://tests/places.gd")
const SHORE := Vector2(1440,5998.5)
const ISLET := Vector2(1440,6041.5)
var coast
var net
var root_path := ""
var again := false

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	again = "again" in OS.get_cmdline_user_args()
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
		if not net.world and net.online:
			net.play(heading.call() if heading.is_valid() else Vector2.ZERO,1./60)
		await physics_frame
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
	mark(net.who+(" again" if again else ""))
	coast.following = true
	if net.who=="Thorn":
		await thorn()
	elif again:
		await back()
	else:
		await mara()
	mark(net.who+(" back" if again else " done"))
	quit()

func toward(at: Vector2) -> Vector2:
	var way: Vector2 = at-coast.motion.point
	return way.normalized()*clampf(way.length()*1.1,.2,.7) if way.length()>.15 else Vector2.ZERO

func pool() -> Vector2:
	return coast.pool_view.centre

func mine() -> float:
	return coast.hero.moon.shown[0] if coast.hero.moon and coast.hero.moon.shown else 0.0

func said(line: String) -> bool:
	return coast.fight.events.any(func(e): return line in str(e))

func mara():
	await until(func(): return seen("ready") and coast.motion.point.distance_to(SHORE)<3 and coast.lagoon.open,"on the shore, and told that there is a way")
	await until(func(): return coast.motion.point.distance_to(ISLET)<.5,"over the water alone",1500,func(): return toward(ISLET))
	check(coast.lagoon_view.rocks.visible,"with the rocks to be seen")
	for spot in Places.route(coast.motion,coast.motion.point,pool()+Vector2(0,-3.5),20.0):
		await until(func(): return coast.motion.point.distance_to(spot)<.5,"up the hill",1500,func(): return toward(spot))
	check(not coast.hero.moon and coast.pool_view.eggs==0.0,"nothing is to be seen of the pool yet")
	await until(func(): return coast.motion.point.distance_to(pool())<.2,"wading in",900,func(): return toward(pool()))
	coast.following = false
	mark("in")
	await until(func(): return coast.pool_view.eggs>.5,"standing there while somebody holds a torch, the eggs try",1200)
	await until(func(): return coast.pool_view.eggs==0.0,"and shrink back",300)
	await until(func(): return seen("held"),"until the other has seen it",1200)
	check(coast.pool_view.eggs<.7 and mine()==0.0,"which spoils it")
	mark("spoilt")
	# A client that says it has some already, and that asks for it.
	coast.book.moon.left = 200.0
	for word in ["moon","pool","glow"]:
		net.send(word,"moonlight","on")
	await until(func(): return coast.pool_view.eggs>.95,"the eggs brighten",3600)
	check(mine()==0.0,"and nothing has climbed yet")
	await until(func(): return mine()>.4 and mine()<.7,"the blue climbs",1800)
	await until(func(): return said(Moonlight.POOL.given),"the log says so",2400)
	await until(func(): return mine()==1.0 and coast.hero.moon.reach>8,"and it is on them",300)
	coast.following = true
	await until(func(): return coast.motion.point.distance_to(pool())>8,"down the hill in it",1200,func(): return toward(pool()+Vector2(0,-12)))
	check(coast.moonlit(coast.motion.point+Vector2(2,0)),"what is near is lit by it")
	mark("shining")
	await until(func(): return seen("seen"),"until the other has seen it")

func thorn():
	await until(func(): return seen("ready") and coast.motion.point.distance_to(pool())<9,"on the hill")
	coast.following = false
	net.send("wear","torch","left")
	await until(func(): return coast.book.holding("torch")=="Left","with a torch")
	await until(func(): return seen("in"),"somebody wades in",7200)
	var most := 0.0
	for i in 600:
		net.play(Vector2.ZERO,1./60)
		await physics_frame
		most = maxf(most,coast.pool_view.eggs)
	check(most>.5 and most<.7,"beside a torch the eggs only try (%.2f)" % most)
	mark("held")
	await until(func(): return seen("spoilt"),"and they see it too")
	net.send("wear","torch","off")
	await until(func(): return coast.book.holding("torch")=="","the torch goes out")
	await until(func(): return coast.pool_view.eggs>.95,"seen from beside it, the eggs brighten",3600)
	var other = func(): return net.others.Mara if net.others.has("Mara") else null
	await until(func(): return other.call() and other.call().moon and other.call().moon.level>.3 and other.call().moon.level<.8,"the blue climbs up them",1800)
	await until(func(): return other.call().moon.level>=1.0,"to the top",1500)
	check(mine()==0.0 and not said(Moonlight.POOL.given),"and none of it is on whoever only looked")
	await until(func(): return seen("shining") and other.call().point.distance_to(pool())>7,"and goes down the hill with them",1800)
	check(other.call().moon.level>=1.0 and coast.moonlit(other.call().point+Vector2(1,1)),"lighting the way for others as well")
	mark("seen")
	await until(func(): return not net.others.has("Mara"),"they are gone",1800)
	await until(func(): return other.call() and other.call().moon and other.call().moon.level>0,"and come back with it still on them",3600)
	mark("seen again")
	await until(func(): return seen("own") and other.call().moon.level>=1.0 and absf(other.call().moon.reach-Moonlight.OWN.reach)<.06,"a light of their own, eight metres of it",3600)
	check(coast.moonlit(other.call().point+Vector2(1,1)),"which is moonlight like the pool’s")
	# Asking for one doesn't give one.
	net.send("light","","on")
	for i in 90:
		net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(mine()==0.0 and not coast.book.own_light() and not said(Moonlight.COLD.feels),"asking brings nobody one, nor the cold")
	mark("own seen")
	await until(func(): return other.call().moon.level<=0.0,"and out it goes",1800)
	mark("dark seen")

func back():
	await until(func(): return mine()==1.0,"it is still there")
	check(not said(Moonlight.POOL.given),"and is not given twice")
	check(not coast.book.own_light() and not coast.bar.shown("still"),"nothing tells of more")
	await until(func(): return seen("seen again"),"until the other has seen it")
	await until(func(): return seen("taught") and coast.book.own_light(),"ten lessons",1800)
	await until(func(): return mine()==0.0,"with none of the pool’s left",600)
	check(coast.bar.shown("still") and not coast.book.lit_up(),"it is on the sixth key")
	coast.bar.number(6,false)
	await until(func(): return coast.book.lit_up() and mine()==1.0,"which lights it",600)
	await until(func(): return said(Moonlight.COLD.feels) and coast.fight.player.cold,"and it is cold",300)
	var had: float = coast.fight.player.spirit
	mark("own")
	await until(func(): return seen("own seen"),"until the other has seen it")
	check(coast.fight.player.spirit<had-1 and coast.hud.lender==coast.book.own_light(),"their own client sees Spirit go (%.1f, %.1f)" % [had,coast.fight.player.spirit])
	coast.bar.number(6,false)
	await until(func(): return not coast.book.lit_up() and mine()==0.0,"and the same key puts it out",600)
	check(coast.fight.player.cold,"it stays cold")
	await until(func(): return seen("dark seen"),"until the other has seen that")

func serve():
	var w = net.world
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined",7200)
	var m = w.people.Mara
	var t = w.people.Thorn
	put(m,SHORE)
	put(t,w.pool.centre+Vector2(-1.5,-6))
	mark("ready")
	await until(func(): return seen("shining"),"on the server",14400)
	check(m.book.moon.left>80 and m.book.moon.left<=Moonlight.GIFT.lasts and not t.book.moon.left,"as long as everybody’s, whatever the client said (%.0f s)" % m.book.moon.left)
	await until(func(): return seen("Mara done") and not w.people.has("Mara"),"signed out",3600)
	var kept: float = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara"))).moon.left
	await until(func(): return seen("Mara again"),"and in again",3600)
	check(absf(w.people.Mara.book.moon.left-kept)<3,"with what was left (%.0f s, %.0f s)" % [kept,w.people.Mara.book.moon.left])
	await until(func(): return seen("seen again"),"seen",3600)
	m = w.people.Mara
	var skill: String = Moonlight.LESSON.skill
	m.book.moon.left = 0.0
	m.book.lessons[skill] = Training.threshold(10)
	m.book.materials[skill] = 10
	m.book.starts[skill] = 6
	m.book.practice += m.book.lessons[skill]
	m.book.apply_training()
	m.fight.player.spirit = m.fight.player.spirit_max
	m.changed = true
	mark("taught")
	await until(func(): return seen("own") and m.book.moon.on,"their own",3600)
	await until(func(): return seen("dark seen") and not m.book.moon.on and m.book.moon.cold>590,"out again, and cold",3600)
	check(not t.book.moon.on and t.book.moon.cold==0.0,"nobody else")
	await until(func(): return seen("Mara back") and seen("Thorn done"),"both are done",3600)

func put(g,at: Vector2):
	g.halt()
	g.fight.motion.ensure_at(at)
	g.fight.motion.storey = 0
	g.fight.motion.point = at
	g.dirty = true
