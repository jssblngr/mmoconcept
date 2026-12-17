extends SceneTree

const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
var failures := 0
var path := "user://test-settlement-%s.json"%Time.get_ticks_usec()

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func write(suffix,data):
	var f := FileAccess.open(path+suffix,FileAccess.WRITE)
	f.store_string(data)
	f.close()

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var b = scene.book
	var m = scene.motion
	write("",JSON.stringify({"bag":{"silk":2},"worn":{"Mantle":"tide","Head":"crown"},"practice":93}))
	check(b.restore(path) and b.practice==93 and b.bag.silk==2 and b.worn.Head=="crown","migrate v1")
	b.profession = "Fighter"
	b.collect("guard","Poise")
	b.manage("Poise","train")
	b.collect("captain","Endurance")
	b.manage("Endurance","train")
	check(b.lessons.Poise==93 and scene.fight.player.capacity==106 and b.lessons.Endurance==0,"allocate practice once")
	# A spot that is now under the Wend's water, a metre and a half from the
	# west bank: the saved place is blocked and the nearest clear ground is close.
	var drowned := Vector2(932,640)
	m.point = drowned
	scene.fight.player.health = 17
	check(b.save(),"save inside changed map")
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	write(".new","{")
	check(b.restore(path) and m.clear_spot(m.point) and m.point.distance_to(drowned)<3 and scene.fight.player.health==17,"truncated temp and local relocation")
	# Open sea far beyond the shore, the middle of Tollboard Bridge, and the
	# river beside it (the old map used a channel and its bridge).
	check(m.resume(Vector2(10,600))==m.START,"distant invalid spot")
	check(m.resume(Vector2(932,608))==Vector2(932,608),"bridge")
	check(m.clear_spot(m.resume(Vector2(932,616))),"solid channel")
	d.glints = 21
	write(".new",JSON.stringify(d))
	check(b.restore(path) and b.glints==21,"complete pending transaction")
	check(not b.trade("factor","crown") and not b.trade("loom","tide"),"reject duplicate gear")
	check(b.trade("factor","silk") and b.glints==25 and b.bag.silk==1,"sell single unit")
	b.visits.append("pattern")
	check(b.trade("reed","dusk") and not b.trade("reed","dusk") and b.glints==16,"unique cut in bag")
	check(not b.trade("factor","dusk") and not b.trade("reed","silk") and b.glints==16,"no cross-shop sales")
	check(b.change("dusk",false) and not b.change("dusk",false) and not b.trade("reed","dusk"),"equipped once")
	check(b.save(),"save after recovery")
	var fresh := Book.new()
	check(fresh.restore(path) and fresh.worn.Mantle=="dusk" and fresh.glints==16 and fresh.bag.silk==1,"atomic trade result")
	for id in scene.Residents.PEOPLE:
		var p: Vector2 = scene.Residents.PEOPLE[id].place
		m.point = p+Vector2.UP*1.14
		check(m.clear_spot(m.point),"walkable approach "+id)
		scene.converse(id)
		check(scene.talk.visible and scene.talk.speaker==id,"meet "+id)
		m.point = m.START
		scene.respond("fern")
		check(not scene.talk.visible and b.glints==16,"out of range")
	check(scene.Residents.nearest(scene.Residents.PEOPLE.master.place+Vector2(.8,1.95))=="master","closest speaker")
	b.rolls.seed = 527
	for kind in [Encounter.FORMS.rat,Encounter.FORMS.bristleback]:
		var drops := 0
		for i in 2000:
			for item in b.spoils(kind):
				check(item==("grain" if kind==Encounter.FORMS.rat else "silk"),"appropriate material")
				drops += 1
		print(kind.name," drops per 2000 ",drops)
		check(drops>0 and drops<600,"most give nothing")
	for suffix in [".bak",".new",""]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	b.file = ""
	for value in [-1,1.4,"5",null]:
		d.glints = value
		write("",JSON.stringify(d))
		check(not fresh.restore(path) and fresh.file=="","reject bad currency")
	d.glints = 16
	d.version = 10
	write("",JSON.stringify(d))
	check(not fresh.restore(path),"unknown future save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Settlement failures ",failures)
	quit(failures)
