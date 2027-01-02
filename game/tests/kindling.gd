# Ena's one lesson in place of two (0.68): travellers saved by 0.62 open with
# everything they had, whatever state it was in, and what a rank of it does.
# saves_062.json was written by the 0.62.0 game itself. Seven of the seventeen
# it couldn't open again (training.gd, rested).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/kindling.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Places = preload("res://tests/places.gd")
const K := Training.KINDLING

var failures := 0
var scene := Encounter.new()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var saves: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/saves_062.json"))
	check(saves.size()==17,"every kind of save")
	for name in saves:
		opened(name,saves[name])
	for version in range(6,17):
		for name in saves:
			older(name,saves[name],version)
	particular(saves)
	unpicked(saves)
	refused(saves)
	curve()
	taught()
	server(saves)
	print("Kindling failures ",failures)
	quit(1 if failures else 0)

func write(record: Dictionary) -> String:
	var path := "user://old.json"
	for ending in ["",".bak",".new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+ending))
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(record,"",true,true))
	return path

func open(path: String):
	var book := Book.new()
	book.bind(scene)
	return book if book.restore(path) else null

static func sum(lessons: Dictionary) -> int:
	var total := 0
	for skill in lessons:
		total += int(lessons[skill])
	return total

# What must be as it was, whatever became of the lessons.
const SAME := ["body","stone","hood","glints","rats","paid","unlearned","seasoned","blade","sailed","dark","visits","worn","bag","voyage","owner"]

func opened(name: String,was: Dictionary):
	var path := write(was)
	var book = open(path)
	check(book!=null,"opens: "+name)
	if not book:
		return
	var old: Dictionary = was.lessons
	var cost: int = int(old.get("Spirit",0))+int(old.get("Flow",0))
	check(not book.lessons.has("Spirit") and not book.lessons.has("Flow") and not book.materials.has("Spirit") and not book.starts.has("Flow"),"nothing left of the old two: "+name)
	check(book.practice==int(was.practice) and sum(book.lessons)+book.reserve==book.practice,"every point accounted for: "+name)
	# What isn't in Kindling is saved, or went on into what they were training.
	var moved: int = book.lessons.get(K,0)+book.reserve-int(was.reserve)
	for skill in old:
		if skill not in Training.MELTED:
			check(book.lessons[skill]>=int(old[skill]),"no lesson shrank: %s, %s" % [skill,name])
			moved += book.lessons[skill]-int(old[skill])
	check(moved==cost,"the old ranks bought exactly what they cost: %s (%d of %d)" % [name,moved,cost])
	check(book.level(K)==Training.rank(cost) or book.level(K)==0,"as much Kindling as that buys: %s (%d)" % [name,book.level(K)])
	if cost>0:
		check(book.level(K)==Training.rank(cost),"all of it Kindling: %s" % name)
	check(book.materials.size()<=was.materials.size(),"no more sets than before: "+name)
	check(book.ranks()>=was.lessons.values().reduce(func(a,x): return a+Training.rank(int(x)),0),"the captain counts as many ranks: "+name)
	check(book.profession==was.profession and book.debt==int(was.get("debt",0)) and book.former_ranks==int(was.get("former_ranks",0)),"path and debts: "+name)
	check(scene.player.spirit<=scene.player.spirit_max and is_equal_approx(scene.player.health,minf(was.state.hp,scene.player.vitality)),"their Health, and no more Spirit than they hold: "+name)
	# Written and read again it is the same traveller, and stays so.
	check(book.save(),"saves: "+name)
	var text := FileAccess.get_file_as_string(path)
	var now: Dictionary = JSON.parse_string(text)
	check(now.version==preload("res://archive.gd").NEWEST,"as the newest archive")
	Places.before_neck(now)              # which nobody had
	for key in SAME:
		check(now.get(key)==was.get(key),"%s unchanged: %s" % [key,name])
	var again = open(path)
	check(again!=null,"opens again: "+name)
	if again:
		check(again.save() and FileAccess.get_file_as_string(path)==text,"and is the same the second time: "+name)
	# Lessons go on: what they were in the middle of can be finished.
	if was.focus in Training.MELTED:
		check(book.focus==K,"goes on with Kindling: "+name)
	if was.focus and was.focus not in Training.MELTED:
		check(book.focus==was.focus or book.exhausted==was.focus,"goes on with %s: %s" % [was.focus,name])
	if book.focus==K:
		var level: int = book.level(K)
		book.absorb(Training.threshold(level+1)-book.lessons[K]+book.debt)
		check(book.level(K)==level+1,"and it can be finished: "+name)

