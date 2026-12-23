# 0.38a departure cost: hidden debt on departing, paid from later gains
# before any lesson or saved practice, never from a Healer's raise.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/departure.gd
extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Content = preload("res://content.gd")

var failures := 0
var w
var a
var b

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func fresh() -> Book:
	var book := Book.new()
	book.bind(Encounter.new())
	return book

func press(frames,active:=true):
	for i in frames:
		w.steer(a,a.sequence+1,Vector2.RIGHT,active)
		w.step()

func run():
	var rule: Dictionary = Training.DEPARTURE
	check(rule.fraction==.5 and rule.untrained==12 and rule.cap==1.0,"prototype values from data")
	var digits := RegEx.create_from_string("[0-9]")
	check(not digits.search(rule.on_depart) and not digits.search(rule.on_cleared) and rule.on_depart!=rule.on_cleared,"qualitative lines")

	# A traveller with nothing trained owes a small flat amount, once.
	var book := fresh()
	check(book.owe()==12 and book.debt==12,"untrained flat amount")
	check(book.owe()==0 and book.debt==12,"untrained cap")
	var gain: int = book.gain_for(Encounter.FORMS.rat)
	check(book.absorb(5)==0 and book.practice==0 and book.reserve==0 and book.debt==7,"debt before saved practice")
	check(book.gain_for(Encounter.FORMS.rat)==gain,"paying debt does not advance diminishing returns")
	check(book.absorb(10)==3 and book.practice==3 and book.reserve==3 and book.debt==0,"remainder counts")
	check(book.fight.events.back()==rule.on_cleared,"cleared line")
	check(book.absorb(4)==4 and book.fight.events.count(rule.on_cleared)==1,"cleared line once")

	# With a lesson in training the price is half the next lesson, and a
	# completed lesson is never taken back.
	book = fresh()
	book.collect("master","Fitness")
	book.manage("Fitness","train")
	book.absorb(40)
	check(book.level("Fitness")==1 and book.lessons.Fitness==40,"first lesson")
	var vitality: float = book.fight.player.vitality
	var practice: int = book.practice
	check(book.owe()==40 and book.debt==40,"half of the next lesson (80)")
	check(book.level("Fitness")==1 and book.lessons.Fitness==40 and book.fight.player.vitality==vitality,"completed lesson untouched")
	check(book.absorb(30)==0 and book.lessons.Fitness==40 and book.practice==practice and book.debt==10,"debt before lesson progress")
	check(book.owe()==40 and book.debt==50,"debt grows")
	check(book.owe()==30 and book.debt==80 and book.owe()==0 and book.debt==80,"capped at one lesson")
	check(book.absorb(100)==20 and book.lessons.Fitness==60 and book.practice==practice+20 and book.debt==0,"paid then progress")

	# Without anything in training, the most advanced skill sets the price.
	book.manage("Fitness","remove")
	check(not book.focus and book.level("Fitness")==1,"removed set keeps the lesson")
	check(book.owe()==40,"most advanced skill")

	# An exhausted set wastes gains, but the debt is still paid first.
	book = fresh()
	book.debt = 6
	book.exhausted = "Poise"
	check(book.absorb(10)==0 and book.debt==0 and book.practice==0,"exhausted traveller pays debt")

	# Zero turns the price off.
	var saved := rule.duplicate()
	rule.fraction = 0.0
	book = fresh()
	check(book.owe()==0 and book.debt==0,"fraction zero disables")
	rule.fraction = saved.fraction
	rule.cap = 0.0
	check(book.owe()==0 and book.debt==0,"cap zero disables")
	rule.cap = saved.cap
	var teachers = JSON.parse_string(FileAccess.get_file_as_string("res://data/teachers.json"))
	teachers.departure.fraction_of_next_lesson = 0
	check(Content.problems_in("teachers",teachers).is_empty(),"zero is a valid setting")
	teachers.departure.on_cleared = "You owe 0 now."
	teachers.departure.erase("untrained")
	var found: Array[String] = Content.problems_in("teachers",teachers)
	check(found.any(func(l): return "data/teachers.json" in l and "on_cleared" in l and "numbers" in l),"numbers refused in lines")
	check(found.any(func(l): return "untrained" in l and "missing" in l),"missing departure value")

	# Solo departure: logged, saved, and the debt never reaches clients.
	book = fresh()
	book.fight.player.health = 0
	Services.depart(book)
	check(book.fight.player.health==25 and book.debt==12,"solo depart adds debt")
	check(book.fight.events.slice(-2)==["The font calls you home.",rule.on_depart],"depart lines")
	check(not book.public_record().has("debt") and book.record().debt==12,"debt is private")
	check(book.record().version==15,"archive version 15")
	book.file = "user://solo.json"
	check(book.save(),"solo save")

	# Archives: older saves load with no debt; bad debt is refused.
	var record = book.archive.read(book.file,Book.ITEMS,Book.LESSONS)
	check(record is Dictionary and record.debt==12.0,"solo save keeps debt")
	check(book.archive.valid(record,Book.ITEMS,Book.LESSONS),"v8 with debt valid")
	var old = record.duplicate(true)
	var restored := fresh()
	restored.restore_record(record.duplicate(true))
	check(restored.debt==12,"debt restored")
	old.version = 7.0
	preload("res://tests/places.gd").before_hands(old)
	old.erase("debt")
	check(book.archive.valid(old,Book.ITEMS,Book.LESSONS),"v7 still valid")
	restored = fresh()
	restored.debt = 5
	restored.restore_record(old.duplicate(true))
	check(restored.debt==0,"v7 migrates to no debt")
	var settled = record.duplicate(true)
	settled.erase("debt")
	check(book.archive.valid(settled,Book.ITEMS,Book.LESSONS),"v8 owing nothing")
	restored.restore_record(settled)
	check(restored.debt==0,"nothing owed")
	book.debt = 0
	check(not book.record().has("debt"),"debt written only while owed")
	book.debt = 12
	for bad in [-1.0,2.5,"12",1e7]:
		record.debt = bad
		check(not book.archive.valid(record,Book.ITEMS,Book.LESSONS),"bad debt refused "+str(bad))
	record.debt = 0.0
	record.version = 16.0
	var future := "user://future.json"
	var file := FileAccess.open(future,FileAccess.WRITE)
	file.store_string(JSON.stringify(record))
	file.close()
	check(book.archive.read(future,Book.ITEMS,Book.LESSONS)==null,"newer archive refused")

	# Server: a Healer's raise costs nothing; departing does.
	w = World.new(Motion.new(),"user://departure-test")
	check(w.join("June",2)=="" and w.join("May",3)=="","join")
	a = w.people.June
	b = w.people.May
	var f = a.fight
	var q = b.fight.player
	f.motion.point = Places.OPEN
	b.fight.motion.point = Places.OPEN+Vector2(.82,0)
	a.book.profession = "Healer"
	w.action(a,1,"stone","","on")
	q.health = 3
	q.facing = Vector2.RIGHT
	q.balance = 100
	b.fight.rng.seed = 123
	for i in 10:
		b.fight.bite(b.fight.at_den("FarmEdge"),Vector2.RIGHT)
		if q.health==0:
			break
	check(q.health==0,"May falls")
	press(23)
	check(q.health==20 and b.book.debt==0,"raised by a Healer, no debt")
	check(not b.fight.events.has(rule.on_depart),"no price line on a raise")
	q.health = 0
	b.book.collect("master","Fitness")
	b.book.manage("Fitness","train")
	w.action(b,1,"return","","")
	check(b.fight.player.health==25 and b.book.debt==20,"server depart adds debt")
	check(b.fight.events.has(rule.on_depart),"server price line")
	var saved_file = JSON.parse_string(FileAccess.get_file_as_string(b.book.file))
	check(saved_file.debt==20.0 and saved_file.version==15.0,"server stores debt")
	# Debt survives the server restarting.
	w.leave("May")
	w.leave("June")
	var again = World.new(Motion.new(),"user://departure-test")
	check(again.join("May",5)=="" and again.people.May.book.debt==20,"debt after restart")

	# Sharing neither creates nor removes debt. An indebted recipient's
	# incoming share pays their debt first; the sharer's debt is untouched.
	var s = again.sharing
	again.join("Kit",6)
	var kit = again.people.Kit.book
	var may = again.people.May.book
	kit.debt = 7
	for i in 13:
		again.step()
	s.share("Kit","May")
	var kind: Dictionary = again.habitat.at_den("ReedSouth").definition
	var may_practice: int = may.practice
	var kept: int = s.divert("Kit",kind,40)
	check(kept==36 and may.debt==16 and may.practice==may_practice and kit.debt==7,"share pays recipient debt")
	check(kit.learn(kind,kept)==29 and kit.debt==0,"sharer pays own debt from what they keep")

	print("Departure failures ",failures)
	quit(failures)
