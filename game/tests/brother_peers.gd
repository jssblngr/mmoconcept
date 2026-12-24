# Chum's brother as two real clients meet him (tools/brother.sh). The server
# hurries his mutterings; what each client shows is written down and compared.
extends SceneTree

const Residents = preload("res://residents.gd")
const WHO := "tollbrother"
const LINES := 6
var coast
var net
var root_path := ""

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
		net.play(Vector2.ZERO,1./60)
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
	var he: Dictionary = Residents.PEOPLE[WHO]
	await until(func(): return seen("there") and coast.motion.point.distance_to(he.place)<8,"beside him")
	# What a changed client might send, whatever its own window offers.
	for verb in [["meet",""],["answer","leave"],["answer","gate pay"],["ask","What is your name?"]]:
		net.send(verb[0],WHO,verb[1])
		for i in 20:
			await step()
	check(coast.nearby_resident()=="" and not coast.talk.visible,"nobody to talk to")
	mark(net.who+" ready")
	var heard := []
	var last := ""
	for i in 3600:
		var bubble = coast.murmurs.bubbles.get(WHO)
		if bubble and bubble.text!=last:
			last = bubble.text
			heard.append(last)
		if heard.size()>=LINES:
			break
		await step()
	check(heard.size()==LINES,"heard %d lines" % heard.size())
	mark(net.who+" heard","\n".join(heard)+"\n")
	await until(func(): return seen("Mara heard") and seen("Thorn heard"),"both have")
	quit()

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var life = net.world.folk.lives[WHO]
	var here: Vector2 = Residents.PEOPLE[WHO].home
	net.world.folk.settle(life,here,Vector2.DOWN)
	life.rest = 1e6
	life.quiet = 1e6
	var i := 0
	for who in ["Mara","Thorn"]:
		var g = net.world.people[who]
		g.halt()
		g.fight.motion.ensure_at(here)
		g.fight.motion.point = g.fight.motion.free_spot(here+Vector2(1.5,-2.0-i*2))
		i += 1
	mark("there")
	await until(func(): return seen("Mara ready") and seen("Thorn ready"),"both by him")
	for who in ["Mara","Thorn"]:
		check(net.world.people[who].speaker=="",who+" is speaking to nobody")
	for n in LINES:
		life.quiet = 0.0
		for k in 100:
			await physics_frame
	for k in 1800:
		if seen("Mara heard") and seen("Thorn heard") or seen("stop"):
			break
		await physics_frame
