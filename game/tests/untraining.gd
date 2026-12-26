# 0.40 untraining: Ommet unpicks every lesson for a price, two steps, at a
# growing loss; creatures go on judging the traveller as before; debt stays;
# forged or out-of-place requests do nothing; archives move to version 10.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/untraining.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Book = preload("res://wardrobe.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Places = preload("res://tests/places.gd")

var failures := 0
var w
var request := 0
var U: Dictionary = Training.UNTRAINING
var digits := RegEx.create_from_string("[0-9]")

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	w = World.new(Motion.new())
	words()
	hoarding()
	unpick()
	refund()
	again()
	refused()
	archive()
	print("Untraining failures ",failures)
	quit(1 if failures else 0)

func act(g,verb: String,id: String,key:="") -> Dictionary:
	request += 1
	return w.action(g,request,verb,id,key)

func beside(m,id: String) -> Vector2:
	var place: Vector2 = Residents.PEOPLE[id].place
	for offset in [Vector2(0,-1.14),Vector2(0,1.25),Vector2(1.25,0),Vector2(-1.25,0),Vector2(.9,.9),Vector2(-.9,-.9)]:
		if m.clear_spot(place+offset):
			return place+offset
	return m.resume(place+Vector2(0,-1.14))

# A Fighter with Fitness 4, Vanguard 2 and a set of Vanguard materials half
# used, some unspent experience, glints and a little debt.
func veteran(who: String,peer: int):
	check(w.join(who,peer)=="","join "+who)
	var g = w.people[who]
	var b = g.book
	b.profession = "Fighter"
	b.lessons = {"Endurance":0,"Poise":Training.threshold(1),"Fitness":Training.threshold(4),"Vanguard":Training.threshold(2)+30}
	b.materials = {"Vanguard":4}
	b.starts = {"Vanguard":2}
	b.focus = "Vanguard"
	b.reserve = 0
	b.practice = 0
	for skill in b.lessons:
		b.practice += b.lessons[skill]
	b.glints = 40
	b.debt = 6
	b.visits.append_array(["yard","guard"])
	b.apply_training()
	g.fight.player.health = g.fight.player.vitality
	return g

func words():
	for key in ["ask","warn","confirm","decline","done","poor","nothing","kept","home"]:
		check(U[key] is String and U[key]!="" and not digits.search(U[key]),"%s is words" % key)
	check(Residents.PEOPLE.has(U.resident),"the unteacher is a resident")
	check(U.lost>=.2 and U.lost<=.4 and U.lost_most>U.lost,"a substantial share, growing")

# Saved experience counts toward standing as fully as spending it would.
func hoarding():
	var spent := Training.standing({"Fitness":Training.threshold(5),"Vanguard":Training.threshold(3)},0)
	var saved := Training.standing({},Training.threshold(5)+Training.threshold(3))
	check(saved>=spent-1,"saving experience never looks much weaker than spending it (%.1f vs %.1f)" % [saved,spent])
	# Nor, over a long life, much stronger (0.48): the same pool spread over
	# eight skills, saved, and half of each, on both paths.
	for path in [["Endurance","Poise","Footwork","Dodge","Force","Vanguard","Aim","Tidewalking"],["Endurance","Spirit","Flow","Mending","Solace","Stewardship","Wellspring","Reach"]]:
		for rank in [5,20,80,200]:
			var all := {}
			var half := {}
			for skill in path:
				all[skill] = Training.threshold(rank)
				half[skill] = Training.threshold(roundi(rank/sqrt(2.0)))
			var pool: int = path.size()*Training.threshold(rank)
			var stands := [Training.standing(all,0),Training.standing({},pool),Training.standing(half,pool/2)]
			check(stands.max()-stands.min()<1.5,"spent, saved or half of each, %d ranks a skill look alike (%.1f, %.1f, %.1f)" % [rank,stands[0],stands[1],stands[2]])


