# A torch in shared play: a real server and two real clients (tools/torches.sh). Mara's
# burns down while Thorn stands beside it with a fresh one. Both have to see the same
# of it. She lights the next from it, lets that one go out, signs out and comes back.
# Each goes only by what their own client is told.
extends SceneTree

const Torch = preload("res://torch.gd")
const HERE := Vector2(1440,3990)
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

func until(test: Callable,label: String,most:=1800):
	for i in most:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if test.call():
			print("Pass ",label," (%.0f s)" % (i/60.0))
			return
		if not net.world and net.online:
			net.play(Vector2.ZERO,1./60)
		await physics_frame
	check(false,label)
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
	if net.who=="Thorn":
		await thorn()
	elif again:
		await back()
	else:
		await mara()
	mark(net.who+(" back" if again else " done"))
	quit()

func gives() -> float:
	return coast.hero.torch.told if coast.hero.torch else 0.0

func said(line: String) -> bool:
	return coast.fight.events.any(func(e): return line==str(e))

func mara():
	await until(func(): return seen("ready"),"side by side")
	check(coast.book.torches()==3,"three of them")
	coast.toggle_torch(false)
	await until(func(): return gives()==1.0,"F lights one, and it gives all it can")
	mark("lit")
	for part in [["low",Torch.BURNS*.88],["guttering",Torch.BURNS-Torch.GUTTERS]]:
		var goal := Torch.gives(part[1]+2)
		await until(func(): return seen(part[0]) and absf(gives()-goal)<.03,"%s: my own gives %.3f" % [part[0],goal],1800)
		mark("mine "+part[0])
	await until(func(): return said(Torch.GUTTERING) and coast.book.torch_stage()==Torch.STUB,"told that it gutters")
	# A client that says it has all the time in the world.
	coast.book.burned = 0.0
	net.send("wear","torch","fresh")
	await until(func(): return seen("Thorn saw it gutter"),"until the other has seen it")
	coast.toggle_torch(false)
	await until(func(): return gives()==1.0 and coast.book.torches()==2 and coast.book.holding("torch")=="Left","F lights the next from it")
	mark("next")
	await until(func(): return coast.book.holding("torch")=="" and said(Torch.OUT_MORE),"that one burns out")
	check(coast.book.torches()==1,"and one is left")
	coast.toggle_torch(false)
	await until(func(): return coast.book.holding("torch")=="Left","lit")
	mark("last")
	await until(func(): return seen("kept") and gives()<.9,"it has burned a good while")

func thorn():
	await until(func(): return seen("ready"),"side by side")
	coast.toggle_torch(false)
	var hers = func(): return net.others.Mara.torch.told if net.others.has("Mara") and net.others.Mara.torch else 0.0
	await until(func(): return seen("lit") and hers.call()==1.0,"hers burns brightly")
	for part in [["low",Torch.BURNS*.88],["guttering",Torch.BURNS-Torch.GUTTERS]]:
		var goal := Torch.gives(part[1]+2)
		await until(func(): return seen(part[0]) and absf(hers.call()-goal)<.03,"%s: hers gives %.3f" % [part[0],goal])
	check(Torch.guttering(hers.call()) and gives()==1.0,"it gutters, and mine is as it was")
	mark("Thorn saw it gutter")
	await until(func(): return seen("next") and hers.call()==1.0,"the next one is bright")
	await until(func(): return hers.call()==0.0,"and out it goes")
	check(not said(Torch.OUT_MORE) and not said(Torch.GUTTERING),"nobody tells me about hers")
	await until(func(): return hers.call()>0,"another")
	await until(func(): return seen("Mara back"),"until she has come back",3600)

func back():
	await until(func(): return coast.book.holding("torch")=="Left" and absf(gives()-Torch.gives(1600))<.03,"still in the hand, as far burned as it was")
	check(coast.book.torches()==1,"the last one")

func serve():
	var w = net.world
	await until(func(): return w.people.has("Mara") and w.people.has("Thorn"),"both are in",7200)
	var m = w.people.Mara
	for g in [m,w.people.Thorn]:
		g.halt()
		g.fight.motion.ensure_at(HERE)
		g.fight.motion.storey = 0
		g.fight.motion.point = HERE+Vector2(0,2.0*float(g!=m))
	mark("ready")
	await until(func(): return seen("lit") and m.book.holding("torch")=="Left","lit",3600)
	m.book.burned = Torch.BURNS*.88
	mark("low")
	await until(func(): return seen("mine low"),"low",3600)
	m.book.burned = Torch.BURNS-Torch.GUTTERS-1
	mark("guttering")
	await until(func(): return seen("next"),"the next",3600)
	check(m.book.burned<5 and m.book.torches()==2,"a fresh one, whatever the client said (%.0f s)" % m.book.burned)
	m.book.burned = Torch.BURNS-3
	await until(func(): return seen("last"),"the last",3600)
	m.book.burned = 1600.0
	mark("kept")
	await until(func(): return seen("Mara done") and not w.people.has("Mara"),"signed out",3600)
	var kept: float = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara"))).get("burned",0.0)
	check(kept>=1600 and kept<1640,"written down (%.0f s)" % kept)
	mark("may come")
	await until(func(): return seen("Mara again"),"in again",3600)
	check(absf(w.people.Mara.book.burned-kept)<5,"with what was left (%.0f s, %.0f s)" % [kept,w.people.Mara.book.burned])
	await until(func(): return seen("Mara back") and seen("Thorn done"),"both are done",3600)
