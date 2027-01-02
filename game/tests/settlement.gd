extends SceneTree

const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
var failures := 0
var path := "user://test-settlement-%s.json"%Time.get_ticks_usec()

# South of them, as most can be come up to. Who stands at a wall or sits among others is
# spoken to from another side (tests/school.gd walks there).
func before(scene,p: Vector2,id: String) -> Vector2:
	for far in [1.14,1.55]:
		for i in 8:
			var at: Vector2 = p+Vector2.UP.rotated(i*TAU/8)*far
			if scene.motion.clear_spot(at) and scene.Residents.nearest(at)==id:
				return at
	return p+Vector2.UP*1.14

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
	check(b.lessons.Poise==93 and absf(scene.fight.player.capacity-101.987)<.01 and b.lessons.Endurance==0,"allocate practice once")
	# A spot under the coastal creek's water, a metre and a half from the west bank.
	var drowned := Vector2(2024,3720)
	m.point = drowned
	scene.fight.player.health = 17
	check(b.save(),"save inside changed map")
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	write(".new","{")
	check(b.restore(path) and m.clear_spot(m.point) and m.point.distance_to(drowned)<5 and scene.fight.player.health==17,"truncated temp and local relocation")
	# Open sea far beyond the shore, the middle of West Pier, and sea beside it.
	check(m.resume(Vector2(10,600))==m.START,"distant invalid spot")
	check(m.resume(Vector2(1308,3928))==Vector2(1308,3928),"bridge")
	check(m.clear_spot(m.resume(Vector2(1308,3936))),"solid channel")
	d.glints = 21
	write(".new",JSON.stringify(d))
	check(b.restore(path) and b.glints==21,"complete pending transaction")
	check(not b.trade("factor","crown") and not b.trade("loom","tide"),"reject duplicate gear")
	check(b.trade("factor","silk") and b.glints==25 and b.bag.silk==1,"sell single unit")
	check(b.trade("quay","rust") and not b.trade("quay","rust") and b.glints==15,"unique cut in bag")
	check(not b.trade("factor","rust") and not b.trade("quay","silk") and b.glints==15,"no cross-shop sales")
	check(b.change("rust",false) and not b.change("rust",false) and not b.trade("quay","rust"),"equipped once")
	check(b.save(),"save after recovery")
	var fresh := Book.new()
	check(fresh.restore(path) and fresh.worn.Shirt=="rust" and fresh.worn.Mantle=="tide" and fresh.glints==15 and fresh.bag.silk==1,"atomic trade result")
	for id in scene.Residents.PEOPLE:
		if scene.Residents.PEOPLE[id].apart:
			continue
		var p: Vector2 = scene.Residents.PEOPLE[id].place
		m.point = before(scene,p,id)
		check(m.clear_spot(m.point),"walkable approach "+id)
		scene.converse(id)
		check(scene.talk.visible and scene.talk.speaker==id,"meet "+id)
		m.point = m.START+Vector2(12,0)
		scene.respond("oat")
		check(not scene.talk.visible and b.glints==15,"out of range")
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
	d.version = preload("res://archive.gd").NEWEST+1
	write("",JSON.stringify(d))
	check(not fresh.restore(path),"unknown future save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Settlement failures ",failures)
	quit(failures)