func unpick():
	var g = veteran("Orla",2)
	var b = g.book
	var m = g.fight.motion
	var pool: int = b.practice
	var standing: float = b.standing()
	var bristle: Dictionary = Encounter.FORMS.bristleback
	var taught: int = b.gain_for(bristle)
	# At the unteacher: ask, hear the warning, confirm.
	m.point = beside(m,U.resident)
	var met := act(g,"meet",U.resident)
	check(met.offers.size()==1 and met.offers[0][0]=="unlearn" and met.offers[0][1]==U.ask,"Ommet offers to untie")
	var warned := act(g,"answer",U.resident,"unlearn")
	check(warned.message==U.warn and b.reviewing=="unlearn","first the warning")
	check(warned.offers.map(func(o): return o[0])==["unlearn confirm","keep"],"then a choice to confirm or keep")
	check(b.lessons.Fitness==Training.threshold(4),"nothing unpicked by asking")
	var done := act(g,"answer",U.resident,"unlearn confirm")
	check(done.message==U.done and done.has("close"),"unpicked on the second step")
	var lost := ceili(pool*U.lost)
	check(b.reserve==pool-lost and b.practice==pool-lost,"lessons return as unspent experience, less the first share (%d of %d lost)" % [lost,pool])
	check(b.lessons=={"Endurance":0,"Poise":0} and b.materials.is_empty() and b.starts.is_empty() and b.focus=="","every lesson and the ledger are emptied")
	check(b.glints==40-U.price,"the price is paid")
	check(b.debt==6,"departure debt stays owed")
	check("yard" in b.visits and "guard" in b.visits,"known teachers stay known")
	check(b.profession=="Fighter","the path stays chosen")
	check(m.point==m.START and Training.UNTRAINING.home in g.fight.events,"the font calls them home")
	check(g.fight.player.health<=g.fight.player.vitality,"no more Health than the body now holds")
	check(b.standing()>=standing-1e-6,"creatures judge them as before (%.2f, was %.2f)" % [b.standing(),standing])
	check(b.gain_for(bristle)<=taught,"a bristleback teaches no more than before")
	# Debt is still paid first from what they learn next.
	var before: int = b.reserve
	var kept: int = b.learn(Encounter.FORMS.gloam_hound,10)
	check(b.debt<6 or kept<10,"debt is taken from the next things learned")
	# Re-spending: the experience can be trained again from teachers.
	check(b.reserve>=before-10,"the returned experience is theirs to spend")

# Each later unpicking loses more, never more than the most.
func again():
	var g = veteran("Pell",3)
	var b = g.book
	var m = g.fight.motion
	var shares := []
	for time in 5:
		b.glints = 100
		b.lessons.Fitness = Training.threshold(3)
		b.practice = b.reserve
		for skill in b.lessons:
			b.practice += b.lessons[skill]
		shares.append(b.lost_share())
		m.point = beside(m,U.resident)
		act(g,"meet",U.resident)
		act(g,"answer",U.resident,"unlearn")
		check(act(g,"answer",U.resident,"unlearn confirm").message==U.done,"unpicked again (%d)" % time)
	check(is_equal_approx(shares[0],U.lost) and shares[1]>shares[0] and shares[2]>shares[1] and is_equal_approx(shares[4],U.lost_most),"the share grows to the most (%s)" % [shares])
	check(b.unlearned==5,"counted")