# The same travellers as earlier archives had them.
func older(name: String,saved: Dictionary,version: int):
	var was: Dictionary = saved.duplicate(true)
	was.version = float(version)
	for key in ["guise","voyage","sailed","blade","under","dark","coal","errands","slips","charts","pack","tolls"]:
		was.erase(key)
	if version<12:
		Places.before_hands(was)
	if version<10:
		for key in ["unlearned","seasoned","former_ranks"]:
			was.erase(key)
	if version<8:
		was.erase("debt")
	if version==6:
		# Two lessons to a set, and nothing of where a set began.
		was.erase("starts")
		was.erase("exhausted")
		if was.lessons.size()>7:
			return
		for skill in was.materials:
			was.materials[skill] = float(Training.rank(int(was.lessons[skill]))+(0 if int(was.lessons[skill])==Training.threshold(Training.rank(int(was.lessons[skill]))) and was.focus!=skill else 2))
			if was.materials[skill]<2:
				was.materials[skill] = 2.0
	var book = open(write(was))
	check(book!=null,"archive %d opens: %s" % [version,name])
	if book:
		check(book.practice==int(was.practice) and sum(book.lessons)+book.reserve==book.practice and not book.lessons.has("Flow"),"archive %d keeps every point: %s" % [version,name])
		var cost: int = int(was.lessons.get("Spirit",0))+int(was.lessons.get("Flow",0))
		check(cost==0 or book.level(K)==Training.rank(cost),"archive %d turns it all to Kindling: %s" % [version,name])
		check(book.save() and open(book.file)!=null,"and saves: %s" % name)

func particular(saves: Dictionary):
	var book = open(write(saves["both half done, focus on Mending"]))
	check(book.focus=="Mending" and book.materials.has(K) and book.materials[K]==book.level(K)+8 and book.lessons[K]==450,"two begun sets go on as one, with what was begun")
	check(book.manage(K,"train") and book.absorb(10)==10 and book.lessons[K]==460,"and can be trained")
	book = open(write(saves["Spirit spent and exhausted"]))
	check(book.exhausted==K and book.ledger_rows()==[[K,"spring",4,0,[]]] and book.reserve==0 and book.level(K)==8,"a spent set shows as spent")
	check(book.collect("spring",K).begins_with("Here are fresh") and book.manage(K,"train"),"and Ena has the next")
	book = open(write(saves["Spirit exhausted, Flow half done"]))
	check(book.exhausted=="" and book.materials[K]>book.level(K) and book.absorb(7)==7,"nothing learned goes to waste while a set is open")
	book = open(write(saves["both finished and removed, practice saved"]))
	check(not book.materials and book.reserve>=777 and book.reserve+book.lessons[K]==777+2880,"what is left over is saved practice")
	book = open(write(saves["both spent, focus on Endurance"]))
	check(book.reserve==0 and book.lessons.Endurance>100 and book.focus=="Endurance","or goes into the lesson they are at")
	book = open(write(saves["just past the toll"]))
	var ranks: int = book.level(K)+0
	check(ranks<160 and book.melted==160-ranks and Book.Toll.admitted(book,Book.Toll.GATES.keys()[0]),"nobody who could pass the captain is turned back")
	book = open(write(saves["just pledged"]))
	check(not book.lessons.has(K) and book.practice==0,"whoever had learned nothing has nothing new")
	for name in ["a Fighter","a Traveller with a coal"]:
		book = open(write(saves[name]))
		check(book.lessons.keys().all(func(s): return int(saves[name].lessons.get(s,-1))==book.lessons[s]) and book.melted==0,"nothing happens to "+name)

# Ommet takes it all out again, for the share he always loses.
func unpicked(saves: Dictionary):
	for name in ["both half done, focus on Mending","a veteran","untrained once, then begun again","full ledger"]:
		var book = open(write(saves[name]))
		book.glints = 99
		var pool: int = sum(book.lessons)
		var kept: int = book.reserve
		var lost := ceili(pool*book.lost_share())
		check(book.unlearn()==Training.UNTRAINING.done and book.reserve==kept+pool-lost,"Ommet gives back what he always would: "+name)
		check(book.melted==0 and book.ranks()==0 and not book.lessons.has(K),"and nothing else is left in there: "+name)
		check(book.save(),"saved")
		var again = open(book.file)
		check(again!=null and again.reserve==book.reserve,"and opens")
		again.collect("spring",K)
		check(again.manage(K,"train") and again.level(K)>=1,"what he gave back buys Kindling: "+name)

