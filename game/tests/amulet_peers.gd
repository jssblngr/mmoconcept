# The moonstone amulet of a closed beta in shared play (tools/amulet.sh), through the player's own
# windows: there as they come, still on after Varn's pledge, not to be passed on, and a spent
# set that trains again. The host then takes their ranks back while they play, and ends the beta.
extends SceneTree

const Amulet = preload("res://amulet.gd")
const Residents = preload("res://residents.gd")
const Training = preload("res://training.gd")
const WHO := "Mara"
var coast
var net
var root_path := ""
var later := false            # the second server, after the beta

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	later = "later" in OS.get_cmdline_user_args()
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		quit(1)

func until(test: Callable,label: String):
	for i in 1800:
		if test.call():
			print("Pass ",label)
			return
		if not net.get("world") and net.online:
			net.play(Vector2.ZERO,1./60)
			coast.update_actions(1./60)
		await physics_frame
	check(false,label)

func wait(steps: int):
	for i in steps:
		await until(func(): return true,"")

func click(value: Array,panel=coast.panel):
	panel.queue_redraw()
	await process_frame
	await process_frame
	var rect = panel.controls.find_key(value)
	check(rect!=null,"there is %s to click on" % [value])
	if rect==null:
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = rect.get_center()
	panel._gui_input(e)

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
	mark("here later" if later else "here")
	if later:
		await afterwards()
	else:
		await play()
	quit()

func play():
	var b = coast.book
	var panel = coast.panel
	var varn: String = Training.CHAMPION.resident
	check(b.profession=="Traveller" and b.worn.Neck==Amulet.ITEM and Amulet.helps(b),"somebody new, with the amulet on")
	await until(func(): return seen("by Varn") and coast.motion.point.distance_to(Residents.PEOPLE[varn].place)<2.5,"by Varn")
	coast.interact()
	await until(func(): return coast.talk.visible and coast.talk.speaker==varn,"he says hello")
	coast.respond("Fighter")
	await until(func(): return coast.talk.message==Training.CHAMPION.terms,"what it means")
	coast.respond("pledge Fighter")
	await until(func(): return b.profession=="Fighter" and b.worn.Neck==Amulet.ITEM and Amulet.helps(b),"a Fighter, and still with it on")
	coast.talk.hide()
	panel.open("satchel")
	panel.selected = Amulet.ITEM
	await click([Amulet.ITEM,"bare"])
	await until(func(): return b.bag.get(Amulet.ITEM)==1 and not Amulet.helps(b),"off")
	panel.selected = Amulet.ITEM
	panel.queue_redraw()
	await process_frame
	await process_frame
	check(panel.controls.find_key([Amulet.ITEM,"one"])==null,"nothing there to set it down with")
	for way in ["one","all"]:
		net.send("drop",Amulet.ITEM,way)
	await wait(40)
	check(b.bag.get(Amulet.ITEM)==1,"and asking for it all the same does nothing")
	await click([Amulet.ITEM,"wear"])
	await until(func(): return Amulet.helps(b),"on again")
	mark("worn")
	await until(func(): return seen("spent") and b.exhausted=="Poise","a set of theirs has run out")
	coast.open_page("ledger")
	check(coast.windows.skills.visible,"the ledger has its own window")
	await click(["Poise","train"],coast.windows.skills)
	await until(func(): return b.focus=="Poise" and b.exhausted=="" and b.ledger_rows()[0][2]==0,"and is fresh again without Kest")
	mark("trained")
	await until(func(): return not net.online and coast.net.gate.visible,"the host takes their ranks")
	check(str(coast.net.gate.status.text).contains("taken back your ranks"),"and says so: %s" % [coast.net.gate.status.text])

func afterwards():
	var b = coast.book
	check(b.profession=="Fighter" and b.worn.Neck==Amulet.ITEM and b.glints==31 and b.visits.has("tollkeeper"),"still who they were, with all they had")
	check(not Amulet.works(b) and b.ledger_rows().is_empty() and b.known().is_empty(),"without ranks, and the amulet does nothing")
	coast.panel.open("satchel")
	coast.panel.selected = Amulet.ITEM
	check("keepsake" in coast.panel.neck_note(Amulet.ITEM),"its card says so")
	mark("looked")
	await until(func(): return seen("taught"),"they learn")
	await wait(20)

func serve():
	var times: int = net.world.early
	check(times==(1 if later else 25),"as server.cfg has it: %d" % times)
	await until(func(): return seen("here later" if later else "here") and net.world.people.has(WHO),"they have come")
	var g = net.world.people[WHO]
	var b = g.book
	if later:
		check(b.ranks()==0 and b.practice==0 and b.profession=="Fighter","nothing is left of their ranks")
		await until(func(): return seen("looked"),"they have looked")
		check(b.collect("guard","Poise")!="" and b.manage("Poise","train") and b.absorb(40)==40 and b.level("Poise")==1,"and learning is as it always was")
		g.changed = true
		mark("taught")
	else:
		b.lessons.Endurance = Training.threshold(Training.CHAMPION.ranks)
		b.practice = b.lessons.Endurance
		b.glints = 31
		b.visits.append("tollkeeper")
		var at: Vector2 = Residents.PEOPLE[Training.CHAMPION.resident].place
		g.halt()
		g.fight.motion.ensure_at(at)
		g.fight.motion.point = g.fight.motion.free_spot(at+Vector2(1.2,.3))
		g.changed = true
		mark("by Varn")
		await until(func(): return seen("worn"),"they have it on")
		b.collect("guard","Poise")
		b.manage("Poise","train")
		check(b.absorb(20)==20*times,"everything teaches them many times over")
		# Run out, as it might have before they had one.
		b.early = 1
		b.absorb(100000)
		b.early = times
		check(b.exhausted=="Poise","a set that has run out")
		g.changed = true
		mark("spent")
		await until(func(): return seen("trained"),"they train again")
		check(b.focus=="Poise" and b.materials.Poise>b.level("Poise"),"with a set that is fresh")
	for i in 3600:
		if seen("stop"):
			break
		await physics_frame
