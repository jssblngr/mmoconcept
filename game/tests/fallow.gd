# The Fallow (fallow.gd, server/fallow.gd): where it is and who can get in, that nobody in
# it can be dreamt of, what settles and how little that is, and that no light goes down.
# On the authoritative world, without a network.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/fallow.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Lucid = preload("res://server/lucid.gd")
const Balance = preload("res://tests/balance.gd")
const Fallow = preload("res://fallow.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Residents = preload("res://residents.gd")
const Places = preload("res://tests/places.gd")
const Moonlight = preload("res://moonlight.gd")
const DT := 1.0/60
const DAY := 86400.0

var failures := 0
var w
var number := 0
static var BED := Fallow.AT+Vector2(3.4,-3.4)      # in the hall, by the beds
static var DOOR := Fallow.AT+Vector2(8,-19)        # in the grass before the door

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	for part in ["place","walk","creatures","lights","refused","asleep","signing_out","door","settling","little","slowly","owing","idle","dropped","closing","spoilt","remarks"]:
		var began := Time.get_ticks_msec()
		w = fresh()
		call(part)
		print("%-12s %.1f s" % [part,(Time.get_ticks_msec()-began)/1000.0])
	print("Fallow failures ",failures)
	quit(1 if failures else 0)

func fresh(dev:=false):
	number += 1
	var motion := Motion.new()
	motion.index_map()
	motion.map.dens = []
	var world = World.new(motion,"user://fallow-%d" % number)
	world.dev = dev
	world.lucids.date = 100
	world.fallow.time = 1e6
	return world

func come(who: String,role:="Fighter",ranks:=60,at:=Vector2.INF):
	check(w.join(who,w.people.size()+2,"")=="","%s comes" % who)
	var g = w.people[who]
	g.book.owner = "account of "+who
	g.book.profession = role
	g.book.stone = role=="Healer"
	var spread: Dictionary = Balance.spread(role,"even",ranks)
	for skill in spread:
		g.book.lessons[skill] = Training.threshold(int(spread[skill]))
	g.book.practice = Lucid.worth(g.book.lessons)
	g.book.apply_training()
	var p = g.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity
	stand(g,at if at.is_finite() else DOOR)
	g.dirty = true
	w.checkpoint(g)
	w.fallow.since[who] = g.book.practice       # nothing of that was learned today
	return g

func stand(g,at: Vector2):
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = g.fight.motion.resume(at)

func away(who: String):
	w.leave(who)
	w.people.erase(who)

func back(who: String):
	w.notices.clear()
	check(w.join(who,30+number,"account of "+who)=="","%s is back" % who)
	return w.people[who]

func steps(count: int):
	for i in count:
		w.step()

func heard(who: String) -> Array:
	return w.notices.filter(func(n): return n[0]==who).map(func(n): return n[1])

func said(key: String) -> String:
	return w.Sharing.MARK+Fallow.line(key)

func know(a: String,b: String):
	w.lucids.met[Lucid.pair(a,b)] = 1e6

func day(g) -> float:
	return w.fallow.pace(g.book)

# ------------------------------------------------------------ where it is

func place():
	var map = w.habitat.motion.map
	var hump: Array = []
	for line in FileAccess.get_file_as_string("res://world/tiles/8_17.tscn").split("\n[node "):
		if line.begins_with('name="TheFallow"'):
			var at := line.get_slice("Transform3D(",1).get_slice(")",0).split_floats(",")
			hump = [Vector2(8*192+at[9],17*192-at[11]),at]
	check(hump.size()==2 and hump[0].distance_to(Fallow.AT)<.02,"the hump stands where the rules say: "+str(hump))
	check(hump.size()==2 and absf(hump[1][0]-1)<.001,"and isn't turned")
	check(Fallow.DOOR.is_equal_approx(Cave.MOUTH) and Fallow.OUT.distance_to(Cave.OUT)<.01 and Fallow.HALF==Cave.HALF,"its door is where cave.gd cuts it")
	# What the rules take for inside is what is drawn as inside.
	var in_ := 0
	for y in range(-20,21):
		for x in range(-22,23):
			var local := Vector2(x,y)*.9
			if Cave.open_space(local,Cave.FALLOW)<0:
				var deep: float = -(local-Cave.MOUTH).dot(Cave.OUT)
				var p := Fallow.AT+Vector2(local.x,-local.y)
				if deep>2.0:
					in_ += 1
					check(Fallow.inside(p),"%s is inside" % local)
				elif deep<1.0:
					check(not Fallow.inside(p),"%s is not inside yet" % local)
	check(in_>90,"there is room: %d" % in_)
	check(not Fallow.inside(DOOR) and not Fallow.inside(Fallow.AT+Vector2(40,0)),"the field is outside")
	var moll: Dictionary = Residents.PEOPLE.fallow
	check(Fallow.inside(moll.place),"Moll is in it")
	var free := []
	for bed in Cave.FALLOW.beds:
		var foot: Vector3 = Cave.lying(bed)*Vector3(0,0,1.4)
		var p := Fallow.AT+Vector2(foot.x,-foot.z)
		check(Fallow.inside(p) and w.habitat.motion.clear_spot(p,0),"one can stand by the bed at %s" % [bed.slice(0,2)])
		free.append(p)
	check(Cave.FILLS.size()==Cave.FALLOW.beds.size() and range(Cave.FILLS.size()).all(func(i): return i in Cave.FILLS),"every bed is filled in its turn")
	check(map.covers(Fallow.AT),"on the land")

# On foot from the lane to a bed at the back, and out again.
func walk():
	var m = come("Mara").fight.motion
	var lane := Vector2(1704,3447)
	for trip in [[lane,Fallow.AT+Vector2(8.6,8.2)],[Fallow.AT+Vector2(8.6,8.2),Fallow.AT+Vector2(-9.6,1.0)],[Fallow.AT+Vector2(-9.6,1.0),lane]]:
		m.ensure_at(trip[0])
		m.point = m.resume(trip[0])
		var there: Vector2 = trip[1]
		var ticks := 0
		for spot in Places.route(m,m.point,there,30.0):
			while m.point.distance_to(spot)>.4 and ticks<60*60:
				m.step(m.point.direction_to(spot),true,DT)
				ticks += 1
		check(m.point.distance_to(there)<=1.2,"on foot from %s to %s, %.0f s (stopped at %s)" % [trip[0],there,ticks/60.0,m.point])

func creatures():
	var m = w.habitat.motion
	m.ensure_at(DOOR)
	var from := Fallow.AT+Vector2(6.8,-13.4)
	var to := Fallow.AT+Vector2(5.4,-9.0)
	check(not Fallow.inside(from) and Fallow.inside(to),"one side and the other")
	check(m.constrain(from,to,false)==from,"no creature comes down")
	check(m.constrain(from,from+Vector2(.05,.1),true)!=from,"people do")
	check(m.constrain(to,to-Vector2(-.05,.1),false)!=to,"and whatever is in here can get out")
	var kinds := Motion.new()
	kinds.index_map()
	check(not kinds.map.dens.any(func(d): return d.at.distance_to(Fallow.AT)<30),"and none lives by the door")

# ------------------------------------------------------------ light

func lights():
	var mara = come("Mara","Fighter",60)
	var ivy = come("Ivy","Healer",60)
	var torch: String = mara.book.TORCH
	mara.book.add(torch)
	var had: int = mara.book.bag[torch]
	check(mara.book.hold(torch,"Left") and mara.book.holding(torch)!="","a torch is lit")
	check(ivy.book.stone,"and an ember is out")
	Moonlight.put_out(ivy.book)
	steps(70)
	check(mara.book.holding(torch)!="" and ivy.book.stone,"both burn in the field")
	stand(mara,BED)
	stand(ivy,BED+Vector2(1.5,0))
	ivy.book.moon.left = 100.0
	mara.fight.events.clear()
	steps(70)
	check(mara.book.holding(torch)=="" and Fallow.line("torch") in mara.fight.events and Fallow.line("in") in mara.fight.events,"the torch goes out: "+str(mara.fight.events))
	check(mara.book.bag.get(torch,0)==had,"and is not lost: "+str(mara.book.bag))
	check(not ivy.book.stone and Fallow.line("ember") in ivy.fight.events,"the ember is put away")
	steps(70)
	check(ivy.book.moon.left==0,"and the Moon's own light goes")
	mara.fight.events.clear()
	steps(200)
	check(mara.fight.events.is_empty(),"said once: "+str(mara.fight.events))

# ------------------------------------------------------------ nobody is dreamt of

func refused():
	var thorn = come("Thorn","Healer",60)
	var mara = come("Mara")
	know("Mara","Thorn")
	stand(thorn,BED)
	away("Thorn")
	check(w.fallow.lies("Thorn") and w.fallow.count()==1 and w.fallow.moved,"Thorn lies fallow")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("earth","Thorn") and not w.people.has("Thorn~Mara"),"and nobody can bring them")
	back("Thorn")
	check(not w.fallow.lies("Thorn") and w.fallow.count()==0,"awake, they don't")
	stand(w.people.Thorn,DOOR)
	away("Thorn")
	check(not w.fallow.lies("Thorn"),"out in the field they don't either")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("comes","Thorn"),"and there they come")