func refused():
	var g = veteran("Quill",4)
	var b = g.book
	var m = g.fight.motion
	var pool: int = b.practice
	# Forged: the confirmation straight away, from far off, or after leaving.
	m.point = Places.OPEN
	check(act(g,"answer",U.resident,"unlearn confirm").is_empty(),"from afar: ignored")
	m.point = beside(m,U.resident)
	check(act(g,"answer",U.resident,"unlearn confirm").is_empty(),"before meeting: ignored")
	act(g,"meet",U.resident)
	check(act(g,"answer",U.resident,"unlearn confirm").message==U.kept,"without the warning first: kept")
	act(g,"answer",U.resident,"unlearn")
	act(g,"answer",U.resident,"keep")
	check(act(g,"answer",U.resident,"unlearn confirm").message==U.kept,"after declining: kept")
	act(g,"answer",U.resident,"unlearn")
	m.point = Places.OPEN
	w.step()
	m.point = beside(m,U.resident)
	act(g,"meet",U.resident)
	check(act(g,"answer",U.resident,"unlearn confirm").message==U.kept,"after walking away: kept")
	check(b.practice==pool and b.lessons.Fitness==Training.threshold(4),"nothing unpicked by any of it")
	# Too poor.
	b.glints = U.price-1
	act(g,"answer",U.resident,"unlearn")
	check(act(g,"answer",U.resident,"unlearn confirm").message==U.poor and b.practice==pool and b.glints==U.price-1,"too poor: nothing happens")
	# Nothing to unpick.
	check(w.join("Rook",5)=="","fresh")
	var r = w.people.Rook
	r.fight.motion.point = beside(r.fight.motion,U.resident)
	act(r,"meet",U.resident)
	check(act(r,"answer",U.resident,"unlearn").message==U.nothing and r.book.reviewing=="","nothing to unpick")
	# A client is never told the count or the standing kept.
	var view: Dictionary = b.view()
	check(not view.has("unlearned") and not view.has("seasoned") and not JSON.stringify(view).contains("seasoned"),"the record sent to a client keeps the count to itself")

# Version 10 stores the count and kept standing; version 9 files migrate.
func archive():
	var b := Book.new()
	b.bind(Encounter.new())
	b.unlearned = 2
	b.seasoned = 7.5
	var path := "user://untraining-archive.json"
	b.file = path
	check(b.save(),"saved")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(data.version==preload("res://archive.gd").NEWEST and data.unlearned==2 and data.seasoned==7.5,"the newest archive")
	data.erase("unlearned")
	data.erase("seasoned")
	data.version = 9
	preload("res://tests/places.gd").before_hands(data)
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var old := Book.new()
	old.bind(Encounter.new())
	check(old.restore(path) and old.unlearned==0 and old.seasoned==0.0,"a version 9 file reads as never unpicked")
	check(old.save() and JSON.parse_string(FileAccess.get_file_as_string(path)).version==float(preload("res://archive.gd").NEWEST),"and saves as the newest")
	# Before 13 standing was the weighted ranks themselves (0.48).
	data.version = 12
	data.worn.merge({"Left":"","Right":""})
	data.unlearned = 1
	data.seasoned = 40.0
	f = FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var older := Book.new()
	older.bind(Encounter.new())
	check(older.restore(path) and older.unlearned==1 and absf(older.seasoned-Training.measure(40.0))<.01,"a version 12 file's kept standing moves to the new scale once (%.2f)" % older.seasoned)
	var moved: float = older.seasoned
	var again := Book.new()
	again.bind(Encounter.new())
	check(older.save() and again.restore(path) and again.seasoned==moved,"and is not moved twice")
	data.unlearned = -1
	data.seasoned = 0.0
	path = "user://untraining-damaged.json"
	f = FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var bad := Book.new()
	bad.bind(Encounter.new())
	check(not bad.restore(path),"a damaged count is refused")

func refund():
	var b := Book.new()
	b.bind(Encounter.new())
	b.file = "user://refund.json"
	b.profession = "Fighter"
	b.glints = 15
	b.lessons = {"Endurance":0,"Poise":0,"Fitness":1120,"Force":840,"Pathfinding":120}
	b.practice = 2080
	check(b.unlearn()==U.done and b.reserve==1456,"first loss paid once")
	b.collect("guard","Poise")
	check(b.manage("Poise","train") and b.lessons.Poise==600,"set filled")
	check(b.practice==1456 and b.reserve==856 and b.absorb(50)==0,"only fresh gains overflow")
	var copy := Book.new()
	copy.bind(Encounter.new())
	check(b.save() and copy.restore(b.file) and copy.reserve==856,"surplus survives a return")
	copy.collect("guard","Footwork")
	check(copy.manage("Footwork","train") and copy.reserve==256 and copy.practice==1456,"spend on another set")
