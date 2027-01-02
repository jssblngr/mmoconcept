# 0.40 network audit: what the server tells a client about training.
# A client is sent only what its interface shows, in the coarse form it
# shows it: no experience, practice, saved experience, lesson counts, debt,
# standing or ranks, and other travellers only as shares of their bars.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/wire.gd
extends SceneTree

const World = preload("res://world.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Protocol = preload("res://protocol.gd")
const Residents = preload("res://residents.gd")
const Map = preload("res://world/map.gd")

# Every key the owner's client may receive, and the numbers allowed in it.
const ALLOWED := ["torch","body","geared","guise","blade","arms","hood","profession","stone","worn","bag","pack","chest","charts","glints","visits","focus","exhausted","paid","learned","known","wage","rows","stats","ways","errands","coal","dark","light","hook"]
const HIDDEN := ["burned","practice","reserve","lessons","materials","starts","debt","rats","standing","state","owner","version","unlearned","seasoned","former_ranks","lain","slips","walks","found","turning","read"]

var failures := 0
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

# What a client would decode from an S_RECORD carrying this view.
func wire(view: Dictionary) -> Dictionary:
	return Protocol.read_message(Protocol.message(Protocol.S_RECORD,[view,[],{},""]))[0]

func beside(m,id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	for offset in [Vector2(0,1.25),Vector2(0,-1.25),Vector2(1.25,0),Vector2(-1.25,0)]:
		if m.clear_spot(place+offset):
			return place+offset
	return m.resume(place+Vector2(0,1.25))

func run():
	var w = World.new(preload("res://motion.gd").new(),"user://wire/")
	check(w.join("Mara",1)=="" and w.join("Thorn",2)=="","two travellers")
	var a = w.people.Mara
	var t = w.people.Thorn
	var book: Book = a.book

	# The record a client receives has only the allowed keys. What they have read is for
	# them to remember (well_read.gd): that it is kept at all, no client hears.
	book.read = ["manual","red_sail"]
	check(book.record().read==book.read,"what they have read is saved")
	var sent := wire(book.view())
	for key in sent:
		check(key in ALLOWED,"the view has no %s" % key)
	for key in HIDDEN:
		check(not sent.has(key),"no %s in the view" % key)

	# Training with Bram: rows carry a band, never counts.
	book.collect("master","Fitness")
	book.manage("Fitness","train")
	var empty := wire(book.view())
	check(empty.rows==[["Fitness","master",0,0,[]]],"fresh materials (%s)" % [empty.rows])
	book.absorb(40)
	var one := wire(book.view())
	check(book.level("Fitness")==1 and one.rows[0][2]==1,"begun after one lesson")
	# Experience within a lesson, saved experience and debt change nothing
	# the client is told.
	book.absorb(7)
	check(wire(book.view())==one,"progress within a lesson is invisible")
	book.debt = 40
	check(wire(book.view())==one,"debt is invisible")
	book.debt = 0
	book.manage("Fitness","remove")
	var saved_view := wire(book.view())
	book.absorb(33)
	check(book.reserve>0 and wire(book.view())==saved_view,"saved experience is invisible")
	check(book.standing()>0 and not str(sent).contains("standing"),"standing never sent")
	book.collect("master","Fitness")
	book.manage("Fitness","train")
	for i in 30:
		book.absorb(40)
	var spent := wire(book.view())
	check(spent.rows[0][2]==4 or spent.rows[0][2]==5,"spent materials (%s)" % [spent.rows])
	var bands := {}
	for row in spent.rows:
		check(row.size()==3 and row[2] is float or row[2] is int,"a row is skill, teacher, band")
		bands[int(row[2])] = true

	# Numbers left in the view: glints, item counts, the three bar maxima, how
	# fast they draw a bow (0.57, to foresee the line) and the band index. Nothing else is a number.
	var numbers := []
	for key in spent:
		if key in ["glints","bag","chest","stats","rows"]:
			continue
		if spent[key] is float or spent[key] is int:
			numbers.append(key)
	check(numbers.is_empty(),"no other numbers (%s)" % [numbers])
	check(spent.stats.keys().size()==6 and spent.stats.has_all(["capacity","swing_cost","shot_cost","spirit_max","quick","ember"]),"only bar maxima, what a swing and a shot cost, the pace of a bow and how bright an ember burns")

	# The client restores the view and holds no experience.
	var client := Book.new()
	client.bind(Encounter.new())
	client.restore_view(spent)
	check(client.viewing and client.practice==0 and client.reserve==0 and client.debt==0,"the client holds no experience")
	check(client.lessons.values().all(func(v): return v==0),"the client holds no lessons")
	check(client.ledger_rows()==spent.rows and client.learned(),"the client draws the server's rows")
	check(client.fight.player.capacity==a.fight.player.capacity and client.fight.player.spirit_max==a.fight.player.spirit_max,"bar maxima")

	# Teachers' options come from the server, as words.
	a.fight.motion.point = beside(a.fight.motion,"captain")
	var met: Dictionary = w.action(a,1,"meet","captain","")
	check(met.has("message") and met.has("offers"),"a greeting carries the offers")
	for offer in met.get("offers",[]):
		check(not digits.search(offer[1]),"offer in words (%s)" % offer[1])
	var answer: Dictionary = w.action(a,2,"answer","captain","Aim")
	check(not digits.search(answer.get("message","")),"collecting says no count (%s)" % answer.get("message",""))

	# Others are seen as shares of their bars, never their maxima.
	t.book.collect("captain","Endurance")
	t.book.lessons.Endurance = Training.threshold(4)
	t.book.apply_training()
	t.fight.player.health = t.fight.player.vitality*.5
	t.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(a),w.habitat.actors),w.habitat.actors)
	var other: Array = frame[1].Thorn
	var own: Array = frame[1].Mara
	check(t.fight.player.vitality>100,"Thorn is tougher")
	check(is_equal_approx(other[17],100.0) and absf(other[3]-50.0)<.01,"another traveller's bar is a share")
	check(other[4]<=100.01 and other[14]<=100.01,"balance and spirit as shares")
	check(is_equal_approx(own[17],a.fight.player.vitality),"your own bar is your own")

	# The host sends views only (a source check: S_RECORD never carries the
	# saved record).
	var host := FileAccess.get_file_as_string("res://server/host.gd")
	check(not host.contains("public_record(") and host.contains("book.view()"),"the host sends views")
	print("Wire failures ",failures)
	quit(1 if failures else 0)