# Nobody can call for anybody from down there, and a friend who isn't acquainted learns
# nothing about where somebody sleeps.
func asleep():
	var thorn = come("Thorn","Healer",60)
	var mara = come("Mara")
	stand(thorn,BED)
	away("Thorn")
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("new","Thorn"),"a stranger is told nothing of it")
	know("Mara","Thorn")
	back("Thorn")
	stand(w.people.Thorn,DOOR)
	away("Thorn")
	stand(mara,BED)
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("under","Thorn"),"the Moon can't hear anybody from here")

# Somebody wakes, comes home and lies down here: whoever still has their lucid loses it.
func signing_out():
	come("Thorn","Healer",60)
	var mara = come("Mara")
	know("Mara","Thorn")
	away("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	check(w.people.has("Thorn~Mara"),"Thorn walks with Mara")
	stand(mara,Fallow.AT+Vector2(0,-300))
	w.lucids.appear(w.people["Thorn~Mara"],mara)
	var thorn = back("Thorn")
	stand(thorn,BED)
	check(w.people.has("Thorn~Mara"),"for a while yet")
	w.notices.clear()
	away("Thorn")
	check(not w.people.has("Thorn~Mara") and heard("Mara")==[w.Sharing.MARK+Lucid.line("earth","Thorn")],"until they lie down here: "+str(heard("Mara")))

func door():
	come("Thorn","Healer",60)
	var mara = come("Mara")
	know("Mara","Thorn")
	away("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	steps(60)
	check(w.people.has("Thorn~Mara"),"Thorn walks with Mara")
	w.notices.clear()
	stand(mara,Fallow.AT+Vector2(5.4,-9.0))
	steps(3)
	check(not w.people.has("Thorn~Mara") and heard("Mara")==[w.Sharing.MARK+Lucid.line("door","Thorn")],"and gets no further than the last step: "+str(heard("Mara")))

# ------------------------------------------------------------ what settles

func settling():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(1000)
	away("Thorn")
	check(is_equal_approx(w.fallow.notes.Thorn.rest,1000*Fallow.DATA.part),"a tenth of it has yet to settle: %s" % w.fallow.notes.Thorn.rest)
	w.fallow.time += DAY
	g = back("Thorn")
	var most := floori(minf(100,day(g)))
	check(heard("Thorn")==[said("woke"),said("settled")],"they are told: "+str(heard("Thorn")))
	check(is_equal_approx(w.fallow.notes.Thorn.rest,100-most),"and it has: %d" % most)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Thorn")))
	check(int(saved.practice)==g.book.practice and Fallow.LAIN in saved.visits,"it is in their save")
	# What settles isn't something they have done: it never settles again.
	var before: float = w.fallow.notes.Thorn.rest
	away("Thorn")
	check(w.fallow.notes.Thorn.rest==before,"what settled doesn't count as something done")
	w.fallow.time += 30*DAY
	back("Thorn")
	w.fallow.time += 1
	away("Thorn")
	w.fallow.time += 30*DAY
	g = back("Thorn")
	check(w.fallow.notes.Thorn.rest<1 and heard("Thorn")==[said("woke")],"a month more and there is nothing left to settle: "+str(heard("Thorn")))
	# Slept elsewhere, it waits.
	g.book.absorb(1000)
	stand(g,DOOR)
	away("Thorn")
	w.fallow.time += 3*DAY
	g = back("Thorn")
	check(heard("Thorn").is_empty() and absf(w.fallow.notes.Thorn.rest-100)<1,"slept in the field, nothing settles, and nothing is lost")

# Never as much as a lucid may learn, and never a match for playing.
func little():
	for ranks in [5,20,60,150,400,1000]:
		for role in ["Fighter","Healer"]:
			w = fresh()
			var g = come("Thorn",role,ranks)
			var before: int = g.book.practice
			var learned := 0
			var played := 0
			for i in 20:
				g.book.absorb(4000)
				played += 4000
				stand(g,BED)
				away("Thorn")
				w.fallow.time += DAY
				var was: int = g.book.practice
				g = back("Thorn")
				learned += g.book.practice-was
				check(g.book.practice-was<=ceili(Lucid.allowance(g.book)*Fallow.DATA.a_day)+1,"%s of %d: %d in a day" % [role,ranks,g.book.practice-was])
				check(g.book.practice-was<=300,"%s of %d: never more than 300 (%d)" % [role,ranks,g.book.practice-was])
			check(learned<=played*Fallow.DATA.part,"%s of %d: %d settled of %d done" % [role,ranks,learned,played])
			check(g.book.practice==before+played+learned,"and it all adds up")

# By how long they lay, however often they came and went.
func slowly():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(50000)
	away("Thorn")
	check(w.fallow.notes.Thorn.rest<=Fallow.DATA.keeps*day(g)+1,"no more waits than a week of it: %s" % w.fallow.notes.Thorn.rest)
	var before: int = g.book.practice
	for i in 24:
		w.fallow.time += DAY/24
		g = back("Thorn")
		away("Thorn")
	check(g.book.practice-before<=day(g)+1 and g.book.practice-before>day(g)*.8,"in and out all day: %d of %.0f" % [g.book.practice-before,day(g)])
	before = g.book.practice
	w.fallow.time -= 5*DAY
	g = back("Thorn")
	check(g.book.practice==before,"a clock set back gives nothing and takes nothing")
	# A day is short where things are tried out.
	w = fresh(true)
	check(w.fallow.day()==Fallow.DATA.day_dev,"a day takes minutes on a development server")

func owing():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(1000)
	g.book.debt = 500
	var before: int = g.book.practice
	away("Thorn")
	w.fallow.time += DAY
	g = back("Thorn")
	check(g.book.debt==500 and g.book.practice==before and w.fallow.notes.Thorn.rest>90,"nobody pays the Earth by lying down")
	check(heard("Thorn")==[said("woke")],"though they slept: "+str(heard("Thorn")))

# With no lesson left to go into, it waits until there is one.
func idle():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(1000)
	g.book.exhausted = "Endurance"
	g.dirty = true
	var before: int = g.book.practice
	away("Thorn")
	w.fallow.time += DAY
	g = back("Thorn")
	check(g.book.exhausted!="" and g.book.practice==before and is_equal_approx(w.fallow.notes.Thorn.rest,100),"nothing is lost on somebody with nothing in training: %s" % w.fallow.notes.Thorn.rest)
	check(heard("Thorn")==[said("woke")],"and nobody says it has settled: "+str(heard("Thorn")))

# A lost connection is no night's sleep.
func dropped():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(1000)
	w.leave("Thorn")
	w.fallow.time += 5
	back("Thorn")
	check(heard("Thorn").is_empty() and not w.fallow.lies("Thorn"),"five seconds: not a word")
	check(Fallow.LAIN not in w.people.Thorn.book.visits,"and they haven't slept here")

# The server closes with people in the Fallow, and starts again.
func closing():
	var g = come("Thorn","Fighter",60)
	stand(g,BED)
	g.book.absorb(1000)
	var ivy = come("Ivy","Healer",60)
	ivy.book.absorb(700)
	for who in w.people.values():
		w.fallow.leave(who)
	var words := JSON.stringify(w.lucids.record())
	var again = fresh()
	again.lucids.restore(JSON.parse_string(words))
	check(again.fallow.lies("Thorn") and is_equal_approx(again.fallow.notes.Thorn.rest,100),"Thorn still lies there")
	check(not again.fallow.lies("Ivy") and is_equal_approx(again.fallow.notes.Ivy.rest,70),"Ivy doesn't, and nothing is lost")
	# Closing says goodbye to everybody as well, and that counts nothing twice.
	w.leave("Thorn")
	check(is_equal_approx(w.fallow.notes.Thorn.rest,100),"nothing is counted twice")
	w.lucids.forget("Thorn")
	check(not w.fallow.lies("Thorn") and not w.fallow.notes.has("Thorn"),"somebody new with an old name begins with nothing")

func spoilt():
	w.lucids.restore({"fallow":{"Oak":{"rest":-1,"lies":0},"Pell":7,"Ivy":{"rest":"9","lies":1},"Rue":{"rest":INF,"lies":0},"Una":{"rest":5},"Tam":{"rest":8,"lies":3}}})
	check(w.fallow.notes.keys()==["Tam"],"nothing spoilt is believed: "+str(w.fallow.notes))
	w.lucids.restore({"fallow":[1]})
	w.lucids.restore({"met":{}})
	w.fallow.notes["Nim"] = {"rest":.4,"lies":0.0}
	check(not w.lucids.record().fallow.has("Nim"),"what is over is forgotten")

# ------------------------------------------------------------ what is said of it

func remarks():
	come("Thorn","Healer",60)
	var mara = come("Mara")
	know("Mara","Thorn")
	away("Thorn")
	w.lucids.call_for(mara,"Thorn","account of Thorn")
	w.sharing.divert("Mara",Encounter.FORMS.holt_hound,100)
	var g = back("Thorn")
	check(Fallow.DREAMT in g.book.visits,"it is remembered that somebody dreamt of Thorn")
	check(Fallow.remark(mara.book,"spring")=="","nothing to say to Mara")
	var line: String = Fallow.remark(g.book,"spring")
	check(line!="" and Fallow.remark(g.book,"spring")=="","Ena says it to Thorn, once")
	check(Fallow.remark(g.book,"host")=="","Orris has nothing to say yet")
	stand(g,BED)
	away("Thorn")
	w.fallow.time += DAY/2
	g = back("Thorn")
	for who in ["host","tidekeeper","moonwright"]:
		check(Fallow.remark(g.book,who)!="" and Fallow.remark(g.book,who)=="","%s says something, once" % who)
	check(w.people.Thorn.book.visits.filter(func(v): return v.begins_with(Fallow.SAID)).size()==4,"and it is written down")
	for person in ["spring","host","tidekeeper","moonwright","fallow"]:
		check(Residents.PEOPLE.has(person),"there is a "+person)
