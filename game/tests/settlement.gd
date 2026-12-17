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
	m.point = Vector2(31,30)
	scene.fight.player.health = 17
	check(b.save(),"save inside changed map")
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	write(".new","{")
	check(b.restore(path) and m.clear_spot(m.point) and m.point.distance_to(Vector2(31,30))<3 and scene.fight.player.health==17,"truncated temp and local relocation")
	check(m.resume(Vector2(500,500))==m.START,"distant invalid spot")
	check(m.resume(Vector2(50,55))==Vector2(50,55),"bridge")
	check(m.clear_spot(m.resume(Vector2(46,55))),"solid channel")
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
		if id=="host":
			m.point = Vector2(29.55,24.15)
		check(m.clear_spot(m.point),"walkable approach "+id)
		scene.converse(id)
		check(scene.talk.visible and scene.talk.speaker==id,"meet "+id)
		m.point = m.START
		scene.respond("fern")
		check(not scene.talk.visible and b.glints==16,"out of range")
	check(scene.Residents.nearest(Vector2(38.5,20.6))=="master","closest speaker")
	b.rolls.seed = 527
	for kind in [Encounter.RAT,Encounter.BRISTLEBACK]:
		var drops := 0
		for i in 2000:
			for item in b.spoils(kind):
				check(item==("grain" if kind==Encounter.RAT else "silk"),"appropriate material")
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
	d.version = 9
	write("",JSON.stringify(d))
	check(not fresh.restore(path),"unknown future save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Settlement failures ",failures)
	quit(failures)
