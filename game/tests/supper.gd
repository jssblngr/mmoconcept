# What somebody would like for their supper (0.121, supper.gd): who and which fish, said once in
# passing, brought by anybody who has one, thanked for and nothing more, over with the day, and
# kept on the key items of whoever has a rod. And a newcomer's first direction, which stays
# until it has been of use (coast.gd).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/supper.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Supper = preload("res://supper.gd")
const Needs = preload("res://needs.gd")
const Angling = preload("res://angling.gd")
const Residents = preload("res://residents.gd")
const KeyItems = preload("res://key_items.gd")
const Services = preload("res://services.gd")
const Content = preload("res://content.gd")
const Coal = preload("res://coal.gd")
const Wardrobe = preload("res://wardrobe.gd")
var failures := 0
var n := 0
var w: World
var digits := RegEx.create_from_string("[0-9]")

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	days()
	w = World.new(Motion.new(),"user://supper/")
	w.clock.running = false
	w.clock.day = 9.5
	w.join("Mara",1)
	said()
	brought()
	unasked()
	kept()
	await first()
	print("Supper failures ",failures)
	quit(1 if failures else 0)

func act(verb: String,id:="",key:="") -> Dictionary:
	n += 1
	return w.action(w.people.Mara,n,verb,id,key)

func meet(id: String) -> Dictionary:
	act("bye")
	var m = w.people.Mara.fight.motion
	m.ensure_at(Residents.PEOPLE[id].place)
	m.point = Residents.PEOPLE[id].place+Vector2(1.25,0)
	m.storey = 0
	return act("meet",id)

func gives(said_: Dictionary) -> bool:
	return said_.get("offers",[]).any(func(o): return o[0]==Supper.GIVE)

func days():
	for t in Supper.DATA.tables.size():
		var size: int = Supper.DATA.tables[t].size()
		for start in [0,size*7]:
			var seen := {}
			for d in size:
				for id in Supper.today(start+d):
					seen[id] = true
			check(Supper.DATA.tables[t].all(func(r): return seen.has(r.who)),"each of them once before anybody again")
	for row in Supper.DATA.tables[0]+Supper.DATA.tables[1]:
		check(Residents.PEOPLE.has(row.who) and Wardrobe.lot(row.fish)>1,"%s wants a fish, and Nib would buy it too: %s" % [row.who,row.fish])
		check(not digits.search(row.says+row.give+row.thanks),row.who+" says it in words")

# Who would like one in the village today, and what.
func wish() -> Array:
	for id in Supper.today(w.today()):
		if Residents.PEOPLE[id].place.distance_to(Residents.PEOPLE.host.place)<450:
			return [id,Supper.today(w.today())[id]]
	return []

func fresh(id: String):
	var b = w.people.Mara.book
	b.visits.clear()
	b.visits.append(id)
	b.errands = Needs.blank()
	b.bag.clear()
	# Whatever else is on their mind has been said.
	b.errands.asked[id] = w.today()
	return b

func said():
	for day in range(9,21):
		w.clock.day = day+.5
		var id: String = wish()[0]
		var row: Dictionary = wish()[1]
		var b = fresh(id)
		# What they teach, or are missing, comes first.
		var heard := range(6).map(func(_i): return meet(id).message)
		check(heard.slice(0,3).any(func(line): return row.says in line),"%s says what they would like: %s" % [id,heard])
		check(heard.filter(func(line): return row.says in line).size()==1,"once a day")
		check(not gives(meet(id)),"and there is nothing to give yet")
		b.visits.erase(id)
		b.errands = Needs.blank()
		check(not row.says in meet(id).message,"and not to somebody they have never met")
	w.clock.day = 9.5

func brought():
	var id: String = wish()[0]
	var row: Dictionary = wish()[1]
	var b = fresh(id)
	for i in 3:
		meet(id)
	check(KeyItems.wanted(b,w.today()).all(func(i): return not i.id.begins_with("supper")),"nobody without a rod has it on a list")
	b.bag["ash_rod"] = 1
	check(Angling.has_rod(b),"with a rod")
	var item: Array = KeyItems.wanted(b,w.today()).filter(func(i): return i.id=="supper "+id)
	check(item.size()==1 and not digits.search(item[0].title+item[0].line+item[0].note),"it is there: %s" % [item])
	check(preload("res://vellum.gd").PICTURES.has(item[0].picture),"with its picture")
	b.bag[row.fish] = 2
	check(gives(meet(id)),"with the fish on them they can hand it over")
	check(not gives(meet("quay")) and act("answer","quay",Supper.GIVE).get("message","")=="","and to nobody else")
	meet(id)
	var before: int = b.practice
	var glints: int = b.glints
	var coal: int = b.coal
	var answer := act("answer",id,Supper.GIVE)
	check(answer.message==row.thanks and b.bag[row.fish]==1,"one is taken, with thanks: "+answer.message)
	check(b.practice==before and b.glints==glints and b.coal==coal and b.errands.helped.is_empty(),"and that is all: no glints, no lesson, no warmer coal")
	check(act("answer",id,Supper.GIVE).get("message","")=="" and b.bag[row.fish]==1 and not gives(meet(id)),"one is enough for a supper")
	check(KeyItems.wanted(b,w.today()).all(func(i): return not i.id.begins_with("supper")),"and it is off the list")

# Somebody who never heard of it and happens to have one.
func unasked():
	var id: String = wish()[0]
	var row: Dictionary = wish()[1]
	var b = fresh(id)
	b.bag[row.fish] = 1
	b.visits.clear()
	check(gives(meet(id)),"the fish can be had without the wish")
	check(act("answer",id,Supper.GIVE).message==row.thanks and not b.bag.has(row.fish),"and is just as welcome")
	check(not row.says in meet(id).message,"and then nobody wishes for one")

func kept():
	var id: String = wish()[0]
	var b = fresh(id)
	b.bag["ash_rod"] = 1
	for i in 3:
		meet(id)
	var again := Wardrobe.new()
	again.bind(w.people.Mara.fight)
	again.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	check(Supper.heard(again,id,w.today()),"it is saved with them")
	again.restore_view(JSON.parse_string(JSON.stringify(b.view())))
	check(KeyItems.wanted(again,w.today()).any(func(i): return i.id=="supper "+id),"and a client has it on the list")
	b.bind(w.people.Mara.fight)
	Needs.tidy(b,w.today()+1)
	check(Supper.wanted(b,w.today()+1).is_empty() and b.errands.asked.is_empty(),"over when the day is")

# The first line under the screen.
func first():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	await process_frame
	var b = scene.book
	scene.age = 300.0
	scene.following = false
	scene.present(Vector2.ZERO,0.0)
	check(b.profession=="Traveller" and not b.learned(),"a newcomer")
	check(scene.hint.visible and scene.hint.text==Content.hint("first_steps"),"still has their first direction after five minutes (%s)" % scene.hint.text)
	scene.following = true
	scene.present(Vector2.ZERO,0.0)
	check(scene.hint.visible,"and while they run there")
	scene.following = false
	scene.book.learn(preload("res://encounter.gd").FORMS.rat)
	scene.present(Vector2.ZERO,0.0)
	check(b.learned() and not scene.hint.visible,"and not once it has been of use")
	scene.age = 5.0
	scene.present(Vector2.ZERO,0.0)
	check(scene.hint.visible and scene.hint.text==Content.hint("choose_path"),"the next one shows itself as it used to")
	scene.queue_free()
	await process_frame