# What was never a real save stays out.
func refused(saves: Dictionary):
	var archive = Book.new().archive
	var good: Dictionary = saves["both half done, focus on Mending"]
	check(archive.valid(good,Book.ITEMS,Book.LESSONS),"a real one")
	for spoil in [
		["Spirit in the new archive",func(d): d.version = 18.0],
		["a Fighter with Flow",func(d): d.profession = "Fighter"; d.stone = false],
		["a set too long",func(d): d.materials.Spirit = 60.0],
		["points from nowhere",func(d): d.lessons.Flow = 100000.0],
		["a melted number that isn't one",func(d): d.melted = "lots"],
		["more Spirit than they hold",func(d): d.state.spirit = 400.0]]:
		var bad: Dictionary = good.duplicate(true)
		spoil[1].call(bad)
		check(not archive.valid(bad,Book.ITEMS,Book.LESSONS),"refused: "+spoil[0])
	var newer: Dictionary = good.duplicate(true)
	newer.version = float(load("res://archive.gd").NEWEST+1)
	check(open(write(newer))==null and FileAccess.file_exists("user://old.json"),"what a later game wrote is left alone")

# How slow it is without, how much each lesson helps, and a new Healer's hand.
func curve():
	var p = Encounter.Player.new()
	var wait := func(ranks: Dictionary) -> float:
		var xp := {}
		for skill in ranks:
			xp[skill] = Training.threshold(ranks[skill])
		Training.apply(p,"Healer",xp)
		return p.spirit_max/p.spirit_rate
	var bare: float = wait.call({})
	check(is_equal_approx(bare,125) and is_equal_approx(p.ally_rate,2) and is_equal_approx(p.ally_cost,3),"two minutes from empty to full, and a slow, dear hand (%.0f s)" % bare)
	for role in ["Traveller","Fighter"]:
		Training.apply(p,role,{})
		check(is_equal_approx(p.spirit_rate,Training.SPIRIT.returns),"as slow for a "+role)
	var last := bare
	for row in [[1,73],[4,35],[7,25]]:
		var now: float = wait.call({K:row[0]})
		check(absf(now-row[1])<1 and now<last,"after %d lessons %d s (%.1f)" % [row[0],row[1],now])
		last = now
	check(is_equal_approx(p.spirit_max,100),"and the pool is no larger")
	wait.call({"Mending":60})
	check(absf(p.ally_rate-7.8)<.1 and is_equal_approx(p.ally_cost,Training.MENDING.cheapest),"at sixty ranks of Mending as it was (%.2f)" % p.ally_rate)
	print("Empty to full: untrained %.0f s; Kindling 1, 4, 7, 20, 60: %s" % [bare,", ".join([1,4,7,20,60].map(func(n): return "%.0f s" % wait.call({K:n})))])

# Nobody in Pebblewick teaches the size of the pool, and the name is only data.
func taught():
	for skill in Training.MELTED:
		check(Training.teacher("Healer",skill)=="","nobody teaches %s by itself" % skill)
	var book := Book.new()
	book.bind(scene)
	book.profession = "Healer"
	book.stone = true
	var offers: Array = Services.offers(book,"spring")
	check(offers[0][0]==K and offers[1][0]=="Endurance","Ena's lessons")
	var said: Dictionary = Training.DATA.titles.duplicate()
	Training.DATA.titles[K] = "Exhaling"
	check(Services.offers(book,"spring")[0][1].begins_with("Exhaling") and "Exhaling" in book.collect("spring",K),"called whatever the data says")
	book.manage(K,"train")
	scene.events.clear()
	book.absorb(40)
	check(book.lesson()=="Exhaling" and scene.events.back().begins_with("Exhaling") and book.lessons.has(K),"everywhere, and saved under its own id")
	Training.DATA.titles.merge(said,true)

# On the server, signed in from a 0.62 file, and what their client is told.
func server(saves: Dictionary):
	var w := World.new(Motion.new(),"user://kindling")
	for name in ["a veteran","Spirit spent and exhausted","full ledger"]:
		var file := FileAccess.open(w.path_for("June"),FileAccess.WRITE)
		file.store_string(JSON.stringify(saves[name],"",true,true))
		file.close()
		check(w.join("June",2)=="","signs in: "+name)
		var g = w.people.June
		var view: Dictionary = g.book.view()
		check(K in view.known and "Flow" not in view.known and not JSON.stringify(view).contains("melted"),"told only the name: "+name)
		w.checkpoint(g)
		w.leave("June")
		for i in 500:
			w.step()
		check(w.join("June",3)=="","and again: "+name)
		w.people.June.book.file = ""
		w.leave("June")
		for i in 500:
			w.step()
		for ending in ["",".bak",".new"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("June")+ending))
